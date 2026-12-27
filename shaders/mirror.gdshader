shader_type spatial;
// старое зеркало: живое отражение, потемневшая амальгама по краям, пятна
render_mode unshaded, shadows_disabled, fog_disabled;
uniform sampler2D tex : source_color, filter_linear; uniform sampler2D grime : repeat_enable, filter_linear_mipmap;
void fragment() {
	vec2 c = UV * 2.0 - 1.0; float r = length(c); if (r > 0.985) discard; float g = texture(grime, UV * 0.7).r; float g2 = texture(grime, UV * 2.3 + 0.4).r;
	vec2 u = vec2(1.0 - UV.x, UV.y) + (g2 - 0.5) * 0.006; vec3 a = texture(tex, u).rgb; float e = smoothstep(0.62, 1.0, r + (g - 0.5) * 0.7); float s = smoothstep(0.62, 0.72, g2 * 0.7 + g * 0.3);
	ALBEDO = mix(a * vec3(0.86, 0.94, 0.95), vec3(0.02, 0.022, 0.03), clamp(e * 0.85 + s * 0.35, 0.0, 0.92)) + vec3(0.006, 0.008, 0.012);
}
