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


func _init(unit_id: int, unit_name: String, unit_team: int, start: Vector2i,
		speed_squares: int) -> void:
	id = unit_id
	display_name = unit_name
	team = unit_team
	cell = start
	speed = speed_squares
	movement_left = speed_squares
