shader_type spatial;
// настил ускорителей и трамплинов: доски или рифлёный металл, поверх светящиеся стрелки. UV в метрах: x от середины, y по ходу. Стрелки смотрят и бегут туда, куда растёт y
render_mode specular_schlick_ggx, cull_disabled;
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D nrm : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 color : source_color = vec3(0.3, 1.0, 0.55); uniform vec3 base : source_color = vec3(0.5); uniform float half_w = 1.9; uniform float len = 6.0; uniform float step_m = 1.5; uniform float speed = 2.4; uniform float metal = 0.0; uniform float power = 2.2;
#include "res://shaders/warp.gdshaderinc"
void vertex() { if (mad_c.w > 0.5) { vec3 w0 = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vec4 w1 = warp(w0); mat3 mm = mat3(MODEL_MATRIX); float s2 = max(dot(mm[1], mm[1]), 1e-6); VERTEX += transpose(mm) * (w1.xyz - w0) / s2; vec3 nw = normalize(mm * NORMAL); NORMAL = normalize(transpose(mm) * warp_n(nw, w1.w)); } }
void fragment() {
	vec2 m = UV; float side = UV2.x; vec3 e = vec3(0.0); vec3 a; float r = 0.55; float me = metal; vec2 uv = m * 0.55; float gap = 1.0;
	if (metal < 0.5) { float q = m.y / 0.42; float id = floor(q); gap = smoothstep(0.0, 0.09, 0.5 - abs(fract(q) - 0.5)); uv = vec2(m.x * 0.45 + fract(sin(id * 12.98) * 437.5), m.y * 0.9); a = texture(tex, uv).rgb * base * (0.75 + 0.5 * fract(sin(id * 78.2) * 43.7)) * (0.22 + 0.78 * gap); r = 0.62; }
	else { vec2 d = m * 4.2; vec2 c = floor(d); vec2 f = fract(d) - 0.5; float tw = mod(c.x + c.y, 2.0) < 0.5 ? 1.0 : -1.0; vec2 k = mat2(vec2(0.707, 0.707 * tw), vec2(-0.707 * tw, 0.707)) * f; gap = smoothstep(0.03, 0.0, length(max(abs(k) - vec2(0.27, 0.05), 0.0)) - 0.04); a = texture(tex, uv).rgb * base * (0.7 + 0.5 * gap); r = mix(0.5, 0.25, gap); }
	if (side < 0.5) {
		float x = abs(m.x); float v = (m.y + x * 0.62) / step_m - TIME * speed / step_m; float fw = clamp(fwidth(m.y / step_m) + fwidth(x * 0.62 / step_m), 0.004, 0.4); v = fract(v); float k = smoothstep(0.0, fw, v) * smoothstep(0.42 + fw, 0.42, v) * smoothstep(half_w * 0.80, half_w * 0.76, x); k = mix(k, 0.42 * step(x, half_w * 0.78), smoothstep(0.15, 0.4, fw));
		float hot = 0.55 + 0.45 * smoothstep(0.42, 0.0, v); float run = 0.7 + 0.5 * smoothstep(0.3, 1.0, m.y / len); float line = smoothstep(half_w * 0.86 - 0.02, half_w * 0.86, x) * smoothstep(half_w * 0.92 + 0.02, half_w * 0.92, x);
		float wear = 0.75 + 0.25 * smoothstep(0.35, 0.6, texture(noise, m * 0.35).r); e = color * (k * hot * run * wear + line * 0.9) * power; a = mix(a, vec3(0.02), k * 0.8); r = mix(r, 0.3, k);
	} else {   // боковина: косые полосы и ряд лампочек
		float st = step(0.5, fract((m.x + m.y) * 1.1)); a = mix(vec3(0.045, 0.03, 0.05), color * 0.55, st) * (0.8 + 0.3 * texture(noise, m * 0.4).r); r = 0.45; me = 0.0; vec2 b = vec2(fract(m.x / 0.45) - 0.5, (UV2.y - 0.10) / 0.45); float l = length(b); e = mix(color, vec3(1.0), 0.45) * smoothstep(0.16, 0.10, l) * (0.7 + 1.5 * step(0.5, fract(floor(m.x / 0.45) * 0.3334 - TIME * 1.6))) * 1.6; a = mix(a, vec3(1.0), smoothstep(0.2, 0.16, l));
	}
	vec3 p1 = dFdx(VERTEX), p2 = dFdy(VERTEX); vec2 u1 = dFdx(uv), u2 = dFdy(uv); vec3 q1 = cross(p2, NORMAL), q2 = cross(NORMAL, p1); vec3 T = q1 * u1.x + q2 * u2.x, B = q1 * u1.y + q2 * u2.y; float iv = inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-20)); vec3 tn = texture(nrm, uv).xyz * 2.0 - 1.0; tn.z = sqrt(max(0.0, 1.0 - dot(tn.xy, tn.xy))); if (side < 0.5) NORMAL = normalize(mat3(T * iv, -B * iv, NORMAL) * tn);
	ALBEDO = a; ROUGHNESS = r; METALLIC = me * 0.8; EMISSION = e; SPECULAR = 0.5;
}
