class_name DashCommand
extends Command
## Action Dash: pro tento tah přidá pohyb rovný Speed.

var unit_id: int


func _init(dashing_unit_id: int) -> void:
	unit_id = dashing_unit_id


func validate(state: BattleState) -> String:
	var error: String = state.check_actor(unit_id)
	if not error.is_empty():
		return error
	return "" if state.get_unit(unit_id).action_available else "Action already used."


func step(state: BattleState) -> bool:
	var unit: Unit = state.get_unit(unit_id)
	unit.action_available = false
	unit.movement_left += unit.speed
	return true
