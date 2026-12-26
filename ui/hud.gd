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

const HELP: String = "LMB move / attack, Q/E rotate camera, mouse wheel zoom"
const LOG_LINES: int = 6

var _status := Label.new()
var _order := RichTextLabel.new()
var _log := Label.new()
var _attacks := HBoxContainer.new()
var _dash := Button.new()
var _dodge := Button.new()
var _stand_up := Button.new()
var _end_turn := Button.new()
var _restart := Button.new()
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
	bottom.add_child(_log)
	var help := Label.new()
	help.text = HELP
	bottom.add_child(help)
	var buttons := HBoxContainer.new()
	bottom.add_child(buttons)
	buttons.add_child(_attacks)
	_setup(_dash, "Dash (F)", dash_pressed)
	_setup(_dodge, "Dodge (G)", dodge_pressed)
	_setup(_stand_up, "Stand up (T)", stand_up_pressed)
	_setup(_end_turn, "End turn (Space)", end_turn_pressed)
	_setup(_restart, "New battle (R)", restart_pressed)
	for button: Button in [_dash, _dodge, _stand_up, _end_turn, _restart]:
		buttons.add_child(button)

	_tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip.visible = false
	_tooltip.add_child(_tooltip_text)
	add_child(_tooltip)


func show_state(state: BattleState, attack_index: int) -> void:
	var unit: Unit = state.current_unit()
	var active: bool = state.check_actor(unit.id).is_empty()
	_status.text = "Round %d, turn: %s\nHP %d/%d   AC %d\nMovement %d ft (Speed %d ft)\nAction: %s   Bonus action: %s   Reaction: %s" % [
		state.round_number, unit.display_name, unit.hp, unit.max_hp, unit.ac,
		unit.movement_left * 5, unit.speed * 5, _mark(unit.action_available),
		_mark(unit.bonus_action_available), _mark(unit.reaction_available)]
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
		button.disabled = not active or not unit.action_available
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(attack_selected.emit.bind(i))
		_attacks.add_child(button)

	_dash.disabled = not active or not unit.action_available
	_dodge.disabled = _dash.disabled
	_stand_up.visible = active and unit.prone
	_end_turn.disabled = winner >= 0
	_restart.visible = winner >= 0
	_log.text = "\n".join(state.log.slice(maxi(state.log.size() - LOG_LINES, 0)))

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


## Prázdný text tooltip schová.
func show_tooltip(text: String, at: Vector2) -> void:
	_tooltip.visible = not text.is_empty()
	if not _tooltip.visible:
		return
	_tooltip_text.text = text
	_tooltip.reset_size()
	var limit: Vector2 = get_viewport().get_visible_rect().size - _tooltip.size
	_tooltip.position = (at + Vector2(18, 18)).min(limit)


func _setup(button: Button, text: String, pressed_signal: Signal) -> void:
	button.text = text
	# Bez focusu, aby mezerník nezmáčkl tlačítko podruhé.
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(pressed_signal.emit)


static func _mark(available: bool) -> String:
	return "ready" if available else "used"
