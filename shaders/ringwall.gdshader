shader_type spatial;
// кольцо призрачного огня: стена сжимается к центру
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap; uniform float power = 1.0; uniform vec3 tone : source_color = vec3(0.15, 1.0, 0.45); uniform float turns = 9.0;
void fragment() {
	float y = 1.0 - UV.y; vec2 u = vec2(UV.x * turns, UV.y * 0.55); float n = texture(noise, u + vec2(0.0, TIME * 0.55)).r * 0.6 + texture(noise, u * 2.1 + vec2(0.3, TIME * 0.95)).r * 0.4;
	float f = clamp((n - 0.18 - y * 0.62) * 3.2, 0.0, 1.0); float base = exp(-y * 14.0); ALBEDO = mix(tone * 0.5, vec3(0.8, 1.0, 0.85), f * f) * (f * 1.5 + base * 1.2) * power;
}
