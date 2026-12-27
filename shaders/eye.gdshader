shader_type spatial;
// глаз целиком в шейдере: веки, взгляд, испуг
uniform vec3 iris : source_color = vec3(0.2, 0.12, 0.08);
uniform float blink = 0.0; uniform float fear = 0.0; uniform float happy = 0.0; uniform float squint = 0.0; uniform float angry = 0.0; uniform float side = 1.0; uniform vec2 look = vec2(0.0);
uniform vec3 lid : source_color = vec3(0.5); uniform float slit = 0.0; uniform float bar = 0.0;
void fragment() {
	vec2 p = (UV - 0.5) * 2.0; float aa = fwidth(p.y) * 1.5; float r = length(p);
	vec2 q = (p - look * 0.28 - vec2(0.0, 0.03)) / mix(0.80, 0.42, fear);
	float d = length(q); vec3 c = vec3(0.97, 0.97, 1.0) * (1.0 - 0.25 * smoothstep(0.2, -1.0, p.y));
	c = mix(c, mix(iris * 0.45, iris * 1.7 + 0.05, smoothstep(-0.7, 0.9, q.y)), 1.0 - smoothstep(1.0 - aa * 2.0, 1.0, d));
	vec2 pu = q * vec2(mix(1.0, 3.2, slit), mix(1.0, 2.6, bar)); c = mix(c, vec3(0.012, 0.008, 0.015), 1.0 - smoothstep(0.60 - aa * 2.0, 0.60, length(pu)));
	float h = max(1.0 - smoothstep(0.24, 0.24 + aa, length(p - vec2(-0.28, -0.38))), 0.8 * (1.0 - smoothstep(0.10, 0.10 + aa, length(p - vec2(0.30, 0.30)))));
	c = mix(c, vec3(1.0), h);
	float up = mix(-1.05, 0.22, blink) + 0.20 * p.x * p.x * blink; up = max(up, mix(-1.05, -0.30, squint)); up = max(up, mix(-1.05, -0.42 - 0.50 * p.x * side, angry)); float lowv = mix(1.15, 0.10, max(blink, happy)) - 0.35 * happy * (1.0 - p.x * p.x); lowv = min(lowv, mix(1.15, 0.52, squint));
	float cl = max(1.0 - smoothstep(up - aa, up, p.y), smoothstep(lowv, lowv + aa, p.y)); float ln = max(1.0 - smoothstep(0.07, 0.07 + aa, abs(p.y - up)), 1.0 - smoothstep(0.07, 0.07 + aa, abs(p.y - lowv)));
	c = mix(c, lid, cl); c = mix(c, vec3(0.03, 0.015, 0.02), max(ln * step(0.02, max(max(blink, happy), max(squint, angry))), smoothstep(0.90 - aa, 0.90, r) * (1.0 - cl)));
	ALBEDO = c; EMISSION = c * h * 0.35 * (1.0 - cl); ROUGHNESS = 0.12; SPECULAR = 0.6;
}
