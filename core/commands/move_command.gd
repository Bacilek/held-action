class_name MoveCommand
extends Command
## Pohyb po cestě (bez výchozího pole). Jeden krok = jedno pole.

var unit_id: int
var path: Array[Vector2i]
var _next: int = 0
var _left_checked: bool = false
## Pole, která postava cestou opustila.
var _left_cells: Array[Vector2i] = []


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
	if total > unit.movement_left + unit.free_movement:
		return "Not enough movement."
	var occupant: Unit = state.unit_at(from)
	if occupant != null and occupant != unit:
		return "Destination is occupied."
	return ""


## Před opuštěním pole se řeší opportunity attack, po vstupu Ready.
func step(state: BattleState) -> bool:
	var unit: Unit = state.get_unit(unit_id)
	if unit.is_down():
		_fall_back(state, unit)
		return true
	var cell: Vector2i = path[_next]
	if not _left_checked:
		_left_checked = true
		# Pohyb zdarma se čerpá první a nevyvolá opportunity attack.
		if unit.free_movement < state.enter_cost(unit, cell):
			state.queue_opportunity_attacks(unit, cell)
		if state.has_queued_reactions():
			return false
	var from: Vector2i = unit.cell
	var cost: int = state.enter_cost(unit, cell)
	var from_free: int = mini(unit.free_movement, cost)
	unit.free_movement -= from_free
	unit.movement_left -= cost - from_free
	unit.moved = true
	_left_cells.append(from)
	unit.cell = cell
	_left_checked = false
	_next += 1
	state.queue_ready_triggers(unit, from)
	state.entered(unit)
	if unit.is_down():
		_fall_back(state, unit)
		return true
	return _next >= path.size()


## Kdo padne na obsazeném poli, skončí na posledním volném poli cesty.
func _fall_back(state: BattleState, unit: Unit) -> void:
	while not unit.dead and state.shares_cell(unit) and not _left_cells.is_empty():
		unit.cell = _left_cells.pop_back()
