shader_type spatial;
// девушка-призрак: запечённая текстура, холодное свечение по краю, ступни тают в тумане. trim: украшения без текстуры, цвет в вершинах, UV.x шероховатость, UV.y свечение (минус: металл)
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic; uniform sampler2D orm : filter_linear_mipmap_anisotropic; uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform bool trim = false; uniform vec3 aura : source_color = vec3(0.35, 0.95, 1.0); uniform float show = 1.0; uniform float mist = 1.0; varying vec3 lp;
void vertex() { lp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - MODEL_MATRIX[3].xyz; }
float ign(vec2 p) { return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715)))); }
void fragment() {
	float n = texture(noise, vec2(lp.x + lp.z * 0.7, lp.y - TIME * 0.12) * 0.9).r; float a = show * mix(1.0, smoothstep(-0.08, 0.12, lp.y + (n - 0.5) * 0.16), mist); if (a < 0.995 && ign(floor(FRAGCOORD.xy)) > a) discard;
	vec3 c; float glow = 0.0, ao = 1.0; if (!FRONT_FACING) NORMAL = -NORMAL;
	if (trim) { c = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)); ROUGHNESS = UV.x; METALLIC = max(-UV.y, 0.0) * 0.85; glow = max(UV.y, 0.0); }
	else { c = texture(tex, UV).rgb; vec3 m = texture(orm, UV).rgb; NORMAL_MAP = texture(nrm, UV).rgb; ROUGHNESS = m.g; ao = m.r; AO = ao; AO_LIGHT_AFFECT = 0.35; METALLIC = COLOR.g * 0.8; }
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0), low = mist * smoothstep(0.24, 0.0, lp.y);
	ALBEDO = mix(c, c * aura, 0.06 + 0.45 * low); SPECULAR = 0.5; EMISSION = aura * (f * 0.30 * ao + low * 0.16 * n) * (1.0 - glow) + c * mix(0.03, 0.95 + 0.2 * sin(TIME * 2.3), glow);
}
