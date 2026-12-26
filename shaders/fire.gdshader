shader_type spatial;
// огонь: два слоя шума бегут вверх, форма языками, цвет от белого к красному; mood делает его зелёным
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap; uniform float seed = 0.0; uniform float gain = 3.0; global uniform float mood;
void fragment() {
	vec2 u = UV; float y = 1.0 - u.y; float n = texture(noise, vec2(u.x * 0.55 + seed, u.y * 0.45 + TIME * 0.62)).r * 0.65 + texture(noise, vec2(u.x * 1.2 - seed, u.y * 0.9 + TIME * 1.05)).r * 0.35;
	float x = abs(u.x - 0.5) * 2.0 + (n - 0.5) * 0.35 * y; float body = (1.0 - smoothstep(0.35, 0.95, x)) * smoothstep(0.0, 0.05, y); float t = body * (1.25 - y * 1.05) - (1.0 - n) * (0.35 + y * 0.95); t = clamp(t * 2.6, 0.0, 1.0);
	vec3 w = mix(vec3(0.9, 0.10, 0.01), vec3(1.0, 0.55, 0.10), smoothstep(0.1, 0.55, t)); w = mix(w, vec3(1.0, 0.80, 0.38), smoothstep(0.7, 1.0, t)); vec3 g = mix(vec3(0.02, 0.45, 0.20), vec3(0.75, 1.0, 0.80), smoothstep(0.1, 0.95, t));
	ALBEDO = mix(w, g, mood * 0.35) * t * gain;
}
