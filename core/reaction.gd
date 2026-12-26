class_name Reaction
extends RefCounted
## Spuštěná reakce, která čeká na vyřešení.

enum Type { OPPORTUNITY, READY, UNCANNY_DODGE, SHIELD }
enum Mode { ASK, AUTO, NEVER }

const TYPE_NAMES: Array[String] = ["Opportunity attack", "Readied attack", "Uncanny Dodge", "Shield"]
const MODE_NAMES: Array[String] = ["Ask", "Auto", "Never"]

var type: Type
var reactor_id: int
var target_id: int
var attack_index: int
## Uncanny Dodge: zásah, který čeká, až se rozhodne o reakci. target_id je útočník.
var damage: int
var critical: bool


func _init(reaction_type: Type, reactor: int, target: int, attack: int) -> void:
	type = reaction_type
	reactor_id = reactor
	target_id = target
	attack_index = attack
