class_name SetCunningStrikeCommand
extends Command
## Rogue: který efekt Cunning Strike přidat k dalšímu Sneak Attack (stojí 1d6).

var unit_id: int
var strike: Unit.CunningStrike


func _init(changed_unit_id: int, new_strike: Unit.CunningStrike) -> void:
	unit_id = changed_unit_id
	strike = new_strike


func validate(state: BattleState) -> String:
	var unit: Unit = state.get_unit(unit_id)
	return "" if unit != null and unit.has("cunning_strike") else "No Cunning Strike."


func step(state: BattleState) -> bool:
	state.get_unit(unit_id).cunning_strike = strike
	return true
