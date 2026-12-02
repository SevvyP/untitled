# enemy_group.gd
class_name EnemyEncounter
extends Node2D

@export var enemy_scene_path := "res://prefabs/enemy_new.tscn"
@export var gap_between_enemies: float = 100
@export var baseline_y: float = 0.0

const POSITION_Y : float = 380

func spawn_encounter(enemies: Array[EnemyDataNew]) -> Array[EnemyNew]:
	var instances : Array[EnemyNew] = []
	for child in get_children():
		child.queue_free()
	
	if enemies.is_empty():
		return instances

	# Calculate total width of all enemies + gaps so the group centers cleanly
	var total_width := 0.0
	for i in enemies.size():
		total_width += enemies[i].visual_size.x
		if i < enemies.size() - 1:
			total_width += gap_between_enemies

	var current_x := -total_width * 0.5

	for data in enemies:
		var enemy_scene : PackedScene = load(enemy_scene_path)
		var enemy : EnemyNew = enemy_scene.instantiate()
		add_child(enemy)
		enemy.setup(data)
		instances.append(enemy)
		
		# Position at the center of this enemy's horizontal slice, on the ground line
		enemy.position = Vector2(current_x + data.visual_size.x * 0.5, baseline_y)
		current_x += data.visual_size.x + gap_between_enemies
		
	# set position in top right corner based on calculated width
	global_position.y = POSITION_Y
	global_position.x = 1920 - (total_width / 2) - gap_between_enemies
	
	return instances
