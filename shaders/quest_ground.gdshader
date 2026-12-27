shader_type spatial;
// земля настольной плитки: ворсистый войлок своего цвета, тропы другого, лужи и наледь. Цвет вершин: тропа, пятно второго цвета, мокрое
render_mode specular_schlick_ggx;
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D nrm : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D road : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D road_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 ca : source_color; uniform vec3 cb : source_color; uniform vec3 cp : source_color; uniform vec3 cw : source_color; uniform float size = 3.0; uniform float gloss = 0.0; uniform vec3 sky : source_color = vec3(0.45, 0.42, 0.55);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float grain(sampler2D t, vec2 u) { float a = dot(texture(t, u).rgb, vec3(0.33)), m = dot(textureLod(t, u, 9.0).rgb, vec3(0.33)); return clamp(a / max(m, 0.004), 0.25, 2.2); }
void fragment() {
	vec2 p = wp.xz; float n1 = texture(noise, p * 0.041).r, n2 = texture(noise, p * 0.19 + 0.3).r, n3 = texture(noise, p * 0.8).r;
	float way = smoothstep(0.40, 0.60, COLOR.r + (n2 - 0.5) * 0.5 + (n3 - 0.5) * 0.15); float two = smoothstep(0.35, 0.65, COLOR.g + (n1 - 0.5) * 1.3 + (n2 - 0.5) * 0.4); float wet = smoothstep(0.42, 0.56, COLOR.b + (n2 - 0.5) * 0.35);
	float g = mix(grain(tex, p / size), grain(tex, p / (size * 3.1) + 0.37), 0.3), r = grain(road, p / 2.4); vec3 a = mix(ca, cb, two) * mix(1.0, g, 0.75) * (0.86 + 0.28 * n3); vec3 d = cp * mix(1.0, r, 0.7) * (0.80 + 0.35 * n2);
	a = mix(a, d, way); a = mix(a, cw * (0.8 + 0.3 * n2), wet);
	vec3 na = texture(nrm, p / size).xyz * 2.0 - 1.0, nb = texture(road_n, p / 2.4).xyz * 2.0 - 1.0; vec2 t = mix(na.xy, nb.xy * 1.2, way) * (1.0 - wet * 0.92); vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); wn = normalize(wn + vec3(t.x, 0.0, -t.y) * 0.7); NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	ALBEDO = a; ROUGHNESS = mix(mix(0.95 - gloss, 0.86, way), 0.08, wet); SPECULAR = 0.45; float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0); EMISSION = sky * (0.04 + 0.6 * f) * wet; AO = 1.0;
}
