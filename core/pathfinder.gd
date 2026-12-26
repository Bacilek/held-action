class_name Pathfinder
extends RefCounted
## Dijkstra přes mřížku. Při stejné ceně dává přednost cestě s méně diagonálami.

const DIRECTIONS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1),
]
## Váha jednoho pole pohybu vůči jedné diagonále (kvůli řazení).
const COST_WEIGHT: int = 1000


## Pole, na kterých může postava skončit: cell -> cesta (Array[Vector2i], bez startu).
static func reachable(state: BattleState, unit: Unit) -> Dictionary:
	var best: Dictionary = {unit.cell: 0}
	var paths: Dictionary = {unit.cell: [] as Array[Vector2i]}
	var open: Array[Vector2i] = [unit.cell]
	while not open.is_empty():
		var current: Vector2i = open[0]
		for cell: Vector2i in open:
			if best[cell] < best[current]:
				current = cell
		open.erase(current)

		for direction: Vector2i in DIRECTIONS:
			var next: Vector2i = current + direction
			if not state.grid.can_step(current, next):
				continue
			var cost: int = state.enter_cost(unit, next)
			if cost < 0:
				continue
			var diagonal: int = 1 if direction.x != 0 and direction.y != 0 else 0
			var score: int = best[current] + cost * COST_WEIGHT + diagonal
			@warning_ignore("integer_division")
			if score / COST_WEIGHT > unit.movement_left + unit.free_movement:
				continue
			if best.has(next) and best[next] <= score:
				continue
			best[next] = score
			var path: Array[Vector2i] = (paths[current] as Array[Vector2i]).duplicate()
			path.append(next)
			paths[next] = path
			if not open.has(next):
				open.append(next)

	# Přes spojence se projít dá, skončit na nich ne.
	for cell: Vector2i in paths.keys():
		if state.unit_at(cell) != null:
			paths.erase(cell)
	return paths


static func path_cost(state: BattleState, unit: Unit, path: Array[Vector2i]) -> int:
	var total: int = 0
	for cell: Vector2i in path:
		total += state.enter_cost(unit, cell)
	return total
