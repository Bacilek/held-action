class_name BattleState
extends RefCounted
## Celý stav boje. Zvenku se mění jen přes apply().

var grid: Grid
var units: Dictionary = {}
## Id postav v pořadí iniciativy. Prázdné, dokud boj nezačne.
var turn_order: Array[int] = []
var turn_index: int = 0
var round_number: int = 0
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


func roll_d20() -> int:
	return _rng.randi_range(1, 20)


func add_unit(unit: Unit) -> void:
	units[unit.id] = unit


func get_unit(unit_id: int) -> Unit:
	return units.get(unit_id) as Unit


func unit_at(cell: Vector2i) -> Unit:
	for unit: Unit in units.values():
		if unit.cell == cell:
			return unit
	return null


## Cena vstupu na pole v polích pohybu, nebo -1, když tudy postava nesmí.
## Zatím bez výjimek pro Incapacitated a velikosti (přijdou s nimi).
func enter_cost(unit: Unit, cell: Vector2i) -> int:
	var other: Unit = unit_at(cell)
	if other != null and other != unit and other.team != unit.team:
		return -1
	return 2 if grid.is_difficult(cell) else 1


## Provede příkaz. Vrací prázdný řetězec, nebo důvod, proč nejde (stav se nezmění).
func apply(command: Command) -> String:
	var error: String = command.validate(self)
	if error.is_empty():
		# Po krocích, aby šlo později mezi kroky vložit reakci.
		while not command.step(self):
			pass
	return error
