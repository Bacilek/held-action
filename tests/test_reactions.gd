extends GutTest

var _state: BattleState
var _hero: Unit
var _enemy: Unit


func before_each() -> void:
	_state = BattleState.new(Grid.new(Vector2i(12, 6)), 3)
	_hero = _add(1, 0, Vector2i(2, 2))
	_hero.initiative_bonus = 100
	_hero.attacks = [_attack(false), _attack(true)]
	_enemy = _add(2, 1, Vector2i(3, 2))
	_enemy.attacks = [_attack(false)]
	_state.apply(StartBattleCommand.new())


func _add(id: int, team: int, cell: Vector2i) -> Unit:
	var unit := Unit.new(id, "U%d" % id, team, cell, 6)
	unit.max_hp = 100
	unit.hp = 100
	unit.ac = -100
	_state.add_unit(unit)
	return unit


func _attack(ranged: bool) -> AttackData:
	var attack := AttackData.new()
	attack.display_name = "Test"
	attack.to_hit = 100
	attack.die_size = 1
	attack.ranged = ranged
	attack.normal_range_ft = 80 if ranged else 5
	return attack


## Hrdina odejde od nepřítele.
func _walk_away() -> String:
	return _state.apply(MoveCommand.new(1, [Vector2i(1, 2), Vector2i(0, 2)]))


func _mode(unit: Unit, mode: Reaction.Mode) -> void:
	for type: Reaction.Type in unit.reaction_modes:
		unit.reaction_modes[type] = mode


func test_opportunity_attack_asks_and_interrupts_movement() -> void:
	assert_eq(_walk_away(), "")
	assert_true(_state.is_paused())
	assert_eq(_hero.cell, Vector2i(2, 2), "útok přijde před opuštěním dosahu")
	assert_ne(_state.apply(EndTurnCommand.new()), "")
	assert_eq(_state.apply(ResolveReactionCommand.new(true)), "")
	assert_lt(_hero.hp, 100)
	assert_false(_enemy.reaction_available)
	assert_eq(_hero.cell, Vector2i(0, 2), "pohyb pokračuje")


func test_declined_reaction_is_kept() -> void:
	_walk_away()
	_state.apply(ResolveReactionCommand.new(false))
	assert_eq(_hero.hp, 100)
	assert_true(_enemy.reaction_available)


func test_auto_and_never() -> void:
	_mode(_enemy, Reaction.Mode.AUTO)
	_walk_away()
	assert_false(_state.is_paused())
	assert_lt(_hero.hp, 100)
	before_each()
	_mode(_enemy, Reaction.Mode.NEVER)
	_walk_away()
	assert_false(_state.is_paused())
	assert_eq(_hero.hp, 100)


func test_disengage_prevents_opportunity_attack() -> void:
	assert_eq(_state.apply(DisengageCommand.new(1)), "")
	_walk_away()
	assert_false(_state.is_paused())


func test_moving_within_reach_does_not_provoke() -> void:
	_state.apply(MoveCommand.new(1, [Vector2i(2, 1)]))
	assert_false(_state.is_paused())


func test_downed_mover_stops() -> void:
	_mode(_enemy, Reaction.Mode.AUTO)
	_hero.hp = 1
	_hero.death_saves = true
	_enemy.attacks[0].damage_bonus = 5
	_walk_away()
	assert_eq(_hero.cell, Vector2i(2, 2))
	assert_true(_hero.is_down())


func _ready_then_enemy_turn(centre: Vector2i) -> void:
	_enemy.cell = Vector2i(9, 2)
	_mode(_hero, Reaction.Mode.AUTO)
	assert_eq(_state.apply(ReadyCommand.new(1, 1, centre)), "")
	_state.apply(EndTurnCommand.new())


func test_ready_triggers_once_when_enemy_enters_area() -> void:
	_ready_then_enemy_turn(Vector2i(6, 2))
	_state.apply(MoveCommand.new(2, [Vector2i(8, 2)]))
	assert_eq(_enemy.hp, 100, "ještě není v oblasti")
	_state.apply(MoveCommand.new(2, [Vector2i(7, 2), Vector2i(6, 2), Vector2i(5, 2)]))
	assert_eq(_enemy.hp, 99)
	assert_false(_hero.reaction_available)
	assert_eq(_hero.ready_attack, -1)


func test_ready_expires_on_own_turn() -> void:
	_ready_then_enemy_turn(Vector2i(6, 2))
	_state.apply(EndTurnCommand.new())
	assert_eq(_hero.ready_attack, -1)


func test_ready_needs_reachable_area() -> void:
	assert_ne(_state.apply(ReadyCommand.new(1, 0, Vector2i(9, 2))), "")
	assert_true(_hero.action_available)


func test_ranges_are_shortened_but_reach_is_not() -> void:
	assert_eq(_attack(true).normal_squares(), 8)
	assert_eq(_attack(false).normal_squares(), 1)


func test_low_obstacle_blocks_movement_and_gives_half_cover() -> void:
	_enemy.cell = Vector2i(7, 2)
	_state.grid.add_low(Vector2i(6, 2))
	assert_false(_state.grid.can_step(Vector2i(5, 2), Vector2i(6, 2)))
	var preview: AttackRules.Preview = AttackRules.preview(_state, _hero, _enemy, _hero.attacks[1])
	assert_eq(preview.cover, LineOfSight.Cover.HALF)
	assert_eq(AttackRules.preview(_state, _enemy, _hero, _hero.attacks[1]).cover,
		LineOfSight.Cover.NONE, "překážka hned u útočníka nevadí")


func test_falling_on_ally_returns_to_last_free_cell() -> void:
	_mode(_enemy, Reaction.Mode.AUTO)
	_hero.hp = 1
	_hero.death_saves = true
	_enemy.attacks[0].damage_bonus = 5
	_hero.cell = Vector2i(1, 1)
	_add(3, 0, Vector2i(2, 1))
	_enemy.cell = Vector2i(3, 1)
	_state.apply(MoveCommand.new(1, [Vector2i(2, 1), Vector2i(1, 0)]))
	assert_true(_hero.is_down())
	assert_eq(_hero.cell, Vector2i(1, 1))


func test_ready_hit_on_ally_cell_returns_to_last_free_cell() -> void:
	_enemy.cell = Vector2i(4, 1)
	_mode(_enemy, Reaction.Mode.AUTO)
	_hero.cell = Vector2i(0, 1)
	_hero.hp = 1
	_hero.death_saves = true
	_enemy.attacks[0].damage_bonus = 5
	_add(3, 0, Vector2i(3, 1))
	_enemy.ready_attack = 0
	_enemy.ready_centre = Vector2i(4, 1)
	_state.apply(MoveCommand.new(1, [Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(3, 0)]))
	assert_true(_hero.is_down())
	assert_eq(_hero.cell, Vector2i(2, 1))


func test_any_reaction_ends_ready() -> void:
	assert_eq(_state.apply(ReadyCommand.new(1, 1, Vector2i(9, 2))), "")
	_mode(_hero, Reaction.Mode.AUTO)
	_state.apply(EndTurnCommand.new())
	_state.apply(MoveCommand.new(2, [Vector2i(4, 2)]))
	assert_false(_hero.reaction_available)
	assert_eq(_hero.ready_attack, -1)


func test_declined_ready_trigger_keeps_ready() -> void:
	_enemy.cell = Vector2i(9, 2)
	assert_eq(_state.apply(ReadyCommand.new(1, 1, Vector2i(6, 2))), "")
	_state.apply(EndTurnCommand.new())
	_state.apply(MoveCommand.new(2, [Vector2i(8, 2), Vector2i(7, 2)]))
	assert_true(_state.is_paused())
	_state.apply(ResolveReactionCommand.new(false))
	assert_eq(_hero.ready_attack, 1)
	assert_true(_hero.reaction_available)


func test_set_reaction_mode() -> void:
	assert_eq(_state.apply(SetReactionModeCommand.new(
		2, Reaction.Type.OPPORTUNITY, Reaction.Mode.NEVER)), "")
	assert_eq(_enemy.reaction_modes[Reaction.Type.OPPORTUNITY], Reaction.Mode.NEVER)
	assert_eq(_enemy.reaction_modes[Reaction.Type.READY], Reaction.Mode.ASK)
	assert_ne(_state.apply(SetReactionModeCommand.new(
		99, Reaction.Type.READY, Reaction.Mode.AUTO)), "")


func test_obstacle_next_to_both_gives_cover() -> void:
	_enemy.cell = Vector2i(4, 2)
	_state.grid.add_low(Vector2i(3, 2))
	assert_eq(AttackRules.preview(_state, _hero, _enemy, _hero.attacks[1]).cover,
		LineOfSight.Cover.HALF)
