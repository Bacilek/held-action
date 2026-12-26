class_name StartBattleCommand
extends Command
## Hodí iniciativu, seřadí postavy a začne první tah.


func validate(state: BattleState) -> String:
	if state.is_started():
		return "Boj už běží."
	if state.units.is_empty():
		return "Na mapě nikdo není."
	return ""


func step(state: BattleState) -> bool:
	var group_rolls: Dictionary = {}
	for unit: Unit in state.units.values():
		# Stejné nestvůry mají společný hod.
		if unit.initiative_group.is_empty():
			unit.initiative = state.roll_d20() + unit.initiative_bonus
		else:
			if not group_rolls.has(unit.initiative_group):
				group_rolls[unit.initiative_group] = state.roll_d20() + unit.initiative_bonus
			unit.initiative = group_rolls[unit.initiative_group]

	var order: Array = state.units.values()
	order.sort_custom(_acts_before)
	for unit: Unit in order:
		state.turn_order.append(unit.id)
	state.round_number = 1
	state.turn_index = 0
	state.current_unit().start_turn()
	return true


## Remízy: vyšší bonus, pak nižší tým (hrdinové), pak id. Viz docs/DEVIATIONS.md.
static func _acts_before(a: Unit, b: Unit) -> bool:
	if a.initiative != b.initiative:
		return a.initiative > b.initiative
	if a.initiative_bonus != b.initiative_bonus:
		return a.initiative_bonus > b.initiative_bonus
	if a.team != b.team:
		return a.team < b.team
	return a.id < b.id
