shader_type canvas_item;

// V8 reward-only lacquer card shader. Kept for rare reward focus states.

uniform vec2 rect_size = vec2(910.0, 250.0);
uniform vec4 base_color : source_color = vec4(0.094, 0.145, 0.227, 0.96);
uniform vec4 accent_color : source_color = vec4(0.843, 0.659, 0.243, 1.0);
uniform vec4 holo_tint : source_color = vec4(0.843, 0.659, 0.243, 1.0);
uniform float chamfer_size : hint_range(0.0, 48.0) = 12.0;
uniform float border_width : hint_range(1.0, 8.0) = 1.0;
uniform float holo_intensity : hint_range(0.0, 1.0) = 0.12;
uniform float sweep_speed : hint_range(0.0, 3.0) = 0.0;
uniform float phase_offset : hint_range(0.0, 6.28) = 0.0;
uniform float is_cursed : hint_range(0.0, 1.0) = 0.0;

float sd_chamfer(vec2 p, vec2 sz, float ch) {
	float d_box = max(max(-p.x, p.x - sz.x), max(-p.y, p.y - sz.y));
	float inv_s2 = 0.70710678;
	float d_tl = (ch - (p.x + p.y)) * inv_s2;
	float d_br = (ch - ((sz.x - p.x) + (sz.y - p.y))) * inv_s2;
	float d_tr = (ch * 0.45 - ((sz.x - p.x) + p.y)) * inv_s2;
	float d_bl = (ch * 0.45 - (p.x + (sz.y - p.y))) * inv_s2;
	return max(d_box, max(max(d_tl, d_br), max(d_tr, d_bl)));
}

void fragment() {
	vec2 sz = rect_size;
	if (sz.x < 2.0 || sz.y < 2.0) {
		sz = vec2(1.0) / max(fwidth(UV), vec2(0.0001));
	}
	vec2 p = UV * sz;
	float d = sd_chamfer(p, sz, chamfer_size);
	float aa = 1.0;
	float mask = 1.0 - smoothstep(-aa, aa, d);

	if (mask <= 0.001) {
		COLOR = vec4(0.0);
	} else {
		// Deep brushed obsidian metallic card gradient
		vec3 col = mix(base_color.rgb * 1.18, base_color.rgb * 0.78, UV.y);

		// Left side rarity aura wash
		float left_glow = exp(-UV.x * 3.2) * 0.28;
		col += accent_color.rgb * left_glow;

		// One warm gold sheen is allowed on rare rewards. No rainbow prism or scanline.
		if (sweep_speed > 0.001) {
			float t_cycle = fract(TIME * sweep_speed * 0.26 + phase_offset * 0.16);
			float sweep_x = mix(-0.4, 1.45, t_cycle);
			float diag = UV.x * 0.90 - UV.y * 0.32;
			float band = exp(-pow((diag - sweep_x) * 8.0, 2.0));
			col += accent_color.rgb * band * holo_intensity;
		}

		// Subtle inner glow hugging the card rim
		float pulse = 1.0;
		float inner_rim = exp(d * 0.065) * 0.26 * pulse;
		col += accent_color.rgb * inner_rim;

		// Left solid accent stripe (6px)
		float left_bar = 1.0 - smoothstep(5.0, 6.5, p.x);
		col = mix(col, accent_color.rgb, left_bar * 0.95);

		// Crisp outer luminous border
		float border_m = smoothstep(-border_width - aa, -border_width + 0.4, d);
		vec3 border_col = mix(accent_color.rgb, vec3(1.0, 0.98, 0.90), 0.25 * pulse);
		col = mix(col, border_col, border_m);

		float final_a = max(base_color.a, border_m) * mask;
		COLOR = vec4(col, final_a) * COLOR;
	}
}
