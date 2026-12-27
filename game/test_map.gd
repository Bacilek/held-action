class_name TestMap
extends RefCounted
## Zkušební mapa. Později ji nahradí data v data/.
## . volné, # zeď, o nízká překážka, ~ těžký terén, H hrdina, E Skeleton, W Wight

const ROWS: Array[String] = [
	"..............",
	".H....#.....E.",
	".H....#...##..",
	"...o..#....o..",
	"...##...o~~...",
	"...#.....~~.E.",
	"....o.#....o..",
	".H....###...E.",
	".H....o.....E.",
	".........W..W.",
]
const HEROES: Array[UnitStats] = [
	preload("res://data/fighter.tres"),
	preload("res://data/rogue.tres"),
	preload("res://data/cleric.tres"),
	preload("res://data/wizard.tres"),
]
const SKELETON: UnitStats = preload("res://data/skeleton.tres")
const WIGHT: UnitStats = preload("res://data/wight.tres")
const HERO_TEAM: int = 0
const ENEMY_TEAM: int = 1


static func create(rng_seed: int = 0) -> BattleState:
	var grid := Grid.new(Vector2i(ROWS[0].length(), ROWS.size()))
	var state := BattleState.new(grid, rng_seed)
	var heroes: int = 0
	var next_id: int = 1
	var skeletons: int = 0
	var wights: int = 0
	for y: int in ROWS.size():
		for x: int in ROWS[y].length():
			var cell := Vector2i(x, y)
			match ROWS[y][x]:
				"#":
					grid.add_wall(cell)
				"~":
					grid.add_difficult(cell)
				"o":
					grid.add_low(cell)
				"H":
					_add_unit(state, next_id, HEROES[heroes], HERO_TEAM, cell,
						HEROES[heroes].display_name)
					heroes += 1
					next_id += 1
				"E":
					skeletons += 1
					_add_unit(state, next_id, SKELETON, ENEMY_TEAM, cell,
						"%s %d" % [SKELETON.display_name, skeletons])
					next_id += 1
				"W":
					wights += 1
					_add_unit(state, next_id, WIGHT, ENEMY_TEAM, cell,
						"%s %d" % [WIGHT.display_name, wights])
					next_id += 1
	return state


static func _add_unit(state: BattleState, id: int, stats: UnitStats, team: int, cell: Vector2i,
		unit_name: String) -> void:
	var unit := Unit.new(id, unit_name, team, cell, stats.speed)
	unit.apply_stats(stats)
	if team == ENEMY_TEAM:
		# Nepřátele zatím ovládá hráč, ať se na každou reakci neptá.
		for type: Reaction.Type in unit.reaction_modes:
			unit.reaction_modes[type] = Reaction.Mode.AUTO
	state.add_unit(unit)
