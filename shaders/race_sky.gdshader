shader_type sky;
uniform vec3 top : source_color = vec3(0.03, 0.03, 0.1); uniform vec3 low : source_color = vec3(0.3, 0.2, 0.4); uniform vec3 mid : source_color = vec3(0.1, 0.1, 0.3); uniform vec3 moon : source_color = vec3(1.0, 0.95, 0.75); uniform vec3 moon_dir = vec3(0.4, 0.35, -0.8); uniform float size = 0.988; uniform float stars = 1.0; uniform float clouds = 1.0; uniform float milky = 0.0; uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 45758.5); }
void sky() {
	vec3 d = EYEDIR; float up = abs(d.y); vec3 c = mix(low, mid, smoothstep(0.0, 0.28, up)); c = mix(c, top, smoothstep(0.2, 0.9, up)); vec3 m = normalize(moon_dir); float a = dot(d, m);
	vec2 q0 = d.xz / (0.35 + up); vec2 s = q0 * 70.0; vec2 q = fract(s) - 0.5; float st = h(floor(s)); c += stars * step(0.955, st) * smoothstep(0.2, 0.0, length(q)) * (0.4 + 0.6 * h(floor(s) + 7.0)) * smoothstep(0.02, 0.25, up);
	if (milky > 0.0) { float b = dot(d, normalize(vec3(0.5, 0.6, 0.4))); float g = texture(noise, q0 * 0.35).r * 0.6 + texture(noise, q0 * 0.9 + 0.4).r * 0.4; float w = exp(-b * b * 9.0) * smoothstep(0.30, 0.75, g); c += milky * w * mix(vec3(0.45, 0.20, 0.85), vec3(0.15, 0.55, 0.95), texture(noise, q0 * 0.2 + 0.7).r * 1.4 - 0.2); }
	float disc = smoothstep(size - 0.0004, size + 0.0004, a); vec3 t = normalize(cross(m, vec3(0.0, 1.0, 0.0))); vec2 mp = vec2(dot(d, t), dot(d, cross(t, m))) * 5.0; float cr = texture(noise, mp * 0.35).r; c = mix(c, moon * (0.75 + 0.75 * cr), disc); c += moon * (pow(max(a, 0.0), 160.0) * 0.45 + pow(max(a, 0.0), 10.0) * 0.16);
	float cl = texture(noise, q0 * 0.14).r * 0.6 + texture(noise, q0 * 0.37).r * 0.4; cl = smoothstep(0.46, 0.78, cl) * clouds * smoothstep(0.0, 0.14, up) * (1.0 - 0.6 * disc); c = mix(c, mix(low, mid, 0.35) * 1.15 + moon * 0.25 * pow(max(a, 0.0), 12.0), cl * 0.7); COLOR = c;
}
