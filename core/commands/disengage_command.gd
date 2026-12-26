class_name DisengageCommand
extends Command
## Action Disengage: do konce tahu pohyb nevyvolá opportunity attack.

var unit_id: int


func _init(disengaging_unit_id: int) -> void:
	unit_id = disengaging_unit_id


func validate(state: BattleState) -> String:
	var error: String = state.check_actor(unit_id)
	if not error.is_empty():
		return error
	return "" if state.get_unit(unit_id).action_available else "Action already used."


func step(state: BattleState) -> bool:
	var unit: Unit = state.get_unit(unit_id)
	unit.action_available = false
	unit.disengaged = true
	state.note("%s takes the Disengage action." % unit.display_name)
	return true
