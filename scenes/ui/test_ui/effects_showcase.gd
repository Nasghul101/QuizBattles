# uid://dqc7prx0dour3
extends Control
## Dev-only stage for checking every effect component at all three effects levels.
##
## Run this scene directly (no login needed). Use the level buttons to switch the
## EffectsSettings level live. With capture_mode enabled (see tools/effects_capture.tscn)
## it renders one PNG per level to user:// and quits.

## Renders a PNG per effects level to user:// and quits.
@export var capture_mode: bool = false

const BIG_BUTTON_TEXTURE: Texture2D = preload("res://assets/ui/ChallengeScreen_BigButton.png")
const FONT_SIZE: int = 40

var _level_label: Label
var _burst: BurstEffect
var _burst_button: Button
var _enter_targets: Array[Control] = []
var _pulse_target: Control


func _ready() -> void:
    add_child(NeonBackground.new())
    _build_stage()
    EffectsSettings.level_changed.connect(func(_level: EffectsSettings.Level) -> void: _update_level_label())
    _update_level_label()
    if capture_mode:
        _run_capture.call_deferred()


func _build_stage() -> void:
    var margin: MarginContainer = MarginContainer.new()
    margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    for side: String in ["left", "top", "right", "bottom"]:
        margin.add_theme_constant_override("margin_" + side, 80)
    add_child(margin)

    var column: VBoxContainer = VBoxContainer.new()
    column.add_theme_constant_override("separation", 70)
    margin.add_child(column)

    var title: Label = _label("EFFECTS SHOWCASE")
    title.add_theme_font_size_override("font_size", 64)
    column.add_child(title)
    _level_label = _label("")
    column.add_child(_level_label)

    var levels: HBoxContainer = HBoxContainer.new()
    levels.add_theme_constant_override("separation", 30)
    column.add_child(levels)
    for level: EffectsSettings.Level in [EffectsSettings.Level.FULL, EffectsSettings.Level.REDUCED, EffectsSettings.Level.OFF]:
        var button: Button = _button(EffectsSettings.Level.keys()[level].capitalize())
        button.pressed.connect(EffectsSettings.set_level.bind(level))
        levels.add_child(button)

    # Texture silhouette glow
    var texture_host: TextureButton = TextureButton.new()
    texture_host.texture_normal = BIG_BUTTON_TEXTURE
    texture_host.ignore_texture_size = true
    texture_host.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
    texture_host.custom_minimum_size = Vector2(0, 420)
    texture_host.add_child(NeonGlow.new())
    column.add_child(texture_host)
    _enter_targets.append(texture_host)

    # Shape glow with a different token
    var shape_host: Panel = Panel.new()
    shape_host.custom_minimum_size = Vector2(0, 220)
    var shape_glow: NeonGlow = NeonGlow.new()
    shape_glow.radius = 40.0
    shape_host.add_child(shape_glow)
    shape_glow.set_color_token("Glow secondary")
    column.add_child(shape_host)
    _enter_targets.append(shape_host)
    _pulse_target = shape_host

    var actions: HBoxContainer = HBoxContainer.new()
    actions.add_theme_constant_override("separation", 30)
    column.add_child(actions)

    _burst_button = _button("Burst")
    _burst_button.pressed.connect(_play_burst)
    actions.add_child(_burst_button)
    var enter_button: Button = _button("Enter")
    enter_button.pressed.connect(func() -> void: MotionPresets.enter(_enter_targets))
    actions.add_child(enter_button)
    var press_button: Button = _button("Press")
    press_button.pressed.connect(func() -> void: MotionPresets.press(press_button))
    actions.add_child(press_button)
    var pulse_button: Button = _button("Pulse")
    pulse_button.pressed.connect(func() -> void: MotionPresets.pulse(_pulse_target))
    actions.add_child(pulse_button)

    _burst = BurstEffect.new()
    add_child(_burst)


func _label(text: String) -> Label:
    var label: Label = Label.new()
    label.text = text
    label.add_theme_font_size_override("font_size", FONT_SIZE)
    return label


func _button(text: String) -> Button:
    var button: Button = Button.new()
    button.text = text
    button.custom_minimum_size = Vector2(200, 100)
    button.add_theme_font_size_override("font_size", FONT_SIZE)
    return button


func _update_level_label() -> void:
    _level_label.text = "Effects level: %s" % EffectsSettings.Level.keys()[EffectsSettings.level]


func _play_burst() -> void:
    _burst.global_position = _burst_button.global_position + _burst_button.size * 0.5
    _burst.play_burst()


func _run_capture() -> void:
    var original: EffectsSettings.Level = EffectsSettings.level
    for level: EffectsSettings.Level in [EffectsSettings.Level.FULL, EffectsSettings.Level.REDUCED, EffectsSettings.Level.OFF]:
        EffectsSettings.set_level(level)
        await get_tree().create_timer(0.4).timeout
        _play_burst()
        await get_tree().create_timer(0.25).timeout
        await RenderingServer.frame_post_draw
        var path: String = "user://showcase_%s.png" % EffectsSettings.Level.keys()[level].to_lower()
        get_viewport().get_texture().get_image().save_png(path)
        print("CAPTURED ", ProjectSettings.globalize_path(path))
    EffectsSettings.set_level(original)
    print("CAPTURE DONE")
    get_tree().quit()
