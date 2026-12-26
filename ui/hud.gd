class_name Hud
extends CanvasLayer
## HUD: postava na tahu, pořadí iniciativy, log, tlačítka a tooltip.
## Stav jen čte, tlačítka posílají signály. Texty ve hře jsou anglicky.

signal dash_pressed
signal dodge_pressed
signal stand_up_pressed
signal end_turn_pressed
signal attack_selected(index: int)
signal restart_pressed
signal disengage_pressed
signal ready_pressed
signal reaction_answered(use_reaction: bool)
signal reaction_mode_cycled(type: Reaction.Type)
signal ability_pressed(ability: String)
signal strike_cycled

const ABILITIES: Dictionary = {
	"second_wind": "Second Wind (B)",
	"action_surge": "Action Surge (X)",
	"steady_aim": "Steady Aim (Z)",
	"bonus_dash": "Bonus Dash (Shift+F)",
	"bonus_disengage": "Bonus Disengage (Shift+V)",
}

const HELP: String = "LMB move / attack, Q/E or middle drag to rotate, mouse wheel zoom"
const PANEL_WIDTH: float = 320.0

var _status := Label.new()
var _order := RichTextLabel.new()
var _log_panel := PanelContainer.new()
var _log := RichTextLabel.new()
var _logged: int = 0
var _attacks := HBoxContainer.new()
var _buttons := HBoxContainer.new()
var _mode_row := HBoxContainer.new()
var _dash := Button.new()
var _dodge := Button.new()
var _stand_up := Button.new()
var _end_turn := Button.new()
var _restart := Button.new()
var _disengage := Button.new()
var _ready_action := Button.new()
var _modes: Array[Button] = [Button.new(), Button.new(), Button.new()]
var _abilities := HBoxContainer.new()
var _ability_buttons: Dictionary = {}
var _strike := Button.new()
var _prompt := PanelContainer.new()
var _prompt_label := Label.new()
var _tooltip := PanelContainer.new()
var _tooltip_text := Label.new()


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
	var help := Label.new()
	help.text = HELP
	bottom.add_child(help)
	bottom.add_child(_abilities)
	for ability: String in ABILITIES:
		var button := Button.new()
		button.text = ABILITIES[ability]
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(ability_pressed.emit.bind(ability))
		_ability_buttons[ability] = button
		_abilities.add_child(button)
	_setup(_strike, "", strike_cycled)
	bottom.add_child(_buttons)
	_buttons.add_child(_attacks)
	_setup(_dash, "Dash (F)", dash_pressed)
	_setup(_dodge, "Dodge (G)", dodge_pressed)
	_setup(_disengage, "Disengage (V)", disengage_pressed)
	_setup(_ready_action, "Ready (C)", ready_pressed)
	_setup(_stand_up, "Stand up (T)", stand_up_pressed)
	_setup(_end_turn, "End turn (Space)", end_turn_pressed)
	_setup(_restart, "New battle (R)", restart_pressed)
	for button: Button in [_dash, _dodge, _disengage, _ready_action, _stand_up, _end_turn, _restart]:
		_buttons.add_child(button)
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
	_log_panel.offset_top = 260.0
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

	_tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip.visible = false
	_tooltip.add_child(_tooltip_text)
	add_child(_tooltip)


func show_state(state: BattleState, attack_index: int) -> void:
	var unit: Unit = state.current_unit()
	var active: bool = state.check_actor(unit.id).is_empty()
	_status.text = "Round %d, turn: %s\nHP %d/%d   AC %d\nMovement %d ft (Speed %d ft)\nAction: %s\nBonus action: %s\nReaction: %s" % [
		state.round_number, unit.display_name, unit.hp, unit.max_hp, unit.ac,
		unit.movement_left * 5, unit.current_speed() * 5, _mark(unit.action_available),
		_mark(unit.bonus_action_available), _mark(unit.reaction_available)]
	_status.text += _resources(unit)
	var winner: int = state.winner()
	if winner >= 0:
		_status.text = "VICTORY" if winner == 0 else "DEFEAT"

	for child: Node in _attacks.get_children():
		_attacks.remove_child(child)
		child.queue_free()
	for i: int in unit.attacks.size():
		var button := Button.new()
		button.text = "%d: %s" % [i + 1, unit.attacks[i].display_name]
		button.toggle_mode = true
		button.button_pressed = i == attack_index
		button.disabled = not active or not unit.can_attack()
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(attack_selected.emit.bind(i))
		_attacks.add_child(button)

	_dash.disabled = not active or not unit.action_available
	_dodge.disabled = _dash.disabled
	_disengage.disabled = _dash.disabled
	_ready_action.disabled = _dash.disabled or not unit.reaction_available
	for type: int in _modes.size():
		_modes[type].text = "%s: %s" % [Reaction.TYPE_NAMES[type],
			Reaction.MODE_NAMES[unit.reaction_modes[type]]]
		_modes[type].disabled = state.is_paused()
	_modes[Reaction.Type.UNCANNY_DODGE].visible = unit.has("uncanny_dodge")
	_strike.visible = unit.has("cunning_strike")
	_strike.text = "Cunning Strike: " + Unit.CUNNING_STRIKE_NAMES[unit.cunning_strike]
	_strike.disabled = state.is_paused()
	_show_abilities(unit, active)
	_stand_up.visible = active and unit.prone
	_end_turn.disabled = winner >= 0 or state.is_paused()
	_restart.visible = winner >= 0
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
		var health: String = "%d/%d" % [other.hp, other.max_hp]
		if other.dead:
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


## Je kurzor nad HUD? Pak se pod ním neukazuje nic z mapy.
func is_over_ui(at: Vector2) -> bool:
	for control: Control in [_log_panel, _abilities, _buttons, _mode_row, _prompt]:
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


## Prázdný text dotaz schová.
func show_prompt(text: String) -> void:
	_prompt.visible = not text.is_empty()
	_prompt_label.text = text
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


func _setup(button: Button, text: String, pressed_signal: Signal) -> void:
	button.text = text
	# Bez focusu, aby mezerník nezmáčkl tlačítko podruhé.
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(pressed_signal.emit)


static func _mark(available: bool) -> String:
	return "ready" if available else "used"
