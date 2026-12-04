# uid://bwxqfpadm2fkp
extends Control
## Dev-only target scene for tools/transition_check.tscn.

func initialize(params: Dictionary) -> void:
    Engine.set_meta("transition_target_params", params)


func finish_startup() -> void:
    Engine.set_meta("transition_lobby_started", true)
