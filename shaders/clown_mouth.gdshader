shader_type spatial;
render_mode depth_prepass_alpha;
uniform float open = 0.2; uniform float evil = 0.0; uniform float show = 1.0;
void fragment() {
	vec2 p = (UV - 0.5) * 2.0; float aa = fwidth(p.x) * 2.0; float x = p.x / 0.90; float curve = 0.62 * x * x; float mid = 0.28 - curve; float o = 0.14 + open * 0.42; float h = o * sqrt(max(0.0, 1.0 - x * x)); float wide = 0.17 * sqrt(max(0.0, 1.0 - pow(abs(p.x) / 0.99, 6.0)));
	float d = abs(p.y - mid) - h; float lip = (1.0 - smoothstep(wide, wide + aa, d)) * (1.0 - smoothstep(0.985, 1.0, abs(p.x))); float in_ = (1.0 - smoothstep(-aa, 0.0, d)) * step(abs(x), 1.0);
	vec3 c = mix(vec3(0.95, 0.06, 0.16), vec3(0.45, 0.0, 0.06), evil); float n = mix(5.0, 8.0, evil); float t = fract(x * n * 0.5 + 0.5); float zig = mix(0.10, 0.75 * (abs(t - 0.5) * 2.0), evil); float yy = (p.y - mid + h) / max(2.0 * h, 0.01);
	float teeth = max(1.0 - smoothstep(0.42 - zig * 0.5, 0.45 - zig * 0.5, yy), smoothstep(0.66 + zig * 0.4, 0.69 + zig * 0.4, yy)); float gap = smoothstep(0.0, 0.07, min(t, 1.0 - t));
	vec3 inn = mix(vec3(0.10, 0.0, 0.03), mix(vec3(1.0, 0.98, 0.9), vec3(0.95, 0.9, 0.55), evil) * (0.55 + 0.45 * gap), teeth); c = mix(c, inn, in_);
	ALBEDO = c; EMISSION = c * 0.35 + vec3(1.0, 0.25, 0.05) * in_ * (1.0 - teeth) * evil * 0.9; ALPHA = lip * show; ROUGHNESS = 0.3;
}
