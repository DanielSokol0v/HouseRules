shader_type spatial;
// трава и цветы: гнутся волнами ветра, расступаются у ног, корень темнее
render_mode cull_disabled, specular_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap; uniform float gust = 1.0; uniform vec3 feet[12]; uniform float far = 40.0; varying float hh; varying vec3 tone;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; hh = UV.y; tone = COLOR.a > 0.5 ? COLOR.rgb : INSTANCE_CUSTOM.rgb; vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float g = texture(noise, o.xz * 0.018 - TIME * vec2(0.05, 0.03) * gust).r; vec2 v = vec2(0.8, 0.5) * (g * 1.5 - 0.45) * 0.42 * gust + vec2(sin(TIME * 3.1 + o.x * 3.0), cos(TIME * 2.7 + o.z * 3.0)) * 0.025;
	for (int i = 0; i < 12; i++) { vec2 q = o.xz - feet[i].xz; float l = length(q); if (l < 0.75 && abs(o.y - feet[i].y) < 1.0) v += q / max(l, 0.05) * (0.75 - l) * 0.9; }
	float k = hh * hh; w.xz += v * k; w.y -= dot(v, v) * k * 0.7; float dd = distance(o, INV_VIEW_MATRIX[3].xyz); float z = smoothstep(far, far * 0.72, dd); w.y = mix(o.y - 0.05, w.y, z); POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0); VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz; NORMAL = normalize(vec3(0.0, 1.0, 0.0) * mat3(MODEL_MATRIX));
}
void fragment() { NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz); ALBEDO = tone * mix(0.42, 1.18, hh); ROUGHNESS = 0.9; BACKLIGHT = tone * 0.35 * hh; }
