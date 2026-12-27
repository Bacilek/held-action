class_name CastSpellCommand
extends Command
## Seslání spellu. Cíle jsou pole: jedno, u Magic Missile jedno na každou šipku.

var unit_id: int
var spell_index: int
var cells: Array[Vector2i]


func _init(caster_id: int, index: int, target_cells: Array[Vector2i]) -> void:
	unit_id = caster_id
	spell_index = index
	cells = target_cells


func validate(state: BattleState) -> String:
	var caster: Unit = state.get_unit(unit_id)
	if caster == null or spell_index < 0 or spell_index >= caster.spells.size():
		return "Unknown spell."
	var spell: SpellData = caster.spells[spell_index]
	var error: String = SpellRules.check_cast(state, caster, spell)
	if not error.is_empty():
		return error
	var wanted: int = spell.darts if spell.kind == SpellData.Kind.DARTS else 1
	if spell.kind == SpellData.Kind.BLESS:
		if cells.is_empty() or cells.size() > spell.darts:
			return "Wrong number of targets."
		for cell: Vector2i in cells:
			if cells.count(cell) > 1:
				return "Each ally only once."
	elif cells.size() != wanted:
		return "Wrong number of targets."
	for cell: Vector2i in cells:
		error = SpellRules.check_target(state, caster, spell, cell)
		if not error.is_empty():
			return error
	return ""


func step(state: BattleState) -> bool:
	var caster: Unit = state.get_unit(unit_id)
	var spell: SpellData = caster.spells[spell_index]
	state.events.append({"actor": caster.id, "kind": "cast", "cell": cells[0],
		"spell_kind": spell.kind, "damage_type": spell.damage_type})
	var slot: int = SpellRules.slot_for(caster, spell)
	if spell.bonus_action:
		caster.bonus_action_available = false
	else:
		caster.action_available = false
	if slot > 0:
		caster.spell_slots[slot - 1] -= 1
		caster.slot_spent = true
	var title: String = "%s casts %s%s" % [caster.display_name, spell.display_name,
		" (level %d slot)" % slot if slot > 0 else ""]
	# Vyšší slot: o kostku (šipku) víc za každý stupeň.
	var extra: int = maxi(slot - spell.level, 0)
	match spell.kind:
		SpellData.Kind.ATTACK:
			state.note(title)
			var target: Unit = state.unit_at(cells[0])
			var attack: AttackData = SpellRules.as_attack(caster, spell)
			attack.dice_count += extra
			if AttackCommand.resolve(state, caster, target, attack) and not target.dead:
				target.guided_by = caster.id
				target.guided_turns = 2
		SpellData.Kind.SAVE:
			state.note(title)
			var target: Unit = state.unit_at(cells[0])
			state.alert(target)
			if not state.dex_save(target, caster.spell_dc, 0):
				_hurt(state, target, spell, spell.dice_count)
		SpellData.Kind.DARTS:
			state.note(title)
			var targets: Array[Unit] = []
			for cell: Vector2i in cells:
				targets.append(state.unit_at(cell))
			# Vyšší slot by přidal šipky; počet cílů volí hráč jen pro základní tři.
			for i: int in extra:
				targets.append(targets[-1])
			for target: Unit in targets:
				_hurt(state, target, spell, spell.dice_count)
		SpellData.Kind.AREA_SAVE:
			state.note(title)
			_explode(state, caster, spell, spell.dice_count + extra)
		SpellData.Kind.HEAL:
			_heal(state, caster, spell, slot, title)
		SpellData.Kind.TELEPORT:
			state.note(title)
			var from: Vector2i = caster.cell
			caster.cell = cells[0]
			state.queue_ready_triggers(caster, from)
			state.entered(caster)
		SpellData.Kind.BLESS:
			state.end_concentration(caster)
			caster.concentration = "bless"
			var names: PackedStringArray = []
			for cell: Vector2i in cells:
				var ally: Unit = state.unit_at(cell)
				ally.blessed_by = caster.id
				names.append(ally.display_name)
			state.note("%s on %s" % [title, ", ".join(names)])
		SpellData.Kind.GUARDIANS:
			state.end_concentration(caster)
			state.note(title)
			caster.concentration = "spirit_guardians"
			caster.guardians_dice = spell.dice_count + extra
			state.entered(caster)
	return true


static func _hurt(state: BattleState, target: Unit, spell: SpellData, dice: int) -> void:
	if target.dead:
		return
	state.alert(target)
	var rolls: PackedStringArray = []
	var raw: int = spell.damage_bonus
	for i: int in dice:
		var value: int = state.roll(spell.die_size)
		rolls.append(str(value))
		raw += value
	var damage: int = target.modify_damage(raw, spell.damage_type)
	var breakdown: String = "%dd%d: %s" % [dice, spell.die_size, " + ".join(rolls)]
	if spell.damage_bonus != 0:
		breakdown += "\n%+d modifier" % spell.damage_bonus
	state.note("%s takes " % target.display_name).add_value(damage, breakdown).add(
		" " + spell.damage_type)
	state.damage(target, damage, false)


## Poškození se hodí jednou pro všechny, každý má vlastní save.
func _explode(state: BattleState, caster: Unit, spell: SpellData, dice: int) -> void:
	var rolls: PackedStringArray = []
	var total: int = 0
	for i: int in dice:
		var value: int = state.roll(spell.die_size)
		rolls.append(str(value))
		total += value
	var breakdown: String = "%dd%d: %s" % [dice, spell.die_size, " + ".join(rolls)]
	state.note("Explosion: ").add_value(total, breakdown).add(" " + spell.damage_type)
	for target: Unit in SpellRules.units_in_area(state, spell, cells[0]):
		state.alert(target)
		var cover: LineOfSight.Cover = LineOfSight.check(state.grid, cells[0], target.cell,
			false).cover
		var saved: bool = state.dex_save(target, caster.spell_dc, LineOfSight.AC_BONUS[cover])
		var amount: int = target.modify_damage(total >> 1 if saved else total, spell.damage_type)
		state.note("%s takes %d %s" % [target.display_name, amount, spell.damage_type])
		state.damage(target, amount, false)


func _heal(state: BattleState, caster: Unit, spell: SpellData, slot: int, title: String) -> void:
	var target: Unit = state.unit_at(cells[0])
	var dice: int = spell.dice_count + 2 * maxi(slot - spell.level, 0)
	var rolls: PackedStringArray = []
	var total: int = caster.spell_mod
	for i: int in dice:
		var value: int = state.roll(spell.die_size)
		rolls.append(str(value))
		total += value
	var breakdown: String = "%dd%d: %s\n%+d modifier" % [
		dice, spell.die_size, " + ".join(rolls), caster.spell_mod]
	if caster.has("disciple_of_life"):
		total += 2 + slot
		breakdown += "\n+%d Disciple of Life" % (2 + slot)
	state.note("%s\n%s regains " % [title, target.display_name]).add_value(total, breakdown).add(
		" HP")
	state.heal(target, total)
