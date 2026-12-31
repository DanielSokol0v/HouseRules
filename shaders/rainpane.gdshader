shader_type spatial;
// стекло лайнера: струи снаружи, отблеск зала, вспышка молнии
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap; global uniform float flash; varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float s = wp.x + wp.z; vec2 w = vec2(s + (texture(noise, vec2(s * 0.4, wp.y * 0.5)).r - 0.5) * 0.12, wp.y); float d = 0.0; for (int i = 0; i < 2; i++) { float k = float(i); vec2 q = vec2(w.x * (13.0 + 9.0 * k), w.y * (1.3 + k)); float c = floor(q.x); float h = fract(sin(c * 12.9 + k * 4.1) * 43758.5); q.y += TIME * (0.8 + 1.4 * h) + h * 17.0; float r = fract(sin(dot(vec2(c, floor(q.y)), vec2(41.3, 17.9))) * 9437.1); d += step(0.45, r) * smoothstep(0.34, 0.04, abs(fract(q.x) - 0.5)) * smoothstep(0.0, 0.85, fract(q.y)) * smoothstep(1.0, 0.93, fract(q.y)) * (0.7 - 0.25 * k); }
	float g = smoothstep(0.02, 0.0, abs(fract(s * 0.35 + wp.y * 0.30) - 0.5) - 0.07); float f = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0); ALBEDO = mix(vec3(0.10, 0.15, 0.24), vec3(0.55, 0.65, 0.80), clamp(d, 0.0, 1.0)) + vec3(0.9, 0.62, 0.35) * g * 0.10 + vec3(0.7, 0.8, 1.0) * flash * 0.6; ALPHA = clamp(0.16 + d * 0.42 + g * 0.05 + f * 0.35 + flash * 0.35, 0.0, 0.9);
}
