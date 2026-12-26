class_name ResolveReactionCommand
extends Command
## Odpověď na dotaz, jestli reakci použít. Potom pokračuje přerušený příkaz.

var accept: bool


func _init(use_reaction: bool) -> void:
	accept = use_reaction


func validate(state: BattleState) -> String:
	return "" if state.is_paused() else "No reaction is waiting."


func step(state: BattleState) -> bool:
	state.answer_reaction(accept)
	return true
