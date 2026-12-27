class_name LightView
extends Node3D
## Zdroj světla na mapě: předmět, plamen a mihotající se světlo.

const DUNGEON: String = "res://assets/kaykit/dungeon/"
const HALLOWEEN: String = "res://assets/kaykit/halloween/"

var _light: OmniLight3D
var _energy: float = 0.0
var _time: float = 0.0


func setup(source: LightSource, on_block: bool) -> void:
	_time = source.cell.x * 1.7 + source.cell.y * 0.9
	var height: float = 1.1
	match source.kind:
		"campfire":
			# Na překážce je ohniště výš.
			var base: float = 0.0
			_fire_pit(base)
			height = 0.6
			_add_flame(Vector3(0, 0.3, 0), 0.16, 28)
		"lantern", "lamp":
			_prop(HALLOWEEN + "lantern_standing", 1.0)
			height = 1.0
			_add_flame(Vector3(0, 0.82, 0), 0.04, 6)
		_:
			# Louče na tyči v rohu pole, ať jde na pole vstoupit.
			_post(Vector3(-0.38, 0.0, -0.38))
			height = 1.3
			_add_flame(Vector3(-0.38, 1.22, -0.38), 0.07, 14)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.62, 0.3)
	_energy = 2.6
	_light.omni_range = source.bright + source.dim + 0.8
	_light.omni_attenuation = 0.7
	_light.shadow_enabled = true
	_light.position = Vector3(0, height, 0)
	add_child(_light)


func _process(delta: float) -> void:
	_time += delta
	_light.light_energy = _energy * (1.0 + 0.07 * sin(_time * 11.0) + 0.05 * sin(_time * 23.0))


func _prop(path: String, height: float) -> void:
	var full: String = path + ".gltf.glb"
	if not ResourceLoader.exists(full):
		full = path + ".gltf"
	var node: Node3D = load(full).instantiate()
	var mesh := node as MeshInstance3D
	if mesh == null:
		mesh = node.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var box: AABB = mesh.mesh.get_aabb()
	node.scale = Vector3.ONE * (height / box.size.y)
	add_child(node)


func _post(at: Vector3) -> void:
	var pole := CylinderMesh.new()
	pole.top_radius = 0.045
	pole.bottom_radius = 0.06
	pole.height = 1.15
	_mesh(pole, at + Vector3(0, 0.575, 0), Color("#4a3426"))
	var cup := CylinderMesh.new()
	cup.top_radius = 0.1
	cup.bottom_radius = 0.06
	cup.height = 0.12
	_mesh(cup, at + Vector3(0, 1.16, 0), Color("#3b3b44"))


func _fire_pit(base: float) -> void:
	for i: int in 3:
		var log_mesh := CylinderMesh.new()
		log_mesh.top_radius = 0.07
		log_mesh.bottom_radius = 0.07
		log_mesh.height = 0.6
		var part: MeshInstance3D = _mesh(log_mesh, Vector3(0, base + 0.1 + i * 0.03, 0),
			Color("#3f2a1e"))
		part.rotation = Vector3(PI / 2.0, i * PI / 3.0, 0)
	for i: int in 9:
		var stone := SphereMesh.new()
		stone.radius = 0.09
		stone.height = 0.14
		_mesh(stone, Vector3(cos(i * TAU / 9.0) * 0.36, base + 0.06, sin(i * TAU / 9.0) * 0.36),
			Color("#57545e"))


func _mesh(mesh: PrimitiveMesh, at: Vector3, color: Color) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	add_child(instance)
	return instance


func _add_flame(at: Vector3, radius: float, amount: int) -> void:
	var flame := CPUParticles3D.new()
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * radius * 1.1
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	cube.material = material
	flame.mesh = cube
	flame.amount = amount
	flame.lifetime = 0.55
	flame.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	flame.emission_sphere_radius = radius * 0.6
	flame.direction = Vector3.UP
	flame.spread = 12.0
	flame.initial_velocity_min = 0.35
	flame.initial_velocity_max = 0.75
	flame.gravity = Vector3(0, 0.5, 0)
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color("#fff0a0"), Color("#ff8a20"), Color("#b02a10")])
	ramp.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	flame.color_ramp = ramp
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1))
	shrink.add_point(Vector2(1, 0.1))
	flame.scale_amount_curve = shrink
	flame.position = at
	add_child(flame)
