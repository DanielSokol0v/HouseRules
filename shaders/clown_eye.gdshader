shader_type spatial;
render_mode depth_prepass_alpha;
uniform float blink = 0.0; uniform float evil = 0.0; uniform vec2 look = vec2(0.0); uniform float show = 1.0; uniform float side = 1.0; uniform vec3 paint : source_color = vec3(0.48, 0.25, 0.82);
void fragment() {
	vec2 p = (UV - 0.5) * 2.0; float aa = fwidth(p.y) * 1.5; vec2 e = p / vec2(0.62, 0.72); float r = length(e);
	float star = abs(p.x) * 2.6 + abs(p.y) * 0.98; float al = 1.0 - smoothstep(1.0 - aa * 2.0, 1.0, min(star, r)); vec3 c = paint;
	vec3 sc = mix(vec3(0.98, 0.98, 1.0), vec3(0.015, 0.0, 0.03), evil); vec2 q = e - look * 0.35; float d = length(q); vec3 ir = mix(vec3(0.05, 0.55, 0.95), vec3(1.0, 0.12, 0.05), evil);
	vec3 i = mix(sc, ir, 1.0 - smoothstep(0.50, 0.50 + aa * 2.0, d)); i = mix(i, vec3(0.01), 1.0 - smoothstep(mix(0.30, 0.14, evil), mix(0.30, 0.14, evil) + aa * 2.0, length(q * vec2(1.0 + evil * 1.8, 1.0)))); i = mix(i, vec3(1.0), 1.0 - smoothstep(0.15, 0.15 + aa, length(q - vec2(-0.18, -0.2))));
	float up = mix(-1.1, 0.15, blink) + evil * (0.42 + 0.60 * e.x * side); float inside = (1.0 - smoothstep(0.93, 0.93 + aa * 2.0, r)); float lid = 1.0 - smoothstep(up - aa, up, e.y);
	c = mix(c, i, inside * (1.0 - lid)); c = mix(c, vec3(0.03, 0.0, 0.06), inside * max(smoothstep(0.84, 0.88, r), 1.0 - smoothstep(0.07, 0.10, abs(e.y - up)))); 
	ALBEDO = c; EMISSION = c * 0.35 + ir * inside * (1.0 - lid) * (1.0 - smoothstep(0.42, 0.55, d)) * mix(0.5, 3.0, evil); ALPHA = al * show; ROUGHNESS = 0.2;
}
