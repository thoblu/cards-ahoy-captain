extends Item
class_name BoosterPack

var title: String
var content: Array = []
var stats_by_card_type: Dictionary = {}

func _init(_title: String, _content: Array) -> void:
    id = UUID.v4()
    title = _title
    content = _content
    for card: Card in content:
        if !stats_by_card_type.has(card.type):
            stats_by_card_type[card.type] = 0
        stats_by_card_type[card.type] += 1
