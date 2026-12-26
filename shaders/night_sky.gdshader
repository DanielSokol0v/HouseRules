shader_type sky;
uniform vec3 moon_dir = vec3(0.40, 0.42, -0.82); uniform float flash = 0.0; uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 45758.5); }
void sky() {
	vec3 d = EYEDIR; float up = max(d.y, 0.0); vec3 c = mix(vec3(0.17, 0.16, 0.38), vec3(0.018, 0.022, 0.085), pow(up, 0.55)); vec3 m = normalize(moon_dir); float a = dot(d, m);
	vec2 s = d.xz / (0.4 + up) * 60.0; vec2 q = fract(s) - 0.5; float st = h(floor(s)); c += step(0.965, st) * smoothstep(0.16, 0.0, length(q)) * (0.5 + 0.5 * sin(TIME * 2.0 + st * 90.0)) * smoothstep(0.05, 0.3, up);
	float disc = smoothstep(0.9915, 0.9922, a); vec3 t = normalize(cross(m, vec3(0.0, 1.0, 0.0))); vec2 mp = vec2(dot(d, t), dot(d, cross(t, m))) * 7.0; float cr = texture(noise, mp * 0.45).r; c = mix(c, vec3(1.0, 0.95, 0.72) * (1.05 + 0.55 * cr), disc); c += vec3(0.45, 0.42, 0.65) * (pow(max(a, 0.0), 220.0) * 0.8 + pow(max(a, 0.0), 14.0) * 0.28);
	float cl = texture(noise, d.xz / (0.25 + up) * 0.16 + TIME * 0.004).r * 0.6 + texture(noise, d.xz / (0.25 + up) * 0.41 - TIME * 0.006).r * 0.4; cl = smoothstep(0.50, 0.80, cl) * (1.0 - 0.75 * smoothstep(0.975, 0.992, a)) * smoothstep(0.0, 0.16, d.y); c = mix(c, vec3(0.15, 0.14, 0.30) + vec3(0.40, 0.36, 0.42) * pow(max(a, 0.0), 20.0), cl * 0.75); COLOR = c + vec3(0.55, 0.6, 1.0) * flash * (0.3 + cl);
}
