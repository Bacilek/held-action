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
	_hud.end_turn_pressed.connect(_end_turn)
	add_child(_hud)
	_state.apply(StartBattleCommand.new())
	_refresh()
	if capturing:
		_capture(args[1])


func _process(_delta: float) -> void:
	var mouse: Vector2 = get_viewport().get_mouse_position()
	_hud.show_tooltip(_terrain_text(_hovered_cell(mouse)), mouse)


func _unhandled_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed:
		match click.button_index:
			MOUSE_BUTTON_LEFT:
				_click(_cell_under(click.position))
			MOUSE_BUTTON_WHEEL_UP:
				_camera.size = maxf(6.0, _camera.size - 1.0)
			MOUSE_BUTTON_WHEEL_DOWN:
				_camera.size = minf(18.0, _camera.size + 1.0)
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
			KEY_SPACE:
				_end_turn()


func _click(cell: Vector2i) -> void:
	if not _busy and _paths.has(cell):
		_move(_state.current_unit(), _paths[cell])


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
	if not _busy and _state.apply(DashCommand.new(_state.current_unit().id)).is_empty():
		_refresh()


func _end_turn() -> void:
	if not _busy and _state.apply(EndTurnCommand.new()).is_empty():
		_refresh()


## Zvýrazní postavu na tahu, její dosah a překreslí HUD.
func _refresh() -> void:
	var unit: Unit = _state.current_unit()
	_paths = Pathfinder.reachable(_state, unit)
	_clear_highlights()
	for cell: Vector2i in _paths:
		_add_box(_highlights, _to_world(cell) + Vector3(0, 0.01, 0), Vector3(0.82, 0.02, 0.82),
			Color(TEAM_COLORS[unit.team], 0.5))
	_add_box(_highlights, _to_world(unit.cell) + Vector3(0, 0.01, 0), Vector3(0.95, 0.02, 0.95),
		Color("#e8c15a"))
	_hud.show_state(_state)


func _clear_highlights() -> void:
	for child: Node in _highlights.get_children():
		child.queue_free()


## Pole pod kurzorem. Zdi jsou vysoké, proto se zkouší i roviny nad podlahou.
func _hovered_cell(screen: Vector2) -> Vector2i:
	for height: float in [1.2, 0.6]:
		var cell: Vector2i = _cell_under(screen, height)
		if _state.grid.is_wall(cell):
			return cell
	return _cell_under(screen)


func _terrain_text(cell: Vector2i) -> String:
	if _state.grid.is_wall(cell):
		return "Zeď\nNeprůchozí"
	if _state.grid.is_difficult(cell):
		return "Těžký terén\nVstup na pole stojí 10 ft místo 5 ft"
	return ""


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
				_add_box(self, _to_world(cell) + Vector3(0, 0.6, 0), Vector3(1.0, 1.2, 1.0),
					Color("#2f2e35"))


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
	var label := Label3D.new()
	label.text = unit.display_name
	label.position = Vector3(0, 1.3, 0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size = 0.006
	node.add_child(label)
	return node


func _add_box(parent: Node, at: Vector3, box_size: Vector3, color: Color) -> void:
	var box := BoxMesh.new()
	box.size = box_size
	_add_mesh(parent, box, at, color)


func _add_mesh(parent: Node, mesh: PrimitiveMesh, at: Vector3, color: Color) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	parent.add_child(instance)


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
	_camera.size = 13.0
	_camera.rotation_degrees.x = -45.0
	_camera.position = Vector3(0, 20, 20)
	_camera_pivot.add_child(_camera)


func _capture(path: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()
