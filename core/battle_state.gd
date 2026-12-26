class_name BattleState
extends RefCounted
## Celý stav boje. Zvenku se mění jen přes apply().

var grid: Grid
var units: Dictionary = {}
## Id postav v pořadí iniciativy. Prázdné, dokud boj nezačne.
var turn_order: Array[int] = []
var turn_index: int = 0
var round_number: int = 0
## Průběh boje pro hráče, anglicky.
var log: Array[LogEntry] = []
## Jediný zdroj náhody v boji.
var _rng := RandomNumberGenerator.new()
var _reactions: Array[Reaction] = []
var _running: Command
var _running_done: bool = false


func _init(battle_grid: Grid, rng_seed: int = 0) -> void:
	grid = battle_grid
	_rng.seed = rng_seed


func is_started() -> bool:
	return not turn_order.is_empty()


## Postava na tahu, nebo null před začátkem boje.
func current_unit() -> Unit:
	return get_unit(turn_order[turn_index]) if is_started() else null


func add_unit(unit: Unit) -> void:
	units[unit.id] = unit


func get_unit(unit_id: int) -> Unit:
	return units.get(unit_id) as Unit


## Mrtví na mapě nepřekážejí.
func unit_at(cell: Vector2i) -> Unit:
	for unit: Unit in units.values():
		if unit.cell == cell and not unit.dead:
			return unit
	return null


## Přidá záznam do logu a vrátí ho, aby šel doplnit.
func note(text: String = "") -> LogEntry:
	var entry := LogEntry.new().add(text)
	log.append(entry)
	return entry


## Stojí na poli postavy ještě někdo živý?
func shares_cell(unit: Unit) -> bool:
	for other: Unit in units.values():
		if other != unit and other.cell == unit.cell and not other.dead:
			return true
	return false


func roll(sides: int) -> int:
	return _rng.randi_range(1, sides)


func roll_d20() -> int:
	return roll(20)


## Hod postavy. Halfling Luck: jedničku hodí znovu.
func d20_for(unit: Unit) -> int:
	var natural: int = roll_d20()
	return roll_d20() if natural == 1 and unit.has("halfling_luck") else natural


func heal(unit: Unit, amount: int) -> void:
	if unit.dead or amount <= 0:
		return
	if unit.hp == 0:
		_wake(unit, 0)
		_exhaust(unit)
	unit.hp = mini(unit.hp + amount, unit.max_hp)


## Odstrčí postavu rovně od útočníka. Zastaví se o zeď, překážku nebo jinou postavu.
func push(source: Unit, target: Unit, squares: int) -> int:
	var direction: Vector2i = (target.cell - source.cell).sign()
	var moved: int = 0
	var from: Vector2i = target.cell
	for i: int in squares:
		var next: Vector2i = target.cell + direction
		if not grid.can_step(target.cell, next) or unit_at(next) != null:
			break
		target.cell = next
		moved += 1
	if moved > 0:
		queue_ready_triggers(target, from)
	return moved


## Dexterity saving throw. Na 0 HP automaticky neuspěje, Dodge dává advantage.
func dex_save(unit: Unit, dc: int, cover_bonus: int) -> bool:
	if unit.is_down():
		note("%s fails the Dexterity save (unconscious)." % unit.display_name)
		return false
	var natural: int = d20_for(unit)
	var text: String = "d20: %d" % natural
	if unit.dodging:
		var second: int = d20_for(unit)
		text = "d20 with advantage (dodging): %d, %d" % [natural, second]
		natural = maxi(natural, second)
	var total: int = natural + unit.dex_save + cover_bonus - unit.d20_penalty()
	text += "\n%+d Dex save" % unit.dex_save
	if cover_bonus > 0:
		text += "\n+%d cover" % cover_bonus
	if unit.exhaustion > 0:
		text += "\n-%d exhaustion" % unit.d20_penalty()
	var saved: bool = total >= dc
	note("%s Dexterity save " % unit.display_name).add_value(total, text).add(
		" vs DC %d: %s" % [dc, "success" if saved else "failure"])
	return saved


func _exhaust(unit: Unit) -> void:
	unit.exhaustion += 1
	note("%s gains 1 level of Exhaustion (%d)." % [unit.display_name, unit.exhaustion])
	if unit.exhaustion >= 6:
		_die(unit)


## Vítězný tým, nebo -1, dokud boj trvá. Tým bez postavy nad 0 HP prohrál.
func winner() -> int:
	var teams: Dictionary = {}
	var standing: Dictionary = {}
	for unit: Unit in units.values():
		teams[unit.team] = true
		if not unit.is_down():
			standing[unit.team] = true
	if teams.size() < 2 or standing.size() != 1:
		return -1
	return standing.keys()[0]


## Prázdný řetězec = postava je na tahu a může jednat.
func check_actor(unit_id: int) -> String:
	var unit: Unit = get_unit(unit_id)
	if unit == null:
		return "Unknown unit."
	if winner() >= 0:
		return "The battle is over."
	if current_unit() != unit:
		return "Not this unit's turn."
	if unit.is_down():
		return "Unit is unconscious."
	if is_paused():
		return "A reaction is waiting for an answer."
	return ""


## Nepřítel, který na postavu vidí a není Incapacitated.
func has_active_enemy_within(unit: Unit, squares: int) -> bool:
	for other: Unit in units.values():
		if other.team != unit.team and not other.is_down() \
				and AttackRules.distance(unit.cell, other.cell) <= squares \
				and LineOfSight.check(grid, other.cell, unit.cell).cover != LineOfSight.Cover.TOTAL:
			return true
	return false


## Posune pořadí na další postavu, která má tah. Mrtvé a stabilizované se přeskakují.
func advance_turn() -> void:
	_end_of_turn(current_unit())
	for i: int in turn_order.size():
		turn_index = (turn_index + 1) % turn_order.size()
		if turn_index == 0:
			round_number += 1
		var unit: Unit = current_unit()
		_start_of_turn(unit)
		if unit.dead or unit.stable:
			continue
		unit.start_turn()
		if unit.is_down():
			death_save(unit, d20_for(unit))
		return


func _end_of_turn(unit: Unit) -> void:
	for other: Unit in units.values():
		if other.guided_by == unit.id:
			other.guided_turns -= 1
			if other.guided_turns <= 0:
				other.guided_by = 0
	if unit.vex_turns > 0:
		unit.vex_turns -= 1
		if unit.vex_turns == 0:
			unit.vex_target = 0


## Sneak Attack je jednou za tah (kohokoliv); Sap a Slow končí na začátku tahu útočníka.
func _start_of_turn(starting: Unit) -> void:
	for unit: Unit in units.values():
		unit.sneak_used = false
		if unit.sapped_by == starting.id:
			unit.sapped_by = 0
		if unit.slowed_by == starting.id:
			unit.slowed_by = 0


func death_save(unit: Unit, natural: int) -> void:
	if natural == 20:
		_wake(unit, 1)
		_exhaust(unit)
		note("%s death save " % unit.display_name).add_value(natural, "d20: 20").add(
			": regains 1 HP")
		return
	var passed: bool = natural - unit.d20_penalty() >= 10
	if passed:
		unit.death_successes += 1
	else:
		unit.death_failures += 2 if natural == 1 else 1
	note("%s death save " % unit.display_name).add_value(natural,
		"d20: %d\n10 or higher succeeds, 1 counts as two failures" % natural).add(
		": %s\nSuccesses %d/3, failures %d/3" % ["success" if passed else "failure",
		unit.death_successes, mini(unit.death_failures, 3)])
	if unit.death_failures >= 3:
		_die(unit)
	elif unit.death_successes >= 3:
		unit.stable = true
		unit.death_successes = 0
		unit.death_failures = 0
		note("%s is stable." % unit.display_name)


func damage(unit: Unit, amount: int, critical: bool) -> void:
	if amount <= 0 or unit.dead:
		return
	if unit.hp == 0:
		unit.stable = false
		unit.death_failures += 2 if critical else 1
		if amount >= unit.max_hp or unit.death_failures >= 3:
			_die(unit)
		return
	var remainder: int = amount - unit.hp
	unit.hp = maxi(unit.hp - amount, 0)
	if unit.hp > 0:
		return
	if not unit.death_saves or remainder >= unit.max_hp:
		_die(unit)
		return
	unit.prone = true
	unit.dodging = false
	unit.ready_attack = -1
	note("%s falls unconscious." % unit.display_name)


func _wake(unit: Unit, hit_points: int) -> void:
	unit.hp = hit_points
	unit.stable = false
	unit.death_successes = 0
	unit.death_failures = 0


func _die(unit: Unit) -> void:
	unit.hp = 0
	unit.dead = true
	note("%s dies." % unit.display_name)


## Cena vstupu na pole v polích pohybu, nebo -1, když tudy postava nesmí.
## Přes nepřítele jde projít jen když je Incapacitated; velikosti zatím neřešíme.
func enter_cost(unit: Unit, cell: Vector2i) -> int:
	var other: Unit = unit_at(cell)
	var enemy: bool = other != null and other != unit and other.team != unit.team
	if enemy and not other.is_down():
		return -1
	var cost: int = 2 if grid.is_difficult(cell) or enemy else 1
	# Vleže se leze: každé pole stojí o pole víc.
	return cost + 1 if unit.prone else cost


## Provede příkaz. Vrací prázdný řetězec, nebo důvod, proč nejde (stav se nezmění).
## Když se čeká na odpověď k reakci, příkaz zůstane rozpracovaný.
func apply(command: Command) -> String:
	if is_paused() and not command is ResolveReactionCommand:
		return "A reaction is waiting for an answer."
	var error: String = command.validate(self)
	if not error.is_empty():
		return error
	if command is ResolveReactionCommand:
		command.step(self)
	else:
		_running = command
		_running_done = false
	_run()
	return ""


## Střídá reakce a kroky příkazu, dokud něco nečeká na hráče.
func _run() -> void:
	while true:
		while not _reactions.is_empty():
			var reaction: Reaction = _reactions[0]
			var reactor: Unit = get_unit(reaction.reactor_id)
			var mode: Reaction.Mode = reactor.reaction_modes[reaction.type]
			if mode == Reaction.Mode.NEVER or not _can_react(reaction):
				_reactions.pop_front()
				_decline(reaction)
				continue
			if mode == Reaction.Mode.ASK:
				return
			_reactions.pop_front()
			_perform(reaction)
		if _running == null:
			return
		if _running_done:
			_running = null
			return
		_running_done = _running.step(self)


func is_paused() -> bool:
	return pending_reaction() != null


## Reakce, na kterou se čeká odpověď, nebo null.
func pending_reaction() -> Reaction:
	if _reactions.is_empty():
		return null
	var first: Reaction = _reactions[0]
	var mode: Reaction.Mode = get_unit(first.reactor_id).reaction_modes[first.type]
	return first if mode == Reaction.Mode.ASK else null


func has_queued_reactions() -> bool:
	return not _reactions.is_empty()


## Volá jen ResolveReactionCommand.
func answer_reaction(accept: bool) -> void:
	var reaction: Reaction = _reactions.pop_front()
	if accept:
		_perform(reaction)
	else:
		_decline(reaction)


## Zásah čeká na Uncanny Dodge. Řeší se dřív než ostatní reakce ve frontě.
func queue_uncanny_dodge(defender: Unit, attacker: Unit, amount: int, critical: bool) -> void:
	var reaction := Reaction.new(Reaction.Type.UNCANNY_DODGE, defender.id, attacker.id, -1)
	reaction.damage = amount
	reaction.critical = critical
	_reactions.push_front(reaction)


func _decline(reaction: Reaction) -> void:
	if reaction.type == Reaction.Type.UNCANNY_DODGE:
		damage(get_unit(reaction.reactor_id), reaction.damage, reaction.critical)


func queue_opportunity_attacks(mover: Unit, to: Vector2i) -> void:
	for other: Unit in opportunity_threats(mover, mover.cell, to):
		_reactions.append(Reaction.new(
			Reaction.Type.OPPORTUNITY, other.id, mover.id, other.melee_attack()))


## Nepřátelé, kteří by při kroku from -> to mohli udělat opportunity attack.
func opportunity_threats(mover: Unit, from: Vector2i, to: Vector2i) -> Array[Unit]:
	var threats: Array[Unit] = []
	if mover.disengaged:
		return threats
	for other: Unit in units.values():
		if other.team == mover.team or other.is_down() or not other.reaction_available \
				or other.melee_attack() < 0:
			continue
		if AttackRules.distance(other.cell, from) <= 1 and AttackRules.distance(other.cell, to) > 1 \
				and LineOfSight.check(grid, other.cell, from).cover != LineOfSight.Cover.TOTAL:
			threats.append(other)
	return threats


func queue_ready_triggers(mover: Unit, from: Vector2i) -> void:
	for other: Unit in units.values():
		if other.team == mover.team or other.is_down() or other.ready_attack < 0:
			continue
		if watches(other, mover.cell) and not watches(other, from):
			_reactions.append(Reaction.new(
				Reaction.Type.READY, other.id, mover.id, other.ready_attack))


## Pole oblasti 3×3, na která útok dosáhne.
func area_cells(unit: Unit, attack: AttackData, centre: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y: int in range(centre.y - 1, centre.y + 2):
		for x: int in range(centre.x - 1, centre.x + 2):
			var cell := Vector2i(x, y)
			if grid.is_inside(cell) and not grid.is_blocked(cell) \
					and AttackRules.reaches(grid, unit.cell, cell, attack):
				cells.append(cell)
	return cells


func watches(unit: Unit, cell: Vector2i) -> bool:
	return unit.ready_attack >= 0 and AttackRules.distance(cell, unit.ready_centre) <= 1 \
		and AttackRules.reaches(grid, unit.cell, cell, unit.attacks[unit.ready_attack])


func _can_react(reaction: Reaction) -> bool:
	var reactor: Unit = get_unit(reaction.reactor_id)
	var target: Unit = get_unit(reaction.target_id)
	if reactor.is_down() or not reactor.reaction_available:
		return false
	if reaction.type == Reaction.Type.UNCANNY_DODGE:
		return true
	if target.is_down():
		return false
	return reaction.type != Reaction.Type.READY or reactor.ready_attack >= 0


func _perform(reaction: Reaction) -> void:
	var reactor: Unit = get_unit(reaction.reactor_id)
	reactor.reaction_available = false
	if reaction.type == Reaction.Type.UNCANNY_DODGE:
		var halved: int = reaction.damage >> 1
		note("%s uses Uncanny Dodge: " % reactor.display_name).add_value(halved,
			"%d halved, rounded down" % reaction.damage).add(" damage taken")
		reactor.ready_attack = -1
		damage(reactor, halved, reaction.critical)
		return
	# Bez reakce už Ready nemá čím spustit.
	reactor.ready_attack = -1
	AttackCommand.resolve(self, reactor, get_unit(reaction.target_id),
		reactor.attacks[reaction.attack_index], Reaction.TYPE_NAMES[reaction.type] + ": ")
