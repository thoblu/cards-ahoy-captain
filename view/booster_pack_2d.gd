extends Node2D
class_name BoosterPack2D

signal selected
signal psub_message(pattern, channel, message)

var booster_pack: BoosterPack:
    set(new_value):
        booster_pack = new_value
        EventBus.subscribe("item/%s/*" % booster_pack.id, self)
        _refresh()

const HIGHLIGHT_SCALE: float = 1.1

var highlighted: bool = false

var flip_tween: Tween
var _highlight_tween: Tween
var scale_tween: Tween
var revealed: bool = false

func _ready() -> void:
    psub_message.connect(_on_sub_message)

func _on_sub_message(_pattern: String, channel: String, message: Variant) -> void:
    var short_channel: String = channel.replace("item/%s/" % booster_pack.id, "")
    if !booster_pack:
        return
    match short_channel:
        "metadata_changed":
            _refresh()
        "states_changed":
            _refresh()

func _on_area_2d_mouse_entered() -> void:
    if booster_pack and booster_pack.has_state(Item.STATE.BUYABLE):
        booster_pack.set_state(Item.STATE.FOCUSED)

func _on_area_2d_mouse_exited() -> void:
    if !booster_pack:
        return
    booster_pack.unset_state(Item.STATE.FOCUSED)
    Input.set_default_cursor_shape(Input.CURSOR_ARROW)
    
func _on_area_2d_input_event(viewport: Node, event: InputEvent, shape_idx: int) -> void:
    
    if !booster_pack:
        return
        
    if event is InputEventMouseMotion:
        if booster_pack.has_state(Item.STATE.BUYABLE):
            Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)
    
    if event is InputEventMouseButton:
        if event.button_index == MOUSE_BUTTON_LEFT and event.is_released():
            if booster_pack.has_state(Item.STATE.BUYABLE):
                GameState.buy_item(booster_pack)
            
func _refresh() -> void:
    %Title.text = booster_pack.title
    var description: String = "Included :\n"
    for card_type in booster_pack.stats_by_card_type.keys():
        var quantity: int = booster_pack.stats_by_card_type[card_type]
        var color: Color = GameDesign.CARD_TYPE_COLOR[card_type]
        description += "  - [color=%s][outline_color=%s]%s %s%s[/outline_color][/color]\n" % [color.to_html(false), color.to_html(false), str(quantity), GameDesign.CARD_TYPE_DESCRIPTION[card_type], "" if quantity <= 1 else "s"]
    %Description.text = description
    if booster_pack.has_meta("price"):
        %PriceContainer.show()
        %PriceLabel.text = str(booster_pack.get_meta("price"))
    if booster_pack.has_state(Item.STATE.BUYABLE):
        %PriceContainer.modulate = Color.WHITE
    else:
        %PriceContainer.modulate = Color(Color.WHITE, 0.4)
    
    if booster_pack.has_state(Item.STATE.HIDDEN):
        unreveal()
        return
    
    reveal()
    if booster_pack.has_state(Item.STATE.FOCUSED):
        highlight()
    else:
        unhighlight()
        
func reveal(duration: float = 0.3, with_bump: bool = true) -> void:
    if revealed:
        return
    play_sound("flip", 0.5)
    if flip_tween:
        flip_tween.stop()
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

func play_sound(sound: String, volume: float = 1.0):
    if !GameState.sounds_activated:
        return
    $AudioStreamPlayer.stream = Utils.sounds[sound]
    $AudioStreamPlayer.volume_linear = volume
    $AudioStreamPlayer.play()
