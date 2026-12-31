shader_type spatial;
// штормовое море: валы бегут навстречу кораблю, гребни в пене, молния на воде
render_mode specular_schlick_ggx, cull_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap; uniform float rage = 1.0; global uniform float flash; varying vec3 wp; varying float cr;
float wave(vec2 p, float t) { float a = sin(p.x * 0.11 + t * 1.05 + sin(p.y * 0.05) * 1.7), b = sin(p.x * 0.17 + p.y * 0.12 + t * 1.45), c = sin(p.y * 0.23 - p.x * 0.07 + t * 1.9); return (pow(a * 0.5 + 0.5, 1.8) * 2.0 - 0.8) * 1.25 + b * 0.55 + c * 0.28; }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float k = rage * smoothstep(4.0, 26.0, max(abs(wp.x - 7.0) - 29.0, abs(wp.z - 2.0) - 11.0) + 12.0); cr = wave(wp.xz, TIME); VERTEX.y += cr * k; float e = 0.8; NORMAL = normalize(vec3((wave(wp.xz - vec2(e, 0.0), TIME) - wave(wp.xz + vec2(e, 0.0), TIME)) * k, 2.0 * e, (wave(wp.xz - vec2(0.0, e), TIME) - wave(wp.xz + vec2(0.0, e), TIME)) * k)); }
void fragment() {
	vec2 q = wp.xz + vec2(TIME * 2.2, 0.0); float a = texture(noise, q * 0.045).r, b = texture(noise, q * 0.13 + 0.3).r; vec2 g = vec2(texture(noise, q * 0.13 + vec2(0.32, 0.3)).r - b, texture(noise, q * 0.13 + vec2(0.3, 0.32)).r - b); NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(-g.x, 0.0, -g.y, 0.0)).xyz * 2.6);
	float f = smoothstep(0.75, 1.9, cr + (a - 0.5) * 2.4 + (b - 0.5) * 1.3), l = smoothstep(0.62, 0.70, texture(noise, q * vec2(0.03, 0.10)).r) * 0.4; f = clamp(f + l * smoothstep(-0.5, 0.8, cr), 0.0, 1.0);
	ALBEDO = mix(mix(vec3(0.012, 0.045, 0.085), vec3(0.03, 0.17, 0.22), smoothstep(-0.8, 1.8, cr)), vec3(0.62, 0.72, 0.80), f); ROUGHNESS = mix(0.10, 0.8, f); SPECULAR = 0.6; EMISSION = (vec3(0.02, 0.06, 0.09) * smoothstep(0.2, 1.8, cr) + vec3(0.25, 0.32, 0.42) * f * 0.35) * (1.0 + flash * 5.0) + vec3(0.10, 0.14, 0.22) * flash;
}
