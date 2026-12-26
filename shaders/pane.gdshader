shader_type spatial;
// автомобильное стекло: почти прозрачное, по краям отблеск неба, капли дождя
render_mode cull_disabled, depth_draw_never, unshaded, shadows_disabled;
varying vec3 lp; void vertex() { lp = VERTEX; }
void fragment() {
	float f = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 3.0); vec2 g = vec2((lp.x + lp.z) * 16.0, lp.y * 11.0 + TIME * 0.22); vec2 c = floor(g); vec2 r = fract(sin(vec2(dot(c, vec2(12.9, 78.2)), dot(c, vec2(39.3, 11.1)))) * 43758.5); float d = length(fract(g) - 0.3 - 0.4 * r); float drop = smoothstep(0.17 * r.x, 0.04 * r.x, d) * step(0.45, r.y);
	float glare = smoothstep(0.03, 0.0, abs(fract((lp.z + lp.x) * 0.55 - lp.y * 0.6) - 0.5) - 0.05) * 0.06; ALBEDO = mix(vec3(0.30, 0.38, 0.62), vec3(0.75, 0.85, 1.0), drop); ALPHA = clamp(0.07 + f * 0.40 + drop * 0.22 + glare, 0.0, 0.7);
}
