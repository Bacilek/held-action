class_name Unit
extends RefCounted
## Postava na mřížce. Stav mění jen Commandy.

var id: int
var display_name: String
var team: int
var cell: Vector2i
## Rychlost v polích (ft / 5).
var speed: int
var movement_left: int
var initiative_bonus: int = 0
## Postavy se stejnou neprázdnou skupinou hází iniciativu jednou.
var initiative_group: String = ""
var initiative: int = 0
var action_available: bool = true
var bonus_action_available: bool = true
var reaction_available: bool = true


func _init(unit_id: int, unit_name: String, unit_team: int, start: Vector2i,
		speed_squares: int) -> void:
	id = unit_id
	display_name = unit_name
	team = unit_team
	cell = start
	speed = speed_squares
	movement_left = speed_squares


## Na začátku vlastního tahu se obnoví pohyb i všechny akce.
func start_turn() -> void:
	movement_left = speed
	action_available = true
	bonus_action_available = true
	reaction_available = true
