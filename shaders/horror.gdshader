shader_type spatial;
// страшный облик: облезлый грим, влажный блеск, красный край, рваный низ тает
render_mode depth_prepass_alpha, cull_back;
uniform float show = 1.0; uniform vec3 aura : source_color = vec3(1.0, 0.12, 0.10);
varying vec3 op;
void vertex() { op = VERTEX; }
void fragment() {
	vec3 c = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)); float ao = clamp(COLOR.a, 0.0, 1.0); float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = c * mix(0.25, 1.0, ao); AO = ao; AO_LIGHT_AFFECT = 0.8; float wet = clamp(UV.y, 0.0, 1.0); ROUGHNESS = mix(0.62, 0.16, wet); SPECULAR = mix(0.35, 0.7, wet);
	EMISSION = c * 0.05 + aura * rim * 0.16 * ao; ALPHA = clamp(smoothstep(-0.22, 0.16, op.y) + rim * 0.2, 0.0, 1.0) * show;
}
