# uid://266vccj6u7q8
class_name NeonBackground
extends ColorRect
## Animated procedural neon background (gradient, edge glow, technical grid).
##
## Drop it in as the first child of a screen in place of a flat background panel.
## It fills its parent, ignores input and draws behind siblings. Colors come from
## color_codes.json tokens; assign pattern_texture to replace the grid with a tiling
## image without code changes.
##
## EffectsSettings level: Full = slow animation, Reduced = static frame,
## Off = flat Surface base color with no shader.

const SHADER: Shader = preload("res://shaders/neon_background.gdshader")

## Token names (section "surfaces" unless noted) used by the background.
@export var top_color_token: String = "Surface raised"
@export var bottom_color_token: String = "Surface base"
@export var grid_color_token: String = "Grid line"
## Edge glow token, taken from section "glow".
@export var accent_color_token: String = "Glow primary"
## Replaces the procedural grid when set; tiles across the whole background.
@export var pattern_texture: Texture2D:
    set(value):
        pattern_texture = value
        _refresh_pattern()
@export_range(8.0, 400.0, 1.0) var grid_size: float = 96.0:
    set(value):
        grid_size = value
        _set_param("grid_size", value)
@export_range(0.0, 1.0, 0.01) var grid_alpha: float = 0.18:
    set(value):
        grid_alpha = value
        _set_param("grid_alpha", value)
## Strength of the glow fading inward from the background edges.
@export_range(0.0, 1.0, 0.01) var accent_strength: float = 0.1:
    set(value):
        accent_strength = value
        _set_param("accent_strength", value)
## Animation speed at Full level; 0 renders a static background.
@export_range(0.0, 0.5, 0.005) var animation_speed: float = 0.05:
    set(value):
        animation_speed = value
        _apply_level()

var _material: ShaderMaterial


func _ready() -> void:
    resized.connect(_update_size)
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    show_behind_parent = true
    color = Color.WHITE
    _material = ShaderMaterial.new()
    _material.shader = SHADER
    EffectsSettings.level_changed.connect(_on_level_changed)
    refresh_colors()
    _set_param("grid_size", grid_size)
    _set_param("grid_alpha", grid_alpha)
    _set_param("accent_strength", accent_strength)
    _refresh_pattern()
    _update_size()
    # Layout under a CanvasLayer settles a frame later, so read the size again then.
    _update_size.call_deferred()
    _apply_level()


## Re-read all color tokens (call after changing token names at runtime).
func refresh_colors() -> void:
    _set_param("color_top", Utils.resolve_token("surfaces", top_color_token))
    _set_param("color_bottom", Utils.resolve_token("surfaces", bottom_color_token))
    _set_param("grid_color", Utils.resolve_token("surfaces", grid_color_token))
    _set_param("accent_color", Utils.resolve_token("glow", accent_color_token))


func _refresh_pattern() -> void:
    _set_param("use_pattern", pattern_texture != null)
    if pattern_texture != null:
        _set_param("pattern_texture", pattern_texture)


func _update_size() -> void:
    _set_param("rect_size", size)


func _on_level_changed(_level: EffectsSettings.Level) -> void:
    _apply_level()


func _apply_level() -> void:
    if _material == null:
        return
    if EffectsSettings.level == EffectsSettings.Level.OFF:
        material = null
        color = Utils.resolve_token("surfaces", bottom_color_token)
        return
    color = Color.WHITE
    material = _material
    _set_param("speed", animation_speed if EffectsSettings.motion_enabled() else 0.0)


func _set_param(param: StringName, value: Variant) -> void:
    if _material != null:
        _material.set_shader_parameter(param, value)
