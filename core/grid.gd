class_name Grid
extends RefCounted
## Čtvercová mřížka (1 pole = 5 ft). Ví o zdech a těžkém terénu, ne o postavách.

var size: Vector2i
var _walls: Dictionary = {}
var _difficult: Dictionary = {}


func _init(grid_size: Vector2i) -> void:
	size = grid_size


func add_wall(cell: Vector2i) -> void:
	_walls[cell] = true


func add_difficult(cell: Vector2i) -> void:
	_difficult[cell] = true


func is_inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < size.x and cell.y < size.y


func is_wall(cell: Vector2i) -> bool:
	return _walls.has(cell)


func walls() -> Array:
	return _walls.keys()


func is_difficult(cell: Vector2i) -> bool:
	return _difficult.has(cell)


## Jde udělat krok mezi sousedními poli? Diagonála stojí stejně jako rovný krok,
## ale nesmí přes roh zdi.
func can_step(from: Vector2i, to: Vector2i) -> bool:
	var delta: Vector2i = to - from
	if delta == Vector2i.ZERO or absi(delta.x) > 1 or absi(delta.y) > 1:
		return false
	if not is_inside(to) or is_wall(to):
		return false
	if delta.x != 0 and delta.y != 0:
		return not (is_wall(from + Vector2i(delta.x, 0)) or is_wall(from + Vector2i(0, delta.y)))
	return true
