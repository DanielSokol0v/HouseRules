shader_type spatial;
// размытый край Наблюдателя: тёмная дымка вокруг тела, которая рвётся и тянется вниз
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap; uniform float thick = 0.055; uniform float power = 1.0; uniform vec3 tint : source_color = vec3(0.012, 0.010, 0.022); varying vec3 lp;
void vertex() { lp = VERTEX; float n = texture(noise, VERTEX.xy * 0.55 + vec2(VERTEX.z, -TIME * 0.22)).r; float low = smoothstep(1.3, 0.1, VERTEX.y); VERTEX += NORMAL * thick * (0.25 + n * (1.0 + 1.6 * low)); VERTEX.y -= low * n * 0.05; }
void fragment() {
	float n = texture(noise, lp.xy * vec2(1.3, 0.7) + vec2(lp.z * 0.8, TIME * 0.16)).r; float m = texture(noise, lp.zy * vec2(2.1, 1.2) + vec2(0.3, TIME * 0.27)).r; float f = abs(dot(normalize(NORMAL), VIEW)); float low = smoothstep(1.4, 0.2, lp.y);
	ALBEDO = tint; ALPHA = clamp(smoothstep(0.30, 0.85, n * 0.6 + m * 0.6) * (0.30 + 0.55 * low) * smoothstep(0.0, 0.55, f) * power * step(lp.y, 2.12 + n * 0.06), 0.0, 0.85);
}
