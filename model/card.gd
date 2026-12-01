extends Item
class_name Card

signal psub_message(pattern, channel, message)

var type: GameDesign.CARD_TYPE
var label: String
var image: String
var color: String
var outcomes: Array
var lock: String
var rarity: GameDesign.RARITY
var targets: CardsQuery
var effects: Dictionary
var in_game: bool = false:
    set(new_value):
        in_game = new_value
        if in_game:
            subscribe_to_events()
        else:
            unsubscribe_to_events()

func _init(_type: GameDesign.CARD_TYPE, _label: String, _image: String, _color: String, _outcomes: Array, _rarity: GameDesign.RARITY, _effects: Dictionary = {}) -> void:
    id = UUID.v4()
    type = _type
    if type == GameDesign.CARD_TYPE.PLAYER:
        states.append(STATE.PLAYABLE)
    label = _label
    image = _image
    color = _color
    outcomes = _outcomes
    rarity = _rarity
    effects = _effects
    #EventBus.subscribe("card/%s/played" % id, self)
    self.psub_message.connect(_on_game_event)
    
func subscribe_to_events() -> void:
    for event: String in effects.keys():
        EventBus.subscribe(event, self)
        
func unsubscribe_to_events() -> void:
    for event: String in effects.keys():
        EventBus.unsubscribe(event, self)
    
func _on_game_event(_pattern: String, channel: String, _message: Variant) -> void:
    if !in_game:
        return
    var effect: Callable = effects[channel]
    effect.call(self)
    EventBus.publish("card/effect_applied", { "card_id": self.id, "label": self.label, "trigger": channel } )
