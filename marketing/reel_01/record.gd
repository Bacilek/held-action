extends SceneTree
## Natočí záběry pro reel z opravdové hry (postavy a hody jsou naaranžované).
## Spuštění z kořene repa:
##   godot --path . --fixed-fps 30 -s <abs cesta k tomuto souboru> -- <abs výstupní složka>

var _out: String
var _view: SubViewport
var _battle: Node3D
var _shot: String
var _frame: int
var _marks: Dictionary = {}
## Mrtvá figurka, která má být ještě vidět (padá).
var _keep: Node3D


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
	await _chase()
	await _ambush()
	await _cover()
	await _wide()
	var file := FileAccess.open(_out + "/marks.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(_marks, "  "))
	file.close()
	quit()


## Nová bitva s daným seedem.
func _load(seed_value: int) -> void:
	if _battle != null:
		_battle.free()
	_battle = load("res://game/battle.tscn").instantiate()
	_view.add_child(_battle)
	await process_frame
	_battle.set_process(false)
	_battle._state = TestMap.create(seed_value)
	_battle._state.apply(StartBattleCommand.new())
	_battle._hud.visible = false
	_battle._cursor.visible = false
	_battle._camera.h_offset = 0.0


func _unit(unit_name: String) -> Unit:
	for unit: Unit in _battle._state.units.values():
		if unit.display_name == unit_name:
			return unit
	return null


func _place(unit: Unit, cell: Vector2i) -> void:
	unit.cell = cell
	_battle._unit_nodes[unit.id].position = _battle._to_world(cell)


## Ostatní postavy pryč ze záběru.
func _only(keep: Array) -> void:
	for unit: Unit in _battle._state.units.values():
		if unit not in keep:
			unit.dead = true


func _turn(unit: Unit) -> void:
	_battle._state.turn_index = _battle._state.turn_order.find(unit.id)
	unit.start_turn()


func _look(at: Vector2, size: float) -> void:
	_battle._camera_pivot.position = _battle._grid_to_world(at)
	_battle._camera.size = size


func _start(shot: String) -> void:
	_keep = null
	_shot = shot
	_frame = 0
	_marks[shot] = {}
	DirAccess.make_dir_recursive_absolute(_out + "/" + shot)


func _record(count: int) -> void:
	for i: int in count:
		await process_frame
		if _keep != null:
			_keep.visible = true
		await RenderingServer.frame_post_draw
		_view.get_texture().get_image().save_jpg("%s/%s/%04d.jpg" % [_out, _shot, _frame], 0.93)
		_frame += 1


func _mark(mark: String, unit: Unit = null) -> void:
	var data: Dictionary = {"frame": _frame}
	if unit != null:
		var at: Vector2 = _battle._camera.unproject_position(
			_battle._unit_nodes[unit.id].position + Vector3(0, 0.8, 0))
		data["x"] = roundi(at.x)
		data["y"] = roundi(at.y)
	_marks[_shot][mark] = data


func _lunge(attacker: Unit, target: Unit) -> void:
	var node: Node3D = _battle._unit_nodes[attacker.id]
	var home: Vector3 = node.position
	var tween: Tween = _battle.create_tween()
	tween.tween_property(node, "position", home.lerp(_battle._to_world(target.cell), 0.45), 0.1)
	tween.tween_property(node, "position", home, 0.15)


func _fall(unit: Unit) -> void:
	var node: Node3D = _battle._unit_nodes[unit.id]
	_keep = node
	node.visible = true
	var tween: Tween = _battle.create_tween().set_parallel()
	tween.tween_property(node, "rotation_degrees:z", 90.0, 0.25).set_ease(Tween.EASE_IN)
	tween.tween_property(node, "position:y", 0.15, 0.25)


## Skeleton probíhá kolem Fightera, hra se zastaví, útok příležitosti.
func _chase() -> void:
	for seed_value: int in range(1, 60):
		await _load(seed_value)
		var hero: Unit = _unit("Fighter")
		var foe: Unit = _unit("Skeleton 1")
		_only([hero, foe])
		_place(hero, Vector2i(2, 8))
		_place(foe, Vector2i(6, 9))
		foe.hp = 5
		_turn(foe)
		foe.reaction_modes[Reaction.Type.OPPORTUNITY] = Reaction.Mode.AUTO
		_battle._refresh()
		var path: Array[Vector2i] = []
		for x: int in range(5, -1, -1):
			path.append(Vector2i(x, 9))
		# Zkouška na čisto, jestli s tímhle seedem padne.
		var probe: BattleState = TestMap.create(seed_value)
		probe.apply(StartBattleCommand.new())
		if not _would_kill(seed_value, path):
			continue
		_look(Vector2(2.6, 8.4), 11.0)
		_start("chase")
		Engine.time_scale = 0.45
		await _record(4)
		_battle._move(foe, path)
		while not _battle._state.is_paused():
			await _record(1)
		Engine.time_scale = 1.0
		_battle._hud.visible = false
		await _record(2)
		_mark("pause", foe)
		await _record(10)
		var zoom: Tween = _battle.create_tween().set_parallel()
		zoom.tween_property(_battle._camera_pivot, "position",
			_battle._grid_to_world(Vector2(1.5, 8.7)), 0.4)
		zoom.tween_property(_battle._camera, "size", 7.5, 1.6)
		await _record(60)
		_battle._zoom_before_focus = 0.0
		_keep = _battle._unit_nodes[foe.id]
		_mark("press", foe)
		_lunge(hero, foe)
		await _record(4)
		_mark("hit", foe)
		_battle._answer(true)
		await _record(1)
		_fall(foe)
		await _record(30)
		return
	push_error("chase: žádný seed nevyšel")


## Zopakuje scénu bez grafiky a řekne, jestli útok Skeletona skolí.
func _would_kill(seed_value: int, path: Array[Vector2i]) -> bool:
	var state: BattleState = TestMap.create(seed_value)
	state.apply(StartBattleCommand.new())
	var hero: Unit
	var foe: Unit
	for unit: Unit in state.units.values():
		if unit.display_name == "Fighter":
			hero = unit
		elif unit.display_name == "Skeleton 1":
			foe = unit
		else:
			unit.dead = true
	hero.cell = Vector2i(2, 8)
	foe.cell = Vector2i(6, 9)
	foe.hp = 5
	state.turn_index = state.turn_order.find(foe.id)
	foe.start_turn()
	state.apply(MoveCommand.new(foe.id, path))
	if state.is_paused():
		state.apply(ResolveReactionCommand.new(true))
	return foe.dead


## Rogue nastraží Ready, Skeleton do toho vejde.
func _ambush() -> void:
	for seed_value: int in range(1, 60):
		await _load(seed_value)
		var hero: Unit = _unit("Rogue")
		var foe: Unit = _unit("Skeleton 2")
		_only([hero, foe])
		_place(hero, Vector2i(5, 9))
		_place(foe, Vector2i(13, 9))
		foe.hp = 4
		_turn(hero)
		hero.reaction_modes[Reaction.Type.READY] = Reaction.Mode.AUTO
		_battle._attack_index = 0
		_battle._refresh()
		_look(Vector2(8.2, 8.0), 13.0)
		_start("ambush")
		_battle._choosing_area = true
		for x: int in [12, 11, 10]:
			_battle._update_area_preview(Vector2i(x, 8))
			await _record(5)
		_mark("set")
		_battle._click(Vector2i(10, 8))
		_battle._update_area_preview(Vector2i(10, 8))
		await _record(14)
		_turn(foe)
		_battle._refresh()
		var path: Array[Vector2i] = [Vector2i(12, 9), Vector2i(11, 9), Vector2i(10, 9), Vector2i(9, 9)]
		for x: int in range(9, 12):
			for y: int in range(7, 10):
				_battle._add_box(_battle, _battle._to_world(Vector2i(x, y)) + Vector3(0, 0.02, 0),
					Vector3(0.9, 0.02, 0.9), Color(_battle.READY_COLOR, 0.45))
		Engine.time_scale = 0.4
		_keep = _battle._unit_nodes[foe.id]
		_battle._move(foe, path)
		while _battle._busy and _frame < 200:
			await _record(1)
		Engine.time_scale = 1.0
		if not foe.dead:
			continue
		_mark("hit", foe)
		_lunge(hero, foe)
		_fall(foe)
		await _record(26)
		return
	push_error("ambush: žádný seed nevyšel")


## Za zdí to nejde, o dvě pole vedle ano.
func _cover() -> void:
	await _load(1)
	var hero: Unit = _unit("Rogue")
	var foe: Unit = _unit("Skeleton 3")
	_only([hero, foe])
	_place(hero, Vector2i(4, 2))
	_place(foe, Vector2i(9, 0))
	_place(foe, Vector2i(8, 2))
	_turn(hero)
	_battle._attack_index = 0
	_battle._refresh()
	_battle._camera_pivot.rotation_degrees.y = -45.0
	_look(Vector2(6.0, 1.4), 11.0)
	_start("cover")
	await _record(3)
	_battle._update_aim(foe.cell)
	_mark("blocked", foe)
	await _record(30)
	_battle._update_aim(Vector2i(-1, -1))
	var path: Array[Vector2i] = [Vector2i(4, 1), Vector2i(4, 0), Vector2i(5, 0)]
	Engine.time_scale = 0.6
	_battle._move(hero, path)
	while _battle._busy:
		await _record(1)
	Engine.time_scale = 1.0
	_battle._update_aim(foe.cell)
	_mark("clear", foe)
	await _record(44)


func _wide() -> void:
	await _load(1)
	_battle._clear_highlights()
	_look(Vector2(6.5, 4.5), 23.0)
	_start("wide")
	var tween: Tween = _battle.create_tween().set_parallel()
	tween.tween_property(_battle._camera_pivot, "rotation_degrees:y", 105.0, 3.7)
	tween.tween_property(_battle._camera, "size", 19.0, 3.7)
	await _record(105)
