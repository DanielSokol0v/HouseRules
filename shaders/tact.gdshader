shader_type spatial;
// карты «ТАКТИКИ»: небо, лампы и отсветы просчитаны в вершинах (CUSTOM1), прямое солнце и вспышки живые, CUSTOM0: качание ткани
render_mode specular_schlick_ggx, ambient_light_disabled, cull_back;
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D nrm : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D orm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grime : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(1.0); uniform float rough = 0.6; uniform float metal = 0.0; uniform float bump = 1.0; uniform float age = 0.3; uniform float emit = 0.0; uniform float wind = 1.0;
uniform vec3 dust : source_color = vec3(0.6, 0.5, 0.35); uniform float dusty = 0.0;   // пыль у подножий и на верхних гранях
uniform vec3 sky_a : source_color = vec3(0.42, 0.45, 0.85); uniform vec3 sky_b : source_color = vec3(0.16, 0.12, 0.30);
global uniform float power; global uniform float flash;   // свет погас, молния
varying vec3 li; varying vec3 wp; varying vec3 wn;
void vertex() {
	float w = CUSTOM0.r, ph = CUSTOM0.g; li = CUSTOM1.rgb; wn = NORMAL;
	if (w > 0.0) { float t = TIME * wind; VERTEX += vec3(sin(t * 1.7 + ph + VERTEX.y * 1.3), 0.25 * sin(t * 2.3 + ph * 1.7), cos(t * 1.4 + ph * 0.7 + VERTEX.y)) * w * (0.7 + 0.5 * sin(t * 0.31 + ph)); }
	wp = VERTEX;
}
void fragment() {
	vec3 n0 = NORMAL; vec3 m = texture(orm, UV).rgb; vec3 a = texture(tex, UV).rgb * tint;
	vec3 p1 = dFdx(VERTEX), p2 = dFdy(VERTEX); vec2 u1 = dFdx(UV), u2 = dFdy(UV); vec3 q1 = cross(p2, n0), q2 = cross(n0, p1); vec3 T = q1 * u1.x + q2 * u2.x, B = q1 * u1.y + q2 * u2.y; float iv = inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-20));
	float far = smoothstep(12.0, 45.0, -VERTEX.z); vec3 tn = texture(nrm, UV).xyz * 2.0 - 1.0; tn.xy *= bump * (1.0 - 0.7 * far); tn.z = sqrt(max(0.0, 1.0 - dot(tn.xy, tn.xy))); vec3 n = normalize(mat3(T * iv, -B * iv, n0) * tn); NORMAL = n;
	vec2 gu = abs(wn.y) > 0.6 ? wp.xz : vec2(wp.x + wp.z, wp.y); float g1 = texture(grime, gu * 0.06).r, g2 = texture(grime, gu * vec2(0.37, 0.15) + 0.37).r; float gr = smoothstep(0.28, 0.68, g1 * 0.6 + g2 * 0.4);
	a *= mix(1.0, mix(0.70, 1.08, gr), age); float r = clamp(rough + (0.5 - m.g) * 0.5 * (1.0 - rough * 0.5), 0.06, 1.0);
	float up = smoothstep(0.55, 0.95, wn.y); float du = dusty * clamp(up * smoothstep(0.45, 0.75, g1 + m.b * -0.25 + 0.15) + (1.0 - up) * smoothstep(0.7, 0.0, wp.y + g2 * 0.7 - 0.2) * step(-1.2, wp.y) * 0.8, 0.0, 1.0); a = mix(a, dust * (0.8 + 0.4 * g2), du * 0.75); r = mix(r, 0.95, du);
	ALBEDO = a; ROUGHNESS = r; METALLIC = metal * (1.0 - du); SPECULAR = 0.4;
	vec3 L = normalize((VIEW_MATRIX * vec4(0.25, 0.9, 0.2, 0.0)).xyz); float rel = clamp(1.0 + dot(n - n0, L) * 0.9, 0.35, 1.7); float ao = mix(1.0, m.r, 0.8);
	vec3 d = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz; vec3 e = mix(sky_b, sky_a, smoothstep(-0.05, 0.8, d.y)) * (0.35 + 0.65 * smoothstep(-0.25, 0.1, d.y)); float l = dot(li, vec3(0.3, 0.59, 0.11)) * (0.1 + 0.9 * power); float f = 0.04 + 0.96 * pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 5.0); float g = 1.0 - r; g *= g;
	vec3 sp = e * (l / (l + 0.25)) * 1.3 * mix(vec3(f * g), a * (0.35 + 0.65 * g), METALLIC);
	EMISSION = a * (1.0 - METALLIC * 0.75) * (li * mix(vec3(0.16, 0.045, 0.05), vec3(1.0), power) + vec3(0.30, 0.38, 0.60) * flash * max(0.0, 0.35 + 0.65 * wn.y) * (1.0 - 0.75 * smoothstep(0.05, 0.6, l))) * rel * ao + sp * ao + tint * emit * (0.05 + 0.95 * power);
}
