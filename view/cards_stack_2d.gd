extends Node2D

enum DIRECTION {
    UP,
    DOWN,
}

enum DEPTH_DIRECTION {
    BACK,
    FRONT,
}

@export var cards_offset: float = 12
@export var direction: DIRECTION = DIRECTION.UP
@export var depth_direction: DEPTH_DIRECTION = DEPTH_DIRECTION.FRONT
@export var edit_mode: bool = false:
    set(new_value):
        edit_mode = new_value
        _refresh()

var cards: Array = []

func add(card_2d: Card2D, with_tween: bool = false, with_bump: bool = true, stacked: bool = false) -> void:
    cards.append(card_2d)
    play_sound("flip")
    place_card(card_2d, cards.size() - 1, with_tween)
    if with_bump:
        card_2d.bump()
    card_2d.stacked = stacked
    
func place_card(card_2d: Card2D, index: int, with_tween: bool) -> void:
    var target_position: Vector2 = global_position + Vector2(0, (cards_offset * index * (1 if direction == DIRECTION.DOWN else -1)))
    if with_tween:
        var tween: Tween = create_tween()
        tween.tween_property(card_2d, "global_position", target_position, 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
    else:
        card_2d.global_position = target_position
    card_2d.z_as_relative = true
    if depth_direction == DEPTH_DIRECTION.FRONT or cards.is_empty():
        card_2d.z_index = index
    else:
        card_2d.z_index = cards[index - 1].z_index - 1

func remove(card_2d: Card2D) -> void:
    cards.erase(card_2d)
    for i in cards.size():
        place_card(cards[i], i, true)
        
func _refresh() -> void:
    pass
    
func play_sound(sound: String, volume: float = 1.0):
    if !GameState.sounds_activated:
        return
    $AudioStreamPlayer.stream = Utils.sounds[sound]
    $AudioStreamPlayer.volume_linear = volume
    $AudioStreamPlayer.play()
