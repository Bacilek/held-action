class_name UnitStats
extends Resource
## Data postavy nebo nestvůry (soubory v data/).

@export var display_name: String
@export var species: String
@export var darkvision_ft: int
## Názvy class features a species traits, které pravidla znají (viz Unit.has).
@export var features: PackedStringArray
@export var attacks_per_action: int = 1
## Nejnižší hod na d20, který je critical hit.
@export var crit_min: int = 20
@export var sneak_dice: int
@export var second_wind_uses: int
@export var action_surge_uses: int
## DC pro efekty postavy (Cunning Strike).
@export var save_dc: int
## Bonus k Dexterity saving throw.
@export var dex_save: int
@export var con_save: int
@export var wis_save: int
@export var spells: Array[SpellData]
## Počet slotů od 1. úrovně.
@export var spell_slots: PackedInt32Array
@export var spell_attack: int
## Modifikátor sesílací ability (léčení).
@export var spell_mod: int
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
@export var resistances: PackedStringArray
@export var attacks: Array[AttackData]
