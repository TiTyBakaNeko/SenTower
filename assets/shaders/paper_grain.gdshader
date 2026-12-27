shader_type canvas_item;

// V9.0 Watercolor Special-Paper Subtle Grain Overlay
// Ultra-light matte cotton-paper fibres (2%-3% opacity) for warm book-page poise.

uniform float opacity : hint_range(0.0, 0.15) = 0.028;
uniform float grain_scale : hint_range(64.0, 1024.0) = 260.0;
uniform vec2 viewport_size = vec2(1080.0, 1920.0);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 px = UV * viewport_size;
	vec2 g = px / max(grain_scale, 1.0) * 90.0;
	float n1 = hash21(floor(g));
	float n2 = hash21(floor(g * 2.13 + vec2(17.1, 31.7)));
	float fiber = sin(px.x * 0.045 + sin(px.y * 0.07) * 1.3) * 0.5 + 0.5;
	float v = n1 * 0.48 + n2 * 0.34 + fiber * 0.18;
	vec3 warm_valley = vec3(0.32, 0.27, 0.21);
	vec3 ivory_peak = vec3(1.0, 0.992, 0.965);
	vec3 col = mix(warm_valley, ivory_peak, smoothstep(0.32, 0.68, v));
	float a = abs(v - 0.5) * 2.0 * opacity;
	COLOR = vec4(col, a);
}
