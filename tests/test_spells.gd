extends GutTest
## Spelly, sloty, saving throws a exhaustion.

var _state: BattleState
var _caster: Unit
var _ally: Unit
var _enemy: Unit


func before_each() -> void:
	_setup(3)


func _setup(rng_seed: int) -> void:
	_state = BattleState.new(Grid.new(Vector2i(16, 8)), rng_seed)
	_caster = _add(1, 0, Vector2i(1, 2))
	_caster.initiative_bonus = 100
	_caster.spell_slots = PackedInt32Array([4, 3, 2])
	_caster.spell_attack = 100
	_caster.spell_dc = 100
	_caster.spell_mod = 4
	for spell: String in ["sacred_flame", "guiding_bolt", "healing_word", "magic_missile",
			"misty_step", "fireball", "bless", "spirit_guardians"]:
		_caster.spells.append(load("res://data/spells/%s.tres" % spell))
	_ally = _add(2, 0, Vector2i(1, 4))
	_enemy = _add(3, 1, Vector2i(6, 2))
	_state.apply(StartBattleCommand.new())


func _add(id: int, team: int, cell: Vector2i) -> Unit:
	var unit := Unit.new(id, "U%d" % id, team, cell, 6)
	unit.max_hp = 100
	unit.hp = 100
	unit.ac = -100
	unit.death_saves = true
	_state.add_unit(unit)
	return unit


func _cast(name: String, cells: Array[Vector2i]) -> String:
	for i: int in _caster.spells.size():
		if _caster.spells[i].display_name == name:
			return _state.apply(CastSpellCommand.new(_caster.id, i, cells))
	return "unknown"


func _next_turn_of_caster() -> void:
	_state.apply(EndTurnCommand.new())
	while _state.current_unit() != _caster:
		_state.apply(EndTurnCommand.new())


func test_cantrip_needs_no_slot() -> void:
	assert_eq(_cast("Sacred Flame", [_enemy.cell]), "")
	assert_eq(_caster.spell_slots, PackedInt32Array([4, 3, 2]))
	assert_false(_caster.action_available)
	assert_between(_enemy.hp, 84, 98)


func test_saved_sacred_flame_does_nothing() -> void:
	_caster.spell_dc = -100
	_cast("Sacred Flame", [_enemy.cell])
	assert_eq(_enemy.hp, 100)


func test_magic_missile_hits_chosen_targets() -> void:
	var second: Unit = _add(4, 1, Vector2i(6, 3))
	assert_ne(_cast("Magic Missile", [_enemy.cell]), "", "potřebuje tři šipky")
	assert_eq(_cast("Magic Missile", [_enemy.cell, _enemy.cell, second.cell]), "")
	assert_between(_enemy.hp, 90, 96)
	assert_between(second.hp, 95, 98)
	assert_eq(_caster.spell_slots[0], 3)


func test_only_one_slot_per_turn() -> void:
	assert_eq(_cast("Misty Step", [Vector2i(3, 2)]), "")
	assert_eq(_caster.cell, Vector2i(3, 2))
	assert_eq(_cast("Magic Missile", [_enemy.cell, _enemy.cell, _enemy.cell]),
		"Only one spell slot per turn.")
	assert_eq(_cast("Sacred Flame", [_enemy.cell]), "", "cantrip slot nebere")


func test_no_slot_of_high_enough_level() -> void:
	_caster.spell_slots = PackedInt32Array([4, 3, 0])
	assert_eq(_cast("Fireball", [_enemy.cell]), "No spell slots left.")


func test_higher_slot_is_used_when_lower_are_gone() -> void:
	_caster.spell_slots = PackedInt32Array([0, 3, 2])
	assert_eq(SpellRules.slot_for(_caster, _caster.spells[3]), 2)


func test_fireball_hits_everyone_in_radius() -> void:
	var near: Unit = _add(4, 0, Vector2i(8, 2))
	var far: Unit = _add(5, 1, Vector2i(9, 2))
	assert_eq(_cast("Fireball", [_enemy.cell]), "")
	assert_lt(_enemy.hp, 100)
	assert_eq(near.hp, _enemy.hp, "zasáhne i spojence, poškození je společné")
	assert_eq(far.hp, 100)


func test_wall_protects_from_fireball() -> void:
	for y: int in 8:
		_state.grid.add_wall(Vector2i(7, y))
	var hidden: Unit = _add(4, 1, Vector2i(8, 2))
	_cast("Fireball", [_enemy.cell])
	assert_eq(hidden.hp, 100)


func test_range_is_shortened() -> void:
	_enemy.cell = Vector2i(8, 2)
	assert_eq(_cast("Sacred Flame", [_enemy.cell]), "Out of range.")


func test_healing_word_gets_ally_up_with_exhaustion() -> void:
	_ally.hp = 0
	_ally.prone = true
	assert_eq(_cast("Healing Word", [_ally.cell]), "")
	assert_between(_ally.hp, 6, 12)
	assert_eq(_ally.exhaustion, 1)
	assert_eq(_ally.current_speed(), 5)
	assert_eq(_ally.d20_penalty(), 2)
	assert_true(_caster.action_available, "bonus action")


func test_disciple_of_life_adds_healing() -> void:
	_caster.features = ["disciple_of_life"]
	_ally.hp = 1
	_cast("Healing Word", [_ally.cell])
	assert_between(_ally.hp, 1 + 9, 1 + 15)
	assert_eq(_ally.exhaustion, 0, "byl na nohou")


func test_guiding_bolt_gives_next_attack_advantage() -> void:
	var rolled: bool = false
	for rng_seed: int in range(1, 100):
		_setup(rng_seed)
		_cast("Guiding Bolt", [_enemy.cell])
		if _enemy.hp < 100:
			rolled = true
			break
	assert_true(rolled)
	var attack: AttackData = SpellRules.as_attack(_caster, _caster.spells[0])
	assert_eq(AttackRules.preview(_state, _ally, _enemy, attack).mode, 1)
	_next_turn_of_caster()
	assert_eq(_enemy.guided_by, _caster.id, "trvá do konce příštího tahu")
	_state.apply(EndTurnCommand.new())
	assert_eq(_enemy.guided_by, 0)


func test_potent_cantrip_half_damage_on_miss() -> void:
	# Přirozená 20 zasáhne vždy, proto se zkouší seedy, dokud útok nemine.
	for rng_seed: int in range(1, 50):
		_setup(rng_seed)
		_caster.features = ["potent_cantrip"]
		var bolt := AttackData.new()
		bolt.display_name = "Fire Bolt"
		bolt.cantrip = true
		bolt.ranged = true
		bolt.normal_range_ft = 120
		bolt.dice_count = 2
		bolt.die_size = 10
		bolt.to_hit = -100
		_caster.attacks = [bolt]
		_state.apply(AttackCommand.new(1, 3))
		if _state.log[-1].plain().contains("Potent Cantrip"):
			assert_between(_enemy.hp, 90, 99)
			return
	fail_test("žádný seed neminul")


func test_unconscious_fails_dex_save() -> void:
	_enemy.hp = 0
	assert_false(_state.dex_save(_enemy, -100, 0))


func test_bless_up_to_three_allies() -> void:
	assert_eq(_cast("Bless", [_caster.cell, _ally.cell]), "")
	assert_eq(_ally.blessed_by, _caster.id)
	assert_eq(_caster.concentration, "bless")
	var attack: AttackData = SpellRules.as_attack(_caster, _caster.spells[0])
	attack.to_hit = 0
	_enemy.ac = 15
	var blessed: float = AttackRules.preview(_state, _ally, _enemy, attack).hit_chance
	_ally.blessed_by = 0
	assert_gt(blessed, AttackRules.preview(_state, _ally, _enemy, attack).hit_chance)


func test_new_concentration_ends_the_old_one() -> void:
	_cast("Bless", [_ally.cell])
	_next_turn_of_caster()
	assert_eq(_cast("Spirit Guardians", [_caster.cell]), "")
	assert_eq(_ally.blessed_by, 0)


func test_damage_can_break_concentration() -> void:
	_cast("Bless", [_ally.cell])
	_caster.con_save = -100
	_state.damage(_caster, 5, false)
	assert_eq(_caster.concentration, "")
	assert_eq(_ally.blessed_by, 0)


func test_falling_ends_concentration() -> void:
	_cast("Bless", [_ally.cell])
	_caster.con_save = 100
	_state.damage(_caster, 5, false)
	assert_eq(_caster.concentration, "bless")
	_state.damage(_caster, 200, false)
	assert_eq(_caster.concentration, "")


func test_guardians_hit_on_cast_and_slow_enemies() -> void:
	_enemy.cell = Vector2i(3, 2)
	assert_eq(_cast("Spirit Guardians", [_caster.cell]), "")
	assert_between(_enemy.hp, 76, 97)
	assert_eq(_state.enter_cost(_enemy, Vector2i(2, 2)), 2)
	assert_eq(_state.enter_cost(_ally, Vector2i(2, 2)), 1)


func test_guardians_hit_once_per_turn_and_at_end_of_turn() -> void:
	_enemy.cell = Vector2i(3, 2)
	_cast("Spirit Guardians", [_caster.cell])
	var after_cast: int = _enemy.hp
	_state.entered(_enemy)
	assert_eq(_enemy.hp, after_cast)
	while _state.current_unit() != _enemy:
		_state.apply(EndTurnCommand.new())
	_state.apply(EndTurnCommand.new())
	assert_lt(_enemy.hp, after_cast)


func _attack_caster() -> void:
	_caster.features = ["shield"]
	_caster.ac = 10
	var claw := AttackData.new()
	claw.display_name = "Claw"
	claw.die_size = 1
	claw.ranged = true
	claw.normal_range_ft = 120
	_enemy.attacks = [claw]
	while _state.current_unit() != _enemy:
		_state.apply(EndTurnCommand.new())


func test_shield_turns_a_hit_into_a_miss() -> void:
	for rng_seed: int in range(1, 100):
		_setup(rng_seed)
		_attack_caster()
		_enemy.attacks[0].to_hit = 0
		_state.apply(AttackCommand.new(_enemy.id, _caster.id))
		if _state.is_paused():
			break
	assert_eq(_caster.hp, 100)
	assert_eq(_state.apply(ResolveReactionCommand.new(true)), "")
	assert_eq(_caster.hp, 100)
	assert_true(_caster.shielded)
	assert_eq(_caster.spell_slots[0], 3)
	assert_eq(AttackRules.preview(_state, _enemy, _caster, _enemy.attacks[0]).target_ac, 15)


func test_declined_shield_takes_the_hit() -> void:
	for rng_seed: int in range(1, 100):
		_setup(rng_seed)
		_attack_caster()
		_enemy.attacks[0].to_hit = 0
		_state.apply(AttackCommand.new(_enemy.id, _caster.id))
		if _state.is_paused():
			break
	_state.apply(ResolveReactionCommand.new(false))
	assert_eq(_caster.hp, 99)
