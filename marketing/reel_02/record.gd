extends SceneTree
## Záběry reelu 02 z aktuální hry: stejná scéna jako record_old.gd..

var _view: SubViewport
var _battle: Node3D
var _out: String


func _initialize() -> void:
	_run()


func _run() -> void:
	_out = OS.get_cmdline_user_args()[0]
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_view)
	await _chase()
	quit()


func _load(seed_value: int, size: Vector2i) -> void:
	if _battle != null:
		_battle.free()
	_view.size = size
	_battle = load("res://game/battle.tscn").instantiate()
	_view.add_child(_battle)
	await process_frame
	_battle.set_process(false)
	_battle._state = TestMap.create(seed_value)
	_battle._state.apply(StartBattleCommand.new())
	_battle._cursor.visible = false


func _unit(unit_name: String) -> Unit:
	for unit: Unit in _battle._state.units.values():
		if unit.display_name == unit_name:
			return unit
	return null


func _place(unit: Unit, cell: Vector2i) -> void:
	unit.cell = cell
	_battle._unit_nodes[unit.id].position = _battle._to_world(cell)


func _turn(unit: Unit) -> void:
	_battle._state.turn_index = _battle._state.turn_order.find(unit.id)
	unit.start_turn()


func _save(shot: String, frame: int) -> void:
	DirAccess.make_dir_recursive_absolute(_out + "/" + shot)
	await RenderingServer.frame_post_draw
	_view.get_texture().get_image().save_jpg("%s/%s/%04d.jpg" % [_out, shot, frame], 0.93)


## Skeleton probíhá kolem Fightera. Kamera se nehýbe, ať jde srovnat se starou verzí.
func _chase() -> void:
	var path: Array[Vector2i] = []
	for x: int in range(5, -1, -1):
		path.append(Vector2i(x, 9))
	# Seed, se kterým útok příležitosti Skeletona skolí.
	for seed_value: int in range(1, 60):
		await _load(seed_value, Vector2i(1080, 1920))
		var hero: Unit = _unit("Fighter")
		var foe: Unit = _unit("Skeleton 1")
		for unit: Unit in _battle._state.units.values():
			if unit != hero and unit != foe:
				unit.dead = true
		_place(hero, Vector2i(2, 8))
		_place(foe, Vector2i(6, 9))
		foe.hp = 5
		_turn(foe)
		_battle._hud.visible = false
		_battle._camera.h_offset = 0.0
		_battle._refresh()
		var node: Node3D = _battle._unit_nodes[foe.id]
		# Vlastní nehybná kamera: hra při dotazu na reakci najíždí svou, to v záběru trhalo.
		_battle._camera_pivot.position = _battle._grid_to_world(Vector2(2.5, 8.6))
		_battle._camera.size = 10.0
		await process_frame
		var still: Camera3D = _battle._camera.duplicate()
		_view.add_child(still)
		still.global_transform = _battle._camera.global_transform
		still.make_current()
		var answered: int = -1
		for frame: int in 165:
			# Červený dosah pohybu před startem by jen bliknul.
			_battle._highlights.visible = frame > 8
			if frame == 8:
				Engine.time_scale = 0.3
				_battle._move(foe, path)
			if _battle._state.is_paused() and answered < 0 and frame >= 120:
				Engine.time_scale = 1.0
				answered = frame
				_battle._answer(true)
				var fall: Tween = _battle.create_tween().set_parallel()
				fall.tween_property(node, "rotation_degrees:z", 90.0, 0.25)
				fall.tween_property(node, "position:y", 0.15, 0.25)
			await process_frame
			if answered >= 0:
				node.visible = true
			await _save("chase", frame)
		still.queue_free()
		if foe.dead:
			print("chase seed=%d answered=%d" % [seed_value, answered])
			return
	push_error("žádný seed nevyšel")
