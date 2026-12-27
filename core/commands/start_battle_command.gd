class_name StartBattleCommand
extends Command
## Hodí iniciativu, seřadí postavy a začne první tah.


func validate(state: BattleState) -> String:
	if state.is_started():
		return "The battle has already started."
	if state.units.is_empty():
		return "There are no units."
	return ""


func step(state: BattleState) -> bool:
	var group_rolls: Dictionary = {}
	for unit: Unit in state.units.values():
		# Stejné nestvůry mají společný hod.
		if unit.initiative_group.is_empty():
			unit.initiative = _roll(state, unit) + unit.initiative_bonus - unit.d20_penalty()
		else:
			if not group_rolls.has(unit.initiative_group):
				group_rolls[unit.initiative_group] = state.roll_d20() + unit.initiative_bonus
			unit.initiative = group_rolls[unit.initiative_group]

	# Remízy rozhodne náhoda.
	for unit: Unit in state.units.values():
		unit.initiative_tiebreak = state.roll(1000000)

	var order: Array = state.units.values()
	order.sort_custom(_acts_before)
	for unit: Unit in order:
		state.turn_order.append(unit.id)
	state.round_number = 1
	state.turn_index = 0
	# Zajatec první tah nedostane.
	while state.current_unit().captive:
		state.turn_index += 1
	state.current_unit().start_turn()
	return true


## Remarkable Athlete dává advantage na iniciativu.
static func _roll(state: BattleState, unit: Unit) -> int:
	var natural: int = state.d20_for(unit)
	return maxi(natural, state.d20_for(unit)) if unit.has("remarkable_athlete") else natural


static func _acts_before(a: Unit, b: Unit) -> bool:
	if a.initiative != b.initiative:
		return a.initiative > b.initiative
	if a.initiative_tiebreak != b.initiative_tiebreak:
		return a.initiative_tiebreak > b.initiative_tiebreak
	return a.id < b.id
