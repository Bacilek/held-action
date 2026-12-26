extends SceneTree
## Srovnávací scéna "chase" na první verzi hry (commit 87bdb32). Kamera a rozestavení
## musí odpovídat record.gd. Spouští se s --path ukazujícím na worktree té verze.

func _initialize() -> void:
	_run()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	var view := SubViewport.new()
	view.size = Vector2i(1080, 1920)
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var battle = load("res://game/battle.tscn").instantiate()
	view.add_child(battle)
	await process_frame
	battle._label.visible = false
	var hero = null
	var foe = null
	for unit in battle._state.units.values():
		if unit.display_name == "Fighter":
			hero = unit
		elif foe == null and unit.team == 1:
			foe = unit
	for unit in battle._state.units.values():
		if unit != hero and unit != foe:
			battle._unit_nodes[unit.id].visible = false
			unit.cell = Vector2i(-5, -5 - unit.id)
	hero.cell = Vector2i(2, 8)
	foe.cell = Vector2i(6, 9)
	for unit in [hero, foe]:
		battle._unit_nodes[unit.id].position = battle._to_world(unit.cell)
	battle._camera_pivot.position = Vector3(2.5 - 6.5, 0.0, 8.6 - 4.5)
	battle._camera.size = 10.0
	var path: Array[Vector2i] = []
	for x in range(5, -1, -1):
		path.append(Vector2i(x, 9))
	for frame in 165:
		if frame == 8:
			Engine.time_scale = 0.3
			battle._move(foe, path)
		await process_frame
		await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_jpg("%s/%04d.jpg" % [out, frame], 0.93)
	quit()
