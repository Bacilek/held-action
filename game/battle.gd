extends Node3D
## Zobrazuje BattleState a posílá do něj příkazy. Pravidla jsou v core/.
## `-- --capture <soubor.png>` uloží snímek a skončí.

const STEP_SECONDS: float = 0.12
const TEAM_COLORS: Array[Color] = [Color("#3d7bc4"), Color("#b4383a")]

var _state: BattleState = TestMap.create()
var _unit_nodes: Dictionary = {}
var _paths: Dictionary = {}
var _selected: Unit
var _busy: bool = false

var _camera_pivot: Node3D
var _camera: Camera3D
var _highlights: Node3D
var _label: Label


func _ready() -> void:
	_build_environment()
	_build_map()
	for unit: Unit in _state.units.values():
		_unit_nodes[unit.id] = _build_unit(unit)
	_highlights = Node3D.new()
	add_child(_highlights)
	_select(null)

	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() == 2 and args[0] == "--capture":
		_select(_state.get_unit(1))
		_capture(args[1])


func _unhandled_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed:
		match click.button_index:
			MOUSE_BUTTON_LEFT:
				_click(_cell_under(click.position))
			MOUSE_BUTTON_RIGHT:
				_select(null)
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
			KEY_SPACE:
				if not _busy:
					_state.apply(RefreshMovementCommand.new())
					_select(_selected)


func _click(cell: Vector2i) -> void:
	if _busy:
		return
	var unit: Unit = _state.unit_at(cell)
	if unit != null:
		_select(unit)
	elif _selected != null and _paths.has(cell):
		_move(_selected, _paths[cell])


func _move(unit: Unit, path: Array[Vector2i]) -> void:
	var error: String = _state.apply(MoveCommand.new(unit.id, path))
	if not error.is_empty():
		_label.text = error
		return
	_busy = true
	_clear_highlights()
	var tween: Tween = create_tween()
	for cell: Vector2i in path:
		tween.tween_property(_unit_nodes[unit.id], "position", _to_world(cell), STEP_SECONDS)
	await tween.finished
	_busy = false
	_select(unit)


func _select(unit: Unit) -> void:
	_selected = unit
	_paths = {}
	_clear_highlights()
	var help: String = "LMB výběr a pohyb, RMB zrušit, Q/E kamera, kolečko zoom, mezerník obnoví pohyb"
	if unit == null:
		_label.text = help
		return
	_paths = Pathfinder.reachable(_state, unit)
	for cell: Vector2i in _paths:
		_add_box(_highlights, _to_world(cell) + Vector3(0, 0.01, 0), Vector3(0.82, 0.02, 0.82),
			Color(TEAM_COLORS[unit.team], 0.5))
	_add_box(_highlights, _to_world(unit.cell) + Vector3(0, 0.01, 0), Vector3(0.95, 0.02, 0.95),
		Color("#e8c15a"))
	_label.text = "%s: pohyb %d / %d ft\n%s" % [
		unit.display_name, unit.movement_left * 5, unit.speed * 5, help]


func _clear_highlights() -> void:
	for child: Node in _highlights.get_children():
		child.queue_free()


func _to_world(cell: Vector2i) -> Vector3:
	var half: Vector2 = Vector2(_state.grid.size - Vector2i.ONE) / 2.0
	return Vector3(cell.x - half.x, 0.0, cell.y - half.y)


func _cell_under(screen: Vector2) -> Vector2i:
	var hit: Variant = Plane(Vector3.UP, 0.0).intersects_ray(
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

	var layer := CanvasLayer.new()
	_label = Label.new()
	_label.position = Vector2(20, 16)
	layer.add_child(_label)
	add_child(layer)


func _capture(path: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()
