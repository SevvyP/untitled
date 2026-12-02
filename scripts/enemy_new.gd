# enemy.gd
class_name EnemyNew
extends Node2D

signal died

@onready var sprite: Sprite2D = $visuals/Sprite2D
@onready var intent_anchor: Marker2D = $intents_anchor
@onready var bottom_ui_anchor: Marker2D = $bottom_ui_anchor
@onready var health_status : HealthStatusComponent = $bottom_ui_anchor/HealthStatusComponent
@onready var hitbox_component : HitBoxComponent = $HitBoxComponent
@onready var intents_container : HBoxContainer = $intents_anchor/IntentComponent/VBoxContainer/HBoxContainer
@onready var indicator_scene : PackedScene = preload("res://prefabs/indicator.tscn")
@onready var intent_attack : IndicatorData = preload("res://indicators/attack.tres")
@onready var intent_block : IndicatorData = preload("res://indicators/block.tres")
@onready var intent_vulnerable : IndicatorData = preload("res://indicators/inflict_vulnerable.tres")

const BOTTOM_UI_PADDING := 10.0

var current_ability = 0
var data : EnemyDataNew

var intents : Dictionary[Indicator.Intent, int] = {}

func setup(data: EnemyDataNew) -> void:
	
	self.data = data
	
	sprite.texture = data.texture
	sprite.scale = Vector2(.33, .33)
	
	# Place sprite so bottom-center sits at (0, 0)
	sprite.centered = true
	sprite.position = Vector2(0, -data.visual_size.y * 0.5)
	
	# Resize hitbox to match visual bounds
	var rect := RectangleShape2D.new()
	rect.size = data.visual_size
	hitbox_component.collision_shape.shape = rect
	hitbox_component.collision_shape.position = Vector2(0, -data.visual_size.y * 0.5)
	
	# Position Intent above the sprite and Health/Status below the feet
	intent_anchor.position = Vector2(0, -data.visual_size.y)
	bottom_ui_anchor.position = Vector2(0, BOTTOM_UI_PADDING)
	
	# Set up health/status
	health_status.current_health = data.health
	health_status.max_health = data.health
	health_status.died.connect(_on_enemy_died)
	
	# set up intents
	_set_itents_from_ability()
	_reset_intent_symbols()
	
	
func animate_death() -> void:
	var death_material := sprite.material as ShaderMaterial
	if death_material == null:
		return

	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_PERLIN
	noise.frequency = 0.025

	var noise_texture := NoiseTexture2D.new()
	noise_texture.width = 512
	noise_texture.height = 512
	noise_texture.noise = noise

	death_material.set_shader_parameter("position", Vector2(0.0, 1.0))
	death_material.set_shader_parameter("radius", 0.0)
	death_material.set_shader_parameter("burnColor", Color("ff1e00ff"))
	death_material.set_shader_parameter("borderWidth", 0.02)
	death_material.set_shader_parameter("burnMult", 0.14)
	death_material.set_shader_parameter("noiseTexture", noise_texture)
	

	var tween := create_tween()
	tween.tween_method(update_radius, 0.0, 2.0, 1.5)
	await tween.finished
	
## Helper function for death animation
func update_radius(value: float):
	if sprite.material:
		sprite.material.set_shader_parameter("radius", value)
	

## An enemy cyles through its list of abilities, executing one per turn and circling back to the 
## beginning of the ability order when needed. It will choose a target from the list provided,
## applying a set of rules on each choice depending on effect type
func execute_next_turn(targets : Array[HealthStatusComponent]) -> void:
	assert(data is EnemyDataNew, "enemy data is not an enemy")
	assert(not data.abilities.is_empty(), "enemy has no turn data")
	
	# reduce statuses
	health_status.next_turn()
	
	var enemy_data : EnemyDataNew = data
	
	var ability_actions : Array[Action] = enemy_data.abilities[current_ability].actions
	for action in ability_actions:
		# TODO: build targeting rules
		# for example: attack player character with least block
		#				heal most damaged enemy
		#				always inflict strength on self
		assert(targets and targets.size() > 0, "didn't pass any targets to enemy turn")
		if action.get_effect_type(action.effect) == action.EffectTargetType.CHOSEN_ENEMY:
			action.execute(targets[0])
		else:
			action.execute(health_status)
		
	# move forward in ability list, circling back if needed	
	current_ability += 1
	if current_ability >= data.abilities.size():
		current_ability = 0
		
	# set intent
	_set_itents_from_ability()
	_reset_intent_symbols()
	
func _on_enemy_died():
	died.emit()
	
## call whenever status conditions could change. updates the status icons	
func _reset_intent_symbols() -> void:
	for child in intents_container.get_children():
		child.queue_free()
		
	for intent in intents.keys():
		var indicator : Indicator = indicator_scene.instantiate()
		if intent == Indicator.Intent.ATTACK:
			indicator.indicator_data = intent_attack
		elif intent == Indicator.Intent.BLOCK:
			indicator.indicator_data = intent_block
		elif intent == Indicator.Intent.VULNERABLE:
			indicator.indicator_data = intent_vulnerable
			
		indicator.modifier_amount = intents[intent]
		intents_container.add_child(indicator)


func _set_itents_from_ability() -> void:
	intents.clear()
	var ability : Ability = data.abilities[current_ability]
	for action in ability.actions:
		if action.effect == Action.Effect.ATTACK:
			if intents.has(Action.Effect.ATTACK):
				intents[Indicator.Intent.ATTACK] += action.modifier
			else:
				intents[Indicator.Intent.ATTACK] = action.modifier
				
		if action.effect == Action.Effect.DEFEND:
			if intents.has(Action.Effect.DEFEND):
				intents[Indicator.Intent.BLOCK] += action.modifier
			else:
				intents[Indicator.Intent.BLOCK] = action.modifier
				
		if action.effect == Action.Effect.INFLICT_VULNERABLE:
			if intents.has(Action.Effect.INFLICT_VULNERABLE):
				intents[Indicator.Intent.VULNERABLE] += action.modifier
			else:
				intents[Indicator.Intent.VULNERABLE] = action.modifier
