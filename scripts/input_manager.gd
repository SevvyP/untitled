extends Node2D

@onready var play_box : CollisionShape2D = $"../play_box/CollisionShape2D"
const COLLISION_MASK_CARD: int = 1
const COLLISION_MASK_PLAY_BOX: int = 2
const MOUSE_Y_SNAPBACK_THRESHOLD := 1080
const AIMING_CARD_POSITION := Vector2(960, 608)

var dragged_card: Card = null
var aiming : bool = false

signal card_play_requested(carde : Card)

## Process state of dragged card if a card is being dragged
func _process(_delta: float) -> void:
	if dragged_card and not aiming:
		dragged_card.global_position = get_global_mouse_position()
		dragged_card.rotation = 0
		
		# for single target cards, if they're in the play box display the targeting arrow
		if dragged_card.card_instance.is_single_target and is_dragged_card_in_play_box():
			aiming = true
			Events.card_aim_started.emit(dragged_card)
			
	if aiming:
		dragged_card.global_position = AIMING_CARD_POSITION
		
		if get_global_mouse_position().y > MOUSE_Y_SNAPBACK_THRESHOLD:
			aiming = false
			Events.card_aim_ended.emit(dragged_card)
			dragged_card.stop_dragging()
			await dragged_card.return_to_hand()
			dragged_card = null

## Handles mouse presses and releases for dragging cards.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				if dragged_card:
					return

				var top_card: Card = get_top_card_at_position(get_global_mouse_position())

				if not top_card or top_card.is_animating:
					return

				dragged_card = top_card
				dragged_card.start_dragging()
			else:
				if not dragged_card:
					return
					
				var card := dragged_card
				var should_play := _should_play_dragged_card()
				_end_aim()
				dragged_card = null
				
				if should_play:
					card_play_requested.emit(card)
				else:
					card.stop_dragging()
					await card.return_to_hand()
					
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			if event.pressed:
				if dragged_card:
					if aiming:
						aiming = false
						Events.card_aim_ended.emit(dragged_card)
					# need to set dragged card to null right away to avoid the left click release
					# triggering the card to be played anyways
					var card = dragged_card
					dragged_card = null
					card.stop_dragging()
					await card.return_to_hand()
				


## Returns the topmost interactive card at the given global position.[br]
## Uses physics queries because the card's parent is a Node2D pivot.
func get_top_card_at_position(global_click_pos: Vector2) -> Card:
	var space_state := get_world_2d().direct_space_state

	# Set up a physics point query at the mouse position
	var query := PhysicsPointQueryParameters2D.new()
	query.position = global_click_pos
	query.collision_mask = COLLISION_MASK_CARD
	query.collide_with_areas = true
	query.collide_with_bodies = false # Ignore player/walls, only look for card Areas

	# Intersect point returns an array of dictionaries representing all overlapping areas
	var results := space_state.intersect_point(query)

	if results.is_empty():
		return null

	var highest_card: Card = null
	var highest_index: int = -1

	# Evaluate every card under the mouse cursor
	for result in results:
		var area: Area2D = result["collider"] as Area2D

		if not area:
			continue

		var card: Card = area.get_parent() as Card

		if not card or card.is_animating:
			continue

		# get_index() returns its position in the Scene Tree
		var current_index: int = card.get_index()

		# The higher the index, the later it was added, meaning it draws on top
		if current_index > highest_index:
			highest_index = current_index
			highest_card = card

	return highest_card
	
	
## Returns whether the dragged card is fully within the play box
func is_dragged_card_in_play_box() -> bool:
	var card_area_collision_shape : CollisionShape2D = dragged_card.get_node("Area2D").get_node("CollisionShape2D")
	var outer_rect := play_box.shape.get_rect()
	var inner_rect := card_area_collision_shape.shape.get_rect()

	# apply transform
	outer_rect = (play_box.global_transform * outer_rect).abs()
	inner_rect = (card_area_collision_shape.global_transform * inner_rect).abs()

	return outer_rect.encloses(inner_rect)
	
## helper function for targeted cards	
func _end_aim() -> void:
	if not aiming:
		return

	aiming = false
	Events.card_aim_ended.emit(dragged_card)
	

## True if non single-target card in play box or single target card is aiming at a valid target
func _should_play_dragged_card() -> bool:
	if not dragged_card:
		return false
	
	if not dragged_card.card_instance.is_single_target and is_dragged_card_in_play_box():
		return true
		
	if dragged_card.targets.size() > 0:
		return true
		
	return false
	
