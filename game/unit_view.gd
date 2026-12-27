class_name UnitView
extends Node3D
## Figurka na mapě: model KayKit, podstavec v barvě týmu, jmenovka a animace.
## Model se vybírá podle první části jména. Kdo v LOOKS chybí, dostane kapsli.

const DIR: String = "res://assets/kaykit/characters/"
const SCALE: float = 0.62
const SLICE: Array = ["1H_Melee_Attack_Slice_Diagonal", 0.4]
const BACKHAND: Array = ["1H_Melee_Attack_Slice_Horizontal", 0.3]
const CHOP: Array = ["1H_Melee_Attack_Chop", 0.55]
const STAB: Array = ["1H_Melee_Attack_Stab", 0.45]
const SPIN: Array = ["2H_Melee_Attack_Spin", 1.15]
## Nápřah trvá nejvýš tolik sekund (dlouhé animace se zrychlí), sek je prudký
## a zbraň v cíli na chvíli zamrzne.
const WINDUP_MAX: float = 0.34
const WINDUP_SPEED: float = 0.85
const STRIKE_SPEED: float = 2.2
const STRIKE_PART: float = 0.14
const HIT_STOP: float = 0.09
const MODEL_Y: float = 0.08
const TEAM_COLORS: Array[Color] = [Color("#3d7bc4"), Color("#b4383a")]
## melee/ranged: doplňky modelu vidět při daném druhu útoku.
## swings: [animace, čas doteku v ní] se střídají; finisher je rána, která skolí.
const LOOKS: Dictionary = {
	"Fighter": {"model": "Knight", "melee": ["1H_Sword", "Round_Shield", "Knight_Helmet", "Knight_Cape"],
		"swings": [SLICE, BACKHAND, CHOP], "finisher": SPIN},
	"Rogue": {"model": "Rogue_Hooded", "melee": ["Knife", "Rogue_Cape"],
		"ranged": ["1H_Crossbow", "Rogue_Cape"], "swings": [STAB, SLICE], "finisher": BACKHAND, "size": 0.82},
	"Cleric": {"model": "dwarf_cleric", "swings": [CHOP, SLICE], "finisher": SPIN},
	"Wizard": {"model": "Mage", "melee": ["2H_Staff", "Mage_Hat", "Mage_Cape"],
		"swings": [STAB, SLICE]},
	"Skeleton": {"model": "Skeleton_Minion", "swings": [SLICE, BACKHAND],
		"idle": "Idle_Combat", "death": "Death_C_Skeletons",
		"held": {"melee": ["Skeleton_Blade", "Skeleton_Shield_Small_A"], "ranged": ["Skeleton_Crossbow"]}},
	"Wight": {"model": "wight", "swings": [CHOP, BACKHAND], "finisher": SPIN, "size": 1.12},
}

var label: Label3D
var odds: Label3D

var _look: Dictionary = {}
var _model: Node3D
var _player: AnimationPlayer
## Zbraně kostlivce: jméno -> uzel.
var _held: Dictionary = {}
var _hp: int = 0
var _down: bool = false
var _dead: bool = false
## Kolik sekund ještě zbývá, než doletí útok; do té doby figurka ukazuje starý stav.
var _hold: float = 0.0
var _pending: Array = []
var _disc: MeshInstance3D
var _base_scale: Vector3
var _yaw: float = 0.0
var _swing: int = 0
var _motion: Tween
## Odkud přišel poslední úder, ať cíl odletí správným směrem.
var _hit_from: Vector3
## Vyklonění zpoza rohu (posun modelu i při útoku).
var _lean: Vector3
var _captive: bool = false


func setup(unit: Unit) -> void:
	_hp = unit.hp
	_down = unit.is_down()
	_dead = unit.dead
	_disc = _add_disc(TEAM_COLORS[unit.team])
	_hit_from = position
	_look = LOOKS.get(unit.display_name.get_slice(" ", 0), {})
	if _look.is_empty():
		var capsule := CapsuleMesh.new()
		capsule.radius = 0.22
		capsule.height = 0.9
		var body := MeshInstance3D.new()
		body.mesh = capsule
		body.position.y = 0.55
		add_child(body)
	else:
		_model = load(DIR + _look["model"] + ".glb").instantiate()
		_model.scale *= SCALE * float(_look.get("size", 1.0))
		_model.position.y = MODEL_Y
		_base_scale = _model.scale
		# Modely koukají k +Z, hrdinové začínají čelem doprava, nepřátelé doleva.
		_yaw = PI / 2.0 if unit.team == 0 else -PI / 2.0
		_model.rotation.y = _yaw
		add_child(_model)
		_equip_skeleton()
		_show_weapon(false)
		var players: Array[Node] = _model.find_children("*", "AnimationPlayer", true, false)
		if not players.is_empty():
			_player = players[0] as AnimationPlayer
			for anim: String in ["Idle", _idle(), "Running_A", "Lie_Idle"]:
				if _player.has_animation(anim):
					_player.get_animation(anim).loop_mode = Animation.LOOP_LINEAR
	label = _add_label(1.8, 0.0065, 36)
	odds = _add_label(2.35, 0.006, 48)
	odds.no_depth_test = true
	odds.outline_size = 14
	_captive = unit.captive
	if _dead:
		_become_corpse()
		_play("Lie_Idle")
	elif _captive and _player != null and _player.has_animation("Sit_Floor_Idle"):
		_player.get_animation("Sit_Floor_Idle").loop_mode = Animation.LOOP_LINEAR
		_play("Sit_Floor_Idle")
	elif _down or unit.prone:
		_play("Lie_Idle")
	else:
		_play(_idle())
		# Ať se všichni nehýbou stejně.
		if _player != null:
			_player.seek(fposmod(unit.id * 0.37, 1.0), true)


## Řádek nad jménem: co je s postavou zvláštního.
static func _tag(unit: Unit) -> String:
	if unit.captive:
		return "captive\n"
	return "" if unit.aware else "unaware\n"


## Změnu stavu ukáže až za `seconds`, kdy útok dopadne.
func hold(seconds: float) -> void:
	_hold = maxf(_hold, seconds)


func shown_hp() -> int:
	return _hp


func _process(delta: float) -> void:
	if _model != null:
		_model.rotation.y = lerp_angle(_model.rotation.y, _yaw, 1.0 - exp(-20.0 * delta))
	if _hold <= 0.0:
		return
	_hold -= delta
	if _hold <= 0.0 and not _pending.is_empty():
		_apply(_pending)
		_pending = []


## Srovná figurku se stavem: zásah, pád, smrt, vstávání.
func sync(unit: Unit) -> void:
	var now: Array = [unit.display_name, unit.hp, unit.max_hp, unit.is_down() or unit.prone,
		unit.dead, _tag(unit), unit.captive]
	if _hold > 0.0:
		_pending = now
	else:
		_apply(now)


func _apply(state: Array) -> void:
	var hp: int = state[1]
	var lying: bool = state[3]
	var dead: bool = state[4]
	label.text = "%s%s\n%d/%d" % [state[5], state[0], hp, state[2]]
	if _captive and not state[6]:
		_play(_idle())
	_captive = state[6]
	if dead and not _dead:
		if not _down:
			_flinch(1.6)
			_play(_look.get("death", "Death_A"), "", 1.3)
		_become_corpse()
	elif lying and not _down:
		_flinch(1.3)
		_play("Death_A", "", 1.3)
	elif not lying and _down:
		_play("Lie_StandUp", _idle(), 1.4)
	elif hp < _hp and not lying:
		_flinch(1.0)
		_play("Hit_A", _idle(), 1.3)
	_hp = hp
	_down = lying
	_dead = dead


## Mrtvý zůstává ležet jako součást terénu, bez textů a podstavce.
func _become_corpse() -> void:
	label.visible = false
	odds.visible = false
	_disc.visible = false


func face(target: Vector3) -> void:
	var to: Vector3 = target - position
	if not _dead and Vector2(to.x, to.z).length() > 0.01:
		_yaw = atan2(to.x, to.z)


func walk(walking: bool) -> void:
	if not _down:
		_play("Running_A" if walking else _idle(), "", 1.15)


## Spustí útok a vrátí, za kolik sekund zbraň zasáhne (u střelby kdy vyletí šíp).
func attack(target: Vector3, ranged: bool, finisher: bool) -> float:
	face(target)
	_show_weapon(ranged)
	var forward: Vector3 = (target - position).normalized()
	if ranged:
		if _look.get("model", "") in ["Mage", "dwarf_cleric"]:
			return cast(target)
		_play("1H_Ranged_Shoot", _idle(), 1.4)
		# Zpětný ráz ve chvíli výstřelu.
		_move_model([[Vector3.ZERO, 0.35], [-forward * 0.18, 0.06], [Vector3.ZERO, 0.25]])
		return 0.36
	var swings: Array = _look.get("swings", [SLICE])
	var swing: Array = swings[_swing % swings.size()]
	_swing += 1
	if finisher:
		swing = _look.get("finisher", swing)
	var contact: float = swing[1]
	var lead: float = maxf(contact - STRIKE_PART, 0.0)
	var windup: float = minf(lead / WINDUP_SPEED, WINDUP_MAX)
	var windup_speed: float = lead / windup if windup > 0.0 else 1.0
	var strike: float = minf(contact, STRIKE_PART) / STRIKE_SPEED
	_play(swing[0], _idle(), windup_speed)
	if _player != null:
		var speed: Tween = create_tween()
		speed.tween_interval(windup)
		speed.tween_callback(_player.set_speed_scale.bind(STRIKE_SPEED))
		speed.tween_interval(strike)
		speed.tween_callback(_player.set_speed_scale.bind(0.05))
		speed.tween_interval(HIT_STOP)
		speed.tween_callback(_player.set_speed_scale.bind(1.35))
	# Nápřah dozadu, výpad s hopnutím a návrat.
	_move_model([[-forward * 0.14, windup], [forward * 0.42 + Vector3.UP * 0.14, strike],
		[forward * 0.45, HIT_STOP], [Vector3.ZERO, 0.28]])
	return windup + strike


## Nabije a sešle; vrátí, za kolik sekund kouzlo vyletí.
func cast(target: Vector3) -> float:
	face(target)
	var forward: Vector3 = (target - position).normalized()
	_play("Spellcast_Raise", "", 1.2)
	var chain: Tween = create_tween()
	chain.tween_interval(0.42)
	chain.tween_callback(_play.bind("Spellcast_Shoot", _idle(), 1.6))
	_move_model([[Vector3.UP * 0.12, 0.42], [forward * 0.2, 0.1], [-forward * 0.12, 0.08],
		[Vector3.ZERO, 0.22]])
	return 0.55


## Vykloní figurku zpoza rohu (nulový vektor = zpět na své pole).
func lean(offset: Vector3) -> void:
	if offset.is_equal_approx(_lean):
		return
	_lean = offset
	_move_model([[Vector3.ZERO, 0.16]])


func is_down() -> bool:
	return _down


## Stav po jednom konkrétním útoku, uprostřed pohybu.
func sync_hit(unit: Unit, hp: int, down: bool, dead: bool) -> void:
	var now: Array = [unit.display_name, hp, unit.max_hp, down, dead, _tag(unit), unit.captive]
	if _hold > 0.0:
		_pending = now
	else:
		_apply(now)


## Nastaví, odkud přiletí příští zásah.
func hit_from(from: Vector3) -> void:
	_hit_from = from


## Odhození, zploštění a bílý záblesk.
func _flinch(strength: float) -> void:
	if _model == null:
		return
	var away: Vector3 = position - _hit_from
	away.y = 0.0
	_move_model([[away.normalized() * 0.28 * strength, 0.07], [Vector3.ZERO, 0.26]])
	var squash: Tween = create_tween()
	squash.tween_property(_model, "scale", _base_scale * Vector3(1.18, 0.82, 1.18), 0.06)
	squash.tween_property(_model, "scale", _base_scale * Vector3(0.93, 1.1, 0.93), 0.08)
	squash.tween_property(_model, "scale", _base_scale, 0.1)
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	white.albedo_color = Color(1, 1, 1, 0.85)
	var meshes: Array[Node] = _model.find_children("*", "MeshInstance3D", true, false)
	for mesh: MeshInstance3D in meshes:
		mesh.material_overlay = white
	var fade: Tween = create_tween()
	fade.tween_property(white, "albedo_color:a", 0.0, 0.22)
	fade.tween_callback(func() -> void:
		for mesh: MeshInstance3D in meshes:
			mesh.material_overlay = null)


## Posun modelu po krocích [odchylka od místa, sekundy].
func _move_model(steps: Array) -> void:
	if _model == null:
		return
	if _motion != null:
		_motion.kill()
	_motion = create_tween()
	for step: Array in steps:
		_motion.tween_property(_model, "position", Vector3.UP * MODEL_Y + _lean + step[0], step[1]) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _idle() -> String:
	return _look.get("idle", "Idle")


func _play(anim: String, then: String = "", speed: float = 1.0) -> void:
	if _player == null or not _player.has_animation(anim):
		return
	_player.speed_scale = speed
	_player.play(anim, 0.1)
	_player.clear_queue()
	if not then.is_empty():
		_player.queue(then)


func _show_weapon(ranged: bool) -> void:
	var kind: String = "ranged" if ranged and (_look.has("ranged") or _look.has("held")) else "melee"
	if _look.has("held"):
		for item: String in _held:
			(_held[item] as Node3D).visible = item in _look["held"][kind]
	elif _look.has(kind):
		for part: Node in _model.find_children("*", "BoneAttachment3D", true, false):
			for child: Node in part.get_children():
				(child as Node3D).visible = String(child.name) in _look[kind]


## Kostlivec nemá zbraně v modelu, věší se na ruce.
func _equip_skeleton() -> void:
	if not _look.has("held"):
		return
	var skeleton := _model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for pair: Array in [["handslot.r", "Skeleton_Blade"], ["handslot.l", "Skeleton_Shield_Small_A"],
			["handslot.r", "Skeleton_Crossbow"]]:
		var slot := BoneAttachment3D.new()
		slot.bone_name = pair[0]
		skeleton.add_child(slot)
		var item: Node3D = load(DIR + pair[1] + ".gltf").instantiate()
		slot.add_child(item)
		_held[pair[1]] = item


func _add_disc(color: Color) -> MeshInstance3D:
	var disc := CylinderMesh.new()
	disc.top_radius = 0.4
	disc.bottom_radius = 0.43
	disc.height = 0.08
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	disc.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = disc
	instance.position.y = 0.05
	add_child(instance)
	return instance


func _add_label(height: float, pixel: float, font: int) -> Label3D:
	var text := Label3D.new()
	text.position.y = height
	text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	text.pixel_size = pixel
	text.font_size = font
	add_child(text)
	return text
