class_name EndTurnCommand
extends Command
## Ukončí tah a začne tah další postavy v pořadí.


func validate(state: BattleState) -> String:
	return "" if state.is_started() else "Boj ještě nezačal."


func step(state: BattleState) -> bool:
	state.turn_index = (state.turn_index + 1) % state.turn_order.size()
	if state.turn_index == 0:
		state.round_number += 1
	state.current_unit().start_turn()
	return true
