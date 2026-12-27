class_name Vision
extends RefCounted
## Světlo a vidění podle SRD: ve tmě vidí jen darkvision (v jejím dosahu),
## v bright i dim light vidí každý. Zdi vidění zastaví (stejně jako line of sight).

enum Light { DARK, DIM, BRIGHT }

const NAMES: Array[String] = ["Darkness", "Dim light", "Bright light"]


## Osvětlení pole: nejsilnější ze všech zdrojů a okolního světla.
static func light_at(grid: Grid, cell: Vector2i) -> Light:
	if grid.light_cache.has(cell):
		return grid.light_cache[cell]
	var best: Light = grid.ambient as Light
	for source: LightSource in grid.lights:
		var away: int = AttackRules.distance(source.cell, cell)
		if away > source.bright + source.dim or not clear(grid, source.cell, cell, false):
			continue
		best = maxi(best, Light.BRIGHT if away <= source.bright else Light.DIM) as Light
	grid.light_cache[cell] = best
	return best


## Line of sight s pamětí: zdi se během boje nemění.
static func clear(grid: Grid, from: Vector2i, to: Vector2i, lean: bool = true) -> bool:
	var key := Vector4i(from.x, from.y, to.x, to.y)
	var cache: Dictionary = grid.sight_cache if lean else grid.spread_cache
	if not cache.has(key):
		cache[key] = LineOfSight.check(grid, from, to, lean).cover != LineOfSight.Cover.TOTAL
	return cache[key]


static func can_see(grid: Grid, viewer: Unit, cell: Vector2i) -> bool:
	if viewer.cell == cell:
		return true
	if light_at(grid, cell) == Light.DARK \
			and AttackRules.distance(viewer.cell, cell) > viewer.darkvision:
		return false
	return clear(grid, viewer.cell, cell)


## Vidí pole aspoň jedna postava týmu, která je na nohou?
static func team_sees(state: BattleState, team: int, cell: Vector2i) -> bool:
	for unit: Unit in state.units.values():
		if unit.team == team and not unit.is_down() and not unit.captive and can_see(state.grid, unit, cell):
			return true
	return false
