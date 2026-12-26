extends Node3D
## Prohlížeč animací. Klávesy 1-4 přepínají animaci, šipky otáčejí kameru.
## S argumentem `-- --capture <složka>` uloží snímky jednotlivých póz a skončí.

const MODEL: PackedScene = preload("res://fighter.glb")
const NAMES: Array[String] = ["idle", "walk", "attack", "death"]
const LOOPED: Array[String] = ["idle", "walk"]
## Časy (v sekundách), ve kterých se při capture fotí.
const SHOTS: Dictionary = {
	"idle": [0.0],
	"walk": [0.0, 0.25],
	"attack": [0.38, 0.55],
	"death": [0.25, 1.1],
}

var _player: AnimationPlayer
var _pivot: Node3D
var _label: Label


func _ready() -> void:
	_build_stage()
	var model: Node3D = MODEL.instantiate()
	add_child(model)
	_player = model.find_child("AnimationPlayer") as AnimationPlayer
	for anim_name: String in NAMES:
		var looped: bool = anim_name in LOOPED
		_player.get_animation(anim_name).loop_mode = (
			Animation.LOOP_LINEAR if looped else Animation.LOOP_NONE)
	_play("idle")

	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() == 2 and args[0] == "--capture":
		_capture(args[1])


func _process(delta: float) -> void:
	_pivot.rotate_y(Input.get_axis("ui_left", "ui_right") * delta * 2.0)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key.pressed and key.keycode >= KEY_1 and key.keycode <= KEY_4:
		_play(NAMES[key.keycode - KEY_1])


func _play(anim_name: String) -> void:
	_player.stop()
	_player.play(anim_name, 0.15)
	_label.text = "%s   |   1 idle  2 chůze  3 útok  4 smrt   |   šipky: kamera" % anim_name


func _capture(folder: String) -> void:
	for anim_name: String in NAMES:
		for time: float in SHOTS[anim_name]:
			_play(anim_name)
			_player.seek(time, true)
			_player.pause()
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var path: String = "%s/%s_%03d.png" % [folder, anim_name, roundi(time * 100)]
			get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()


func _build_stage() -> void:
	for x: int in range(-3, 4):
		for z: int in range(-3, 4):
			var tile := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(1.26, 0.2, 1.26)
			var material := StandardMaterial3D.new()
			material.albedo_color = Color("#56545c") if (x + z) % 2 else Color("#3c3b43")
			box.material = material
			tile.mesh = box
			tile.position = Vector3(x * 1.3, -0.1, z * 1.3)
			add_child(tile)

	_add_sun(Color(1.0, 0.82, 0.62), 1.3, Vector3(-45, -35, 0), true)
	_add_sun(Color(0.45, 0.6, 1.0), 0.35, Vector3(-25, 60, 0), false)
	_add_sun(Color(0.55, 0.7, 1.0), 0.8, Vector3(-35, 160, 0), false)

	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#20222e")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#454a63")
	environment.ssao_enabled = true
	environment.glow_enabled = true
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)

	_pivot = Node3D.new()
	_pivot.rotation_degrees.y = 35.0
	add_child(_pivot)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 3.8
	camera.rotation_degrees.x = -30.0
	camera.position = Vector3(0, 0.85 + 5.0, 8.66)
	_pivot.add_child(camera)

	var layer := CanvasLayer.new()
	_label = Label.new()
	_label.position = Vector2(20, 20)
	layer.add_child(_label)
	add_child(layer)


func _add_sun(color: Color, energy: float, degrees: Vector3, shadows: bool) -> void:
	var sun := DirectionalLight3D.new()
	sun.light_color = color
	sun.light_energy = energy
	sun.rotation_degrees = degrees
	sun.shadow_enabled = shadows
	add_child(sun)
