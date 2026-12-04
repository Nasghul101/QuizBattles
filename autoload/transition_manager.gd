# uid://5k5h88kr0frx
extends Node
## Manages screen transitions according to the effects level.

const FADE_PHASE_SECONDS: float = 0.5
const REDUCED_FADE_SECONDS: float = 0.15
const ELEMENT_DELAY: float = 0
const ELEMENT_DURATION: float = 0.3
const ELEMENT_STAGGER: float = 0.04
const MAX_STAGGER: float = 0.24
const ELEMENT_OFFSET: float = 32.0
const MAX_ELEMENTS: int = 24

var _canvas_layer: CanvasLayer
var _overlay: ColorRect
var _transitioning: bool = false


func _ready() -> void:
    _canvas_layer = CanvasLayer.new()
    _canvas_layer.layer = 100
    add_child(_canvas_layer)

    _overlay = ColorRect.new()
    _overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _overlay.visible = false
    _canvas_layer.add_child(_overlay)


func _cover(level: EffectsSettings.Level) -> void:
    if level == EffectsSettings.Level.OFF:
        return

    _overlay.color = Utils.resolve_token("surfaces", "Surface base")
    _overlay.modulate.a = 0.0
    _overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    _overlay.visible = true
    var duration: float = REDUCED_FADE_SECONDS if level == EffectsSettings.Level.REDUCED else FADE_PHASE_SECONDS
    var tween: Tween = create_tween().set_parallel(true)
    tween.tween_property(_overlay, "modulate:a", 1.0, duration)
    var current: Control = get_tree().current_scene as Control
    if level == EffectsSettings.Level.FULL and current:
        current.pivot_offset = current.size / 2.0
        tween.tween_property(current, "scale", current.scale * 0.95, duration)
    await tween.finished


func _reveal(scene: Node, level: EffectsSettings.Level) -> void:
    if level == EffectsSettings.Level.OFF:
        return

    # Let containers settle before selecting visible controls and applying visual offsets.
    await get_tree().process_frame
    var tween: Tween = create_tween().set_parallel(true)
    var duration: float = REDUCED_FADE_SECONDS if level == EffectsSettings.Level.REDUCED else FADE_PHASE_SECONDS
    tween.tween_property(_overlay, "modulate:a", 0.0, duration)

    var moved: Array[Dictionary] = []
    if level == EffectsSettings.Level.FULL:
        var controls: Array[Control] = []
        _collect_elements(scene, get_viewport().get_visible_rect(), controls)
        for i: int in range(controls.size()):
            var control: Control = controls[i]
            var original: Vector2 = control.offset_transform_position
            moved.append({"control": control, "position": original, "enabled": control.offset_transform_enabled})
            control.offset_transform_enabled = true
            var direction: float = 1.0 if i % 2 == 0 else -1.0
            control.offset_transform_position = original + Vector2(0.0, ELEMENT_OFFSET * direction)
            tween.tween_property(control, "offset_transform_position", original, ELEMENT_DURATION) \
                .set_delay(ELEMENT_DELAY + minf(i * ELEMENT_STAGGER, MAX_STAGGER)) \
                .set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    await tween.finished
    for entry: Dictionary in moved:
        var control: Control = entry["control"]
        if is_instance_valid(control):
            control.offset_transform_position = entry["position"]
            control.offset_transform_enabled = entry["enabled"]
    _overlay.visible = false
    _overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE


## Select visible, non-overlapping UI elements; leave full-screen backgrounds stationary.
func _collect_elements(node: Node, visible_rect: Rect2, result: Array[Control]) -> void:
    if result.size() >= MAX_ELEMENTS:
        return
    if node is Control:
        var control: Control = node as Control
        if not control.is_visible_in_tree():
            return
        var rect: Rect2 = control.get_global_rect()
        if not rect.intersects(visible_rect):
            return
        var covers_screen: bool = rect.size.x >= visible_rect.size.x * 0.8 and rect.size.y >= visible_rect.size.y * 0.8
        if not covers_screen and (control is BaseButton or control is Panel or control is PanelContainer \
                or control is TextureRect or control is LineEdit or control is Label):
            result.append(control)
            return
        if control.clip_contents:
            visible_rect = visible_rect.intersection(rect)
    elif node is Window:
        return
    for child: Node in node.get_children():
        _collect_elements(child, visible_rect, result)


## Fade out the old screen, then fade in the new screen and its elements.
func change_scene(scene_path: String, params: Dictionary = {}) -> void:
    if _transitioning:
        push_warning("A screen transition is already in progress: %s" % scene_path)
        return
    var packed_scene: PackedScene = load(scene_path) as PackedScene
    if packed_scene == null:
        push_error("Could not load screen: %s" % scene_path)
        return
    _transitioning = true
    var level: EffectsSettings.Level = EffectsSettings.level
    await _cover(level)

    var current_scene: Node = get_tree().current_scene
    if current_scene:
        current_scene.queue_free()

    var new_scene: Node = packed_scene.instantiate()
    if not params.is_empty() and new_scene.has_method("initialize"):
        await new_scene.initialize(params)

    get_tree().root.add_child(new_scene)
    get_tree().current_scene = new_scene
    await _reveal(new_scene, level)
    _transitioning = false


## Reveal a lobby that was initialized behind the title screen.
func change_to_preloaded_lobby(lobby: Node) -> void:
    if _transitioning:
        push_warning("A screen transition is already in progress")
        return
    _transitioning = true
    var level: EffectsSettings.Level = EffectsSettings.level
    await _cover(level)

    var current_scene: Node = get_tree().current_scene
    if current_scene:
        current_scene.queue_free()
    get_tree().current_scene = lobby
    lobby.finish_startup()

    await _reveal(lobby, level)
    _transitioning = false
