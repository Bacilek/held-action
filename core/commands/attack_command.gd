class_name AttackCommand
extends Command
## Action Attack: jeden útok na jeden cíl. S Extra Attack jich akce dá víc.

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
	if not unit.can_attack():
		return "Action already used."
	if target == null or target.dead or target.captive or target.team == unit.team:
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
	if unit.attacks_left == 0:
		unit.action_available = false
		unit.attacks_left = unit.attacks_per_action
	unit.attacks_left -= 1
	unit.attacked = true
	resolve(state, unit, state.get_unit(target_id), unit.attacks[attack_index])
	return true


## Hod na zásah a poškození. Používá ho Attack i reakce.
static func resolve(state: BattleState, unit: Unit, target: Unit, attack: AttackData,
		label: String = "") -> bool:
	var event: Dictionary = {"actor": unit.id, "target": target.id, "kind": "attack",
		"ranged": attack.ranged, "damage_type": attack.damage_type, "hit": false,
		"target_cell": target.cell, "hp_after": target.hp,
		"down": target.is_down(), "dead": target.dead}
	state.events.append(event)
	var preview: AttackRules.Preview = AttackRules.preview(state, unit, target, attack)
	event["origin"] = preview.origin

	# Jednorázové efekty se spotřebují hodem.
	unit.aimed = false
	unit.sapped_by = 0
	target.guided_by = 0
	if unit.vex_target == target.id:
		unit.vex_target = 0
		unit.vex_turns = 0

	var natural: int = state.d20_for(unit)

	var roll_text: String = "d20: %d" % natural
	if preview.mode != 0:
		var second: int = state.d20_for(unit)
		var reasons: PackedStringArray = preview.advantage_reasons if preview.mode > 0 \
			else preview.disadvantage_reasons
		roll_text = "d20 with %s (%s): %d, %d" % [
			"advantage" if preview.mode > 0 else "disadvantage", ", ".join(reasons),
			natural, second]
		natural = maxi(natural, second) if preview.mode > 0 else mini(natural, second)
		roll_text += " -> %d" % natural
	var entry: LogEntry = state.note("%s%s attacks %s (%s)\nAttack " % [
		label, unit.display_name, target.display_name, attack.display_name])
	# Hod na útok prozradí, ať zasáhne nebo ne.
	state.alert(target)
	var blessing: int = state.bless_die(unit)
	var bonus: int = attack.to_hit - unit.d20_penalty() + blessing
	var bonus_text: String = "%s\n%+d attack bonus" % [roll_text, attack.to_hit]
	if blessing > 0:
		bonus_text += "\n+%d Bless (1d4)" % blessing
	if unit.exhaustion > 0:
		bonus_text += "\n-%d exhaustion" % unit.d20_penalty()
	entry.add_value(natural + bonus, bonus_text)
	var cover_text: String = ""
	if preview.cover != LineOfSight.Cover.NONE:
		cover_text = " (%s)" % LineOfSight.NAMES[preview.cover]
	entry.add(" vs AC %d%s: " % [preview.target_ac, cover_text])
	if not AttackRules.is_hit(natural, bonus, preview.target_ac):
		entry.add("miss")
		if attack.cantrip and unit.has("potent_cantrip"):
			_potent_cantrip(state, unit, target, attack)
		return false

	event["hit"] = true
	var critical: bool = natural >= unit.crit_min or preview.auto_crit
	var dice: int = attack.dice_count * (2 if critical else 1)
	var rolls: PackedStringArray = []
	var raw: int = attack.damage_bonus
	for i: int in dice:
		var value: int = state.roll(attack.die_size)
		rolls.append(str(value))
		raw += value
	raw = maxi(raw, 0)

	var strike: Unit.CunningStrike = Unit.CunningStrike.OFF
	var sneak_text: String = ""
	if preview.sneak:
		unit.sneak_used = true
		var sneak_count: int = unit.sneak_dice
		if unit.has("cunning_strike") and unit.cunning_strike != Unit.CunningStrike.OFF:
			strike = unit.cunning_strike
			sneak_count -= 1
		var sneak_rolls: PackedStringArray = []
		for i: int in sneak_count * (2 if critical else 1):
			var value: int = state.roll(6)
			sneak_rolls.append(str(value))
			raw += value
		sneak_text = "\nSneak Attack %dd6: %s" % [sneak_rolls.size(), " + ".join(sneak_rolls)]
	var damage: int = target.modify_damage(raw, attack.damage_type)
	var extra: int = 0
	var extra_rolls: PackedStringArray = []
	for i: int in attack.extra_dice_count * (2 if critical else 1):
		var value: int = state.roll(attack.extra_die_size)
		extra_rolls.append(str(value))
		extra += value
	extra = target.modify_damage(extra, attack.extra_damage_type)

	var breakdown: String = "%dd%d: %s" % [dice, attack.die_size, " + ".join(rolls)]
	if attack.damage_bonus != 0:
		breakdown += "\n%+d modifier" % attack.damage_bonus
	breakdown += sneak_text
	if critical:
		breakdown += "\nCritical hit: damage dice rolled twice"
	if damage != raw:
		breakdown += "\n%s: %d -> %d" % [
			"vulnerable, x2" if damage > raw else "immune", raw, damage]
	entry.add("CRITICAL HIT" if critical else "hit").add("\nDamage ")
	entry.add_value(damage, breakdown).add(" " + attack.damage_type)
	if not extra_rolls.is_empty():
		entry.add(" + ").add_value(extra, "%dd%d: %s" % [extra_rolls.size(),
			attack.extra_die_size, " + ".join(extra_rolls)]).add(" " + attack.extra_damage_type)
		damage += extra
	# Shield se nabízí jen když zásah opravdu odrazí.
	if state.can_shield(target) and natural != 20 and natural + bonus < preview.target_ac + 5:
		state.queue_shield(target, unit, damage, critical)
	elif damage > 0 and target.has("uncanny_dodge") and target.reaction_available \
			and not target.is_down():
		state.queue_uncanny_dodge(target, unit, damage, critical)
	else:
		state.damage(target, damage, critical)
	if critical and unit.has("remarkable_athlete") and state.current_unit() == unit:
		unit.free_movement += unit.half_speed()
	_cunning_strike(state, unit, target, strike)
	_mastery(state, unit, target, attack, damage)
	return true


## Evoker: minutý cantrip pořád dá polovinu poškození.
static func _potent_cantrip(state: BattleState, unit: Unit, target: Unit,
		attack: AttackData) -> void:
	var rolls: PackedStringArray = []
	var raw: int = attack.damage_bonus
	for i: int in attack.dice_count:
		var value: int = state.roll(attack.die_size)
		rolls.append(str(value))
		raw += value
	var damage: int = target.modify_damage(raw >> 1, attack.damage_type)
	state.note("Potent Cantrip: ").add_value(damage, "%dd%d: %s\nhalved" % [
		attack.dice_count, attack.die_size, " + ".join(rolls)]).add(" " + attack.damage_type)
	state.damage(target, damage, false)


static func _cunning_strike(state: BattleState, unit: Unit, target: Unit,
		strike: Unit.CunningStrike) -> void:
	if strike == Unit.CunningStrike.WITHDRAW:
		unit.free_movement += unit.half_speed()
		state.note("%s withdraws: free movement without opportunity attacks." % unit.display_name)
	if strike != Unit.CunningStrike.TRIP or target.is_down():
		return
	if not state.dex_save(target, unit.save_dc, 0):
		target.prone = true
		state.note("Trip: %s falls prone." % target.display_name)


static func _mastery(state: BattleState, unit: Unit, target: Unit, attack: AttackData,
		damage: int) -> void:
	if target.is_down() or not unit.has("weapon_mastery"):
		return
	match attack.mastery:
		"sap":
			target.sapped_by = unit.id
			state.note("Sap: %s has disadvantage on its next attack." % target.display_name)
		"slow":
			if damage > 0 and target.slowed_by == 0:
				target.slowed_by = unit.id
				if state.current_unit() == target:
					target.movement_left = maxi(target.movement_left - Unit.SLOW_SQUARES, 0)
				state.note("Slow: %s loses 10 ft of speed." % target.display_name)
		"vex":
			if damage > 0:
				unit.vex_target = target.id
				# Do konce příštího vlastního tahu.
				unit.vex_turns = 2 if state.current_unit() == unit else 1
				state.note("Vex: advantage on the next attack against %s." % target.display_name)
		"push":
			if state.push(unit, target, 2) > 0:
				state.note("Push: %s is pushed away." % target.display_name)
