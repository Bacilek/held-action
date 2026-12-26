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
	## Bod v poli útočníka, odkud je na cíl vidět nejlépe.
	var origin: Vector2
	## Při total cover místo, kde čára ze středu narazí do zdi.
	var hit: Vector2


static func check(grid: Grid, from: Vector2i, to: Vector2i) -> Result:
	var result := Result.new()
	var best: int = 5
	var starts: Array[Vector2] = [Vector2.ZERO]
	starts.append_array(POINTS)
	for start: Vector2 in starts:
		var origin: Vector2 = Vector2(from) + start
		var blocked: int = 0
		for point: Vector2 in POINTS:
			if first_wall_hit(grid, origin, Vector2(to) + point) != Vector2.INF:
				blocked += 1
		if blocked < best:
			best = blocked
			result.origin = origin
	if best == 4:
		result.cover = Cover.TOTAL
		result.origin = Vector2(from)
		result.hit = first_wall_hit(grid, Vector2(from), Vector2(to))
		if result.hit == Vector2.INF:
			result.hit = Vector2(to)
	elif best == 3:
		result.cover = Cover.THREE_QUARTERS
	elif best > 0:
		result.cover = Cover.HALF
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
