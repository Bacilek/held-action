class_name MapView
extends RefCounted
## Dlaždice, zdi a překážky z KayKit Dungeon. Díly se natáhnou na velikost pole.

const DIR: String = "res://assets/kaykit/dungeon/"


## Vloží díl tak, aby vyplnil kvádr `size` se spodní stranou uprostřed v `base`.
static func place(parent: Node, file: String, base: Vector3, size: Vector3,
		tint: Color) -> MeshInstance3D:
	var path: String = DIR + file + ".gltf.glb"
	if not ResourceLoader.exists(path):
		path = DIR + file + ".gltf"
	var scene: Node = load(path).instantiate()
	var source: MeshInstance3D = scene as MeshInstance3D
	if source == null:
		source = scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var instance := MeshInstance3D.new()
	instance.mesh = source.mesh
	var box: AABB = source.mesh.get_aabb()
	instance.scale = size / box.size
	instance.position = base - Vector3(box.get_center().x, box.position.y, box.get_center().z) \
		* instance.scale
	# Vlastní kopie materiálu: ztlumení a průhlednost zdi se nepřenáší na ostatní.
	for i: int in source.mesh.get_surface_count():
		var material := source.mesh.surface_get_material(i).duplicate() as StandardMaterial3D
		material.albedo_color = tint
		instance.set_surface_override_material(i, material)
	parent.add_child(instance)
	scene.free()
	return instance
