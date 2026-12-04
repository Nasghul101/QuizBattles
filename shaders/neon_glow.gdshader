/*
 * Neon Glow Shader
 * ================
 *
 * Draws a soft glow around a host UI element. Used by the NeonGlow component,
 * which feeds it the host size, the glow color (from color tokens) and the host
 * texture. Two modes:
 *
 * - Texture mode (use_texture = true): the glow follows the alpha silhouette of
 *   host_tex by sampling it on three rings around each pixel. Works with the
 *   chamfered panel/button art.
 * - Shape mode (use_texture = false): the glow follows a chamfered rectangle of
 *   host_size, for hosts without a texture (Panel, ColorRect, Label...).
 *
 * The glow node is larger than the host by radius_px on every side. Pulsing uses
 * TIME so no script runs per frame; set pulse_amount to 0.0 for a static glow.
 */

shader_type canvas_item;

uniform vec4 glow_color : source_color = vec4(0.09, 0.84, 1.0, 1.0);
uniform float intensity : hint_range(0.0, 4.0) = 1.0;
uniform float radius_px = 24.0;
uniform vec2 host_size = vec2(100.0, 100.0);
uniform bool use_texture = false;
uniform sampler2D host_tex : source_color, filter_linear;
uniform vec2 tex_pos = vec2(0.0, 0.0);
uniform vec2 tex_size = vec2(100.0, 100.0);
uniform vec2 tex_flip = vec2(0.0, 0.0);
uniform float chamfer_px = 24.0;
uniform float pulse_amount : hint_range(0.0, 1.0) = 0.0;
uniform float pulse_speed = 0.6;

float alpha_at(vec2 p) {
	vec2 uv = (p - tex_pos) / tex_size;
	if (tex_flip.x > 0.5) {
		uv.x = 1.0 - uv.x;
	}
	if (tex_flip.y > 0.5) {
		uv.y = 1.0 - uv.y;
	}
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) {
		return 0.0;
	}
	return texture(host_tex, uv).a;
}

float chamfer_box(vec2 p) {
	vec2 h = host_size * 0.5;
	vec2 q = abs(p) - h;
	float box = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0);
	float cut = (abs(p.x) + abs(p.y) - (h.x + h.y - chamfer_px)) * 0.70710678;
	return max(box, cut);
}

void fragment() {
	vec2 size = host_size + vec2(2.0 * radius_px);
	vec2 p = UV * size - vec2(radius_px);
	float g = 0.0;

	if (use_texture) {
		float total = 1.0;
		g = alpha_at(p);
		for (int ring = 0; ring < 3; ring++) {
			float r = radius_px * (0.25 + 0.325 * float(ring));
			float w = 1.0 - 0.3 * float(ring);
			for (int i = 0; i < 8; i++) {
				float a = 6.2831853 * float(i) / 8.0 + 0.4 * float(ring);
				g += w * alpha_at(p + r * vec2(cos(a), sin(a)));
				total += w;
			}
		}
		g = smoothstep(0.0, 1.0, g / total * 1.8);
	} else {
		float d = chamfer_box(p - host_size * 0.5);
		g = exp(-max(d, 0.0) / (radius_px * 0.35));
		g *= 1.0 - smoothstep(radius_px * 0.6, radius_px, d);
	}

	float pulse = 1.0 - pulse_amount * (0.5 + 0.5 * sin(TIME * pulse_speed * 6.2831853));
	COLOR = vec4(glow_color.rgb, clamp(g * intensity * pulse * glow_color.a, 0.0, 1.0));
}
