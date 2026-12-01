extends Control
class_name Placeholder2D

enum STATE {
    TARGETABLE,
    TARGETED,
}

signal psub_message(pattern, channel, message)

@export var id: String

@export var states: Array[STATE] = []

func _ready() -> void:
    EventBus.subscribe("card/grabbed", self)
    psub_message.connect(_on_sub_message)
    
func _on_sub_message(_pattern: String, channel: String, message: Variant) -> void:
    match channel:
        "card/grabbed":
            if message.targets and message.targets.has(self.id):
                set_state(STATE.TARGETABLE)

func _on_area_2d_input_event(viewport: Node, event: InputEvent, shape_idx: int) -> void:
    if event is InputEventMouseButton:
        if has_state(STATE.TARGETED) and event.button_index == MOUSE_BUTTON_LEFT and event.is_released():
            unset_state(STATE.TARGETED)
            unset_state(STATE.TARGETABLE)

func _on_area_2d_mouse_entered() -> void:
    if GameState.dragging_card:
        if has_state(STATE.TARGETABLE):
            Input.set_default_cursor_shape(Input.CURSOR_CAN_DROP)
            set_state(STATE.TARGETED)
        else:
            Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)

func _on_area_2d_mouse_exited() -> void:
    unset_state(STATE.TARGETED)
    GameState.target = null

func set_state(state: STATE) -> void:
    states.append(state)
    match state:
        STATE.TARGETABLE:
            print("placeholder %s is targetable" % id)
            highlight()
        STATE.TARGETED:
            GameState.target = id
    
func unset_state(state: STATE) -> void:
    states.erase(state)
    match state:
        STATE.TARGETABLE:
            unhighlight()
            
func has_state(state: STATE) -> bool:
    return states.has(state)
    
func highlight() -> void:
    pass
    
func unhighlight() -> void:
    pass

func _on_area_2d_2_body_entered(body: Node2D) -> void:
    print("raté !")
    body.queue_free()
