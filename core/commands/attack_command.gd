class_name AttackCommand
extends Command
## Action Attack: jeden útok na jeden cíl. Line of sight a cover přijdou v milníku 4.

var unit_id: int
var target_id: int
var attack_index: int


func _init(attacker_id: int, attacked_id: int, index: int = 0) -> void:
	unit_id = attacker_id
	target_id = attacked_id
	attack_index = index


func validate(state: BattleState) -> String:
	var error: String = state.check_actor(unit_id)
	if not error.is_empty():
		return error
	var unit: Unit = state.get_unit(unit_id)
	var target: Unit = state.get_unit(target_id)
	if not unit.action_available:
		return "Action already used."
	if target == null or target.dead or target.team == unit.team:
		return "Invalid target."
	if attack_index < 0 or attack_index >= unit.attacks.size():
		return "Unknown attack."
	if not AttackRules.preview(state, unit, target, unit.attacks[attack_index]).in_range:
		return "Target out of range."
	return ""


func step(state: BattleState) -> bool:
	var unit: Unit = state.get_unit(unit_id)
	var target: Unit = state.get_unit(target_id)
	var attack: AttackData = unit.attacks[attack_index]
	var preview: AttackRules.Preview = AttackRules.preview(state, unit, target, attack)
	unit.action_available = false

	var natural: int = state.roll_d20()
	if preview.mode != 0:
		var second: int = state.roll_d20()
		natural = maxi(natural, second) if preview.mode > 0 else mini(natural, second)
	var head: String = "%s attacks %s with %s: %d%+d vs AC %d" % [
		unit.display_name, target.display_name, attack.display_name,
		natural, attack.to_hit, preview.target_ac]
	if not AttackRules.is_hit(natural, attack.to_hit, preview.target_ac):
		state.log.append(head + ", miss.")
		return true

	var critical: bool = natural == 20 or preview.auto_crit
	var damage: int = attack.damage_bonus
	for i: int in attack.dice_count * (2 if critical else 1):
		damage += state.roll(attack.die_size)
	damage = target.modify_damage(maxi(damage, 0), attack.damage_type)
	state.log.append("%s, %s for %d %s damage." % [
		head, "CRITICAL HIT" if critical else "hit", damage, attack.damage_type])
	state.damage(target, damage, critical)
	return true
