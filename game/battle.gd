extends Node3D
## Zobrazuje BattleState a posílá do něj příkazy. Pravidla jsou v core/.
## `-- --capture <soubor.png>` uloží snímek a skončí.

const STEP_SECONDS: float = 0.12
const TEAM_COLORS: Array[Color] = [Color("#3d7bc4"), Color("#b4383a")]

var _state: BattleState
var _unit_nodes: Dictionary = {}
var _paths: Dictionary = {}
var _busy: bool = false
var _hud: Hud
var _attack_index: int = 0
## Zdi, které jdou zprůhlednit: [MeshInstance3D, AABB].
var _walls: Array[Array] = []
var _cursor: MeshInstance3D

var _camera_pivot: Node3D
var _camera: Camera3D
var _highlights: Node3D


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var capturing: bool = args.size() == 2 and args[0] == "--capture"
	# Snímky mají pevný seed, hra pokaždé jiný.
	var rng_seed: int = 1 if capturing else int(Time.get_unix_time_from_system())
	print("Seed boje: %d" % rng_seed)
	_state = TestMap.create(rng_seed)
	_build_environment()
	_build_map()
	for unit: Unit in _state.units.values():
		_unit_nodes[unit.id] = _build_unit(unit)
	_highlights = Node3D.new()
	add_child(_highlights)
	_hud = Hud.new()
	_hud.dash_pressed.connect(_dash)
	_hud.dodge_pressed.connect(_dodge)
	_hud.stand_up_pressed.connect(_stand_up)
	_hud.attack_selected.connect(_select_attack)
	_hud.restart_pressed.connect(_restart)
	_hud.end_turn_pressed.connect(_end_turn)
	add_child(_hud)
	_state.apply(StartBattleCommand.new())
	_cursor = _add_box(self, Vector3.ZERO, Vector3(0.96, 0.03, 0.96), Color(1, 1, 1, 0.25))
	_refresh()
	if capturing:
		_capture(args[1])


func _process(_delta: float) -> void:
	var mouse: Vector2 = get_viewport().get_mouse_position()
	var on_map: bool = not _hud.is_over_panel(mouse)
	var cell: Vector2i = _hovered_cell(mouse) if on_map else Vector2i(-1, -1)
	_fade_walls(mouse, on_map)
	_cursor.visible = _state.grid.is_inside(cell) and not _state.grid.is_wall(cell)
	_cursor.position = _to_world(cell) + Vector3(0, 0.03, 0)
	_hud.show_tooltip(_tooltip_for(cell) if on_map else "", mouse)


func _unhandled_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed:
		match click.button_index:
			MOUSE_BUTTON_LEFT:
				_click(_hovered_cell(click.position))
			MOUSE_BUTTON_WHEEL_UP:
				_camera.size = maxf(6.0, _camera.size - 1.0)
			MOUSE_BUTTON_WHEEL_DOWN:
				_camera.size = minf(18.0, _camera.size + 1.0)
		return
	var motion := event as InputEventMouseMotion
	if motion != null and motion.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
		_camera_pivot.rotation_degrees.y -= motion.relative.x * 0.4
		return
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo:
		match key.keycode:
			KEY_Q:
				_camera_pivot.rotation_degrees.y -= 90.0
			KEY_E:
				_camera_pivot.rotation_degrees.y += 90.0
			KEY_F:
				_dash()
			KEY_G:
				_dodge()
			KEY_T:
				_stand_up()
			KEY_R:
				_restart()
			KEY_1:
				_select_attack(0)
			KEY_2:
				_select_attack(1)
			KEY_SPACE:
				_end_turn()


func _click(cell: Vector2i) -> void:
	if _busy:
		return
	var unit: Unit = _state.current_unit()
	var target: Unit = _state.unit_at(cell)
	if target != null and target.team != unit.team:
		_do(AttackCommand.new(unit.id, target.id, _attack_index))
	elif _paths.has(cell):
		_move(unit, _paths[cell])


func _move(unit: Unit, path: Array[Vector2i]) -> void:
	var error: String = _state.apply(MoveCommand.new(unit.id, path))
	if not error.is_empty():
		push_warning(error)
		return
	_busy = true
	_clear_highlights()
	var tween: Tween = create_tween()
	for cell: Vector2i in path:
		tween.tween_property(_unit_nodes[unit.id], "position", _to_world(cell), STEP_SECONDS)
	await tween.finished
	_busy = false
	_refresh()


func _dash() -> void:
	_do(DashCommand.new(_state.current_unit().id))


func _dodge() -> void:
	_do(DodgeCommand.new(_state.current_unit().id))


func _stand_up() -> void:
	_do(StandUpCommand.new(_state.current_unit().id))


func _end_turn() -> void:
	if not _busy and _state.apply(EndTurnCommand.new()).is_empty():
		_attack_index = 0
		_refresh()


func _do(command: Command) -> void:
	if not _busy and _state.apply(command).is_empty():
		_refresh()


func _select_attack(index: int) -> void:
	if index < _state.current_unit().attacks.size():
		_attack_index = index
		_refresh()


func _restart() -> void:
	if _state.winner() >= 0:
		get_tree().reload_current_scene()


## Zvýrazní postavu na tahu, její dosah a překreslí HUD.
func _refresh() -> void:
	var unit: Unit = _state.current_unit()
	var active: bool = _state.check_actor(unit.id).is_empty()
	_paths = Pathfinder.reachable(_state, unit) if active else {}
	_clear_highlights()
	for other: Unit in _state.units.values():
		_update_unit(other)
		if active and AttackCommand.new(unit.id, other.id, _attack_index).validate(_state).is_empty():
			_add_box(_highlights, _to_world(other.cell) + Vector3(0, 0.02, 0),
				Vector3(0.95, 0.02, 0.95), Color("#e0524f", 0.8))
	for cell: Vector2i in _paths:
		_add_box(_highlights, _to_world(cell) + Vector3(0, 0.01, 0), Vector3(0.82, 0.02, 0.82),
			Color(TEAM_COLORS[unit.team], 0.5))
	_add_box(_highlights, _to_world(unit.cell) + Vector3(0, 0.01, 0), Vector3(0.95, 0.02, 0.95),
		Color("#e8c15a"))
	_hud.show_state(_state, _attack_index)


func _clear_highlights() -> void:
	for child: Node in _highlights.get_children():
		child.queue_free()


## Pole pod kurzorem. Myš míří skrz zdi na podlahu; figurky jsou vysoké, proto mají přednost.
func _hovered_cell(screen: Vector2) -> Vector2i:
	for height: float in [0.8, 0.45]:
		var cell: Vector2i = _cell_under(screen, height)
		if _state.unit_at(cell) != null:
			var centre: Vector3 = _to_world(cell)
			var hit: Vector3 = Plane(Vector3.UP, height).intersects_ray(
				_camera.project_ray_origin(screen), _camera.project_ray_normal(screen))
			if Vector2(hit.x - centre.x, hit.z - centre.z).length() < 0.35:
				return cell
	return _cell_under(screen)


## Zprůhlední zdi, přes které myš míří.
func _fade_walls(screen: Vector2, on_map: bool) -> void:
	var from: Vector3 = _camera.project_ray_origin(screen)
	var direction: Vector3 = _camera.project_ray_normal(screen)
	for wall: Array in _walls:
		var faded: bool = on_map and (wall[1] as AABB).intersects_ray(from, direction) != null
		var material := (wall[0] as MeshInstance3D).mesh.surface_get_material(0) as StandardMaterial3D
		material.albedo_color.a = 0.22 if faded else 1.0
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if faded \
			else BaseMaterial3D.TRANSPARENCY_DISABLED


func _tooltip_for(cell: Vector2i) -> String:
	if _state.grid.is_wall(cell):
		return "Wall\nImpassable"
	var lines: PackedStringArray = []
	var target: Unit = _state.unit_at(cell)
	if target != null:
		lines.append("%s   HP %d/%d   AC %d" % [
			target.display_name, target.hp, target.max_hp, target.ac])
		var unit: Unit = _state.current_unit()
		if target.team != unit.team and _state.winner() < 0 and not unit.is_down():
			lines.append(_attack_text(unit, target))
	if _state.grid.is_difficult(cell):
		lines.append("Difficult Terrain\nEntering costs 10 ft instead of 5 ft")
	return "\n".join(lines)


func _attack_text(unit: Unit, target: Unit) -> String:
	var attack: AttackData = unit.attacks[_attack_index]
	var preview: AttackRules.Preview = AttackRules.preview(_state, unit, target, attack)
	if not preview.in_range:
		return "%s: out of range" % attack.display_name
	var text: String = "%s: %d%% to hit (d20%+d vs AC %d)\nDamage %dd%d%+d %s" % [
		attack.display_name, roundi(preview.hit_chance * 100.0), attack.to_hit,
		preview.target_ac, attack.dice_count, attack.die_size, attack.damage_bonus,
		attack.damage_type]
	if attack.damage_type in target.vulnerabilities:
		text += " (vulnerable, x2)"
	if attack.damage_type in target.immunities:
		text += " (immune)"
	if not preview.advantage_reasons.is_empty():
		text += "\nAdvantage: " + ", ".join(preview.advantage_reasons)
	if not preview.disadvantage_reasons.is_empty():
		text += "\nDisadvantage: " + ", ".join(preview.disadvantage_reasons)
	if preview.auto_crit:
		text += "\nAny hit is a critical hit"
	return text


func _to_world(cell: Vector2i) -> Vector3:
	var half: Vector2 = Vector2(_state.grid.size - Vector2i.ONE) / 2.0
	return Vector3(cell.x - half.x, 0.0, cell.y - half.y)


func _cell_under(screen: Vector2, height: float = 0.0) -> Vector2i:
	var hit: Variant = Plane(Vector3.UP, height).intersects_ray(
		_camera.project_ray_origin(screen), _camera.project_ray_normal(screen))
	if hit == null:
		return Vector2i(-1, -1)
	var point: Vector3 = hit
	var half: Vector2 = Vector2(_state.grid.size - Vector2i.ONE) / 2.0
	return Vector2i(roundi(point.x + half.x), roundi(point.z + half.y))


func _build_map() -> void:
	for y: int in _state.grid.size.y:
		for x: int in _state.grid.size.x:
			var cell := Vector2i(x, y)
			var color := Color("#56545c") if (x + y) % 2 == 0 else Color("#4a4952")
			if _state.grid.is_difficult(cell):
				color = Color("#6e5a3c")
			_add_box(self, _to_world(cell) + Vector3(0, -0.1, 0), Vector3(0.96, 0.2, 0.96), color)
			if _state.grid.is_wall(cell):
				var centre: Vector3 = _to_world(cell) + Vector3(0, 0.6, 0)
				var box := Vector3(1.0, 1.2, 1.0)
				_walls.append([_add_box(self, centre, box, Color("#2f2e35")),
					AABB(centre - box / 2.0, box)])


## Dočasné figurky, dokud nebudou modely.
func _build_unit(unit: Unit) -> Node3D:
	var node := Node3D.new()
	node.position = _to_world(unit.cell)
	add_child(node)
	var base := CylinderMesh.new()
	base.top_radius = 0.38
	base.bottom_radius = 0.4
	base.height = 0.08
	_add_mesh(node, base, Vector3(0, 0.05, 0), TEAM_COLORS[unit.team])
	var body := CapsuleMesh.new()
	body.radius = 0.22
	body.height = 0.9
	_add_mesh(node, body, Vector3(0, 0.55, 0),
		Color("#cfc4a8") if unit.team == TestMap.ENEMY_TEAM else Color("#8b929c"))
	node.get_child(-1).name = "Body"
	var label := Label3D.new()
	label.name = "Name"
	label.position = Vector3(0, 1.3, 0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size = 0.006
	node.add_child(label)
	return node


func _update_unit(unit: Unit) -> void:
	var node: Node3D = _unit_nodes[unit.id]
	node.visible = not unit.dead
	(node.get_node("Name") as Label3D).text = "%s\n%d/%d" % [unit.display_name, unit.hp, unit.max_hp]
	var body: Node3D = node.get_node("Body")
	body.rotation_degrees.z = 90.0 if unit.prone else 0.0
	body.position.y = 0.3 if unit.prone else 0.55


func _add_box(parent: Node, at: Vector3, box_size: Vector3, color: Color) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = box_size
	return _add_mesh(parent, box, at, color)


func _add_mesh(parent: Node, mesh: PrimitiveMesh, at: Vector3, color: Color) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	parent.add_child(instance)
	return instance


func _build_environment() -> void:
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.85, 0.68)
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.shadow_enabled = true
	add_child(sun)

	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#20222e")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#565d7a")
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)

	_camera_pivot = Node3D.new()
	_camera_pivot.rotation_degrees.y = 45.0
	add_child(_camera_pivot)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = 14.0
	# Mapa posunutá doleva, vpravo je log.
	_camera.h_offset = 2.5
	_camera.rotation_degrees.x = -45.0
	_camera.position = Vector3(0, 20, 20)
	_camera_pivot.add_child(_camera)


func _capture(path: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()
