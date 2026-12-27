class_name SecondWindCommand
extends Command
## Fighter: bonus action, vyléčí 1d10 + level (5) a dá pohyb zdarma (Tactical Shift).

var unit_id: int


func _init(acting_unit_id: int) -> void:
	unit_id = acting_unit_id


func validate(state: BattleState) -> String:
	var error: String = state.check_actor(unit_id)
	if not error.is_empty():
		return error
	var unit: Unit = state.get_unit(unit_id)
	if not unit.has("second_wind") or unit.second_wind_uses <= 0:
		return "No Second Wind left."
	if not unit.bonus_action_available:
		return "Bonus action already used."
	return ""


func step(state: BattleState) -> bool:
	var unit: Unit = state.get_unit(unit_id)
	unit.bonus_action_available = false
	unit.second_wind_uses -= 1
	var rolled: int = state.roll(10)
	state.heal(unit, rolled + 5)
	state.note("%s uses Second Wind: heals " % unit.display_name).add_value(rolled + 5,
		"1d10: %d\n+5 Fighter level" % rolled)
	if unit.has("tactical_shift"):
		unit.free_movement += unit.half_speed()
		state.note("Tactical Shift: %d ft of free movement, no opportunity attacks." % [
			unit.half_speed() * 5])
	return true
