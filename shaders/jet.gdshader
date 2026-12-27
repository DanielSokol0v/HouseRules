shader_type spatial;
// огненный хвост ускорения: конус, по которому бежит рваное пламя
render_mode fog_disabled, unshaded, blend_premul_alpha, depth_draw_never, shadows_disabled, cull_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap; instance uniform float amt = 0.0; instance uniform vec4 tone : source_color = vec4(1.0, 0.42, 0.08, 1.0); varying float k;
void vertex() { k = 1.0 - UV.y; vec3 w = MODEL_MATRIX[3].xyz; float j = sin(TIME * 41.0 + w.x * 3.0) * 0.06 + sin(TIME * 67.0) * 0.04; VERTEX.y *= amt * (1.0 + j); VERTEX.xz *= (0.75 + 0.25 * amt) * (1.0 + 0.10 * sin(TIME * 50.0 + k * 9.0)); VERTEX.x += sin(TIME * 31.0 + k * 6.0) * 0.03 * k; }
void fragment() {
	float n = texture(noise, vec2(UV.x * 1.0, k * 0.55 - TIME * 2.6)).r * 0.6 + texture(noise, vec2(UV.x * 2.0 + 0.3, k * 1.1 - TIME * 3.9)).r * 0.4; float nv = abs(dot(NORMAL, VIEW)); float m = smoothstep(0.0, 0.28, n * 1.25 - k * 0.95 + 0.10) * smoothstep(0.05, 0.55, nv) * smoothstep(0.0, 0.05, amt);
	float hot = smoothstep(0.55, 0.0, k) * smoothstep(0.35, 0.95, nv); vec3 c = mix(tone.rgb, mix(tone.rgb, vec3(1.0, 0.97, 0.85), 0.85), hot); c = mix(c, tone.rgb * vec3(0.8, 0.3, 0.3), smoothstep(0.45, 1.0, k)); ALBEDO = c * m * (1.4 + 2.2 * hot); ALPHA = m * 0.25;
}
