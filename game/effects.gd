class_name Effects
extends RefCounted
## Střely, záblesky a plovoucí čísla. Všechno se po doběhnutí samo smaže.

const HEAL_COLOR := Color("#7dff8a")
const MISS_COLOR := Color("#d8d8d8")
const DAMAGE_COLOR := Color("#ff5a52")
const COLORS: Dictionary = {
	"Fire": Color("#ff8a2a"), "Force": Color("#c48bff"), "Radiant": Color("#ffe27a"),
	"Necrotic": Color("#7dffc8"),
}
const ARROW_COLOR := Color("#e6d3a8")


static func color_of(damage_type: String) -> Color:
	return COLORS.get(damage_type, ARROW_COLOR)


## Střela z bodu do bodu. Magie svítí a je kulatá, šíp je tenká tyčka.
static func projectile(parent: Node3D, from: Vector3, to: Vector3, color: Color,
		delay: float, flight: float) -> void:
	var magic: bool = color != ARROW_COLOR
	var mesh: PrimitiveMesh
	if magic:
		var ball := SphereMesh.new()
		ball.radius = 0.2
		ball.height = 0.4
		mesh = ball
	else:
		var stick := BoxMesh.new()
		stick.size = Vector3(0.06, 0.06, 0.5)
		mesh = stick
	var shot := _instance(parent, mesh, color, from)
	shot.visible = false
	if not from.is_equal_approx(to):
		shot.look_at_from_position(from, to, Vector3.UP)
	if magic:
		var light := OmniLight3D.new()
		light.light_color = color
		light.light_energy = 2.5
		light.omni_range = 2.5
		shot.add_child(light)
	# Stopa za střelou.
	var trail := _particles(color if magic else Color(1, 1, 1), 24 if magic else 10,
		0.13 if magic else 0.04)
	trail.local_coords = false
	trail.lifetime = 0.22
	trail.gravity = Vector3.ZERO
	trail.emitting = false
	shot.add_child(trail)
	# Šíp letí obloukem a míří po směru letu.
	var arc: float = 0.0 if magic else 0.12 * from.distance_to(to)
	var move := func(t: float) -> void:
		var at: Vector3 = from.lerp(to, t) + Vector3.UP * arc * 4.0 * t * (1.0 - t)
		if not at.is_equal_approx(shot.position):
			shot.look_at_from_position(shot.position, at, Vector3.UP)
		shot.position = at
	var tween: Tween = shot.create_tween()
	tween.tween_interval(delay)
	tween.tween_callback(shot.show)
	tween.tween_callback(trail.set_emitting.bind(true))
	tween.tween_method(move, 0.0, 1.0, flight)
	tween.tween_callback(shot.queue_free)


## Sprška jisker (nebo prachu) do všech stran.
static func sparks(parent: Node3D, at: Vector3, color: Color, amount: int, delay: float) -> void:
	var particles := _particles(color, amount, 0.07)
	particles.position = at
	particles.emitting = false
	particles.one_shot = true
	particles.explosiveness = 0.95
	particles.lifetime = 0.45
	particles.direction = Vector3.UP
	particles.spread = 100.0
	particles.initial_velocity_min = 1.8
	particles.initial_velocity_max = 4.0
	particles.gravity = Vector3(0, -9.0, 0)
	parent.add_child(particles)
	var tween: Tween = particles.create_tween()
	tween.tween_interval(delay)
	tween.tween_callback(particles.set_emitting.bind(true))
	tween.tween_interval(0.8)
	tween.tween_callback(particles.queue_free)


## Koule, která roste v ruce sesilatele, než kouzlo vyletí.
static func charge(parent: Node3D, at: Vector3, color: Color, seconds: float) -> void:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	var orb := _instance(parent, ball, color, at)
	orb.scale = Vector3.ONE * 0.02
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 2.0
	light.omni_range = 2.5
	orb.add_child(light)
	var tween: Tween = orb.create_tween()
	tween.tween_property(orb, "scale", Vector3.ONE * 0.22, seconds)
	tween.tween_callback(orb.queue_free)


static func _particles(color: Color, amount: int, size: float) -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cube.material = material
	particles.mesh = cube
	particles.amount = amount
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1))
	shrink.add_point(Vector2(1, 0))
	particles.scale_amount_curve = shrink
	return particles


## Rozpínající se koule v místě dopadu.
static func burst(parent: Node3D, at: Vector3, color: Color, radius: float, delay: float) -> void:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	var flash := _instance(parent, ball, Color(color, 0.7), at)
	flash.scale = Vector3.ONE * 0.05
	flash.visible = false
	var material := ball.material as StandardMaterial3D
	var tween: Tween = flash.create_tween()
	tween.tween_interval(delay)
	tween.tween_callback(flash.show)
	tween.tween_property(flash, "scale", Vector3.ONE * radius, 0.25)
	tween.parallel().tween_property(material, "albedo_color:a", 0.0, 0.35)
	tween.tween_callback(flash.queue_free)


static func float_text(parent: Node3D, at: Vector3, text: String, color: Color,
		delay: float) -> void:
	var label := Label3D.new()
	label.text = text
	label.modulate = color
	label.font_size = 80
	label.outline_size = 24
	label.pixel_size = 0.007
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.position = at
	label.visible = false
	parent.add_child(label)
	var tween: Tween = label.create_tween()
	tween.tween_interval(delay)
	tween.tween_callback(label.show)
	tween.tween_property(label, "position", at + Vector3(0, 0.9, 0), 0.9)
	tween.tween_callback(label.queue_free)


static func _instance(parent: Node3D, mesh: PrimitiveMesh, color: Color,
		at: Vector3) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	parent.add_child(instance)
	return instance
