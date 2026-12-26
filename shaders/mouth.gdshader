shader_type spatial;
render_mode depth_prepass_alpha;
uniform float open = 0.0; uniform float smile = 1.0; uniform float big = 0.0; uniform float hush = 0.0;
void fragment() {
	vec2 p = (UV - 0.5) * 2.0 / mix(1.0, 0.55, hush); float aa = fwidth(p.x) * 2.0; float w = mix(mix(0.86, 0.62, open), 0.92, big);
	float x = p.x / w; float mid = smile * (0.30 - 0.62 * x * x) * (1.0 - open * 0.5); float h = open * mix(0.72, 0.90, big) * sqrt(max(0.0, 1.0 - x * x));
	float in_x = 1.0 - smoothstep(1.0 - aa, 1.0, abs(x)); float d = abs(p.y - mid) - h;
	float line = (1.0 - smoothstep(0.13, 0.13 + aa * 1.5, d)) * in_x; float inner = (1.0 - smoothstep(-0.05, aa, d)) * in_x * step(0.02, open);
	vec3 c = mix(vec3(0.05, 0.015, 0.02), vec3(0.28, 0.02, 0.04), inner); float tongue = inner * (1.0 - smoothstep(0.5, 0.55, length((p - vec2(0.0, mid + h * 0.95)) / vec2(0.75, 0.75 * open + 0.01))));
	ALBEDO = mix(c, vec3(0.85, 0.22, 0.28), tongue); ALPHA = line; ROUGHNESS = 0.5;
}
