shader_type spatial;
// добрый призрак-клоун: запечённая текстура, мягкое свечение по краю, хвост тает и колышется
render_mode depth_prepass_alpha, cull_back;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic; uniform sampler2D orm : filter_linear_mipmap_anisotropic;
uniform vec3 aura : source_color = vec3(0.30, 1.0, 0.55); uniform float show = 1.0; uniform float hue = 0.0;
varying vec3 op;
void vertex() { op = VERTEX; float k = smoothstep(0.16, -0.25, VERTEX.y); VERTEX.x += sin(TIME * 2.6 + VERTEX.y * 11.0) * 0.022 * k; VERTEX.z += cos(TIME * 2.1 + VERTEX.y * 9.0) * 0.022 * k; }
void fragment() {
	vec3 c = texture(tex, UV).rgb, m = texture(orm, UV).rgb; NORMAL_MAP = texture(nrm, UV).rgb; float nv = clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim = pow(1.0 - nv, 3.0) * COLOR.r; float k = smoothstep(-0.24, 0.17, op.y);
	if (hue != 0.0) { vec3 ax = vec3(0.57735); float cs = cos(hue), sn = sin(hue); float sk = smoothstep(0.02, 0.10, max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b))); c = mix(c, max(vec3(0.0), c * cs + cross(ax, c) * sn + ax * dot(ax, c) * (1.0 - cs)), sk); }   // костюм другого цвета, белое остаётся белым
	ALBEDO = c * mix(0.7, 1.0, m.r); AO = m.r; AO_LIGHT_AFFECT = 0.4; ROUGHNESS = m.g; SPECULAR = 0.5;
	EMISSION = c * mix(0.30, 0.07, k) * m.r + aura * rim * mix(0.75, 0.38, k); ALPHA = clamp(mix(0.05, 1.0, k) + rim * 0.25 * k, 0.0, 1.0) * show;
}
