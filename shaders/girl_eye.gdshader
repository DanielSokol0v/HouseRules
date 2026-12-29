shader_type spatial;
// глаз девушки-призрака: миндалевидный разрез, светящаяся радужка, густые ресницы со стрелкой. UV.x от переносицы к виску, UV.y сверху вниз
uniform vec3 iris : source_color = vec3(0.16, 0.72, 0.91); uniform float show = 1.0; uniform float shut = 0.0;
float ign(vec2 p) { return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715)))); }
void fragment() {
	if (show < 0.995 && ign(floor(FRAGCOORD.xy)) > show) discard;
	vec2 p = (UV - 0.5) * 2.0; p.y = -p.y; float x = p.x / 0.80; float k = max(0.0, 1.0 - x * x); float tilt = 0.10 * p.x; float up = 0.47 * pow(k, 0.62) + tilt, lo = -0.42 * pow(k, 0.85) + tilt; up = mix(up, lo + 0.03, shut);
	float fw = fwidth(p.y) + 0.01; float open = smoothstep(up + fw, up - fw, p.y) * smoothstep(lo - fw, lo + fw, p.y) * step(abs(x), 1.0);
	float th = 0.10 + 0.10 * smoothstep(-0.6, 0.9, p.x); float lash = step(abs(x), 1.02) * step(up - 0.03, p.y) * smoothstep(up + th + fw, up + th - fw, p.y); float wing = smoothstep(0.045, 0.02, abs(p.y - (0.13 + (p.x - 0.70) * 0.95)) - 0.055 * smoothstep(0.98, 0.62, p.x)) * step(0.62, p.x) * step(p.x, 0.97); float low = step(abs(x), 1.0) * smoothstep(0.04, 0.02, abs(p.y - lo)) * smoothstep(-0.4, 0.6, p.x);
	lash = max(max(lash, wing), low); if (max(open, lash) < 0.5) discard;
	vec2 c = p - vec2(-0.02, 0.03); float r = length(c * vec2(1.0, 0.86)); vec3 w = mix(vec3(0.80, 0.90, 0.96), vec3(0.45, 0.58, 0.72), smoothstep(0.1, 0.0, up - p.y - 0.05)); float an = atan(c.y, c.x); vec3 i = iris * (0.55 + 0.65 * smoothstep(0.38, 0.12, r) + 0.18 * sin(an * 26.0) + 0.5 * smoothstep(0.05, -0.35, c.y)); i = mix(i, iris * 0.12, smoothstep(0.30, 0.40, r)); i = mix(i, vec3(0.01), smoothstep(0.175, 0.15, r));
	float ir = smoothstep(0.42, 0.40, r); vec3 a = mix(w, i, ir); float sp = smoothstep(0.10, 0.075, length(c - vec2(-0.13, 0.17))) + 0.6 * smoothstep(0.055, 0.04, length(c - vec2(0.14, -0.14))); a = mix(a, vec3(0.012, 0.010, 0.02), lash * (1.0 - open) + (1.0 - open) * (1.0 - lash));
	ALBEDO = a; ROUGHNESS = 0.15; EMISSION = (a * (0.35 + 0.9 * ir) + vec3(sp)) * open; SPECULAR = 0.5;
}
