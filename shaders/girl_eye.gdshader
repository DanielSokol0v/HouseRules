shader_type spatial;
// глаз девушки: миндалевидный разрез, объёмная радужка, ресницы лучиками, моргание. UV.x от переносицы к виску, UV.y сверху вниз, COLOR.b какая сторона
uniform vec3 iris : source_color = vec3(0.16, 0.72, 0.91); uniform float show = 1.0; uniform float shut = 0.0; uniform vec2 look = vec2(0.0); uniform float glow = 1.0;
float ign(vec2 p) { return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715)))); }
void fragment() {
	if (show < 0.995 && ign(floor(FRAGCOORD.xy)) > show) discard;
	float sd = COLOR.b * 2.0 - 1.0; vec2 p = (UV - 0.5) * 2.0; p.y = -p.y; float s = p.x / 0.72, k = max(0.0, 1.0 - s * s), tilt = 0.075 * s;
	float up0 = 0.46 * pow(k, 0.52) * (1.0 - 0.06 * s) + tilt - 0.02, lo = -0.46 * pow(k, 0.72) + tilt; float up = mix(up0, lo + 0.05, shut); float in_ = step(abs(s), 1.0);
	float fw = fwidth(p.y) * 0.7 + 0.004; float open = in_ * smoothstep(up + fw, up - fw, p.y) * smoothstep(lo - fw, lo + fw, p.y);
	// верхние ресницы: толстая линия, к виску длиннее, с лучиками и стрелкой
	float t = clamp((s + 1.0) * 0.5, 0.0, 1.25); float ph = fract(t * 7.0 + 0.1); float spike = pow(1.0 - abs(ph * 2.0 - 1.25) / 1.25, 1.5) * smoothstep(0.30, 0.85, t); float th = 0.055 + 0.075 * smoothstep(0.0, 0.9, t) + 0.12 * spike;
	float lx = p.x - (p.y - up) * 0.55 * smoothstep(0.4, 1.0, t); float s2 = lx / 0.72, k2 = max(0.0, 1.0 - s2 * s2); float upl = mix(0.46 * pow(k2, 0.52) * (1.0 - 0.06 * s2) + 0.075 * s2 - 0.02, -0.46 * pow(k2, 0.72) + 0.075 * s2 + 0.05, shut); float lash = step(abs(s2), 1.0) * step(upl - 0.03, p.y) * smoothstep(upl + th + fw, upl + th - fw, p.y);
	vec2 w = p - vec2(0.66, 0.06); float wl = clamp(w.x / 0.30, 0.0, 1.0); float wing = step(0.0, w.x) * step(w.x, 0.30) * smoothstep(0.075 * (1.0 - wl) + fw, 0.075 * (1.0 - wl) - fw, abs(w.y - 0.95 * w.x - 0.04 - 0.4 * wl * w.x));
	float ph2 = fract(t * 9.0); float lowl = in_ * smoothstep(0.045 + fw, 0.045 - fw, abs(p.y - lo + 0.02)) * smoothstep(0.35, 0.8, t) + in_ * step(p.y, lo) * smoothstep(0.55, 0.75, t) * step(t, 0.97) * smoothstep(0.10 * (1.0 - abs(ph2 * 2.0 - 1.0)) + fw, 0.10 * (1.0 - abs(ph2 * 2.0 - 1.0)) - fw, lo - p.y);
	lash = clamp(max(max(lash, wing), lowl), 0.0, 1.0); if (max(open, lash) < 0.5) discard;
	vec3 vt = vec3(dot(VIEW, normalize(cross(vec3(0.0, 1.0, 0.0), NORMAL))), VIEW.y, 0.0); vec2 c = (p - vec2(-0.03, 0.03) - vec2(look.x * sd, look.y) + vec2(vt.x * sd, vt.y - NORMAL.y) * 0.06) * vec2(1.0, 0.87); float r = length(c), R = 0.46;
	float shade = smoothstep(0.26, 0.0, up - p.y); vec3 a = mix(vec3(0.90, 0.93, 0.97), vec3(0.42, 0.46, 0.62), shade * 0.85); a = mix(a, vec3(0.85, 0.55, 0.55), smoothstep(0.80, 1.0, -s) * 0.7);
	float an = atan(c.y, c.x); vec3 i = iris * mix(0.28, 1.25, smoothstep(0.24, -0.34, c.y)); i += iris * 0.35 * (0.5 + 0.5 * sin(an * 22.0 + sin(an * 7.0) * 2.0)) * smoothstep(R, 0.16, r); i += vec3(0.5, 0.6, 0.6) * smoothstep(0.17, 0.0, length((c - vec2(0.0, -0.24)) * vec2(0.65, 1.0))) * 0.55; i = mix(i, iris * 0.10, smoothstep(R - 0.09, R - 0.01, r)); i = mix(i, vec3(0.008, 0.008, 0.02), smoothstep(0.215, 0.185, length(c * vec2(1.0, 0.90)))); i *= 1.0 - 0.55 * shade;
	float ir = smoothstep(R + fw, R - fw, r); a = mix(a, i, ir); vec2 hc = vec2(c.x * sd, c.y); float sp = smoothstep(1.0, 0.80, length((hc - vec2(-0.13, 0.17)) / vec2(0.095, 0.115))) + 0.8 * smoothstep(1.0, 0.7, length((hc - vec2(0.16, -0.16)) / vec2(0.050, 0.055))) + 0.6 * smoothstep(1.0, 0.7, length((hc - vec2(0.05, 0.24)) / vec2(0.030, 0.030)));
	float ink = max(lash, 1.0 - open); ink = clamp(ink, 0.0, 1.0); a = mix(a, vec3(0.012, 0.010, 0.022), ink); sp *= 1.0 - ink;
	ALBEDO = a; ROUGHNESS = mix(0.12, 0.6, ink); SPECULAR = 0.4; EMISSION = (a * (0.05 + 0.40 * ir * glow) + vec3(sp)) * (1.0 - ink);
}
