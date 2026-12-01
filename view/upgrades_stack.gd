extends Node2D

signal psub_message(pattern, channel, message)

@onready var card_2d_scene: PackedScene = preload("res://view/card_2d.tscn")

const LIMIT: int = 5

func _ready() -> void:
    self.psub_message.connect(_on_message)
    EventBus.subscribe("upgrades/*", self)

func _on_message(pattern: String, channel: String, message: Variant):
    match channel:
        "upgrades/added":
            _on_card_added_to_upgrades(message.card_id)
        "upgrades/removed":
            _on_card_picked_from_upgrades(message.card_id)
    
func _on_card_added_to_upgrades(card_id: String) -> void:
    var card2d: Card2D = Cards2d.cards_2d[card_id]
    %CardsStack.add(card2d, true, false, true)
    
func _on_card_picked_from_upgrades(card_id: String) -> void:
    var card_2d: Card2D = Cards2d.cards_2d[card_id]
    %CardsStack.remove(card_2d)
    Cards2d.remove_card(card_id)
