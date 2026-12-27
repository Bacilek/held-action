extends GutTest

var _state: BattleState
var _hero: Unit
var _enemy: Unit


func before_each() -> void:
	_state = BattleState.new(Grid.new(Vector2i(30, 5)), 7)
	_hero = _add(1, 0, Vector2i(1, 1), 20)
	_hero.death_saves = true
	_hero.initiative_bonus = 100
	_enemy = _add(2, 1, Vector2i(2, 1), 10)
	_hero.attacks = [_attack(100), _attack(100, true)]
	_enemy.attacks = [_attack(100)]
	_state.apply(StartBattleCommand.new())


func _add(id: int, team: int, cell: Vector2i, hp: int) -> Unit:
	var unit := Unit.new(id, "U%d" % id, team, cell, 6)
	unit.max_hp = hp
	unit.hp = hp
	_state.add_unit(unit)
	return unit


func _attack(to_hit: int, ranged: bool = false) -> AttackData:
	var attack := AttackData.new()
	attack.display_name = "Test"
	attack.to_hit = to_hit
	attack.die_size = 1
	attack.damage_bonus = 2
	attack.damage_type = "Slashing"
	attack.ranged = ranged
	attack.normal_range_ft = 40 if ranged else 5
	attack.long_range_ft = 80 if ranged else 0
	return attack


func _preview(index: int = 0) -> AttackRules.Preview:
	return AttackRules.preview(_state, _hero, _enemy, _hero.attacks[index])


func test_natural_one_misses_and_twenty_hits() -> void:
	assert_false(AttackRules.is_hit(1, 100, 10))
	assert_true(AttackRules.is_hit(20, -100, 10))
	assert_true(AttackRules.is_hit(10, 5, 15))
	assert_false(AttackRules.is_hit(9, 5, 15))


func test_hit_chance() -> void:
	assert_almost_eq(AttackRules.hit_chance(5, 15, 0), 0.55, 0.001)
	assert_almost_eq(AttackRules.hit_chance(5, 15, 1), 0.7975, 0.001)
	assert_almost_eq(AttackRules.hit_chance(5, 15, -1), 0.3025, 0.001)


func test_attack_deals_damage_and_uses_action() -> void:
	_enemy.ac = -100
	assert_eq(_state.apply(AttackCommand.new(1, 2)), "")
	assert_between(_enemy.hp, 6, 7, "3 damage, or 4 on a crit")
	assert_false(_hero.action_available)
	assert_ne(_state.apply(AttackCommand.new(1, 2)), "")


func test_melee_needs_reach_ranged_needs_long_range() -> void:
	_enemy.cell = Vector2i(3, 1)
	assert_false(_preview(0).in_range)
	assert_true(_preview(1).in_range)
	assert_eq(_preview(1).mode, 0)
	_enemy.cell = Vector2i(7, 1)
	assert_eq(_preview(1).mode, -1, "long range")
	_enemy.cell = Vector2i(10, 1)
	assert_false(_preview(1).in_range)


func test_ranged_next_to_enemy_has_disadvantage() -> void:
	assert_eq(_preview(1).mode, -1)
	assert_eq(_preview(0).mode, 0)


func test_dodge_gives_disadvantage_until_own_turn() -> void:
	_enemy.dodging = true
	assert_eq(_preview().mode, -1)
	_enemy.start_turn()
	assert_eq(_preview().mode, 0)
	assert_eq(_state.apply(DodgeCommand.new(1)), "")
	assert_true(_hero.dodging)
	assert_false(_hero.action_available)


func test_unconscious_target() -> void:
	_enemy.hp = 0
	_enemy.prone = true
	assert_eq(_preview().mode, 1)
	assert_true(_preview().auto_crit)
	_enemy.cell = Vector2i(4, 1)
	assert_eq(_preview(1).mode, 0, "advantage and disadvantage cancel")
	assert_false(_preview(1).auto_crit)


func test_vulnerability_and_immunity() -> void:
	_enemy.vulnerabilities = ["Bludgeoning"]
	_enemy.immunities = ["Poison"]
	assert_eq(_enemy.modify_damage(5, "Bludgeoning"), 10)
	assert_eq(_enemy.modify_damage(5, "Poison"), 0)
	assert_eq(_enemy.modify_damage(5, "Slashing"), 5)


func test_monster_dies_at_zero_and_team_wins() -> void:
	_state.damage(_enemy, 10, false)
	assert_true(_enemy.dead)
	assert_null(_state.unit_at(Vector2i(2, 1)))
	assert_eq(_state.winner(), 0)
	assert_ne(_state.apply(EndTurnCommand.new()), "")


func test_hero_falls_unconscious() -> void:
	_state.damage(_hero, 25, false)
	assert_false(_hero.dead)
	assert_true(_hero.is_down())
	assert_true(_hero.prone)
	assert_ne(_state.apply(MoveCommand.new(1, [Vector2i(0, 1)])), "")


func test_massive_damage_kills() -> void:
	_state.damage(_hero, 40, false)
	assert_true(_hero.dead)


func test_damage_at_zero_adds_failures() -> void:
	_state.damage(_hero, 20, false)
	_state.damage(_hero, 1, false)
	assert_eq(_hero.death_failures, 1)
	_state.damage(_hero, 1, true)
	assert_true(_hero.dead)


func test_death_saves() -> void:
	_state.damage(_hero, 20, false)
	_state.death_save(_hero, 10)
	_state.death_save(_hero, 9)
	assert_eq([_hero.death_successes, _hero.death_failures], [1, 1])
	_state.death_save(_hero, 15)
	_state.death_save(_hero, 15)
	assert_true(_hero.stable)


func test_death_save_one_and_twenty() -> void:
	_state.damage(_hero, 20, false)
	_state.death_save(_hero, 1)
	assert_eq(_hero.death_failures, 2)
	_state.death_save(_hero, 20)
	assert_eq(_hero.hp, 1)
	assert_eq(_hero.death_failures, 0)
	assert_true(_hero.prone)


func test_turn_of_downed_hero_rolls_death_save() -> void:
	_add(3, 0, Vector2i(9, 3), 10)
	_state.turn_order.append(3)
	_state.damage(_hero, 20, false)
	_state.apply(EndTurnCommand.new())
	while _state.current_unit() != _hero:
		_state.apply(EndTurnCommand.new())
	assert_true(_state.log[-1].plain().contains("death save"))


func test_dead_and_stable_are_skipped() -> void:
	_add(3, 0, Vector2i(9, 3), 10)
	_state.turn_order.append(3)
	_hero.hp = 0
	_hero.stable = true
	for i: int in 4:
		_state.apply(EndTurnCommand.new())
		assert_ne(_state.current_unit(), _hero)


func test_passing_downed_enemy_is_difficult() -> void:
	_enemy.hp = 0
	assert_eq(_state.enter_cost(_hero, _enemy.cell), 2)


func test_prone_crawls_and_stands_up() -> void:
	_hero.prone = true
	assert_eq(_state.enter_cost(_hero, Vector2i(0, 1)), 2)
	assert_eq(_state.apply(StandUpCommand.new(1)), "")
	assert_false(_hero.prone)
	assert_eq(_hero.movement_left, 3)


func test_attack_log_shows_totals_with_breakdown() -> void:
	_enemy.ac = -100
	_enemy.hp = 100
	_state.apply(AttackCommand.new(1, 2))
	var values: Array = _state.log[-1].parts.filter(func(part: Variant) -> bool: return part is Array)
	assert_eq(values.size(), 2)
	assert_string_contains(values[0][1], "+100 attack bonus")
	assert_string_contains(values[1][1], "d1: 1")
	assert_eq(int(values[1][0]), 100 - _enemy.hp)


func test_wall_gives_total_cover_and_blocks_attack() -> void:
	_enemy.cell = Vector2i(5, 1)
	for y: int in 5:
		_state.grid.add_wall(Vector2i(3, y))
	assert_eq(_preview(1).cover, LineOfSight.Cover.TOTAL)
	assert_almost_eq(_preview(1).blocked_at.x, 2.5, 0.001)
	assert_ne(_state.apply(AttackCommand.new(1, 2, 1)), "")
	assert_true(_hero.action_available)


func test_open_line_has_no_cover() -> void:
	_enemy.cell = Vector2i(5, 3)
	assert_eq(_preview(1).cover, LineOfSight.Cover.NONE)


func test_wall_corner_gives_partial_cover() -> void:
	_enemy.cell = Vector2i(5, 2)
	_state.grid.add_wall(Vector2i(4, 2))
	var cover: LineOfSight.Cover = _preview(1).cover
	assert_between(cover, LineOfSight.Cover.HALF, LineOfSight.Cover.THREE_QUARTERS)
	assert_eq(_preview(1).target_ac, _enemy.ac + LineOfSight.AC_BONUS[cover])


func test_creature_in_the_way_gives_half_cover() -> void:
	_enemy.cell = Vector2i(5, 1)
	var other: Unit = _add(3, 0, Vector2i(3, 1), 10)
	assert_eq(_preview(1).cover, LineOfSight.Cover.HALF)
	assert_eq(_preview(1).target_ac, _enemy.ac + 2)
	other.hp = 0
	assert_eq(_preview(1).cover, LineOfSight.Cover.NONE, "ležící nekryje")


func test_enemy_behind_walls_does_not_hinder_ranged() -> void:
	_enemy.cell = Vector2i(2, 2)
	assert_true(_state.has_active_enemy_within(_hero, 1))
	_state.grid.add_wall(Vector2i(2, 1))
	_state.grid.add_wall(Vector2i(1, 2))
	assert_false(_state.has_active_enemy_within(_hero, 1))


func test_adjacent_diagonal_ignores_a_single_wall_corner() -> void:
	_state.grid.add_wall(Vector2i(1, 3))
	var sight: LineOfSight.Result = LineOfSight.check(_state.grid, Vector2i(2, 3), Vector2i(1, 4))
	assert_eq(sight.cover, LineOfSight.Cover.NONE)
	_state.grid.add_wall(Vector2i(2, 4))
	sight = LineOfSight.check(_state.grid, Vector2i(2, 3), Vector2i(1, 4))
	assert_eq(sight.cover, LineOfSight.Cover.TOTAL)


func test_sight_starts_in_the_middle_of_the_attacker() -> void:
	_state.grid.add_wall(Vector2i(4, 2))
	var sight: LineOfSight.Result = LineOfSight.check(_state.grid, Vector2i(2, 2), Vector2i(5, 1))
	assert_eq(sight.origin, Vector2(2, 2))
	assert_eq(LineOfSight.first_wall_hit(_state.grid, sight.origin, sight.aim), Vector2.INF,
		"čára k viditelnému bodu nevede zdí")


func test_resistance_halves_and_extra_damage_is_added() -> void:
	_enemy.resistances = ["Necrotic"]
	assert_eq(_enemy.modify_damage(7, "Necrotic"), 3)
	var attack: AttackData = load("res://data/wight.tres").attacks[0]
	for i: int in 30:
		var before: int = _enemy.hp
		AttackCommand.resolve(_state, _hero, _enemy, attack)
		if _enemy.hp < before:
			assert_string_contains(_state.log[-1].plain(), "Necrotic")
			return
	fail_test("žádný zásah")


func test_lean_around_the_end_of_a_wall() -> void:
	# Zeď nad střelcem končí vpravo: vykloní se o pole doprava a vidí nahoru.
	var grid := Grid.new(Vector2i(8, 8))
	grid.add_wall(Vector2i(2, 4))
	grid.add_wall(Vector2i(1, 4))
	var from := Vector2i(2, 5)
	var to := Vector2i(2, 1)
	assert_eq(LineOfSight.check(grid, from, to, false).cover, LineOfSight.Cover.TOTAL)
	var sight: LineOfSight.Result = LineOfSight.check(grid, from, to)
	assert_ne(sight.cover, LineOfSight.Cover.TOTAL)
	assert_eq(sight.from_cell, Vector2i(3, 5))
	# Zpátky to platí taky.
	assert_ne(LineOfSight.check(grid, to, from).cover, LineOfSight.Cover.TOTAL)


func test_no_lean_in_the_middle_of_a_wall() -> void:
	var grid := Grid.new(Vector2i(8, 8))
	for x: int in range(0, 8):
		grid.add_wall(Vector2i(x, 4))
	assert_eq(LineOfSight.check(grid, Vector2i(3, 5), Vector2i(3, 1)).cover, LineOfSight.Cover.TOTAL)


func test_corpse_does_not_block_movement() -> void:
	_enemy.hp = 0
	_enemy.dead = true
	assert_null(_state.unit_at(_enemy.cell))
	assert_eq(_state.enter_cost(_hero, _enemy.cell), 1)

