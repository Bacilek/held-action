class_name ActionSurgeCommand
extends Command
## Fighter: jedna akce navíc.

var unit_id: int


func _init(acting_unit_id: int) -> void:
	unit_id = acting_unit_id


func validate(state: BattleState) -> String:
	var error: String = state.check_actor(unit_id)
	if not error.is_empty():
		return error
	var unit: Unit = state.get_unit(unit_id)
	if unit.action_surge_uses <= 0:
		return "No Action Surge left."
	if unit.action_available:
		return "Use your action first."
	return ""


func step(state: BattleState) -> bool:
	var unit: Unit = state.get_unit(unit_id)
	unit.action_surge_uses -= 1
	unit.action_available = true
	state.note("%s uses Action Surge." % unit.display_name)
	return true
