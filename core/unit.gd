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
var initiative_tiebreak: int = 0
var action_available: bool = true
var bonus_action_available: bool = true
var reaction_available: bool = true

var max_hp: int = 1
var hp: int = 1
var ac: int = 10
var attacks: Array[AttackData] = []
var vulnerabilities: PackedStringArray = []
var immunities: PackedStringArray = []
var death_saves: bool = false
var death_successes: int = 0
var death_failures: int = 0
var stable: bool = false
var dead: bool = false
var prone: bool = false
var dodging: bool = false
var disengaged: bool = false
## Index útoku drženého přes Ready, -1 = nic.
var ready_attack: int = -1
var ready_centre: Vector2i
## Reaction.Type -> Reaction.Mode
var reaction_modes: Dictionary = {
	Reaction.Type.OPPORTUNITY: Reaction.Mode.ASK,
	Reaction.Type.READY: Reaction.Mode.ASK,
}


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
	dodging = false
	disengaged = false
	ready_attack = -1


func apply_stats(stats: UnitStats) -> void:
	speed = stats.speed
	movement_left = stats.speed
	max_hp = stats.max_hp
	hp = stats.max_hp
	ac = stats.ac
	initiative_bonus = stats.initiative_bonus
	initiative_group = stats.initiative_group
	death_saves = stats.death_saves
	vulnerabilities = stats.vulnerabilities
	immunities = stats.immunities
	attacks = stats.attacks


## Index prvního útoku nablízko, nebo -1.
func melee_attack() -> int:
	for i: int in attacks.size():
		if not attacks[i].ranged:
			return i
	return -1


## Na 0 HP (nebo mrtvá). Na 0 HP má postava Unconscious, tedy i Incapacitated.
func is_down() -> bool:
	return hp <= 0


func modify_damage(amount: int, type: String) -> int:
	if type in immunities:
		return 0
	return amount * 2 if type in vulnerabilities else amount
