class_name MissionLoader
extends RefCounted
## Postaví BattleState z dat mise.

const HERO_CHARS: Dictionary = {
	"F": preload("res://data/fighter.tres"),
	"R": preload("res://data/rogue.tres"),
	"C": preload("res://data/cleric.tres"),
	"Z": preload("res://data/wizard.tres"),
}
const ENEMY_CHARS: Dictionary = {
	"E": preload("res://data/skeleton.tres"),
	"W": preload("res://data/wight.tres"),
}
const LIGHT_KINDS: Array[String] = ["torch", "campfire", "lantern"]


static func create(data: MissionData, rng_seed: int = 0) -> BattleState:
	var grid := Grid.new(Vector2i(data.rows[0].length(), data.rows.size()))
	var state := BattleState.new(grid, rng_seed)
	state.mission = Mission.new()
	grid.ambient = Vision.Light.DARK
	for light: Vector3i in data.lights:
		var kind: String = LIGHT_KINDS[light.z]
		var radii: Array = TestMap.LIGHT_RADII[kind]
		grid.add_light(LightSource.new(Vector2i(light.x, light.y), radii[0], radii[1], kind))
	var next_id: int = 1
	var counts: Dictionary = {}
	for y: int in data.rows.size():
		for x: int in data.rows[y].length():
			var cell := Vector2i(x, y)
			var symbol: String = data.rows[y][x]
			if symbol == "#":
				grid.add_wall(cell)
			elif symbol == "~":
				grid.add_difficult(cell)
			elif symbol == "o":
				grid.add_low(cell)
			elif symbol == "X":
				state.mission.exit_cells.append(cell)
			elif HERO_CHARS.has(symbol):
				var stats: UnitStats = HERO_CHARS[symbol]
				var unit: Unit = TestMap.add_unit(state, next_id, stats, TestMap.HERO_TEAM, cell,
					stats.display_name)
				next_id += 1
				# Kde hrdinové začínají, je taky východ.
				if symbol in ["F", "R"]:
					state.mission.exit_cells.append(cell)
				if symbol in ["C", "Z"]:
					unit.captive = true
					unit.hostage = true
					unit.hp = maxi(roundi(unit.max_hp * data.captive_health), 1)
					unit.captive_deadline = data.cleric_deadline if symbol == "C" \
						else data.wizard_deadline
			elif ENEMY_CHARS.has(symbol):
				var stats: UnitStats = ENEMY_CHARS[symbol]
				counts[symbol] = int(counts.get(symbol, 0)) + 1
				var unit: Unit = TestMap.add_unit(state, next_id, stats, TestMap.ENEMY_TEAM, cell,
					"%s %d" % [stats.display_name, counts[symbol]])
				next_id += 1
				unit.aware = false
				for i: int in data.rooms.size():
					if data.rooms[i].has_point(cell):
						unit.group = i + 1
	return state
