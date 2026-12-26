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
	var error: String = state.check_actor(unit_id)
	if not error.is_empty():
		return error
	var unit: Unit = state.get_unit(unit_id)
	if path.is_empty():
		return "Empty path."
	var from: Vector2i = unit.cell
	var total: int = 0
	for cell: Vector2i in path:
		if not state.grid.can_step(from, cell):
			return "Can't move that way."
		var cost: int = state.enter_cost(unit, cell)
		if cost < 0:
			return "An enemy is in the way."
		total += cost
		from = cell
	if total > unit.movement_left:
		return "Not enough movement."
	var occupant: Unit = state.unit_at(from)
	if occupant != null and occupant != unit:
		return "Destination is occupied."
	return ""


func step(state: BattleState) -> bool:
	var unit: Unit = state.get_unit(unit_id)
	var cell: Vector2i = path[_next]
	unit.movement_left -= state.enter_cost(unit, cell)
	unit.cell = cell
	_next += 1
	return _next >= path.size()
