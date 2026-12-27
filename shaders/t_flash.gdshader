shader_type spatial;
// вспышка у дула: языки пламени и звезда
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D noise : repeat_enable;
void fragment() {
	float k;
	if (UV.y >= 0.0) { float x = abs(UV.x * 2.0 - 1.0); float w = mix(0.55, 0.0, UV.y) + 0.10 * sin(UV.y * 9.0); k = smoothstep(w + 0.12, w * 0.25, x) * (1.0 - UV.y) * smoothstep(0.0, 0.06, UV.y); }
	else { vec2 p = vec2(UV.x, -UV.y) * 2.0 - 1.0; float a = atan(p.y, p.x), r = length(p); float s = 0.28 + 0.34 * pow(abs(cos(a * 2.5)), 6.0); k = smoothstep(s, s * 0.2, r); }
	ALBEDO = mix(vec3(3.2, 1.1, 0.25), vec3(4.5, 3.6, 2.2), k) * k; ALPHA = k;
}
