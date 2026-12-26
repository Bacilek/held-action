extends SceneTree
## Záběry reelu 02 z aktuální hry: stejná scéna jako record_old.gd a skutečné HUD.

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
	await _hud()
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
		var answered: int = -1
		for frame: int in 135:
			if frame == 8:
				Engine.time_scale = 0.3
				_battle._move(foe, path)
			if _battle._state.is_paused() and answered < 0 and frame >= 100:
				Engine.time_scale = 1.0
				answered = frame
				_battle._answer(true)
				var fall: Tween = _battle.create_tween().set_parallel()
				fall.tween_property(node, "rotation_degrees:z", 90.0, 0.25)
				fall.tween_property(node, "position:y", 0.15, 0.25)
			await process_frame
			_battle._camera_pivot.position = _battle._grid_to_world(Vector2(2.5, 8.6))
			_battle._camera.size = 10.0
			if answered >= 0:
				node.visible = true
			await _save("chase", frame)
		if foe.dead:
			print("chase seed=%d answered=%d" % [seed_value, answered])
			return
	push_error("žádný seed nevyšel")


func _stage_hud() -> void:
	_place(_unit("Rogue"), Vector2i(9, 7))
	_place(_unit("Skeleton 2"), Vector2i(11, 8))
	_turn(_unit("Rogue"))


## Skutečná obrazovka hry: útoky, log a tooltip se šancí na zásah.
func _hud() -> void:
	Engine.time_scale = 1.0
	var hero: Unit
	var foe: Unit
	# Zkouška na čisto: vybere seed, se kterým útok zasáhne.
	var chosen: int = 0
	for seed_value: int in range(1, 60):
		await _load(seed_value, Vector2i(1280, 720))
		_stage_hud()
		_battle._state.apply(AttackCommand.new(_unit("Rogue").id, _unit("Skeleton 2").id, 0))
		if not _battle._state.log[-1].plain().contains("miss"):
			chosen = seed_value
			break
	await _load(chosen, Vector2i(1280, 720))
	_stage_hud()
	hero = _unit("Rogue")
	foe = _unit("Skeleton 2")
	_battle._refresh()
	for frame: int in 90:
		if frame == 20:
			_battle._do(AttackCommand.new(hero.id, foe.id, 0))
		if frame == 2 or frame == 21:
			_battle._update_aim(foe.cell)
			# Tooltip do prázdného místa nad mapou, ať se dá čistě vyříznout.
			_battle._hud.show_tooltip(_battle._tooltip_for(foe.cell), Vector2(602, 12))
		await process_frame
		await _save("hud", frame)
	print("tooltip ", _battle._hud._tooltip.get_rect())
