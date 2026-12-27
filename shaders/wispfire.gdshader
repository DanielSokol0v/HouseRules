shader_type spatial;
// блуждающий огонёк: синее пламя языками, белое ядро, ореол и искры. Квадрат всегда лицом к камере, стоит вертикально
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap; uniform vec3 deep : source_color = vec3(0.02, 0.10, 0.95); uniform vec3 mid : source_color = vec3(0.10, 0.50, 1.0); uniform vec3 core : source_color = vec3(0.80, 0.96, 1.0); uniform float gain = 2.4;
#include "res://shaders/warp.gdshaderinc"
instance uniform float warped : instance_index(1) = 0.0; varying float ph;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; float s = length(MODEL_MATRIX[1].xyz); ph = fract(o.x * 0.137 + o.z * 0.291) * 17.0; vec3 to = CAMERA_POSITION_WORLD - o; to.y = 0.0; to = normalize(to + vec3(1e-4)); vec3 r = normalize(cross(vec3(0.0, 1.0, 0.0), to)); vec3 up = normalize(vec3(0.0, 1.0, 0.0) + to * 0.12); vec3 p = o + (r * VERTEX.x + up * VERTEX.y) * s;
	if (warped + mad_c.w > 0.5) p = warp(p).xyz; POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}
void fragment() {
	float y = 1.0 - UV.y; float t = TIME + ph; vec2 u = vec2(UV.x - 0.5, y); float n = texture(noise, vec2(u.x * 0.9 + ph, y * 0.55 - t * 0.75)).r, n2 = texture(noise, vec2(u.x * 2.1 - ph, y * 1.3 - t * 1.35)).r;
	u.x += (sin(t * 5.0 + y * 7.0) * 0.045 + (n - 0.5) * 0.42) * y * y * 1.6 + (n2 - 0.5) * 0.10 * y; float b = clamp((y - 0.10) / 0.86, 0.0, 1.0);
	float w = 0.235 * pow(sin(3.1416 * pow(b, 0.52)), 0.85) * (1.0 - 0.35 * b) + 1e-3; float d = abs(u.x) / w; float fire = (1.0 - smoothstep(0.55, 1.05, d + (n2 - 0.4) * 0.55 * b)) * step(0.10, y) * (1.0 - smoothstep(0.72, 1.0, b + (n - 0.5) * 0.5)); 
	vec2 cp = vec2(u.x, (y - 0.30) * 0.75); float cr = 1.0 - smoothstep(0.02, 0.14, length(cp) + (n2 - 0.5) * 0.04); vec3 c = mix(deep, mid, smoothstep(1.0, 0.45, d) * (1.0 - 0.45 * b)); c = mix(c, core, cr);
	float halo = pow(max(0.0, 1.0 - length((UV - vec2(0.5, 0.64)) * vec2(2.0, 1.7))), 2.2) * 0.55; float sp = 0.0; for (int i = 0; i < 4; i++) { float q = fract(t * 0.55 + float(i) * 0.27); vec2 s = vec2(0.5 + sin(float(i) * 2.4 + floor(t * 0.55 + float(i) * 0.27) * 1.9) * 0.22 + sin(t * 3.0 + float(i)) * 0.03, 0.35 + q * 0.6); sp += smoothstep(0.018, 0.004, length(vec2(UV.x, y) - s)) * (1.0 - q); }
	ALBEDO = (c * fire * (0.8 + 1.0 * cr) + mid * sp * 1.6 + deep * halo) * gain; ALPHA = clamp(fire * 0.55, 0.0, 1.0);
}
