class_name Indicator
extends MarginContainer

@onready var sprite : Sprite2D = $HBoxContainer/Control/Sprite2D
@onready var amount : Label = $HBoxContainer/AmountLabel

@export var indicator_data : IndicatorData
@export var modifier_amount : int = 0

enum Status { 
	VULNERABLE
	}

enum Intent {
	ATTACK,
	BLOCK,
	VULNERABLE,
}

func _ready() -> void:
	sprite.texture = indicator_data.texture
	if indicator_data.has_modifier:
		amount.visible = true
		amount.text = str(modifier_amount)
