# uid://dos07w05vvx1a
extends Control
## Dev-only preview: renders a screen with sample data at each effects level to PNGs in user://.
##
## Run: Godot --path . res://tools/screen_preview.tscn -- quiz
## Output: user://preview_<name>_<state>_<level>.png  (printed as PREVIEW <path>)

const LEVELS: Array = [EffectsSettings.Level.FULL, EffectsSettings.Level.REDUCED, EffectsSettings.Level.OFF]

var _screen: Control


func _ready() -> void:
    var args: PackedStringArray = OS.get_cmdline_user_args()
    var which: String = args[0] if not args.is_empty() else "quiz"
    var original: EffectsSettings.Level = EffectsSettings.level
    for level: EffectsSettings.Level in LEVELS:
        EffectsSettings.set_level(level)
        match which:
            "quiz":
                await _preview_quiz(level)
            "title":
                await _show_scene("res://scenes/ui/title_screen.tscn")
                await _snap("title", "loading", level)
            _:
                push_error("Unknown preview: " + which)
    EffectsSettings.set_level(original)
    print("PREVIEW DONE")
    get_tree().quit()


func _show_scene(path: String) -> void:
    if _screen != null and is_instance_valid(_screen):
        _screen.queue_free()
        await get_tree().process_frame
    _screen = (load(path) as PackedScene).instantiate()
    add_child(_screen)


func _snap(screen_name: String, state: String, level: EffectsSettings.Level) -> void:
    await get_tree().create_timer(0.7).timeout
    await RenderingServer.frame_post_draw
    var path: String = "user://preview_%s_%s_%s.png" % [screen_name, state, EffectsSettings.Level.keys()[level].to_lower()]
    get_viewport().get_texture().get_image().save_png(path)
    print("PREVIEW ", ProjectSettings.globalize_path(path))


func _preview_quiz(level: EffectsSettings.Level) -> void:
    await _show_scene("res://scenes/ui/quiz_screen.tscn")
    _screen.set_round_number(2)
    _screen.load_question({
        "question": "Which planet in our solar system has the most moons?",
        "correct_answer": "Saturn",
        "incorrect_answers": ["Jupiter", "Mars", "Neptune"],
        "category": "Science",
    })
    await _snap("quiz", "question", level)
    for button: TextureButton in _screen.answer_buttons:
        if button.answer_text == "Saturn":
            button.pressed.emit()
    await _snap("quiz", "answered", level)
