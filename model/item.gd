extends Node
class_name Item

enum STATE {
    PLACED,
    PLAYABLE,
    FOCUSED,
    GRABBED,
    TARGETABLE,
    TARGETED,
    DESTROYING,
    HIDDEN,
    ENABLED,
    FOR_SALE,
    BUYABLE,
    SELECTABLE,
}

var id: String

var states: Array[STATE] = [STATE.HIDDEN]

func set_metadata(key: StringName, value: Variant) -> void:
    set_meta(key, value)
    publish_change(key, value)
    if key == "health_points" and value <= 0:
        GameState.unregister_card(id)
        
func remove_metadata(key: StringName) -> void:
    remove_meta(key)
    publish_change(key)
    
func publish_change(property_key: StringName, value: Variant = null) -> void:
    EventBus.publish("item/%s/metadata_changed" % id, { "item_id": id, "key": property_key, "value": value })


func set_state(state: STATE) -> void:
    states.append(state)
    EventBus.publish("item/%s/states_changed" % id, { "item_id": id, "states": states })
    
func unset_state(state: STATE) -> void:
    states.erase(state)
    EventBus.publish("item/%s/states_changed" % id, { "item_id": id, "states": states })
    
func has_state(state: STATE) -> bool:
    return states.has(state)
    
func reveal() -> void:
    if has_state(STATE.HIDDEN):
        unset_state(STATE.HIDDEN)
        
func unreveal() -> void:
    if !has_state(STATE.HIDDEN):
        set_state(STATE.HIDDEN)
