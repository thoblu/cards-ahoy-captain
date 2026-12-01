@tool
extends Control

signal psub_message(pattern, channel, message)

@export var icon: Texture2D:
    set(new_value):
        icon = new_value
        _refresh()

@export var value: int:
    set(new_value):
        var old_value: int = value
        value = new_value
        _refresh_value(old_value)
        
@export var stat: GameDesign.STAT = -1:
    set(new_value):
        _unbind_stat(stat)
        stat = new_value
        _bind_stat(stat)
        
@export var alert_ceil: int = 1
        
var base_color: Color

const BUMP_SCALE: float = 2.0
var bump_tween: Tween
var delta_color_tween: Tween
var delta_position_tween: Tween

func _ready() -> void:
    #$Front/Content/ProgressBar.size.y = 4
    psub_message.connect(_on_sub_message)

func _bind_stat(s: GameDesign.STAT) -> void:
    EventBus.call_deferred("subscribe", "stat/%s/changed" % str(GameDesign.STAT.find_key(s)), self)
    
func _unbind_stat(s: GameDesign.STAT) -> void:
    EventBus.call_deferred("unsubscribe", "stat/%s/changed" % str(GameDesign.STAT.find_key(s)), self)
    
func _on_sub_message(_pattern: String, _channel: String, message: Dictionary) -> void:
    value = message.value
        
func _refresh() -> void:
    $Node2D/Node2D/Icon.texture = icon
    
func _refresh_value(old_value: int) -> void:
    base_color = Palette.SHADOW_COLOR.RED if value <= alert_ceil else Palette.COLOR.DARK_GREY
    $Node2D/Node2D/Label.modulate = base_color
    $Node2D/Node2D/Label.text = str(value)
    if !GameState.stats_feedbacks_activated:
        return
    if value >= old_value:
        bump()
        color_bump(Palette.SHADOW_COLOR.GREEN)
    else:
        shake()
        color_bump(Palette.SHADOW_COLOR.RED)
    show_delta(value - old_value)
        
func show_delta(delta: int) -> void:
    var duration: float = 6.0
    var delta_color: Color = Palette.SHADOW_COLOR.GREEN if delta > 0 else Palette.SHADOW_COLOR.RED
    $Delta/Label.text = ("+" if delta > 0 else "") + str(delta)
    $Delta/Label.position.y = 0
    if delta_color_tween:
        delta_color_tween.stop()
    delta_color_tween = create_tween()
    delta_color_tween.parallel().tween_property($Delta, "modulate", delta_color, 0.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
    delta_color_tween.chain().tween_property($Delta, "modulate", Color.TRANSPARENT, duration - 0.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
    if delta_position_tween:
        delta_position_tween.stop()
    delta_position_tween = create_tween()
    delta_position_tween.tween_property($Delta/Label, "position:y", -30, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
        
func color_bump(color: Color) -> void:
    var tween = create_tween()
    tween.tween_property($Node2D/Node2D/Label, "modulate", color, 0.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
    tween.chain().tween_property($Node2D/Node2D/Label, "modulate", base_color, 4.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
    
func bump() -> void:
    if bump_tween:
        bump_tween.stop()
    bump_tween = create_tween()
    bump_tween.tween_property(self, "scale", Vector2(BUMP_SCALE, BUMP_SCALE), 0.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
    bump_tween.chain().tween_property(self, "scale", Vector2.ONE, 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
    
func shake() -> void:
    $Node2D/ShakerComponent2D.play_shake()
    
func add(amount: int) -> void:
    value += amount
    
func remove(amount: int) -> void:
    value = max(0, value - amount)
