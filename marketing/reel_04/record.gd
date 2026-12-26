extends SceneTree
## Záběr reelu 04: tři Skeletoni hrají sami (EnemyAI), nehybná kamera.

var _view: SubViewport
var _battle: Node3D
var _out: String
var _frame: int = 0


func _initialize() -> void:
	_run()


func _run() -> void:
	_out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(_out + "/ai")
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
	_battle._state = TestMap.create(4)
	_battle._state.apply(StartBattleCommand.new())
	_battle._cursor.visible = false
	_battle._hud.visible = false

	var cells: Dictionary = {"Wizard": Vector2i(5, 9), "Fighter": Vector2i(4, 8),
		"Skeleton 2": Vector2i(12, 9), "Skeleton 3": Vector2i(11, 8), "Skeleton 4": Vector2i(12, 6)}
	for unit: Unit in _battle._state.units.values():
		if not cells.has(unit.display_name):
			unit.dead = true
			continue
		unit.cell = cells[unit.display_name]
		_battle._unit_nodes[unit.id].position = _battle._to_world(unit.cell)
		for type: Reaction.Type in unit.reaction_modes:
			unit.reaction_modes[type] = Reaction.Mode.AUTO
		if unit.display_name == "Wizard":
			unit.hp = 11
			unit.spell_slots = PackedInt32Array()

	_turn("Skeleton 2")
	_battle._camera.h_offset = 0.0
	_battle._camera.v_offset = 0.0
	_battle._camera.size = 19.0
	_battle._camera_pivot.position = _battle._grid_to_world(Vector2(7.8, 8.2))
	await process_frame
	var still: Camera3D = _battle._camera.duplicate()
	_view.add_child(still)
	still.global_transform = _battle._camera.global_transform
	still.make_current()
	await _wait(15)
	for skeleton: String in ["Skeleton 2", "Skeleton 3", "Skeleton 4"]:
		_turn(skeleton)
		await _play()
	await _wait(80)
	print("frames ", _frame)
	quit()


func _turn(unit_name: String) -> void:
	for unit: Unit in _battle._state.units.values():
		if unit.display_name == unit_name:
			_battle._state.turn_index = _battle._state.turn_order.find(unit.id)
			unit.start_turn()
	_battle._refresh()


func _play() -> void:
	for i: int in 6:
		var command: Command = EnemyAI.next_command(_battle._state)
		if command == null:
			return
		var move := command as MoveCommand
		var attack := command as AttackCommand
		if move != null:
			_battle._move(_battle._state.current_unit(), move.path)
			while _battle._busy:
				await _wait(1)
		elif attack != null:
			_battle._attack_index = attack.attack_index
			_battle._update_aim(_battle._state.get_unit(attack.target_id).cell)
			await _wait(12)
			_battle._state.apply(attack)
			_battle._update_aim(Vector2i(-1, -1))
			_battle._refresh()
			var log_entry: String = _battle._state.log[-1].plain()
			print("attack at frame ", _frame, ": ", log_entry.replace("\n", " | "))
		else:
			_battle._state.apply(command)
			_battle._refresh()
		await _wait(6)


func _wait(frames: int) -> void:
	for i: int in frames:
		await process_frame
		await RenderingServer.frame_post_draw
		_view.get_texture().get_image().save_jpg("%s/ai/%04d.jpg" % [_out, _frame], 0.93)
		_frame += 1
