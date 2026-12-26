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
	var cover: LineOfSight.Cover
	## Krytí dává postava v cestě, ne zeď.
	var cover_from_creature: bool
	## Bod, odkud útok vychází, v souřadnicích polí.
	var origin: Vector2
	## Při total cover místo nárazu do zdi.
	var blocked_at: Vector2


static func distance(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


static func preview(state: BattleState, attacker: Unit, target: Unit, attack: AttackData) -> Preview:
	var result := Preview.new()
	var away: int = distance(attacker.cell, target.cell)
	result.in_range = away <= maxi(attack.normal_range, attack.long_range)
	var sight: LineOfSight.Result = LineOfSight.check(state.grid, attacker.cell, target.cell)
	result.cover = sight.cover
	result.origin = sight.origin
	result.blocked_at = sight.hit
	if result.cover < LineOfSight.Cover.HALF and _creature_between(state, attacker, target):
		result.cover = LineOfSight.Cover.HALF
		result.cover_from_creature = true
	result.target_ac = target.ac + LineOfSight.AC_BONUS[result.cover]
	result.auto_crit = target.is_down() and away <= 1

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
		if away > attack.normal_range:
			result.disadvantage_reasons.append("long range")
		if state.has_active_enemy_within(attacker, 1):
			result.disadvantage_reasons.append("enemy within 5 ft")

	result.mode = int(not result.advantage_reasons.is_empty()) \
		- int(not result.disadvantage_reasons.is_empty())
	result.hit_chance = hit_chance(attack.to_hit, result.target_ac, result.mode)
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


static func _creature_between(state: BattleState, attacker: Unit, target: Unit) -> bool:
	for other: Unit in state.units.values():
		if other == attacker or other == target or other.dead or other.is_down():
			continue
		if Geometry2D.segment_intersects_circle(Vector2(attacker.cell), Vector2(target.cell),
				Vector2(other.cell), 0.4) >= 0.0:
			return true
	return false
