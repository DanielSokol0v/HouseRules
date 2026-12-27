shader_type spatial;
// стелющийся туман: слой над землёй, тает у ног, у холмов и по краю
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap; uniform sampler2D depth_tex : hint_depth_texture, filter_nearest; uniform float amount = 0.4; uniform vec3 col : source_color = vec3(0.6, 0.7, 0.8); varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = texture(noise, wp.xz * 0.030 + vec2(TIME * 0.010, TIME * 0.006) + wp.y * 0.3).r * 0.6 + texture(noise, wp.xz * 0.09 - vec2(TIME * 0.014, TIME * 0.005)).r * 0.4; float z = texture(depth_tex, SCREEN_UV).r; vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0); float gap = clamp((VERTEX.z - v.z / v.w) / 1.1, 0.0, 1.0); float edge = 1.0 - smoothstep(0.62, 1.0, length(UV - 0.5) * 2.0);
	ALBEDO = col; ALPHA = smoothstep(0.38, 0.78, n) * edge * gap * amount * smoothstep(0.8, 4.0, -VERTEX.z);
}
