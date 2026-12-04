# uid://coksvbrxvukgr
class_name MotionPresets
extends RefCounted
## Shared enter / press / pulse motion presets for UI nodes.
##
## Presets only use opacity and scale (never position) so they are safe on children of
## containers. All presets follow EffectsSettings:
##   Full    - animate as designed
##   Reduced - short opacity fades only, no looping
##   Off     - apply the end state immediately
##
## Tune the feel by editing the constants below; every screen picks it up. This is
## independent from Animation_Component, which keeps working unchanged.

## Enter preset: duration of one element in seconds.
const ENTER_DURATION: float = 0.35
## Enter preset: delay between consecutive elements.
const ENTER_STAGGER: float = 0.06
## Enter preset: starting scale of an element.
const ENTER_START_SCALE: float = 0.92
## Press preset: scale at the bottom of the press.
const PRESS_SCALE: float = 0.94
## Press preset: duration of the dip (and of the return).
const PRESS_DURATION: float = 0.07
## Pulse preset: peak scale of the loop.
const PULSE_SCALE: float = 1.04
## Pulse preset: seconds per full pulse.
const PULSE_PERIOD: float = 1.2
## Reduced level: duration of the opacity fade.
const REDUCED_FADE: float = 0.15

const _PULSE_META: StringName = &"_motion_pulse_tween"
const _PULSE_GUARD: StringName = &"_PulseGuard"


## Animate nodes in one after another (stagger). Returns the Tween, or null when the end
## state was applied immediately (Off) or there was nothing to animate.
static func enter(nodes: Array, stagger: float = ENTER_STAGGER) -> Tween:
    var controls: Array[Control] = _controls(nodes)
    if controls.is_empty():
        return null

    if EffectsSettings.level == EffectsSettings.Level.OFF:
        for control: Control in controls:
            control.modulate.a = 1.0
            control.scale = Vector2.ONE
        return null

    var tween: Tween = controls[0].create_tween().set_parallel(true)
    var reduced: bool = not EffectsSettings.motion_enabled()
    var delay: float = 0.0
    for control: Control in controls:
        control.pivot_offset_ratio = Vector2(0.5, 0.5)
        control.modulate.a = 0.0
        if reduced:
            tween.tween_property(control, "modulate:a", 1.0, REDUCED_FADE)
            continue
        control.scale = Vector2.ONE * ENTER_START_SCALE
        tween.tween_property(control, "modulate:a", 1.0, ENTER_DURATION).set_delay(delay)
        tween.tween_property(control, "scale", Vector2.ONE, ENTER_DURATION) \
            .set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
        delay += stagger
    return tween


## Quick press feedback. Returns the Tween or null when nothing animates (Off).
static func press(node: Control) -> Tween:
    if node == null or EffectsSettings.level == EffectsSettings.Level.OFF:
        return null
    var tween: Tween = node.create_tween()
    if not EffectsSettings.motion_enabled():
        node.modulate.a = 0.7
        tween.tween_property(node, "modulate:a", 1.0, REDUCED_FADE)
        return tween
    node.pivot_offset_ratio = Vector2(0.5, 0.5)
    tween.tween_property(node, "scale", Vector2.ONE * PRESS_SCALE, PRESS_DURATION)
    tween.tween_property(node, "scale", Vector2.ONE, PRESS_DURATION * 1.5) \
        .set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    return tween


## Start a looping attention pulse (Full only; otherwise returns null). Kill the returned
## Tween or call stop_pulse() to end it. The loop stops itself when the level is lowered.
static func pulse(node: Control) -> Tween:
    stop_pulse(node)
    if node == null or not EffectsSettings.motion_enabled():
        return null
    node.pivot_offset_ratio = Vector2(0.5, 0.5)
    var tween: Tween = node.create_tween().set_loops()
    tween.tween_property(node, "scale", Vector2.ONE * PULSE_SCALE, PULSE_PERIOD * 0.5) \
        .set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    tween.tween_property(node, "scale", Vector2.ONE, PULSE_PERIOD * 0.5) \
        .set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    node.set_meta(_PULSE_META, tween)
    var guard: _PulseGuard = _PulseGuard.new()
    guard.name = _PULSE_GUARD
    node.add_child(guard)
    return tween


## Stop a running pulse and restore the node's scale.
static func stop_pulse(node: Control) -> void:
    if node == null or not node.has_meta(_PULSE_META):
        return
    var tween: Tween = node.get_meta(_PULSE_META) as Tween
    if tween != null and tween.is_valid():
        tween.kill()
    node.remove_meta(_PULSE_META)
    node.scale = Vector2.ONE
    var guard: Node = node.get_node_or_null(NodePath(_PULSE_GUARD))
    if guard != null:
        guard.queue_free()


static func _controls(nodes: Array) -> Array[Control]:
    var result: Array[Control] = []
    for node: Variant in nodes:
        if node is Control:
            result.append(node)
    return result


## Child node that ends its parent's pulse when the effects level disables motion.
## A node method (not a lambda) so the connection disappears when the parent is freed.
class _PulseGuard:
    extends Node

    func _ready() -> void:
        EffectsSettings.level_changed.connect(_on_level_changed)

    func _on_level_changed(_level: EffectsSettings.Level) -> void:
        if not EffectsSettings.motion_enabled():
            MotionPresets.stop_pulse(get_parent() as Control)
