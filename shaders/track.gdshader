shader_type spatial;
// полотно, обочины, земля и ограда гоночных трасс: один шейдер, вид задаёт style
render_mode specular_schlick_ggx;
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D nrm : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform int style = 0; uniform vec3 c1 : source_color = vec3(1.0); uniform vec3 c2 : source_color = vec3(1.0); uniform vec3 c3 : source_color = vec3(1.0); uniform float scale = 1.0; uniform float rough = 0.7; uniform float bump = 1.0; uniform float glow = 0.0; uniform float wide = 7.0; uniform float water = -99.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float star(vec2 p) { float a = atan(p.x, p.y); float k = 6.2831 / 5.0; a = abs(mod(a + k * 0.5, k) - k * 0.5); vec2 q = length(p) * vec2(sin(a), cos(a)); vec2 v0 = vec2(0.0, 0.48), v1 = 0.20 * vec2(sin(k * 0.5), cos(k * 0.5)); vec2 e = v1 - v0; float s = (q.x - v0.x) * e.y - (q.y - v0.y) * e.x; return smoothstep(-0.004, 0.004, s); }
void fragment() {
	vec2 m = vec2(UV.x * wide, UV.y); vec2 uv = UV * scale; vec3 a = c1; float r = rough; vec3 e = vec3(0.0); float bp = bump; float n1 = texture(noise, wp.xz * 0.013).r, n2 = texture(noise, wp.xz * 0.11 + 0.3).r; float edge = abs(UV.x);
	if (style == 1) {   // земля: пятна двух цветов, у воды темнее и мокрее
		float k = smoothstep(0.38, 0.62, n1 * 0.6 + n2 * 0.4); a = mix(c1, c2, k) * (0.72 + 0.56 * n2); float cl = texture(noise, wp.xz * 0.45).r; a = mix(a, c3, smoothstep(0.60, 0.72, cl) * 0.35); a *= 0.55 + 0.9 * texture(tex, uv).g; float w = smoothstep(1.4, 0.1, wp.y - water); a *= 1.0 - 0.55 * w; r = mix(rough, 0.25, w);
	} else if (style == 2) {   // брусчатка с накатанной колеёй и мхом по краям
		uv = m * scale; vec3 t = texture(tex, uv).rgb; a = t * mix(c1, c2, smoothstep(0.35, 0.65, n2)); float rut = smoothstep(0.9, 0.1, abs(abs(m.x) - 1.9)); a *= 1.0 - 0.28 * rut; r = mix(rough, 0.38, rut); a = mix(a, c3 * (0.5 + n2), smoothstep(0.80, 1.0, edge + (n2 - 0.5) * 0.5) * 0.85);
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
	} else a = texture(tex, uv).rgb * mix(c1, c2, n2);
	if (bp > 0.0) { vec3 p1 = dFdx(VERTEX), p2 = dFdy(VERTEX); vec2 u1 = dFdx(uv), u2 = dFdy(uv); vec3 q1 = cross(p2, NORMAL), q2 = cross(NORMAL, p1); vec3 T = q1 * u1.x + q2 * u2.x, B = q1 * u1.y + q2 * u2.y; float iv = inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-20)); vec3 tn = texture(nrm, uv).xyz * 2.0 - 1.0; tn.xy *= bp; tn.z = sqrt(max(0.0, 1.0 - dot(tn.xy, tn.xy))); NORMAL = normalize(mat3(T * iv, -B * iv, NORMAL) * tn); }
	ALBEDO = a; ROUGHNESS = r; EMISSION = e; SPECULAR = 0.45;
}
