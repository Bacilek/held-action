extends GutTest
## Class features, Weapon Mastery a species (level 5).

var _state: BattleState
var _hero: Unit
var _enemy: Unit


func before_each() -> void:
	_setup(3)


func _setup(rng_seed: int) -> void:
	_state = BattleState.new(Grid.new(Vector2i(12, 6)), rng_seed)
	_hero = _add(1, 0, Vector2i(2, 2))
	_hero.initiative_bonus = 100
	_hero.attacks = [_attack()]
	_enemy = _add(2, 1, Vector2i(3, 2))
	_enemy.attacks = [_attack()]
	_state.apply(StartBattleCommand.new())


func _add(id: int, team: int, cell: Vector2i) -> Unit:
	var unit := Unit.new(id, "U%d" % id, team, cell, 6)
	unit.max_hp = 100
	unit.hp = 100
	unit.ac = -100
	_state.add_unit(unit)
	return unit


func _attack(mastery: String = "", ranged: bool = false) -> AttackData:
	var attack := AttackData.new()
	attack.display_name = "Test"
	attack.to_hit = 100
	attack.die_size = 1
	attack.mastery = mastery
	attack.ranged = ranged
	attack.finesse = not ranged
	attack.normal_range_ft = 80 if ranged else 5
	return attack


func _hit() -> String:
	return _state.apply(AttackCommand.new(1, 2))


func _end_turn() -> void:
	_state.apply(EndTurnCommand.new())


func _preview(attacker: Unit, target: Unit) -> AttackRules.Preview:
	return AttackRules.preview(_state, attacker, target, attacker.attacks[0])


## Zásah, který není přirozená 1 (ta mine vždy): zkouší seedy.
func _hit_with_seed(configure: Callable) -> void:
	for rng_seed: int in range(1, 200):
		_setup(rng_seed)
		configure.call()
		var before: int = _enemy.hp
		_hit()
		if _enemy.hp < before:
			return
	fail_test("žádný seed nezasáhl")


func test_extra_attack_gives_two_attacks_per_action() -> void:
	_hero.attacks_per_action = 2
	assert_eq(_hit(), "")
	assert_false(_hero.action_available)
	assert_eq(_hit(), "")
	assert_ne(_hit(), "")


func test_action_surge_gives_another_action_once() -> void:
	_hero.action_surge_uses = 1
	assert_ne(_state.apply(ActionSurgeCommand.new(1)), "", "nejdřív akci použij")
	_hit()
	assert_eq(_state.apply(ActionSurgeCommand.new(1)), "")
	assert_eq(_hit(), "")
	assert_ne(_state.apply(ActionSurgeCommand.new(1)), "")


func test_second_wind_heals_and_gives_free_movement() -> void:
	_hero.features = ["second_wind", "tactical_shift"]
	_hero.second_wind_uses = 2
	_hero.hp = 50
	assert_eq(_state.apply(SecondWindCommand.new(1)), "")
	assert_between(_hero.hp, 56, 65)
	assert_eq(_hero.free_movement, 3)
	assert_false(_hero.bonus_action_available)
	assert_eq(_state.apply(MoveCommand.new(1, [Vector2i(1, 2), Vector2i(0, 2)])), "")
	assert_false(_state.is_paused(), "pohyb zdarma nevyvolá opportunity attack")
	assert_eq(_hero.movement_left, 6)
	assert_eq(_hero.free_movement, 1)


func test_champion_crits_on_19() -> void:
	for rng_seed: int in range(1, 300):
		_setup(rng_seed)
		_hero.crit_min = 19
		_hit()
		if _state.log[-1].plain().contains("CRITICAL"):
			assert_true(true)
			if 100 - _enemy.hp == 2:
				return
	fail_test("žádný critical")


func test_sneak_attack_needs_ally_or_advantage() -> void:
	_hero.sneak_dice = 3
	assert_false(_preview(_hero, _enemy).sneak)
	var ally: Unit = _add(3, 0, Vector2i(4, 2))
	assert_true(_preview(_hero, _enemy).sneak)
	ally.cell = Vector2i(8, 2)
	_hero.aimed = true
	assert_true(_preview(_hero, _enemy).sneak)


func test_sneak_attack_adds_damage_once_per_turn() -> void:
	_hit_with_seed(func() -> void:
		_hero.sneak_dice = 3
		_hero.attacks_per_action = 2
		_add(3, 0, Vector2i(4, 2)))
	assert_lte(_enemy.hp, 96, "1 zbraň + 3d6")
	assert_true(_hero.sneak_used)
	assert_false(_preview(_hero, _enemy).sneak)


func test_cunning_action_uses_bonus_action() -> void:
	assert_ne(_state.apply(DashCommand.new(1, true)), "", "bez Cunning Action nejde")
	_hero.features = ["cunning_action"]
	assert_eq(_state.apply(DisengageCommand.new(1, true)), "")
	assert_true(_hero.action_available)
	assert_false(_hero.bonus_action_available)


func test_steady_aim_gives_advantage_and_stops_movement() -> void:
	_hero.features = ["steady_aim"]
	assert_eq(_state.apply(SteadyAimCommand.new(1)), "")
	assert_eq(_hero.movement_left, 0)
	assert_eq(_preview(_hero, _enemy).mode, 1)
	_hit()
	assert_false(_hero.aimed)


func test_steady_aim_not_after_moving() -> void:
	_hero.features = ["steady_aim"]
	_state.apply(MoveCommand.new(1, [Vector2i(2, 3)]))
	assert_ne(_state.apply(SteadyAimCommand.new(1)), "")


func test_trip_makes_target_prone_on_failed_save() -> void:
	_hit_with_seed(func() -> void:
		_hero.features = ["cunning_strike"]
		_hero.sneak_dice = 3
		_hero.save_dc = 100
		_add(3, 0, Vector2i(4, 2))
		_state.apply(SetCunningStrikeCommand.new(1, Unit.CunningStrike.TRIP)))
	assert_true(_enemy.prone)


func test_uncanny_dodge_asks_and_halves() -> void:
	_enemy.features = ["uncanny_dodge"]
	_hero.attacks[0].damage_bonus = 9
	_hit_with_seed(func() -> void:
		_enemy.features = ["uncanny_dodge"]
		_hero.attacks[0].damage_bonus = 9
		_state.apply(SetReactionModeCommand.new(
			2, Reaction.Type.UNCANNY_DODGE, Reaction.Mode.AUTO)))
	assert_eq(_enemy.hp, 95, "(1 + 9) / 2")
	assert_false(_enemy.reaction_available)


func test_declined_uncanny_dodge_takes_full_damage() -> void:
	for rng_seed: int in range(1, 50):
		_setup(rng_seed)
		_enemy.features = ["uncanny_dodge"]
		_hero.attacks[0].damage_bonus = 9
		_hit()
		if _state.is_paused():
			break
	assert_eq(_enemy.hp, 100, "poškození čeká na odpověď")
	assert_eq(_state.apply(ResolveReactionCommand.new(false)), "")
	assert_eq(_enemy.hp, 90)
	assert_true(_enemy.reaction_available)


func test_sap_gives_disadvantage_until_attackers_turn() -> void:
	_hit_with_seed(func() -> void:
		_hero.features = ["weapon_mastery"]
		_hero.attacks = [_attack("sap")])
	assert_eq(_preview(_enemy, _hero).mode, -1)
	_end_turn()
	_end_turn()
	assert_eq(_enemy.sapped_by, 0)


func test_slow_reduces_speed() -> void:
	_hit_with_seed(func() -> void:
		_hero.features = ["weapon_mastery"]
		_hero.attacks = [_attack("slow")])
	_end_turn()
	assert_eq(_enemy.movement_left, 4)


func test_vex_gives_advantage_until_end_of_next_turn() -> void:
	_hit_with_seed(func() -> void:
		_hero.features = ["weapon_mastery"]
		_hero.attacks = [_attack("vex")])
	_end_turn()
	_end_turn()
	assert_eq(_preview(_hero, _enemy).mode, 1)
	_end_turn()
	assert_eq(_hero.vex_target, 0)


func test_push_moves_target_away() -> void:
	_hit_with_seed(func() -> void:
		_hero.features = ["weapon_mastery"]
		_hero.attacks = [_attack("push")])
	assert_eq(_enemy.cell, Vector2i(5, 2))


func test_mastery_needs_the_feature() -> void:
	_hit_with_seed(func() -> void: _hero.attacks = [_attack("push")])
	assert_eq(_enemy.cell, Vector2i(3, 2))


func test_halfling_rerolls_a_one() -> void:
	var rng := RandomNumberGenerator.new()
	for rng_seed: int in range(1, 500):
		rng.seed = rng_seed
		if rng.randi_range(1, 20) != 1:
			continue
		var second: int = rng.randi_range(1, 20)
		var state := BattleState.new(Grid.new(Vector2i(2, 2)), rng_seed)
		var unit := Unit.new(1, "H", 0, Vector2i.ZERO, 6)
		unit.features = ["halfling_luck"]
		assert_eq(state.d20_for(unit), second)
		return
	fail_test("žádný seed s jedničkou")
