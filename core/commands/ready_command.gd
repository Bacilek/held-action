class_name ReadyCommand
extends Command
## Action Ready: hlídá oblast 3×3 a zaútočí reakcí, když do ní nepřítel vstoupí.

var unit_id: int
var attack_index: int
var centre: Vector2i


func _init(readying_unit_id: int, index: int, area_centre: Vector2i) -> void:
	unit_id = readying_unit_id
	attack_index = index
	centre = area_centre


func validate(state: BattleState) -> String:
	var error: String = state.check_actor(unit_id)
	if not error.is_empty():
		return error
	var unit: Unit = state.get_unit(unit_id)
	if not unit.action_available:
		return "Action already used."
	if not unit.reaction_available:
		return "Reaction already used."
	if attack_index < 0 or attack_index >= unit.attacks.size():
		return "Unknown attack."
	if not state.grid.is_inside(centre):
		return "Outside the map."
	if state.area_cells(unit, unit.attacks[attack_index], centre).is_empty():
		return "Your attack can't reach that area."
	return ""


func step(state: BattleState) -> bool:
	var unit: Unit = state.get_unit(unit_id)
	unit.action_available = false
	unit.ready_attack = attack_index
	unit.ready_centre = centre
	state.note("%s readies an attack with %s." % [
		unit.display_name, unit.attacks[attack_index].display_name])
	return true
