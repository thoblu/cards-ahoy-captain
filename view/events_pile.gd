extends Node2D

signal psub_message(pattern, channel, message)

@onready var card_2d_scene: PackedScene = preload("res://view/card_2d.tscn")

const LIMIT: int = 5

func _ready() -> void:
    self.psub_message.connect(_on_message)
    EventBus.subscribe("eventspile/*", self)

func _on_message(pattern: String, channel: String, message: Variant):
    match channel:
        "eventspile/added":
            _on_card_added_to_events_pile(message.card_id)
        "eventspile/picked":
            _on_card_picked_from_events_pile(message.card_id)
        "eventspile/shuffled":
            _on_card_picked_from_events_pile(message.card_id)
    
func _on_card_added_to_events_pile(card_id: String) -> void:
    %CardsCount.text = str(GameState.events_pile.size())
    var card2d: Card2D = Cards2d.add_card(GameState.cards[card_id])
    %CardsStack.add(card2d)
    
func _on_card_picked_from_events_pile(card_id: String) -> void:
    %CardsCount.text = str(GameState.events_pile.size())
    %CardsStack.remove(Cards2d.cards_2d[card_id])
