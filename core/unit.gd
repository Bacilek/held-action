class_name Unit
extends RefCounted
## Postava na mřížce. Stav mění jen Commandy.

enum CunningStrike { OFF, TRIP, WITHDRAW }

const CUNNING_STRIKE_NAMES: Array[String] = ["Off", "Trip", "Withdraw"]
## Slow ubírá 10 ft.
const SLOW_SQUARES: int = 2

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
var resistances: PackedStringArray = []
var death_saves: bool = false
## Zajatec: nehraje a nikdo na něj neútočí, dokud ho někdo neosvobodí.
var captive: bool = false
## Byl zajatcem; jeho smrt znamená prohru mise.
var hostage: bool = false
## Po kterém kole zajatec zemře, 0 = bez limitu.
var captive_deadline: int = 0
## Nezalarmovaný nepřítel o hrdinech neví a nic nedělá.
var aware: bool = true
## Stejná skupina (místnost) se zalarmuje naráz, 0 = sám.
var group: int = 0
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
var species: String
## Dosah darkvision v polích, 0 = nemá.
var darkvision: int = 0
var features: PackedStringArray = []
var attacks_per_action: int = 1
## Útoky, které zbývají z rozehrané akce Attack.
var attacks_left: int = 0
var crit_min: int = 20
var sneak_dice: int = 0
var sneak_used: bool = false
var second_wind_uses: int = 0
var action_surge_uses: int = 0
var dex_save: int = 0
var con_save: int = 0
var wis_save: int = 0
## Concentration: "bless", "spirit_guardians", nebo nic.
var concentration: String = ""
## Kdo na postavu drží Bless, 0 = nikdo.
var blessed_by: int = 0
## Spirit Guardians: kostky poškození a jestli už postava v tomhle tahu házela.
var guardians_dice: int = 0
var guardians_saved: bool = false
## Shield: +5 AC do začátku vlastního tahu.
var shielded: bool = false
var save_dc: int = 10
var spells: Array[SpellData] = []
var spell_slots: PackedInt32Array = []
var spell_attack: int = 0
var spell_dc: int = 10
var spell_mod: int = 0
## V tomhle tahu už padl spell slot.
var slot_spent: bool = false
## Guiding Bolt: kdo postavu označil a kolik konců jeho tahu to ještě vydrží.
var guided_by: int = 0
var guided_turns: int = 0
## Domácí pravidlo: každé zvednutí z 0 HP přidá stupeň.
var exhaustion: int = 0
## Pohyb zdarma, který nevyvolá opportunity attack (Tactical Shift, Withdraw).
var free_movement: int = 0
var moved: bool = false
## V tomhle tahu už útočila.
var attacked: bool = false
## Steady Aim: advantage na další útok.
var aimed: bool = false
var cunning_strike: CunningStrike = CunningStrike.OFF
## Weapon Mastery: id útočníka, který postavu zasáhl Sap / Slow, 0 = nikdo.
var sapped_by: int = 0
var slowed_by: int = 0
## Vex: id cíle a kolik konců vlastního tahu ještě vydrží.
var vex_target: int = 0
var vex_turns: int = 0
## Reaction.Type -> Reaction.Mode
var reaction_modes: Dictionary = {
	Reaction.Type.OPPORTUNITY: Reaction.Mode.ASK,
	Reaction.Type.READY: Reaction.Mode.ASK,
	Reaction.Type.UNCANNY_DODGE: Reaction.Mode.ASK,
	Reaction.Type.SHIELD: Reaction.Mode.ASK,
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
	movement_left = current_speed()
	free_movement = 0
	moved = false
	attacked = false
	aimed = false
	attacks_left = 0
	shielded = false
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
	resistances = stats.resistances
	attacks = stats.attacks
	species = stats.species
	# Zkrácené dosahy jako u dostřelu.
	darkvision = roundi(stats.darkvision_ft / 10.0)
	features = stats.features
	attacks_per_action = stats.attacks_per_action
	crit_min = stats.crit_min
	sneak_dice = stats.sneak_dice
	second_wind_uses = stats.second_wind_uses
	action_surge_uses = stats.action_surge_uses
	dex_save = stats.dex_save
	con_save = stats.con_save
	wis_save = stats.wis_save
	save_dc = stats.save_dc
	spells = stats.spells
	# Kopie: sloty se během boje utrácí.
	spell_slots = stats.spell_slots.duplicate()
	spell_attack = stats.spell_attack
	spell_dc = stats.save_dc
	spell_mod = stats.spell_mod


func has(feature: String) -> bool:
	return feature in features


func current_speed() -> int:
	# Exhaustion ubírá 5 ft (jedno pole) za stupeň.
	return maxi(speed - (SLOW_SQUARES if slowed_by != 0 else 0) - exhaustion, 0)


## Exhaustion ubírá 2 od každého D20 testu za stupeň.
func d20_penalty() -> int:
	return 2 * exhaustion


func half_speed() -> int:
	@warning_ignore("integer_division")
	return speed / 2


func can_attack() -> bool:
	return action_available or attacks_left > 0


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
	if type in resistances:
		amount = amount >> 1
	return amount * 2 if type in vulnerabilities else amount
