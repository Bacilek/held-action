extends SceneTree
## godot --headless --path . -s tools/sim/simulate.gd -- 200

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var count: int = int(args[0]) if args.size() > 0 else 100
	var wins: int = 0
	var rounds: int = 0
	var alive: int = 0
	var broken: int = 0
	for rng_seed: int in range(1, count + 1):
		var result: Dictionary = AIBattle.run(rng_seed)
		wins += int(result.winner == TestMap.HERO_TEAM)
		rounds += result.rounds
		alive += result.heroes_alive
		broken += int(result.winner < 0 or not result.invalid.is_empty())
	print("battles %d, hero wins %d%%, avg rounds %.1f, avg heroes alive %.1f, unfinished %d" % [
		count, roundi(100.0 * wins / count), float(rounds) / count, float(alive) / count, broken])
	quit()
