class_name Grid
extends RefCounted
## Čtvercová mřížka (1 pole = 5 ft). Ví o zdech a těžkém terénu, ne o postavách.

var size: Vector2i
var _walls: Dictionary = {}
var _difficult: Dictionary = {}
## Nízké překážky: neprůchozí, střílet se přes ně dá.
var _low: Dictionary = {}
## Okolní světlo (Vision.Light): 2 = bright, 0 = tma.
var ambient: int = 2
var lights: Array[LightSource] = []
## Paměti pro Vision.
var light_cache: Dictionary = {}
var sight_cache: Dictionary = {}
var spread_cache: Dictionary = {}


func _init(grid_size: Vector2i) -> void:
	size = grid_size


func add_wall(cell: Vector2i) -> void:
	_walls[cell] = true
	light_cache.clear()
	sight_cache.clear()
	spread_cache.clear()


func add_difficult(cell: Vector2i) -> void:
	_difficult[cell] = true


func add_light(source: LightSource) -> void:
	lights.append(source)
	light_cache.clear()


func is_inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < size.x and cell.y < size.y


func is_wall(cell: Vector2i) -> bool:
	return _walls.has(cell)


func add_low(cell: Vector2i) -> void:
	_low[cell] = true


func is_low(cell: Vector2i) -> bool:
	return _low.has(cell)


func lows() -> Array:
	return _low.keys()


## Pole, na které se nedá vstoupit.
func is_blocked(cell: Vector2i) -> bool:
	return is_wall(cell) or is_low(cell)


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
	if not is_inside(to) or is_blocked(to):
		return false
	if delta.x != 0 and delta.y != 0:
		return not (is_blocked(from + Vector2i(delta.x, 0)) or is_blocked(from + Vector2i(0, delta.y)))
	return true
