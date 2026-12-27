extends GutTest
## Světlo a vidění.

var _state: BattleState
var _human: Unit
var _elf: Unit


func before_each() -> void:
	var grid := Grid.new(Vector2i(16, 5))
	grid.ambient = Vision.Light.DARK
	_state = BattleState.new(grid, 1)
	_human = _add(1, 0, Vector2i(0, 2))
	_elf = _add(2, 1, Vector2i(5, 2))
	_elf.darkvision = 6


func _add(id: int, team: int, cell: Vector2i) -> Unit:
	var unit := Unit.new(id, "U%d" % id, team, cell, 6)
	unit.max_hp = 20
	unit.hp = 20
	unit.ac = 10
	_state.add_unit(unit)
	return unit


func _sword() -> AttackData:
	var attack := AttackData.new()
	attack.to_hit = 5
	attack.die_size = 6
	attack.ranged = true
	attack.normal_range_ft = 150
	return attack


func test_torch_gives_bright_then_dim_light() -> void:
	_state.grid.add_light(LightSource.new(Vector2i(10, 2), 2, 2, "torch"))
	assert_eq(Vision.light_at(_state.grid, Vector2i(12, 2)), Vision.Light.BRIGHT)
	assert_eq(Vision.light_at(_state.grid, Vector2i(14, 2)), Vision.Light.DIM)
	assert_eq(Vision.light_at(_state.grid, Vector2i(15, 2)), Vision.Light.DARK)


func test_wall_casts_a_shadow() -> void:
	for y: int in 5:
		_state.grid.add_wall(Vector2i(11, y))
	_state.grid.add_light(LightSource.new(Vector2i(10, 2), 4, 0, "torch"))
	assert_eq(Vision.light_at(_state.grid, Vector2i(12, 2)), Vision.Light.DARK)


func test_only_darkvision_sees_in_the_dark() -> void:
	assert_false(Vision.can_see(_state.grid, _human, _elf.cell))
	assert_true(Vision.can_see(_state.grid, _elf, _human.cell))


func test_light_reveals_to_everyone() -> void:
	_state.grid.add_light(LightSource.new(_elf.cell, 1, 0, "torch"))
	assert_true(Vision.can_see(_state.grid, _human, _elf.cell))


func test_unseen_attacker_and_target() -> void:
	var from_elf: AttackRules.Preview = AttackRules.preview(_state, _elf, _human, _sword())
	assert_eq(from_elf.mode, 1)
	var from_human: AttackRules.Preview = AttackRules.preview(_state, _human, _elf, _sword())
	assert_eq(from_human.mode, -1)


func test_no_opportunity_attack_on_what_you_cant_see() -> void:
	_elf.cell = Vector2i(1, 2)
	_elf.darkvision = 0
	_elf.attacks = [_sword()]
	_elf.attacks[0].ranged = false
	assert_eq(_state.opportunity_threats(_human, _human.cell, Vector2i(0, 4)).size(), 0)
	_elf.darkvision = 6
	_human.cell = Vector2i(2, 2)
	assert_eq(_state.opportunity_threats(_human, _human.cell, Vector2i(3, 0)).size(), 1)


func test_attack_event_keeps_where_it_happened() -> void:
	_elf.attacks = [_sword()]
	AttackCommand.resolve(_state, _elf, _human, _elf.attacks[0])
	assert_eq(_state.events[-1]["target_cell"], _human.cell)
	assert_eq(_state.events[-1]["hp_after"], _human.hp)
