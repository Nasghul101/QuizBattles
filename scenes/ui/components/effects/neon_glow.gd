# uid://dcjhy6gkl6bpk
class_name NeonGlow
extends ColorRect
## Soft neon glow that sits behind its parent Control.
##
## Add as a child of any non-container Control (button, panel, texture...). The
## glow follows the parent's texture silhouette (TextureButton, TextureRect,
## NinePatchRect) or, without a texture, a chamfered rectangle. It never changes
## the parent's layout, size, signals or input handling.
##
## Color comes from color_codes.json tokens (see color_section / color_token) or a
## runtime override via set_glow_color(). Behavior follows the EffectsSettings level:
## Full = pulsing glow, Reduced = static glow, Off = hidden (no cost).
##
## Note: do not parent this to a Container; containers resize their children.

const SHADER: Shader = preload("res://shaders/neon_glow.gdshader")

## Section of color_codes.json that holds the glow color token.
@export var color_section: String = "glow"
## Token name inside color_section.
@export var color_token: String = "Glow primary"
## Overall glow strength.
@export_range(0.0, 4.0, 0.05) var intensity: float = 1.0:
    set(value):
        intensity = value
        _set_param("intensity", value)
## Glow reach in pixels beyond the parent's edge.
@export_range(4.0, 120.0, 1.0) var radius: float = 28.0:
    set(value):
        radius = value
        _update_layout()
## Corner cut size in pixels for the shape mode (no host texture).
@export_range(0.0, 200.0, 1.0) var chamfer: float = 24.0:
    set(value):
        chamfer = value
        _set_param("chamfer_px", value)
## Enables the slow brightness pulse at Full effects level.
@export var pulse_enabled: bool = true:
    set(value):
        pulse_enabled = value
        _apply_level()
## Pulse depth (0 = none, 1 = fully dark at minimum).
@export_range(0.0, 1.0, 0.05) var pulse_amount: float = 0.35:
    set(value):
        pulse_amount = value
        _apply_level()
## Pulse cycles per second.
@export_range(0.05, 4.0, 0.05) var pulse_speed: float = 0.6:
    set(value):
        pulse_speed = value
        _set_param("pulse_speed", value)
## Master switch; when false the glow is hidden at every level.
@export var glow_active: bool = true:
    set(value):
        glow_active = value
        _apply_level()
## Optional texture whose alpha defines the glow silhouette. Defaults to the
## parent's texture when the parent is a TextureButton, TextureRect or NinePatchRect.
@export var silhouette_texture: Texture2D:
    set(value):
        silhouette_texture = value
        _refresh_texture()

var _host: Control
var _current_texture: Texture2D
var _material: ShaderMaterial
var _color_override: Color = Color(0, 0, 0, 0)
var _has_color_override: bool = false


func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    show_behind_parent = true
    color = Color.WHITE
    _material = ShaderMaterial.new()
    _material.shader = SHADER
    material = _material

    _host = get_parent() as Control
    if _host != null:
        _host.resized.connect(_update_layout)
        if _host is BaseButton or _host is TextureRect or _host is NinePatchRect:
            _host.draw.connect(_refresh_texture, CONNECT_ONE_SHOT)

    EffectsSettings.level_changed.connect(_on_level_changed)
    _refresh_color()
    _set_param("intensity", intensity)
    _set_param("chamfer_px", chamfer)
    _set_param("pulse_speed", pulse_speed)
    _refresh_texture()
    _update_layout()
    _apply_level()


## Use a literal color instead of the token (e.g. an active category color).
func set_glow_color(new_color: Color) -> void:
    _color_override = new_color
    _has_color_override = true
    _refresh_color()


## Switch to another color token and drop any runtime color override.
func set_color_token(token_name: String, section: String = "glow") -> void:
    color_section = section
    color_token = token_name
    _has_color_override = false
    _refresh_color()


func _refresh_color() -> void:
    var glow_color: Color = _color_override if _has_color_override else Utils.resolve_token(color_section, color_token)
    _set_param("glow_color", glow_color)


func _refresh_texture() -> void:
    _current_texture = silhouette_texture
    if _current_texture == null:
        if _host is TextureButton:
            _current_texture = (_host as TextureButton).texture_normal
        elif _host is TextureRect:
            _current_texture = (_host as TextureRect).texture
        elif _host is NinePatchRect:
            _current_texture = (_host as NinePatchRect).texture
    _set_param("use_texture", _current_texture != null)
    if _current_texture != null:
        _set_param("host_tex", _current_texture)
    _update_texture_rect()


## Where the host draws its texture (host pixel space), following the host's stretch mode.
func _update_texture_rect() -> void:
    if _current_texture == null or _host == null:
        return
    var host_size: Vector2 = _host.size
    var tex_size: Vector2 = _current_texture.get_size()
    var stretch: int = 0
    if _host is TextureRect:
        stretch = (_host as TextureRect).stretch_mode
    elif _host is TextureButton and (_host as TextureButton).ignore_texture_size:
        stretch = (_host as TextureButton).stretch_mode
    var rect: Rect2 = Rect2(Vector2.ZERO, host_size)
    # Values match TextureRect/TextureButton StretchMode: 2 keep, 3 keep centered,
    # 4 keep aspect, 5 keep aspect centered, 6 keep aspect covered.
    match stretch:
        2:
            rect = Rect2(Vector2.ZERO, tex_size)
        3:
            rect = Rect2((host_size - tex_size) * 0.5, tex_size)
        4, 5, 6:
            var ratio: Vector2 = host_size / tex_size
            var factor: float = maxf(ratio.x, ratio.y) if stretch == 6 else minf(ratio.x, ratio.y)
            var drawn: Vector2 = tex_size * factor
            rect = Rect2(Vector2.ZERO if stretch == 4 else (host_size - drawn) * 0.5, drawn)
    _set_param("tex_pos", rect.position)
    _set_param("tex_size", rect.size)
    var flip: Vector2 = Vector2.ZERO
    if _host is TextureButton:
        flip = Vector2(float((_host as TextureButton).flip_h), float((_host as TextureButton).flip_v))
    elif _host is TextureRect:
        flip = Vector2(float((_host as TextureRect).flip_h), float((_host as TextureRect).flip_v))
    _set_param("tex_flip", flip)


## Cover the parent plus radius on every side; the shader maps UV back to host space.
func _update_layout() -> void:
    if _host == null or _material == null:
        return
    set_anchors_preset(Control.PRESET_FULL_RECT)
    offset_left = -radius
    offset_top = -radius
    offset_right = radius
    offset_bottom = radius
    _set_param("radius_px", radius)
    _set_param("host_size", _host.size)
    _update_texture_rect()


func _on_level_changed(_level: EffectsSettings.Level) -> void:
    _apply_level()


func _apply_level() -> void:
    if _material == null:
        return
    visible = glow_active and EffectsSettings.glow_enabled()
    var pulsing: bool = pulse_enabled and EffectsSettings.motion_enabled()
    _set_param("pulse_amount", pulse_amount if pulsing else 0.0)


func _set_param(param: StringName, value: Variant) -> void:
    if _material != null:
        _material.set_shader_parameter(param, value)
