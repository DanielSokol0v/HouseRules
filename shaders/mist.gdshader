shader_type spatial;
// стелющийся туман: слои у пола, тает у стен и у ног
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap; uniform sampler2D depth_tex : hint_depth_texture, filter_nearest; uniform float amount = 0.5; global uniform float mood; global uniform float flash; varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = texture(noise, wp.xz * 0.055 + vec2(TIME * 0.010, TIME * 0.006) + wp.y).r * 0.6 + texture(noise, wp.xz * 0.13 - vec2(TIME * 0.014, TIME * 0.004)).r * 0.4;
	float z = texture(depth_tex, SCREEN_UV).r; vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0); float gap = clamp((VERTEX.z - v.z / v.w) / 0.5, 0.0, 1.0); vec2 q = abs(UV - 0.5) * 2.0; float edge = (1.0 - smoothstep(0.75, 1.0, q.x)) * (1.0 - smoothstep(0.75, 1.0, q.y));
	ALBEDO = mix(vec3(0.24, 0.20, 0.38), vec3(0.16, 0.42, 0.42), mood) + flash * vec3(0.3, 0.35, 0.5); ALPHA = smoothstep(0.42, 0.78, n) * edge * gap * amount * mix(0.35, 1.0, mood) * smoothstep(0.5, 3.0, -VERTEX.z) * (1.0 - 0.85 * smoothstep(1.9, 4.2, CAMERA_POSITION_WORLD.y - wp.y));
}
