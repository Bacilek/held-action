class_name FogView
extends Node3D
## Fog of war pro hrdiny: neprozkoumaná pole jsou skoro černá, prozkoumaná bez výhledu ztlumená.

const UNKNOWN := Color(0.02, 0.02, 0.04, 0.93)
const REMEMBERED := Color(0.02, 0.02, 0.05, 0.62)

## `-- --nofog` mlhu vypne (ladění, snímky).
var enabled: bool = not OS.get_cmdline_user_args().has("--nofog")

var _visible_cells: Dictionary = {}
var _explored: Dictionary = {}
var _tiles: Dictionary = {}


## Přepočítá, co tým vidí.
func update(state: BattleState, team: int) -> void:
	for y: int in state.grid.size.y:
		for x: int in state.grid.size.x:
			var cell := Vector2i(x, y)
			var seen: bool = not enabled or Vision.team_sees(state, team, cell)
			_visible_cells[cell] = seen
			if seen:
				_explored[cell] = true


func sees(cell: Vector2i) -> bool:
	return not enabled or _visible_cells.get(cell, false)


func explored(cell: Vector2i) -> bool:
	return not enabled or _explored.has(cell)


## Stěna je vidět, když je vidět pole vedle ní.
func wall_state(cell: Vector2i) -> int:
	var result: int = 0
	for y: int in range(cell.y - 1, cell.y + 2):
		for x: int in range(cell.x - 1, cell.x + 2):
			var near := Vector2i(x, y)
			if near != cell and sees(near):
				return 2
			if near != cell and explored(near):
				result = 1
	return result


## Položí nebo překreslí mlhu nad polem na světové pozici `at`.
func paint(cell: Vector2i, at: Vector3) -> void:
	var tile: MeshInstance3D = _tiles.get(cell)
	if tile == null:
		var box := BoxMesh.new()
		box.size = Vector3(1.0, 0.004, 1.0)
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		box.material = material
		tile = MeshInstance3D.new()
		tile.mesh = box
		tile.position = at + Vector3(0, 0.004, 0)
		add_child(tile)
		_tiles[cell] = tile
	tile.visible = not sees(cell)
	(tile.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = \
		REMEMBERED if explored(cell) else UNKNOWN
