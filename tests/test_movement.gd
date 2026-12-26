extends GutTest

var _grid: Grid
var _state: BattleState
var _hero: Unit


func before_each() -> void:
	_grid = Grid.new(Vector2i(10, 10))
	_state = BattleState.new(_grid)
	_hero = Unit.new(1, "Hero", 0, Vector2i(1, 1), 6)
	_state.add_unit(_hero)


func _move(cells: Array[Vector2i]) -> String:
	return _state.apply(MoveCommand.new(_hero.id, cells))


func test_diagonal_costs_one_square() -> void:
	assert_eq(_move([Vector2i(2, 2)]), "")
	assert_eq(_hero.cell, Vector2i(2, 2))
	assert_eq(_hero.movement_left, 5)


func test_difficult_terrain_costs_two() -> void:
	_grid.add_difficult(Vector2i(2, 1))
	assert_eq(_move([Vector2i(2, 1)]), "")
	assert_eq(_hero.movement_left, 4)


func test_cannot_enter_wall_or_leave_grid() -> void:
	_grid.add_wall(Vector2i(2, 1))
	assert_ne(_move([Vector2i(2, 1)]), "")
	assert_false(_grid.can_step(Vector2i(0, 0), Vector2i(-1, 0)))


func test_diagonal_cannot_cross_wall_corner() -> void:
	_grid.add_wall(Vector2i(2, 1))
	assert_ne(_move([Vector2i(2, 2)]), "")


func test_step_must_be_adjacent() -> void:
	assert_ne(_move([Vector2i(3, 1)]), "")


func test_passes_ally_but_cannot_end_there() -> void:
	_state.add_unit(Unit.new(2, "Ally", 0, Vector2i(2, 1), 6))
	assert_ne(_move([Vector2i(2, 1)]), "", "nesmí skončit na spojenci")
	assert_eq(_move([Vector2i(2, 1), Vector2i(3, 1)]), "")
	assert_eq(_hero.movement_left, 4, "pole spojence není těžký terén")


func test_cannot_pass_enemy() -> void:
	_state.add_unit(Unit.new(2, "Enemy", 1, Vector2i(2, 1), 6))
	assert_ne(_move([Vector2i(2, 1), Vector2i(3, 1)]), "")


func test_rejected_move_changes_nothing() -> void:
	var path: Array[Vector2i] = []
	for x: int in range(2, 9):
		path.append(Vector2i(x, 1))
	assert_ne(_move(path), "", "7 polí při rychlosti 6")
	assert_eq(_hero.cell, Vector2i(1, 1))
	assert_eq(_hero.movement_left, 6)


func test_move_can_be_split() -> void:
	assert_eq(_move([Vector2i(2, 1), Vector2i(3, 1)]), "")
	assert_eq(_move([Vector2i(4, 1)]), "")
	assert_eq(_hero.movement_left, 3)


func test_command_runs_one_square_per_step() -> void:
	var command := MoveCommand.new(_hero.id, [Vector2i(2, 1), Vector2i(3, 1)])
	assert_false(command.step(_state))
	assert_eq(_hero.cell, Vector2i(2, 1))
	assert_true(command.step(_state))


func test_refresh_restores_movement() -> void:
	_move([Vector2i(2, 1)])
	_state.apply(RefreshMovementCommand.new())
	assert_eq(_hero.movement_left, 6)


func test_reachable_respects_speed_on_open_field() -> void:
	_hero.movement_left = 1
	assert_eq(Pathfinder.reachable(_state, _hero).size(), 8)


func test_reachable_goes_around_wall() -> void:
	_grid.add_wall(Vector2i(2, 0))
	_grid.add_wall(Vector2i(2, 1))
	_grid.add_wall(Vector2i(2, 2))
	var paths: Dictionary = Pathfinder.reachable(_state, _hero)
	assert_true(paths.has(Vector2i(3, 1)))
	var path: Array[Vector2i] = paths[Vector2i(3, 1)]
	assert_eq(Pathfinder.path_cost(_state, _hero, path), 6, "rohy zdi se neřežou")
	assert_eq(_move(path), "")


func test_reachable_prefers_straight_path() -> void:
	var path: Array[Vector2i] = Pathfinder.reachable(_state, _hero)[Vector2i(4, 1)]
	assert_eq(path, [Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 1)] as Array[Vector2i])


func test_reachable_excludes_occupied_cells() -> void:
	_state.add_unit(Unit.new(2, "Ally", 0, Vector2i(2, 1), 6))
	var paths: Dictionary = Pathfinder.reachable(_state, _hero)
	assert_false(paths.has(Vector2i(2, 1)))
	assert_false(paths.has(_hero.cell))
