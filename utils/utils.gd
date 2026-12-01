extends Node

var sounds: Dictionary = {
    "flip": preload("res://assets/card_flip.mp3"),
}

var icons_images: Dictionary = {
    "SHIP": "[img=19x21]res://assets/icons/ship.png[/img]",
    "CREW": "[img=27x18]res://assets/icons/hat.png[/img]",
    "GOLD": "[img=20x20]res://assets/icons/coin.png[/img]",
    "FOOD": "[img=20x20]res://assets/icons/chicken.png[/img]",
}

func get_geometric_probs(count: int, ratio: float) -> Array[float]:
    var probs: Array[float] = []
    if is_equal_approx(ratio, 1.0):
        for i in count: probs.append(snapped(1.0 / count, 0.0001))
    else:
        var first: float = (1.0 - ratio) / (1.0 - pow(ratio, count))
        for i in count: probs.append(snapped(first * pow(ratio, i), 0.0001))
    var total: float = 0.0
    for p in probs: total += p
    probs[-1] = snapped(probs[-1] + (1.0 - total), 0.0001)
    return probs

func pick_event_index(probs: Array[float]) -> int:
    var roll: float = randf()
    var sum: float = 0.0
    for i in probs.size():
        sum += probs[i]
        if roll <= sum: return i
    return probs.size() - 1
    
func pick_value_with_geometric_probs(values: Array[Variant], ratio: float) -> Array:
    var probabilities: Array[float] = get_geometric_probs(values.size(), ratio)
    var value_index: int = pick_event_index(probabilities)
    return [values[value_index], probabilities[value_index]]
    
func pick_value_with_prob_map(values: Array[Variant], prob_map: Dictionary) -> Array:
    var probabilities: Array[float]
    probabilities.assign(prob_map.values())
    probabilities.sort()
    var value_index: int = pick_event_index(probabilities)
    var value: Variant = prob_map.find_key(probabilities[value_index])
    return [value, probabilities[value_index]]
    
func get_rarity(score: float) -> GameDesign.RARITY:
    for rarity: GameDesign.RARITY in GameDesign.RARITY.values():
        if score <= GameDesign.RARITIES_VALUES[rarity]:
            return rarity
    return GameDesign.RARITY.COMMON
