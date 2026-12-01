extends Node2D

var cards_2d: Dictionary = {}

@onready var card_scene: PackedScene = load("res://view/card_2d.tscn")

func add_card(card: Card) -> Card2D:
    var card2d = create_card_2d(card)
    card2d.card = card
    cards_2d[card.id] = card2d
    add_child(card2d)
    return card2d
    
func create_card_2d(card: Card) -> Card2D:
    var card2D: Card2D = card_scene.instantiate()
    card2D.card = card
    return card2D
    
func remove_card(card_id: String) -> void:
    cards_2d[card_id].queue_free()
    cards_2d.erase(card_id)
    
func clear() -> void:
    for card_id: String in cards_2d.keys():
        if cards_2d[card_id]:
            cards_2d[card_id].queue_free()
        cards_2d.erase(card_id)
