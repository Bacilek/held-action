class_name DisengageCommand
extends Command
## Action Disengage: do konce tahu pohyb nevyvolá opportunity attack.

var unit_id: int
## Cunning Action: za bonus action místo action.
var bonus: bool


func _init(disengaging_unit_id: int, as_bonus: bool = false) -> void:
	unit_id = disengaging_unit_id
	bonus = as_bonus


func validate(state: BattleState) -> String:
	var error: String = state.check_actor(unit_id)
	if not error.is_empty():
		return error
	var unit: Unit = state.get_unit(unit_id)
	if not bonus:
		return "" if unit.action_available else "Action already used."
	if not unit.has("cunning_action"):
		return "No Cunning Action."
	return "" if unit.bonus_action_available else "Bonus action already used."


func step(state: BattleState) -> bool:
	var unit: Unit = state.get_unit(unit_id)
	if bonus:
		unit.bonus_action_available = false
	else:
		unit.action_available = false
	unit.disengaged = true
	state.note("%s takes the Disengage action." % unit.display_name)
	return true
