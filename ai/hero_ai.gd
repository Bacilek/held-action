class_name HeroAI
extends RefCounted
## Jednoduchý hráč mise pro simulaci a testy: bije nablízku, osvobozuje a jde k východu.

## Poplašeného nepřítele takhle blízko řeší dřív než cíl mise.
const FIGHT_DISTANCE: int = 3


static func next_command(state: BattleState) -> Command:
	var unit: Unit = state.current_unit()
	if not state.check_actor(unit.id).is_empty():
		return null
	var stand := StandUpCommand.new(unit.id)
	if unit.prone and stand.validate(state).is_empty():
		return stand
	var wind := SecondWindCommand.new(unit.id)
	if unit.hp * 2 <= unit.max_hp and wind.validate(state).is_empty():
		return wind
	var surge := ActionSurgeCommand.new(unit.id)
	if not unit.can_attack() and unit.attacked and surge.validate(state).is_empty():
		return surge
	var missile: Command = _magic_missile(state, unit)
	if missile != null:
		return missile
	var word: Command = _healing_word(state, unit)
	if word != null:
		return word
	for other: Unit in state.units.values():
		var free := FreeCommand.new(unit.id, other.id)
		if other.captive and free.validate(state).is_empty():
			return free

	var paths: Dictionary = {}
	if not unit.moved:
		paths = Pathfinder.reachable(state, unit)
	paths[unit.cell] = [] as Array[Vector2i]
	var seen: Array[Unit] = []
	var close: bool = false
	for other: Unit in state.units.values():
		# Nezalarmované nechává být, dokud nestojí v cestě.
		if other.team != unit.team and not other.is_down() \
				and (other.aware or AttackRules.distance(unit.cell, other.cell) <= 1) \
				and Vision.team_sees(state, unit.team, other.cell):
			seen.append(other)
			close = close or AttackRules.distance(unit.cell, other.cell) <= FIGHT_DISTANCE

	var goals: Array[Vector2i] = _goals(state, unit)
	if unit.can_attack() and not seen.is_empty():
		var plan: EnemyAI.Plan = EnemyAI._best_attack(state, unit, seen, paths)
		if plan.target_id != 0 and (close or plan.cell == unit.cell):
			if plan.cell != unit.cell:
				return MoveCommand.new(unit.id, plan.path)
			return AttackCommand.new(unit.id, plan.target_id, plan.attack_index)

	if unit.cell in goals:
		return DodgeCommand.new(unit.id) if unit.action_available else null
	var field: Dictionary = _distances(state.grid, goals)
	if not unit.moved:
		var best: Vector2i = unit.cell
		for cell: Vector2i in paths:
			if field.get(cell, 999) < field.get(best, 999):
				best = cell
		if best != unit.cell:
			return MoveCommand.new(unit.id, paths[best])
	if unit.action_available and not unit.attacked and field.get(unit.cell, 999) > 0:
		return DashCommand.new(unit.id) if not unit.moved else null
	return null


## Šipky na poplašeného, kterého vidí: nejdřív na toho s nejméně HP.
static func _magic_missile(state: BattleState, unit: Unit) -> Command:
	for i: int in unit.spells.size():
		if unit.spells[i].kind != SpellData.Kind.DARTS:
			continue
		var weakest: Unit = null
		for other: Unit in state.units.values():
			if other.team == unit.team or other.dead or not other.aware:
				continue
			var cells: Array[Vector2i] = []
			for dart: int in unit.spells[i].darts:
				cells.append(other.cell)
			if CastSpellCommand.new(unit.id, i, cells).validate(state).is_empty() \
					and (weakest == null or other.hp < weakest.hp):
				weakest = other
		if weakest != null:
			var targets: Array[Vector2i] = []
			for dart: int in unit.spells[i].darts:
				targets.append(weakest.cell)
			return CastSpellCommand.new(unit.id, i, targets)
	return null


static func _healing_word(state: BattleState, unit: Unit) -> Command:
	for i: int in unit.spells.size():
		if unit.spells[i].kind != SpellData.Kind.HEAL:
			continue
		for other: Unit in state.units.values():
			if other.team == unit.team and not other.dead and other.hp * 3 <= other.max_hp:
				var cast := CastSpellCommand.new(unit.id, i, [other.cell])
				if cast.validate(state).is_empty():
					return cast
	return null


## Pole, na kterých chce být: vedle nejnaléhavějšího zajatce, jinak východ.
static func _goals(state: BattleState, unit: Unit) -> Array[Vector2i]:
	var urgent: Unit = null
	for other: Unit in state.units.values():
		if other.captive and not other.dead and (urgent == null
				or other.captive_deadline < urgent.captive_deadline):
			urgent = other
	if urgent == null:
		return state.mission.exit_cells
	var cells: Array[Vector2i] = []
	for direction: Vector2i in Pathfinder.DIRECTIONS:
		var cell: Vector2i = urgent.cell + direction
		if state.grid.is_inside(cell) and not state.grid.is_blocked(cell):
			cells.append(cell)
	return cells


## Vzdálenost chůzí od nejbližšího cílového pole.
static func _distances(grid: Grid, goals: Array[Vector2i]) -> Dictionary:
	var field: Dictionary = {}
	var open: Array[Vector2i] = []
	for cell: Vector2i in goals:
		field[cell] = 0
		open.append(cell)
	var index: int = 0
	while index < open.size():
		var current: Vector2i = open[index]
		index += 1
		for direction: Vector2i in Pathfinder.DIRECTIONS:
			var next: Vector2i = current + direction
			if not field.has(next) and grid.can_step(current, next):
				field[next] = field[current] + 1
				open.append(next)
	return field
