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


static func distance(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


static func preview(state: BattleState, attacker: Unit, target: Unit, attack: AttackData) -> Preview:
	var result := Preview.new()
	var away: int = distance(attacker.cell, target.cell)
	result.in_range = away <= maxi(attack.normal_range, attack.long_range)
	result.target_ac = target.ac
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
	result.hit_chance = hit_chance(attack.to_hit, target.ac, result.mode)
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
