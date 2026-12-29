shader_type spatial;
// язык пламени на лепной капле: белое ядро, цветное тело, край тает; колышется всё сильнее кверху
render_mode unshaded, blend_premul_alpha, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 core : source_color = vec3(1.0, 0.93, 0.65); uniform vec3 body : source_color = vec3(1.0, 0.48, 0.08); uniform vec3 rim : source_color = vec3(0.85, 0.10, 0.02); uniform float gain = 2.6; uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
#include "res://shaders/warp.gdshaderinc"
instance uniform float warped : instance_index(1) = 0.0; varying float h; varying vec3 w0;
void vertex() {
	float k = clamp(CUSTOM0.r, 0.0, 0.11), ph = MODEL_MATRIX[3].x * 1.7 + MODEL_MATRIX[3].z; h = k * 10.0; VERTEX.x += (sin(TIME * 9.0 + ph) + 0.6 * sin(TIME * 17.0 + ph * 2.0)) * 0.16 * k * k * 10.0; VERTEX.z += sin(TIME * 11.0 + ph * 1.3) * 0.13 * k * k * 10.0; VERTEX.y += (0.5 + 0.5 * sin(TIME * 13.0 + ph)) * k * 0.25;
	w0 = VERTEX; if (warped * mad_c.w > 0.5) { vec3 a = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vec4 q = warp(a); mat3 mm = mat3(MODEL_MATRIX); VERTEX += transpose(mm) * (q.xyz - a) / max(dot(mm[1], mm[1]), 1e-6); }
}
void fragment() {
	float nv = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0); float n = texture(noise, vec2(w0.x * 2.0 + w0.z * 2.0, w0.y * 1.5 - TIME * 1.1)).r; float f = nv + (n - 0.5) * 0.55; vec3 c = mix(rim, body, smoothstep(0.10, 0.50, f)); c = mix(c, core, smoothstep(0.55, 0.95, f)); float a = smoothstep(0.05, 0.42, f);
	ALBEDO = c * gain * a; ALPHA = a * 0.65;
}
