class_name RefreshMovementCommand
extends Command
## Obnoví pohyb všem. Dočasné, v milníku 2 ho nahradí začátek tahu.


func step(state: BattleState) -> bool:
	for unit: Unit in state.units.values():
		unit.movement_left = unit.speed
	return true
