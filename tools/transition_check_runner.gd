# uid://co3xmw0aegk7l
extends Node
## Dev-only runner for tools/transition_check.tscn (lives under the root so it survives scene changes).

const TARGET_SCENE: String = "res://tools/transition_target.tscn"

var _failures: int = 0


func run() -> void:
    await get_tree().process_frame
    var original: EffectsSettings.Level = EffectsSettings.level
    for level: EffectsSettings.Level in [EffectsSettings.Level.FULL, EffectsSettings.Level.REDUCED, EffectsSettings.Level.OFF]:
        EffectsSettings.set_level(level)
        var level_name: String = EffectsSettings.Level.keys()[level]
        Engine.set_meta("transition_target_params", {})
        var started: int = Time.get_ticks_msec()
        TransitionManager.change_scene(TARGET_SCENE, {"token": level_name})

        if level == EffectsSettings.Level.FULL:
            await get_tree().create_timer(0.22).timeout
            _check(TransitionManager._overlay.modulate.a > 0.0 and TransitionManager._overlay.modulate.a < 1.0, "Full fades the outgoing screen")
            var old_screen: Control = get_tree().current_scene as Control
            _check(old_screen.scale.x < 1.0, "Full shrinks the outgoing screen")
            if DisplayServer.get_name() != "headless":
                await RenderingServer.frame_post_draw
                get_viewport().get_texture().get_image().save_png("user://transition_cover.png")
            await get_tree().create_timer(0.4).timeout
            var target: Node = get_tree().current_scene
            var first: Control = target.get_node("Buttons/First")
            var second: Control = target.get_node("Buttons/Second")
            _check(first.offset_transform_enabled and second.offset_transform_enabled, "Full moves container children")
            _check(first.offset_transform_position.y * (second.offset_transform_position.y - 6.0) < 0.0, "Elements enter from opposite directions")
            _check(TransitionManager._overlay.modulate.a < 1.0, "Full fades in the whole screen")
            _check(TransitionManager._transitioning, "Full continues while elements enter")
            _check(not target.get_node("Fill").offset_transform_enabled, "Full-screen background stays stationary")
            _check(not target.get_node("HiddenButton").offset_transform_enabled, "Hidden elements stay stationary")
            if DisplayServer.get_name() != "headless":
                await RenderingServer.frame_post_draw
                get_viewport().get_texture().get_image().save_png("user://transition_reveal.png")

        while TransitionManager._transitioning and Time.get_ticks_msec() - started < 4000:
            await get_tree().process_frame
        await get_tree().process_frame
        await get_tree().process_frame
        var elapsed: float = float(Time.get_ticks_msec() - started) / 1000.0
        var received: Dictionary = Engine.get_meta("transition_target_params", {})
        _check(received.get("token") == level_name, "%s: params passed to new scene" % level_name)
        print("TIMING %s %.3f s" % [level_name, elapsed])
        match level:
            EffectsSettings.Level.FULL:
                var first: Control = get_tree().current_scene.get_node("Buttons/First")
                var second: Control = get_tree().current_scene.get_node("Buttons/Second")
                _check(not first.offset_transform_enabled, "First element's offset mode restored")
                _check(second.offset_transform_enabled and second.offset_transform_position == Vector2(4, 6), "Existing offset restored")
                _check(elapsed <= 2.5, "Full transition completes within timing budget")
            EffectsSettings.Level.REDUCED:
                _check(elapsed <= 0.55, "Reduced total <= ~0.4 s (+ slack)")
                _check(not get_tree().current_scene.get_node("Buttons/First").offset_transform_enabled, "Reduced has no element movement")
            EffectsSettings.Level.OFF:
                _check(elapsed <= 0.25, "Off has no visible animation time")
                _check(not get_tree().current_scene.get_node("Buttons/First").offset_transform_enabled, "Off has no element movement")
        _check(not TransitionManager._overlay.visible and not TransitionManager._transitioning, "%s: transition finished" % level_name)

    EffectsSettings.set_level(EffectsSettings.Level.REDUCED)
    var lobby: Node = load(TARGET_SCENE).instantiate()
    get_tree().root.add_child(lobby)
    await TransitionManager.change_to_preloaded_lobby(lobby)
    _check(get_tree().current_scene == lobby and Engine.get_meta("transition_lobby_started", false), "Preloaded lobby is revealed and started")
    _check(not TransitionManager._overlay.visible and not TransitionManager._transitioning, "Preloaded lobby transition finished")

    EffectsSettings.set_level(EffectsSettings.Level.FULL)
    TransitionManager.change_scene("res://scenes/ui/account_ui/register_login_screen.tscn")
    while get_tree().current_scene == lobby:
        await get_tree().process_frame
    await get_tree().process_frame
    await get_tree().process_frame
    var login: Node = get_tree().current_scene
    var email: Control = login.get_node("%EmailInput")
    var login_button: Control = login.get_node("%LogInButton")
    _check(email.offset_transform_enabled and login_button.offset_transform_enabled, "Real login screen fields and button move")
    while TransitionManager._transitioning:
        await get_tree().process_frame
    _check(not email.offset_transform_enabled and not login_button.offset_transform_enabled, "Real login screen elements are restored")

    EffectsSettings.set_level(original)
    print("TRANSITION CHECK FAILURES=", _failures)
    get_tree().quit(1 if _failures > 0 else 0)


func _check(condition: bool, label: String) -> void:
    if not condition:
        _failures += 1
    print(("PASS " if condition else "FAIL "), label)
