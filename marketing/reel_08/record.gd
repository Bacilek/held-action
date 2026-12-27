extends SceneTree
## Mise 1 jako krátký příběh: cela, plížení, poplach, boj, osvobození, Fireball, útěk.
## Spouští se v kořeni hry:
## godot --path . --fixed-fps 30 --disable-vsync -s <abs>/marketing/reel_08/record.gd -- <složka snímků>

const SEED: int = 4

var _view: SubViewport
var _battle: Node3D
var _camera: Camera3D
var _out: String
var _frame: int = 0
## Aktuální záběr: od, do (snímky), cíl kamery a velikost na začátku a konci.
var _from: int = 0
var _to: int = 1
var _start: Vector2
var _end: Vector2
var _size_start: float = 8.0
var _size_end: float = 8.0
var _heroes: Dictionary = {}
var _guards: Array[Unit] = []


func _initialize() -> void:
	_run()


func _run() -> void:
	_out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(_out)
	_view = SubViewport.new()
	_view.size = Vector2i(1080, 1920)
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_view)
	_battle = load("res://game/battle.tscn").instantiate()
	_view.add_child(_battle)
	await process_frame
	_battle.set_process(false)
	_battle._state = MissionLoader.create(_battle.MISSION, SEED)
	_battle._state.apply(StartBattleCommand.new())
	_battle._close_briefing()
	_battle._hud.visible = false
	_battle._cursor.visible = false
	for unit: Unit in _battle._state.units.values():
		for type: Reaction.Type in unit.reaction_modes:
			unit.reaction_modes[type] = Reaction.Mode.NEVER
		if unit.team == TestMap.HERO_TEAM:
			_heroes[unit.display_name] = unit
		else:
			_guards.append(unit)

	# Strážci čekají mimo mapu, do záběru jdou jen ti, co v něm mají být.
	for i: int in _guards.size():
		_place(_guards[i], Vector2i(100 + i, 100))

	_camera = _battle._camera.duplicate()
	_view.add_child(_camera)
	_camera.h_offset = 0.0
	_camera.v_offset = 0.0
	_camera.global_basis = _battle._camera.global_basis
	_camera.make_current()

	var fighter: Unit = _heroes["Fighter"]
	var rogue: Unit = _heroes["Rogue"]
	var wizard: Unit = _heroes["Wizard"]
	var cleric: Unit = _heroes["Cleric"]

	# 1: zajatec v cele (mlha vypnutá, ať je vidět).
	_battle._fog.enabled = false
	_turn(fighter)
	_shot(45, Vector2(3.0, 2.0), Vector2(2.3, 1.2), 9.0, 6.0)
	await _finish()

	# 2: hrdinové jdou chodbou.
	_battle._fog.enabled = true
	_place(fighter, Vector2i(10, 13))
	_place(rogue, Vector2i(9, 13))
	_turn(fighter)
	_shot(96, Vector2(10.0, 12.6), Vector2(10.0, 11.0), 8.0, 8.0)
	await _walk(fighter, [Vector2i(10, 12), Vector2i(10, 11)])
	_turn(rogue)
	await _walk(rogue, [Vector2i(9, 12), Vector2i(9, 11)])
	await _finish()

	# 3: strážce a červená pole.
	var guard: Unit = _guards[0]
	_place(guard, Vector2i(10, 5))
	_turn(fighter)
	_shot(147, Vector2(10.0, 8.3), Vector2(10.1, 8.0), 13.0, 12.0)
	await _finish()

	# 4: krok do červeného: poplach a strážce běží.
	_shot(198, Vector2(10.2, 8.1), Vector2(10.2, 7.7), 11.5, 11.0)
	await _walk(fighter, [Vector2i(10, 10), Vector2i(10, 9)])
	await _wait(12)
	_turn(guard)
	await _walk(guard, [Vector2i(10, 6), Vector2i(10, 7), Vector2i(10, 8)])
	await _finish()

	# 5: boj.
	guard.hp = 5
	guard.ac = 1
	_battle._refresh()
	_turn(fighter)
	_shot(246, Vector2(10.0, 8.1), Vector2(10.0, 7.9), 7.5, 6.5)
	await _wait(6)
	_apply(AttackCommand.new(fighter.id, guard.id, 0))
	await _finish()

	# 6: osvobození Wizarda.
	_place(fighter, Vector2i(3, 1))
	_place(rogue, Vector2i(1, 1))
	_turn(fighter)
	_shot(294, Vector2(2.6, 1.3), Vector2(2.4, 1.2), 6.5, 5.5)
	await _wait(12)
	_apply(FreeCommand.new(fighter.id, wizard.id))
	Effects.sparks(_battle, _battle._to_world(wizard.cell) + Vector3(0, 0.4, 0),
		Color("#e8c15a"), 40, 0.0)
	await _finish()

	# 7: Fireball do skupiny strážců.
	_place(wizard, Vector2i(9, 9))
	_place(fighter, Vector2i(8, 9))
	_place(rogue, Vector2i(9, 8))
	var pack: Array[Vector2i] = [Vector2i(11, 8), Vector2i(12, 9), Vector2i(12, 8)]
	for i: int in pack.size():
		var target: Unit = _guards[i + 1]
		_place(target, pack[i])
		target.hp = target.max_hp
		target.aware = true
	_battle._refresh()
	_turn(wizard)
	_shot(354, Vector2(10.3, 8.8), Vector2(10.8, 8.6), 10.5, 9.5)
	await _wait(8)
	for i: int in wizard.spells.size():
		if wizard.spells[i].kind == SpellData.Kind.AREA_SAVE:
			_apply(CastSpellCommand.new(wizard.id, i, [Vector2i(12, 8)]))
	await _finish()

	# 8: útěk k východu.
	cleric.captive = false
	_place(cleric, Vector2i(11, 10) if _battle._state.grid.can_step(Vector2i(10, 10), Vector2i(11, 10))
		else Vector2i(10, 10))
	_place(fighter, Vector2i(9, 11))
	_place(rogue, Vector2i(11, 11))
	_place(wizard, Vector2i(10, 11))
	_battle._refresh()
	_shot(420, Vector2(9.6, 11.4), Vector2(9.9, 12.6), 10.0, 9.5)
	_turn(fighter)
	await _walk(fighter, [Vector2i(9, 12), Vector2i(9, 13), Vector2i(9, 14)])
	_turn(wizard)
	await _walk(wizard, [Vector2i(10, 12), Vector2i(10, 13)])
	_turn(rogue)
	await _walk(rogue, [Vector2i(11, 12), Vector2i(11, 13)])
	_turn(cleric)
	await _walk(cleric, [Vector2i(10, 11), Vector2i(10, 12)])
	await _finish()
	print("frames ", _frame)
	quit()


func _shot(until: int, start: Vector2, end: Vector2, size_start: float, size_end: float) -> void:
	print("shot ", _frame, " -> ", until)
	_from = _frame
	_to = until
	_start = start
	_end = end
	_size_start = size_start
	_size_end = size_end


func _finish() -> void:
	if _frame > _to:
		push_warning("shot overran by %d frames" % (_frame - _to))
	await _wait(maxi(_to - _frame, 0))


func _place(unit: Unit, cell: Vector2i) -> void:
	unit.cell = cell
	(_battle._unit_nodes[unit.id] as Node3D).position = _battle._to_world(cell)
	_battle._refresh()


func _turn(unit: Unit) -> void:
	_battle._state.turn_index = _battle._state.turn_order.find(unit.id)
	unit.start_turn()
	_battle._refresh()


func _apply(command: Command) -> void:
	var error: String = _battle._state.apply(command)
	if not error.is_empty():
		push_error(error)
	_battle._refresh()


func _walk(unit: Unit, cells: Array) -> void:
	var path: Array[Vector2i] = []
	path.assign(cells)
	_battle._move(unit, path)
	if unit.cell != path[-1]:
		push_error("%s did not move to %s" % [unit.display_name, path[-1]])
	while _battle._busy:
		await _wait(1)


func _wait(frames: int) -> void:
	for i: int in frames:
		var t: float = clampf(float(_frame - _from) / maxf(_to - _from, 1.0), 0.0, 1.0)
		var at: Vector2 = _start.lerp(_end, t)
		_camera.size = lerpf(_size_start, _size_end, t)
		# Obraz o kus níž, nahoře je titulek.
		_camera.v_offset = _camera.size * 0.11
		_camera.global_position = _battle._grid_to_world(at) + _camera.global_basis.z * 28.0
		await process_frame
		RenderingServer.force_draw(false)
		_view.get_texture().get_image().save_jpg("%s/%04d.jpg" % [_out, _frame], 0.93)
		_frame += 1
