shader_type spatial;
// луч из окна: мягкие края, пылинки шумом, вспыхивает от молнии
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap; uniform vec3 color : source_color = vec3(0.45, 0.6, 1.0); uniform float gain = 0.10; global uniform float mood; global uniform float flash;
varying vec3 wp; void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 uu = clamp(UV, 0.0, 1.0); float e = smoothstep(0.0, 0.35, UV.x) * smoothstep(1.0, 0.65, UV.x); float l = pow(1.0 - uu.y, 1.5) * smoothstep(0.0, 0.04, UV.y); float n = texture(noise, wp.zy * 0.10 + vec2(TIME * 0.008, -TIME * 0.012)).r; float bars = 0.75 + 0.25 * smoothstep(0.02, 0.06, abs(UV.x - 0.5));
	float near_ = smoothstep(0.6, 2.5, -VERTEX.z); ALBEDO = color * e * l * bars * (0.45 + 1.1 * n) * near_ * (gain * (0.7 + 0.8 * mood) + flash * 0.55);
}
