class_name AIBattle
extends RefCounted
## Souboj AI proti AI na zkušební mapě, pro testy a ověřování balancu.
## Hrdinové hrají jen útoky zbraní a cantripy, bez spellů a schopností class.

const MAX_TURNS: int = 400


static func run(rng_seed: int) -> Dictionary:
	var state: BattleState = TestMap.create(rng_seed)
	for unit: Unit in state.units.values():
		for type: Reaction.Type in unit.reaction_modes:
			unit.reaction_modes[type] = Reaction.Mode.AUTO
	state.apply(StartBattleCommand.new())
	var invalid: String = ""
	var turns: int = 0
	while state.winner() < 0 and turns < MAX_TURNS and invalid.is_empty():
		for i: int in 8:
			var command: Command = EnemyAI.next_command(state)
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
		if unit.team == TestMap.HERO_TEAM and not unit.dead:
			heroes += 1
	return {"winner": state.winner(), "rounds": state.round_number, "heroes_alive": heroes,
		"invalid": invalid}
