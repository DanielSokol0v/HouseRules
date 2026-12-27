shader_type spatial;
// полотно, обочины, земля и ограда гоночных трасс: один шейдер, вид задаёт style
render_mode specular_schlick_ggx;
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D nrm : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform int style = 0; uniform vec3 c1 : source_color = vec3(1.0); uniform vec3 c2 : source_color = vec3(1.0); uniform vec3 c3 : source_color = vec3(1.0); uniform float scale = 1.0; uniform float rough = 0.7; uniform float bump = 1.0; uniform float glow = 0.0; uniform float wide = 7.0; uniform float water = -99.0; uniform vec3 sky_c : source_color = vec3(0.25, 0.22, 0.45);
#include "res://shaders/warp.gdshaderinc"
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; if (mad_c.w > 0.5) { vec4 q = warp(wp); VERTEX += q.xyz - wp; NORMAL = warp_n(NORMAL, q.w); } }
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec4 eyes(vec2 uv, float op) {   // глаза, которые открываются в стенах: цвет и сколько закрывают обоев
	vec2 id = floor(uv / vec2(3.2, 2.6)); vec2 q = fract(uv / vec2(3.2, 2.6)) - 0.5; float h = hash(id); if (h > 0.62) return vec4(0.0); q += (vec2(hash(id + 3.0), hash(id + 7.0)) - 0.5) * 0.24; q *= vec2(3.2, 2.6) / (0.55 + 0.55 * h); float an = (hash(id + 11.0) - 0.5) * 0.9; q = mat2(vec2(cos(an), sin(an)), vec2(-sin(an), cos(an))) * q;
	float t = mad_t.x + h * 20.0; float o = clamp(op * 1.7 - h * 1.1, 0.0, 1.0) * (1.0 - smoothstep(0.90, 0.97, sin(t * 0.9)) ); if (o < 0.02) return vec4(0.0); float lid = (0.62 - q.x * q.x * 0.62) * o; float in_ = smoothstep(0.03, 0.0, abs(q.y) - lid); float rim = smoothstep(0.12, 0.05, abs(q.y) - lid) * step(abs(q.x), 1.05);
	vec2 lk = vec2(sin(t * 0.7), cos(t * 1.1) * 0.5) * 0.22; float r = length(q - lk); vec3 c = mix(vec3(0.93, 0.88, 0.80), vec3(0.75, 0.05, 0.05), smoothstep(0.35, 1.0, length(q)) * 0.7); c = mix(c, vec3(0.95, 0.06, 0.03), smoothstep(0.36, 0.33, r)); c = mix(c, vec3(0.02, 0.0, 0.0), smoothstep(0.17, 0.14, r)); c = mix(c, vec3(1.0), smoothstep(0.07, 0.05, length(q - lk - vec2(0.12, 0.12)))); c = mix(vec3(0.02, 0.0, 0.03), c, in_); return vec4(c, max(in_, rim * o));
}
float star(vec2 p) { float a = atan(p.x, p.y); float k = 6.2831 / 5.0; a = abs(mod(a + k * 0.5, k) - k * 0.5); vec2 q = length(p) * vec2(sin(a), cos(a)); vec2 v0 = vec2(0.0, 0.48), v1 = 0.20 * vec2(sin(k * 0.5), cos(k * 0.5)); vec2 e = v1 - v0; float s = (q.x - v0.x) * e.y - (q.y - v0.y) * e.x; return smoothstep(-0.004, 0.004, s); }
void fragment() {
	vec2 m = vec2(UV.x * wide, UV.y); vec2 uv = UV * scale; vec3 a = c1; float r = rough; vec3 e = vec3(0.0); float bp = bump; float n1 = texture(noise, wp.xz * 0.013).r, n2 = texture(noise, wp.xz * 0.11 + 0.3).r; float edge = abs(UV.x);
	if (style == 1) {   // земля: пятна двух цветов, у воды темнее и мокрее
		float k = smoothstep(0.38, 0.62, n1 * 0.6 + n2 * 0.4); a = mix(c1, c2, k) * (0.72 + 0.56 * n2); float cl = texture(noise, wp.xz * 0.45).r; a = mix(a, c3, smoothstep(0.60, 0.72, cl) * 0.35); a *= 0.55 + 0.9 * texture(tex, uv).g; float w = smoothstep(1.4, 0.1, wp.y - water); a *= 1.0 - 0.55 * w; r = mix(rough, 0.25, w);
	} else if (style == 2) {   // брусчатка с накатанной колеёй и мхом по краям
		uv = m * scale; vec3 t = texture(tex, uv).rgb; a = t * mix(c1, c2, smoothstep(0.35, 0.65, n2)); float rut = smoothstep(0.9, 0.1, abs(abs(m.x) - 1.9)); a *= 1.0 - 0.28 * rut; r = mix(rough, 0.38, rut); a = mix(a, c3 * (0.5 + n2), smoothstep(0.80, 1.0, edge + (n2 - 0.5) * 0.5) * 0.85);
		float pd = smoothstep(0.58, 0.70, texture(noise, wp.xz * 0.021 + 0.7).r * 0.7 + n2 * 0.35) * smoothstep(1.0, 0.85, edge); a *= 1.0 - 0.45 * pd; r = mix(r, 0.07, smoothstep(0.3, 0.8, pd)); e = sky_c * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0) * 0.55 * pd; bp *= 1.0 - pd;   // лужи: в них отражается небо
	} else if (style == 3) {   // клетчатая дорожка-скатерть с прошитым краем
		vec2 q = step(0.5, fract(m / 2.8)); float k = (q.x + q.y) * 0.5; a = mix(c2, c1, k) * (0.8 + 0.35 * texture(tex, m * 0.7).g); float s = step(0.5, fract(UV.y * 1.1)) * smoothstep(0.06, 0.04, abs(abs(m.x) - wide * 0.90)); a = mix(a, c3, s); a = mix(a, c1 * 0.8, smoothstep(0.93, 0.94, edge));
	} else if (style == 4) {   // крашеные доски со звёздами
		float pl = m.x / 0.9; float id = floor(pl); float gp = smoothstep(0.03, 0.06, abs(fract(pl) - 0.5) * -1.0 + 0.5); float wn = texture(noise, vec2(id * 0.37, UV.y * 0.02)).r; a = mix(c1, c2, step(0.5, fract(id * 0.5))) * (0.72 + 0.5 * wn) * (0.35 + 0.65 * gp); vec2 sp = vec2(m.x, mod(UV.y, 9.0) - 4.5); float st = star(sp / 2.4) * smoothstep(0.30, 0.5, wn + 0.1); a = mix(a, c3 * (0.7 + 0.3 * gp), st * 0.9); r = mix(rough, 0.35, wn);
		uv = vec2(m.x * 0.5, UV.y * 0.25);
	} else if (style == 5) {   // лунное стекло: переливы и звёздная пыль
		float h = UV.y * 0.012 + edge * 0.10; vec3 rb = 0.5 + 0.5 * cos(6.2831 * (h + vec3(0.0, 0.33, 0.67))); vec2 cell = fract(m / vec2(5.0, 7.0)) - 0.5; float ln = smoothstep(0.482, 0.5, max(abs(cell.x), abs(cell.y))); vec2 g = floor(m * 1.6); float sd = fract(sin(dot(g, vec2(12.9, 78.2))) * 43758.5); float tw = step(0.965, sd) * smoothstep(0.35, 0.0, length(fract(m * 1.6) - 0.5)) * (0.5 + 0.5 * sin(TIME * 3.0 + sd * 80.0));
		a = mix(c1, c2, n2) * 0.55; e = rb * (0.10 + 0.55 * ln) * glow + vec3(1.0, 0.95, 0.8) * tw * 1.4 + c3 * smoothstep(0.90, 1.0, edge) * 0.9; r = 0.12; bp = 0.0;
	} else if (style == 6) {   // косые полосы: бордюры и перила
		float k = smoothstep(0.47, 0.53, abs(fract((UV.y + UV.x * 1.4) * scale) - 0.5) * 2.0); a = mix(c1, c2, k) * (0.82 + 0.3 * n2); e = a * glow;
	} else if (style == 7) {   // плитка в шашку со швами
		vec2 t = UV * scale; vec2 f = abs(fract(t) - 0.5); float k = mod(floor(t.x) + floor(t.y), 2.0); float fw = clamp(max(fwidth(t.x), fwidth(t.y)) * 1.5, 0.0, 0.5); a = mix(c1, c2, k) * (0.9 + 0.16 * n2); float s = smoothstep(0.47 - fw, 0.49, max(f.x, f.y)); a = mix(a, c3, s * (1.0 - smoothstep(0.15, 0.4, fw))); r = mix(rough, 0.8, s);
	} else if (style == 8) {   // доски настила поперёк
		float q = UV.y / 0.55; float id = floor(q); float gp = smoothstep(0.0, 0.08, 0.5 - abs(fract(q) - 0.5)); float wn = fract(sin(id * 12.98) * 4375.5); uv = vec2(UV.y * 0.8 + id * 0.37, m.x * 0.35); a = texture(tex, uv).rgb * c1 * (0.75 + 0.5 * wn) * (0.25 + 0.75 * gp); a = mix(a, c3, smoothstep(0.86, 1.0, edge + (n2 - 0.5) * 0.4) * 0.6);
	} else if (style == 9) {   // обои, в которых открываются глаза; от безумия узор плывёт и краснеет
		float lv = mad_t.y; vec2 w = uv + lv * 0.06 * vec2(sin(UV.y * 2.0 + mad_t.x * 1.3), sin(UV.x * 1.7 - mad_t.x)); vec3 t = texture(tex, w).rgb; a = t * mix(c1, c2, n2); float gy = dot(t, vec3(0.4)); float st = smoothstep(0.46, 0.54, abs(fract((UV.x + UV.y * 0.8 * sin(mad_t.x * 0.4)) * 0.45) - 0.5) * 2.0); vec3 crz = mix(vec3(0.02, 0.01, 0.03), mix(vec3(0.86, 0.80, 0.74), vec3(0.75, 0.03, 0.05), step(0.5, fract(UV.x * 0.225))), st) * (0.6 + 0.8 * gy); float pt = smoothstep(0.62 - lv * 0.42, 0.70 - lv * 0.42, texture(noise, wp.xz * 0.02 + wp.y * 0.03).r) * smoothstep(0.05, 0.3, lv); a = mix(a, crz, pt);
		vec4 ey = eyes(UV, lv); a = mix(a, ey.rgb, ey.a); e = ey.rgb * ey.a * 0.55; r = mix(rough, 0.12, ey.a); bp = bump * (1.0 - ey.a);
	} else if (style == 10) {   // ковровая дорожка на паркете
		float k = abs(m.x) / (wide * 0.74); uv = m * 0.34; vec3 wd = texture(nrm, uv * 0.0).rgb * 0.0 + vec3(1.0); float pl = floor(m.x / 0.55); float bw = hash(vec2(pl, floor(UV.y / 3.0 + hash(vec2(pl, 2.0))))); wd = c3 * (0.55 + 0.55 * bw) * (0.35 + 0.65 * smoothstep(0.0, 0.06, 0.5 - abs(fract(m.x / 0.55) - 0.5))) * (0.85 + 0.3 * n2);
		vec3 cr = texture(tex, m * 0.36).rgb * 1.5 * c1; vec2 q = vec2(m.x, mod(UV.y, 6.0) - 3.0); float dm = abs(q.x) * 0.9 + abs(q.y); cr = mix(cr, c2 * (0.6 + 0.6 * n2), smoothstep(0.05, 0.0, abs(dm - 2.0) - 0.12) + smoothstep(0.05, 0.0, abs(dm - 0.9) - 0.08)); cr = mix(cr, c2 * 0.9, smoothstep(0.03, 0.0, abs(k - 0.93) - 0.022)); float lv = mad_t.y; float sw = smoothstep(0.45, 0.55, abs(fract(atan(m.x, 2.5 + 2.0 * sin(UV.y * 0.11)) * 1.6 + UV.y * 0.10 - mad_t.x * 0.5) - 0.5) * 2.0); cr = mix(cr, mix(vec3(0.03, 0.0, 0.02), vec3(0.80, 0.05, 0.06), sw), smoothstep(0.35, 0.8, lv + n2 * 0.3 - 0.15));
		float on = smoothstep(1.0, 0.985, k); a = mix(wd, cr, on); r = mix(0.35, 0.95, on); bp = bump * on;
	} else if (style == 11) {   // шахматный пол, закрученный спиралью
		vec2 t = vec2(m.x, UV.y) / 2.3; float tw = sin(UV.y * 0.05 + mad_t.x * 0.35) * 1.2 * (0.3 + mad_t.y); t.x += tw * (1.0 - edge * edge) ; vec2 f = abs(fract(t) - 0.5); float k = mod(floor(t.x) + floor(t.y), 2.0); a = mix(c1, c2, k) * (0.85 + 0.3 * n2); float fw = clamp(fwidth(t.y) * 1.5, 0.0, 0.5); a = mix(a, c3, smoothstep(0.47 - fw, 0.49, max(f.x, f.y)) * (1.0 - smoothstep(0.15, 0.4, fw))); r = mix(rough, 0.5, n2); uv = m * 0.4;
	} else if (style == 12) {   // стена-гипноз: чёрно-белые косые полосы, красная каждая пятая
		float lv = mad_t.y; float k = (UV.x + UV.y * 1.1 + sin(UV.y * 0.9 + mad_t.x) * 0.5 * lv) / 1.9 - mad_t.x * 0.22 * lv; float fw = clamp(fwidth(k) * 1.2, 0.02, 0.5); float b = smoothstep(0.25 - fw * 0.5, 0.25 + fw * 0.5, abs(fract(k) - 0.5)); vec3 dk = mod(floor(k + 0.5), 5.0) < 0.5 ? c3 : c1; a = mix(c2, dk, b) * (0.8 + 0.35 * n2); vec4 ey = eyes(UV + 40.0, lv * 0.9 + 0.12); a = mix(a, ey.rgb, ey.a); e = ey.rgb * ey.a * 0.5; r = mix(rough, 0.12, ey.a); bp = bump * (1.0 - ey.a);
	} else a = texture(tex, uv).rgb * mix(c1, c2, n2);
	if (bp > 0.0) { vec3 p1 = dFdx(VERTEX), p2 = dFdy(VERTEX); vec2 u1 = dFdx(uv), u2 = dFdy(uv); vec3 q1 = cross(p2, NORMAL), q2 = cross(NORMAL, p1); vec3 T = q1 * u1.x + q2 * u2.x, B = q1 * u1.y + q2 * u2.y; float iv = inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-20)); vec3 tn = texture(nrm, uv).xyz * 2.0 - 1.0; tn.xy *= bp; tn.z = sqrt(max(0.0, 1.0 - dot(tn.xy, tn.xy))); NORMAL = normalize(mat3(T * iv, -B * iv, NORMAL) * tn); }
	ALBEDO = a; ROUGHNESS = r; EMISSION = e; SPECULAR = 0.45;
}
