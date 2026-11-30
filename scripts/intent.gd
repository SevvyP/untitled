class_name Intent
extends MarginContainer

@onready var sprite : Sprite2D = $HBoxContainer/Control/Sprite2D
@onready var modifier : Label = $HBoxContainer/modifier
@onready var attack_intent : Texture2D = preload("res://sprites/attack_intent.png")
@onready var defend_intent : Texture2D = preload("res://sprites/defend_intent.png")
@onready var inflict_status_intent : Texture2D = preload("res://sprites/inflict_status_intent.png")
@onready var buff_intent : Texture2D = preload("res://sprites/buff_intent.png")

## Configure the intent visual based on the action
func setup(action : Action) -> void:
	if action.effect == Action.Effect.INFLICT_VULNERABLE:
		sprite.texture = inflict_status_intent
		modifier.visible = false
	elif action.effect == Action.Effect.INFLICT_STRENGTH:
		sprite.texture = buff_intent
		modifier.visible = false
	elif action.effect == Action.Effect.ATTACK:
		sprite.texture = attack_intent
		modifier.text = str(action.modifier)
	elif action.effect == Action.Effect.DEFEND:
		sprite.texture = defend_intent
		modifier.text = str(action.modifier)
