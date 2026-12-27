shader_type canvas_item;

// V8 moon-night backdrop. The reference grid is deliberately restrained and local.

uniform vec2 viewport_size = vec2(1080.0, 1920.0);
uniform vec4 bg_top : source_color = vec4(0.043, 0.071, 0.125, 1.0);
uniform vec4 bg_bottom : source_color = vec4(0.063, 0.102, 0.173, 1.0);
uniform vec4 grid_color : source_color = vec4(0.525, 0.718, 0.788, 0.025);
uniform vec4 accent_glow : source_color = vec4(0.843, 0.659, 0.243, 0.025);
uniform float grid_spacing : hint_range(24.0, 128.0) = 54.0;
uniform float scan_speed : hint_range(0.0, 2.0) = 0.0;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.32;
uniform float overlay_alpha : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 sz = viewport_size;
	if (sz.x < 2.0 || sz.y < 2.0) {
		sz = vec2(1.0) / max(fwidth(UV), vec2(0.0001));
	}
	vec2 p = UV * sz;

	// Deep vertical obsidian base
	vec3 col = mix(bg_top.rgb, bg_bottom.rgb, clamp(UV.y, 0.0, 1.0));

	// Subtle top-right and bottom-left ambient tactical glow
	float glow_tr = exp(-length((UV - vec2(0.88, 0.14)) * vec2(1.2, 1.9)) * 2.4);
	float glow_bl = exp(-length((UV - vec2(0.12, 0.84)) * vec2(1.2, 1.9)) * 2.6);
	col += grid_color.rgb * glow_tr * 0.11;
	col += accent_glow.rgb * glow_bl * 0.14;

	// Faint paper registration marks. At full-screen scale they stay below 4%.
	vec2 cell = mod(p, grid_spacing) - vec2(grid_spacing * 0.5);
	float cross_h = step(abs(cell.y), 0.75) * step(abs(cell.x), 4.2);
	float cross_v = step(abs(cell.x), 0.75) * step(abs(cell.y), 4.2);
	float cross_m = max(cross_h, cross_v);

	// Subtle major grid line every 4 cells
	vec2 major = abs(mod(p, grid_spacing * 4.0) - vec2(grid_spacing * 2.0));
	float line_m = max(1.0 - smoothstep(0.0, 1.2, major.x), 1.0 - smoothstep(0.0, 1.2, major.y)) * 0.28;

	// Micro diagonal tactical grain
	float diag_line = (1.0 - smoothstep(0.0, 1.1, abs(mod(p.x + p.y, 26.0) - 13.0))) * 0.14;

	col += grid_color.rgb * (cross_m * grid_color.a + line_m * grid_color.a + diag_line * grid_color.a);

	// No constant radar scan in V8. Local battle/map cues may opt in separately.

	// Cinematic vignette around screen edges
	vec2 c_uv = (UV - 0.5) * vec2(1.05, 1.0);
	float vig = smoothstep(0.32, 0.92, length(c_uv));
	col = mix(col, vec3(0.015, 0.020, 0.036), vig * vignette_strength);

	COLOR = vec4(col, overlay_alpha) * COLOR;
}
