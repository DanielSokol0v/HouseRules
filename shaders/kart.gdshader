shader_type spatial;
// машины гонок: краска под лаком с отражением ночного неба, запечённые тени в стыках, всё висячее качается от перегрузок
render_mode specular_schlick_ggx, cull_disabled;
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D nrm : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D orm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grime : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(1.0); uniform float rough = 0.6; uniform float metal = 0.0; uniform float bump = 1.0; uniform float age = 0.3; uniform float coat = 0.0; uniform float emit = 0.0; uniform float blink = 0.0; uniform float soul = 0.0; uniform float melon = 0.0; uniform float wind = 0.0;
uniform vec3 sky_a : source_color = vec3(0.42, 0.45, 0.85); uniform vec3 sky_b : source_color = vec3(0.16, 0.12, 0.30); uniform vec3 moon = vec3(0.35, 0.62, -0.7);
#include "res://shaders/warp.gdshaderinc"
instance uniform vec3 pull : instance_index(0) = vec3(0.0);   // куда тянет висячее, в осях машины
instance uniform float warped : instance_index(1) = 0.0;   // 1 у вещей на трассе
varying float ao; varying vec3 lp;
void vertex() {
	float w = CUSTOM0.r, ph = CUSTOM0.g * 40.0 + wind * dot(MODEL_MATRIX[3].xz, vec2(0.37, 0.53)); ao = CUSTOM1.r; lp = VERTEX;
	vec3 fl = vec3(sin(TIME * 2.3 + ph), 0.4 * sin(TIME * 3.1 + ph * 1.7), sin(TIME * 1.9 + ph * 0.6)) * 0.10 + vec3(0.0, 0.0, 0.05) * length(pull) * sin(TIME * 19.0 + ph + VERTEX.y * 9.0 + VERTEX.x * 7.0);
	VERTEX += (pull * (0.85 + 0.3 * fract(ph)) + fl) * w;
	if (warped * mad_c.w > 0.5) { vec3 w0 = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vec4 w1 = warp(w0); mat3 mm = mat3(MODEL_MATRIX); float s2 = max(dot(mm[1], mm[1]), 1e-6); VERTEX += transpose(mm) * (w1.xyz - w0) / s2; vec3 nw = normalize(mm * NORMAL); NORMAL = normalize(transpose(mm) * warp_n(nw, w1.w)); }
}
vec3 around(vec3 d) {   // что отражается в лаке: небо, горизонт, луна, огни вдоль дороги
	float n = texture(grime, d.xz / (abs(d.y) + 0.35) * 0.22).r; vec3 c = mix(sky_b, sky_a, smoothstep(-0.05, 0.9, d.y)) * (0.55 + 0.9 * smoothstep(0.35, 0.7, n)); c = mix(sky_b * 0.18, c, smoothstep(-0.12, 0.10, d.y));
	c += vec3(1.0, 0.72, 0.42) * exp(-pow((d.y - 0.07) * 13.0, 2.0)) * (0.35 + 0.65 * smoothstep(0.45, 0.6, texture(grime, vec2(atan(d.z, d.x) * 0.6, 0.3)).r)); return c + vec3(1.3, 1.2, 1.0) * smoothstep(0.93, 0.97, dot(d, normalize(moon))); }
void fragment() {
	float sh = FRONT_FACING ? ao : max(ao, 0.7);   // изнанка листа или борта запечена чёрной
	vec3 n0 = NORMAL; vec3 m = texture(orm, UV).rgb; vec3 a = texture(tex, UV).rgb * tint;
	if (melon > 1.5) { float q = length(lp.xz / vec2(0.605, 1.035)) + (texture(grime, lp.xz * 1.7).r - 0.5) * 0.05; float up = smoothstep(0.62, 0.68, lp.y); vec3 w = mix(vec3(0.85, 0.035, 0.05), vec3(0.95, 0.22, 0.20), smoothstep(0.80, 0.87, q)); w = mix(w, vec3(0.80, 0.90, 0.62), smoothstep(0.87, 0.93, q)); a = mix(vec3(0.62, 0.02, 0.035), w, up) * (0.86 + 0.28 * texture(grime, lp.xz * 6.0 + lp.y).r); }
	else if (melon > 0.0) { float ph = atan(lp.x / 0.62, (lp.y - 0.62) / 0.44) * 1.7507; float j = texture(grime, vec2(lp.z * 0.9, ph * 0.12)).r - 0.5, j2 = texture(grime, vec2(lp.z * 3.1, ph * 0.5 + 0.3)).r - 0.5; float st = abs(fract(ph + 0.25 + j * 0.55 + j2 * 0.35) - 0.5); a = mix(vec3(0.030, 0.13, 0.045), vec3(0.24, 0.50, 0.11) * (0.85 + j2), smoothstep(0.20, 0.27, st)); }
	vec3 p1 = dFdx(VERTEX), p2 = dFdy(VERTEX); vec2 u1 = dFdx(UV), u2 = dFdy(UV); vec3 q1 = cross(p2, n0), q2 = cross(n0, p1); vec3 T = q1 * u1.x + q2 * u2.x, B = q1 * u1.y + q2 * u2.y; float iv = inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-20));
	vec3 tn = texture(nrm, UV).xyz * 2.0 - 1.0; tn.xy *= bump; tn.z = sqrt(max(0.0, 1.0 - dot(tn.xy, tn.xy))); float far = smoothstep(14.0, 55.0, -VERTEX.z); tn.xy *= 1.0 - 0.85 * far; vec3 n = normalize(mat3(T * iv, -B * iv, n0) * tn); NORMAL = n;   // вдали рельеф и блеск гаснут, иначе искрят
	float g1 = texture(grime, lp.zy * 0.7 + lp.x * 0.3).r; float dirt = age * smoothstep(0.50, 0.30, g1 + 0.35 * smoothstep(0.15, 0.75, lp.y)); a *= mix(vec3(1.0), vec3(0.62, 0.52, 0.48), dirt * 0.7);
	float r = clamp(rough + (0.5 - m.g) * 0.45 * (1.0 - rough * 0.6) + dirt * 0.25, 0.05, 1.0); r = mix(r, max(r, 0.55), far); float k = mix(0.42, 1.0, sh); a *= mix(vec3(k), vec3(1.0), a * (1.0 - k) * 0.8);
	ALBEDO = a; ROUGHNESS = r; METALLIC = metal; AO = m.r * sh; AO_LIGHT_AFFECT = 0.5; SPECULAR = 0.5;
	EMISSION = vec3(0.0); if (coat + metal > 0.0) {
	vec3 vn = mix(n, n0, coat * 0.75); vec3 d = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, vn), 0.0)).xyz; float f = 0.05 + 0.95 * pow(1.0 - clamp(dot(vn, VIEW), 0.0, 1.0), 5.0); vec3 e = around(d) * sh * (1.0 - 0.6 * far);
	EMISSION = e * (f * coat * (1.0 - dirt * 0.7) * 0.9 + metal * a * (1.0 - r * 0.8) * 0.9); if (coat > 0.0) { CLEARCOAT = coat; CLEARCOAT_ROUGHNESS = 0.10; } }
	float bl = blink > 0.0 ? smoothstep(-0.2, 0.5, sin(TIME * 9.0 + step(0.0, lp.x) * 3.1416)) * 1.6 + 0.12 : 1.0; EMISSION += tint * emit * bl;
	if (soul > 0.0) { float s = texture(grime, lp.zy * 0.55 + vec2(TIME * 0.05, -TIME * 0.12)).r; float rim = pow(1.0 - clamp(dot(n0, VIEW), 0.0, 1.0), 2.2); EMISSION += tint * soul * (0.12 + 0.9 * smoothstep(0.42, 0.72, s) * sh + 1.5 * rim); }
}
