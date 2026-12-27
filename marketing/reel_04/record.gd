extends SceneTree
## Záběr reelu 04: nepřátelé hrají sami (EnemyAI). Nehybná kamera, kompozice pro mobil:
## všechno důležité v bezpečné zóně x 60–900, y 220–1470.

const ENEMIES: Array[String] = ["Skeleton 2", "Skeleton 3", "Wight 1"]
const CELLS: Dictionary = {"Wizard": Vector2i(8, 9), "Fighter": Vector2i(7, 8),
	"Skeleton 2": Vector2i(12, 9), "Skeleton 3": Vector2i(10, 6), "Wight 1": Vector2i(12, 7)}
## Wizard začíná tak, aby ho dorazil až druhý útok Wighta.
const WIZARD_HP: int = 30
## Pixelů na jednotku světa při camera.size = 12.
const PX: float = 1920.0 / 12.0

var _view: SubViewport
var _battle: Node3D
var _out: String
var _frame: int = 0


func _initialize() -> void:
	_run()


func _run() -> void:
	_out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(_out + "/ai")
	_view = SubViewport.new()
	_view.size = Vector2i(1080, 1920)
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_view)

	var seed_value: int = _find_seed()
	print("seed ", seed_value)
	_battle = load("res://game/battle.tscn").instantiate()
	_view.add_child(_battle)
	await process_frame
	_battle.set_process(false)
	_battle._state = _stage(seed_value)
	_battle._cursor.visible = false
	_battle._hud.visible = false
	for unit: Unit in _battle._state.units.values():
		if unit.dead:
			continue
		_battle._unit_nodes[unit.id].position = _battle._to_world(unit.cell)
		var label := _battle._unit_nodes[unit.id].get_node("Name") as Label3D
		label.pixel_size = 0.0085
		label.outline_size = 12

	_battle._camera.h_offset = 60.0 / PX
	_battle._camera.v_offset = -110.0 / PX
	_battle._camera.size = 12.0
	_battle._camera_pivot.position = _battle._grid_to_world(Vector2(10.0, 8.0))
	_turn(_battle._state, ENEMIES[0])
	_battle._refresh()
	await process_frame
	var still: Camera3D = _battle._camera.duplicate()
	_view.add_child(still)
	still.global_transform = _battle._camera.global_transform
	still.make_current()

	await _wait(20)
	for enemy: String in ENEMIES:
		_turn(_battle._state, enemy)
		_battle._refresh()
		print("turn ", enemy, " at frame ", _frame)
		await _play()
	await _wait(75)
	print("frames ", _frame)
	quit()


func _stage(seed_value: int) -> BattleState:
	var state: BattleState = TestMap.create(seed_value)
	state.apply(StartBattleCommand.new())
	for unit: Unit in state.units.values():
		if not CELLS.has(unit.display_name):
			unit.dead = true
			continue
		unit.cell = CELLS[unit.display_name]
		for type: Reaction.Type in unit.reaction_modes:
			unit.reaction_modes[type] = Reaction.Mode.AUTO
		if unit.display_name == "Wizard":
			unit.hp = WIZARD_HP
			unit.spell_slots = PackedInt32Array()
	return state


func _turn(state: BattleState, unit_name: String) -> void:
	for unit: Unit in state.units.values():
		if unit.display_name == unit_name:
			state.turn_index = state.turn_order.find(unit.id)
			unit.start_turn()


func _wizard(state: BattleState) -> Unit:
	for unit: Unit in state.units.values():
		if unit.display_name == "Wizard":
			return unit
	return null


## Seed, se kterým trefí oba Skeletoni a Wight oběma útoky, a padne až po druhém.
func _find_seed() -> int:
	for seed_value: int in range(1, 3000):
		var state: BattleState = _stage(seed_value)
		var ok: bool = true
		for enemy: String in ENEMIES:
			_turn(state, enemy)
			var hits: int = 0
			for i: int in 6:
				var command: Command = EnemyAI.next_command(state)
				if command == null or not ok:
					break
				var before: int = _wizard(state).hp
				state.apply(command)
				if command is AttackCommand:
					var hit: bool = _wizard(state).hp < before
					hits += int(hit)
					ok = ok and hit and (_wizard(state).is_down() == (enemy == "Wight 1" and hits == 2))
			ok = ok and hits == (2 if enemy == "Wight 1" else 1)
			if not ok:
				break
		if ok and not _wizard(state).dead:
			return seed_value
	push_error("žádný seed nevyšel")
	return 1


func _play() -> void:
	for i: int in 6:
		var command: Command = EnemyAI.next_command(_battle._state)
		if command == null:
			return
		var move := command as MoveCommand
		var attack := command as AttackCommand
		if move != null:
			_battle._move(_battle._state.current_unit(), move.path)
			while _battle._busy:
				await _wait(1)
		elif attack != null:
			_battle._attack_index = attack.attack_index
			_battle._update_aim(_battle._state.get_unit(attack.target_id).cell)
			await _wait(12)
			var logged: int = _battle._state.log.size()
			_battle._state.apply(attack)
			_battle._update_aim(Vector2i(-1, -1))
			_battle._refresh()
			for entry: LogEntry in _battle._state.log.slice(logged):
				print("frame ", _frame, ": ", entry.plain().replace("\n", " | "))
			await _wait(10)
		else:
			_battle._state.apply(command)
			_battle._refresh()
		await _wait(4)


func _wait(frames: int) -> void:
	for i: int in frames:
		await process_frame
		await RenderingServer.frame_post_draw
		_view.get_texture().get_image().save_jpg("%s/ai/%04d.jpg" % [_out, _frame], 0.93)
		_frame += 1
