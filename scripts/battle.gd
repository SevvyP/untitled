class_name Battle
extends Node2D

signal card_reward_chosen(card : CardInstance)
signal combat_won_next()

@onready var cards_view: CardsView = $cards_view
@onready var end_turn_reference: Button = $end_turn
@onready var input_manager : Node2D = $input_manager
@onready var enemy_encounter : EnemyEncounter = $enemy_encounter
@onready var character_reference : Character = $character
@onready var current_mana : Label = $current_mana
@onready var base_mana : Label = $base_mana
@onready var reward_screen : PackedScene = preload("res://prefabs/reward_screen.tscn")
@onready var run_lost_screen : PackedScene = preload("res://prefabs/run_lost_screen.tscn")

## Reference to the character being played this run. This is a global reference, so changes made
## during this combat will persist during the run. For example, taking damage should persist into
## the next battle
var character_instance : CharacterInstance

## Refences to the enemies loaded from the encounter
var enemies : Array[EnemyInstance] = []

## The default hand size. Modificatoins should be handled by the BattleState
const HAND_SIZE := 5

## True when the game state is updating and player interactions should be paused
var is_BattleState_updating: bool = false

## True when the round is over and actions should stop resolving
var is_round_over : bool = false


## update state displays
func _process(_delta: float) -> void:
	if not is_round_over:
		base_mana.text = str(character_instance.base_mana)
		current_mana.text = str(BattleState.current_mana)
	

## Sets up battle given a starting deck, the player character, and the enemies to fight
func setup(deck : Array[CardInstance], character : CharacterInstance, enemy_encounter_data : EnemyEncounterData):
	assert(deck and character and enemy_encounter_data, "missing needed data to setup battle")
	
	BattleState.reset()
	
	# set up character
	character_instance = character
	character_reference.setup(character_instance)
	character_instance.died.connect(_on_player_died.bind(character_instance))
	
	# update initial game state
	BattleState.current_mana = character_instance.base_mana
	
	# set up enemy encounter
	var enemy_death_signals : Dictionary[Enemy, Signal] = enemy_encounter.setup(enemy_encounter_data)
	for enemy in enemy_death_signals:
		enemies.append(enemy.enemy)
		enemy_death_signals[enemy].connect(_on_enemy_died.bind(enemy))
	
	input_manager.card_play_requested.connect(_on_card_play_requested)

	# hacky way to prevent issues with the first card dealt
	await get_tree().create_timer(0.15).timeout

	# TODO: randomize() seed the global RNG for shuffle()
	BattleState.build_deck(deck)

	# update the starting states for deck and discard
	cards_view.update_deck_visual(BattleState.deck.size())
	cards_view.update_discard_visual(BattleState.discard)

	is_BattleState_updating = true
	end_turn_reference.disabled = true

	for i in range(HAND_SIZE):
		await draw_card()

	is_BattleState_updating = false
	end_turn_reference.disabled = false

## Resolves the end of the player's turn, triggers enemy turns, resolves the start 
## of the player's next turn, then draws a new hand
func _on_button_pressed() -> void:
	if is_BattleState_updating:
		return

	is_BattleState_updating = true

	# disable the button
	end_turn_reference.disabled = true

	# resolve any actions

	# discard hand
	await discard_hand()

	# trigger enemy turns
	# TODO: pass in any targets if more than just player
	for enemy_instance in enemies:
		await enemy_instance.execute_next_turn([character_instance])
	if is_round_over:
		return

	# resolve start of next player turn
	character_instance.vulnerable -= 1
	if character_instance.vulnerable < 0:
		character_instance.vulnerable = 0
	character_instance.block = 0
	BattleState.current_mana = character_instance.base_mana

	# draw a new hand
	for i in range(HAND_SIZE):
		await draw_card()

	# start new turn
	is_BattleState_updating = false
	end_turn_reference.disabled = false

## Signal recieved from input manager to attempt to play a card
func _on_card_play_requested(card: Card) -> void:
	var card_instance: CardInstance = card.card_instance
	if is_BattleState_updating or card_instance == null or not BattleState.hand.has(card_instance):
		await card.return_to_hand()
		return
	
	# handle mana
	if card.card_instance.data.cost > BattleState.current_mana:
		card.is_animating = false
		card.return_to_hand()
		card.stop_dragging()
		var tween : Tween = get_tree().create_tween()
		var animation : AnimationPlayer = character_reference.get_node("animation")
		tween.tween_callback(animation.play.bind("not_enough_mana", 0.0, 0.5))
		await tween.finished
		return
	else:
		BattleState.current_mana -= card.card_instance.data.cost
		
	is_BattleState_updating = true
	
	card.z_index = CardsView.ANIMATION_Z_INDEX

	await cards_view.animate_card_play(card)

	await discard_card(card.card_instance)
	
	await resolve_card_effects(card)
	
	await cards_view.animate_hand_layout(BattleState.hand)
	
	is_BattleState_updating = false


## Resolve the effects of a card
func resolve_card_effects(card: Card) -> void:
	for action in card.card_instance.data.ability.actions:
		match action.get_effect_type(action.effect):
			Action.EffectTargetType.CHOSEN_ENEMY:
				var target = _get_chosen_enemy(card)
				action.execute(target)
			Action.EffectTargetType.CHOSEN_ALLY:
				action.execute(character_instance)
			Action.EffectTargetType.NONE:
				if not action.action_requests_change_to_BattleState.is_connected(_apply_BattleState_effect):
					action.action_requests_change_to_BattleState.connect(_apply_BattleState_effect)
				action.execute()

## Helper function for actions which effect the game state (ex: draw, gain mana)
func _apply_BattleState_effect(action : Action) -> void:
	match action.effect:
		Action.Effect.DRAW:
			for i in range(action.modifier):
				await draw_card()

		#Action.Effect.GAIN_MANA:
			#BattleState.mana += amount

		#Action.Effect.GAIN_GOLD:
			#BattleState.gold += amount

## Draws one logical card and animates it entering the hand.[br]
## Shuffles the discard pile into the deck when necessary.
func draw_card() -> void:
	if BattleState.deck.is_empty() and BattleState.discard.is_empty():
		# nothing to draw
		# TODO: show some sort of visual queue that there's no more cards 
		return

	# shuffle the discard into the deck
	if BattleState.deck.is_empty():
		await shuffle_discard_into_deck()
		# small pause before drawing the next card
		await get_tree().create_timer(0.15).timeout

	var card_instance: CardInstance = BattleState.draw_card()
	assert(card_instance, "draw card did not result in a card being drawn")

	await cards_view.animate_draw(card_instance, BattleState.hand)
	cards_view.update_deck_visual(BattleState.deck.size())


## Moves a card from from the hand to the discard pile
func discard_card(card_instance: CardInstance) -> void:
	assert(BattleState.hand.has(card_instance), "attempted to discard a card that isn't in hand")
	BattleState.discard_card(card_instance)
	await cards_view.animate_discard(card_instance)
	cards_view.update_discard_visual(BattleState.discard)


## Discards every card currently in the hand
func discard_hand() -> void:
	var cards: Array[CardInstance] = BattleState.hand.duplicate()
	cards.reverse()

	for card_instance in cards:
		BattleState.discard_card(card_instance)

	await cards_view.animate_discard_hand(cards)
	cards_view.update_discard_visual(BattleState.discard)
	
	# add a small pause before the next action
	await get_tree().create_timer(0.15).timeout

## Shuffles discarded cards into the deck and animates the shuffle.
func shuffle_discard_into_deck() -> void:
	if BattleState.discard.is_empty():
		return

	var cards_to_shuffle: Array[CardInstance] = BattleState.discard.duplicate()
	BattleState.shuffle_discard_into_deck()
	await cards_view.animate_shuffle(cards_to_shuffle)
	cards_view.update_deck_visual(BattleState.deck.size())
	cards_view.update_discard_visual(BattleState.discard)


## Moves a card from the hand or discard pile to the top of the deck.[br]
## Animates the transition based on the card's original pile.[br]
## NOTE: if we add additional piles (i.e. exhaust), this may need to be extended.[br]
## TODO: test this
func move_to_deck(card_instance: CardInstance) -> void:
	var was_in_hand: bool = BattleState.hand.has(card_instance)
	var was_in_discard: bool = BattleState.discard.has(card_instance)
	assert(was_in_hand or was_in_discard, "trying to move a nonexistant card to the deck")

	BattleState.move_to_deck(card_instance)

	if was_in_hand:
		await cards_view.animate_hand_card_to_deck(card_instance)
		await cards_view.animate_hand_layout(BattleState.hand)
	else:
		await cards_view.animate_card_from_discard_to_deck(card_instance)

	cards_view.update_deck_visual(BattleState.deck.size())
	cards_view.update_discard_visual(BattleState.discard)
	

## Handles the signal emitted by an enemy when killed. If the enemy was the last reamaining enemy,
## end the combat as a win
func _on_enemy_died(dead_enemy: Enemy) -> void:
	await dead_enemy.animate_death()
	enemies.erase(dead_enemy.enemy)
	dead_enemy.kill()
	if enemies.size() == 0:
		is_round_over = true
		combat_won()

## Handles the signal emitted when the player is killed
func _on_player_died(dead_player: CharacterInstance) -> void:
	is_round_over = true
	await character_reference.animate_death()
	combat_lost()
	
## Wrap up the combat scene and display rewards
## TODO: handle randomization of rewards
func combat_won() -> void:
	var rewards = reward_screen.instantiate()
	rewards.reward_chosen.connect(_on_reward_chosen.bind())
	rewards.next_pressed.connect(_on_rewards_next_pressed.bind())
	cards_view.queue_free()
	end_turn_reference.queue_free()
	self.add_child(rewards)
	
## Wrap up the combat scene and display the run lost screen
func combat_lost() -> void:
	var round_lost = run_lost_screen.instantiate()
	for child in get_children():
		child.queue_free()
	get_tree().current_scene.add_child(round_lost)

## Roundabout way to bus rewards selected back to main
func _on_reward_chosen(card : CardInstance):
	card_reward_chosen.emit(card)
	
## Roundabout way to bus next button pressed back to main
func _on_rewards_next_pressed():
	get_tree().paused = false
	combat_won_next.emit()
	

## Parse card target into an enemy reference
func _get_chosen_enemy(card: Card) -> EnemyInstance:
	for area in card.targets:
		if not is_instance_valid(area):
			continue

		var enemy_view := area.owner as Enemy
		if enemy_view != null and enemy_view.enemy.current_health > 0:
			return enemy_view.enemy

	return null
