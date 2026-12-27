class_name UnitView
extends Node3D
## Figurka na mapě: model KayKit, podstavec v barvě týmu, jmenovka a animace.
## Model se vybírá podle první části jména. Kdo v LOOKS chybí, dostane kapsli.

const DIR: String = "res://assets/kaykit/characters/"
const SCALE: float = 0.62
const TEAM_COLORS: Array[Color] = [Color("#3d7bc4"), Color("#b4383a")]
## melee/ranged: doplňky modelu vidět při daném druhu útoku.
const LOOKS: Dictionary = {
	"Fighter": {"model": "Knight", "melee": ["1H_Sword", "Round_Shield", "Knight_Helmet", "Knight_Cape"],
		"attack": "1H_Melee_Attack_Chop"},
	"Rogue": {"model": "Rogue_Hooded", "melee": ["Knife", "Rogue_Cape"],
		"ranged": ["1H_Crossbow", "Rogue_Cape"], "attack": "1H_Melee_Attack_Stab", "size": 0.82},
	"Cleric": {"model": "dwarf_cleric", "attack": "1H_Melee_Attack_Chop"},
	"Wizard": {"model": "Mage", "melee": ["2H_Staff", "Mage_Hat", "Mage_Cape"],
		"attack": "1H_Melee_Attack_Stab"},
	"Skeleton": {"model": "Skeleton_Minion", "attack": "1H_Melee_Attack_Slice_Diagonal",
		"held": {"melee": ["Skeleton_Blade", "Skeleton_Shield_Small_A"], "ranged": ["Skeleton_Crossbow"]}},
	"Wight": {"model": "wight", "attack": "1H_Melee_Attack_Chop", "size": 1.12},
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


func setup(unit: Unit) -> void:
	_hp = unit.hp
	_down = unit.is_down()
	_dead = unit.dead
	_add_disc(TEAM_COLORS[unit.team])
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
		_model.position.y = 0.08
		# Modely koukají k +Z, hrdinové začínají čelem doprava, nepřátelé doleva.
		_model.rotation.y = PI / 2.0 if unit.team == 0 else -PI / 2.0
		add_child(_model)
		_equip_skeleton()
		_show_weapon(false)
		var players: Array[Node] = _model.find_children("*", "AnimationPlayer", true, false)
		if not players.is_empty():
			_player = players[0] as AnimationPlayer
			for anim: String in ["Idle", "Walking_A", "Lie_Idle"]:
				_player.get_animation(anim).loop_mode = Animation.LOOP_LINEAR
	label = _add_label(1.8, 0.0065, 36)
	odds = _add_label(2.35, 0.006, 48)
	odds.no_depth_test = true
	odds.outline_size = 14
	if _dead:
		visible = false
	elif _down or unit.prone:
		_play("Lie_Idle")
	else:
		_play("Idle")
		# Ať se všichni nehýbou stejně.
		if _player != null:
			_player.seek(fposmod(unit.id * 0.37, 1.0), true)


## Změnu stavu ukáže až za `seconds`, kdy útok dopadne.
func hold(seconds: float) -> void:
	_hold = maxf(_hold, seconds)


func shown_hp() -> int:
	return _hp


func _process(delta: float) -> void:
	if _hold <= 0.0:
		return
	_hold -= delta
	if _hold <= 0.0 and not _pending.is_empty():
		_apply(_pending)
		_pending = []


## Srovná figurku se stavem: zásah, pád, smrt, vstávání.
func sync(unit: Unit) -> void:
	var now: Array = [unit.display_name, unit.hp, unit.max_hp, unit.is_down() or unit.prone,
		unit.dead]
	if _hold > 0.0:
		_pending = now
	else:
		_apply(now)


func _apply(state: Array) -> void:
	var hp: int = state[1]
	var lying: bool = state[3]
	var dead: bool = state[4]
	label.text = "%s\n%d/%d" % [state[0], hp, state[2]]
	if dead and not _dead:
		_play("Death_A")
		_hide_later()
	elif lying and not _down:
		_play("Death_A")
	elif not lying and _down:
		_play("Lie_StandUp", "Idle")
	elif hp < _hp and not lying:
		_play("Hit_A", "Idle")
	_hp = hp
	_down = lying
	_dead = dead


func face(target: Vector3) -> void:
	if _model != null:
		var to: Vector3 = target - position
		if Vector2(to.x, to.z).length() > 0.01:
			_model.rotation.y = atan2(to.x, to.z)


func walk(walking: bool) -> void:
	if not _down:
		_play("Walking_A" if walking else "Idle")


func attack(target: Vector3, ranged: bool) -> void:
	face(target)
	_show_weapon(ranged)
	if ranged:
		_play("Spellcast_Shoot" if _look.get("model", "") in ["Mage", "dwarf_cleric"]
			else "1H_Ranged_Shoot", "Idle")
	else:
		_play(_look.get("attack", ""), "Idle")


func cast(target: Vector3) -> void:
	face(target)
	_play("Spellcast_Shoot", "Idle")


func _play(anim: String, then: String = "") -> void:
	if _player == null or not _player.has_animation(anim):
		return
	_player.play(anim, 0.15)
	_player.clear_queue()
	if not then.is_empty():
		_player.queue(then)


func _hide_later() -> void:
	await get_tree().create_timer(1.8).timeout
	visible = false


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


func _add_disc(color: Color) -> void:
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


func _add_label(height: float, pixel: float, font: int) -> Label3D:
	var text := Label3D.new()
	text.position.y = height
	text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	text.pixel_size = pixel
	text.font_size = font
	add_child(text)
	return text
