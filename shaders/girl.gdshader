shader_type spatial;
// девушка-призрак: запечённая текстура, холодное свечение по краю, ноги растворяются в тумане
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic; uniform sampler2D orm : filter_linear_mipmap_anisotropic; uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 aura : source_color = vec3(0.35, 0.95, 1.0); uniform float show = 1.0; varying vec3 lp;
void vertex() { lp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - MODEL_MATRIX[3].xyz; }
float ign(vec2 p) { return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715)))); }
void fragment() {
	float mist = texture(noise, vec2(lp.x + lp.z * 0.7, lp.y - TIME * 0.12) * 0.9).r; float a = show * mix(0.12, 1.0, smoothstep(0.02, 0.62, lp.y + (mist - 0.5) * 0.35)); if (a < 0.995 && ign(floor(FRAGCOORD.xy)) > a) discard;
	vec3 c = texture(tex, UV).rgb, m = texture(orm, UV).rgb; NORMAL_MAP = texture(nrm, UV).rgb; float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6); float low = smoothstep(0.75, 0.05, lp.y);
	ALBEDO = mix(c, c * aura, 0.18 + 0.5 * low); ROUGHNESS = m.g; AO = m.r; METALLIC = COLOR.g * 0.8; SPECULAR = 0.5; EMISSION = aura * (f * 0.85 + low * 0.35 * mist) + c * 0.10;
}
