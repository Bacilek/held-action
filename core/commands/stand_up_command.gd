class_name StandUpCommand
extends Command
## Vstát z Prone stojí polovinu Speed.

var unit_id: int


func _init(standing_unit_id: int) -> void:
	unit_id = standing_unit_id


func validate(state: BattleState) -> String:
	var error: String = state.check_actor(unit_id)
	if not error.is_empty():
		return error
	var unit: Unit = state.get_unit(unit_id)
	if not unit.prone:
		return "Not prone."
	@warning_ignore("integer_division")
	if unit.movement_left < unit.speed / 2:
		return "Not enough movement."
	return ""


func step(state: BattleState) -> bool:
	var unit: Unit = state.get_unit(unit_id)
	@warning_ignore("integer_division")
	unit.movement_left -= unit.speed / 2
	unit.prone = false
	return true
