class_name FreeCommand
extends Command
## Osvobození zajatce vedle sebe. Podle SRD akce Utilize.

var unit_id: int
var captive_id: int


func _init(rescuer_id: int, freed_id: int) -> void:
	unit_id = rescuer_id
	captive_id = freed_id


func validate(state: BattleState) -> String:
	var error: String = state.check_actor(unit_id)
	if not error.is_empty():
		return error
	var unit: Unit = state.get_unit(unit_id)
	var captive: Unit = state.get_unit(captive_id)
	if captive == null or not captive.captive or captive.dead or captive.team != unit.team:
		return "Nobody to free."
	if AttackRules.distance(unit.cell, captive.cell) > 1:
		return "Too far away."
	if not unit.action_available:
		return "Action already used."
	return ""


func step(state: BattleState) -> bool:
	var unit: Unit = state.get_unit(unit_id)
	var captive: Unit = state.get_unit(captive_id)
	unit.action_available = false
	captive.captive = false
	captive.captive_deadline = 0
	# Do svého tahu má jen reakci.
	captive.start_turn()
	state.note("%s frees %s." % [unit.display_name, captive.display_name])
	return true
