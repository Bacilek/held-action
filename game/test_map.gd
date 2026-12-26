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
## Dočasné bonusy, dokud nebudou předpřipravené postavy.
const HERO_INITIATIVE: Array[int] = [1, 3, 0, 2]
## Ze stat bloku Skeletona v SRD.
const SKELETON_INITIATIVE: int = 3


static func create(rng_seed: int = 0) -> BattleState:
	var grid := Grid.new(Vector2i(ROWS[0].length(), ROWS.size()))
	var state := BattleState.new(grid, rng_seed)
	var heroes: int = 0
	var next_id: int = 1
	var skeletons: int = 0
	for y: int in ROWS.size():
		for x: int in ROWS[y].length():
			var cell := Vector2i(x, y)
			match ROWS[y][x]:
				"#":
					grid.add_wall(cell)
				"~":
					grid.add_difficult(cell)
				"H":
					var hero := Unit.new(next_id, HERO_NAMES[heroes], HERO_TEAM, cell, SPEED)
					hero.initiative_bonus = HERO_INITIATIVE[heroes]
					state.add_unit(hero)
					heroes += 1
					next_id += 1
				"E":
					skeletons += 1
					var skeleton := Unit.new(next_id, "Skeleton %d" % skeletons, ENEMY_TEAM,
						cell, SPEED)
					skeleton.initiative_bonus = SKELETON_INITIATIVE
					skeleton.initiative_group = "skeleton"
					state.add_unit(skeleton)
					next_id += 1
	return state
