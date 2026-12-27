class_name AttackData
extends Resource
## Jeden útok: zbraň, cantrip nebo útok nestvůry. Vzdálenosti v polích (ft / 5).

@export var display_name: String
@export var to_hit: int
@export var dice_count: int = 1
@export var die_size: int = 6
@export var damage_bonus: int
@export var damage_type: String
## Druhé poškození jiného typu (Wight: nekrotické). 0 kostek = žádné.
@export var extra_dice_count: int
@export var extra_die_size: int
@export var extra_damage_type: String
@export var ranged: bool
@export var finesse: bool
## Damage cantrip (Potent Cantrip: i při minutí polovina).
@export var cantrip: bool
## Weapon Mastery: "sap", "slow", "vex", "push", nebo prázdné (postava ji neumí využít).
@export var mastery: String
## Hodnoty jako v SRD, ve stopách. U útoku nablízko dosah, u střelby normal range.
@export var normal_range_ft: int = 5
## 0 = útok nemá long range.
@export var long_range_ft: int


## Dostřel v polích. Střelba je oproti SRD zkrácená (ft / 10), dosah nablízko ne.
func normal_squares() -> int:
	return _squares(normal_range_ft)


func long_squares() -> int:
	return _squares(long_range_ft)


func max_squares() -> int:
	return maxi(normal_squares(), long_squares())


func _squares(feet: int) -> int:
	@warning_ignore("integer_division")
	return feet / (10 if ranged else 5)
