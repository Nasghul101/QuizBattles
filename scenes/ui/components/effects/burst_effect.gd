# uid://duypycrvm3xng
class_name BurstEffect
extends GPUParticles2D
## One-shot neon particle burst for feedback moments (correct answer, win, notification).
##
## Place it where the burst should originate (or move it) and call play_burst().
## Color comes from a color token or a runtime color passed to play_burst(). Assign
## particle_texture to replace the built-in soft dot with your own sprite.
##
## Plays only at Full effects level; at Reduced/Off play_burst() does nothing.
## Emits at most MAX_PARTICLES particles.

## Hard cap on simultaneously alive particles.
const MAX_PARTICLES: int = 64

## Token (section "glow") used when no runtime color is given.
@export var color_token: String = "Glow primary"
## Number of particles in one burst (capped at MAX_PARTICLES).
@export_range(1, 64, 1) var particle_count: int = 36:
    set(value):
        particle_count = clampi(value, 1, MAX_PARTICLES)
        amount = particle_count
## Replaces the built-in soft dot when set.
@export var particle_texture: Texture2D:
    set(value):
        particle_texture = value
        _refresh_texture()
## Burst reach: initial particle speed range in pixels per second.
@export var speed_range: Vector2 = Vector2(260.0, 620.0)
## Particle scale range (relative to the texture).
@export var scale_range: Vector2 = Vector2(0.25, 0.7)

var _process_material: ParticleProcessMaterial
var _gradient: Gradient
var _default_texture: GradientTexture2D

## How many bursts have actually been played (stays 0 while effects disallow particles).
var times_played: int = 0


func _ready() -> void:
    one_shot = true
    emitting = false
    explosiveness = 1.0
    lifetime = 0.8
    amount = particle_count
    local_coords = false
    z_index = 10

    var canvas_material: CanvasItemMaterial = CanvasItemMaterial.new()
    canvas_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
    material = canvas_material

    _gradient = Gradient.new()
    _process_material = ParticleProcessMaterial.new()
    _process_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
    _process_material.emission_sphere_radius = 8.0
    _process_material.direction = Vector3(0, -1, 0)
    _process_material.spread = 180.0
    _process_material.gravity = Vector3.ZERO
    _process_material.damping_min = 120.0
    _process_material.damping_max = 220.0
    _process_material.initial_velocity_min = speed_range.x
    _process_material.initial_velocity_max = speed_range.y
    _process_material.scale_min = scale_range.x
    _process_material.scale_max = scale_range.y
    var ramp: GradientTexture1D = GradientTexture1D.new()
    ramp.gradient = _gradient
    _process_material.color_ramp = ramp
    process_material = _process_material

    _default_texture = GradientTexture2D.new()
    _default_texture.fill = GradientTexture2D.FILL_RADIAL
    _default_texture.fill_from = Vector2(0.5, 0.5)
    _default_texture.fill_to = Vector2(1.0, 0.5)
    _default_texture.width = 64
    _default_texture.height = 64
    var dot: Gradient = Gradient.new()
    dot.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
    _default_texture.gradient = dot
    _refresh_texture()
    _set_colors(Utils.resolve_token("glow", color_token))


## Play one burst at the node's position. Safe to call repeatedly.
##
## @param burst_color: Optional color; the token color is used when omitted.
func play_burst(burst_color: Color = Color(0, 0, 0, 0)) -> void:
    if not EffectsSettings.particles_enabled():
        return
    if burst_color.a > 0.0:
        _set_colors(burst_color)
    else:
        _set_colors(Utils.resolve_token("glow", color_token))
    restart()
    emitting = true
    times_played += 1


func _set_colors(base: Color) -> void:
    _gradient.colors = PackedColorArray([base, Color(base, 0.0)])


func _refresh_texture() -> void:
    texture = particle_texture if particle_texture != null else _default_texture
