shader_type canvas_item;

// V9.0 Rounded Matte Paper Card Shader (backward-compatible uniform contract with chamfer_panel)
// Replaces 45-degree sci-fi chamfers with soft 14-16 px book-card corners and crisp 1 px warm-grey edge.

uniform vec2 rect_size = vec2(400.0, 120.0);
uniform vec4 bg_color : source_color = vec4(1.0, 0.992, 0.980, 1.0);
uniform vec4 bg_color_bottom : source_color = vec4(1.0, 0.992, 0.980, 1.0);
uniform vec4 border_color : source_color = vec4(0.886, 0.855, 0.796, 1.0);
uniform float border_width : hint_range(0.0, 6.0) = 2.0;

uniform float chamfer_tl : hint_range(0.0, 64.0) = 26.0;
uniform float chamfer_tr : hint_range(0.0, 64.0) = 26.0;
uniform float chamfer_br : hint_range(0.0, 64.0) = 26.0;
uniform float chamfer_bl : hint_range(0.0, 64.0) = 26.0;

uniform float accent_bar_width : hint_range(0.0, 24.0) = 0.0;
uniform vec4 accent_color : source_color = vec4(0.851, 0.384, 0.357, 1.0);

uniform float shimmer_speed : hint_range(0.0, 4.0) = 0.0;
uniform float shimmer_strength : hint_range(0.0, 1.0) = 0.0;
uniform float top_highlight : hint_range(0.0, 0.5) = 0.0;
uniform float diag_pattern : hint_range(0.0, 0.2) = 0.0;

float sd_round_box(vec2 p, vec2 sz) {
	vec2 half_sz = sz * 0.5;
	vec2 q = p - half_sz;
	float r = (q.x < 0.0)
		? ((q.y < 0.0) ? chamfer_tl : chamfer_bl)
		: ((q.y < 0.0) ? chamfer_tr : chamfer_br);
	r = min(r, min(half_sz.x, half_sz.y));
	vec2 d = abs(q) - half_sz + vec2(r);
	return min(max(d.x, d.y), 0.0) + length(max(d, vec2(0.0))) - r;
}

void fragment() {
	vec2 sz = rect_size;
	if (sz.x < 2.0 || sz.y < 2.0) {
		sz = vec2(1.0) / max(fwidth(UV), vec2(0.0001));
	}
	vec2 p = UV * sz;
	float d = sd_round_box(p, sz);

	float aa = 1.0;
	float mask = 1.0 - smoothstep(-aa, aa, d);
	if (mask <= 0.001) {
		COLOR = vec4(0.0);
	} else {
		vec4 base_col = mix(bg_color, bg_color_bottom, clamp(UV.y, 0.0, 1.0));

		// Optional clean left semantic accent bar (no neon glow)
		if (accent_bar_width > 0.5) {
			float bar_m = 1.0 - smoothstep(accent_bar_width - 0.8, accent_bar_width + 0.8, p.x);
			base_col.rgb = mix(base_col.rgb, accent_color.rgb, clamp(bar_m * accent_color.a, 0.0, 1.0));
			base_col.a = max(base_col.a, bar_m * accent_color.a);
		}

		float border_m = 0.0;
		if (border_width > 0.1) {
			border_m = smoothstep(-border_width - aa, -border_width + 0.4, d);
		}
		vec3 final_rgb = mix(base_col.rgb, border_color.rgb, border_m * border_color.a);
		float final_a = max(base_col.a, border_m * border_color.a) * mask;

		COLOR = vec4(final_rgb, final_a) * COLOR;
	}
}
