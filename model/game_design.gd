extends Node

# rarities

enum RARITY {
    LEGENDARY,
    EPIC,
    RARE,
    UNCOMMON,
    COMMON,
}

var RARITIES_COLORS: Dictionary = {
    GameDesign.RARITY.LEGENDARY: Color("905ea9"),
    GameDesign.RARITY.EPIC:      Color("e83b3b"),
    GameDesign.RARITY.RARE:      Color("f9c22b"),
    GameDesign.RARITY.UNCOMMON:  Color("1ebc73"),
    GameDesign.RARITY.COMMON:    Color("9babb2"),
}

var RARITIES_VALUES: Dictionary = {
    GameDesign.RARITY.LEGENDARY: 0.003,
    GameDesign.RARITY.EPIC:      0.012,
    GameDesign.RARITY.RARE:      0.047,
    GameDesign.RARITY.UNCOMMON:  0.188,
    GameDesign.RARITY.COMMON:    0.751,
}

# patterns

enum PATTERN_TYPE {
    RANGE,
    LIST,
    SINGLE,
    RANDOM_IN_RANGE,
}

const PATTERN_TYPES_PROBABILITIES: Dictionary = {
    PATTERN_TYPE.RANGE:           0.05,
    PATTERN_TYPE.LIST:            0.10,
    PATTERN_TYPE.SINGLE:          0.25,
    PATTERN_TYPE.RANDOM_IN_RANGE: 0.50,
}

# stats

enum STAT {
    SHIP,
    CREW,
    GOLD,
    FOOD,
}

const STATS_INIT_VALUES: Dictionary = {
    STAT.SHIP: 6,
    STAT.CREW: 6,
    STAT.GOLD: 2,
    STAT.FOOD: 6,
}

# market

const MARKET_ITEMS_QUANTITY: int = 5

# cards

const INIT_DRAW_PILE_SIZE: int = 20

const EVENTS_RIVER_SIZE: int = 4
const BOOSTER_PACKS_SIZE: int = 5

enum CARD_TYPE {
    PLAYER,
    UPGRADE,
    BORING,
    ISLAND,
    MARKET,
    ENCOUNTER,
    DANGER,
    STAT_BOOST,
}

const CARD_TYPE_DESCRIPTION: Dictionary = {
    GameDesign.CARD_TYPE.BORING: "boring card",
    GameDesign.CARD_TYPE.MARKET: "market card",
    GameDesign.CARD_TYPE.ISLAND: "treasure island card",
    GameDesign.CARD_TYPE.ENCOUNTER: "encounter card",
    GameDesign.CARD_TYPE.DANGER: "danger card",
}

const CARD_TYPE_COLOR: Dictionary = {
    GameDesign.CARD_TYPE.BORING: Palette.COLOR["BLUE"],
    GameDesign.CARD_TYPE.MARKET: Palette.COLOR["ORANGE"],
    GameDesign.CARD_TYPE.ISLAND: Palette.COLOR["ORANGE"],
    GameDesign.CARD_TYPE.ENCOUNTER: Palette.COLOR["GREEN"],
    GameDesign.CARD_TYPE.DANGER: Palette.COLOR["RED"],
}

const STAT_BOOST_DESCRIPTION: Dictionary = {
    STAT.CREW: "Staffing",
    STAT.FOOD: "Resupply",
    STAT.SHIP: "Repair",
}

const STAT_IMAGES: Dictionary = {
    STAT.CREW: "contract",
    STAT.FOOD: "vegetables",
    STAT.SHIP: "hammer",
}

const player_ship_names: Array = [
    "The Blind Crab",
    "The Drunken Clam",
    "The Fat Gull",
    "The Angry Cod",
]

const other_ship_names: Array = [
    "The Salty Squid",
    "The Proud Gull",
    "Lady Barnacle",
    "The Golden Herring",
]

var PLAYER_CARD: Dictionary = {
    "type": CARD_TYPE.PLAYER,
        "pick_label": func():
            return GameDesign.player_ship_names.pick_random(),
        "image": [
            "pirate_ship"
        ],
        "color": "GREY",
        "rarity": RARITY.COMMON,
        "metadata": {},
        "outcomes": [
            {
                "description": "Gameover when {SHIP} or {CREW} reaches 0.",
                "apply_effects": func(_me: Card):
                        pass,
            }
        ],
}

var EVENT_CARDS: Dictionary = {
    CARD_TYPE.BORING: [
        {
            "type": CARD_TYPE.BORING,
            "pick_label": func():
                return [
                    "Dead calm",
                    "Peaceful sail",
                    "Boring day",
            ].pick_random(),
            "image": [
                "calm_sea"
            ],
            "color": "BLUE",
            "rarity": RARITY.COMMON,
            "metadata": {
                "damage": 1,
            },
            "outcomes": [
                {
                    "description": "Just wait...",
                    "apply_effects": func(_me: Card):
                        GameState.log_in_journal(GameDesign.OUTCOME_TYPE.BORING_DAY)
                        if !GameState.has_upgrade("fishing_rod"):
                            GameState.decrement_stat(GameDesign.STAT.FOOD, 1),
                }
            ],
        },
    ],
    CARD_TYPE.ENCOUNTER: [
        {
            "type": CARD_TYPE.ENCOUNTER,
            "pick_label": func():
                return GameDesign.other_ship_names.pick_random(),
            "image": [
                "ship"
            ],
            "color": "GREEN",
            "rarity": RARITY.COMMON,
            "metadata": {
                "damage": 1,
            },
            "outcomes": [
                {
                    "description": "All aboard!",
                    "apply_effects": func(_me: Card):
                        GameState.log_in_journal(GameDesign.OUTCOME_TYPE.PLUNDER)
                        GameState.increment_stat(GameDesign.STAT.GOLD, 2)
                        if !GameState.has_upgrade("cannon"):
                            GameState.decrement_stat(GameDesign.STAT.CREW, 1)
                            GameState.decrement_stat(GameDesign.STAT.SHIP, 1),
                },{
                    "description": "Negotiate.",
                    "apply_effects": func(_me: Card):
                        GameState.log_in_journal(GameDesign.OUTCOME_TYPE.NEGOTIATION)
                        GameState.decrement_stat(GameDesign.STAT.GOLD, 2),
                },
            ],
        },
    ],
    CARD_TYPE.ISLAND: [
        {
            "type": CARD_TYPE.ISLAND,
            "pick_label": func():
                return [
                "Land ahoy!",
            ].pick_random(),
            "image": [
                "island"
            ],
            "color": "ORANGE",
            "rarity": RARITY.COMMON,
            "metadata": {
                "damage": 1,
            },
            "outcomes": [
                {
                    "description": "Search the treasure.",
                    "apply_effects": func(_me: Card):
                        GameState.log_in_journal(GameDesign.OUTCOME_TYPE.TREASURE_FOUND)
                        GameState.increment_stat(GameDesign.STAT.GOLD, 4)
                        if !GameState.has_upgrade("compass"):
                            GameState.decrement_stat(GameDesign.STAT.FOOD, 1),
                },{
                    "description": "Go your way.",
                    "apply_effects": func(_me: Card):
                        pass,
                },
            ],
        },
    ],
    CARD_TYPE.MARKET: [
        {
            "type": CARD_TYPE.MARKET,
            "pick_label": func():
                return [
                "Store",
            ].pick_random(),
            "image": [
                "market"
            ],
            "color": "ORANGE",
            "rarity": RARITY.COMMON,
            "metadata": {
                "damage": 1,
            },
            "outcomes": [
                {
                    "description": "Enter the store.",
                    "apply_effects": func(_me: Card):
                        GameState.activate_market(),
                },{
                    "description": "Go your way.",
                    "apply_effects": func(_me: Card):
                        pass,
                },
            ],
        },
    ],
    CARD_TYPE.DANGER: [
        {
            "type": CARD_TYPE.DANGER,
            "pick_label": func():
                return [
                "The Kraken!",
            ].pick_random(),
            "image": [
                "kraken"
            ],
            "color": "RED",
            "rarity": RARITY.COMMON,
            "metadata": {
                "ship_damage": 1,
                "crew_damage": 1,
            },
            "outcomes": [
                {
                    "description": "Face the beast.",
                    "apply_effects": func(me: Card):
                        GameState.log_in_journal(GameDesign.OUTCOME_TYPE.KRAKEN)
                        if !GameState.has_upgrade("harpoon"):
                            GameState.decrement_stat(GameDesign.STAT.CREW, me.get_meta("crew_damage"))
                            GameState.decrement_stat(GameDesign.STAT.SHIP, me.get_meta("ship_damage")),
                },
            ],
        },
        {
            "type": CARD_TYPE.DANGER,
            "pick_label": func():
                return [
                "A storm!",
            ].pick_random(),
            "image": [
                "storm"
            ],
            "color": "RED",
            "rarity": RARITY.COMMON,
            "metadata": {
                "ship_damage": 1,
            },
            "outcomes": [
                {
                    "description": "Wait for it to pass.",
                    "apply_effects": func(me: Card):
                        GameState.log_in_journal(GameDesign.OUTCOME_TYPE.STORM)
                        if !GameState.has_upgrade("calypso_s_favor"):
                            GameState.decrement_stat(GameDesign.STAT.SHIP, me.get_meta("ship_damage")),
                },
            ],
        },
    ],
}

var UPGRADES: Array = [
    {
        "type": CARD_TYPE.UPGRADE,
        "pick_label": func():
            return "Fishing rod",
        "image": [
            "hook"
        ],
        "color": "GREY",
        "rarity": RARITY.COMMON,
        "metadata": {
            "upgrade_key": "fishing_rod",
        },
        "outcomes": [
            {
                "description": "+1 {FOOD} on rest days.",
                "apply_effects": func(me: Card):
                        GameState.add_upgrade(me),
            },
        ],
        "effects": {
            "event/boring": func(_me: Card):
                GameState.increment_stat(GameDesign.STAT.FOOD, 1),
        },
    },
    {
        "type": CARD_TYPE.UPGRADE,
        "pick_label": func():
            return "Toolbox",
        "image": [
            "toolbox"
        ],
        "color": "GREY",
        "rarity": RARITY.COMMON,
        "metadata": {
            "upgrade_key": "toolbox",
        },
        "outcomes": [
            {
                "description": "+1 {SHIP} on rest days.",
                "apply_effects": func(me: Card):
                        GameState.add_upgrade(me),
            },
        ],
        "effects": {
            "event/boring": func(_me: Card):
                GameState.increment_stat(GameDesign.STAT.SHIP, 1),
        },
    },
    {
        "type": CARD_TYPE.UPGRADE,
        "pick_label": func():
            return "Compass",
        "image": [
            "compass"
        ],
        "color": "GREY",
        "rarity": RARITY.COMMON,
        "metadata": {
            "upgrade_key": "compass",
        },
        "outcomes": [
            {
                "description": "Treasure search cost 0 {FOOD}.",
                "apply_effects": func(me: Card):
                        GameState.add_upgrade(me),
            },
        ],
    },
    {
        "type": CARD_TYPE.UPGRADE,
        "pick_label": func():
            return "Harpoon",
        "image": [
            "harpoon"
        ],
        "color": "GREY",
        "rarity": RARITY.COMMON,
        "metadata": {
            "upgrade_key": "harpoon",
        },
        "outcomes": [
            {
                "description": "Cancel Kraken effects.",
                "apply_effects": func(me: Card):
                        GameState.add_upgrade(me),
            },
        ],
    },
    {
        "type": CARD_TYPE.UPGRADE,
        "pick_label": func():
            return "Cannon",
        "image": [
            "cannon"
        ],
        "color": "GREY",
        "rarity": RARITY.COMMON,
        "metadata": {
            "upgrade_key": "cannon",
        },
        "outcomes": [
            {
                "description": "Cancel plundering effects.",
                "apply_effects": func(me: Card):
                        GameState.add_upgrade(me),
            },
        ],
    },
    {
        "type": CARD_TYPE.UPGRADE,
        "pick_label": func():
            return "Calypso's Favor",
        "image": [
            "talisman"
        ],
        "color": "GREY",
        "rarity": RARITY.COMMON,
        "metadata": {
            "upgrade_key": "calypso_s_favor",
        },
        "outcomes": [
            {
                "description": "Storms cost 0 {SHIP}.",
                "apply_effects": func(me: Card):
                        GameState.add_upgrade(me),
            },
        ],
    },
]

var adventure_places_names: Array = [
    "Rusty Cutlass Cay",
    "Lazy Sailor Isle",
    "Clumsy Pirate Rock",
    "Cackling Gull Isle",
    "Tipsy Parrot Cay",
    "Pinchy Crab Cove",
    "Creaky Plank Island",
]

var BOOSTER_PACKS: Array = [
    {
        # treasure quests
        "pick_title": func() -> String:
            return "The treasure of " + adventure_places_names.pick_random(),
        "pick_cards": func() -> Array[Card]:
            var cards: Array[Card] = []
            for i in randi_range(2, 3):
                cards.append_array(GameState.pick_x_random_event_cards(randi_range(2, 3), [CARD_TYPE.ENCOUNTER, CARD_TYPE.BORING, CARD_TYPE.DANGER]))
            cards.shuffle()
            cards.append_array(GameState.pick_x_random_event_cards(1, [CARD_TYPE.ISLAND]))
            var phase_2: Array[Card] = []
            phase_2.append_array(GameState.pick_x_random_event_cards(randi_range(2, 3), [CARD_TYPE.ENCOUNTER, CARD_TYPE.BORING, CARD_TYPE.DANGER]))
            phase_2.shuffle()
            cards.append_array(phase_2)
            cards.append_array(GameState.pick_x_random_event_cards(1, [CARD_TYPE.MARKET]))
            return cards,
    },
]

const UPGRADES_LIMIT = 3

enum OUTCOME_TYPE {
    BORING_DAY,
    PLUNDER,
    NEGOTIATION,
    TREASURE_FOUND,
    GOLD_SPENT,
    KRAKEN,
    STORM,
}

const OUTCOMES_TEXTS: Dictionary = {
    OUTCOME_TYPE.BORING_DAY: "endless days spent at sea",
    OUTCOME_TYPE.PLUNDER: "plunders carried out",
    OUTCOME_TYPE.NEGOTIATION: "'diplomatic' retreats",
    OUTCOME_TYPE.TREASURE_FOUND: "treasures unearthed",
    OUTCOME_TYPE.GOLD_SPENT: "gold doubloons spent",
    OUTCOME_TYPE.KRAKEN: "encounters with the Kraken",
    OUTCOME_TYPE.STORM: "storms weathered",
}
        
# gameover

enum GAMEOVER_CAUSE {
    NO_MORE_EVENTS,
    SHIP_BROKEN,
    NO_MORE_CREW,
}

const GAMEOVER_TEXTS: Dictionary = {
    GAMEOVER_CAUSE.NO_MORE_EVENTS: [
        "You hang up your eyepatch after a legendary career,
trading the high seas for a peaceful retirement.

You ended with a ship {ship_state},

{crew_members} crewmates who eventually became close friends,

and a treasure of {gold_coins} gold doubloons{treasure_extension}.",
    ],
    GAMEOVER_CAUSE.SHIP_BROKEN: [
        "Your ship sinks into the abyss,\ntaking your pirate career down with it.",
    ],
    GAMEOVER_CAUSE.NO_MORE_CREW: [
        "Without a single soul left to man the sails,\nyour pirate career drifts to a silent end.",
    ],
}

const SHIP_STATE_TEXT: Dictionary = {
    2: "barely floating\nand practically begging to become a coral reef",
    5: "with a few suspicious leaks\nand a desperate need for a carpenter",
    10: "in respectable shape,\nsmells of rum and gunpowder aside",
    999999: "so pristine\nit looks like it just rolled out of the shipyard",
}
