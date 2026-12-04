/*
 * Neon Transition Shader
 * ======================
 *
 * Full-screen scene transition used by TransitionManager. A slanted band sweeps down
 * the screen with a glowing leading edge.
 *
 * - Cover phase (reveal = false): everything above the edge is covered.
 * - Reveal phase (reveal = true): everything above the edge is uncovered, so the wipe
 *   keeps moving in the same direction through both phases.
 *
 * progress runs 0..1 in each phase. Colors come from color tokens via TransitionManager.
 */

shader_type canvas_item;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform bool reveal = false;
uniform vec4 cover_color : source_color = vec4(0.145, 0.0, 0.169, 1.0);
uniform vec4 edge_color : source_color = vec4(0.09, 0.84, 1.0, 1.0);
uniform float edge_width : hint_range(0.01, 0.3) = 0.06;
uniform float slant = 0.25;

void fragment() {
	float c = UV.y + (UV.x - 0.5) * slant;
	float start = -slant * 0.5 - 3.0 * edge_width;
	float end = 1.0 + slant * 0.5 + 3.0 * edge_width;
	float front = mix(start, end, progress);
	float edge_d = c - front;

	float covered = reveal ? smoothstep(0.0, 0.004, edge_d) : smoothstep(0.0, 0.004, -edge_d);
	float glow = exp(-abs(edge_d) / (edge_width * 0.5));

	vec3 col = mix(cover_color.rgb, edge_color.rgb, clamp(glow, 0.0, 1.0));
	float alpha = max(covered, glow * 0.9);
	COLOR = vec4(col, alpha);
}
