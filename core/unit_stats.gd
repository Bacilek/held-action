class_name UnitStats
extends Resource
## Data postavy nebo nestvůry (soubory v data/).

@export var display_name: String
@export var max_hp: int = 1
@export var ac: int = 10
## V polích (ft / 5).
@export var speed: int = 6
@export var initiative_bonus: int
## Stejné nestvůry hází iniciativu jednou.
@export var initiative_group: String
## Hrdinové na 0 HP padnou a hází death saves, nestvůry rovnou umírají.
@export var death_saves: bool
@export var vulnerabilities: PackedStringArray
@export var immunities: PackedStringArray
@export var attacks: Array[AttackData]
