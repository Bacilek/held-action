class_name BattleState
extends RefCounted
## Celý stav boje. Zvenku se mění jen přes apply().

var grid: Grid
var units: Dictionary = {}


func _init(battle_grid: Grid) -> void:
	grid = battle_grid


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
