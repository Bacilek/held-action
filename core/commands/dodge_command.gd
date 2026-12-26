class_name DodgeCommand
extends Command
## Action Dodge: do začátku příštího tahu mají útoky na postavu disadvantage.

var unit_id: int


func _init(dodging_unit_id: int) -> void:
	unit_id = dodging_unit_id


func validate(state: BattleState) -> String:
	var error: String = state.check_actor(unit_id)
	if not error.is_empty():
		return error
	return "" if state.get_unit(unit_id).action_available else "Action already used."


func step(state: BattleState) -> bool:
	var unit: Unit = state.get_unit(unit_id)
	unit.action_available = false
	unit.dodging = true
	state.log.append("%s takes the Dodge action." % unit.display_name)
	return true
