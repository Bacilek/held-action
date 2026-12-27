extends Node3D
## Zobrazuje BattleState a posílá do něj příkazy. Pravidla jsou v core/.
## `-- --capture <soubor.png>` uloží snímek a skončí.

const STEP_SECONDS: float = 0.17
## Pauza před každým krokem AI, ať jde sledovat, co dělá.
const AI_DELAY: float = 0.6
## Rychlost letu střel.
const FLIGHT_PER_CELL: float = 0.08
## Výška, ve které letí střely.
const CHEST := Vector3(0, 0.8, 0)
const FADE_PER_SECOND: float = 5.0
const MISSION: MissionData = preload("res://data/missions/mission_01.tres")
const EXIT_COLOR := Color("#5fd68a")
const CAPTIVE_COLOR := Color("#e8c15a")
const NOTICE_COLOR := Color("#ff5a3c")
## Posun kamery klávesami v polích za sekundu.
const PAN_SPEED: float = 9.0
const WALL_COLOR := Color(0.5, 0.47, 0.56)
const NORMAL_COLOR := Color("#8fd47a")
const DISADVANTAGE_COLOR := Color("#f0922e")
const BLOCKED_COLOR := Color("#e0413f")
const READY_COLOR := Color("#b47bea")
const TEAM_COLORS: Array[Color] = UnitView.TEAM_COLORS

var _state: BattleState
var _unit_nodes: Dictionary = {}
var _paths: Dictionary = {}
var _busy: bool = false
var _hud: Hud
var _attack_index: int = 0
## Spell, pro který se vybírá cíl, -1 = žádný.
var _spell_index: int = -1
## Nepřátele hraje AI. `-- --manual` je nechá hráči (zkoušení pravidel).
var _ai_enabled: bool = not OS.get_cmdline_user_args().has("--manual")
var _ai_waiting: bool = false
## Jak dlouho ještě dobíhá poslední útok; AI na to počká.
var _impact_left: float = 0.0
## Už vybrané cíle šipek Magic Missile.
var _picked: Array[Vector2i] = []
## Zdi, které jdou zprůhlednit: [MeshInstance3D, AABB].
var _walls: Array[Array] = []
var _cursor: MeshInstance3D
var _aim: Node3D
var _aim_key: Array = []
## Vybírá se oblast pro Ready.
var _choosing_area: bool = false
var _area_preview: Node3D
var _moving: Unit
## Pole, na kterém figurka při animaci pohybu právě stojí.
var _shown_cell: Vector2i
var _fog: FogView
## Figurka vykloněná kvůli míření.
var _aim_leaner: UnitView
## Pole cesty, která ještě nebyla odanimovaná.
var _path_left: Array[Vector2i] = []
var _zoom_before_focus: float = 0.0
var _pivot_before_focus: Vector3
## Zadání mise je otevřené, hra čeká.
var _briefing_open: bool = false
## Značky nad zajatci (vidět i v mlze).
var _captive_signs: Dictionary = {}
## Kdy se R stisklo poprvé (restart uprostřed mise potvrzuje druhé).
var _restart_armed_until: int = 0
## Tah, na který už kamera najela.
var _camera_turn: int = -1
## Nepřátelé, které už hrdinové aspoň jednou viděli.
var _met: Dictionary = {}
## Kdo už o hrdinech ví (kvůli vykřičníku).
var _alerted: Dictionary = {}

var _camera_pivot: Node3D
var _camera: Camera3D
var _highlights: Node3D


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var capturing: bool = args.size() >= 2 and args[0] == "--capture"
	# Snímky mají pevný seed, hra pokaždé jiný.
	var rng_seed: int = 1 if capturing else int(Time.get_unix_time_from_system())
	print("Seed boje: %d" % rng_seed)
	# `-- --test-room` spustí starou zkušební místnost.
	_state = TestMap.create(rng_seed) if args.has("--test-room") \
		else MissionLoader.create(MISSION, rng_seed)
	_build_environment()
	_build_map()
	for unit: Unit in _state.units.values():
		_unit_nodes[unit.id] = _build_unit(unit)
	_highlights = Node3D.new()
	add_child(_highlights)
	for source: LightSource in _state.grid.lights:
		var light := LightView.new()
		light.position = _to_world(source.cell)
		add_child(light)
		light.setup(source, _state.grid.is_low(source.cell))
	_fog = FogView.new()
	add_child(_fog)
	_hud = Hud.new()
	_hud.dash_pressed.connect(_dash)
	_hud.dodge_pressed.connect(_dodge)
	_hud.stand_up_pressed.connect(_stand_up)
	_hud.free_pressed.connect(_free_nearby)
	_hud.briefing_closed.connect(_close_briefing)
	_hud.attack_selected.connect(_select_attack)
	_hud.restart_pressed.connect(_restart)
	_hud.disengage_pressed.connect(_disengage)
	_hud.ready_pressed.connect(_toggle_ready)
	_hud.reaction_answered.connect(_answer)
	_hud.reaction_mode_cycled.connect(_cycle_mode)
	_hud.ability_pressed.connect(_use_ability)
	_hud.strike_cycled.connect(_cycle_strike)
	_hud.spell_selected.connect(_select_spell)
	_hud.end_turn_pressed.connect(_end_turn)
	add_child(_hud)
	_state.apply(StartBattleCommand.new())
	_briefing_open = _state.mission != null
	_cursor = _add_box(self, Vector3.ZERO, Vector3(0.96, 0.03, 0.96), Color(1, 1, 1, 0.25))
	_aim = Node3D.new()
	add_child(_aim)
	_area_preview = Node3D.new()
	add_child(_area_preview)
	_refresh()
	if _state.mission != null:
		_build_exit()
		_hud.show_briefing("%s\n\n%s\n\nGuards who haven't noticed you don't act. They spot you within %d ft (in darkness only with darkvision). Red squares show where the guards you can see would spot you. Some guards see in the dark.\nAttacking them or damaging them raises the alarm." % [MISSION.title,
			MISSION.briefing, BattleState.NOTICE_SQUARES * 5])
	if capturing:
		_capture(args[1])


func _process(delta: float) -> void:
	_impact_left = maxf(_impact_left - delta, 0.0)
	_pan(delta)
	_point_to_captives()
	var mouse: Vector2 = get_viewport().get_mouse_position()
	var on_map: bool = not _hud.is_over_ui(mouse)
	var cell: Vector2i = _hovered_cell(mouse) if on_map else Vector2i(-1, -1)
	_fade_walls(mouse, on_map, delta)
	# V tahu AI čáru míření kreslí AI, ne myš.
	if not _ai_turn():
		_update_aim(cell if not _choosing_area else Vector2i(-1, -1))
	_update_area_preview(cell)
	_cursor.visible = _state.grid.is_inside(cell) and not _state.grid.is_blocked(cell)
	_cursor.position = _to_world(cell) + Vector3(0, 0.03, 0)
	_hud.show_tooltip(_tooltip_for(cell) if on_map else "", mouse)


func _unhandled_input(event: InputEvent) -> void:
	if _briefing_open:
		var confirm := event as InputEventKey
		if confirm != null and confirm.pressed \
				and confirm.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_ESCAPE]:
			_close_briefing()
		return
	var click := event as InputEventMouseButton
	if click != null and click.pressed:
		match click.button_index:
			MOUSE_BUTTON_LEFT:
				_click(_hovered_cell(click.position))
			MOUSE_BUTTON_RIGHT:
				_cancel_area()
				_cancel_spell()
			MOUSE_BUTTON_WHEEL_UP:
				_camera.size = maxf(6.0, _camera.size - 1.0)
			MOUSE_BUTTON_WHEEL_DOWN:
				_camera.size = minf(22.0, _camera.size + 1.0)
		return
	var motion := event as InputEventMouseMotion
	if motion != null and motion.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
		_camera_pivot.rotation_degrees.y -= motion.relative.x * 0.4
		return
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo:
		match key.keycode:
			KEY_Q:
				_camera_pivot.rotation_degrees.y -= 90.0
			KEY_E:
				_camera_pivot.rotation_degrees.y += 90.0
			KEY_V:
				if key.shift_pressed:
					_use_ability("bonus_disengage")
				else:
					_disengage()
			KEY_B:
				_class_key("second_wind", 2)
			KEY_X:
				_class_key("action_surge", 1)
			KEY_Z:
				_class_key("steady_aim", 0)
			KEY_C:
				_toggle_ready()
			KEY_Y:
				_answer(true)
			KEY_N:
				_answer(false)
			KEY_H:
				_select_spell(3)
			KEY_J:
				_select_spell(4)
			KEY_ESCAPE:
				_cancel_area()
				_cancel_spell()
			KEY_F:
				if key.shift_pressed:
					_use_ability("bonus_dash")
				else:
					_dash()
			KEY_G:
				_dodge()
			KEY_T:
				_stand_up()
			KEY_U:
				_free_nearby()
			KEY_TAB:
				_centre_camera()
			KEY_R:
				_restart()
			KEY_1:
				_select_attack(0)
			KEY_2:
				_select_attack(1)
			KEY_3:
				_select_attack(2)
			KEY_SPACE:
				_end_turn()


func _click(cell: Vector2i) -> void:
	if _busy or _ai_turn():
		return
	var unit: Unit = _state.current_unit()
	var target: Unit = _known_unit(cell)
	if _spell_index >= 0:
		_pick_spell_target(cell)
	elif _choosing_area:
		if _state.apply(ReadyCommand.new(unit.id, _attack_index, cell)).is_empty():
			_choosing_area = false
			_refresh()
	elif target != null and target.captive:
		_try_free(target)
	elif target != null and target.team != unit.team:
		_do(AttackCommand.new(unit.id, target.id, _attack_index))
	elif _paths.has(cell):
		_move(unit, _paths[cell])


func _move(unit: Unit, path: Array[Vector2i]) -> void:
	var start: Vector2i = unit.cell
	var error: String = _state.apply(MoveCommand.new(unit.id, path))
	if not error.is_empty():
		push_warning(error)
		return
	_moving = unit
	_path_left = path.duplicate()
	_shown_cell = start
	_animate_move()


## Odanimuje pole, která postava v pravidlech opravdu prošla (reakce pohyb přeruší).
func _animate_move() -> void:
	_busy = true
	_clear_highlights()
	for node: Node3D in _unit_nodes.values():
		(node as UnitView).odds.visible = false
	var reached: int = _path_left.find(_moving.cell)
	if reached >= 0:
		var walker := _unit_nodes[_moving.id] as UnitView
		var cells: Array[Vector2i] = _path_left.slice(0, reached + 1)
		_path_left = _path_left.slice(reached + 1)
		walker.walk(true)
		# Po polích: opportunity attack přijde před opuštěním pole, Ready po vstupu.
		for i: int in cells.size():
			await _play_reactions_at(walker)
			if walker.is_down():
				break
			var to: Vector3 = _to_world(cells[i])
			var from: Vector3 = _to_world(_shown_cell)
			walker.face(to + (to - from))
			var tween: Tween = create_tween()
			var step: PropertyTweener = tween.tween_property(walker, "position", to, STEP_SECONDS)
			if i == 0 and cells.size() > 1:
				step.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			elif i == cells.size() - 1:
				step.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			await tween.finished
			_shown_cell = cells[i]
			_update_fog()
		walker.walk(false)
		await _play_reactions_at(walker)
	var node: Node3D = _unit_nodes[_moving.id]
	if not _state.is_paused() and not node.position.is_equal_approx(_to_world(_moving.cell)):
		var back: Tween = create_tween()
		back.tween_property(node, "position", _to_world(_moving.cell), STEP_SECONDS)
		await back.finished
	_busy = false
	if not _state.is_paused():
		_moving = null
	_refresh()


func _answer(use_reaction: bool) -> void:
	if _busy or not _state.apply(ResolveReactionCommand.new(use_reaction)).is_empty():
		return
	_hud.show_prompt("")
	if _moving != null:
		_animate_move()
	else:
		_refresh()


func _disengage() -> void:
	_do(DisengageCommand.new(_state.current_unit().id))


func _toggle_ready() -> void:
	if _busy or _ai_turn():
		return
	var unit: Unit = _state.current_unit()
	_choosing_area = not _choosing_area and unit.action_available \
		and unit.reaction_available and _state.check_actor(unit.id).is_empty()
	_refresh()


func _cancel_area() -> void:
	if _choosing_area:
		_choosing_area = false
		_refresh()


func _cycle_mode(type: Reaction.Type) -> void:
	var unit: Unit = _state.current_unit()
	var mode: int = (unit.reaction_modes[type] + 1) % Reaction.MODE_NAMES.size()
	_do(SetReactionModeCommand.new(unit.id, type, mode as Reaction.Mode))


func _update_area_preview(centre: Vector2i) -> void:
	for child: Node in _area_preview.get_children():
		child.queue_free()
	if _spell_index >= 0:
		_preview_explosion(centre)
		return
	if not _choosing_area or not _state.grid.is_inside(centre):
		return
	var unit: Unit = _state.current_unit()
	for cell: Vector2i in _state.area_cells(unit, unit.attacks[_attack_index], centre):
		_add_box(_area_preview, _to_world(cell) + Vector3(0, 0.05, 0), Vector3(0.9, 0.02, 0.9),
			Color(READY_COLOR, 0.6))


func _use_ability(ability: String) -> void:
	var id: int = _state.current_unit().id
	match ability:
		"second_wind":
			_do(SecondWindCommand.new(id))
		"action_surge":
			_do(ActionSurgeCommand.new(id))
		"steady_aim":
			_do(SteadyAimCommand.new(id))
		"bonus_dash":
			_do(DashCommand.new(id, true))
		"bonus_disengage":
			_do(DisengageCommand.new(id, true))


func _cycle_strike() -> void:
	var unit: Unit = _state.current_unit()
	var next: int = (unit.cunning_strike + 1) % Unit.CUNNING_STRIKE_NAMES.size()
	_do(SetCunningStrikeCommand.new(unit.id, next as Unit.CunningStrike))


## Klávesy Z, X, B: u sesilatele spell, jinak schopnost class.
func _class_key(ability: String, spell_index: int) -> void:
	if _state.current_unit().spells.is_empty():
		_use_ability(ability)
	else:
		_select_spell(spell_index)


func _select_spell(index: int) -> void:
	if _busy or _ai_turn():
		return
	var unit: Unit = _state.current_unit()
	if index >= unit.spells.size() or index == _spell_index \
			or not SpellRules.check_cast(_state, unit, unit.spells[index]).is_empty():
		_spell_index = -1
	else:
		_spell_index = index
		_choosing_area = false
	_picked.clear()
	# Aura je kolem sesilatele, cíl se nevybírá.
	if _spell_index >= 0 and unit.spells[_spell_index].kind == SpellData.Kind.GUARDIANS:
		_spell_index = -1
		_do(CastSpellCommand.new(unit.id, index, [unit.cell]))
		return
	_refresh()


func _cancel_spell() -> void:
	if _spell_index >= 0:
		_spell_index = -1
		_picked.clear()
		_refresh()


func _pick_spell_target(cell: Vector2i) -> void:
	var unit: Unit = _state.current_unit()
	var spell: SpellData = unit.spells[_spell_index]
	if not SpellRules.check_target(_state, unit, spell, cell).is_empty() \
			or (_state.unit_at(cell) != null and _known_unit(cell) == null):
		return
	if spell.kind == SpellData.Kind.BLESS:
		# Druhé kliknutí na vybraného spojence sešle hned.
		if not _picked.has(cell):
			_picked.append(cell)
			var allies: int = 0
			for other: Unit in _state.units.values():
				if SpellRules.check_target(_state, unit, spell, other.cell).is_empty() \
						and not other.dead:
					allies += 1
			if _picked.size() < mini(spell.darts, allies):
				_refresh()
				return
	else:
		_picked.append(cell)
		if spell.kind == SpellData.Kind.DARTS and _picked.size() < spell.darts:
			_refresh()
			return
	var command := CastSpellCommand.new(unit.id, _spell_index, _picked.duplicate())
	_spell_index = -1
	_picked.clear()
	_do(command)


func _preview_explosion(centre: Vector2i) -> void:
	var unit: Unit = _state.current_unit()
	var spell: SpellData = unit.spells[_spell_index]
	if spell.kind != SpellData.Kind.AREA_SAVE \
			or not SpellRules.check_target(_state, unit, spell, centre).is_empty():
		return
	var radius: int = spell.radius_squares()
	for y: int in range(centre.y - radius, centre.y + radius + 1):
		for x: int in range(centre.x - radius, centre.x + radius + 1):
			var cell := Vector2i(x, y)
			if _state.grid.is_inside(cell) and not _state.grid.is_wall(cell) \
					and LineOfSight.check(_state.grid, centre, cell, false).cover != LineOfSight.Cover.TOTAL:
				_add_box(_area_preview, _to_world(cell) + Vector3(0, 0.05, 0),
					Vector3(0.9, 0.02, 0.9), Color(BLOCKED_COLOR, 0.55))


## Při dotazu na reakci najede kamera na spouštěč, pak se vrátí.
func _focus_camera() -> void:
	var reaction: Reaction = _state.pending_reaction()
	var tween: Tween
	if reaction != null:
		if _zoom_before_focus == 0.0:
			_zoom_before_focus = _camera.size
			_pivot_before_focus = _camera_pivot.position
		tween = create_tween().set_parallel()
		tween.tween_property(_camera_pivot, "position",
			_to_world(_state.get_unit(reaction.target_id).cell), 0.3)
		tween.tween_property(_camera, "size", 9.0, 0.3)
		return
	if _zoom_before_focus != 0.0:
		tween = create_tween().set_parallel()
		tween.tween_property(_camera_pivot, "position", _pivot_before_focus, 0.3)
		tween.tween_property(_camera, "size", _zoom_before_focus, 0.3)
		_zoom_before_focus = 0.0
		return
	# Větší mapa: na začátku tahu kamera přejede na postavu, pokud ji hráč vidí.
	var unit: Unit = _state.current_unit()
	var turn: int = _state.round_number * 1000 + _state.turn_index
	if _state.mission == null or turn == _camera_turn or _known_unit(unit.cell) != unit:
		return
	if _camera_turn < 0:
		_camera_pivot.position = _to_world(unit.cell)
	else:
		_centre_on(unit)
	_camera_turn = turn


func _centre_on(unit: Unit) -> void:
	create_tween().tween_property(_camera_pivot, "position", _to_world(unit.cell), 0.35) \
		.set_trans(Tween.TRANS_SINE)


## Klávesa Tab: kamera zpět na postavu na tahu.
func _centre_camera() -> void:
	var unit: Unit = _state.current_unit()
	if _known_unit(unit.cell) == unit:
		_centre_on(unit)


func _prompt_text() -> String:
	var reaction: Reaction = _state.pending_reaction()
	if reaction == null:
		return ""
	var reactor: Unit = _state.get_unit(reaction.reactor_id)
	var target: Unit = _state.get_unit(reaction.target_id)
	if reaction.type == Reaction.Type.SHIELD:
		return "%s hits %s for %d damage.\nCast Shield? The attack would miss." % [
			target.display_name, reactor.display_name, reaction.damage]
	if reaction.type == Reaction.Type.UNCANNY_DODGE:
		return "%s hits %s for %d damage.\nUse Uncanny Dodge to halve it?" % [
			target.display_name, reactor.display_name, reaction.damage]
	var attack: AttackData = reactor.attacks[reaction.attack_index]
	var preview: AttackRules.Preview = AttackRules.preview(_state, reactor, target, attack)
	return "%s: %s on %s with %s\n%d%% to hit. Use your reaction?" % [
		reactor.display_name, Reaction.TYPE_NAMES[reaction.type].to_lower(), target.display_name,
		attack.display_name, roundi(preview.hit_chance * 100.0)]


func _free_nearby() -> void:
	var unit: Unit = _state.current_unit()
	var nearest: Unit = null
	for other: Unit in _state.units.values():
		if other.captive and not other.dead and (nearest == null
				or AttackRules.distance(unit.cell, other.cell)
				< AttackRules.distance(unit.cell, nearest.cell)):
			nearest = other
	if nearest != null:
		_try_free(nearest)


## Osvobodí, nebo nad zajatcem napíše, proč to nejde.
func _try_free(captive: Unit) -> void:
	if _busy or _ai_turn():
		return
	var command := FreeCommand.new(_state.current_unit().id, captive.id)
	var error: String = command.validate(_state)
	if error.is_empty():
		_do(command)
		return
	if error == "Too far away.":
		error = "Too far: stand next to them"
	# Zajatec mimo obraz: hláška nad postavou na tahu.
	var at: Vector3 = _to_world(captive.cell)
	if not get_viewport().get_visible_rect().has_point(_camera.unproject_position(at)):
		at = _to_world(_state.current_unit().cell)
	Effects.float_text(self, at + Vector3(0, 2.0, 0), error,
		Effects.MISS_COLOR, 0.0)


func _close_briefing() -> void:
	_briefing_open = false
	_hud.show_briefing("")
	_refresh()


## Šipky k zajatcům, kteří nejsou v obraze.
func _point_to_captives() -> void:
	var targets: Array = []
	for unit: Unit in _state.units.values():
		if unit.captive and not unit.dead:
			targets.append([_camera.unproject_position(_to_world(unit.cell)), unit.display_name])
	_hud.show_pointers(targets)


func _pan(delta: float) -> void:
	var move := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))
		- float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))
		- float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	if move == Vector2.ZERO:
		return
	var step: Vector3 = Vector3(move.x, 0.0, move.y).normalized() * PAN_SPEED * delta
	_camera_pivot.position += step.rotated(Vector3.UP, _camera_pivot.rotation.y)


func _dash() -> void:
	_do(DashCommand.new(_state.current_unit().id))


func _dodge() -> void:
	_do(DodgeCommand.new(_state.current_unit().id))


func _stand_up() -> void:
	_do(StandUpCommand.new(_state.current_unit().id))


func _end_turn() -> void:
	if not _busy and not _briefing_open and not _ai_turn() and _state.apply(EndTurnCommand.new()).is_empty():
		_attack_index = 0
		_choosing_area = false
		_spell_index = -1
		_picked.clear()
		_refresh()


func _do(command: Command) -> void:
	if not _busy and not _briefing_open and not _ai_turn() and _state.apply(command).is_empty():
		_choosing_area = false
		_refresh()


func _select_attack(index: int) -> void:
	if _busy or _ai_turn():
		return
	if index < _state.current_unit().attacks.size():
		_attack_index = index
		_refresh()


func _restart() -> void:
	if _state.winner() >= 0 or Time.get_ticks_msec() < _restart_armed_until:
		get_tree().reload_current_scene()
		return
	_restart_armed_until = Time.get_ticks_msec() + 3000
	_hud.show_hint("Press R again to restart the mission")


## Postava na poli, o které hráč ví (neviditelné nepřátele neukazuje).
func _known_unit(cell: Vector2i) -> Unit:
	var unit: Unit = _state.unit_at(cell)
	if unit != null and unit.team != TestMap.HERO_TEAM and not _fog.sees(cell):
		return null
	return unit


## Přepočítá mlhu, ztmaví zdi a schová, co hrdinové nevidí.
func _update_fog() -> void:
	_fog.update(_state, TestMap.HERO_TEAM)
	for y: int in _state.grid.size.y:
		for x: int in _state.grid.size.x:
			var cell := Vector2i(x, y)
			if not _state.grid.is_wall(cell):
				_fog.paint(cell, _to_world(cell))
	for wall: Array in _walls:
		var shade: float = [0.6, 0.85, 1.0][_fog.wall_state(wall[2])]
		var material := (wall[0] as MeshInstance3D).get_surface_override_material(0) \
			as StandardMaterial3D
		material.albedo_color = Color(WALL_COLOR.r * shade, WALL_COLOR.g * shade,
			WALL_COLOR.b * shade, material.albedo_color.a)
	for unit: Unit in _state.units.values():
		var cell: Vector2i = _shown_cell if unit == _moving and _busy else unit.cell
		var view := _unit_nodes[unit.id] as UnitView
		view.visible = (unit.team == TestMap.HERO_TEAM and not unit.captive) or _fog.sees(cell) \
			or (unit.dead and _fog.explored(cell))
		if view.visible and unit.team != TestMap.HERO_TEAM:
			_met[unit.id] = true


## Hraje teď postavu počítač?
func _ai_turn() -> bool:
	var unit: Unit = _state.current_unit()
	return _ai_enabled and unit != null and unit.team == TestMap.ENEMY_TEAM and _state.winner() < 0


## Po chvilce udělá další krok AI. Jen ve spuštěné hře, ne když scénu řídí skript.
func _schedule_ai() -> void:
	if _ai_waiting or _busy or _briefing_open or _state.is_paused() or not _ai_turn():
		return
	_ai_waiting = true
	var unit: Unit = _state.current_unit()
	# Kdo o hrdinech neví, nedělá nic a hra na něj nečeká.
	if not unit.aware:
		await get_tree().process_frame
		_ai_waiting = false
		if get_tree().current_scene == self and _state.current_unit() == unit:
			_ai_step(null)
		return
	await get_tree().create_timer(AI_DELAY + _impact_left).timeout
	if get_tree().current_scene != self:
		_ai_waiting = false
		return
	var command: Command = EnemyAI.next_command(_state)
	# Před útokem chvíli ukáže, na koho míří.
	var attack := command as AttackCommand
	if attack != null:
		_attack_index = attack.attack_index
		_update_aim(_state.get_unit(attack.target_id).cell)
		await get_tree().create_timer(AI_DELAY).timeout
		_update_aim(Vector2i(-1, -1))
	_ai_waiting = false
	_ai_step(command)


func _ai_step(command: Command) -> void:
	var move := command as MoveCommand
	if move != null:
		_move(_state.current_unit(), move.path)
		return
	if command == null or not _state.apply(command).is_empty():
		_state.apply(EndTurnCommand.new())
		_attack_index = 0
	_refresh()


## Zvýrazní postavu na tahu, její dosah a překreslí HUD.
func _refresh() -> void:
	_play_events()
	var unit: Unit = _state.current_unit()
	var active: bool = _state.check_actor(unit.id).is_empty() and not _ai_turn()
	_paths = Pathfinder.reachable(_state, unit) if active and _spell_index < 0 else {}
	_clear_highlights()
	_update_fog()
	for other: Unit in _state.units.values():
		_update_unit(other)
		_update_odds(unit, other, active)
		# Odstrčení posune postavu bez animace pohybu.
		if not _busy and other != _moving:
			_unit_nodes[other.id].position = _to_world(other.cell)
		if active and _spell_index < 0 and _known_unit(other.cell) == other \
				and AttackCommand.new(unit.id, other.id, _attack_index).validate(_state).is_empty():
			var preview: AttackRules.Preview = AttackRules.preview(
				_state, unit, other, unit.attacks[_attack_index])
			_add_box(_highlights, _to_world(other.cell) + Vector3(0, 0.02, 0),
				Vector3(0.95, 0.02, 0.95),
				Color(DISADVANTAGE_COLOR if preview.mode < 0 else BLOCKED_COLOR, 0.8))
	for caster: Unit in _state.units.values():
		if caster.concentration == "spirit_guardians" and _known_unit(caster.cell) == caster:
			_show_aura(caster)
	for cell: Vector2i in _paths:
		var noticed: bool = not _noticed_by(_paths[cell]).is_empty()
		_add_box(_highlights, _to_world(cell) + Vector3(0, 0.01, 0), Vector3(0.82, 0.02, 0.82),
			Color(NOTICE_COLOR, 0.5) if noticed else Color(TEAM_COLORS[unit.team], 0.3))
	if _known_unit(unit.cell) == unit:
		_add_box(_highlights, _to_world(unit.cell) + Vector3(0, 0.01, 0),
			Vector3(0.95, 0.02, 0.95), Color("#e8c15a"))
	if active and _spell_index < 0:
		_show_range(unit)
	for other: Unit in _state.units.values():
		if other.ready_attack >= 0 and not other.is_down() and _known_unit(other.cell) == other:
			for cell: Vector2i in _state.area_cells(
					other, other.attacks[other.ready_attack], other.ready_centre):
				_add_box(_highlights, _to_world(cell) + Vector3(0, 0.03, 0),
					Vector3(0.9, 0.02, 0.9), Color(READY_COLOR, 0.35))
	if _spell_index >= 0:
		_show_spell_targets(unit, unit.spells[_spell_index])
	_hud.show_state(_state, _attack_index, _spell_index, _ai_turn(), _unknown())
	_show_mission()
	_hud.show_hint(_spell_hint())
	_hud.show_prompt(_prompt_text())
	_focus_camera()
	_schedule_ai()


func _unknown() -> Array[int]:
	var result: Array[int] = []
	for unit: Unit in _state.units.values():
		if _state.mission != null and unit.team != TestMap.HERO_TEAM and not _met.has(unit.id):
			result.append(unit.id)
	return result


## Cíl mise, značky, vykřičníky nad zalarmovanými a konec mise.
func _show_mission() -> void:
	if _state.mission == null:
		return
	var lines: PackedStringArray = ["[b]%s[/b]" % MISSION.title]
	var reason: String = "The heroes have fallen."
	var captives_left: bool = false
	for unit: Unit in _state.units.values():
		if unit.hostage:
			if unit.dead:
				lines.append("[color=#e0413f]%s is dead[/color]" % unit.display_name)
				reason = "%s didn't make it." % unit.display_name
			elif unit.captive:
				captives_left = true
				if not _captive_signs.has(unit.id):
					_captive_signs[unit.id] = _add_sign(unit.display_name + "\n(captive)",
						_to_world(unit.cell) + Vector3(0, 2.3, 0), CAPTIVE_COLOR)
				var left: int = unit.captive_deadline - _state.round_number
				var color: String = "#e0413f" if left <= 2 else "#ffffff"
				lines.append("[color=%s]Free %s before the end of round %d[/color]" % [
					color, unit.display_name, unit.captive_deadline])
				_add_box(_highlights, _to_world(unit.cell) + Vector3(0, 0.02, 0),
					Vector3(0.95, 0.02, 0.95), Color(CAPTIVE_COLOR, 0.55))
			else:
				lines.append("[color=#5fd68a]%s is free[/color]" % unit.display_name)
		elif unit.team != TestMap.HERO_TEAM and unit.aware and not _alerted.has(unit.id):
			_alerted[unit.id] = true
			if _known_unit(unit.cell) == unit:
				Effects.float_text(self, _to_world(unit.cell) + Vector3(0, 2.4, 0), "!",
					Effects.DAMAGE_COLOR, 0.0)
	lines.append("Then bring everyone to the exit" if captives_left
		else "[color=#5fd68a]Now get everyone to the exit[/color]")
	var hero: Unit = _state.current_unit()
	if hero.team == TestMap.HERO_TEAM:
		var spotted: bool = _state.units.values().any(func(enemy: Unit) -> bool:
			return enemy.team != hero.team and enemy.aware and not enemy.is_down() \
				and Vision.can_see(_state.grid, enemy, hero.cell))
		lines.append("[color=#f0922e]%s is spotted[/color]" % hero.display_name if spotted
			else "[color=#9a9db0]%s is out of enemy sight[/color]" % hero.display_name)
	for unit_id: int in _captive_signs:
		var captive: Unit = _state.get_unit(unit_id)
		# Když je figurka vidět, má jmenovku sama.
		(_captive_signs[unit_id] as Label3D).visible = captive.captive and not captive.dead \
			and not _fog.sees(captive.cell)
	var winner: int = _state.winner()
	_hud.show_objective("\n".join(lines) if winner < 0 else "")
	if winner == TestMap.HERO_TEAM:
		_hud.show_outcome("MISSION COMPLETE", "The prisoners are safe after %d rounds."
			% _state.round_number, EXIT_COLOR)
	elif winner >= 0:
		_hud.show_outcome("MISSION FAILED", reason, BLOCKED_COLOR)


func _build_exit() -> void:
	for cell: Vector2i in _state.mission.exit_cells:
		_add_box(self, _to_world(cell) + Vector3(0, 0.006, 0), Vector3(0.9, 0.012, 0.9),
			Color(EXIT_COLOR, 0.3))
	var centre := Vector3.ZERO
	for cell: Vector2i in _state.mission.exit_cells:
		centre += _to_world(cell) / _state.mission.exit_cells.size()
	_add_sign("EXIT", centre + Vector3(0, 0.3, 1.0), EXIT_COLOR)


func _add_sign(text: String, at: Vector3, color: Color) -> Label3D:
	var sign_label := Label3D.new()
	sign_label.text = text
	sign_label.font_size = 44
	sign_label.pixel_size = 0.008
	sign_label.outline_size = 12
	sign_label.modulate = color
	sign_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign_label.no_depth_test = true
	sign_label.position = at
	add_child(sign_label)
	return sign_label


## Útoky na jdoucí postavu, které se staly na poli, kde zrovna je.
func _play_reactions_at(walker: UnitView) -> void:
	var i: int = 0
	while i < _state.events.size():
		var event: Dictionary = _state.events[i]
		if event["kind"] != "attack" or event["target"] != _moving.id \
				or event["target_cell"] != _shown_cell:
			i += 1
			continue
		_state.events.remove_at(i)
		walker.walk(false)
		_play_attack(_unit_nodes[event["actor"]], event)
		await get_tree().create_timer(_impact_left + 0.35).timeout
		walker.walk(true)


## Animace útoků a kouzel, které se od posledního překreslení staly. Cíle ukážou
## poškození (i pád) až ve chvíli dopadu.
func _play_events() -> void:
	var events: Array[Dictionary] = _state.events
	for i: int in events.size():
		var event: Dictionary = events[i]
		var actor := _unit_nodes[event["actor"]] as UnitView
		if event["kind"] == "attack":
			_play_attack(actor, event)
			continue
		# Spell s hodem na zásah má vlastní událost útoku.
		if i + 1 < events.size() and events[i + 1]["kind"] == "attack":
			continue
		_play_cast(actor, event)
	events.clear()


func _play_attack(actor: UnitView, event: Dictionary) -> void:
	var unit: Unit = _state.get_unit(event["target"])
	var target := _unit_nodes[unit.id] as UnitView
	# Útočník, kterého hráč nevidí, se ničím neprozradí; vidět je jen dopad.
	var seen: bool = actor.visible
	var from: Vector3 = actor.position + CHEST
	var to: Vector3 = _to_world(event["target_cell"]) + CHEST
	var finisher: bool = event["hit"] and (event["dead"] or event["down"])
	# Útok zpoza rohu: figurka se na chvíli vykloní.
	var offset: Vector3 = _grid_to_world(event["origin"]) + CHEST - from
	offset.y = 0.0
	if offset.length() > 0.1 and seen:
		actor.lean(offset)
		from += offset
		get_tree().create_timer(1.1).timeout.connect(actor.lean.bind(Vector3.ZERO))
	var release: float = actor.attack(to - CHEST, event["ranged"], finisher)
	if seen:
		target.face(actor.position)
	target.hit_from(actor.position)
	var impact: float = release
	var color: Color = Effects.color_of(event["damage_type"])
	if event["ranged"]:
		var flight: float = 0.12 + FLIGHT_PER_CELL * from.distance_to(to)
		var end: Vector3 = to if event["hit"] else to + Vector3(0.35, 0.45, 0.35)
		if seen:
			if color != Effects.ARROW_COLOR:
				Effects.charge(self, from + (to - from).normalized() * 0.4, color, release)
			Effects.projectile(self, from, end, color, release, flight)
		impact = release + flight
		if event["hit"] and color != Effects.ARROW_COLOR:
			Effects.burst(self, to, color, 0.7, impact)
	elif seen:
		Effects.sparks(self, actor.position + Vector3(0, 0.1, 0), Color("#8d8791"), 8,
			release - 0.05)
	if event["hit"]:
		Effects.sparks(self, to, Color("#ffd9a0") if color == Effects.ARROW_COLOR else color,
			24 if finisher else 12, impact)
	var change: int = event["hp_after"] - target.shown_hp()
	var at: Vector3 = _to_world(event["target_cell"]) + Vector3(0, 2.25, 0)
	if change < 0:
		Effects.float_text(self, at, str(change), Effects.DAMAGE_COLOR, impact)
	elif not event["hit"]:
		Effects.float_text(self, at, "miss", Effects.MISS_COLOR, impact)
	target.hold(impact)
	target.sync_hit(unit, event["hp_after"], event["down"] or unit.prone, event["dead"])
	_impact_left = maxf(_impact_left, impact)


func _play_cast(actor: UnitView, event: Dictionary) -> void:
	var centre: Vector3 = _to_world(event["cell"]) + CHEST
	var release: float = actor.cast(centre - CHEST)
	var from: Vector3 = actor.position + CHEST
	var color: Color = Effects.color_of(event["damage_type"])
	Effects.charge(self, from + Vector3(0, 0.55, 0), color, release)
	var impact: float = release
	if event["spell_kind"] == SpellData.Kind.AREA_SAVE:
		impact += 0.4
		Effects.projectile(self, from, centre, color, release, 0.4)
		Effects.burst(self, centre, color, 2.4, impact)
		Effects.sparks(self, centre, color, 60, impact)
	for unit: Unit in _state.units.values():
		var view := _unit_nodes[unit.id] as UnitView
		if unit.hp == view.shown_hp():
			continue
		var at: float = impact
		view.hit_from(centre - CHEST if event["spell_kind"] == SpellData.Kind.AREA_SAVE
			else actor.position)
		if event["spell_kind"] != SpellData.Kind.AREA_SAVE and view != actor:
			var tint: Color = Effects.HEAL_COLOR if unit.hp > view.shown_hp() else color
			var flight: float = 0.12 + FLIGHT_PER_CELL * from.distance_to(view.position)
			Effects.projectile(self, from, view.position + CHEST, tint, release, flight)
			at = release + flight
			Effects.burst(self, view.position + CHEST, tint, 0.6, at)
			Effects.sparks(self, view.position + CHEST, tint, 16, at)
		_show_result(view, unit, at, false)


func _show_result(view: UnitView, unit: Unit, impact: float, missed: bool) -> void:
	var change: int = unit.hp - view.shown_hp()
	var at: Vector3 = view.position + Vector3(0, 2.25, 0)
	if change < 0:
		Effects.float_text(self, at, str(change), Effects.DAMAGE_COLOR, impact)
	elif change > 0:
		Effects.float_text(self, at, "+%d" % change, Effects.HEAL_COLOR, impact)
	elif missed:
		Effects.float_text(self, at, "miss", Effects.MISS_COLOR, impact)
	view.hold(impact)
	_impact_left = maxf(_impact_left, impact)


func _clear_highlights() -> void:
	for child: Node in _highlights.get_children():
		child.queue_free()


## Pole pod kurzorem. Myš míří skrz zdi na podlahu; figurky jsou vysoké, proto mají přednost.
func _hovered_cell(screen: Vector2) -> Vector2i:
	for height: float in [0.8, 0.45]:
		var cell: Vector2i = _cell_under(screen, height)
		if _state.unit_at(cell) != null:
			var centre: Vector3 = _to_world(cell)
			var hit: Vector3 = Plane(Vector3.UP, height).intersects_ray(
				_camera.project_ray_origin(screen), _camera.project_ray_normal(screen))
			if Vector2(hit.x - centre.x, hit.z - centre.z).length() < 0.35:
				return cell
	return _cell_under(screen)


## Zdi, přes které myš míří, postupně zprůhlední.
func _fade_walls(screen: Vector2, on_map: bool, delta: float) -> void:
	var from: Vector3 = _camera.project_ray_origin(screen)
	var direction: Vector3 = _camera.project_ray_normal(screen)
	for wall: Array in _walls:
		var faded: bool = on_map and (wall[1] as AABB).intersects_ray(from, direction) != null
		var material := (wall[0] as MeshInstance3D).get_surface_override_material(0) as StandardMaterial3D
		var alpha: float = move_toward(material.albedo_color.a, 0.22 if faded else 1.0,
			FADE_PER_SECOND * delta)
		material.albedo_color.a = alpha
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if alpha < 1.0 \
			else BaseMaterial3D.TRANSPARENCY_DISABLED


## Čára míření na nepřítele pod kurzorem: kudy střela letí, případně o co se rozbije.
func _update_aim(cell: Vector2i) -> void:
	var unit: Unit = _state.current_unit()
	var target: Unit = _known_unit(cell)
	if _busy or target == null or target.team == unit.team or _known_unit(unit.cell) != unit \
			or not _state.check_actor(unit.id).is_empty():
		target = null
	var key: Array = [] if target == null else [
		unit.id, unit.cell, unit.prone, target.id, target.cell, _attack_index, _state.log.size()]
	if key == _aim_key:
		return
	_aim_key = key
	for child: Node in _aim.get_children():
		child.queue_free()
	if _aim_leaner != null:
		_aim_leaner.lean(Vector3.ZERO)
		_aim_leaner = null
	if target == null:
		return

	var preview: AttackRules.Preview = AttackRules.preview(
		_state, unit, target, unit.attacks[_attack_index])
	var blocked: bool = preview.cover == LineOfSight.Cover.TOTAL
	var color: Color = DISADVANTAGE_COLOR if preview.mode < 0 else NORMAL_COLOR
	if blocked or not preview.in_range:
		color = BLOCKED_COLOR
	var from: Vector3 = _grid_to_world(preview.origin) + Vector3(0, 0.75, 0)
	var to: Vector3 = _grid_to_world(preview.blocked_at if blocked else preview.aim) \
		+ Vector3(0, 0.75, 0)
	# Zpoza rohu: vykloní se sama figurka a čára vede rovně od ní.
	var offset: Vector3 = _grid_to_world(preview.origin) - _to_world(unit.cell)
	if not blocked and offset.length() > 0.1:
		_aim_leaner = _unit_nodes[unit.id] as UnitView
		_aim_leaner.lean(offset)
	var line: MeshInstance3D = _add_box(_aim, (from + to) / 2.0,
		Vector3(0.06, 0.06, from.distance_to(to)), color)
	line.rotation.y = atan2(to.x - from.x, to.z - from.z)
	_on_top(line)
	if blocked:
		# Křížek v místě nárazu.
		for angle: float in [PI / 4.0, -PI / 4.0]:
			var stroke: MeshInstance3D = _add_box(_aim, to, Vector3(0.08, 0.5, 0.08), color)
			stroke.basis = Basis(_camera.global_basis.z, angle)
			_on_top(stroke)


## Kreslí se i přes zdi a figurky.
func _on_top(instance: MeshInstance3D) -> void:
	var material := instance.mesh.surface_get_material(0) as StandardMaterial3D
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.no_depth_test = true


## Tečky dostřelu zvolené střelné zbraně: zelená normal range, oranžová long range.
func _show_range(unit: Unit) -> void:
	var attack: AttackData = unit.attacks[_attack_index]
	if not attack.ranged or not unit.can_attack():
		return
	for y: int in _state.grid.size.y:
		for x: int in _state.grid.size.x:
			var cell := Vector2i(x, y)
			var away: int = AttackRules.distance(unit.cell, cell)
			if away == 0 or _state.grid.is_blocked(cell) \
					or not AttackRules.reaches(_state.grid, unit.cell, cell, attack):
				continue
			_add_box(_highlights, _to_world(cell) + Vector3(0, 0.04, 0), Vector3(0.16, 0.02, 0.16),
				NORMAL_COLOR if away <= attack.normal_squares() else DISADVANTAGE_COLOR)


func _tooltip_for(cell: Vector2i) -> String:
	if _state.grid.is_wall(cell):
		return "Wall\nImpassable"
	if _spell_index >= 0:
		return _spell_tooltip(cell)
	if _choosing_area:
		return "Ready: watch this area\nClick to confirm, right click to cancel"
	if _state.grid.is_low(cell):
		return "Low obstacle\nImpassable, gives half cover"
	var lines: PackedStringArray = []
	if not _state.grid.is_inside(cell):
		return ""
	if not (_fog.wall_state(cell) > 0 if _state.grid.is_wall(cell) else _fog.explored(cell)):
		return "Unexplored"
	var target: Unit = _known_unit(cell)
	if target != null:
		lines.append("%s   HP %d/%d   AC %d" % [
			target.display_name, target.hp, target.max_hp, target.ac])
		var states: PackedStringArray = _conditions(target)
		if not states.is_empty():
			lines.append(", ".join(states))
		var unit: Unit = _state.current_unit()
		if target.team != unit.team and _state.winner() < 0 and not unit.is_down() \
				and not _ai_turn():
			lines.append(_attack_text(unit, target))
	if _paths.has(cell):
		lines.append_array(_move_warnings(_paths[cell]))
	if target != null and target.captive:
		lines.append("Captive: free with an action from an adjacent square\nDies after round %d"
			% target.captive_deadline)
	if _state.mission != null and cell in _state.mission.exit_cells:
		lines.append("Exit")
	if _state.grid.is_difficult(cell):
		lines.append("Difficult Terrain\nEntering costs 10 ft instead of 5 ft")
	if _state.grid.is_inside(cell):
		lines.append(Vision.NAMES[Vision.light_at(_state.grid, cell)])
	return "\n".join(lines)


## Viditelní nezalarmovaní, kteří si postavy cestou všimnou.
func _noticed_by(path: Array[Vector2i]) -> Array[Unit]:
	var result: Array[Unit] = []
	var unit: Unit = _state.current_unit()
	for cell: Vector2i in path:
		for enemy: Unit in _state.noticers(unit, cell):
			if _known_unit(enemy.cell) == enemy and not result.has(enemy):
				result.append(enemy)
	return result


## Co cestou hrozí: opportunity attacky a oblasti hlídané přes Ready.
func _move_warnings(path: Array[Vector2i]) -> PackedStringArray:
	var unit: Unit = _state.current_unit()
	var warnings: PackedStringArray = []
	for enemy: Unit in _noticed_by(path):
		warnings.append("You will be noticed by " + enemy.display_name)
	var from: Vector2i = unit.cell
	var free: int = unit.free_movement
	for cell: Vector2i in path:
		var cost: int = _state.enter_cost(unit, cell)
		var threats: Array[Unit] = []
		if free < cost:
			threats = _state.opportunity_threats(unit, from, cell)
		free = maxi(free - cost, 0)
		for threat: Unit in threats:
			if _known_unit(threat.cell) == null \
					or threat.reaction_modes[Reaction.Type.OPPORTUNITY] == Reaction.Mode.NEVER:
				continue
			var text: String = "Provokes opportunity attack: " + threat.display_name
			if text not in warnings:
				warnings.append(text)
		for other: Unit in _state.units.values():
			if other.team != unit.team and not other.is_down() and other.reaction_available \
					and _known_unit(other.cell) == other \
					and other.reaction_modes[Reaction.Type.READY] != Reaction.Mode.NEVER \
					and _state.watches(other, cell) and not _state.watches(other, from):
				var text: String = "Triggers readied attack: " + other.display_name
				if text not in warnings:
					warnings.append(text)
		from = cell
	return warnings


func _attack_text(unit: Unit, target: Unit) -> String:
	var attack: AttackData = unit.attacks[_attack_index]
	var preview: AttackRules.Preview = AttackRules.preview(_state, unit, target, attack)
	if preview.cover == LineOfSight.Cover.TOTAL:
		return "%s: total cover, can't be targeted" % attack.display_name
	if not preview.in_range:
		return "%s: out of range" % attack.display_name
	var text: String = "%s: %d%% to hit (d20%+d vs AC %d)\nDamage %dd%d%+d %s" % [
		attack.display_name, roundi(preview.hit_chance * 100.0), attack.to_hit,
		preview.target_ac, attack.dice_count, attack.die_size, attack.damage_bonus,
		attack.damage_type]
	if attack.extra_dice_count > 0:
		text += " + %dd%d %s" % [
			attack.extra_dice_count, attack.extra_die_size, attack.extra_damage_type]
	if preview.cover != LineOfSight.Cover.NONE:
		text = "%s from %s: +%d AC\n%s" % [LineOfSight.NAMES[preview.cover].capitalize(),
			preview.cover_source,
			LineOfSight.AC_BONUS[preview.cover], text]
	if attack.damage_type in target.vulnerabilities:
		text += " (vulnerable, x2)"
	if attack.damage_type in target.immunities:
		text += " (immune)"
	if not preview.advantage_reasons.is_empty():
		text += "\nAdvantage: " + ", ".join(preview.advantage_reasons)
	if not preview.disadvantage_reasons.is_empty():
		text += "\nDisadvantage: " + ", ".join(preview.disadvantage_reasons)
	if preview.sneak:
		text += "\nSneak Attack: +%dd6" % unit.sneak_dice
	if unit.has("weapon_mastery") and not attack.mastery.is_empty():
		text += "\nMastery: " + attack.mastery.capitalize()
	if preview.auto_crit:
		text += "\nAny hit is a critical hit"
	return text


func _conditions(unit: Unit) -> PackedStringArray:
	var result: PackedStringArray = []
	if unit.captive:
		result.append("Captive")
	if not unit.aware:
		result.append("Unaware of you")
	if not unit.species.is_empty():
		result.append(unit.species)
	if unit.darkvision > 0:
		result.append("Darkvision %d ft" % (unit.darkvision * 5))
	if unit.prone:
		result.append("Prone")
	if unit.dodging:
		result.append("Dodging")
	if unit.sapped_by != 0:
		result.append("Sapped")
	if unit.slowed_by != 0:
		result.append("Slowed")
	if unit.guided_by != 0:
		result.append("Guiding Bolt")
	if unit.exhaustion > 0:
		result.append("Exhaustion %d" % unit.exhaustion)
	if unit.blessed_by != 0:
		result.append("Blessed")
	if unit.shielded:
		result.append("Shield")
	if not unit.concentration.is_empty():
		result.append("Concentrating")
	return result


func _to_world(cell: Vector2i) -> Vector3:
	return _grid_to_world(Vector2(cell))


func _grid_to_world(at: Vector2) -> Vector3:
	var half: Vector2 = Vector2(_state.grid.size - Vector2i.ONE) / 2.0
	return Vector3(at.x - half.x, 0.0, at.y - half.y)


func _cell_under(screen: Vector2, height: float = 0.0) -> Vector2i:
	var hit: Variant = Plane(Vector3.UP, height).intersects_ray(
		_camera.project_ray_origin(screen), _camera.project_ray_normal(screen))
	if hit == null:
		return Vector2i(-1, -1)
	var point: Vector3 = hit
	var half: Vector2 = Vector2(_state.grid.size - Vector2i.ONE) / 2.0
	return Vector2i(roundi(point.x + half.x), roundi(point.z + half.y))


func _build_map() -> void:
	for y: int in _state.grid.size.y:
		for x: int in _state.grid.size.x:
			var cell := Vector2i(x, y)
			var at: Vector3 = _to_world(cell)
			var shade: float = 0.5 if (x + y) % 2 == 0 else 0.43
			var difficult: bool = _state.grid.is_difficult(cell)
			MapView.place(self, "floor_dirt_small_A" if difficult else "floor_tile_small",
				at + Vector3(0, -0.15, 0), Vector3(0.98, 0.15, 0.98),
				Color(0.75, 0.55, 0.36) if difficult else Color(shade, shade, shade * 1.12))
			if difficult:
				MapView.place(self, "rubble_half", at, Vector3(0.7, 0.14, 0.7),
					Color(0.62, 0.5, 0.38))
			if _state.grid.is_low(cell) and not _state.grid.lights.any(
					func(source: LightSource) -> bool: return source.cell == cell):
				MapView.place(self, "barrel_small" if (x + y) % 2 else "box_small", at,
					Vector3(0.7, 0.55, 0.7), Color(0.75, 0.72, 0.72))
			if _state.grid.is_wall(cell):
				var box := Vector3(1.0, 1.2, 1.0)
				_walls.append([MapView.place(self, "wall", at, box, WALL_COLOR),
					AABB(at - Vector3(0.5, 0.0, 0.5), box), cell])


func _build_unit(unit: Unit) -> Node3D:
	var view := UnitView.new()
	view.position = _to_world(unit.cell)
	add_child(view)
	view.setup(unit)
	return view


func _update_unit(unit: Unit) -> void:
	(_unit_nodes[unit.id] as UnitView).sync(unit)


func _update_odds(unit: Unit, target: Unit, active: bool) -> void:
	var label: Label3D = (_unit_nodes[target.id] as UnitView).odds
	if _spell_index >= 0:
		_update_spell_odds(label, unit, target, unit.spells[_spell_index])
		return
	label.visible = active and target.team != unit.team and _known_unit(target.cell) == target \
		and AttackCommand.new(unit.id, target.id, _attack_index).validate(_state).is_empty()
	if not label.visible:
		return
	var preview: AttackRules.Preview = AttackRules.preview(
		_state, unit, target, unit.attacks[_attack_index])
	label.text = "%d%%" % roundi(preview.hit_chance * 100.0)
	label.modulate = DISADVANTAGE_COLOR if preview.mode < 0 else NORMAL_COLOR


## Šance u cílů vybraného spellu: zásah, neúspěšný save, nebo počet šipek.
func _update_spell_odds(label: Label3D, unit: Unit, target: Unit, spell: SpellData) -> void:
	label.visible = not target.dead and _known_unit(target.cell) == target \
		and SpellRules.check_target(_state, unit, spell, target.cell).is_empty() \
		and spell.kind in [SpellData.Kind.ATTACK, SpellData.Kind.SAVE, SpellData.Kind.DARTS]
	if not label.visible:
		return
	label.modulate = NORMAL_COLOR
	match spell.kind:
		SpellData.Kind.ATTACK:
			var preview: AttackRules.Preview = AttackRules.preview(
				_state, unit, target, SpellRules.as_attack(unit, spell))
			label.text = "%d%%" % roundi(preview.hit_chance * 100.0)
			if preview.mode < 0:
				label.modulate = DISADVANTAGE_COLOR
		SpellData.Kind.SAVE:
			label.text = "%d%%" % roundi(SpellRules.fail_chance(unit, target, 0) * 100.0)
		SpellData.Kind.DARTS:
			var darts: int = _picked.count(target.cell)
			label.text = "100%" if darts == 0 else "x%d" % darts


func _show_aura(caster: Unit) -> void:
	var radius: int = _state.aura_radius(caster)
	for y: int in range(caster.cell.y - radius, caster.cell.y + radius + 1):
		for x: int in range(caster.cell.x - radius, caster.cell.x + radius + 1):
			var cell := Vector2i(x, y)
			if _state.grid.is_inside(cell) and not _state.grid.is_wall(cell) \
					and LineOfSight.check(_state.grid, caster.cell, cell).cover \
					!= LineOfSight.Cover.TOTAL:
				_add_box(_highlights, _to_world(cell) + Vector3(0, 0.035, 0),
					Vector3(0.9, 0.02, 0.9), Color("#ffe58a", 0.3))


## Pole, na která jde spell zamířit.
func _show_spell_targets(unit: Unit, spell: SpellData) -> void:
	for y: int in _state.grid.size.y:
		for x: int in _state.grid.size.x:
			var cell := Vector2i(x, y)
			if not SpellRules.check_target(_state, unit, spell, cell).is_empty():
				continue
			if spell.kind in [SpellData.Kind.AREA_SAVE, SpellData.Kind.TELEPORT]:
				_add_box(_highlights, _to_world(cell) + Vector3(0, 0.04, 0),
					Vector3(0.16, 0.02, 0.16), READY_COLOR)
			else:
				_add_box(_highlights, _to_world(cell) + Vector3(0, 0.02, 0),
					Vector3(0.95, 0.02, 0.95), Color(READY_COLOR, 0.8))


func _spell_hint() -> String:
	if _spell_index < 0:
		return ""
	var spell: SpellData = _state.current_unit().spells[_spell_index]
	var what: String = "choose a target"
	match spell.kind:
		SpellData.Kind.DARTS:
			what = "choose a target for dart %d of %d" % [_picked.size() + 1, spell.darts]
		SpellData.Kind.BLESS:
			what = "choose up to %d allies (%d chosen, click one again to cast)" % [
				spell.darts, _picked.size()]
		SpellData.Kind.AREA_SAVE:
			what = "choose the centre of the explosion"
		SpellData.Kind.TELEPORT:
			what = "choose where to teleport"
	return "%s: %s. Right click to cancel." % [spell.display_name, what]


## Tooltip při míření spellem.
func _spell_tooltip(cell: Vector2i) -> String:
	var unit: Unit = _state.current_unit()
	var spell: SpellData = unit.spells[_spell_index]
	var error: String = SpellRules.check_target(_state, unit, spell, cell)
	if not error.is_empty():
		return "%s: %s" % [spell.display_name, error]
	var lines: PackedStringArray = [spell.display_name]
	if spell.kind == SpellData.Kind.AREA_SAVE:
		for hit: Unit in SpellRules.units_in_area(_state, spell, cell):
			if hit.captive:
				lines.append("WARNING: hits the captive " + hit.display_name)
	var target: Unit = _state.unit_at(cell)
	match spell.kind:
		SpellData.Kind.ATTACK:
			var preview: AttackRules.Preview = AttackRules.preview(
				_state, unit, target, SpellRules.as_attack(unit, spell))
			lines.append("%d%% to hit (d20%+d vs AC %d), %dd%d %s" % [
				roundi(preview.hit_chance * 100.0), unit.spell_attack, preview.target_ac,
				spell.dice_count, spell.die_size, spell.damage_type])
		SpellData.Kind.SAVE:
			lines.append("%d%% to fail Dex save (DC %d), %dd%d %s" % [
				roundi(SpellRules.fail_chance(unit, target, 0) * 100.0), unit.spell_dc,
				spell.dice_count, spell.die_size, spell.damage_type])
		SpellData.Kind.DARTS:
			lines.append("Never misses, 1d4+1 Force per dart")
		SpellData.Kind.BLESS:
			lines.append("Bless %s" % target.display_name)
		SpellData.Kind.HEAL:
			lines.append("Heal %s (%d/%d HP)" % [target.display_name, target.hp, target.max_hp])
		SpellData.Kind.AREA_SAVE:
			for victim: Unit in SpellRules.units_in_area(_state, spell, cell):
				var cover: LineOfSight.Cover = LineOfSight.check(
					_state.grid, cell, victim.cell).cover
				lines.append("%s%s: %d%% to fail Dex save" % [victim.display_name,
					" (ALLY)" if victim.team == unit.team else "",
					roundi(SpellRules.fail_chance(unit, victim,
						LineOfSight.AC_BONUS[cover]) * 100.0)])
			lines.append("%dd%d %s, half on a save" % [
				spell.dice_count, spell.die_size, spell.damage_type])
	return "\n".join(lines)


func _add_box(parent: Node, at: Vector3, box_size: Vector3, color: Color) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = box_size
	return _add_mesh(parent, box, at, color)


func _add_mesh(parent: Node, mesh: PrimitiveMesh, at: Vector3, color: Color) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	parent.add_child(instance)
	return instance


func _build_environment() -> void:
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.85, 0.68)
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_energy = 0.55
	sun.light_color = Color(0.55, 0.65, 1.0)
	sun.shadow_enabled = true
	add_child(sun)
	# Studené doplňkové světlo, ať mají postavy obrys.
	for extra: Array in [[Color(0.45, 0.6, 1.0), 0.14, Vector3(-25, 60, 0)],
			[Color(0.55, 0.7, 1.0), 0.3, Vector3(-35, 160, 0)]]:
		var light := DirectionalLight3D.new()
		light.light_color = extra[0]
		light.light_energy = extra[1]
		light.rotation_degrees = extra[2]
		add_child(light)

	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#20222e")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#6a7299")
	environment.ssao_enabled = true
	environment.glow_enabled = true
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)

	_camera_pivot = Node3D.new()
	_camera_pivot.rotation_degrees.y = 45.0
	add_child(_camera_pivot)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = 14.0
	# Mapa posunutá doleva, vpravo je log.
	_camera.h_offset = 2.5
	# A o něco výš, dole je panel akcí.
	_camera.v_offset = -0.9
	_camera.rotation_degrees.x = -45.0
	_camera.position = Vector3(0, 20, 20)
	_camera_pivot.add_child(_camera)


func _capture(path: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()
