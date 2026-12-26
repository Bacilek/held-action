class_name SpellData
extends Resource
## Jeden spell (soubory v data/spells/). Vzdálenosti jako v SRD ve stopách.

enum Kind { ATTACK, SAVE, DARTS, AREA_SAVE, HEAL, TELEPORT, BLESS, GUARDIANS }

@export var display_name: String
@export var description: String
## 0 = cantrip (bez slotu).
@export var level: int
@export var kind: Kind
@export var bonus_action: bool
@export var range_ft: int
@export var radius_ft: int
@export var dice_count: int
@export var die_size: int
@export var damage_bonus: int
@export var damage_type: String
## Počet cílů: šipky Magic Missile (přesně), Bless (nejvýš).
@export var darts: int = 1


## Dostřel v polích: zkrácený (ft / 10). Teleport je pohyb, ten se nekrátí (ft / 5).
func range_squares() -> int:
	@warning_ignore("integer_division")
	return range_ft / (5 if kind == Kind.TELEPORT else 10)


## Poloměr plochy se krátí stejně jako dostřel; 15 ft se zaokrouhlí na 2 pole.
func radius_squares() -> int:
	return roundi(radius_ft / 10.0)
