shader_type spatial;
// призрак: плотный сверху, тает к низу, светится по краю
render_mode depth_prepass_alpha, cull_back;
uniform float body = 1.0; uniform float fade_lo = -0.18; uniform float fade_hi = 0.30; uniform vec3 aura : source_color = vec3(0.30, 1.0, 0.55); uniform float show = 1.0; uniform float glow = 1.0;
varying vec3 op;
void vertex() { op = VERTEX; VERTEX += NORMAL * 0.006 * sin(TIME * 3.0 + VERTEX.y * 14.0) * smoothstep(0.35, -0.1, op.y); }
void fragment() {
	vec3 c = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)); float k = smoothstep(fade_lo, fade_hi, op.y); float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	ALBEDO = c * 0.80; ROUGHNESS = mix(0.55, 0.15, clamp(UV.y, 0.0, 1.0)); AO = clamp(COLOR.a, 0.0, 1.0); AO_LIGHT_AFFECT = 0.5;
	EMISSION = (c * mix(0.45, 0.10, k) + aura * rim * 0.85) * glow; ALPHA = clamp(mix(0.10, 0.96, k) * body + rim * 0.35, 0.0, 1.0) * show;
}
