class_name LineOfSight
extends RefCounted
## Line of sight a krytí od zdí. SRD způsob určení na mřížce nepopisuje, viz docs/DEVIATIONS.md.
## Souřadnice jsou v polích, střed pole (x, y) je Vector2(x, y).

enum Cover { NONE, HALF, THREE_QUARTERS, TOTAL }

const AC_BONUS: Array[int] = [0, 2, 5, 0]
const NAMES: Array[String] = ["no cover", "half cover", "three-quarters cover", "total cover"]
## Jak daleko od středu pole leží zkoušené body.
const INSET: float = 0.4
const POINTS: Array[Vector2] = [
	Vector2(-INSET, -INSET), Vector2(INSET, -INSET), Vector2(-INSET, INSET), Vector2(INSET, INSET),
]


class Result:
	var cover: Cover
	## Odkud čára vede: vždy střed pole útočníka.
	var origin: Vector2
	## Kam na cíl je vidět: jeho střed, a když ho stíní zeď, první viditelný bod.
	var aim: Vector2
	## Při total cover místo, kde čára ze středu narazí do zdi.
	var hit: Vector2


static func check(grid: Grid, from: Vector2i, to: Vector2i) -> Result:
	var result := Result.new()
	result.origin = Vector2(from)
	result.aim = Vector2(to)
	var delta: Vector2i = to - from
	# Sousední pole: roh zdi nekryje, jen dvě zdi v rohu diagonálu úplně zavřou.
	if absi(delta.x) <= 1 and absi(delta.y) <= 1:
		if delta.x != 0 and delta.y != 0 and grid.is_wall(from + Vector2i(delta.x, 0)) \
				and grid.is_wall(from + Vector2i(0, delta.y)):
			result.cover = Cover.TOTAL
			result.hit = result.origin + Vector2(delta) / 2.0
		return result

	var visible: Array[Vector2] = []
	for point: Vector2 in POINTS:
		if first_wall_hit(grid, result.origin, result.aim + point) == Vector2.INF:
			visible.append(result.aim + point)
	var blocked: int = POINTS.size() - visible.size()
	if blocked == 4:
		result.cover = Cover.TOTAL
		result.hit = first_wall_hit(grid, result.origin, result.aim)
		if result.hit == Vector2.INF:
			result.hit = result.aim
		return result
	if blocked == 3:
		result.cover = Cover.THREE_QUARTERS
	elif blocked > 0:
		result.cover = Cover.HALF
	if first_wall_hit(grid, result.origin, result.aim) != Vector2.INF:
		result.aim = visible[0]
	return result


## Nejbližší průsečík úsečky se zdí, nebo Vector2.INF.
static func first_wall_hit(grid: Grid, from: Vector2, to: Vector2) -> Vector2:
	var nearest: Vector2 = Vector2.INF
	var start := Vector3(from.x, 0.5, from.y)
	var end := Vector3(to.x, 0.5, to.y)
	for wall: Vector2i in grid.walls():
		var box := AABB(Vector3(wall.x - 0.5, 0.0, wall.y - 0.5), Vector3.ONE)
		var hit: Variant = box.intersects_segment(start, end)
		if hit != null:
			var point := Vector2((hit as Vector3).x, (hit as Vector3).z)
			if nearest == Vector2.INF or from.distance_to(point) < from.distance_to(nearest):
				nearest = point
	return nearest
