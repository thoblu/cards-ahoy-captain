extends Node2D

const BASE_RESOLUTION = Vector2i(16*64, 9*64)
const START_SCALE = 2
const CELLS_SPACING: int = 6
const CELLS_SIZE: int = 16
const FIRST_CELL_SPACING: int = 25
const TOWER_FIRE_POINT_OFFSET: Vector2 = Vector2(48, 40)
var IMPULSES_FOR_CELLS: Array = [
    [ Vector2.RIGHT.rotated(deg_to_rad(-45.0)), 300.0 * 3],
    [ Vector2.RIGHT.rotated(deg_to_rad(-45.0)), 450.0 * 3 ],
    [ Vector2.RIGHT.rotated(deg_to_rad(-45.0)), 550.0 * 3 ],
    [ Vector2.RIGHT.rotated(deg_to_rad(-45.0)), 650.0 * 3 ],
    [ Vector2.RIGHT.rotated(deg_to_rad(-45.0)), 750.0 * 3 ],
]
var crew: Array = [
    str(randi_range(1, IMPULSES_FOR_CELLS.size())),
]

var draw_pile: Array = []

const UPGRADE_PERIOD: int = 2
var next_upgrade: int = UPGRADE_PERIOD - 1

enum VIEW {
    EVENTS,
    MARKET,
    GAMEOVER,
}
var view_state: VIEW = VIEW.EVENTS:
    set(new_value):
        view_state = new_value
        _refresh_view()
        
@onready var arrow_scene: PackedScene = load("res://view/projectiles/arrow_2d.tscn")
@onready var placeholder_scene: PackedScene = load("res://view/card_placeholder_2d.tscn")

var health_points: int = 20:
    set(new_value):
        health_points = new_value
        refresh_health_points()
        
var waiting_upgrade_original_position: Vector2

signal psub_message(pattern, channel, message)

func _ready() -> void:
    #$CenterContainer.custom_minimum_size = get_viewport_rect().size
    self.psub_message.connect(_on_message)
    #EventBus.subscribe("hand/*", self)
    EventBus.subscribe("drawpile/*", self)
    EventBus.subscribe("eventsriver/*", self)
    EventBus.subscribe("card/discarded", self)
    EventBus.subscribe("card/popped", self)
    #EventBus.subscribe("gold/*", self)
    EventBus.subscribe("attack", self)
    EventBus.subscribe("hit", self)
    EventBus.subscribe("market/*", self)
    EventBus.subscribe("upgrade_selection/*", self)
    EventBus.subscribe("waiting_upgrade/*", self)
    EventBus.subscribe("gameover", self)
    EventBus.subscribe("replay", self)
    EventBus.subscribe("player_ship/*", self)
    EventBus.subscribe("stat/*", self)
    RenderingServer.set_default_clear_color(Palette.COLOR.GREY)
    create_river_placeholders()
    GameState.init_game()
    #fill_draw_pile()
    await get_tree().create_timer(1.0).timeout
    play_background_audio()
    $Events/Help/PlayerShip/Text.text = $Events/Help/PlayerShip/Text.text.format(Utils.icons_images)
    $Events/Help/Events/Text.text = $Events/Help/Events/Text.text.format(Utils.icons_images)
    $Events/Help/Gameover/Text.text = $Events/Help/Gameover/Text.text.format(Utils.icons_images)
    current_helper_state = HELPER_STATE.WELCOME
    
func play_background_audio() -> void:
    $Background.volume_linear = 0.0
    $Background.play()
    var tween: Tween = create_tween()
    tween.tween_property($Background, "volume_linear", 0.5, 10)
    await tween.finished
    
func stop_background_audio() -> void:
    var tween: Tween = create_tween()
    tween.tween_property($Background, "volume_linear", 0.0, 10)
    await tween.finished
    
func create_river_placeholders() -> void:
    for i in GameDesign.EVENTS_RIVER_SIZE:
        var placeholder_2d: Placeholder2D = placeholder_scene.instantiate()
        %River.add_child(placeholder_2d)
    
func create_player_ship_card() -> Card2D:
    var card_2d: Card2D = Cards2d.add_card(GameState.cards[GameState.ship_card])
    card_2d.global_position = %PlayerShipPlaceholder.global_position
    return card_2d
    
func _on_message(pattern: String, channel: String, message: Variant):
    if pattern == "stat/*":
        play_stat_changed_sound(message.amount)
    match channel:
        "eventsriver/changed":
            _on_events_river_changed(message.state)
        #"card/discarded":
            #_on_card_discarded(message.card_id)
        "player_ship/initialized":
            _on_player_ship_initialized()
        "card/popped":
            _on_card_popped(message.card_id)
        "attack":
            _on_attack(message.target)
        "hit":
            _on_hit()
        "market/activated":
            view_state = VIEW.MARKET
        "market/deactivated":
            view_state = VIEW.EVENTS
        "upgrade_selection/activated":
            _on_upgrade_selection_activated()
        "upgrade_selection/canceled":
            _on_upgrade_selection_canceled(message.waiting_upgrade)
        "upgrade_selection/done":
            _on_upgrade_selection_done()
        "waiting_upgrade/set":
            _on_waiting_upgrade_set()
        #"waiting_upgrade/unset":
            #_on_waiting_upgrade_unset(message.id)
        "gameover":
            $Gameover.cause = message.cause
            view_state = VIEW.GAMEOVER
        "replay":
            view_state = VIEW.EVENTS
            
func play_stat_changed_sound(amount: int) -> void:
    if !GameState.sounds_activated:
        return
    if amount > 0:
        $StatIncrementedSound.play()
    elif amount < 0:
        $StatDecrementedSound.play()
            
func _on_player_ship_initialized() -> void:
    create_player_ship_card.call_deferred()
            
func _on_card_added_to_hand(card_id: String) -> void:
    var card2d = Cards2d.add_card(GameState.cards[card_id])
    #card2d.global_position = $PlayerDeck.global_position
    $Hand.add_card(card_id)
    card2d.reveal()
    
func _on_card_removed_from_hand(card_id: String) -> void:
    $Hand.remove_card(card_id)
    
func _on_card_added_to_draw_pile(_card_id: String) -> void:
    $PlayerDeck/CardsCount.text = str(GameState.draw_pile.size())
    
func _on_card_picked_from_draw_pile(_card_id: String) -> void:
    $PlayerDeck/CardsCount.text = str(GameState.draw_pile.size())
    
func _on_events_river_changed(river_state: Array) -> void:
    for i in river_state.size():
        if river_state[i] != null:
            var card_id: String = river_state[i]
            var card2d: Card2D
            if !Cards2d.cards_2d.has(card_id):
                card2d = Cards2d.add_card(GameState.cards[card_id])
                card2d.global_position = %EventsPile.global_position + Vector2(0, -64)
            card2d = Cards2d.cards_2d[card_id]
            var placeholder_2d: Placeholder2D = %River.get_children()[i]
            var tween_position: Tween = create_tween()
            tween_position.tween_property(card2d, "global_position", placeholder_2d.global_position, 0.2).set_delay(0 if i < GameDesign.EVENTS_RIVER_SIZE - 1 else 0.15).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
            tween_position.tween_callback(func() -> void:
                if card2d:
                    card2d.global_position = placeholder_2d.global_position
            )

func _on_card_popped(card_id: String) -> void:
    var tween: Tween = create_tween()
    var card2d: Card2D = Cards2d.cards_2d[card_id]
    card2d.z_index = 100
    var transition_duration: float = 0.2
    tween.tween_property(card2d, "global_position", $River/PlayerShipContainer/Placeholder.global_position, transition_duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
    card2d.bump(transition_duration)
    #GameState.cards[card_id].unset_state(Item.STATE.PLACED)
    #card2d.z_index = 10
    
func _on_gold_changed(new_value: int) -> void:
    $Gold/Amount.text = str(new_value)
    play_sound("coins")
    var tween: Tween = create_tween()
    tween.tween_property($Gold, "scale", Vector2(1.6, 1.6), 0.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
    tween.chain().tween_property($Gold, "scale", Vector2(1.0, 1.0), 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
    
func _on_attack(target: int) -> void:
    play_sound("bow")
    var arrow = arrow_scene.instantiate()
    arrow.global_position = $River/PlayerShipContainer/Placeholder.global_position + TOWER_FIRE_POINT_OFFSET
    add_child(arrow)
    var impulse = IMPULSES_FOR_CELLS[target - 1]
    arrow.apply_central_impulse(impulse[0] * impulse[1])
    
func _on_hit() -> void:
    play_sound("hit")
    
func _refresh_view() -> void:
    var viewport_y: float = get_viewport_rect().size.y
    var y_camera_position: float = 0
    match view_state:
        VIEW.EVENTS:
            y_camera_position = 0
            var market_tween: Tween = create_tween()
            market_tween.tween_property($Market, "position:y", viewport_y, 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
        VIEW.MARKET:
            y_camera_position = viewport_y / 4 - 40
            var market_tween: Tween = create_tween()
            market_tween.tween_property($Market, "position:y", viewport_y / 2 - 60, 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
        VIEW.GAMEOVER:
            y_camera_position = -viewport_y
    var tween: Tween = create_tween()
    tween.tween_property(%Camera, "position:y", y_camera_position, 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)

func _on_upgrade_selection_activated() -> void:
    view_state = VIEW.EVENTS
    %ReplaceText.show()
    %CancelContainer.show()
    
func _on_upgrade_selection_canceled(waiting_upgrade_id: String) -> void:
    view_state = VIEW.MARKET
    %ReplaceText.hide()
    %CancelContainer.hide()
    
func _on_upgrade_selection_done() -> void:
    %ReplaceText.hide()
    %CancelContainer.hide()
        
func _on_waiting_upgrade_set() -> void:
    var card_2d: Card2D = Cards2d.cards_2d[GameState.waiting_upgrade.id]
    waiting_upgrade_original_position = card_2d.global_position
    var tween: Tween = create_tween()
    tween.tween_property(card_2d, "global_position", %WaitingUpgradePlaceholder.global_position, 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
    
func change_window_scale(scale_multiplier: int) -> void:
    var root_window = get_window()
    root_window.content_scale_size = BASE_RESOLUTION
    root_window.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
    root_window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
    var new_size = BASE_RESOLUTION * scale_multiplier
    root_window.size = new_size
    root_window.move_to_center()
        
func show_upgrade_market() -> void:
    $UpgradeMarket.show_and_reroll()
        
func resolve_fire_targets(pattern: String) -> Array:
    var targets: Array = []
    if pattern.contains(","):
        for target in pattern.split(","):
           targets.append(int(target) - 1) 
    elif pattern.contains("-"):
        var split: Array = pattern.split("-")
        var start: int = int(split[0])
        var end: int = int(split[1])
        if pattern.contains("~"):
            targets.append(randi_range(int(start) - 1, int(end) - 1))
        else:
            for target in range(start, end + 1):
                targets.append(int(target) - 1)
    else:
        targets.append(int(pattern) - 1)
    return targets
    
func refresh_health_points() -> void:
    $HealthBar.value = health_points
    
func _on_market_element_selected(pattern: String) -> void:
    print("_on_market_element_selected : ", pattern)
    crew.append(pattern)
    $UpgradeMarket.hide()

func _on_shift_button_pressed() -> void:
    GameState.shift()
    
#func _input(event):
    #if event.is_action_released("shift"):
        #GameState.shift()
        #$ShiftButton.button_pressed = true
        
func play_sound(sound: String, volume: float = 1.0):
    if !GameState.sounds_activated:
        return
    $AudioStreamPlayer.stream = Utils.sounds[sound]
    $AudioStreamPlayer.volume_linear = volume
    $AudioStreamPlayer.play()

func _on_cancel_button_pressed() -> void:
    var card_2d: Card2D = Cards2d.cards_2d[GameState.waiting_upgrade.id]
    GameState.cancel_upgrade_selection()
    var tween: Tween = create_tween()
    tween.tween_property(card_2d, "global_position", waiting_upgrade_original_position, 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
    await get_tree().create_timer(0.4).timeout
    card_2d.reparent(%Market)


func _on_timer_timeout() -> void:
    await stop_background_audio()
    play_background_audio()

enum HELPER_STATE {
    WELCOME,
    PLAYER_SHIP,
    EVENTS,
    GAMEOVER,
    DONE,
}

var current_helper_state: HELPER_STATE:
    set(new_value):
        current_helper_state = new_value
        _refresh_helper()

func _refresh_helper() -> void:
    for i in 4:
        var helper_step: Node2D = $Events/Help.get_children()[i]
        if helper_step.visible:
            hide_helper_step(helper_step)
    match current_helper_state:
        HELPER_STATE.WELCOME:
            show_helper_step($Events/Help/Welcome)
        HELPER_STATE.PLAYER_SHIP:
            show_helper_step($Events/Help/PlayerShip)
        HELPER_STATE.EVENTS:
            show_helper_step($Events/Help/Events)
        HELPER_STATE.GAMEOVER:
            show_helper_step($Events/Help/Gameover)
    if current_helper_state == HELPER_STATE.DONE:
        $Events/Help/SkipHelperButton.hide()
    else:
        $Events/Help/SkipHelperButton.show()
    
func hide_helper_step(step: Node2D) -> void:
    if step.visible:
        var tween: Tween = create_tween()
        tween.tween_property(step, "modulate", Color.TRANSPARENT, 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
        await tween.finished
        step.visible = false
        
func show_helper_step(step: Node2D) -> void:
    if !step.visible:
        step.visible = true
        var tween: Tween = create_tween()
        tween.tween_property(step, "modulate", Color.WHITE, 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)

func _on_helper_welcome_button_pressed() -> void:
    current_helper_state = HELPER_STATE.PLAYER_SHIP

func _on_helper_player_ship_button_pressed() -> void:
    current_helper_state = HELPER_STATE.EVENTS

func _on_helper_events_button_pressed() -> void:
    current_helper_state = HELPER_STATE.GAMEOVER

func _on_helper_gameover_button_pressed() -> void:
    current_helper_state = HELPER_STATE.DONE

func _on_skip_helper_button_pressed() -> void:
    current_helper_state = HELPER_STATE.DONE
