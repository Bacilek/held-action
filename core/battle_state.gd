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


func roll(sides: int) -> int:
	return _rng.randi_range(1, sides)


func roll_d20() -> int:
	return roll(20)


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
	return ""


func has_active_enemy_within(unit: Unit, squares: int) -> bool:
	for other: Unit in units.values():
		if other.team != unit.team and not other.is_down() \
				and AttackRules.distance(unit.cell, other.cell) <= squares:
			return true
	return false


## Posune pořadí na další postavu, která má tah. Mrtvé a stabilizované se přeskakují.
func advance_turn() -> void:
	for i: int in turn_order.size():
		turn_index = (turn_index + 1) % turn_order.size()
		if turn_index == 0:
			round_number += 1
		var unit: Unit = current_unit()
		if unit.dead or unit.stable:
			continue
		unit.start_turn()
		if unit.is_down():
			death_save(unit, roll_d20())
		return


func death_save(unit: Unit, natural: int) -> void:
	if natural == 20:
		_wake(unit, 1)
		note("%s death save " % unit.display_name).add_value(natural, "d20: 20").add(
			": regains 1 HP")
		return
	if natural >= 10:
		unit.death_successes += 1
	else:
		unit.death_failures += 2 if natural == 1 else 1
	note("%s death save " % unit.display_name).add_value(natural,
		"d20: %d\n10 or higher succeeds, 1 counts as two failures" % natural).add(
		": %s\nSuccesses %d/3, failures %d/3" % ["success" if natural >= 10 else "failure",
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
func apply(command: Command) -> String:
	var error: String = command.validate(self)
	if error.is_empty():
		# Po krocích, aby šlo později mezi kroky vložit reakci.
		while not command.step(self):
			pass
	return error
