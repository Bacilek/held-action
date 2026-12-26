class_name DashCommand
extends Command
## Action Dash: pro tento tah přidá pohyb rovný Speed.

var unit_id: int


func _init(dashing_unit_id: int) -> void:
	unit_id = dashing_unit_id


func validate(state: BattleState) -> String:
	var unit: Unit = state.current_unit()
	if unit == null or unit.id != unit_id:
		return "Postava není na tahu."
	if not unit.action_available:
		return "Action už je využitá."
	return ""


func step(state: BattleState) -> bool:
	var unit: Unit = state.get_unit(unit_id)
	unit.action_available = false
	unit.movement_left += unit.speed
	return true
