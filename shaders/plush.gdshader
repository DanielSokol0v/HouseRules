shader_type spatial;
// зверь: запечённая текстура, рельеф и глянец; пушистый край в контровом свете
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic; uniform sampler2D orm : filter_linear_mipmap_anisotropic;
uniform vec4 glow : source_color = vec4(0.0); uniform vec4 wear_a : source_color = vec4(0.0); uniform vec4 wear_b : source_color = vec4(0.0);   // костюм: цвет рубахи и штанов
void fragment() {
	vec3 c = texture(tex, UV).rgb, m = texture(orm, UV).rgb; NORMAL_MAP = texture(nrm, UV).rgb; NORMAL_MAP_DEPTH = 1.0; float fz = clamp(COLOR.r, 0.0, 1.0); float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec4 wr = COLOR.a < 0.625 ? wear_a : COLOR.a < 0.875 ? wear_b : vec4(0.0); c = mix(c, wr.rgb * (0.72 + 0.4 * m.b), wr.a);
	c *= mix(1.0, 0.80, smoothstep(0.45, 0.95, dot(c, vec3(0.3, 0.59, 0.11))));   // белый мех не выгорает на солнце
	ALBEDO = c * mix(0.75, 1.0, m.r); AO = m.r; AO_LIGHT_AFFECT = 0.35; ROUGHNESS = m.g; SPECULAR = mix(0.55, 0.3, smoothstep(0.3, 0.8, m.g));
	RIM = 0.5 * smoothstep(0.45, 0.8, m.g); RIM_TINT = 0.55; float mt = COLOR.g; METALLIC = mt * 0.85; vec3 rd = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz; EMISSION = c * mt * mix(vec3(0.10, 0.09, 0.14), vec3(1.05, 1.0, 0.96), smoothstep(-0.10, 0.55, rd.y) * (0.55 + 0.45 * smoothstep(0.5, 0.95, sin(rd.x * 5.0 + rd.z * 4.0) * 0.5 + 0.5))) * 1.05 + c * COLOR.b * 1.5 + glow.rgb * glow.a * (rim + 0.15);
}
