extends Node
class_name Effect

var trigger: GameDesign.EVENT_TYPE
var target: GameDesign.TARGET

func _init(_trigger: GameDesign.EVENT_TYPE, _target: GameDesign.TARGET) -> void:
    self.trigger = _trigger
    self.target = _target
