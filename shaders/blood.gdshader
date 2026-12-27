shader_type spatial;
// кровь ложится на то, что видно в кадре: на стены, панели и рамы любой формы, ничего не торчит и не проваливается
render_mode unshaded, cull_front, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D ink : filter_linear_mipmap, repeat_disable; uniform sampler2D dep : hint_depth_texture, filter_nearest; uniform sampler2D scr : hint_screen_texture, filter_linear;
uniform vec3 size = vec3(2.0, 0.6, 0.4); uniform float show = 1.0; uniform float glow = 0.0; uniform vec3 col : source_color = vec3(0.66, 0.012, 0.018);
varying mat4 inv;
void vertex() { inv = inverse(MODEL_MATRIX); }
void fragment() {
	float z = textureLod(dep, SCREEN_UV, 0.0).r; vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0); v.xyz /= v.w; vec3 p = (inv * INV_VIEW_MATRIX * vec4(v.xyz, 1.0)).xyz;
	vec3 n = normalize(cross(dFdy(p), dFdx(p))); vec3 a = abs(p) / (size * 0.5); if (max(a.x, max(a.y, a.z)) > 1.0) discard;
	vec2 u = vec2(p.x / size.x + 0.5, 0.5 - p.y / size.y); vec4 t = textureLod(ink, u, clamp(log2(-v.z * 0.35), 0.0, 4.0)); float face = smoothstep(0.25, 0.5, abs(n.z));
	float on = smoothstep(0.0, 0.25, show * 1.5 - u.y * 0.9 - (1.0 - t.g) * 0.25); float al = t.a * face * on * (1.0 - smoothstep(0.85, 1.0, a.z)); if (al < 0.01) discard;
	vec2 e = vec2(0.004 * size.y / size.x, 0.004); float gx = textureLod(ink, u + vec2(e.x, 0.0), 1.0).r - textureLod(ink, u - vec2(e.x, 0.0), 1.0).r, gy = textureLod(ink, u + vec2(0.0, e.y), 1.0).r - textureLod(ink, u - vec2(0.0, e.y), 1.0).r;
	vec3 s = textureLod(scr, SCREEN_UV, 0.0).rgb; float lum = dot(s, vec3(0.3, 0.59, 0.11)); float wet = clamp(gy * 1.2 + gx * 0.5, 0.0, 1.0); wet *= wet;
	ALBEDO = col * (lum * 2.7 + 0.045 + glow) * mix(0.62, 1.15, t.r) * mix(0.8, 1.1, t.g) + vec3(1.0, 0.75, 0.7) * wet * (lum + glow * 0.4) * 0.45; ALPHA = al * 0.96;
}
