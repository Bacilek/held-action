class_name AttackCommand
extends Command
## Action Attack: jeden útok na jeden cíl.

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
	var preview: AttackRules.Preview = AttackRules.preview(state, unit, target, unit.attacks[attack_index])
	if not preview.in_range:
		return "Target out of range."
	if preview.cover == LineOfSight.Cover.TOTAL:
		return "Target has total cover."
	return ""


func step(state: BattleState) -> bool:
	var unit: Unit = state.get_unit(unit_id)
	unit.action_available = false
	resolve(state, unit, state.get_unit(target_id), unit.attacks[attack_index])
	return true


## Hod na zásah a poškození. Používá ho Attack i reakce.
static func resolve(state: BattleState, unit: Unit, target: Unit, attack: AttackData,
		label: String = "") -> void:
	var preview: AttackRules.Preview = AttackRules.preview(state, unit, target, attack)

	var natural: int = state.roll_d20()
	var roll_text: String = "d20: %d" % natural
	if preview.mode != 0:
		var second: int = state.roll_d20()
		var reasons: PackedStringArray = preview.advantage_reasons if preview.mode > 0 \
			else preview.disadvantage_reasons
		roll_text = "d20 with %s (%s): %d, %d" % [
			"advantage" if preview.mode > 0 else "disadvantage", ", ".join(reasons),
			natural, second]
		natural = maxi(natural, second) if preview.mode > 0 else mini(natural, second)
		roll_text += " -> %d" % natural
	var entry: LogEntry = state.note("%s%s attacks %s (%s)\nAttack " % [
		label, unit.display_name, target.display_name, attack.display_name])
	entry.add_value(natural + attack.to_hit, "%s\n%+d attack bonus" % [roll_text, attack.to_hit])
	var cover_text: String = ""
	if preview.cover != LineOfSight.Cover.NONE:
		cover_text = " (%s)" % LineOfSight.NAMES[preview.cover]
	entry.add(" vs AC %d%s: " % [preview.target_ac, cover_text])
	if not AttackRules.is_hit(natural, attack.to_hit, preview.target_ac):
		entry.add("miss")
		return

	var critical: bool = natural == 20 or preview.auto_crit
	var dice: int = attack.dice_count * (2 if critical else 1)
	var rolls: PackedStringArray = []
	var raw: int = attack.damage_bonus
	for i: int in dice:
		var value: int = state.roll(attack.die_size)
		rolls.append(str(value))
		raw += value
	raw = maxi(raw, 0)
	var damage: int = target.modify_damage(raw, attack.damage_type)

	var breakdown: String = "%dd%d: %s" % [dice, attack.die_size, " + ".join(rolls)]
	if attack.damage_bonus != 0:
		breakdown += "\n%+d modifier" % attack.damage_bonus
	if critical:
		breakdown += "\nCritical hit: damage dice rolled twice"
	if damage != raw:
		breakdown += "\n%s: %d -> %d" % [
			"vulnerable, x2" if damage > raw else "immune", raw, damage]
	entry.add("CRITICAL HIT" if critical else "hit").add("\nDamage ")
	entry.add_value(damage, breakdown).add(" " + attack.damage_type)
	state.damage(target, damage, critical)
