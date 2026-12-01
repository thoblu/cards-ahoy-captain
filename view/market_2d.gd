extends Control

signal psub_message(pattern, channel, message)

@onready var card_scene: PackedScene = load("res://view/card_2d.tscn")
@onready var booster_pack_scene: PackedScene = load("res://view/booster_pack_2d.tscn")
@onready var placehoder_scene: PackedScene = load("res://view/card_placeholder_2d.tscn")

func _ready() -> void:
    psub_message.connect(_on_sub_message)
    EventBus.subscribe("market/*", self)
    for i in GameDesign.MARKET_ITEMS_QUANTITY:
        var placeholder_2d: Placeholder2D = placehoder_scene.instantiate()
        %ItemsPlaceholders.add_child(placeholder_2d)
    
func _on_sub_message(_pattern: String, channel: String, _message: Variant) -> void:
    match channel:
        "market/rolled":
            _on_market_rolled.call()
        "market/deactivated":
            _on_market_deactivated()

func _on_market_rolled() -> void:
    for item: Node2D in %Items.get_children():
        item.queue_free()
    for i in GameState.market_items.size():
        var item: Item = GameState.market_items[i]
        if item is BoosterPack:
            var booster_pack_2d: BoosterPack2D = create_booster_pack_2d(item)
            booster_pack_2d.selected.connect(func() -> void:
                GameState.deactivate_market()
            )
            %Items.add_child(booster_pack_2d)
            booster_pack_2d.global_position = %ItemsPlaceholders.get_children()[i].global_position
        elif item is Card:
            var card_2d: Card2D = Cards2d.add_card(item)
            card_2d.reparent(%Items)
            card_2d.global_position = %ItemsPlaceholders.get_children()[i].global_position
            
func _on_market_deactivated() -> void:
    for item in %Items.get_children():
        item.queue_free()
    for item: Item in GameState.market_items:
        if item is Card:
            Cards2d.remove_card(item.id)
    
func create_booster_pack_2d(booster_pack: BoosterPack) -> BoosterPack2D:
    var booster_pack_2d: BoosterPack2D = booster_pack_scene.instantiate()
    booster_pack_2d.booster_pack = booster_pack
    return booster_pack_2d

func _on_label_pressed() -> void:
    GameState.deactivate_market()
    
func play_sound(sound: String, volume: float = 1.0):
    if !GameState.sounds_activated:
        return
    $AudioStreamPlayer.stream = Utils.sounds[sound]
    $AudioStreamPlayer.volume_linear = volume
    $AudioStreamPlayer.play()
