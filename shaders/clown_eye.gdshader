shader_type spatial;
// глаз клоуна: выпуклый белок, радужка с лучиками, веко с ресницами, блик; happy прищуривает снизу
render_mode depth_prepass_alpha;
uniform float blink = 0.0; uniform float happy = 0.0; uniform float wide = 0.0; uniform vec2 look = vec2(0.0); uniform float show = 1.0; uniform float side = 1.0; uniform vec3 paint : source_color = vec3(0.42, 0.21, 0.85); uniform vec3 iris : source_color = vec3(0.12, 0.62, 0.95);
void fragment() {
	vec2 p = (UV - 0.5) * 2.0; float r = length(p), aa = fwidth(r) * 1.5; vec2 q = p - look * 0.34; q.y *= 0.86; float d = length(q), a = atan(q.y, q.x); float R = 0.60, P = mix(0.37, 0.30, wide);
	vec3 c = vec3(0.97, 0.98, 1.0) * mix(1.0, 0.72, smoothstep(0.55, 1.0, r)) ; c *= mix(0.80, 1.0, smoothstep(-0.95, -0.35, p.y));
	float ray = 0.5 + 0.5 * sin(a * 23.0 + sin(a * 7.0) * 2.0); vec3 ir = mix(iris * 0.45, iris * 1.35 + vec3(0.08, 0.12, 0.02), smoothstep(-0.45, 0.45, q.y)) * (0.82 + 0.28 * ray * smoothstep(P, R, d)); ir *= mix(1.0, 0.35, smoothstep(R - 0.09, R, d));
	c = mix(c, ir, 1.0 - smoothstep(R - aa, R, d)); c = mix(c, vec3(0.012, 0.008, 0.03), 1.0 - smoothstep(P - aa, P, d));
	c = mix(c, vec3(1.0), 1.0 - smoothstep(0.125 - aa, 0.125, length(q - vec2(-0.17, -0.20)))); c = mix(c, vec3(0.9, 1.0, 1.0), 0.75 * (1.0 - smoothstep(0.055 - aa, 0.055, length(q - vec2(0.16, 0.17)))));
	float up = mix(mix(-0.62, -1.0, wide), 0.86, blink) + 0.30 * p.x * p.x; float dn = mix(1.15, 0.42, happy) - 0.34 * happy * (1.0 - p.x * p.x) ; float hu = 1.0 - smoothstep(up - aa, up, p.y), hd = smoothstep(dn - aa, dn, p.y);
	float lash = max(1.0 - smoothstep(0.075, 0.075 + aa, abs(p.y - up)), 0.0); vec3 lid = paint * mix(0.75, 1.15, smoothstep(-1.0, up, p.y)); c = mix(c, vec3(0.96, 0.88, 0.80) * mix(1.0, 0.8, smoothstep(dn, dn + 0.2, p.y)), hd); c = mix(c, lid, hu); c = mix(c, vec3(0.03, 0.01, 0.06), lash); c = mix(c, vec3(0.05, 0.02, 0.09), smoothstep(0.93 - aa, 0.93, r));
	float open_ = (1.0 - hu) * (1.0 - hd); ALBEDO = c; EMISSION = c * 0.16 + iris * (1.0 - smoothstep(P, R, d)) * open_ * 0.25; ALPHA = (1.0 - smoothstep(1.0 - aa, 1.0, r)) * show; ROUGHNESS = mix(0.55, 0.06, open_); SPECULAR = 0.6;
}
