extends GutTest
## Zajatci, poplach, výhra a prohra mise.

const DATA: MissionData = preload("res://data/missions/mission_01.tres")

var _state: BattleState
var _fighter: Unit
var _wizard: Unit


func before_each() -> void:
	var grid := Grid.new(Vector2i(12, 3))
	_state = BattleState.new(grid, 1)
	_state.mission = Mission.new()
	_state.mission.exit_cells = [Vector2i(0, 0), Vector2i(0, 1)]
	_fighter = _add(1, 0, Vector2i(2, 1))
	_wizard = _add(2, 0, Vector2i(3, 1))
	_wizard.captive = true
	_wizard.hostage = true
	_wizard.captive_deadline = 2
	_fighter.initiative_bonus = 100
	var guard: Unit = _add(3, 1, Vector2i(9, 1))
	guard.aware = false
	guard.group = 1


func _add(id: int, team: int, cell: Vector2i) -> Unit:
	var unit := Unit.new(id, "U%d" % id, team, cell, 6)
	unit.max_hp = 20
	unit.hp = 20
	_state.add_unit(unit)
	return unit


func _start() -> void:
	_state.apply(StartBattleCommand.new())
	while _state.current_unit() != _fighter:
		_state.apply(EndTurnCommand.new())


func test_captive_gets_no_turn_and_cant_be_attacked() -> void:
	_state.get_unit(3).aware = true
	_start()
	for i: int in 4:
		_state.apply(EndTurnCommand.new())
		assert_ne(_state.current_unit(), _wizard)
	assert_false(EnemyAI._targets(_state, _state.get_unit(3)).has(_wizard))


func test_free_takes_the_action() -> void:
	_start()
	assert_eq(_state.apply(FreeCommand.new(1, 2)), "")
	assert_false(_wizard.captive)
	assert_false(_fighter.action_available)


func test_free_needs_to_be_adjacent() -> void:
	_wizard.cell = Vector2i(5, 1)
	_start()
	assert_eq(_state.apply(FreeCommand.new(1, 2)), "Too far away.")


func test_captive_dies_after_the_deadline() -> void:
	_start()
	for i: int in 6:
		_state.apply(EndTurnCommand.new())
	assert_true(_wizard.dead)
	assert_eq(_state.winner(), 1)


func test_win_needs_everyone_at_the_exit() -> void:
	_start()
	_state.apply(FreeCommand.new(1, 2))
	assert_eq(_state.winner(), -1)
	_fighter.cell = Vector2i(0, 0)
	assert_eq(_state.winner(), -1)
	_wizard.cell = Vector2i(0, 1)
	assert_eq(_state.winner(), 0)


func test_stable_ally_is_carried_out() -> void:
	_start()
	_state.apply(FreeCommand.new(1, 2))
	_fighter.cell = Vector2i(0, 0)
	_wizard.cell = Vector2i(5, 1)
	_wizard.hp = 0
	assert_eq(_state.winner(), -1)
	_wizard.stable = true
	assert_eq(_state.winner(), 0)


func test_all_heroes_down_is_defeat() -> void:
	_fighter.hp = 0
	assert_eq(_state.winner(), 1)


func test_guard_notices_only_within_range() -> void:
	_start()
	assert_false(_state.get_unit(3).aware)
	_fighter.cell = Vector2i(3, 0)
	_state.update_alerts()
	assert_true(_state.get_unit(3).aware)


func test_guard_stays_unaware_in_the_dark() -> void:
	_state.grid.ambient = Vision.Light.DARK
	_start()
	_state.turn_index = _state.turn_order.find(3)
	assert_false(_state.get_unit(3).aware)
	assert_null(EnemyAI.next_command(_state))


func test_damage_alerts_the_whole_group() -> void:
	_state.grid.ambient = Vision.Light.DARK
	var friend: Unit = _add(4, 1, Vector2i(11, 1))
	friend.aware = false
	friend.group = 1
	_start()
	_state.damage(friend, 1, false)
	assert_true(_state.get_unit(3).aware)


func test_even_a_missed_attack_alerts() -> void:
	_state.grid.ambient = Vision.Light.DARK
	_start()
	var guard: Unit = _state.get_unit(3)
	guard.ac = 99
	var bow := AttackData.new()
	bow.die_size = 6
	bow.ranged = true
	bow.normal_range_ft = 150
	_fighter.attacks = [bow]
	assert_eq(_state.apply(AttackCommand.new(1, 3)), "")
	assert_true(guard.aware)


func test_captive_at_zero_hp_makes_death_saves() -> void:
	_state.get_unit(3).aware = true
	_wizard.death_saves = true
	_wizard.captive_deadline = 0
	_start()
	_state.damage(_wizard, 20, false)
	for i: int in 3:
		_state.apply(EndTurnCommand.new())
	assert_gt(_wizard.death_successes + _wizard.death_failures + _wizard.hp, 0)


func test_win_when_captives_free_and_enemies_dead() -> void:
	_start()
	_state.apply(FreeCommand.new(1, 2))
	_state.damage(_state.get_unit(3), 999, false)
	assert_eq(_state.winner(), 0)


func test_heroes_can_move_unnoticed_in_the_first_round() -> void:
	var state: BattleState = MissionLoader.create(DATA, 1)
	state.apply(StartBattleCommand.new())
	for unit: Unit in state.units.values():
		if unit.team != TestMap.HERO_TEAM or unit.captive:
			continue
		var quiet: int = 0
		for cell: Vector2i in Pathfinder.reachable(state, unit):
			if state.noticers(unit, cell).is_empty() and cell.y < unit.cell.y:
				quiet += 1
		assert_gt(quiet, 3, unit.display_name)


func test_mission_map_is_connected_and_starts_quiet() -> void:
	var state: BattleState = MissionLoader.create(DATA, 1)
	state.apply(StartBattleCommand.new())
	for unit: Unit in state.units.values():
		if unit.team == TestMap.ENEMY_TEAM:
			assert_false(unit.aware, "%s already sees the heroes" % unit.display_name)
			assert_gt(unit.group, 0, unit.display_name)
	var start: Vector2i = state.mission.exit_cells[0]
	var field: Dictionary = HeroAI._distances(state.grid, [start] as Array[Vector2i])
	for unit: Unit in state.units.values():
		assert_true(field.has(unit.cell), "%s is unreachable" % unit.display_name)


func test_no_auto_win_while_an_ally_is_dying() -> void:
	_wizard.captive = false
	_state.get_unit(3).dead = true
	_wizard.hp = 0
	assert_eq(_state.winner(), -1)
