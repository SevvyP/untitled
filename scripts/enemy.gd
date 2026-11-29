## The visual layer of an enemy
class_name Enemy
extends MarginContainer

@onready var health : Label = $Control/Node2D/health
@onready var vulnerable : Label = $Control/Node2D/vulnerable
@onready var block : Label = $Control/Node2D/block
@onready var sprite : Sprite2D = $Control/Node2D/Area2D/Sprite2D
@onready var collision_shape : CollisionShape2D = $Control/Node2D/Area2D/CollisionShape2D

var enemy : EnemyInstance

## Updates current state of enemy health and statuses
func _process(_delta: float) -> void:
	health.text = str(enemy.current_health)
	vulnerable.text = str(enemy.vulnerable)
	block.text = str(enemy.block)
	
## Sets up an enemy scene and returns the enemy instance
func setup(enemy_data : EnemyData) -> EnemyInstance:
	assert(enemy_data, "no enemy data provided")
	enemy = EnemyInstance.new(enemy_data)
	return enemy
	
## Animates the death of an enemy	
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
	
##	Hide the enemy on screen and disable targeting
func kill() -> void:
	# setting visable to false resizes hbox, so just make it transparent
	modulate.a = 0
	collision_shape.disabled = true
	
