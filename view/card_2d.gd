@tool
extends Node2D
class_name Card2D

const HIGHLIGHT_SCALE: float = 1.1

signal psub_message(pattern, channel, message)
signal selected

var card: Card:
    set(new_value):
        card = new_value
        EventBus.subscribe("card/%s/*" % card.id, self)
        EventBus.subscribe("item/%s/*" % card.id, self)
        _refresh()
        
var background_color: Color = Color("c7dcd0"):
    set(new_value):
        background_color = new_value
        _refresh()
        
var has_shadow: bool = true:
    set(new_value):
        has_shadow = new_value
        _refresh()

var _highlight_tween: Tween

var _drag_start_position: Vector2
var _drag_mouse_offset: Vector2

var highlighted: bool = false

var flip_tween: Tween
var scale_tween: Tween
var revealed: bool = false

var stacked: bool = false:
    set(new_value):
        stacked = new_value
        _refresh()

func _ready() -> void:
    name = card.id
    $Front/Content/ProgressBar.size.y = 4
    psub_message.connect(_on_sub_message)
    $Front/Content/Area2D/CollisionShape2D.shape = $Front/Content/Area2D/CollisionShape2D.shape.duplicate()
    
func _on_sub_message(_pattern: String, channel: String, message: Variant) -> void:
    var short_channel: String = channel.replace("card/%s/" % card.id, "").replace("item/%s/" % card.id, "")
    if short_channel == "destroyed":
        destroy()
    if !card:
        return
    match short_channel:
        "metadata_changed":
            _refresh_metadata()
        "states_changed":
            _refresh_states()
    
func _process(_delta: float) -> void:
    if card and card.states and card.states.has(Item.STATE.GRABBED):
        self.global_position = get_viewport().get_mouse_position() + _drag_mouse_offset
        
func _refresh() -> void:
    if !card:
        return
        
    $Front/Content/Title.text = card.label
    #$Front/Content/Background.modulate = background_color
    #if card.lock and !card.lock.is_empty():
        #$Front/Content/LockTag.show()
        #$Front/Content/LockTag.label = card.lock
    #else:
        #$Front/Content/LockTag.hide()
    #if GameState.cards.has(card.id):
        #_refresh_metadata()
    #$Front/Content/FullSizeContent.hide()
    $Front/Content/StandardContent.show()
    for outcome_2d in $Front/Content/Outcomes.get_children():
        outcome_2d.queue_free()
    for outcome in card.outcomes:
        var outcome_2d: Outcome2D = load("res://view/outcome_2d.tscn").instantiate()
        outcome_2d.outcome_data = outcome
        outcome_2d.card = card
        outcome_2d.selected.connect(func():
            bump(false)
            selected.emit()
        )
        $Front/Content/Outcomes.add_child(outcome_2d)
    if card.image and card.image != "null":
        if card.outcomes.size() == 2 or card.id == GameState.ship_card:
            $Front/Content/StandardContent/CenterContainer.position.y = -68.0
        else:
            $Front/Content/StandardContent/CenterContainer.position.y = -48.0
        $Front/Content/StandardContent/CenterContainer/Control/Image.texture = load("res://assets/cards_illustrations/" + card.image + ".png")
        $Front/Content/StandardContent/CenterContainer/Control/Image.show()
    else:
        $Front/Content/StandardContent/CenterContainer/Control/Image.hide()
    if card.color:
        $Front/Content/CardFrameVector.modulate = Palette.COLOR[card.color]
        var shadow_color: Color = Palette.SHADOW_COLOR[card.color]
        $Front/Content/CardFrameLinesVector.modulate = shadow_color
        $Front/Content/CardBannerShadowVector.modulate = shadow_color
    if stacked:
        $Front/Content/Area2D/CollisionShape2D.position.y = 250
        $Front/Content/Area2D/CollisionShape2D.shape.size.y = 60
    _refresh_metadata()
    _refresh_states()
    
func _refresh_metadata() -> void:
    #if !card.has_meta("health_points"):
        #$Front/Content/ProgressBar.hide()
    #else:
        #$Front/Content/ProgressBar.show()
        #$Front/Content/ProgressBar.size.x = card.get_meta("max_health_points") * 4
        #$Front/Content/ProgressBar.max_value = card.get_meta("max_health_points")
        #$Front/Content/ProgressBar.value = card.get_meta("health_points")
    if card.has_meta("price") and card.has_state(Item.STATE.FOR_SALE):
        %PriceContainer.show()
        %PriceLabel.text = str(card.get_meta("price"))
    else:
        %PriceContainer.hide()
    
func reveal(duration: float = 0.3, with_bump: bool = true) -> void:
    if revealed:
        return
    play_sound("flip", 0.5)
    if flip_tween:
        flip_tween.stop()
    $Front.show()
    flip_tween = create_tween()
    flip_tween.tween_property($Back, "scale:x", 0.0, duration / 2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
    flip_tween.parallel().tween_property($Front, "scale:x", 1.0, duration / 2).set_delay(duration / 4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
    if with_bump:
        bump(true, duration, 0.5)
    revealed = true
    
        
func unreveal(duration: float = 0.2, with_bump: bool = false) -> void:
    if !revealed:
        return
    if flip_tween:
        flip_tween.stop()
    flip_tween = create_tween()
    flip_tween.tween_property($Front, "scale:x", 0.0, duration / 2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
    flip_tween.chain().tween_property($Back, "scale:x", 1.0, duration / 2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
    if with_bump:
        bump(true, duration)
    revealed = false
    
func bump(with_jump: bool = true, duration: float = 0.25, bump_scale: float = 1.0, bump_displacement: float = 30) -> void:
    if scale_tween:
        scale_tween.stop()
    scale_tween = create_tween()
    var start_scale: Vector2 = $Front/Content.scale
    var computed_scale: float = start_scale.x + (start_scale.x * HIGHLIGHT_SCALE - start_scale.x) * bump_scale
    scale_tween.tween_property($Back/Content, "scale", Vector2(computed_scale, computed_scale), duration / 2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
    scale_tween.parallel().tween_property($Front/Content, "scale", Vector2(computed_scale, computed_scale), duration / 2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
    scale_tween.chain().tween_property($Back/Content, "scale", start_scale, duration / 2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
    scale_tween.parallel().tween_property($Front/Content, "scale", start_scale, duration / 2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
    if with_jump:
        var position_y: float = $Back.position.y
        var tween_back: Tween = create_tween()
        tween_back.tween_property($Back, "position:y", position_y - bump_displacement * bump_scale, duration / 2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
        tween_back.chain().tween_property($Back, "position:y", position_y, duration / 2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
        var tween_front: Tween = create_tween()
        tween_front.tween_property($Front, "position:y", position_y - bump_displacement * bump_scale, duration / 2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
        tween_front.chain().tween_property($Front, "position:y", position_y, duration / 2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
        
func highlight(duration: float = 0.2) -> void:
    highlighted = true
    if _highlight_tween:
        _highlight_tween.stop()
    _highlight_tween = create_tween()
    _highlight_tween.tween_property($Back/Content, "scale", Vector2(HIGHLIGHT_SCALE, HIGHLIGHT_SCALE), duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
    _highlight_tween.parallel().tween_property($Front/Content, "scale", Vector2(HIGHLIGHT_SCALE, HIGHLIGHT_SCALE), duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
    #z_index = 100
    await _highlight_tween.finished

func unhighlight(duration: float = 0.1) -> void:
    highlighted = false
    if _highlight_tween:
        _highlight_tween.stop()
    _highlight_tween = create_tween()
    _highlight_tween.tween_property($Back/Content, "scale", Vector2.ONE, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
    _highlight_tween.parallel().tween_property($Front/Content, "scale", Vector2.ONE, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
    #z_index = 10
    await _highlight_tween.finished

func _on_area_2d_mouse_entered() -> void:
    if card and (card.has_state(Item.STATE.ENABLED) or card.has_state(Item.STATE.BUYABLE) or card.has_state(Item.STATE.SELECTABLE)):
        card.set_state(Item.STATE.FOCUSED)

func _on_area_2d_mouse_exited() -> void:
    if !card:
        return
    card.unset_state(Item.STATE.FOCUSED)
    Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func _on_area_2d_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
    if !card:
        return
        
    if event is InputEventMouseMotion:
        if card.has_state(Item.STATE.BUYABLE) or card.has_state(Item.STATE.SELECTABLE):
            Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)
    
    if event is InputEventMouseButton:
        if event.button_index == MOUSE_BUTTON_LEFT and event.is_released():
            if card.has_state(Item.STATE.BUYABLE):
                play_sound("flip", 0.5)
                reparent(Cards2d)
                GameState.buy_item(card)
            elif card.has_state(Item.STATE.SELECTABLE):
                GameState.replace_upgrade(card.id)
            
func get_targets() -> Array:
    var targets: Array = ["discardpile"]
    if card.targets:
        targets.append_array(GameState.query_cards(card.targets))
    return targets
            
func destroy(duration: float = 0.2) -> void:
    if scale_tween:
        scale_tween.stop()
    scale_tween = create_tween()
    scale_tween.tween_property($Front, "scale:x", 0.0, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
    scale_tween.parallel().tween_property($Back, "scale:x", 0.0, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
    var tween_destroy: Tween = create_tween()
    tween_destroy.parallel().tween_property(self, "modulate", Color.TRANSPARENT, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
    await scale_tween.finished
    queue_free()
                
func _refresh_states() -> void:
    if card.has_state(Item.STATE.HIDDEN):
        unreveal()
        return
    
    for outcome_2d in $Front/Content/Outcomes.get_children():
        outcome_2d.enabled = card.has_state(Item.STATE.ENABLED)
        outcome_2d.parent_selectable = card.has_state(Item.STATE.BUYABLE) or card.has_state(Item.STATE.SELECTABLE)
    reveal()
    if card.has_state(Item.STATE.FOCUSED):
        highlight()
    else:
        unhighlight()
    #$Front/Content/CardShadow.visible = card.has_state(Item.STATE.PLACED)
    #$Back/Content/CardShadow.visible = card.has_state(Item.STATE.PLACED)
    if card.has_state(Item.STATE.BUYABLE):
        %PriceContainer.modulate = Color.WHITE
    else:
        %PriceContainer.modulate = Color(Color.WHITE, 0.4)
    
    if card.has_meta("price") and card.has_state(Item.STATE.FOR_SALE):
        %PriceContainer.show()
        %PriceLabel.text = str(card.get_meta("price"))
    else:
        %PriceContainer.hide()
    
func take_damage(amount: int) -> void:
    shake()
    card.set_metadata("health_points", max(0, card.get_meta("health_points") - amount))

func _on_area_2d_2_body_entered(body: Node2D) -> void:
    EventBus.publish("hit")
    take_damage(1)
    body.queue_free()
    
func shake() -> void:
    var shaker = get_node("ShakerComponent2D")
    shaker.play_shake()
    
func play_sound(sound: String, volume: float = 1.0):
    if !GameState.sounds_activated:
        return
    $AudioStreamPlayer.stream = Utils.sounds[sound]
    $AudioStreamPlayer.volume_linear = volume
    $AudioStreamPlayer.play()
