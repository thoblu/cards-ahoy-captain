@tool
extends Node2D

@export var icon: Texture2D:
    set(new_value):
        icon = new_value
        _refresh()
        
@export var color: Color = Color("2e222f"):
    set(new_value):
        color = new_value
        _refresh()
        
@export var icon_color: Color = Color("c7dcd0"):
    set(new_value):
        icon_color = new_value
        _refresh()
        
@export var background_color: Color = Color.TRANSPARENT:
    set(new_value):
        background_color = new_value
        _refresh()
        
@export var label: String:
    set(new_value):
        label = new_value
        _refresh()

func _refresh() -> void:
    $Background.modulate = background_color
    $Icon.texture = icon
    $Icon.modulate = icon_color
    $TagLeftBackground.modulate = color
    $MarginContainer/NinePatchRect.modulate = color
    $MarginContainer/MarginContainer/Label.modulate = color
    $MarginContainer/MarginContainer/Label.text = label
