# uid://bddqn6s38y81l
extends Node
## Dev-only self-test for the effects foundation (tokens, EffectsSettings, components, options popup).
##
## Run headless (twice to check persistence across restarts):
##   Godot --headless --path . res://tools/effects_selftest.tscn -- write
##   Godot --headless --path . res://tools/effects_selftest.tscn -- read
## "write" runs all checks and leaves the level at Reduced; "read" expects Reduced, then resets to Full.

var _failures: int = 0
var _signal_count: int = 0


func _ready() -> void:
    var mode: String = "write"
    var user_args: PackedStringArray = OS.get_cmdline_user_args()
    if not user_args.is_empty():
        mode = user_args[0]

    if mode == "read":
        _check(EffectsSettings.level == EffectsSettings.Level.REDUCED, "level persisted across restart (Reduced)")
        EffectsSettings.reset_to_default()
        _check(int(LocalCache.get_setting("effects_level", -1)) == 0, "reset stores Full")
    else:
        _check_tokens()
        _check_setting()
        await _check_components()
        _check_options_popup()
        EffectsSettings.set_level(EffectsSettings.Level.REDUCED)

    print("SELFTEST ", mode.to_upper(), " FAILURES=", _failures)
    get_tree().quit(1 if _failures > 0 else 0)


func _check(condition: bool, label: String) -> void:
    if not condition:
        _failures += 1
    print(("PASS " if condition else "FAIL "), label)


func _check_tokens() -> void:
    _check(Utils.resolve_token("miscellaneous", "Right answer") == Color("#00B83A"), "legacy miscellaneous value unchanged")
    _check(Utils.resolve_token("category_colors", "Science") == Color("#00B8E8"), "legacy category value unchanged")
    _check(Utils.resolve_token("glow", "Glow primary") == Color("#17D7FF"), "new glow token resolves")
    _check(Utils.resolve_token("neon", "Neon cyan") == Utils.resolve_misc_color("Notification"), "neon cyan aliases Notification")
    var fallback: Color = Color(0.1, 0.2, 0.3)
    _check(Utils.resolve_token("glow", "Does not exist", fallback) == fallback, "missing token returns fallback")
    _check(Utils.resolve_token("nosection", "x", fallback) == fallback, "missing section returns fallback")
    _check(Utils._warned_tokens.has("glow/Does not exist"), "missing token warned (once, tracked)")
    _check(is_same(Utils.get_color_codes(), Utils.get_color_codes()), "color codes parsed once (same cached dictionary)")


func _check_setting() -> void:
    _check(LocalCache.DEFAULT_SETTINGS.get("effects_level") == 0, "cache default effects_level is Full")
    _check(LocalCache.get_setting("locale", "missing") != "missing", "existing settings preserved")
    EffectsSettings.level_changed.connect(func(_l: EffectsSettings.Level) -> void: _signal_count += 1)
    EffectsSettings.set_level(EffectsSettings.Level.FULL)
    _check(_signal_count == 0, "no signal when level unchanged")
    EffectsSettings.set_level(EffectsSettings.Level.OFF)
    _check(_signal_count == 1 and EffectsSettings.level == EffectsSettings.Level.OFF, "signal emitted on change")
    _check(int(LocalCache.get_setting("effects_level", -1)) == 2, "level persisted in LocalCache")
    _check(not EffectsSettings.glow_enabled() and not EffectsSettings.motion_enabled() and not EffectsSettings.particles_enabled(), "Off predicates")
    EffectsSettings.set_level(EffectsSettings.Level.REDUCED)
    _check(EffectsSettings.glow_enabled() and not EffectsSettings.motion_enabled() and not EffectsSettings.particles_enabled(), "Reduced predicates")
    EffectsSettings.set_level(EffectsSettings.Level.FULL)
    _check(EffectsSettings.glow_enabled() and EffectsSettings.motion_enabled() and EffectsSettings.particles_enabled(), "Full predicates")


func _check_components() -> void:
    var stage: Control = Control.new()
    stage.size = Vector2(800, 800)
    add_child(stage)

    var panel: Panel = Panel.new()
    panel.size = Vector2(300, 200)
    stage.add_child(panel)
    var glow: NeonGlow = NeonGlow.new()
    panel.add_child(glow)
    var background: NeonBackground = NeonBackground.new()
    stage.add_child(background)
    var burst: BurstEffect = BurstEffect.new()
    stage.add_child(burst)
    await get_tree().process_frame

    EffectsSettings.set_level(EffectsSettings.Level.FULL)
    var glow_material: ShaderMaterial = glow.material as ShaderMaterial
    _check(glow.visible and is_equal_approx(float(glow_material.get_shader_parameter("pulse_amount")), glow.pulse_amount), "glow pulses at Full")
    _check(background.material != null and float(background.material.get("shader_parameter/speed")) > 0.0, "background animates at Full")
    burst.play_burst()
    _check(burst.emitting, "burst emits at Full")
    _check(burst.amount <= BurstEffect.MAX_PARTICLES, "burst amount capped")

    EffectsSettings.set_level(EffectsSettings.Level.REDUCED)
    _check(glow.visible and is_zero_approx(float(glow_material.get_shader_parameter("pulse_amount"))), "glow static at Reduced")
    _check(background.material != null and is_zero_approx(float(background.material.get("shader_parameter/speed"))), "background static at Reduced")
    burst.emitting = false
    burst.play_burst()
    _check(not burst.emitting, "burst silent at Reduced")

    EffectsSettings.set_level(EffectsSettings.Level.OFF)
    _check(not glow.visible, "glow hidden at Off")
    _check(background.material == null and background.color == Utils.resolve_token("surfaces", "Surface base"), "background flat at Off")
    burst.play_burst()
    _check(not burst.emitting, "burst silent at Off")

    glow.set_glow_color(Color.RED)
    EffectsSettings.set_level(EffectsSettings.Level.FULL)
    _check(glow_material.get_shader_parameter("glow_color") == Color.RED, "glow retints at runtime")
    _check(glow.get_parent() == panel and panel.size == Vector2(300, 200), "glow does not change host size")

    # Motion presets
    var target: Panel = Panel.new()
    target.size = Vector2(100, 100)
    stage.add_child(target)
    _check(MotionPresets.enter([target]) != null and target.modulate.a == 0.0, "enter animates at Full")
    EffectsSettings.set_level(EffectsSettings.Level.OFF)
    target.modulate.a = 0.0
    _check(MotionPresets.enter([target]) == null and target.modulate.a == 1.0 and target.scale == Vector2.ONE, "enter applies end state at Off")
    EffectsSettings.set_level(EffectsSettings.Level.FULL)
    _check(MotionPresets.pulse(target) != null, "pulse loops at Full")
    EffectsSettings.set_level(EffectsSettings.Level.REDUCED)
    await get_tree().process_frame
    _check(not target.has_meta(&"_motion_pulse_tween") and target.scale == Vector2.ONE, "pulse stops when level lowered")

    stage.queue_free()
    EffectsSettings.set_level(EffectsSettings.Level.FULL)


func _check_options_popup() -> void:
    var screen: Control = load("res://scenes/ui/account_ui/account_management_screen.tscn").instantiate()
    add_child(screen)
    var options: OptionButton = screen.get_node("%EffectsOptions")
    _check(options.selected == 0 and options.item_count == 3, "options control shows Full with 3 entries")
    screen._on_effects_options_item_selected(2)
    _check(EffectsSettings.level == EffectsSettings.Level.OFF, "selecting Off applies immediately")
    _check(int(LocalCache.get_setting("effects_level", -1)) == 2, "selection persisted in LocalCache")
    screen.current_yes_no_popup_state = screen.YesNoPopupState.REVERT_CHANGES_CONFIRM
    screen._on_yes_no_popup_yes_pressed()
    _check(EffectsSettings.level == EffectsSettings.Level.FULL and options.selected == 0, "revert resets level to Full and control")
    TranslationServer.set_locale("de")
    _check(tr("OPTIONS_EFFECTS_REDUCED") == "Reduziert", "German label present")
    TranslationServer.set_locale("zh_TW")
    _check(tr("OPTIONS_EFFECTS_OFF") == "關閉", "Traditional Chinese label present")
    TranslationServer.set_locale("en")
    _check(tr("OPTIONS_EFFECTS_FULL") == "Full", "English label present")
    screen.queue_free()
