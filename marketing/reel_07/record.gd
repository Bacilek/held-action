extends SceneTree
## Bitka z reelu 06 se světlem a mlhou. „Před“ je reel_06/assets/new.mp4.
## godot --path . -s <abs>/marketing/reel_07/record.gd -- <složka snímků>

var _view: SubViewport
var _battle: Node3D
var _out: String
var _frame: int = 0
var _units: Dictionary = {}


func _initialize() -> void:
	_run()


func _run() -> void:
	_out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(_out)
	_view = SubViewport.new()
	_view.size = Vector2i(1080, 640)
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_view)
	_battle = load("res://game/battle.tscn").instantiate()
	_view.add_child(_battle)
	await process_frame
	_battle.set_process(false)
	_battle._state = TestMap.create(3)
	_battle._state.apply(StartBattleCommand.new())
	_battle._cursor.visible = false
	_battle._hud.visible = false

	var cells: Dictionary = {"Fighter": Vector2i(7, 8), "Wizard": Vector2i(7, 9),
		"Skeleton 2": Vector2i(10, 8), "Skeleton 3": Vector2i(10, 7), "Wight 1": Vector2i(12, 7)}
	for unit: Unit in _battle._state.units.values():
		if not cells.has(unit.display_name):
			unit.dead = true
			# Mlha viditelnost přepisuje, proto pryč z mapy.
			unit.cell = Vector2i(100, 100)
			_battle._unit_nodes[unit.id].position = _battle._to_world(unit.cell)
			continue
		_units[unit.display_name] = unit
		unit.cell = cells[unit.display_name]
		_battle._unit_nodes[unit.id].position = _battle._to_world(unit.cell)
		for type: Reaction.Type in unit.reaction_modes:
			unit.reaction_modes[type] = Reaction.Mode.NEVER
		if unit.display_name.begins_with("Skeleton"):
			unit.hp = 1
			unit.ac = 1
		if unit.display_name == "Fighter":
			unit.ac = 1
	_turn("Fighter")
	_battle._refresh()
	_battle._camera.h_offset = 0.0
	_battle._camera.v_offset = 0.0
	_battle._camera.size = 5.8
	_battle._camera_pivot.position = _battle._grid_to_world(Vector2(9.5, 7.2)) + Vector3(0, 0.4, 0)
	await process_frame
	var still: Camera3D = _battle._camera.duplicate()
	_view.add_child(still)
	still.global_transform = _battle._camera.global_transform
	still.make_current()

	# Pevné časy, ať obě verze běží na snímek stejně.
	await _until(30)
	await _walk("Fighter", [Vector2i(8, 8), Vector2i(9, 8)])
	await _until(60)
	await _hit("Fighter", "Skeleton 2", 0)
	await _until(105)
	await _hit("Fighter", "Skeleton 3", 0)
	await _until(150)
	_turn("Wight 1")
	await _walk("Wight 1", [Vector2i(11, 7), Vector2i(10, 7)])
	await _until(178)
	await _hit("Wight 1", "Fighter", 0)
	await _until(222)
	_turn("Wizard")
	await _hit("Wizard", "Wight 1", 0)
	await _until(285)
	print("frames ", _frame)
	quit()


func _turn(unit_name: String) -> void:
	var unit: Unit = _units[unit_name]
	_battle._state.turn_index = _battle._state.turn_order.find(unit.id)
	unit.start_turn()


func _walk(unit_name: String, cells: Array) -> void:
	var path: Array[Vector2i] = []
	path.assign(cells)
	_battle._move(_units[unit_name], path)
	while _battle._busy:
		await _wait(1)


func _hit(attacker: String, target: String, index: int) -> void:
	print(attacker, " -> ", target, " at frame ", _frame)
	var error: String = _battle._state.apply(
		AttackCommand.new(_units[attacker].id, _units[target].id, index))
	if not error.is_empty():
		push_error(error)
	_battle._refresh()


func _until(frame: int) -> void:
	await _wait(maxi(frame - _frame, 0))


func _wait(frames: int) -> void:
	for i: int in frames:
		await process_frame
		RenderingServer.force_draw(false)
		_view.get_texture().get_image().save_jpg("%s/%04d.jpg" % [_out, _frame], 0.93)
		_frame += 1
