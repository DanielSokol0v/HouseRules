shader_type spatial;
// земля лагеря: трава, хвоя под деревьями, утоптанные тропы с лужами, мокрый песок у воды. Цвет вершин: тропа, хвоя, берег
render_mode specular_schlick_ggx;
uniform sampler2D grass : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D grass_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D dirt : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D dirt_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 sky : source_color = vec3(0.20, 0.24, 0.42);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz; float n1 = texture(noise, p * 0.045).r, n2 = texture(noise, p * 0.21 + 0.3).r, n3 = texture(noise, p * 0.9).r;
	float way = smoothstep(0.38, 0.62, COLOR.r + (n2 - 0.5) * 0.55 + (n3 - 0.5) * 0.15); float shore = smoothstep(0.35, 0.65, COLOR.b + (n2 - 0.5) * 0.4); float needle = smoothstep(0.35, 0.75, COLOR.g + (n1 - 0.5) * 0.9 + (n2 - 0.5) * 0.3) * (1.0 - way);
	vec3 g = texture(grass, p / 3.1).rgb; vec3 g2 = texture(grass, p / 9.7 + 0.37).rgb; g = mix(g, g2, 0.35); float lum = dot(g, vec3(0.33)); vec3 a = g * mix(vec3(0.72, 1.02, 0.62), vec3(1.18, 1.22, 0.74), smoothstep(0.35, 0.7, n1)) * 1.25;
	a = mix(a, vec3(lum) * vec3(1.35, 0.92, 0.60) * 1.15, needle * 0.8); vec3 d = texture(dirt, p / 2.6).rgb; float dl = dot(d, vec3(0.33)); vec3 path = vec3(dl) * vec3(0.98, 0.72, 0.52) * (0.62 + 0.5 * n2); a = mix(a, path, way); a = mix(a, vec3(dl) * vec3(0.95, 0.86, 0.72) * (0.65 + 0.4 * n2), shore);
	float pud = smoothstep(0.62, 0.70, texture(noise, p * 0.11 + 0.71).r) * way * (1.0 - shore); float wet = max(pud, shore * 0.6);
	vec3 na = texture(grass_n, p / 3.1).xyz * 2.0 - 1.0, nb = texture(dirt_n, p / 2.6).xyz * 2.0 - 1.0; vec2 t = mix(na.xy * 1.2, nb.xy * 1.4, max(way, shore)) * (1.0 - pud * 0.95); vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); wn = normalize(wn + vec3(t.x, 0.0, -t.y) * 0.8); NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	ALBEDO = a * (1.0 - wet * 0.55); ROUGHNESS = mix(mix(0.95, 0.80, way), 0.10, wet); SPECULAR = 0.5; float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0); EMISSION = sky * (0.05 + 0.75 * f) * pud;
}
