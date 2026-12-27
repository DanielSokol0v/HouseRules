shader_type spatial;
// дым гранаты: идём лучом сквозь коробку и собираем густоту. Не зависит от настроек графики, поэтому честен для всех
render_mode unshaded, cull_front, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
uniform sampler2D noise : repeat_enable, filter_linear; uniform sampler2D depth : hint_depth_texture, filter_nearest; instance uniform float grow = 1.0; instance uniform float fade = 0.0; instance uniform float seed = 0.0;
varying vec3 wp; varying flat vec3 c0;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; c0 = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz; }
float dens(vec3 q) {
	vec3 e = q / vec3(2.45, 1.75, 2.45); float r = length(e) / max(0.05, grow); vec3 w = q * 0.16 + vec3(seed, TIME * 0.012, -seed); float n = texture(noise, w.xy + w.z * 0.7).r * 0.5 + texture(noise, w.zy * 1.7 + w.x + 0.31).r * 0.32 + texture(noise, w.xz * 3.1 + w.y).r * 0.18;
	return smoothstep(0.0, 0.22, 1.02 - r - (0.62 - n) * 0.75 - fade * 1.3) * 4.2;
}
void fragment() {
	vec3 ro = CAMERA_POSITION_WORLD, rd = normalize(wp - ro); float d = texture(depth, SCREEN_UV).r; vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0); float solid = length(v.xyz / v.w);
	vec3 h = vec3(2.65, 2.25, 2.65); vec3 o = ro - c0; vec3 t1 = (-h - o) / rd, t2 = (h - o) / rd; vec3 a = min(t1, t2), b = max(t1, t2); float t0 = max(0.0, max(a.x, max(a.y, a.z))), te = min(min(b.x, min(b.y, b.z)), solid); if (te <= t0) discard;
	const int N = 22; float st = (te - t0) / float(N), tr = 1.0; float j = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))); vec3 col = vec3(0.0);
	for (int i = 0; i < N; i++) { vec3 q = o + rd * (t0 + (float(i) + j) * st); float k = dens(q); if (k > 0.01) { float lit = 0.62 + 0.38 * smoothstep(-1.3, 1.5, q.y) - 0.22 * clamp(dens(q + vec3(0.25, 0.5, 0.15)) * 0.25, 0.0, 1.0); float al = 1.0 - exp(-k * st); col += tr * al * vec3(0.72, 0.71, 0.70) * lit; tr *= 1.0 - al; if (tr < 0.02) break; } }
	float A = 1.0 - tr; ALPHA = A > 0.97 ? 1.0 : A; ALBEDO = col / max(A, 0.001);
}
