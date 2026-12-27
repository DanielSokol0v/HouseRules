shader_type sky;
// закат над Колизеем: тёплый горизонт, сиреневая высота, подсвеченные снизу облака, низкое солнце
uniform sampler2D noise : repeat_enable, filter_linear_mipmap; uniform vec3 sun_dir = vec3(0.5, 0.4, -0.7); uniform vec3 top : source_color = vec3(0.16, 0.20, 0.48); uniform vec3 mid : source_color = vec3(0.62, 0.42, 0.58); uniform vec3 low : source_color = vec3(1.0, 0.66, 0.36); uniform vec3 sun : source_color = vec3(1.0, 0.85, 0.6);
void sky() {
	vec3 d = EYEDIR; float up = max(d.y, 0.0); vec3 c = mix(low, mid, smoothstep(0.0, 0.32, up)); c = mix(c, top, smoothstep(0.22, 0.95, up)); vec3 s = normalize(sun_dir); float a = max(dot(d, s), 0.0);
	c += sun * (0.55 * pow(a, 6.0) + 0.9 * pow(a, 60.0)); vec2 q = d.xz / (0.28 + up) ; float t = TIME * 0.0016;
	float n = texture(noise, q * vec2(0.10, 0.17) + t).r * 0.55 + texture(noise, q * vec2(0.26, 0.44) - t * 1.7).r * 0.30 + texture(noise, q * 0.9 + t).r * 0.15; float cl = smoothstep(0.47, 0.72, n) * smoothstep(0.02, 0.20, up);
	float n2 = texture(noise, (q + s.xz * 0.35) * vec2(0.10, 0.17) + t).r * 0.55 + texture(noise, (q + s.xz * 0.35) * vec2(0.26, 0.44) - t * 1.7).r * 0.45; float li = clamp(0.55 + (n - n2) * 3.0, 0.0, 1.0);
	vec3 cc = mix(vec3(0.42, 0.28, 0.46), vec3(1.35, 0.86, 0.60), li) + sun * 0.8 * pow(a, 8.0); c = mix(c, cc, cl * 0.82); c = mix(c, vec3(8.0, 6.0, 3.6), smoothstep(0.9988, 0.9992, a) * (1.0 - cl * 0.7)); COLOR = c * mix(1.0, 0.5, smoothstep(0.0, -0.3, d.y));
}
