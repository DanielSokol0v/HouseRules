shader_type spatial;
// лава: тёмная корка плитами ползёт, в трещинах жар
render_mode specular_schlick_ggx;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
vec2 h2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5); }
void fragment() {
	vec2 p = wp.xz * 0.62 + TIME * vec2(0.020, 0.012); vec2 w = vec2(texture(noise, p * 0.10 + TIME * 0.006).r, texture(noise, p * 0.10 + 0.37 - TIME * 0.005).r) - 0.5; p += w * 1.7;
	vec2 c = floor(p); vec2 f = fract(p); float a = 8.0; float b = 8.0; vec2 id = c;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 g = vec2(float(x), float(y)); vec2 o = h2(c + g); vec2 r = g + 0.5 + 0.38 * sin(TIME * 0.10 + 6.28 * o) - f; float d = dot(r, r); if (d < a) { b = a; a = d; id = c + g; } else if (d < b) { b = d; } }
	float e = sqrt(b) - sqrt(a); float n = texture(noise, wp.xz * 0.22).r; float crack = 1.0 - smoothstep(0.02, 0.20 + 0.16 * n, e); float pulse = 0.5 + 0.5 * sin(TIME * 0.6 + h2(id).x * 6.28);
	float heat = clamp(crack + 0.30 * smoothstep(0.50, 0.75, n) * pulse, 0.0, 1.0); vec3 hot = mix(vec3(0.75, 0.05, 0.0), vec3(1.0, 0.50, 0.08), heat * heat);
	ALBEDO = mix(vec3(0.045, 0.030, 0.032) * (0.6 + n), vec3(0.02), crack); ROUGHNESS = mix(0.62, 0.9, crack); SPECULAR = 0.35; EMISSION = hot * heat * (1.5 + 0.9 * heat) + vec3(0.10, 0.010, 0.0) * pulse * 0.5;
}
