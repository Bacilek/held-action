class_name Hud
extends CanvasLayer
## HUD: postava na tahu, pořadí iniciativy, log, tlačítka a tooltip.
## Stav jen čte, tlačítka posílají signály. Texty ve hře jsou anglicky.

signal dash_pressed
signal dodge_pressed
signal stand_up_pressed
signal free_pressed
signal briefing_closed
signal end_turn_pressed
signal attack_selected(index: int)
signal restart_pressed
signal disengage_pressed
signal ready_pressed
signal reaction_answered(use_reaction: bool)
signal reaction_mode_cycled(type: Reaction.Type)
signal ability_pressed(ability: String)
signal strike_cycled
signal spell_selected(index: int)

## Schopnosti class: popisek klávesy a vysvětlení.
const ABILITIES: Dictionary = {
	"second_wind": ["B", "Second Wind (bonus action)\nRegain 1d10 + 5 HP, then move up to half your Speed without opportunity attacks."],
	"action_surge": ["X", "Action Surge\nTake one more action this turn. Once per battle."],
	"steady_aim": ["Z", "Steady Aim (bonus action)\nAdvantage on your next attack. Only if you haven't moved; your Speed becomes 0."],
	"bonus_dash": ["⇧F", "Cunning Action: Dash (bonus action)\nGain extra movement equal to your Speed."],
	"bonus_disengage": ["⇧V", "Cunning Action: Disengage (bonus action)\nYour movement doesn't provoke opportunity attacks this turn."],
}
## Akce, které má každá postava. Stojí vždy na stejném místě.
const GENERAL: Dictionary = {
	"dash": ["F", "Dash (action)\nGain extra movement equal to your Speed."],
	"dodge": ["G", "Dodge (action)\nAttacks against you have disadvantage until your next turn."],
	"disengage": ["V", "Disengage (action)\nYour movement doesn't provoke opportunity attacks this turn."],
	"ready": ["C", "Ready (action)\nWatch a 3x3 area and attack with your reaction when an enemy enters it."],
	"stand_up": ["T", "Stand up\nCosts half your Speed. Only while Prone."],
	"free": ["U", "Free a captive (action)\nStand next to them. Clicking the captive does the same."],
}
const MASTERY_TEXT: Dictionary = {
	"sap": "Sap: the target has disadvantage on its next attack.",
	"slow": "Slow: the target loses 10 ft of Speed until your next turn.",
	"vex": "Vex: advantage on your next attack against the target.",
	"push": "Push: the target is pushed 10 ft away.",
}
const SLOT_SIZE: float = 54.0
const HELP: String = "LMB move / attack, WASD pan, Tab centre, Q/E rotate, wheel zoom, R R restart"
const PANEL_WIDTH: float = 320.0

var _status := Label.new()
var _order := RichTextLabel.new()
var _log_panel := PanelContainer.new()
var _log := RichTextLabel.new()
var _logged: int = 0
var _help := Label.new()
var _bar := HBoxContainer.new()
var _attacks: HBoxContainer
var _abilities: HBoxContainer
var _spells: HBoxContainer
var _spell_panel: Control
var _general: HBoxContainer
var _turn: HBoxContainer
var _mode_row := HBoxContainer.new()
var _general_buttons: Dictionary = {}
var _ability_buttons: Dictionary = {}
var _end_turn: Button
var _restart: Button
var _modes: Array[Button] = [Button.new(), Button.new(), Button.new(), Button.new()]
var _strike := Button.new()
var _prompt := PanelContainer.new()
var _prompt_label := Label.new()
var _tooltip := PanelContainer.new()
var _tooltip_text := Label.new()
var _objective := PanelContainer.new()
var _objective_text := RichTextLabel.new()
var _outcome := PanelContainer.new()
var _outcome_title := Label.new()
var _outcome_text := Label.new()
var _briefing := PanelContainer.new()
var _briefing_text := Label.new()
## Šipky k cílům mimo obraz.
var _pointers: Array[Label] = []


func _ready() -> void:
	_status.position = Vector2(20, 16)
	add_child(_status)

	_order.bbcode_enabled = true
	_order.fit_content = true
	_order.autowrap_mode = TextServer.AUTOWRAP_OFF
	_order.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_order.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_order.offset_left = -240.0
	_order.offset_right = -20.0
	_order.offset_top = 16.0
	add_child(_order)

	var bottom := VBoxContainer.new()
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.offset_left = 20.0
	bottom.offset_top = -20.0
	bottom.offset_bottom = -20.0
	add_child(bottom)
	_help.text = HELP
	bottom.add_child(_help)
	bottom.add_child(_bar)
	_attacks = _panel("Attacks", 3)
	_abilities = _panel("Class", 5)
	_spells = _panel("Spells", 5)
	_spell_panel = _spells.get_parent().get_parent()
	_general = _panel("General", GENERAL.size())
	_turn = _panel("Turn", 1)
	var signals: Dictionary = {"dash": dash_pressed, "dodge": dodge_pressed,
		"disengage": disengage_pressed, "ready": ready_pressed, "stand_up": stand_up_pressed,
		"free": free_pressed}
	for action: String in GENERAL:
		var button: Button = _icon_button(action, GENERAL[action][0], GENERAL[action][1])
		button.pressed.connect((signals[action] as Signal).emit)
		_general_buttons[action] = button
		_general.add_child(button)
	for ability: String in ABILITIES:
		var button: Button = _icon_button(ability, ABILITIES[ability][0], ABILITIES[ability][1])
		button.pressed.connect(ability_pressed.emit.bind(ability))
		_ability_buttons[ability] = button
		_abilities.add_child(button)
	_end_turn = _icon_button("end_turn", "␣", "End turn")
	_end_turn.pressed.connect(end_turn_pressed.emit)
	_turn.add_child(_end_turn)
	_restart = _icon_button("restart", "R", "New battle")
	_restart.pressed.connect(restart_pressed.emit)
	_turn.add_child(_restart)
	_strike.focus_mode = Control.FOCUS_NONE
	_strike.tooltip_text = "Cunning Strike\nGive up 1d6 of Sneak Attack: Trip (Dex save or Prone) or Withdraw (free movement)."
	_strike.pressed.connect(strike_cycled.emit)
	bottom.add_child(_mode_row)
	var modes_title := Label.new()
	modes_title.text = "Reactions:"
	_mode_row.add_child(modes_title)
	for type: int in _modes.size():
		_modes[type].focus_mode = Control.FOCUS_NONE
		_modes[type].pressed.connect(reaction_mode_cycled.emit.bind(type))
		_mode_row.add_child(_modes[type])
	_mode_row.add_child(_strike)

	_prompt.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	# Vlevo od středu, ať nepřekrývá iniciativu a log.
	_prompt.offset_left = -PANEL_WIDTH / 2.0
	_prompt.offset_right = -PANEL_WIDTH / 2.0
	_prompt.offset_top = 24.0
	_prompt.visible = false
	add_child(_prompt)
	var rows := VBoxContainer.new()
	_prompt.add_child(rows)
	rows.add_child(_prompt_label)
	var answers := HBoxContainer.new()
	answers.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.add_child(answers)
	for use: bool in [true, false]:
		var button := Button.new()
		button.text = "Yes (Y)" if use else "No (N)"
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(reaction_answered.emit.bind(use))
		answers.add_child(button)

	_log_panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_log_panel.offset_left = -PANEL_WIDTH - 12.0
	_log_panel.offset_right = -12.0
	_log_panel.offset_top = 300.0
	_log_panel.offset_bottom = -12.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#15161e")
	style.border_color = Color("#44475c")
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(10)
	_log_panel.add_theme_stylebox_override("panel", style)
	_prompt.add_theme_stylebox_override("panel", style)
	add_child(_log_panel)
	var column := VBoxContainer.new()
	_log_panel.add_child(column)
	var title := Label.new()
	title.text = "Combat log"
	column.add_child(title)
	column.add_child(HSeparator.new())
	_log.bbcode_enabled = true
	_log.scroll_following = true
	_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log.add_theme_font_size_override("normal_font_size", 14)
	column.add_child(_log)

	_objective.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_objective.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_objective.offset_left = -PANEL_WIDTH / 2.0
	_objective.offset_right = -PANEL_WIDTH / 2.0
	_objective.offset_top = 12.0
	_objective.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_objective.add_theme_stylebox_override("panel", style)
	_objective.visible = false
	_objective_text.bbcode_enabled = true
	_objective_text.fit_content = true
	_objective_text.autowrap_mode = TextServer.AUTOWRAP_OFF
	_objective_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_objective.add_child(_objective_text)
	add_child(_objective)

	_outcome.set_anchors_preset(Control.PRESET_CENTER)
	_outcome.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_outcome.grow_vertical = Control.GROW_DIRECTION_BOTH
	_outcome.add_theme_stylebox_override("panel", style)
	_outcome.visible = false
	var result := VBoxContainer.new()
	result.alignment = BoxContainer.ALIGNMENT_CENTER
	_outcome.add_child(result)
	_outcome_title.add_theme_font_size_override("font_size", 40)
	_outcome_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outcome_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result.add_child(_outcome_title)
	result.add_child(_outcome_text)
	var again := Button.new()
	again.text = "Play again (R)"
	again.focus_mode = Control.FOCUS_NONE
	again.pressed.connect(restart_pressed.emit)
	result.add_child(again)
	add_child(_outcome)

	_briefing.set_anchors_preset(Control.PRESET_CENTER)
	_briefing.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_briefing.grow_vertical = Control.GROW_DIRECTION_BOTH
	_briefing.add_theme_stylebox_override("panel", style)
	_briefing.visible = false
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 12)
	_briefing.add_child(page)
	# Úzké okno, ať nezasahuje do logu.
	_briefing_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_briefing_text.custom_minimum_size.x = 540.0
	page.add_child(_briefing_text)
	var start := Button.new()
	start.text = "Start (Enter)"
	start.focus_mode = Control.FOCUS_NONE
	start.pressed.connect(briefing_closed.emit)
	page.add_child(start)
	add_child(_briefing)

	_tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip.visible = false
	_tooltip.add_child(_tooltip_text)
	add_child(_tooltip)


## `unknown` jsou id nepřátel, které hráč ještě neviděl.
func show_state(state: BattleState, attack_index: int, spell_index: int = -1,
		locked: bool = false, unknown: Array[int] = []) -> void:
	var unit: Unit = state.current_unit()
	var active: bool = state.check_actor(unit.id).is_empty() and not locked
	_status.text = "Round %d, turn: %s\nHP %d/%d   AC %d\nMovement %d ft (Speed %d ft)\nAction: %s\nBonus action: %s\nReaction: %s" % [
		state.round_number, unit.display_name, unit.hp, unit.max_hp, unit.ac,
		unit.movement_left * 5, unit.current_speed() * 5, _mark(unit.action_available),
		_mark(unit.bonus_action_available), _mark(unit.reaction_available)]
	_status.text += _resources(unit)
	if unit.id in unknown:
		_status.text = "Round %d, enemy turn" % state.round_number
	# Režimy reakcí v tahu počítače nedávají smysl.
	_mode_row.visible = not locked
	var winner: int = state.winner()
	if winner >= 0:
		_status.text = "VICTORY" if winner == 0 else "DEFEAT"

	for child: Node in _attacks.get_children():
		_attacks.remove_child(child)
		child.queue_free()
	for i: int in unit.attacks.size():
		var attack: AttackData = unit.attacks[i]
		var button: Button = _icon_button(attack.display_name.to_snake_case(), str(i + 1),
			_attack_tooltip(unit, attack))
		button.toggle_mode = true
		button.button_pressed = i == attack_index
		button.disabled = not active or not unit.can_attack()
		button.pressed.connect(attack_selected.emit.bind(i))
		_attacks.add_child(button)

	_show_spells(state, unit, spell_index)
	if locked:
		for button: Node in _spells.get_children():
			(button as Button).disabled = true
	var has_action: bool = active and unit.action_available
	_general_buttons["dash"].disabled = not has_action
	_general_buttons["dodge"].disabled = not has_action
	_general_buttons["disengage"].disabled = not has_action
	_general_buttons["ready"].disabled = not has_action or not unit.reaction_available
	_general_buttons["stand_up"].disabled = not active or not unit.prone
	for type: int in _modes.size():
		_modes[type].text = "%s: %s" % [Reaction.TYPE_NAMES[type],
			Reaction.MODE_NAMES[unit.reaction_modes[type]]]
		_modes[type].disabled = state.is_paused()
	_modes[Reaction.Type.UNCANNY_DODGE].visible = unit.has("uncanny_dodge")
	_modes[Reaction.Type.SHIELD].visible = unit.has("shield")
	_strike.visible = unit.has("cunning_strike")
	_strike.text = "Cunning Strike: " + Unit.CUNNING_STRIKE_NAMES[unit.cunning_strike]
	_strike.disabled = state.is_paused()
	_show_abilities(unit, active)
	_abilities.get_parent().get_parent().visible = unit.spells.is_empty()
	_spell_panel.visible = not unit.spells.is_empty()
	_general_buttons["free"].visible = state.mission != null
	_general_buttons["free"].disabled = not active or not _can_free(state, unit)
	if unit.id in unknown:
		_attacks.get_parent().get_parent().visible = false
		_abilities.get_parent().get_parent().visible = false
		_spell_panel.visible = false
	else:
		_attacks.get_parent().get_parent().visible = true
	_end_turn.disabled = winner >= 0 or state.is_paused() or locked
	_restart.visible = winner >= 0
	_end_turn.visible = winner < 0
	# Jen při nových záznamech, ať se neztratí odrolování zpátky.
	if state.log.size() != _logged:
		_logged = state.log.size()
		var entries: PackedStringArray = []
		for entry: LogEntry in state.log:
			entries.append(_bbcode(entry))
		_log.text = "\n\n".join(entries)

	var lines: PackedStringArray = ["Initiative"]
	for unit_id: int in state.turn_order:
		var other: Unit = state.get_unit(unit_id)
		if unit_id in unknown:
			continue
		var health: String = "%d/%d" % [other.hp, other.max_hp]
		if other.captive and not other.dead:
			health = "captive"
		elif other.dead:
			health = "dead"
		elif other.is_down():
			health = "stable" if other.stable else "down"
		var line: String = "%2d  %s  %s" % [other.initiative, other.display_name, health]
		if other == unit:
			line = "[color=#e8c15a]> %s[/color]" % line
		elif other.dead:
			line = "[color=#777777]%s[/color]" % line
		lines.append(line)
	_order.text = "\n".join(lines)


static func _can_free(state: BattleState, unit: Unit) -> bool:
	for other: Unit in state.units.values():
		if other.captive and FreeCommand.new(unit.id, other.id).validate(state).is_empty():
			return true
	return false


## Cíl mise nahoře uprostřed. Prázdný text panel schová.
func show_objective(text: String) -> void:
	_objective.visible = not text.is_empty()
	if _objective_text.text != text:
		_objective_text.text = text
		_objective.reset_size()


## Zadání mise. Prázdný text ho zavře.
func show_briefing(text: String) -> void:
	_briefing.visible = not text.is_empty()
	_briefing_text.text = text


## Cíle mimo obraz: [[pozice na obrazovce, popisek]]. Šipka sedí na okraji volné plochy.
func show_pointers(targets: Array) -> void:
	# Plocha, kde nepřekáží žádný panel.
	var free := Rect2(280, 180, 620, 340)
	var used: int = 0
	for target: Array in targets:
		var at: Vector2 = target[0]
		# Kde je cíl vidět (mimo panely), šipka netřeba.
		if (Rect2(20, 160, 1240, 400).has_point(at)
				and not _log_panel.get_global_rect().has_point(at)) or _prompt.visible or _briefing.visible \
				or _outcome.visible:
			continue
		if used == _pointers.size():
			var made := Label.new()
			made.mouse_filter = Control.MOUSE_FILTER_IGNORE
			made.add_theme_color_override("font_color", Color("#e8c15a"))
			made.add_theme_color_override("font_outline_color", Color.BLACK)
			made.add_theme_constant_override("outline_size", 8)
			made.add_theme_font_size_override("font_size", 20)
			add_child(made)
			_pointers.append(made)
		var label: Label = _pointers[used]
		var away: Vector2 = at - free.get_center()
		var arrow: String = ("→ " if away.x > 0 else "← ") if absf(away.x) > absf(away.y) \
			else ("↓ " if away.y > 0 else "↑ ")
		label.text = arrow + str(target[1])
		label.position = at.clamp(free.position, free.end) + Vector2(-50, used * 26)
		label.visible = true
		used += 1
	for i: int in range(used, _pointers.size()):
		_pointers[i].visible = false


## Konec mise přes střed obrazovky.
func show_outcome(title: String, reason: String, color: Color) -> void:
	_outcome.visible = not title.is_empty()
	_outcome_title.text = title
	_outcome_title.add_theme_color_override("font_color", color)
	_outcome_text.text = reason


## Je kurzor nad HUD? Pak se pod ním neukazuje nic z mapy.
func is_over_ui(at: Vector2) -> bool:
	for control: Control in [_log_panel, _bar, _mode_row, _prompt, _outcome, _briefing]:
		if control.visible and control.get_global_rect().has_point(at):
			return true
	return false


## Hodnoty s rozpisem jsou barevné a podtržené, rozpis se ukáže po najetí.
static func _bbcode(entry: LogEntry) -> String:
	var result: String = ""
	for part: Variant in entry.parts:
		if part is String:
			result += (part as String).replace("[", "[lb]")
		else:
			result += "[hint=%s][color=#e8c15a]%s[/color][/hint]" % [part[1], part[0]]
	return result


func show_hint(text: String) -> void:
	_help.text = HELP if text.is_empty() else text


## Prázdný text dotaz schová.
func show_prompt(text: String) -> void:
	_prompt.visible = not text.is_empty()
	_prompt_label.text = text
	# Pod cílem mise, ať se nepřekrývají.
	_prompt.offset_top = 24.0 if not _objective.visible \
		else _objective.offset_top + _objective.get_combined_minimum_size().y + 8.0
	_prompt.reset_size()


## Prázdný text tooltip schová.
func show_tooltip(text: String, at: Vector2) -> void:
	_tooltip.visible = not text.is_empty()
	if not _tooltip.visible:
		return
	_tooltip_text.text = text
	_tooltip.reset_size()
	var limit: Vector2 = get_viewport().get_visible_rect().size - _tooltip.size
	_tooltip.position = (at + Vector2(18, 18)).min(limit)


func _show_spells(state: BattleState, unit: Unit, selected: int) -> void:
	for child: Node in _spells.get_children():
		_spells.remove_child(child)
		child.queue_free()
	var keys: Array[String] = ["Z", "X", "B", "H", "J"]
	for i: int in unit.spells.size():
		var spell: SpellData = unit.spells[i]
		var reason: String = SpellRules.check_cast(state, unit, spell)
		var hint: String = "%s (%s, %s)\n%s\nRange %d ft" % [spell.display_name,
			"cantrip" if spell.level == 0 else "level %d" % spell.level,
			"bonus action" if spell.bonus_action else "action", spell.description,
			spell.range_squares() * 5]
		if not reason.is_empty():
			hint += "\n" + reason
		var button: Button = _icon_button(spell.display_name.to_snake_case(), keys[i], hint)
		button.toggle_mode = true
		button.button_pressed = i == selected
		button.disabled = not reason.is_empty()
		button.pressed.connect(spell_selected.emit.bind(i))
		_spells.add_child(button)


## Zobrazí jen schopnosti, které postava má.
func _show_abilities(unit: Unit, active: bool) -> void:
	var usable: Dictionary = {
		"second_wind": [unit.has("second_wind"),
			unit.bonus_action_available and unit.second_wind_uses > 0],
		"action_surge": [unit.has("second_wind"),
			not unit.action_available and unit.action_surge_uses > 0],
		"steady_aim": [unit.has("steady_aim"), unit.bonus_action_available and not unit.moved],
		"bonus_dash": [unit.has("cunning_action"), unit.bonus_action_available],
		"bonus_disengage": [unit.has("cunning_action"), unit.bonus_action_available],
	}
	for ability: String in _ability_buttons:
		var button: Button = _ability_buttons[ability]
		button.visible = usable[ability][0]
		button.disabled = not active or not usable[ability][1]


static func _resources(unit: Unit) -> String:
	var lines: PackedStringArray = []
	if not unit.spells.is_empty():
		var slots: PackedStringArray = []
		for i: int in unit.spell_slots.size():
			slots.append("L%d: %d" % [i + 1, unit.spell_slots[i]])
		lines.append("Spell slots  " + "  ".join(slots))
	if not unit.concentration.is_empty():
		lines.append("Concentrating: " + unit.concentration.capitalize())
	if unit.exhaustion > 0:
		lines.append("Exhaustion: %d" % unit.exhaustion)
	if unit.attacks_left > 0:
		lines.append("Attacks left: %d" % unit.attacks_left)
	if unit.free_movement > 0:
		lines.append("Free movement: %d ft" % (unit.free_movement * 5))
	if unit.has("second_wind"):
		lines.append("Second Wind: %d   Action Surge: %d" % [
			unit.second_wind_uses, unit.action_surge_uses])
	if unit.sneak_dice > 0:
		lines.append("Sneak Attack: %dd6%s" % [unit.sneak_dice,
			" (used this turn)" if unit.sneak_used else ""])
	return "" if lines.is_empty() else "\n" + "\n".join(lines)


## Rámeček s nadpisem a pevným počtem míst, ať tlačítka neskáčou mezi postavami.
func _panel(title: String, slots: int) -> HBoxContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#15161e")
	style.border_color = Color("#44475c")
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(6)
	panel.add_theme_stylebox_override("panel", style)
	_bar.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	var label := Label.new()
	label.text = title
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", Color("#9a9db0"))
	column.add_child(label)
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(slots * SLOT_SIZE + (slots - 1) * 4.0, SLOT_SIZE)
	column.add_child(row)
	return row


static func _icon_button(icon: String, key: String, hint: String) -> Button:
	var button := Button.new()
	button.icon = load("res://ui/icons/%s.svg" % icon)
	button.expand_icon = true
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.custom_minimum_size = Vector2(SLOT_SIZE, SLOT_SIZE)
	button.tooltip_text = hint
	# Bez focusu, aby mezerník nezmáčkl tlačítko podruhé.
	button.focus_mode = Control.FOCUS_NONE
	var label := Label.new()
	label.text = key
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", 11)
	label.position = Vector2(4, 0)
	button.add_child(label)
	return button


## Čísla útoku bez ohledu na cíl. Dostřel je ten herní (zkrácený).
static func _attack_tooltip(unit: Unit, attack: AttackData) -> String:
	var reach: String = "Range %d ft" % (attack.normal_squares() * 5) if attack.ranged \
		else "Reach %d ft" % (attack.normal_squares() * 5)
	if attack.long_range_ft > 0:
		reach += " (long %d ft, disadvantage)" % (attack.long_squares() * 5)
	var text: String = "%s (action)\n%+d to hit, %dd%d%+d %s\n%s" % [attack.display_name,
		attack.to_hit, attack.dice_count, attack.die_size, attack.damage_bonus,
		attack.damage_type, reach]
	if unit.has("weapon_mastery") and MASTERY_TEXT.has(attack.mastery):
		text += "\n" + MASTERY_TEXT[attack.mastery]
	if unit.attacks_per_action > 1:
		text += "\nExtra Attack: %d attacks per action." % unit.attacks_per_action
	return text


static func _mark(available: bool) -> String:
	return "ready" if available else "used"
