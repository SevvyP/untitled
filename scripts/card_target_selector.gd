extends Node2D

const ARC_POINTS := 8

@onready var area_2d: Area2D = $Area2D
@onready var card_arc: Line2D = $CanvasLayer/card_arc

var current_card : Card
var targeting := false


func _ready() -> void:
	Events.card_aim_started.connect(_on_card_aim_started)
	Events.card_aim_ended.connect(_on_card_aim_ended)


func _process(_delta: float) -> void:
	if not targeting:
		return

	area_2d.position = get_local_mouse_position()
	card_arc.points = _get_points()


func _get_points() -> PackedVector2Array:
	var card_shape: CollisionShape2D = current_card.get_node("Area2D/CollisionShape2D")

	# Find the card's center on screen, then convert it to the line's coordinates.
	var center_on_screen := card_shape.get_global_transform_with_canvas().origin
	var start := card_arc.get_global_transform_with_canvas().affine_inverse() * center_on_screen
	var target := card_arc.get_local_mouse_position()

	var points := PackedVector2Array()
	for i in range(ARC_POINTS + 1):
		var t := float(i) / ARC_POINTS
		points.append(Vector2(
			lerpf(start.x, target.x, t),
			lerpf(start.y, target.y, ease_out_cubic(t))
		))

	return points


func ease_out_cubic(number : float) -> float:
	return 1.0 - pow(1.0 - number, 3.0)


func _on_card_aim_started(card: Card) -> void:
	if not card.card_instance.is_single_target:
		return
	
	card.targets.clear()
	
	targeting = true
	area_2d.monitoring = true
	area_2d.monitorable = true
	current_card = card


func _on_card_aim_ended(_card: Card) -> void:
	targeting = false
	card_arc.clear_points()
	area_2d.position = Vector2.ZERO
	area_2d.monitoring = false
	area_2d.monitorable = false
	current_card = null
	
	# reset color
	card_arc.default_color = Color.WHITE


func _on_area_2d_area_entered(area: Area2D) -> void:
	if not current_card or not targeting:
		return
	
	if not current_card.targets.has(area):
		current_card.targets.append(area)
		
	# visually show that a target has been selected
	card_arc.default_color = Color.RED


func _on_area_2d_area_exited(area: Area2D) -> void:
	if not current_card or not targeting:
		return
	
	current_card.targets.erase(area)
	
	# visually show that a target has been left
	card_arc.default_color = Color.WHITE
