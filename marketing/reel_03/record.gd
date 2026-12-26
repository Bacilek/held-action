extends SceneTree
## Záběry reelu 03: Fireball a Spirit Guardians. Skutečné příkazy, nehybná kamera.
## Navíc jen pro video: pád zasažených figurek.

var _view: SubViewport
var _battle: Node3D
var _camera: Camera3D
var _out: String


func _initialize() -> void:
	_run()


func _run() -> void:
	_out = OS.get_cmdline_user_args()[0]
	_view = SubViewport.new()
	_view.size = Vector2i(1080, 1920)
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_view)
	await _fireball()
	await _guardians()
	quit()


func _load(seed_value: int) -> void:
	if _battle != null:
		_battle.free()
	_battle = load("res://game/battle.tscn").instantiate()
	_view.add_child(_battle)
	await process_frame
	_battle.set_process(false)
	_battle._state = TestMap.create(seed_value)
	_battle._state.apply(StartBattleCommand.new())
	_battle._cursor.visible = false
	_battle._hud.visible = false


func _unit(unit_name: String) -> Unit:
	for unit: Unit in _battle._state.units.values():
		if unit.display_name == unit_name:
			return unit
	return null


func _place(unit: Unit, cell: Vector2i) -> void:
	unit.cell = cell
	_battle._unit_nodes[unit.id].position = _battle._to_world(cell)


func _keep_only(names: Array) -> void:
	for unit: Unit in _battle._state.units.values():
		if unit.display_name not in names:
			unit.dead = true


func _turn(unit: Unit) -> void:
	_battle._state.turn_index = _battle._state.turn_order.find(unit.id)
	unit.start_turn()


func _still_camera(at: Vector2, size: float) -> void:
	_battle._camera.h_offset = 0.0
	_battle._camera.v_offset = 0.0
	_battle._camera.size = size
	_battle._camera_pivot.position = _battle._grid_to_world(at)
	await process_frame
	_camera = _battle._camera.duplicate()
	_view.add_child(_camera)
	_camera.global_transform = _battle._camera.global_transform
	_camera.make_current()


func _fall(unit: Unit) -> void:
	var node: Node3D = _battle._unit_nodes[unit.id]
	node.visible = true
	var tween: Tween = _battle.create_tween().set_parallel()
	tween.tween_property(node, "rotation_degrees:z", 90.0, 0.3)
	tween.tween_property(node, "position:y", 0.15, 0.3)


func _save(shot: String, frame: int) -> void:
	DirAccess.make_dir_recursive_absolute(_out + "/" + shot)
	await RenderingServer.frame_post_draw
	_view.get_texture().get_image().save_jpg("%s/%s/%04d.jpg" % [_out, shot, frame], 0.93)


func _fireball() -> void:
	const FOES: Array = ["Skeleton 1", "Skeleton 2", "Skeleton 3", "Skeleton 4"]
	const CELLS: Array[Vector2i] = [Vector2i(11, 8), Vector2i(12, 8), Vector2i(11, 9), Vector2i(12, 9)]
	await _load(2)
	_keep_only(FOES + ["Wizard"])
	var wizard: Unit = _unit("Wizard")
	_place(wizard, Vector2i(7, 9))
	for i: int in FOES.size():
		var foe: Unit = _unit(FOES[i])
		_place(foe, CELLS[i])
		foe.hp = 7
	_turn(wizard)
	_battle._refresh()
	_battle._clear_highlights()
	await _still_camera(Vector2(9.6, 8.6), 10.5)
	var fallen: Array[Unit] = []
	for frame: int in 105:
		if frame == 20:
			_battle._spell_index = 2
			_battle._update_area_preview(CELLS[0])
		if frame == 55:
			_battle._spell_index = -1
			_battle._update_area_preview(Vector2i(-1, -1))
			_battle._do(CastSpellCommand.new(wizard.id, 2, [CELLS[0]]))
			_battle._clear_highlights()
			for name: String in FOES:
				if _unit(name).dead:
					fallen.append(_unit(name))
					_fall(_unit(name))
			print("fireball fallen=%d" % fallen.size())
		await process_frame
		for unit: Unit in fallen:
			_battle._unit_nodes[unit.id].visible = true
		await _save("fireball", frame)
	_camera.queue_free()


func _guardians() -> void:
	var path: Array[Vector2i] = [Vector2i(7, 9), Vector2i(6, 9), Vector2i(5, 9), Vector2i(4, 9)]
	for seed_value: int in range(1, 40):
		await _load(seed_value)
		_keep_only(["Cleric", "Skeleton 1"])
		var cleric: Unit = _unit("Cleric")
		var foe: Unit = _unit("Skeleton 1")
		_place(cleric, Vector2i(3, 9))
		_place(foe, Vector2i(8, 9))
		foe.hp = 5
		_turn(cleric)
		_battle._refresh()
		_battle._clear_highlights()
		await _still_camera(Vector2(4.8, 8.4), 10.0)
		var fallen: bool = false
		for frame: int in 120:
			if frame == 20:
				_battle._do(CastSpellCommand.new(cleric.id, 4, [cleric.cell]))
			if frame == 50:
				_turn(foe)
				_battle._refresh()
				Engine.time_scale = 0.3
				_battle._move(foe, path)
			# Červený dosah pohybu nepřítele by jen mátl, ukazuje se jen aura.
			_battle._clear_highlights()
			if frame >= 20:
				_battle._show_aura(cleric)
			if foe.dead and not fallen and not _battle._busy:
				fallen = true
				Engine.time_scale = 1.0
				_fall(foe)
			await process_frame
			if foe.dead:
				_battle._unit_nodes[foe.id].visible = true
			await _save("guardians", frame)
		Engine.time_scale = 1.0
		_camera.queue_free()
		if foe.dead:
			print("guardians seed=%d" % seed_value)
			return
	push_error("žádný seed nevyšel")
