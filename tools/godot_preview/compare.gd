extends SceneTree
## Srovnání vlastních figurek (A) a KayKit (B) pod stejným světlem.
## godot --path tools/godot_preview --fixed-fps 30 -s res://compare.gd -- <složka snímků>
## Záběr po záběru s ostrým střihem; `still.png` jsou obě sestavy nad sebou.

const CLASSES: Array[String] = ["fighter", "rogue", "cleric", "wizard", "skeleton"]
const KAYKIT: Dictionary = {
	"fighter": ["Knight", ["1H_Sword", "Round_Shield", "Knight_Helmet", "Knight_Cape"]],
	"rogue": ["Rogue_Hooded", ["Knife", "Knife_Offhand", "Rogue_Cape"]],
	"cleric": ["Barbarian", ["1H_Axe", "Barbarian_Round_Shield", "Barbarian_Hat"]],
	"wizard": ["Mage", ["2H_Staff", "Mage_Hat", "Mage_Cape"]],
	"skeleton": ["Skeleton_Warrior", ["Skeleton_Warrior_Helmet", "Skeleton_Warrior_Cloak"]],
}
## [sestava, délka ve snímcích, animace A, animace B]
const SHOTS: Array = [
	["fighter", 54, "idle", "Idle"],
	["fighter", 54, "attack", "1H_Melee_Attack_Chop"],
	["fighter", 48, "walk", "Walking_A"],
	["fighter", 54, "death", "Death_A"],
	["rogue", 36, "", "Dualwield_Melee_Attack_Slice"],
	["cleric", 36, "", "1H_Melee_Attack_Chop"],
	["wizard", 42, "", "Spellcast_Shoot"],
	["skeleton", 36, "", "1H_Melee_Attack_Slice_Diagonal"],
	["all", 90, "", "Idle"],
]
## Výška figurek KayKit sjednocená s vlastními.
const KAYKIT_SCALE: float = 0.82

var _view: SubViewport
var _camera: Camera3D
var _stage: Node3D
var _out: String
var _frame: int = 0


func _initialize() -> void:
	_run()


func _run() -> void:
	_out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(_out + "/c")
	_view = SubViewport.new()
	_view.size = Vector2i(1080, 1920)
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_view)
	_build_world()
	for shot: Array in SHOTS:
		_build_shot(shot[0], shot[2], shot[3])
		print("shot ", shot[0], " ", shot[3], " at frame ", _frame)
		for i: int in shot[1]:
			await process_frame
			# Vynucené vykreslení: nezávisí na tom, jestli je displej zapnutý.
			RenderingServer.force_draw(false)
			_view.get_texture().get_image().save_jpg("%s/c/%04d.jpg" % [_out, _frame], 0.93)
			_frame += 1
	_view.get_texture().get_image().save_png(_out + "/still.png")
	print("frames ", _frame)
	quit()


func _build_shot(who: String, own_anim: String, kit_anim: String) -> void:
	if _stage != null:
		_stage.free()
	_stage = Node3D.new()
	_view.add_child(_stage)
	if who == "all":
		# Nahoře A, dole B; řada napříč obrazem.
		_camera.size = 13.5
		for i: int in CLASSES.size():
			var x: float = (i - 2) * 1.05
			var z: float = 0.7 if i % 2 else -0.7
			_own(CLASSES[i], Vector3(x, 0, -3.4 + z), "")
			_kit(CLASSES[i], Vector3(x, 0, 3.4 + z), "Idle")
	else:
		_camera.size = 7.0
		_own(who, Vector3(-0.98, 0, 0), own_anim)
		_kit(who, Vector3(0.98, 0, 0), kit_anim)


func _own(who: String, at: Vector3, anim: String) -> void:
	var file: String = "fighter_anim" if who == "fighter" and not anim.is_empty() else who
	var model: Node3D = load("res://own/%s.glb" % file).instantiate()
	_place(model, who, at, 1.0)
	_play(model, anim)


func _kit(who: String, at: Vector3, anim: String) -> void:
	var model: Node3D = load("res://kaykit/%s.glb" % KAYKIT[who][0]).instantiate()
	var wanted: Array = KAYKIT[who][1]
	for part: Node in model.find_children("*", "BoneAttachment3D", true, false):
		for child: Node in part.get_children():
			(child as Node3D).visible = String(child.name) in wanted
	if who == "skeleton":
		var skeleton := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		_hold(skeleton, "handslot.r", "Skeleton_Blade")
		_hold(skeleton, "handslot.l", "Skeleton_Shield_Small_A")
	_place(model, who, at, KAYKIT_SCALE)
	_play(model, anim)


func _hold(skeleton: Skeleton3D, bone_name: String, item: String) -> void:
	var slot := BoneAttachment3D.new()
	slot.bone_name = bone_name
	skeleton.add_child(slot)
	slot.add_child(load("res://kaykit/%s.gltf" % item).instantiate())


## Figurka na podstavci v barvě týmu, natočená mírně ke kameře.
func _place(model: Node3D, who: String, at: Vector3, size: float) -> void:
	var plinth := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.6
	disc.bottom_radius = 0.64
	disc.height = 0.1
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#b4383a") if who == "skeleton" else Color("#3d7bc4")
	disc.material = material
	plinth.mesh = disc
	plinth.position = at + Vector3(0, 0.05, 0)
	_stage.add_child(plinth)
	model.position = at + Vector3(0, 0.1, 0)
	model.scale = Vector3.ONE * size
	model.rotation_degrees.y = 14.0
	_stage.add_child(model)


func _play(model: Node3D, anim: String) -> void:
	var players: Array[Node] = model.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty() or anim.is_empty():
		return
	var player := players[0] as AnimationPlayer
	if not player.has_animation(anim):
		push_error("chybí animace " + anim)
		return
	if anim in ["idle", "walk", "Idle", "Walking_A"]:
		player.get_animation(anim).loop_mode = Animation.LOOP_LINEAR
	player.play(anim)


func _build_world() -> void:
	for x: int in range(-8, 9):
		for z: int in range(-10, 11):
			var tile := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(1.26, 0.2, 1.26)
			var material := StandardMaterial3D.new()
			material.albedo_color = Color("#56545c") if (x + z) % 2 else Color("#3c3b43")
			box.material = material
			tile.mesh = box
			tile.position = Vector3(x * 1.3, -0.1, z * 1.3)
			_view.add_child(tile)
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
	_view.add_child(world)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.rotation_degrees.x = -28.0
	_camera.position = Vector3(0, 1.1, 0) + Vector3(0, sin(deg_to_rad(28)), cos(deg_to_rad(28))) * 20.0
	_view.add_child(_camera)


func _add_sun(color: Color, energy: float, degrees: Vector3, shadows: bool) -> void:
	var sun := DirectionalLight3D.new()
	sun.light_color = color
	sun.light_energy = energy
	sun.rotation_degrees = degrees
	sun.shadow_enabled = shadows
	_view.add_child(sun)
