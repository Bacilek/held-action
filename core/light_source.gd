class_name LightSource
extends RefCounted
## Pevný zdroj světla na mapě. Poloměry jsou v polích.

var cell: Vector2i
var bright: int
var dim: int
var kind: String


func _init(at: Vector2i, bright_squares: int, dim_squares: int, source_kind: String) -> void:
	cell = at
	bright = bright_squares
	dim = dim_squares
	kind = source_kind
