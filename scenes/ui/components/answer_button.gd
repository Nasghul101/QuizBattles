# uid://dqkw4pjvr5f6m
extends TextureButton
## Answer button component for quiz questions
##
## A reusable button component for displaying quiz answers. Handles user interaction,
## visual feedback for correct/wrong answers, and state management.
##
## Usage:
##   1. Instance the answer_button.tscn scene
##   2. Connect to the answer_selected signal
##   3. Call set_answer(text, index) to populate the button
##   4. Call reveal_correct() or reveal_wrong() to show result

# Signal emitted when the button is pressed, includes the answer index
signal answer_selected(index: int)

# Exported color properties for customization
var neutral_color: Color
var correct_color: Color
var wrong_color: Color
@export var animation_duration: float = 0.3

# Internal state
var answer_index: int = -1
var _answer_text: String = ""
var _tween: Tween

@onready var answer_label: AutoSizeLabel = %AnswerLabel
@onready var glow: NeonGlow = %Glow
@onready var burst: BurstEffect = %Burst

## Glow intensity while the button is neutral.
const NEUTRAL_GLOW_INTENSITY: float = 0.9
## Glow intensity once a state (correct/wrong) is revealed.
const STATE_GLOW_INTENSITY: float = 1.6

# Accent (category) color used for the neutral glow
var _accent_color: Color = Color.WHITE
var _was_pressed: bool = false
var _glow_tween: Tween

# Property to expose answer text as read-only
var answer_text: String:
    get:
        return _answer_text

func _ready() -> void:
    # Set initial neutral color tint
    neutral_color = get_self_modulate()
    
    # The scene's material is shared across instances; make it per-button
    if material:
        material = material.duplicate()
    
    correct_color = Utils.resolve_misc_color("Right answer")
    wrong_color = Utils.resolve_misc_color("Wrong answer")
    
    # Connect button press to internal handler
    pressed.connect(_on_button_pressed)

## Set the answer text and index for this button
##
## Args:
##   answer_text: The text to display on the button
##   index: The index of this answer (0-3)
func set_answer(answer_text: String, index: int) -> void:
    _answer_text = answer_text
    answer_label.text = answer_text
    answer_index = index

## Handle button press: disable and emit signal
func _on_button_pressed() -> void:
    disabled = true
    _was_pressed = true
    MotionPresets.press(self)
    
    # Emit signal with answer index
    answer_selected.emit(answer_index)

## Set the neutral glow color (the quiz screen passes the category accent color)
func set_accent_color(color: Color) -> void:
    _accent_color = color
    glow.set_glow_color(color)

## Animate button to correct (green) state; the chosen correct answer also bursts
func reveal_correct() -> void:
    _animate_modulate(correct_color)
    var state_color: Color = Utils.resolve_token("glow", "Glow right answer")
    glow.set_glow_color(state_color)
    glow.intensity = STATE_GLOW_INTENSITY
    if _was_pressed:
        burst.position = size * 0.5
        burst.play_burst(state_color)

## Animate button to wrong (red) state; the chosen wrong answer flashes
func reveal_wrong() -> void:
    _animate_modulate(wrong_color)
    glow.set_glow_color(Utils.resolve_token("glow", "Glow wrong answer"))
    if _was_pressed and EffectsSettings.motion_enabled():
        _kill_glow_tween()
        glow.intensity = STATE_GLOW_INTENSITY * 1.5
        _glow_tween = create_tween()
        _glow_tween.tween_property(glow, "intensity", NEUTRAL_GLOW_INTENSITY, 0.45)
    else:
        glow.intensity = NEUTRAL_GLOW_INTENSITY

## Reset button to neutral state for new question
func reset() -> void:
    # Re-enable the button
    disabled = false
    _was_pressed = false
    
    # Reset to neutral color
    self_modulate = neutral_color
    glow.set_glow_color(_accent_color)
    _kill_glow_tween()
    glow.intensity = NEUTRAL_GLOW_INTENSITY
    
    # Cancel any ongoing animation
    if _tween:
        _tween.kill()

## Smoothly animate the button's modulate tint (instant when effects are Off)
func _animate_modulate(target_color: Color) -> void:
    # Cancel any existing tween
    if _tween:
        _tween.kill()

    if EffectsSettings.level == EffectsSettings.Level.OFF:
        self_modulate = target_color
        return
    
    # Create new tween for color transition
    _tween = create_tween()
    _tween.set_ease(Tween.EASE_OUT)
    _tween.set_trans(Tween.TRANS_CUBIC)
    _tween.tween_property(self, "self_modulate", target_color, animation_duration)

func _kill_glow_tween() -> void:
    if _glow_tween:
        _glow_tween.kill()

func set_shader_outline_color(color: Color) -> void:
    var mat := material as ShaderMaterial
    if mat:
        mat.set_shader_parameter("outline_color", color)

func set_pulsating_enabled(enabled: bool) -> void:
    var mat := material as ShaderMaterial
    if mat:
        mat.set_shader_parameter("enable_pulsating", enabled)
