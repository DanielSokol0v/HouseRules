shader_type canvas_item;
// скорость: края кадра тянутся от центра, поверх тонкие росчерки
uniform float amount = 0.0; uniform sampler2D noise : repeat_enable; uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
void fragment() {
	vec2 q = UV - vec2(0.5, 0.52); vec2 p = q * vec2(1.7, 1.0); float r = length(p); float k = smoothstep(0.30, 1.0, r) * amount; vec3 c = vec3(0.0); float j = fract(sin(dot(floor(FRAGCOORD.xy), vec2(12.98, 78.23))) * 43758.5);
	for (int i = 0; i < 9; i++) c += texture(screen, SCREEN_UV - q * k * 0.085 * (float(i) + j) / 9.0).rgb; c /= 9.0;
	float a = atan(p.y, p.x); float n = texture(noise, vec2(a * 5.0, floor(TIME * 24.0) * 0.137)).r; float w = texture(noise, vec2(a * 1.7 + 0.4, TIME * 2.4 - r * 0.30)).r; float s = smoothstep(0.66, 0.78, n) * smoothstep(0.45, 0.65, w) * smoothstep(0.50, 0.95, r); COLOR = vec4(c + vec3(0.85, 0.95, 1.0) * s * amount * 0.30, 1.0);
}
