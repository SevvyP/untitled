## A visual representation of an enemy encounter. Displays enemies in the enemy zone
class_name EnemyEncounter
extends Node

@onready var enemies_box : HBoxContainer = $VBoxContainer/enemies
@onready var enemy_scene : PackedScene = preload("res://prefabs/enemy.tscn")

## adds enemies to the encounter scene and returns a tuple of the enemy instance
## and their death signal
func setup(data : EnemyEncounterData) -> Dictionary[Enemy, Signal]:
	var dict : Dictionary[Enemy, Signal] = {}
	for enemy_data in data.enemies:
		var enemy : Enemy = enemy_scene.instantiate()
		enemies_box.add_child(enemy)
		var enemy_instance : EnemyInstance = enemy.setup(enemy_data)
		dict[enemy] = enemy_instance.died
	return dict
	
	
