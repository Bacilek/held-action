class_name AttackRules
extends RefCounted
## Dosah, advantage/disadvantage a šance na zásah. UI i AttackCommand berou čísla odsud.


class Preview:
	var in_range: bool
	var target_ac: int
	var advantage_reasons: PackedStringArray
	var disadvantage_reasons: PackedStringArray
	## 1 advantage, -1 disadvantage, 0 nic (i když se obojí vyruší).
	var mode: int
	var hit_chance: float
	var auto_crit: bool
	## Zásah přidá Sneak Attack.
	var sneak: bool
	var cover: LineOfSight.Cover
	## Co krytí dává, pro zobrazení.
	var cover_source: String = "a wall"
	## Bod, odkud útok vychází, v souřadnicích polí.
	var origin: Vector2
	## Viditelný bod na cíli.
	var aim: Vector2
	## Při total cover místo nárazu do zdi.
	var blocked_at: Vector2


static func distance(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


static func preview(state: BattleState, attacker: Unit, target: Unit, attack: AttackData) -> Preview:
	var result := Preview.new()
	var away: int = distance(attacker.cell, target.cell)
	result.in_range = away <= attack.max_squares()
	var sight: LineOfSight.Result = LineOfSight.check(state.grid, attacker.cell, target.cell)
	result.cover = sight.cover
	result.origin = sight.origin
	result.aim = sight.aim
	result.blocked_at = sight.hit
	if result.cover < LineOfSight.Cover.HALF:
		if _obstacle_between(state.grid, sight.from_cell, target.cell):
			result.cover = LineOfSight.Cover.HALF
			result.cover_source = "an obstacle"
		elif _creature_between(state, attacker, target):
			result.cover = LineOfSight.Cover.HALF
			result.cover_source = "a creature"
	result.target_ac = target.ac + LineOfSight.AC_BONUS[result.cover] \
		+ (5 if target.shielded else 0)
	result.auto_crit = target.is_down() and away <= 1

	if attacker.aimed:
		result.advantage_reasons.append("steady aim")
	if attacker.vex_target == target.id:
		result.advantage_reasons.append("vex")
	if target.guided_by != 0:
		result.advantage_reasons.append("guiding bolt")
	if attacker.sapped_by != 0:
		result.disadvantage_reasons.append("sapped")
	# Unseen Attackers and Targets.
	if not Vision.can_see(state.grid, attacker, target.cell):
		result.disadvantage_reasons.append("can't see the target")
	if not target.is_down() and not Vision.can_see(state.grid, target, attacker.cell):
		result.advantage_reasons.append("unseen attacker")
	if target.is_down():
		result.advantage_reasons.append("target unconscious")
	if target.prone:
		if away <= 1:
			result.advantage_reasons.append("target prone")
		else:
			result.disadvantage_reasons.append("target prone")
	if attacker.prone:
		result.disadvantage_reasons.append("attacker prone")
	if target.dodging and not target.is_down():
		result.disadvantage_reasons.append("target dodging")
	if attack.ranged:
		if away > attack.normal_squares():
			result.disadvantage_reasons.append("long range")
		if state.has_active_enemy_within(attacker, 1):
			result.disadvantage_reasons.append("enemy within 5 ft")

	result.mode = int(not result.advantage_reasons.is_empty()) \
		- int(not result.disadvantage_reasons.is_empty())
	var bonus: int = attack.to_hit - attacker.d20_penalty()
	if attacker.blessed_by != 0:
		# Průměr přes hody 1d4.
		for die: int in range(1, 5):
			result.hit_chance += hit_chance(bonus + die, result.target_ac, result.mode) / 4.0
	else:
		result.hit_chance = hit_chance(bonus, result.target_ac, result.mode)
	if attacker.has("halfling_luck") and result.mode == 0:
		# Přehozená jednička: 1/20 šance na druhý pokus.
		result.hit_chance += result.hit_chance / 20.0
	result.sneak = attacker.sneak_dice > 0 and not attacker.sneak_used \
		and (attack.ranged or attack.finesse) \
		and (result.mode > 0 or (result.mode == 0 and _ally_next_to(state, attacker, target)))
	return result


## Přirozená 20 vždy zasáhne, 1 vždy mine.
static func is_hit(natural: int, to_hit: int, ac: int) -> bool:
	return natural == 20 or (natural != 1 and natural + to_hit >= ac)


static func hit_chance(to_hit: int, ac: int, mode: int) -> float:
	var faces: int = 0
	for natural: int in range(1, 21):
		if is_hit(natural, to_hit, ac):
			faces += 1
	var chance: float = faces / 20.0
	if mode > 0:
		return 1.0 - (1.0 - chance) * (1.0 - chance)
	if mode < 0:
		return chance * chance
	return chance


static func _ally_next_to(state: BattleState, attacker: Unit, target: Unit) -> bool:
	for other: Unit in state.units.values():
		if other != attacker and other.team == attacker.team and not other.is_down() and not other.captive \
				and distance(other.cell, target.cell) <= 1:
			return true
	return false


## Dostřel a line of sight na pole.
static func reaches(grid: Grid, from: Vector2i, to: Vector2i, attack: AttackData) -> bool:
	return distance(from, to) <= attack.max_squares() \
		and LineOfSight.check(grid, from, to).cover != LineOfSight.Cover.TOTAL


## Překážka hned u útočníka nevadí (naklání se přes ni), pokud neleží i u cíle.
static func _obstacle_between(grid: Grid, from: Vector2i, to: Vector2i) -> bool:
	for low: Vector2i in grid.lows():
		if distance(low, from) <= 1 and distance(low, to) > 1:
			continue
		var box := AABB(Vector3(low.x - 0.45, 0.0, low.y - 0.45), Vector3(0.9, 1.0, 0.9))
		if box.intersects_segment(
				Vector3(from.x, 0.5, from.y), Vector3(to.x, 0.5, to.y)) != null:
			return true
	return false


static func _creature_between(state: BattleState, attacker: Unit, target: Unit) -> bool:
	for other: Unit in state.units.values():
		if other == attacker or other == target or other.dead or other.is_down():
			continue
		if Geometry2D.segment_intersects_circle(Vector2(attacker.cell), Vector2(target.cell),
				Vector2(other.cell), 0.4) >= 0.0:
			return true
	return false
