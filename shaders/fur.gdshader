shader_type spatial;
// ворс: слои над кожей, в каждом остаются только кончики ворсинок; корни темнее, концы светлее
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D dots : repeat_enable, filter_linear_mipmap;
uniform float len = 0.009; uniform vec4 glow : source_color = vec4(0.0); uniform vec3 wind = vec3(0.0);
varying float layer; varying float fz;
void vertex() { layer = UV2.x; fz = COLOR.r; float l = len * fz * layer; VERTEX += NORMAL * l * 0.86 + TANGENT * l * layer * 0.95 + vec3(0.0, -0.25, 0.0) * l * layer + wind * l * layer; }
void fragment() {
	vec2 d = texture(dots, UV * 13.0).rg; float cut = d.r * mix(0.75, 1.0, d.g) - mix(0.10, 0.80, layer); if (cut < 0.0 || fz < 0.03) discard;
	vec3 c = texture(tex, UV).rgb; float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = c * mix(0.88, 1.04, layer) + c * rim * layer * 0.15; AO = mix(0.8, 1.0, layer); AO_LIGHT_AFFECT = 0.35; ROUGHNESS = 0.8; SPECULAR = 0.25; RIM = 0.4; RIM_TINT = 0.6; EMISSION = glow.rgb * glow.a * (rim + 0.15);
}
