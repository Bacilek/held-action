class_name BattleState
extends RefCounted
## Celý stav boje. Zvenku se mění jen přes apply().

## Na kolik polí si nezalarmovaný všimne postavy (ve tmě navíc potřebuje darkvision).
const NOTICE_SQUARES: int = 6

var grid: Grid
var units: Dictionary = {}
## Cíl mise, null = obyčejný boj do posledního.
var mission: Mission
## Id postav v pořadí iniciativy. Prázdné, dokud boj nezačne.
var turn_order: Array[int] = []
var turn_index: int = 0
var round_number: int = 0
## Průběh boje pro hráče, anglicky.
## Co se právě stalo, pro animace: {actor, target, kind: "attack"/"cast", ranged, cell}.
## Zobrazení si je vybírá a maže, pravidla je nečtou.
var events: Array[Dictionary] = []
var log: Array[LogEntry] = []
## Jediný zdroj náhody v boji.
var _rng := RandomNumberGenerator.new()
var _reactions: Array[Reaction] = []
var _running: Command
var _running_done: bool = false


func _init(battle_grid: Grid, rng_seed: int = 0) -> void:
	grid = battle_grid
	_rng.seed = rng_seed


func is_started() -> bool:
	return not turn_order.is_empty()


## Postava na tahu, nebo null před začátkem boje.
func current_unit() -> Unit:
	return get_unit(turn_order[turn_index]) if is_started() else null


func add_unit(unit: Unit) -> void:
	units[unit.id] = unit


func get_unit(unit_id: int) -> Unit:
	return units.get(unit_id) as Unit


## Mrtví na mapě nepřekážejí.
func unit_at(cell: Vector2i) -> Unit:
	for unit: Unit in units.values():
		if unit.cell == cell and not unit.dead:
			return unit
	return null


## Přidá záznam do logu a vrátí ho, aby šel doplnit.
func note(text: String = "") -> LogEntry:
	var entry := LogEntry.new().add(text)
	log.append(entry)
	return entry


## Stojí na poli postavy ještě někdo živý?
func shares_cell(unit: Unit) -> bool:
	for other: Unit in units.values():
		if other != unit and other.cell == unit.cell and not other.dead:
			return true
	return false


func roll(sides: int) -> int:
	return _rng.randi_range(1, sides)


func roll_d20() -> int:
	return roll(20)


## Hod postavy. Halfling Luck: jedničku hodí znovu.
func d20_for(unit: Unit) -> int:
	var natural: int = roll_d20()
	return roll_d20() if natural == 1 and unit.has("halfling_luck") else natural


func heal(unit: Unit, amount: int) -> void:
	if unit.dead or amount <= 0:
		return
	if unit.hp == 0:
		_wake(unit, 0)
		_exhaust(unit)
	unit.hp = mini(unit.hp + amount, unit.max_hp)


## Odstrčí postavu rovně od útočníka. Zastaví se o zeď, překážku nebo jinou postavu.
func push(source: Unit, target: Unit, squares: int) -> int:
	var direction: Vector2i = (target.cell - source.cell).sign()
	var moved: int = 0
	var from: Vector2i = target.cell
	for i: int in squares:
		var next: Vector2i = target.cell + direction
		if not grid.can_step(target.cell, next) or unit_at(next) != null:
			break
		target.cell = next
		moved += 1
	if moved > 0:
		queue_ready_triggers(target, from)
		entered(target)
	return moved


## Dexterity saving throw. Na 0 HP automaticky neuspěje, Dodge dává advantage.
func dex_save(unit: Unit, dc: int, cover_bonus: int) -> bool:
	if unit.is_down():
		note("%s fails the Dexterity save (unconscious)." % unit.display_name)
		return false
	return saving_throw(unit, "Dexterity", unit.dex_save, dc, cover_bonus, unit.dodging)


func saving_throw(unit: Unit, ability: String, bonus: int, dc: int, cover_bonus: int = 0,
		advantage: bool = false) -> bool:
	var natural: int = d20_for(unit)
	var text: String = "d20: %d" % natural
	if advantage:
		var second: int = d20_for(unit)
		text = "d20 with advantage (dodging): %d, %d" % [natural, second]
		natural = maxi(natural, second)
	var blessing: int = bless_die(unit)
	var total: int = natural + bonus + cover_bonus + blessing - unit.d20_penalty()
	text += "\n%+d %s save" % [bonus, ability]
	if cover_bonus > 0:
		text += "\n+%d cover" % cover_bonus
	if blessing > 0:
		text += "\n+%d Bless (1d4)" % blessing
	if unit.exhaustion > 0:
		text += "\n-%d exhaustion" % unit.d20_penalty()
	var saved: bool = total >= dc
	note("%s %s save " % [unit.display_name, ability]).add_value(total, text).add(
		" vs DC %d: %s" % [dc, "success" if saved else "failure"])
	return saved


## Bless přidává 1d4 k útokům a saving throws.
func bless_die(unit: Unit) -> int:
	return roll(4) if unit.blessed_by != 0 else 0


func end_concentration(caster: Unit) -> void:
	if caster.concentration.is_empty():
		return
	note("%s stops concentrating on %s." % [
		caster.display_name, caster.concentration.capitalize()])
	caster.concentration = ""
	caster.guardians_dice = 0
	for unit: Unit in units.values():
		if unit.blessed_by == caster.id:
			unit.blessed_by = 0


## Stojí pole v auře Spirit Guardians nepřítele postavy?
func in_enemy_aura(unit: Unit, cell: Vector2i) -> bool:
	for caster: Unit in units.values():
		if caster.team != unit.team and _aura_covers(caster, cell):
			return true
	return false


func aura_radius(caster: Unit) -> int:
	for spell: SpellData in caster.spells:
		if spell.kind == SpellData.Kind.GUARDIANS:
			return spell.radius_squares()
	return 0


func _aura_covers(caster: Unit, cell: Vector2i) -> bool:
	return caster.concentration == "spirit_guardians" and not caster.is_down() \
		and AttackRules.distance(caster.cell, cell) <= aura_radius(caster) \
		and LineOfSight.check(grid, caster.cell, cell, false).cover != LineOfSight.Cover.TOTAL


## Postava se ocitla na poli: aura ji zasáhne, a její vlastní aura zasáhne ostatní.
func entered(unit: Unit) -> void:
	for caster: Unit in units.values():
		_guardians_hit(caster, unit)
	if unit.concentration == "spirit_guardians":
		for other: Unit in units.values():
			_guardians_hit(unit, other)


## Nejvýš jednou za tah na postavu.
func _guardians_hit(caster: Unit, target: Unit) -> void:
	if target.team == caster.team or target.dead or target.guardians_saved \
			or not _aura_covers(caster, target.cell):
		return
	target.guardians_saved = true
	alert(target)
	var saved: bool = saving_throw(target, "Wisdom", target.wis_save, caster.spell_dc)
	var rolls: PackedStringArray = []
	var total: int = 0
	for i: int in caster.guardians_dice:
		var value: int = roll(8)
		rolls.append(str(value))
		total += value
	var amount: int = target.modify_damage(total >> 1 if saved else total, "Radiant")
	note("Spirit Guardians: %s takes " % target.display_name).add_value(amount,
		"%dd8: %s%s" % [caster.guardians_dice, " + ".join(rolls),
		"\nhalved" if saved else ""]).add(" Radiant")
	damage(target, amount, false)


func _exhaust(unit: Unit) -> void:
	unit.exhaustion += 1
	note("%s gains 1 level of Exhaustion (%d)." % [unit.display_name, unit.exhaustion])
	if unit.exhaustion >= 6:
		_die(unit)


## Vítězný tým, nebo -1, dokud boj trvá. Tým bez postavy nad 0 HP prohrál.
func winner() -> int:
	if mission != null:
		return mission.winner(self)
	var teams: Dictionary = {}
	var standing: Dictionary = {}
	for unit: Unit in units.values():
		teams[unit.team] = true
		if not unit.is_down():
			standing[unit.team] = true
	if teams.size() < 2 or standing.size() != 1:
		return -1
	return standing.keys()[0]


## Prázdný řetězec = postava je na tahu a může jednat.
func check_actor(unit_id: int) -> String:
	var unit: Unit = get_unit(unit_id)
	if unit == null:
		return "Unknown unit."
	if winner() >= 0:
		return "The battle is over."
	if current_unit() != unit:
		return "Not this unit's turn."
	if unit.is_down():
		return "Unit is unconscious."
	if is_paused():
		return "A reaction is waiting for an answer."
	return ""


## Nepřítel, který na postavu vidí a není Incapacitated.
func has_active_enemy_within(unit: Unit, squares: int) -> bool:
	for other: Unit in units.values():
		if other.team != unit.team and not other.is_down() and not other.captive \
				and AttackRules.distance(unit.cell, other.cell) <= squares \
				and LineOfSight.check(grid, other.cell, unit.cell).cover != LineOfSight.Cover.TOTAL:
			return true
	return false


## Posune pořadí na další postavu, která má tah. Mrtvé a stabilizované se přeskakují.
func advance_turn() -> void:
	_end_of_turn(current_unit())
	for i: int in turn_order.size():
		turn_index = (turn_index + 1) % turn_order.size()
		if turn_index == 0:
			round_number += 1
			_execute_captives()
		var unit: Unit = current_unit()
		_start_of_turn(unit)
		# Zajatec nehraje, ale na 0 HP hází death saves jako každý hrdina.
		if unit.captive and unit.is_down() and not unit.dead and not unit.stable:
			death_save(unit, d20_for(unit))
		if unit.dead or unit.stable or unit.captive:
			continue
		unit.start_turn()
		if unit.is_down():
			death_save(unit, d20_for(unit))
		return


## Zajatcům, které nikdo nestihl osvobodit, vypršel čas.
func _execute_captives() -> void:
	for unit: Unit in units.values():
		if unit.captive and not unit.dead and unit.captive_deadline > 0 \
				and round_number > unit.captive_deadline:
			note("Too late for %s." % unit.display_name)
			_die(unit)


## Nezalarmovaní, kteří si všimnou protivníka, zburcují i svou skupinu.
func update_alerts() -> void:
	for other: Unit in units.values():
		if other.is_down() or other.captive:
			continue
		for unit: Unit in noticers(other, other.cell):
			alert(unit)


## Kdo z nezalarmovaných protivníků by si postavy na daném poli všiml.
func noticers(mover: Unit, cell: Vector2i) -> Array[Unit]:
	var result: Array[Unit] = []
	for unit: Unit in units.values():
		if unit.team != mover.team and not unit.aware and not unit.is_down() \
				and AttackRules.distance(unit.cell, cell) <= NOTICE_SQUARES \
				and Vision.can_see(grid, unit, cell):
			result.append(unit)
	return result


func alert(unit: Unit) -> void:
	if unit.aware:
		return
	var names: PackedStringArray = []
	for other: Unit in units.values():
		if other == unit or (unit.group != 0 and other.group == unit.group \
				and other.team == unit.team):
			if not other.aware and not other.is_down():
				other.aware = true
				names.append(other.display_name)
	if not names.is_empty():
		note("Alarm! %s spotted you." % ", ".join(names))


func _end_of_turn(unit: Unit) -> void:
	_guardians_end_of_turn(unit)
	for other: Unit in units.values():
		if other.guided_by == unit.id:
			other.guided_turns -= 1
			if other.guided_turns <= 0:
				other.guided_by = 0
	if unit.vex_turns > 0:
		unit.vex_turns -= 1
		if unit.vex_turns == 0:
			unit.vex_target = 0


## Kdo končí tah v auře, hází (pokud v tomhle tahu ještě neházel).
func _guardians_end_of_turn(unit: Unit) -> void:
	for caster: Unit in units.values():
		_guardians_hit(caster, unit)


## Sneak Attack je jednou za tah (kohokoliv); Sap a Slow končí na začátku tahu útočníka.
func _start_of_turn(starting: Unit) -> void:
	for unit: Unit in units.values():
		unit.sneak_used = false
		unit.slot_spent = false
		unit.guardians_saved = false
		if unit.sapped_by == starting.id:
			unit.sapped_by = 0
		if unit.slowed_by == starting.id:
			unit.slowed_by = 0


func death_save(unit: Unit, natural: int) -> void:
	if natural == 20:
		_wake(unit, 1)
		_exhaust(unit)
		note("%s death save " % unit.display_name).add_value(natural, "d20: 20").add(
			": regains 1 HP")
		return
	var passed: bool = natural + bless_die(unit) - unit.d20_penalty() >= 10
	if passed:
		unit.death_successes += 1
	else:
		unit.death_failures += 2 if natural == 1 else 1
	note("%s death save " % unit.display_name).add_value(natural,
		"d20: %d\n10 or higher succeeds, 1 counts as two failures" % natural).add(
		": %s\nSuccesses %d/3, failures %d/3" % ["success" if passed else "failure",
		unit.death_successes, mini(unit.death_failures, 3)])
	if unit.death_failures >= 3:
		_die(unit)
	elif unit.death_successes >= 3:
		unit.stable = true
		unit.death_successes = 0
		unit.death_failures = 0
		note("%s is stable." % unit.display_name)


func damage(unit: Unit, amount: int, critical: bool) -> void:
	if amount <= 0 or unit.dead:
		return
	_apply_damage(unit, amount, critical)
	_note_damage(unit)
	alert(unit)
	if unit.concentration.is_empty():
		return
	# Na 0 HP (Incapacitated) končí hned, jinak Constitution save.
	@warning_ignore("integer_division")
	if unit.is_down() or not saving_throw(
			unit, "Constitution", unit.con_save, clampi(amount / 2, 10, 30)):
		end_concentration(unit)


## Animace ukazují stav po konkrétním útoku, ne až po celém pohybu.
func _note_damage(unit: Unit) -> void:
	for i: int in range(events.size() - 1, -1, -1):
		if events[i].get("target") == unit.id:
			events[i]["hp_after"] = unit.hp
			events[i]["down"] = unit.is_down()
			events[i]["dead"] = unit.dead
			return


func _apply_damage(unit: Unit, amount: int, critical: bool) -> void:
	if unit.hp == 0:
		unit.stable = false
		unit.death_failures += 2 if critical else 1
		if amount >= unit.max_hp or unit.death_failures >= 3:
			_die(unit)
		return
	var remainder: int = amount - unit.hp
	unit.hp = maxi(unit.hp - amount, 0)
	if unit.hp > 0:
		return
	if not unit.death_saves or remainder >= unit.max_hp:
		_die(unit)
		return
	unit.prone = true
	unit.dodging = false
	unit.ready_attack = -1
	note("%s falls unconscious." % unit.display_name)


func _wake(unit: Unit, hit_points: int) -> void:
	unit.hp = hit_points
	unit.stable = false
	unit.death_successes = 0
	unit.death_failures = 0


func _die(unit: Unit) -> void:
	unit.hp = 0
	unit.dead = true
	note("%s dies." % unit.display_name)
	end_concentration(unit)


## Cena vstupu na pole v polích pohybu, nebo -1, když tudy postava nesmí.
## Přes nepřítele jde projít jen když je Incapacitated; velikosti zatím neřešíme.
func enter_cost(unit: Unit, cell: Vector2i) -> int:
	var other: Unit = unit_at(cell)
	var enemy: bool = other != null and other != unit and other.team != unit.team
	if enemy and not other.is_down():
		return -1
	var cost: int = 2 if grid.is_difficult(cell) or enemy else 1
	# Vleže se leze: každé pole stojí o pole víc.
	if unit.prone:
		cost += 1
	# Spirit Guardians půlí Speed: pole v auře stojí dvojnásobek.
	return cost * 2 if in_enemy_aura(unit, cell) else cost


## Provede příkaz. Vrací prázdný řetězec, nebo důvod, proč nejde (stav se nezmění).
## Když se čeká na odpověď k reakci, příkaz zůstane rozpracovaný.
func apply(command: Command) -> String:
	if is_paused() and not command is ResolveReactionCommand:
		return "A reaction is waiting for an answer."
	var error: String = command.validate(self)
	if not error.is_empty():
		return error
	if command is ResolveReactionCommand:
		command.step(self)
	else:
		_running = command
		_running_done = false
	_run()
	return ""


## Střídá reakce a kroky příkazu, dokud něco nečeká na hráče.
func _run() -> void:
	while true:
		while not _reactions.is_empty():
			var reaction: Reaction = _reactions[0]
			var reactor: Unit = get_unit(reaction.reactor_id)
			var mode: Reaction.Mode = reactor.reaction_modes[reaction.type]
			if mode == Reaction.Mode.NEVER or not _can_react(reaction):
				_reactions.pop_front()
				_decline(reaction)
				continue
			if mode == Reaction.Mode.ASK:
				return
			_reactions.pop_front()
			_perform(reaction)
		update_alerts()
		if _running == null:
			return
		if _running_done:
			_running = null
			return
		_running_done = _running.step(self)


func is_paused() -> bool:
	return pending_reaction() != null


## Reakce, na kterou se čeká odpověď, nebo null.
func pending_reaction() -> Reaction:
	if _reactions.is_empty():
		return null
	var first: Reaction = _reactions[0]
	var mode: Reaction.Mode = get_unit(first.reactor_id).reaction_modes[first.type]
	return first if mode == Reaction.Mode.ASK else null


func has_queued_reactions() -> bool:
	return not _reactions.is_empty()


## Volá jen ResolveReactionCommand.
func answer_reaction(accept: bool) -> void:
	var reaction: Reaction = _reactions.pop_front()
	if accept:
		_perform(reaction)
	else:
		_decline(reaction)


## Zásah čeká na Uncanny Dodge. Řeší se dřív než ostatní reakce ve frontě.
func queue_uncanny_dodge(defender: Unit, attacker: Unit, amount: int, critical: bool) -> void:
	var reaction := Reaction.new(Reaction.Type.UNCANNY_DODGE, defender.id, attacker.id, -1)
	reaction.damage = amount
	reaction.critical = critical
	_reactions.push_front(reaction)


## Zásah, který by Shield (+5 AC) odrazil, čeká na odpověď.
func queue_shield(defender: Unit, attacker: Unit, amount: int, critical: bool) -> void:
	var reaction := Reaction.new(Reaction.Type.SHIELD, defender.id, attacker.id, -1)
	reaction.damage = amount
	reaction.critical = critical
	_reactions.push_front(reaction)


func can_shield(unit: Unit) -> bool:
	return unit.has("shield") and unit.reaction_available and not unit.is_down() \
		and not unit.slot_spent and not unit.shielded and _lowest_slot(unit) >= 0 \
		and unit.reaction_modes[Reaction.Type.SHIELD] != Reaction.Mode.NEVER


func _lowest_slot(unit: Unit) -> int:
	for i: int in unit.spell_slots.size():
		if unit.spell_slots[i] > 0:
			return i
	return -1


func _decline(reaction: Reaction) -> void:
	if reaction.type in [Reaction.Type.UNCANNY_DODGE, Reaction.Type.SHIELD]:
		damage(get_unit(reaction.reactor_id), reaction.damage, reaction.critical)


func queue_opportunity_attacks(mover: Unit, to: Vector2i) -> void:
	for other: Unit in opportunity_threats(mover, mover.cell, to):
		_reactions.append(Reaction.new(
			Reaction.Type.OPPORTUNITY, other.id, mover.id, other.melee_attack()))


## Nepřátelé, kteří by při kroku from -> to mohli udělat opportunity attack.
func opportunity_threats(mover: Unit, from: Vector2i, to: Vector2i) -> Array[Unit]:
	var threats: Array[Unit] = []
	if mover.disengaged:
		return threats
	for other: Unit in units.values():
		if other.team == mover.team or other.is_down() or not other.reaction_available \
				or other.captive or not other.aware \
				or other.melee_attack() < 0:
			continue
		if AttackRules.distance(other.cell, from) <= 1 and AttackRules.distance(other.cell, to) > 1 \
				and Vision.can_see(grid, other, from):
			threats.append(other)
	return threats


func queue_ready_triggers(mover: Unit, from: Vector2i) -> void:
	for other: Unit in units.values():
		if other.team == mover.team or other.is_down() or other.ready_attack < 0:
			continue
		if watches(other, mover.cell) and not watches(other, from) \
				and Vision.can_see(grid, other, mover.cell):
			_reactions.append(Reaction.new(
				Reaction.Type.READY, other.id, mover.id, other.ready_attack))


## Pole oblasti 3×3, na která útok dosáhne.
func area_cells(unit: Unit, attack: AttackData, centre: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y: int in range(centre.y - 1, centre.y + 2):
		for x: int in range(centre.x - 1, centre.x + 2):
			var cell := Vector2i(x, y)
			if grid.is_inside(cell) and not grid.is_blocked(cell) \
					and AttackRules.reaches(grid, unit.cell, cell, attack):
				cells.append(cell)
	return cells


func watches(unit: Unit, cell: Vector2i) -> bool:
	return unit.ready_attack >= 0 and AttackRules.distance(cell, unit.ready_centre) <= 1 \
		and AttackRules.reaches(grid, unit.cell, cell, unit.attacks[unit.ready_attack])


func _can_react(reaction: Reaction) -> bool:
	var reactor: Unit = get_unit(reaction.reactor_id)
	var target: Unit = get_unit(reaction.target_id)
	if reactor.is_down() or not reactor.reaction_available:
		return false
	if reaction.type == Reaction.Type.UNCANNY_DODGE:
		# "an attacker that you can see"
		return Vision.can_see(grid, reactor, target.cell)
	if reaction.type == Reaction.Type.SHIELD:
		return not reactor.slot_spent and _lowest_slot(reactor) >= 0
	if target.is_down():
		return false
	return reaction.type != Reaction.Type.READY or reactor.ready_attack >= 0


func _perform(reaction: Reaction) -> void:
	var reactor: Unit = get_unit(reaction.reactor_id)
	reactor.reaction_available = false
	if reaction.type == Reaction.Type.SHIELD:
		var slot: int = _lowest_slot(reactor)
		reactor.spell_slots[slot] -= 1
		reactor.slot_spent = true
		reactor.shielded = true
		reactor.ready_attack = -1
		note("%s casts Shield (level %d slot): +5 AC, the attack misses." % [
			reactor.display_name, slot + 1])
		return
	if reaction.type == Reaction.Type.UNCANNY_DODGE:
		var halved: int = reaction.damage >> 1
		note("%s uses Uncanny Dodge: " % reactor.display_name).add_value(halved,
			"%d halved, rounded down" % reaction.damage).add(" damage taken")
		reactor.ready_attack = -1
		damage(reactor, halved, reaction.critical)
		return
	# Bez reakce už Ready nemá čím spustit.
	reactor.ready_attack = -1
	AttackCommand.resolve(self, reactor, get_unit(reaction.target_id),
		reactor.attacks[reaction.attack_index], Reaction.TYPE_NAMES[reaction.type] + ": ")
