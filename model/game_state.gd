extends Node

var sounds_activated: bool = false
var stats_feedbacks_activated: bool = false
            
func init_game() -> void:
    clear()
    init_player_ship()
    init_stats()
    init_events_pile()
    init_events_river()
    
    await get_tree().create_timer(1.0).timeout
    sounds_activated = true
    stats_feedbacks_activated = true
    cards[ship_card].reveal()
    for event_card in events_river:
        await get_tree().create_timer(0.15).timeout
        cards[event_card].reveal()
        
func clear() -> void:
    clear_cards()
    clear_events_pile()
    clear_upgrades()

# all game cards

var cards: Dictionary = {}

func register_card(card: Card) -> void:
    cards[card.id] = card
    EventBus.publish("card/created", { "card_id": card.id })
    
func unregister_card(card_id: String) -> void:
    var card: Card = cards[card_id]
    if events_river.has(card_id):
        remove_card_from_events_river(card_id)
    if hand.has(card_id):
        remove_card_from_hand(card_id)
    cards.erase(card_id)
    EventBus.publish("card/%s/destroyed" % card_id, { "card_id": card_id })
    card.queue_free()
    
func get_card_from_data(card_data: Dictionary) -> Card:
    var card: Card = Card.new(
        card_data.type,
        card_data.pick_label.call(),
        card_data.image.pick_random(),
        card_data.color,
        card_data.outcomes,
        card_data.rarity,
        card_data.effects if card_data.has("effects") else {}
    )
    if card_data.has("lock"):
        card.lock = card_data.lock
    if card_data.has("targets"):
        card.targets = card_data.targets
    if card_data.has("metadata"):
        for key in card_data["metadata"].keys():
            card.set_metadata(key, card_data["metadata"][key])
    return card
    
func clear_cards() -> void:
    for card_id: String in cards.keys():
        unregister_card(card_id)
    
#func query_cards(query: CardsQuery) -> Array:
    #return cards.values().filter(func(c):
        #return c.in_game \
            #and (query.type == null or c.type == query.type)
    #).map(func(c): return c.id)
    
# player actions

var dragging_card
var target
    
# deck

var deck: Array[String] = []

# ship card

var ship_card: String

func init_player_ship() -> String:
    var card: Card = get_card_from_data(GameDesign.PLAYER_CARD)
    GameState.register_card(card)
    ship_card = card.id
    EventBus.publish("player_ship/initialized")
    return card.id

# events pile

var events_pile: Array[String] = []
var events_passed: Dictionary = {}

func clear_events_pile() -> void:
    for i in events_pile.size():
        pick_card_from_events_pile()

func init_events_pile() -> void:
    var all_cards: Array[Card] = []
    var events_pile_cards_distribution: Array = [
        # first half
        {
            GameDesign.CARD_TYPE.MARKET: 4,
            GameDesign.CARD_TYPE.ENCOUNTER: randi_range(1, 2),
            GameDesign.CARD_TYPE.ISLAND: randi_range(1, 2),
            GameDesign.CARD_TYPE.DANGER: randi_range(1, 2),
        },
        # second half
        {
            GameDesign.CARD_TYPE.MARKET: 3,
            GameDesign.CARD_TYPE.ENCOUNTER: randi_range(1, 2),
            GameDesign.CARD_TYPE.ISLAND: 1,
            GameDesign.CARD_TYPE.DANGER: randi_range(2, 4),
        },
    ]
    events_pile_cards_distribution.reverse()
    for half: Dictionary in events_pile_cards_distribution:
        var half_cards: Array[Card] = []
        for card_type: GameDesign.CARD_TYPE in half.keys():
            half_cards.append_array(pick_x_random_event_cards(half[card_type], [card_type]))
        half_cards.append_array(pick_x_random_event_cards(GameDesign.INIT_DRAW_PILE_SIZE / 2 - half_cards.size(), [GameDesign.CARD_TYPE.BORING]))
        half_cards.shuffle()
        all_cards.append_array(half_cards)
    for card in all_cards:
        register_card(card)
        add_card_on_top_of_events_pile(card.id)
        
func pick_x_random_event_cards(how_many: int, types: Array = GameDesign.CARD_TYPE.values()) -> Array:
    var cards_picked: Array[Card] = []
    for i in how_many:
        var card_data: Dictionary = GameDesign.EVENT_CARDS[types.pick_random()].pick_random()
        cards_picked.append(get_card_from_data(card_data))
    return cards_picked

func add_card_on_top_of_events_pile(card_id) -> void:
    events_pile.append(card_id)
    cards[card_id].set_state(Item.STATE.PLACED)
    EventBus.publish("eventspile/added", { "card_id": card_id })

func add_card_at_events_pile_back(card_id) -> void:
    events_pile.insert(0, card_id)
    cards[card_id].set_state(Item.STATE.PLACED)
    EventBus.publish("eventspile/added", { "card_id": card_id })

func pick_card_from_events_pile() -> String:
    var card_id: String = events_pile.pop_back()
    EventBus.publish("eventspile/picked", { "card_id": card_id })
    return card_id

func draw_event_card() -> String:
    var new_event_card: String = pick_card_from_events_pile()
    append_card_to_events_river(new_event_card)
    return new_event_card
    
func shuffle_events_pile() -> void:
    events_pile.shuffle()
    EventBus.publish("eventspile/shuffled")
    
func collect_booster_pack(booster_pack: BoosterPack) -> void:
    await get_tree().create_timer(0.2).timeout
    booster_pack.content.reverse()
    for card: Card in booster_pack.content:
        register_card(card)
        add_card_on_top_of_events_pile(card.id)
        await get_tree().create_timer(0.15).timeout
    #shuffle_events_pile()
    
# events river

var events_river: Array = []
var journal: Dictionary = {
    GameDesign.OUTCOME_TYPE.BORING_DAY: 0,
    GameDesign.OUTCOME_TYPE.PLUNDER: 0,
    GameDesign.OUTCOME_TYPE.NEGOTIATION: 0,
    GameDesign.OUTCOME_TYPE.TREASURE_FOUND: 0,
    GameDesign.OUTCOME_TYPE.GOLD_SPENT: 0,
    GameDesign.OUTCOME_TYPE.KRAKEN: 0,
    GameDesign.OUTCOME_TYPE.STORM: 0,
}

func init_events_river() -> void:
    events_river = []
    var i: int = 0
    var events_river_cards: Array[Card] = []
    events_river_cards.append_array(pick_x_random_event_cards(2, [GameDesign.CARD_TYPE.BORING]))
    events_river_cards.append_array(pick_x_random_event_cards(1, [GameDesign.CARD_TYPE.ENCOUNTER]))
    events_river_cards.append_array(pick_x_random_event_cards(1, [GameDesign.CARD_TYPE.MARKET]))
    events_river_cards.shuffle()
    for card: Card in events_river_cards:
        if i == 0:
            card.set_state(Item.STATE.ENABLED)
        register_card(card)
        events_river.append(null)
        set_events_river_card(card.id, i)
        i += 1
        
func set_events_river_card(card_id: String, index: int) -> void:
    events_river[index] = card_id
    cards[card_id].in_game = true
    EventBus.publish("eventsriver/changed", { "state": events_river })

func append_card_to_events_river(card_id: String) -> void:
    events_river[events_river.size() - 1] = card_id
    cards[card_id].in_game = true
    EventBus.publish("eventsriver/changed", { "state": events_river })
    
func remove_card_from_events_river(card_id: String) -> void:
    events_river[events_river.find(card_id)] = null
    cards[card_id].in_game = false
    EventBus.publish("eventsriver/changed", { "state": events_river })
    
const EFFECTS_DELAY: float = 0.6

var shift_count: int = 0
    
func shift() -> void:
    shift_count += 1
    if events_river.is_empty():
        trigger_gameover(GameDesign.GAMEOVER_CAUSE.NO_MORE_EVENTS)
    else:
        if !events_pile.is_empty():
            events_river.append(null)
            var new_event_card: String = draw_event_card()
            await get_tree().create_timer(0.02).timeout
            cards[new_event_card].reveal()
        if !events_river.is_empty() and !market_activated:
            cards[events_river[0]].set_state(Item.STATE.ENABLED)
        EventBus.publish("eventsriver/shifted", {})
        EventBus.publish("eventsriver/changed", { "state": events_river })
    
func apply_outcome(card: Card, outcome: Dictionary) -> void:
    outcome.apply_effects.call(card)
    if card.type != GameDesign.CARD_TYPE.STAT_BOOST:
        EventBus.publish("event/" + GameDesign.CARD_TYPE.find_key(card.type).to_lower())
        events_river.erase(card.id)
        if !events_passed.has(card.type):
            events_passed[card.type] = 0
        events_passed[card.type] += 1
        unregister_card(card.id)
        await get_tree().create_timer(0.1).timeout
        shift()
        
func log_in_journal(outcome_type: GameDesign.OUTCOME_TYPE, amount: int = 1) -> void:
    journal[outcome_type] += amount

# draw pile

var draw_pile: Array[String] = []

func pick_card_from_draw_pile() -> String:
    var card_id: String = draw_pile.pop_front()
    EventBus.publish("drawpile/picked", { "card_id": card_id })
    return card_id
    
func add_card_to_draw_pile(card_id) -> void:
    draw_pile.append(card_id)
    EventBus.publish("drawpile/added", { "card_id": card_id })
    
func draw_cards(amount: int, delay: float = 0.25) -> void:
    for i in amount:
        add_card_to_hand(pick_card_from_draw_pile())
        await get_tree().create_timer(delay).timeout

# hand

var hand: Array[String] = []

func add_card_to_hand(card_id: String) -> void:
    hand.append(card_id)
    cards[card_id].in_game = true
    EventBus.publish("hand/added", { "card_id": card_id })

func remove_card_from_hand(card_id: String) -> void:
    hand.erase(card_id)
    EventBus.publish("hand/removed", { "card_id": card_id })
    
# stats

var stats: Dictionary = {
    GameDesign.STAT.SHIP: 0,
    GameDesign.STAT.CREW: 0,
    GameDesign.STAT.GOLD: 0,
    GameDesign.STAT.FOOD: 0,
}

func init_stats() -> void:
    set_stat(GameDesign.STAT.SHIP, GameDesign.STATS_INIT_VALUES[GameDesign.STAT.SHIP])
    set_stat(GameDesign.STAT.CREW, GameDesign.STATS_INIT_VALUES[GameDesign.STAT.CREW])
    set_stat(GameDesign.STAT.GOLD, GameDesign.STATS_INIT_VALUES[GameDesign.STAT.GOLD])
    set_stat(GameDesign.STAT.FOOD, GameDesign.STATS_INIT_VALUES[GameDesign.STAT.FOOD])

func set_stat(stat: GameDesign.STAT, value: int) -> void:
    var amount: int = value - stats[stat]
    stats[stat] = value
    EventBus.publish("stat/%s/changed" % str(GameDesign.STAT.find_key(stat)), { "stat": stat, "amount": amount, "value": stats[stat] })
    
func get_stat(stat: GameDesign.STAT) -> int:
    return stats[stat] 

func increment_stat(stat: GameDesign.STAT, amount: int) -> void:
    stats[stat] += amount
    EventBus.publish("stat/%s/changed" % str(GameDesign.STAT.find_key(stat)), { "stat": stat, "amount": amount, "value": stats[stat] })
    
func decrement_stat(stat: GameDesign.STAT, amount: int) -> void:
    var stat_before: int = stats[stat]
    if stat == GameDesign.STAT.FOOD:
        var remainder: int = stats[stat] - amount
        if remainder < 0:
            decrement_stat(GameDesign.STAT.CREW, -remainder)
    stats[stat] = max(0, stats[stat] - amount)
    if stat_before != stats[stat]:
        EventBus.publish("stat/%s/changed" % str(GameDesign.STAT.find_key(stat)), { "stat": stat, "amount": -amount, "value": stats[stat] })
    if stats[GameDesign.STAT.CREW] == 0:
        await get_tree().create_timer(0.8).timeout
        trigger_gameover(GameDesign.GAMEOVER_CAUSE.NO_MORE_CREW)
    elif stats[GameDesign.STAT.SHIP] == 0:
        await get_tree().create_timer(0.8).timeout
        trigger_gameover(GameDesign.GAMEOVER_CAUSE.SHIP_BROKEN)
    
# market

var market_activated: bool = false

var market_items: Array[Item] = []

var market_upgrades: Array = []

func activate_market() -> void:
    if !market_activated:
        market_activated = true
    roll_market()
    EventBus.publish("market/activated")
    await get_tree().create_timer(0.6).timeout
    for item: Item in market_items:
        item.reveal()
        await get_tree().create_timer(0.15).timeout
    
func deactivate_market() -> void:
    #for item: Item in market_items:
        #if item is Card:
            #item.unreveal()
        #await get_tree().create_timer(0.05).timeout
    #await get_tree().create_timer(0.05).timeout
    if market_activated:
        market_activated = false
    EventBus.publish("market/deactivated")
    cards[events_river[0]].set_state(Item.STATE.ENABLED)
    
func buy_item(item: Item, immediate: bool = false) -> void:
    if item is Card and item.type == GameDesign.CARD_TYPE.UPGRADE:
        if upgrades.size() == GameDesign.UPGRADES_LIMIT:
            activate_upgrade_selection()
            set_waiting_upgrade(item)
            return
        else:
            market_items.erase(item)
    deactivate_market()
    #if !immediate:
        #await get_tree().create_timer(0.5).timeout
    if item.has_meta("price"):
        decrement_stat(GameDesign.STAT.GOLD, item.get_meta("price"))
        GameState.log_in_journal(GameDesign.OUTCOME_TYPE.GOLD_SPENT, item.get_meta("price"))
    if item is BoosterPack:
        collect_booster_pack(item)
    elif item is Card and item.type == GameDesign.CARD_TYPE.STAT_BOOST:
        apply_outcome(item, item.outcomes[0])
    elif item is Card and item.type == GameDesign.CARD_TYPE.UPGRADE:
        item.remove_metadata("price")
        item.unset_state(Item.STATE.FOR_SALE)
        item.unset_state(Item.STATE.BUYABLE)
        item.in_game = true
        register_card(item)
        add_upgrade(item)
    
func roll_market() -> void:
    market_items = []
    market_upgrades = []
    for i in GameDesign.MARKET_ITEMS_QUANTITY:
        #var card_data: Dictionary = GameDesign.EVENT_CARDS.pick_random()
        #var card: Card = get_card_from_data(card_data)
        #market_items.append(card)
        var item: Item = create_random_market_item()
        item.set_metadata("price", 2)
        if GameState.get_stat(GameDesign.STAT.GOLD) >= item.get_meta("price"):
            item.set_state(Item.STATE.BUYABLE)
        market_items.append(item)
    EventBus.publish("market/rolled")
    
func create_random_market_item() -> Item:
    var possible_items: Array = ["booster_pack", "stat_boost"]
    if upgrades.size() + market_upgrades.size() < GameDesign.UPGRADES.size():
        possible_items.append("upgrade")
    var item_type: String = possible_items.pick_random()
    match item_type:
        "booster_pack":
            return create_random_booster_pack()
        "stat_boost":
            return create_stat_boost_card()
        _:
            return create_random_upgrade()
            
func create_stat_boost_card() -> Card:
    var stat_type: GameDesign.STAT = GameDesign.STAT_BOOST_DESCRIPTION.keys().pick_random()
    var card: Card = Card.new(
        GameDesign.CARD_TYPE.STAT_BOOST,
        GameDesign.STAT_BOOST_DESCRIPTION[stat_type],
        GameDesign.STAT_IMAGES[stat_type],
        "GREY",
        [
            {
                "description": "Gain 2 " + GameDesign.STAT.find_key(stat_type),
                "apply_effects": func(_me: Card):
                        GameState.increment_stat(stat_type, 2),
            }
        ],
        GameDesign.RARITY.COMMON
    )
    card.set_state(Item.STATE.FOR_SALE)
    return card
    
func create_random_booster_pack() -> BoosterPack:
    var booster_pack_template: Dictionary = GameDesign.BOOSTER_PACKS.pick_random()
    var title: String = booster_pack_template.pick_title.call()
    var content: Array[Card] = booster_pack_template.pick_cards.call()
    var booster_pack: BoosterPack = BoosterPack.new(title, content)
    return booster_pack
    
# upgrades

var upgrades: Dictionary = {}
var collected_upgrades_types: Array = []
var waiting_upgrade: Card

func clear_upgrades() -> void:
    for upgrade: Card in upgrades.values():
        remove_upgrade(upgrade.id)

func add_upgrade(upgrade_card: Card) -> void:
    upgrades[upgrade_card.id] = upgrade_card
    collected_upgrades_types.append(upgrade_card.get_meta("upgrade_key"))
    EventBus.publish("upgrades/added", { "card_id": upgrade_card.id })
    
func replace_upgrade(id: String) -> void:
    remove_upgrade(id)
    if waiting_upgrade:
        buy_item(waiting_upgrade, true)
    EventBus.publish("upgrade_selection/done", { "removed_upgrade": id, "added_upgrade": waiting_upgrade.id })
    for upgrade: Card in upgrades.values():
        upgrade.unset_state(Item.STATE.SELECTABLE)

func remove_upgrade(id: String) -> void:
    var upgrade: Card = upgrades[id]
    var upgrade_key: String = upgrade.get_meta("upgrade_key")
    upgrades.erase(upgrade.id)
    collected_upgrades_types.erase(upgrade_key)
    EventBus.publish("upgrades/removed", { "card_id": upgrade.id })
    
func create_random_upgrade() -> Card:
    var available_upgrades: Array = GameDesign.UPGRADES.filter(func(upgrade: Dictionary):
        return !collected_upgrades_types.has(upgrade.metadata.upgrade_key) and !market_upgrades.has(upgrade.metadata.upgrade_key)
    )
    var upgrade = available_upgrades.pick_random()
    var card: Card = get_card_from_data(upgrade)
    card.set_state(Item.STATE.FOR_SALE)
    market_upgrades.append(upgrade.metadata.upgrade_key)
    return card
    
func has_upgrade(key: String) -> bool:
    return collected_upgrades_types.has(key)
    
func activate_upgrade_selection() -> void:
    EventBus.publish("upgrade_selection/activated")
    for upgrade: Card in upgrades.values():
        upgrade.set_state(Item.STATE.SELECTABLE)
    cards[events_river[0]].unset_state(Item.STATE.ENABLED)
        
func cancel_upgrade_selection() -> void:
    EventBus.publish("upgrade_selection/canceled", { "waiting_upgrade": waiting_upgrade.id })
    for upgrade: Card in upgrades.values():
        upgrade.unset_state(Item.STATE.SELECTABLE)
    waiting_upgrade.set_state(Item.STATE.FOR_SALE)
    waiting_upgrade.set_state(Item.STATE.BUYABLE)
    unset_waiting_upgrade()
        
func set_waiting_upgrade(card: Card) -> void:
    waiting_upgrade = card
    card.unset_state(Item.STATE.FOCUSED)
    card.unset_state(Item.STATE.FOR_SALE)
    card.unset_state(Item.STATE.BUYABLE)
    EventBus.publish("waiting_upgrade/set", { "id": card.id })
    
func unset_waiting_upgrade() -> void:
    waiting_upgrade.unset_state(Item.STATE.SELECTABLE)
    EventBus.publish("waiting_upgrade/unset", { "id": waiting_upgrade.id })
    waiting_upgrade = null

# discard

func discard_card(card_id: String) -> void:
    if events_river.has(card_id):
        remove_card_from_events_river(card_id)
    if hand.has(card_id):
        remove_card_from_hand(card_id)
    var card: Card = cards[card_id]
    card.unset_state(Item.STATE.PLAYABLE)
    dragging_card = null
    target = null
    EventBus.publish("card/discarded", { "card_id": card_id, "label": card.label })

# gameover

func trigger_gameover(cause: GameDesign.GAMEOVER_CAUSE) -> void:
    EventBus.publish("gameover", { "cause": cause })
    
func replay() -> void:
    init_game()
    EventBus.publish("replay")
