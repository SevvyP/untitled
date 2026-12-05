@tool
class_name HitBoxComponent
extends Area2D

@onready var collision_shape : CollisionShape2D = $CollisionShape2D

@export var health_status : HealthStatusComponent = null:
	set(c):
		if c != health_status:
			health_status = c
			update_configuration_warnings()
			
func _get_configuration_warnings():
	var warnings = []

	if health_status == null:
		warnings.append("HitBoxComponent must have an assigned HealthStatusComponent")

	# Returning an empty array means "no warning".
	return warnings
