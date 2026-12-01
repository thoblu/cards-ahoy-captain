extends Node2D

signal psub_message(pattern, channel, message)

var cause: GameDesign.GAMEOVER_CAUSE:
    set(new_value):
        cause = new_value
        _refresh()

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
    psub_message.connect(_on_sub_message)
    EventBus.subscribe("gameover", self)

func _on_sub_message(_pattern: String, channel: String, message: Variant) -> void:
    match channel:
        "gameover":
            _refresh()

func _refresh() -> void:
    $Summary/HBoxContainer/Events/Text.text = "Tales of your %s cards adventure :" % str(GameState.shift_count)
    for outcome_type: GameDesign.OUTCOME_TYPE in GameDesign.OUTCOME_TYPE.values():
        $Summary/HBoxContainer/Events.get_node(GameDesign.OUTCOME_TYPE.find_key(outcome_type)).text = str(GameState.journal[outcome_type]) + " " + GameDesign.OUTCOMES_TEXTS[outcome_type]
    var ship_state_text: String = GameDesign.SHIP_STATE_TEXT.values()[GameDesign.SHIP_STATE_TEXT.size() - 1]
    for step: int in GameDesign.SHIP_STATE_TEXT.keys():
        if GameState.get_stat(GameDesign.STAT.SHIP) <= step:
            ship_state_text = GameDesign.SHIP_STATE_TEXT[step]
            break
    %Summary.text = GameDesign.GAMEOVER_TEXTS[cause].pick_random().format({
        "ship_state": ship_state_text,
        "crew_members": str(GameState.get_stat(GameDesign.STAT.CREW)),
        "gold_coins": str(GameState.get_stat(GameDesign.STAT.GOLD)),
        "treasure_extension": "" if GameState.get_stat(GameDesign.STAT.GOLD) < 4 else " shared with your brave companions,
your rightful share carefully buried away."
    })

func _on_replay_button_pressed() -> void:
    GameState.replay()
