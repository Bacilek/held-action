class_name TestMap
extends RefCounted
## Zkušební mapa. Později ji nahradí data v data/.
## . volné, # zeď, ~ těžký terén, H hrdina, E nepřítel

const ROWS: Array[String] = [
	"..............",
	".H....#.....E.",
	".H....#...##..",
	"......#.......",
	"...##....~~...",
	"...#.....~~.E.",
	"......#.......",
	".H....###...E.",
	".H..........E.",
	"..............",
]
const HERO_NAMES: Array[String] = ["Fighter", "Rogue", "Cleric", "Wizard"]
const HERO_TEAM: int = 0
const ENEMY_TEAM: int = 1
## 30 ft.
const SPEED: int = 6


static func create() -> BattleState:
	var grid := Grid.new(Vector2i(ROWS[0].length(), ROWS.size()))
	var state := BattleState.new(grid)
	var heroes: int = 0
	var next_id: int = 1
	for y: int in ROWS.size():
		for x: int in ROWS[y].length():
			var cell := Vector2i(x, y)
			match ROWS[y][x]:
				"#":
					grid.add_wall(cell)
				"~":
					grid.add_difficult(cell)
				"H":
					state.add_unit(Unit.new(next_id, HERO_NAMES[heroes], HERO_TEAM, cell, SPEED))
					heroes += 1
					next_id += 1
				"E":
					state.add_unit(Unit.new(next_id, "Skeleton", ENEMY_TEAM, cell, SPEED))
					next_id += 1
	return state
