# uid://v4li2pc8g1nx
extends Control
## Dev-only source scene for tools/transition_check.tscn: starts the runner under the root.

func _ready() -> void:
    var runner: Node = preload("res://tools/transition_check_runner.gd").new()
    runner.name = "TransitionCheckRunner"
    get_tree().root.add_child.call_deferred(runner)
    runner.run.call_deferred()
