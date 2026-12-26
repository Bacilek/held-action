class_name AttackData
extends Resource
## Jeden útok: zbraň, cantrip nebo útok nestvůry. Vzdálenosti v polích (ft / 5).

@export var display_name: String
@export var to_hit: int
@export var dice_count: int = 1
@export var die_size: int = 6
@export var damage_bonus: int
@export var damage_type: String
@export var ranged: bool
## U útoku nablízko dosah, u střelby normal range.
@export var normal_range: int = 1
## 0 = útok nemá long range.
@export var long_range: int
