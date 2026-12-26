class_name SteadyAimCommand
extends Command
## Rogue: bonus action, advantage na další útok, do konce tahu se nehne.

var unit_id: int


func _init(acting_unit_id: int) -> void:
	unit_id = acting_unit_id


func validate(state: BattleState) -> String:
	var error: String = state.check_actor(unit_id)
	if not error.is_empty():
		return error
	var unit: Unit = state.get_unit(unit_id)
	if not unit.has("steady_aim"):
		return "No Steady Aim."
	if not unit.bonus_action_available:
		return "Bonus action already used."
	if unit.moved:
		return "You have already moved this turn."
	return ""


func step(state: BattleState) -> bool:
	var unit: Unit = state.get_unit(unit_id)
	unit.bonus_action_available = false
	unit.aimed = true
	unit.movement_left = 0
	unit.free_movement = 0
	state.note("%s takes Steady Aim." % unit.display_name)
	return true
