extends Node

const enable_log: bool = true

var gedis: Gedis

var watched_messages: Array = [
    #"*",
    #"card/*/played",
    #"card/*/destroyed",
    #"card/*/states_changed",
    #"card/discarded",
    #"card/applying_effects",
    #"card/effects_applied",
    #"attack",
    #"eventsriver/shifted",
    #"eventsriver/discarded",
    #"gameover",
]

func _ready() -> void:
    gedis = Gedis.new()

func publish(channel: String, message: Variant = null) -> void:
    gedis.publish(channel, message)
    if enable_log:
        log_message(channel, message)
    
func subscribe(pattern: String, subscriber: Object) -> void:
    gedis.psubscribe(pattern, subscriber)
    
func unsubscribe(pattern: String, subscriber: Object) -> void:
    gedis.punsubscribe(pattern, subscriber)

func log_message(channel: String, message: Variant) -> void:
    for watched_message in watched_messages:
        if channel.match(watched_message):
            print("[event] '%s' : %s" % [channel, message])
