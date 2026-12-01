extends Node
class_name Event

enum TYPE {
    
    # turns
    SHIFT,
    
    # cards lifecycle
    CARD_CREATED,
    CARD_DESTROYED,
    
    # draw pile
    CARD_PICKED_FROM_DRAW_PILE,
    
    # hand
    CARD_ADDED_TO_HAND,
    CARD_REMOVED_FROM_HAND,
}

var type: TYPE
var payload: Dictionary

func _init(_type: TYPE, _payload: Dictionary) -> void:
    self.type = _type
    self.payload = _payload

func _to_string() -> String:
    return "{ %s, %s }" % [GameDesign.EVENT_TYPE.find_key(self.type), self.payload]
