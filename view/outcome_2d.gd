extends MarginContainer
class_name Outcome2D

signal selected
        
@export var card: Card:
    set(new_value):
        card = new_value
        _refresh()
        
@export var outcome_data: Dictionary:
    set(new_value):
        outcome_data = new_value
        _refresh()
        
@export var enabled: bool = false:
    set(new_value):
        enabled = new_value
        _refresh()
        
@export var parent_selectable: bool = false:
    set(new_value):
        parent_selectable = new_value
        _refresh()
        
func _refresh() -> void:
    mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if enabled or parent_selectable else Control.CURSOR_ARROW
    $MarginContainer/Description.text = outcome_data.description.format(Utils.icons_images)
    if card and card.color:
        $Shadow.modulate = Palette.SHADOW_COLOR[card.color]
    mouse_filter = Control.MOUSE_FILTER_PASS if enabled else Control.MOUSE_FILTER_IGNORE

func _on_gui_input(event: InputEvent) -> void:
    if enabled and event is InputEventMouseButton:
        if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
            GameState.apply_outcome(card, outcome_data)
            selected.emit()
