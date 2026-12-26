class_name MoveCommand
extends Command
## Pohyb po cestě (bez výchozího pole). Jeden krok = jedno pole.

var unit_id: int
var path: Array[Vector2i]
var _next: int = 0


func _init(moving_unit_id: int, cells: Array[Vector2i]) -> void:
	unit_id = moving_unit_id
	path = cells


func validate(state: BattleState) -> String:
	var unit: Unit = state.get_unit(unit_id)
	if unit == null:
		return "Neznámá postava."
	if state.current_unit() != unit:
		return "Postava není na tahu."
	if path.is_empty():
		return "Prázdná cesta."
	var from: Vector2i = unit.cell
	var total: int = 0
	for cell: Vector2i in path:
		if not state.grid.can_step(from, cell):
			return "Tudy se jít nedá."
		var cost: int = state.enter_cost(unit, cell)
		if cost < 0:
			return "V cestě stojí nepřítel."
		total += cost
		from = cell
	if total > unit.movement_left:
		return "Nedostatek pohybu."
	var occupant: Unit = state.unit_at(from)
	if occupant != null and occupant != unit:
		return "Cílové pole je obsazené."
	return ""


func step(state: BattleState) -> bool:
	var unit: Unit = state.get_unit(unit_id)
	var cell: Vector2i = path[_next]
	unit.movement_left -= state.enter_cost(unit, cell)
	unit.cell = cell
	_next += 1
	return _next >= path.size()
