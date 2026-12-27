extends SceneTree
## Postavy složené z KayKit (tools/blender/kitbash.py) v dungeonu ze stejné sady.
## godot --path tools/godot_preview -s res://kit.gd -- <výstup.png>

const FIGURES: Array = [
	["kaykit/Knight", ["1H_Sword", "Round_Shield", "Knight_Helmet"], "Idle"],
	["own/wight", [], "Idle"],
	["own/dwarf_cleric", [], "Idle"],
	["own/goblin", [], "Idle"],
	["kaykit/Skeleton_Warrior", ["Skeleton_Warrior_Helmet"], "Idle"],
]


func _initialize() -> void:
	_run()


func _run() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(1800, 1000)
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	for x: int in range(-3, 4):
		for z: int in range(-2, 4):
			_prop(view, "floor_tile_large", Vector3(x * 4.0, 0, z * 4.0))
	for x: int in range(-3, 4):
		_prop(view, "wall_arched" if x == 0 else ("wall_cracked" if x % 2 else "wall"),
			Vector3(x * 4.0, 0, -4.5))
	_prop(view, "barrel_large", Vector3(-5.6, 0, -2.4))
	_prop(view, "crates_stacked", Vector3(5.6, 0, -2.6))
	for x: float in [-3.0, 3.0]:
		_prop(view, "torch_mounted", Vector3(x, 1.8, -4.0))
		var fire := OmniLight3D.new()
		fire.light_color = Color(1.0, 0.6, 0.3)
		fire.light_energy = 3.0
		fire.omni_range = 6.0
		fire.position = Vector3(x, 2.6, -3.2)
		view.add_child(fire)
	for i: int in FIGURES.size():
		var model: Node3D = load("res://%s.glb" % FIGURES[i][0]).instantiate()
		model.position = Vector3((i - 2) * 2.2, 0.05, 0.4)
		model.rotation_degrees.y = 8.0
		view.add_child(model)
		if not FIGURES[i][1].is_empty():
			for part: Node in model.find_children("*", "BoneAttachment3D", true, false):
				for child: Node in part.get_children():
					(child as Node3D).visible = String(child.name) in FIGURES[i][1]
		var players: Array[Node] = model.find_children("*", "AnimationPlayer", true, false)
		if not players.is_empty():
			(players[0] as AnimationPlayer).play(FIGURES[i][2])
	for sun: Array in [[Color(1.0, 0.82, 0.62), 1.25, Vector3(-45, -35, 0), true],
			[Color(0.45, 0.6, 1.0), 0.45, Vector3(-25, 60, 0), false],
			[Color(0.55, 0.7, 1.0), 0.7, Vector3(-35, 160, 0), false]]:
		var light := DirectionalLight3D.new()
		light.light_color = sun[0]
		light.light_energy = sun[1]
		light.rotation_degrees = sun[2]
		light.shadow_enabled = sun[3]
		view.add_child(light)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#20222e")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#454a63")
	environment.ssao_enabled = true
	environment.glow_enabled = true
	var world := WorldEnvironment.new()
	world.environment = environment
	view.add_child(world)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 6.4
	camera.rotation_degrees.x = -24.0
	camera.position = Vector3(0, 1.5, 0) + Vector3(0, sin(deg_to_rad(24)), cos(deg_to_rad(24))) * 20.0
	view.add_child(camera)
	for i: int in 40:
		await process_frame
		RenderingServer.force_draw(false)
	view.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	quit()


func _prop(view: Node, file: String, at: Vector3) -> void:
	var path: String = "res://kaykit/%s.gltf.glb" % file
	if not ResourceLoader.exists(path):
		path = "res://kaykit/%s.glb" % file
	if not ResourceLoader.exists(path):
		path = "res://kaykit/%s.gltf" % file
	var node: Node3D = load(path).instantiate()
	node.position = at
	# Prostředí ztlumené a do studena, ať postavy vystupují.
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false) \
			+ ([node] if node is MeshInstance3D else []):
		for i: int in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(i).duplicate() as StandardMaterial3D
			material.albedo_color = Color(0.34, 0.33, 0.4)
			mesh.set_surface_override_material(i, material)
	view.add_child(node)
