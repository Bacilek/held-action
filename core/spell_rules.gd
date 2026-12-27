class_name SpellRules
extends RefCounted
## Kdo a kam může kouzlit. UI i CastSpellCommand se ptají tady.


## Slot, kterým by se spell seslal (nejnižší volný), 0 pro cantrip, -1 když žádný není.
static func slot_for(caster: Unit, spell: SpellData) -> int:
	if spell.level == 0:
		return 0
	for level: int in range(spell.level, caster.spell_slots.size() + 1):
		if caster.spell_slots[level - 1] > 0:
			return level
	return -1


## Prázdný řetězec = spell jde teď seslat (na cíl se neptá).
static func check_cast(state: BattleState, caster: Unit, spell: SpellData) -> String:
	var error: String = state.check_actor(caster.id)
	if not error.is_empty():
		return error
	if spell.bonus_action and not caster.bonus_action_available:
		return "Bonus action already used."
	if not spell.bonus_action and not caster.action_available:
		return "Action already used."
	if spell.level > 0:
		if caster.slot_spent:
			return "Only one spell slot per turn."
		if slot_for(caster, spell) < 0:
			return "No spell slots left."
	return ""


## Prázdný řetězec = na tohle pole lze spell zamířit.
static func check_target(state: BattleState, caster: Unit, spell: SpellData,
		cell: Vector2i) -> String:
	if not state.grid.is_inside(cell):
		return "Outside the map."
	if AttackRules.distance(caster.cell, cell) > spell.range_squares():
		return "Out of range."
	if LineOfSight.check(state.grid, caster.cell, cell).cover == LineOfSight.Cover.TOTAL:
		return "No line of sight."
	var target: Unit = state.unit_at(cell)
	if target != null and target.captive:
		return "Free them first."
	# Tyhle spelly podle SRD míří na to, co sesilatel vidí.
	if spell.kind in [SpellData.Kind.SAVE, SpellData.Kind.DARTS, SpellData.Kind.HEAL,
			SpellData.Kind.TELEPORT] and not Vision.can_see(state.grid, caster, cell):
		return "You can't see it."
	match spell.kind:
		SpellData.Kind.AREA_SAVE:
			return "Can't target a wall." if state.grid.is_wall(cell) else ""
		SpellData.Kind.TELEPORT:
			return "Destination is occupied." if target != null or state.grid.is_blocked(cell) else ""
		SpellData.Kind.BLESS:
			return "" if target != null and target.team == caster.team else "Choose an ally."
		SpellData.Kind.GUARDIANS:
			return "" if cell == caster.cell else "Centred on yourself."
		SpellData.Kind.HEAL:
			if target == null or target.team != caster.team:
				return "Choose an ally."
			return "Already at full HP." if target.hp >= target.max_hp else ""
	return "Choose an enemy." if target == null or target.team == caster.team else ""


## Postavy v ploše: do poloměru od bodu a bez total cover od něj.
static func units_in_area(state: BattleState, spell: SpellData, centre: Vector2i) -> Array[Unit]:
	var result: Array[Unit] = []
	for unit: Unit in state.units.values():
		if not unit.dead and AttackRules.distance(centre, unit.cell) <= spell.radius_squares() \
				and LineOfSight.check(state.grid, centre, unit.cell, false).cover != LineOfSight.Cover.TOTAL:
			result.append(unit)
	return result


## Šance, že cíl neuspěje v Dex save.
static func fail_chance(caster: Unit, target: Unit, cover_bonus: int) -> float:
	if target.is_down():
		return 1.0
	var needed: int = caster.spell_dc - target.dex_save - cover_bonus + target.d20_penalty()
	var success: float = 0.0
	var dice: Array = [1, 2, 3, 4] if target.blessed_by != 0 else [0]
	for die: int in dice:
		success += clampf((21 - (needed - die)) / 20.0, 0.0, 1.0) / dice.size()
	if target.dodging:
		success = 1.0 - (1.0 - success) * (1.0 - success)
	return 1.0 - success


## Spell útok jako útok zbraní, ať platí stejná pravidla zásahu.
static func as_attack(caster: Unit, spell: SpellData) -> AttackData:
	var attack := AttackData.new()
	attack.display_name = spell.display_name
	attack.to_hit = caster.spell_attack
	attack.dice_count = spell.dice_count
	attack.die_size = spell.die_size
	attack.damage_bonus = spell.damage_bonus
	attack.damage_type = spell.damage_type
	attack.ranged = true
	attack.normal_range_ft = spell.range_ft
	return attack
