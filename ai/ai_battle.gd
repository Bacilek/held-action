class_name AIBattle
extends RefCounted
## Souboj AI proti AI, pro testy a ověřování balancu. Na zkušební mapě hrdinové jen
## útočí, v misi je vede HeroAI.

const MAX_TURNS: int = 400


static func run(rng_seed: int, data: MissionData = null) -> Dictionary:
	var state: BattleState = TestMap.create(rng_seed) if data == null \
		else MissionLoader.create(data, rng_seed)
	for unit: Unit in state.units.values():
		for type: Reaction.Type in unit.reaction_modes:
			unit.reaction_modes[type] = Reaction.Mode.AUTO
	state.apply(StartBattleCommand.new())
	var invalid: String = ""
	var turns: int = 0
	while state.winner() < 0 and turns < MAX_TURNS and invalid.is_empty():
		for i: int in 8:
			var hero: bool = data != null and state.current_unit().team == TestMap.HERO_TEAM
			var command: Command = HeroAI.next_command(state) if hero \
				else EnemyAI.next_command(state)
			if command == null or state.winner() >= 0:
				break
			invalid = state.apply(command)
			if not invalid.is_empty():
				break
		if state.winner() < 0:
			state.apply(EndTurnCommand.new())
			turns += 1
	var heroes: int = 0
	for unit: Unit in state.units.values():
		if unit.team == TestMap.HERO_TEAM and not unit.dead and not unit.captive:
			heroes += 1
	return {"winner": state.winner(), "rounds": state.round_number, "heroes_alive": heroes,
		"invalid": invalid,
		"freed": state.units.values().filter(func(unit: Unit) -> bool:
			return unit.hostage and not unit.captive and not unit.dead).size()}
