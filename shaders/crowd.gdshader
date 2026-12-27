shader_type spatial;
// призраки на трибунах: качаются вразнобой, при ликовании подпрыгивают и машут; низ тает
render_mode depth_prepass_alpha, cull_back;
uniform float cheer = 0.0; uniform float eyes = 0.0; varying float ph; varying vec3 op; varying vec3 tone;
void vertex() {
	ph = INSTANCE_CUSTOM.r; op = VERTEX; float s = 0.6 + INSTANCE_CUSTOM.g; float c = cheer * smoothstep(INSTANCE_CUSTOM.b * 0.8, INSTANCE_CUSTOM.b * 0.8 + 0.2, cheer + 0.05); float j = abs(sin(TIME * (5.0 + 3.0 * s) + ph * 30.0)) * c;
	VERTEX.x += sin(TIME * s + ph * 40.0 + VERTEX.y * 2.0) * 0.05 * VERTEX.y + step(0.21, abs(VERTEX.x)) * sign(VERTEX.x) * 0.05 * c; VERTEX.y += 0.05 * sin(TIME * s * 1.3 + ph * 20.0) + j * 0.32 + step(0.21, abs(op.x)) * c * (0.22 + 0.10 * sin(TIME * 14.0 + ph * 50.0));
	tone = mix(vec3(0.30, 1.0, 0.55), vec3(0.45, 0.95, 0.95), INSTANCE_CUSTOM.g);
}
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.8); float k = smoothstep(-0.02, 0.30, op.y);
	if (eyes > 0.5) { ALBEDO = vec3(0.01, 0.03, 0.02); ROUGHNESS = 0.3; ALPHA = 0.95; }
	else { ALBEDO = mix(vec3(0.75, 0.95, 0.85), tone, 0.4) * 0.6; ROUGHNESS = 0.7; EMISSION = tone * (0.16 + 0.75 * rim) * (0.8 + 0.5 * cheer); ALPHA = mix(0.05, 0.72, k) + rim * 0.25 * k; }
}
