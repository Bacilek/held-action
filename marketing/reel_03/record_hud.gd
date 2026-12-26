extends SceneTree
## Snímek HUD na tahu Fightera. Spouští se na staré (worktree) i nové verzi.

func _initialize() -> void:
	_run()


func _run() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(1280, 720)
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var battle = load("res://game/battle.tscn").instantiate()
	view.add_child(battle)
	await process_frame
	for unit in battle._state.units.values():
		if unit.display_name == "Fighter":
			battle._state.turn_index = battle._state.turn_order.find(unit.id)
			unit.start_turn()
	battle._refresh()
	battle.set_process(false)
	battle._cursor.visible = false
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	quit()
