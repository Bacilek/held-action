extends GutTest

var _state: BattleState


func before_each() -> void:
	_state = BattleState.new(Grid.new(Vector2i(10, 10)), 42)


func _add(id: int, team: int, bonus: int, group: String = "") -> Unit:
	var unit := Unit.new(id, "U%d" % id, team, Vector2i(id, 0), 6)
	unit.initiative_bonus = bonus
	unit.initiative_group = group
	_state.add_unit(unit)
	return unit


func _start() -> void:
	assert_eq(_state.apply(StartBattleCommand.new()), "")


func test_initiative_is_d20_plus_bonus() -> void:
	var unit: Unit = _add(1, 0, 3)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	_start()
	assert_eq(unit.initiative, rng.randi_range(1, 20) + 3)


func test_order_is_from_highest() -> void:
	_add(1, 0, 0)
	_add(2, 0, 100)
	_add(3, 1, 50)
	_start()
	assert_eq(_state.turn_order, [2, 3, 1] as Array[int])


func test_identical_monsters_share_roll() -> void:
	var first: Unit = _add(1, 1, 3, "skeleton")
	var second: Unit = _add(2, 1, 3, "skeleton")
	_start()
	assert_eq(first.initiative, second.initiative)


func test_same_seed_gives_same_order() -> void:
	for i: int in range(1, 7):
		_add(i, 0, 0)
	_start()
	var first: Array[int] = _state.turn_order.duplicate()
	before_each()
	for i: int in range(1, 7):
		_add(i, 0, 0)
	_start()
	assert_eq(_state.turn_order, first)


func test_tie_is_decided_by_random_tiebreak() -> void:
	var units: Array[Unit] = [_add(1, 1, 2), _add(2, 0, 9), _add(3, 1, 5)]
	for unit: Unit in units:
		unit.initiative = 10
		unit.initiative_tiebreak = [5, 1, 9][unit.id - 1]
	units.sort_custom(StartBattleCommand._acts_before)
	assert_eq(units.map(func(unit: Unit) -> int: return unit.id), [3, 1, 2])


func test_cannot_start_twice() -> void:
	_add(1, 0, 0)
	_start()
	assert_ne(_state.apply(StartBattleCommand.new()), "")


func test_only_current_unit_acts() -> void:
	_add(1, 0, 100)
	var other: Unit = _add(2, 0, 0)
	_start()
	assert_ne(_state.apply(MoveCommand.new(other.id, [Vector2i(2, 1)])), "")
	assert_ne(_state.apply(DashCommand.new(other.id)), "")
	assert_eq(other.cell, Vector2i(2, 0))
	assert_true(other.action_available)


func test_no_move_before_start() -> void:
	var unit: Unit = _add(1, 0, 0)
	assert_ne(_state.apply(MoveCommand.new(unit.id, [Vector2i(1, 1)])), "")
	assert_ne(_state.apply(EndTurnCommand.new()), "")


func test_end_turn_advances_and_counts_rounds() -> void:
	_add(1, 0, 100)
	_add(2, 0, 0)
	_start()
	assert_eq(_state.round_number, 1)
	_state.apply(EndTurnCommand.new())
	assert_eq(_state.current_unit().id, 2)
	assert_eq(_state.round_number, 1)
	_state.apply(EndTurnCommand.new())
	assert_eq(_state.current_unit().id, 1)
	assert_eq(_state.round_number, 2)


func test_dash_adds_speed_once() -> void:
	var unit: Unit = _add(1, 0, 0)
	_start()
	_state.apply(MoveCommand.new(1, [Vector2i(1, 1)]))
	assert_eq(_state.apply(DashCommand.new(1)), "")
	assert_eq(unit.movement_left, 11)
	assert_false(unit.action_available)
	assert_ne(_state.apply(DashCommand.new(1)), "")


func test_new_turn_restores_economy() -> void:
	var unit: Unit = _add(1, 0, 0)
	_start()
	_state.apply(DashCommand.new(1))
	unit.bonus_action_available = false
	unit.reaction_available = false
	_state.apply(EndTurnCommand.new())
	assert_eq(unit.movement_left, 6)
	assert_true(unit.action_available)
	assert_true(unit.bonus_action_available)
	assert_true(unit.reaction_available)
