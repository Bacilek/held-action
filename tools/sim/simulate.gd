extends SceneTree
## godot --headless --path . -s tools/sim/simulate.gd -- 200 [res://data/missions/mission_01.tres] [první seed]

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var count: int = int(args[0]) if args.size() > 0 else 100
	var data: MissionData = load(args[1]) if args.size() > 1 else null
	var first: int = int(args[2]) if args.size() > 2 else 1
	var wins: int = 0
	var freed: int = 0
	var rounds: int = 0
	var alive: int = 0
	var broken: int = 0
	for rng_seed: int in range(first, first + count):
		var result: Dictionary = AIBattle.run(rng_seed, data)
		freed += result.freed
		wins += int(result.winner == TestMap.HERO_TEAM)
		rounds += result.rounds
		alive += result.heroes_alive
		broken += int(result.winner < 0 or not result.invalid.is_empty())
	print("battles %d, hero wins %d%%, avg rounds %.1f, avg heroes alive %.1f, unfinished %d" % [
		count, roundi(100.0 * wins / count), float(rounds) / count, float(alive) / count, broken])
	if data != null:
		print("raw wins %d, freed %d, battles %d" % [wins, freed, count])
	quit()
