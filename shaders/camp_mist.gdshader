shader_type spatial;
// туман по пояс: в домах его нет, у ног и у стен тает
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap; uniform sampler2D depth_tex : hint_depth_texture, filter_nearest; uniform float amount = 0.3; uniform vec4 house[9]; uniform vec3 col : source_color = vec3(0.30, 0.36, 0.62); varying vec3 wp;   // дом: x, z, половины размеров со знаком поворота в turn
uniform float turn[9];
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = texture(noise, wp.xz * 0.040 + vec2(TIME * 0.008, TIME * 0.005) + wp.y).r * 0.6 + texture(noise, wp.xz * 0.11 - vec2(TIME * 0.012, TIME * 0.004)).r * 0.4;
	float out_ = 1.0; for (int i = 0; i < 9; i++) { vec2 p = wp.xz - house[i].xy; float c = cos(turn[i]), s = sin(turn[i]); vec2 q = abs(vec2(c * p.x - s * p.y, s * p.x + c * p.y)) - house[i].zw; out_ = min(out_, smoothstep(0.0, 0.5, max(q.x, q.y))); }
	float z = texture(depth_tex, SCREEN_UV).r; vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0); float gap = clamp((VERTEX.z - v.z / v.w) / 0.7, 0.0, 1.0); vec2 q = abs(UV - 0.5) * 2.0; float edge = (1.0 - smoothstep(0.85, 1.0, q.x)) * (1.0 - smoothstep(0.85, 1.0, q.y));
	ALBEDO = col * 0.55; ALPHA = smoothstep(0.40, 0.76, n) * edge * gap * amount * out_ * smoothstep(0.6, 3.5, -VERTEX.z);
}
