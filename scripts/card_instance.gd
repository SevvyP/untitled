## The instantiated logical instance of a card
class_name CardInstance
extends RefCounted

static var next_id: int = 0

var id: int
var data: CardData

## True if the card has been upgraded
@export var upgraded : bool = false

## True if any of the card actions is CHOSEN_ENEMY[br]
## NOTE: expand targeting system for CHOSEN_ALLY if multiplayer is added
@export var is_single_target : bool = false

## Creates a unique instance of a card using its shared CardData resource.
func _init(card_data: CardData) -> void:
	id = next_id
	next_id += 1
	data = card_data
	for action in card_data.ability.actions:
		if action.get_effect_type(action.effect) == action.EffectTargetType.CHOSEN_ENEMY:
			is_single_target = true
			return
