/*
 * Neon Background Shader
 * ======================
 *
 * Procedural technical-neon background: vertical gradient, subtle edge glow
 * and a scrolling grid. All colors are supplied by the NeonBackground
 * component from color tokens. Optionally replaces the grid with a tiling
 * pattern texture (use_pattern).
 *
 * speed controls all motion; speed = 0.0 renders a static frame.
 */

shader_type canvas_item;

uniform vec4 color_top : source_color = vec4(0.19, 0.0, 0.24, 1.0);
uniform vec4 color_bottom : source_color = vec4(0.145, 0.0, 0.169, 1.0);
uniform vec4 grid_color : source_color = vec4(0.5, 0.22, 0.58, 1.0);
uniform vec4 accent_color : source_color = vec4(0.09, 0.84, 1.0, 1.0);
uniform float grid_size = 96.0;
uniform float grid_alpha : hint_range(0.0, 1.0) = 0.18;
uniform float accent_strength : hint_range(0.0, 1.0) = 0.1;
uniform float speed = 0.05;
uniform vec2 rect_size = vec2(1179.0, 2556.0);
uniform bool use_pattern = false;
uniform sampler2D pattern_texture : source_color, filter_linear, repeat_enable;
uniform float pattern_alpha : hint_range(0.0, 1.0) = 0.25;

void fragment() {
	vec2 size_px = max(rect_size, vec2(1.0));
	vec2 px = UV * size_px;
	float t = TIME * speed;
	vec3 col = mix(color_top.rgb, color_bottom.rgb, UV.y);

	vec2 edge_px = min(px, size_px - px);
	float edge_distance = min(edge_px.x, edge_px.y) / min(size_px.x, size_px.y);
	col += accent_color.rgb * accent_strength * exp(-edge_distance * 14.0);

	float fade = smoothstep(0.0, 0.7, UV.y);
	if (use_pattern) {
		vec4 pat = texture(pattern_texture, (px + vec2(0.0, t * 200.0)) / vec2(textureSize(pattern_texture, 0)));
		col = mix(col, pat.rgb, pat.a * pattern_alpha);
	} else {
		vec2 gp = vec2(px.x, px.y + t * grid_size * 4.0) / grid_size;
		vec2 gl = abs(fract(gp) - 0.5);
		float line = max(smoothstep(0.47, 0.5, gl.x), smoothstep(0.47, 0.5, gl.y));
		col = mix(col, grid_color.rgb, line * grid_alpha * fade);
	}

	COLOR = vec4(col, 1.0);
}
