shader_type spatial;
// песок арены: рябь, утоптанные места, тёмные следы у стен
render_mode specular_schlick_ggx;
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D nrm : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D noise : repeat_enable, filter_linear_mipmap; varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz; float r = length(p); float n1 = texture(noise, p * 0.05).r, n2 = texture(noise, p * 0.23 + 0.4).r; vec2 u = p / 3.0; vec2 v = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p / 4.7;
	float k = smoothstep(0.40, 0.60, n1); vec3 a = mix(texture(tex, u).rgb, texture(tex, v).rgb, k); vec3 n = mix(texture(nrm, u).xyz, texture(nrm, v).xyz, k) * 2.0 - 1.0;
	float tr = smoothstep(0.42, 0.62, n2 + 0.25 * smoothstep(9.0, 4.0, r)); a *= mix(vec3(1.0), vec3(0.80, 0.72, 0.66), tr * 0.55); n.xy *= mix(1.3, 0.45, tr); a *= mix(1.0, 0.55, smoothstep(13.4, 15.1, r + (n2 - 0.5) * 1.2)); a = mix(a, vec3(0.34, 0.20, 0.14), 0.45 * smoothstep(0.70, 0.78, texture(noise, p * 0.13 + 0.77).r) * smoothstep(12.0, 9.0, r));
	vec3 wn = normalize(vec3(n.x, 1.25, -n.y)); NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz); ALBEDO = a; ROUGHNESS = 0.94; SPECULAR = 0.25; AO = 1.0 - 0.5 * smoothstep(14.0, 15.1, r); AO_LIGHT_AFFECT = 0.35;
}
