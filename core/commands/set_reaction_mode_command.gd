class_name SetReactionModeCommand
extends Command
## Nastaví, jestli se hra na reakci ptá, použije ji sama, nebo nikdy.

var unit_id: int
var type: Reaction.Type
var mode: Reaction.Mode


func _init(changed_unit_id: int, reaction_type: Reaction.Type, new_mode: Reaction.Mode) -> void:
	unit_id = changed_unit_id
	type = reaction_type
	mode = new_mode


func validate(state: BattleState) -> String:
	return "" if state.get_unit(unit_id) != null else "Unknown unit."


func step(state: BattleState) -> bool:
	state.get_unit(unit_id).reaction_modes[type] = mode
	return true
