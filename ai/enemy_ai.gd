class_name EnemyAI
extends RefCounted
## Rozhodování postavy řízené počítačem. Vrací stejné příkazy, jaké dává hráč, jeden po druhém.
## Náhodu nepoužívá: stejný stav = stejné rozhodnutí.

## Bonus za útok, který cíl nejspíš skolí.
const KILL_BONUS: float = 8.0
## Bonus za cíl, který drží concentration.
const CONCENTRATION_BONUS: float = 3.0
## Odhad ztráty za stání v Spirit Guardians.
const AURA_PENALTY: float = 6.0
## Delší cesta je o chlup horší, ať postava nechodí zbytečně.
const STEP_PENALTY: float = 0.01


class Plan:
	var score: float = -INF
	var cell: Vector2i
	var path: Array[Vector2i] = []
	var target_id: int = 0
	var attack_index: int = 0


## Další příkaz postavy na tahu, nebo null = ukončit tah.
static func next_command(state: BattleState) -> Command:
	var unit: Unit = state.current_unit()
	if not state.check_actor(unit.id).is_empty() or not unit.aware:
		return null
	var stand := StandUpCommand.new(unit.id)
	if unit.prone and stand.validate(state).is_empty():
		return stand
	var foes: Array[Unit] = _targets(state, unit)
	if foes.is_empty():
		return null

	# Útočí jen na ty, o kterých jeho strana ví; jinak jde naslepo blíž.
	var seen: Array[Unit] = foes.filter(func(foe: Unit) -> bool:
		return Vision.team_sees(state, unit.team, foe.cell))
	var paths: Dictionary = {}
	if not unit.moved:
		paths = Pathfinder.reachable(state, unit)
	paths[unit.cell] = [] as Array[Vector2i]

	if unit.can_attack():
		var plan: Plan = _best_attack(state, unit, seen, paths)
		if plan.target_id != 0:
			if plan.cell != unit.cell:
				return MoveCommand.new(unit.id, plan.path)
			return AttackCommand.new(unit.id, plan.target_id, plan.attack_index)

	# Po útoku zůstává stát, ať střelec nenaběhne nepříteli do náruče.
	if unit.attacked and not unit.can_attack():
		return null
	# Na útok nedosáhne: jde blíž, a když to nestačí, použije Dash.
	var field: Dictionary = _distances(state.grid, foes if seen.is_empty() else seen)
	if unit.action_available and not unit.moved \
			and field.get(unit.cell, 999) > unit.movement_left + 1:
		return DashCommand.new(unit.id)
	if not unit.moved:
		var best: Vector2i = unit.cell
		for cell: Vector2i in paths:
			if _closer(state, unit, field, paths, cell, best):
				best = cell
		if best != unit.cell:
			return MoveCommand.new(unit.id, paths[best])
	if unit.action_available:
		return DodgeCommand.new(unit.id)
	return null


## Ležící nechává být; na padlé útočí, jen když nikdo jiný nestojí.
static func _targets(state: BattleState, unit: Unit) -> Array[Unit]:
	var standing: Array[Unit] = []
	for other: Unit in state.units.values():
		if other.team != unit.team and not other.is_down() and not other.captive:
			standing.append(other)
	return standing


static func _best_attack(state: BattleState, unit: Unit, foes: Array[Unit],
		paths: Dictionary) -> Plan:
	var best := Plan.new()
	var home: Vector2i = unit.cell
	for cell: Vector2i in paths:
		var path: Array[Vector2i] = paths[cell]
		var cost: float = _path_risk(state, unit, path) + path.size() * STEP_PENALTY
		if state.in_enemy_aura(unit, cell):
			cost += AURA_PENALTY
		# Jen pro výpočet náhledu; hned se vrací.
		unit.cell = cell
		for foe: Unit in foes:
			for i: int in unit.attacks.size():
				var score: float = _attack_value(state, unit, foe, unit.attacks[i])
				if score > 0.0 and score - cost > best.score:
					best.score = score - cost
					best.cell = cell
					best.path = path
					best.target_id = foe.id
					best.attack_index = i
		unit.cell = home
	return best


## Očekávaná hodnota útoku z aktuálního pole, 0 = nejde.
static func _attack_value(state: BattleState, unit: Unit, foe: Unit, attack: AttackData) -> float:
	var preview: AttackRules.Preview = AttackRules.preview(state, unit, foe, attack)
	if not preview.in_range or preview.cover == LineOfSight.Cover.TOTAL:
		return 0.0
	var damage: float = _average(attack, foe)
	var value: float = preview.hit_chance * minf(damage, foe.hp)
	if damage >= foe.hp:
		value += preview.hit_chance * KILL_BONUS
	if not foe.concentration.is_empty():
		value += preview.hit_chance * CONCENTRATION_BONUS
	return value


static func _average(attack: AttackData, target: Unit) -> float:
	var raw: float = attack.dice_count * (attack.die_size + 1) / 2.0 + attack.damage_bonus
	var extra: float = attack.extra_dice_count * (attack.extra_die_size + 1) / 2.0
	return target.modify_damage(roundi(raw), attack.damage_type) \
		+ target.modify_damage(roundi(extra), attack.extra_damage_type)


## Očekávané poškození z opportunity attacků po cestě.
static func _path_risk(state: BattleState, unit: Unit, path: Array[Vector2i]) -> float:
	var risk: float = 0.0
	var seen: Array[Unit] = []
	var from: Vector2i = unit.cell
	for cell: Vector2i in path:
		for threat: Unit in state.opportunity_threats(unit, from, cell):
			if threat in seen:
				continue
			seen.append(threat)
			var attack: AttackData = threat.attacks[threat.melee_attack()]
			risk += AttackRules.hit_chance(attack.to_hit, unit.ac, 0) * _average(attack, unit)
		from = cell
	return risk


## Vzdálenost chůzí (v polích, bez ohledu na postavy) od nejbližšího pole vedle nepřítele.
static func _distances(grid: Grid, foes: Array[Unit]) -> Dictionary:
	var field: Dictionary = {}
	var open: Array[Vector2i] = []
	for foe: Unit in foes:
		field[foe.cell] = 0
		open.append(foe.cell)
	var next_index: int = 0
	while next_index < open.size():
		var current: Vector2i = open[next_index]
		next_index += 1
		for direction: Vector2i in Pathfinder.DIRECTIONS:
			var cell: Vector2i = current + direction
			if not field.has(cell) and grid.can_step(current, cell):
				field[cell] = field[current] + 1
				open.append(cell)
	return field


## Je pole lepší na přiblížení? Rozhoduje vzdálenost, pak riziko, pak délka cesty.
static func _closer(state: BattleState, unit: Unit, field: Dictionary, paths: Dictionary,
		cell: Vector2i, than: Vector2i) -> bool:
	return _approach_score(state, unit, field, paths[cell], cell) \
		< _approach_score(state, unit, field, paths[than], than)


static func _approach_score(state: BattleState, unit: Unit, field: Dictionary,
		path: Array[Vector2i], cell: Vector2i) -> float:
	var score: float = field.get(cell, 999) + path.size() * STEP_PENALTY \
		+ _path_risk(state, unit, path) * 0.2
	if state.in_enemy_aura(unit, cell):
		score += 2.0
	return score
