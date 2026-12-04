# uid://du5gy4vfcr23o
extends Node

var failures: int = 0


func _ready() -> void:
    var codes: Dictionary = Utils.get_color_codes()
    var original_white: String = codes["miscellaneous"]["App white"]
    var original_surface: String = codes["miscellaneous"]["App foreground"]
    var original_pulse: String = codes["ui"]["Answer pulse"]
    var original_right: String = codes["miscellaneous"]["Right answer"]
    var original_science: String = codes["category_colors"]["Science"]
    codes["miscellaneous"]["App white"] = "#123456"
    codes["miscellaneous"]["App foreground"] = "#385169"
    codes["ui"]["Answer pulse"] = "#A06BC0"
    codes["miscellaneous"]["Right answer"] = "@ui/Answer pulse"
    codes["category_colors"]["Science"] = "@ui/Answer pulse"

    _check(Utils.resolve_token("glow", "Glow primary") == Utils.resolve_misc_color("Notification"), "chained alias")
    _check(Utils.resolve_token("text", "Text primary") == Color("#123456"), "alias follows edited source")
    _check(Utils.resolve_category_color("Science") == Color("#A06BC0"), "category aliases resolve")
    codes["ui"]["Test cycle one"] = "@ui/Test cycle two"
    codes["ui"]["Test cycle two"] = "@ui/Test cycle one"
    var fallback: Color = Color("#654321")
    _check(Utils.resolve_token("ui", "Test cycle one", fallback) == fallback, "cyclic alias reports a fallback")
    codes["ui"].erase("Test cycle one")
    codes["ui"].erase("Test cycle two")
    var control := Label.new()
    control.theme = load("res://Styles/BasicTheme.tres")
    add_child(control)
    _check(control.get_theme_color("font_color") == Color("#123456"), "shared theme color")
    var normal: StyleBoxFlat = control.theme.get_stylebox("normal", "Button")
    _check(normal.bg_color == Color("#385169"), "shared theme stylebox")

    var answer: TextureButton = load("res://scenes/ui/components/answer_button.tscn").instantiate()
    add_child(answer)
    _check(answer.self_modulate == Color("#385169"), "scene node color")
    _check(answer.get("correct_color") == Color("#A06BC0"), "answer state aliases resolve")
    _check(answer.material.get_shader_parameter("pulsating_color") == Color("#A06BC0"), "shader material color")
    var answer_label: Label = answer.get_node("%AnswerLabel")
    _check(answer_label.get_theme_color("font_color") == Color("#123456"), "scene theme override")

    var gradient_label: Label = load("res://scenes/ui/components/gradient_label.tscn").instantiate()
    add_child(gradient_label)
    var texture: GradientTexture2D = gradient_label.get_node("%Gradient").texture
    _check(texture.gradient.colors[1] == Color("#123456"), "gradient stop")

    var transparent_style: StyleBoxFlat = load("res://Styles/App_Background_Stylebox.tres")
    var panel := Panel.new()
    panel.add_theme_stylebox_override("panel", transparent_style)
    add_child(panel)
    _check(transparent_style.bg_color.a == 0.0, "authored transparency preserved")

    codes["miscellaneous"]["App white"] = original_white
    codes["miscellaneous"]["App foreground"] = original_surface
    codes["ui"]["Answer pulse"] = original_pulse
    codes["miscellaneous"]["Right answer"] = original_right
    codes["category_colors"]["Science"] = original_science
    print("PALETTE SELFTEST FAILURES=", failures)
    get_tree().quit(1 if failures else 0)


func _check(condition: bool, label: String) -> void:
    print(("PASS " if condition else "FAIL ") + label)
    if not condition:
        failures += 1
