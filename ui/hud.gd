class_name Hud
extends CanvasLayer
## HUD: postava na tahu, pořadí iniciativy, tlačítka a tooltip terénu.
## Stav jen čte, tlačítka posílají signály.

signal dash_pressed
signal end_turn_pressed

const HELP: String = "LMB pohyb, F Dash, mezerník konec tahu, Q/E kamera, kolečko zoom"

var _status := Label.new()
var _order := RichTextLabel.new()
var _dash := Button.new()
var _end_turn := Button.new()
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
	_order.offset_left = -200.0
	_order.offset_right = -20.0
	_order.offset_top = 16.0
	add_child(_order)

	var buttons := HBoxContainer.new()
	buttons.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	buttons.offset_left = 20.0
	buttons.offset_top = -56.0
	buttons.offset_bottom = -20.0
	add_child(buttons)
	_dash.text = "Dash (F)"
	_dash.pressed.connect(dash_pressed.emit)
	_end_turn.text = "Konec tahu (mezerník)"
	_end_turn.pressed.connect(end_turn_pressed.emit)
	for button: Button in [_dash, _end_turn]:
		# Bez focusu, aby mezerník nezmáčkl tlačítko podruhé.
		button.focus_mode = Control.FOCUS_NONE
		buttons.add_child(button)
	var help := Label.new()
	help.text = "   " + HELP
	buttons.add_child(help)

	_tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip.visible = false
	_tooltip.add_child(_tooltip_text)
	add_child(_tooltip)


func show_state(state: BattleState) -> void:
	var unit: Unit = state.current_unit()
	_status.text = "Kolo %d, na tahu %s\nPohyb %d ft (Speed %d ft)\nAction: %s   Bonus action: %s   Reaction: %s" % [
		state.round_number, unit.display_name, unit.movement_left * 5, unit.speed * 5,
		_mark(unit.action_available), _mark(unit.bonus_action_available),
		_mark(unit.reaction_available)]
	_dash.disabled = not unit.action_available
	var lines: PackedStringArray = ["Iniciativa"]
	for unit_id: int in state.turn_order:
		var other: Unit = state.get_unit(unit_id)
		var line: String = "%2d  %s" % [other.initiative, other.display_name]
		if other == unit:
			line = "[color=#e8c15a]> %s[/color]" % line
		lines.append(line)
	_order.text = "\n".join(lines)


## Prázdný text tooltip schová.
func show_tooltip(text: String, at: Vector2) -> void:
	_tooltip.visible = not text.is_empty()
	_tooltip_text.text = text
	_tooltip.position = at + Vector2(18, 18)


static func _mark(available: bool) -> String:
	return "volná" if available else "využitá"
