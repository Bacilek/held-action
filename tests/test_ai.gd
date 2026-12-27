extends GutTest
## AI nepřátel používá stejné příkazy jako hráč.

var _state: BattleState
var _ai: Unit
var _hero: Unit


func _setup(ai_cell: Vector2i, hero_cell: Vector2i, size: Vector2i = Vector2i(20, 8)) -> void:
	_state = BattleState.new(Grid.new(size), 3)
	_ai = _add(1, 1, ai_cell)
	_ai.initiative_bonus = 100
	_ai.attacks = [_attack(false)]
	_hero = _add(2, 0, hero_cell)
	_state.apply(StartBattleCommand.new())


func _add(id: int, team: int, cell: Vector2i) -> Unit:
	var unit := Unit.new(id, "U%d" % id, team, cell, 6)
	unit.max_hp = 30
	unit.hp = 30
	unit.ac = 10
	_state.add_unit(unit)
	return unit


func _attack(ranged: bool) -> AttackData:
	var attack := AttackData.new()
	attack.display_name = "Bow" if ranged else "Sword"
	attack.to_hit = 5
	attack.die_size = 6
	attack.ranged = ranged
	attack.normal_range_ft = 80 if ranged else 5
	return attack


## Odehraje celý tah AI a vrátí jména příkazů.
func _play() -> Array[String]:
	var done: Array[String] = []
	for i: int in 10:
		var command: Command = EnemyAI.next_command(_state)
		if command == null:
			return done
		assert_eq(_state.apply(command), "", "AI dává jen platné příkazy")
		done.append((command.get_script() as Script).get_global_name())
	fail_test("tah nekončí")
	return done


func test_attacks_adjacent_enemy() -> void:
	_setup(Vector2i(3, 3), Vector2i(4, 3))
	assert_eq(_play(), ["AttackCommand"] as Array[String])


func test_moves_into_reach_and_attacks() -> void:
	_setup(Vector2i(2, 3), Vector2i(6, 3))
	assert_eq(_play(), ["MoveCommand", "AttackCommand"] as Array[String])
	assert_eq(AttackRules.distance(_ai.cell, _hero.cell), 1)


func test_dashes_when_far() -> void:
	_setup(Vector2i(0, 3), Vector2i(19, 3))
	assert_eq(_play(), ["DashCommand", "MoveCommand"] as Array[String])
	assert_eq(_ai.cell.x, 12)


func test_ignores_downed_hero() -> void:
	_setup(Vector2i(3, 3), Vector2i(4, 3))
	var second: Unit = _add(3, 0, Vector2i(8, 3))
	_hero.hp = 0
	_play()
	assert_eq(AttackRules.distance(_ai.cell, second.cell), 1)


func test_prefers_the_weaker_target() -> void:
	_setup(Vector2i(3, 3), Vector2i(4, 3))
	var weak: Unit = _add(3, 0, Vector2i(2, 3))
	weak.hp = 2
	var command := EnemyAI.next_command(_state) as AttackCommand
	assert_eq(command.target_id, weak.id)


func test_archer_shoots_from_where_it_stands_or_better() -> void:
	_setup(Vector2i(2, 3), Vector2i(7, 3))
	_ai.attacks = [_attack(false), _attack(true)]
	_ai.speed = 0
	_ai.movement_left = 0
	var command := EnemyAI.next_command(_state) as AttackCommand
	assert_eq(command.attack_index, 1)


func test_thinking_does_not_change_the_state() -> void:
	_setup(Vector2i(2, 3), Vector2i(6, 3))
	EnemyAI.next_command(_state)
	assert_eq(_ai.cell, Vector2i(2, 3))
	assert_true(_ai.action_available)


## Celé souboje AI proti AI na zkušební mapě: musí skončit a příkazy musí projít.
func test_full_battles_finish() -> void:
	for rng_seed: int in range(1, 6):
		var result: Dictionary = AIBattle.run(rng_seed)
		assert_eq(result.invalid, "", "seed %d" % rng_seed)
		assert_gte(result.winner, 0, "seed %d skončí" % rng_seed)


func test_archer_stays_put_after_shooting() -> void:
	_setup(Vector2i(2, 3), Vector2i(7, 3))
	_ai.attacks = [_attack(true)]
	assert_eq(_play(), ["AttackCommand"] as Array[String])
	assert_eq(_ai.cell, Vector2i(2, 3))

