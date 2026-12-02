class_name HealthStatusComponent
extends Node2D

signal died

@onready var progress_bar : ProgressBar = $ProgressBar
@onready var current_health_label : Label = $ProgressBar/CurrentHealthLabel
@onready var max_health_label : Label = $ProgressBar/MaxHealthLabel
@onready var block_label : Label = $BlockLabel
@onready var status_container : HBoxContainer = $VBoxContainer/HBoxContainer
@onready var indicator_scene : PackedScene = preload("res://prefabs/indicator.tscn")
@onready var vulnerable_status : IndicatorData = preload("res://indicators/vulnerable.tres")

var max_health : int = 0
var current_health : int = 0
var current_block : int = 0

## current state of statuses and the amount of each status
var statuses : Dictionary[Indicator.Status, int]

func _process(_delta: float) -> void:
	progress_bar.value = current_health
	progress_bar.max_value = max_health
	current_health_label.text = str(current_health)
	max_health_label.text = str(max_health)
	block_label.text = str(current_block)

func _ready() -> void:
	_reset_status_symbols()

## Reduce health by an amount, with a minimum of 0. If health reaches zero, emit died signal. Apply
## attack-effecting statuses
func take_damage(amount : int) -> void:
	if statuses.has(Indicator.Status.VULNERABLE):
		amount += statuses[Indicator.Status.VULNERABLE]
	if amount >= current_block:
		amount -= current_block
		current_block = 0
		current_health -= amount
	else:
		current_block -= amount
		
	if current_health <= 0:
		current_health = 0
		died.emit()

## add an amount of block		
func block(amount : int) -> void:
	current_block += amount
	
func inflict_status(status : Indicator.Status, amount : int) -> void:
	if statuses.has(status):
		statuses[status] += amount
	else:
		statuses.set(status, amount)
	_reset_status_symbols()

## process next turn actions, like reducing statuses and clearing block
func next_turn() -> void:
	for status in statuses.keys():
		statuses[status] -= 1
		if statuses[status] <= 0:
			statuses.erase(status)
	_reset_status_symbols()
	current_block = 0

## call whenever status conditions could change. updates the status icons	
func _reset_status_symbols() -> void:
	for child in status_container.get_children():
		child.queue_free()
		
	for status in statuses.keys():
		if status == Indicator.Status.VULNERABLE:
			var indicator : Indicator = indicator_scene.instantiate()
			indicator.indicator_data = vulnerable_status
			indicator.modifier_amount = statuses[status]
			status_container.add_child(indicator)
			
	
