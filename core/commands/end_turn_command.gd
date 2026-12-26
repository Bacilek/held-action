class_name EndTurnCommand
extends Command
## Ukončí tah a začne tah další postavy v pořadí.


func validate(state: BattleState) -> String:
	if not state.is_started():
		return "The battle has not started."
	return "The battle is over." if state.winner() >= 0 else ""


func step(state: BattleState) -> bool:
	state.advance_turn()
	return true
