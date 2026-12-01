extends Node2D

const CARD_SIZE: Vector2 = Vector2(305*.7, 409*.7)
const MAX_MARGIN: float = 8.0

var cards: Array[String] = []
var tween: Tween
    
func add_card(card_id: String) -> void:
    #cards.append(card_id)
    #_refresh()
    pass
    
func remove_card(card_id: String) -> void:
    #cards.erase(card_id)
    #_refresh()
    pass
    
func _refresh() -> void:
    if tween:
        tween.stop()
    tween = create_tween()
    for i in cards.size():
        var card_2d = Cards2d.cards_2d[cards[i]]
        tween.parallel().tween_property(card_2d, "global_position", self.global_position - Vector2(0, CARD_SIZE.y / 2) + Vector2((CARD_SIZE.x + MAX_MARGIN) * (i - GameState.hand.size() / 2.0), 0), 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
