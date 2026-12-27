shader_type spatial;
// глаз великана: белок с жилками, карий зрачок смотрит куда надо, веко опускается сверху
uniform vec2 look = vec2(0.0); uniform float lid = 0.15; uniform vec3 skin : source_color = vec3(0.80, 0.52, 0.40); varying vec3 v;
void vertex() { v = normalize(VERTEX); }
void fragment() {
	vec3 f = normalize(vec3(look.x, look.y, -1.0)); float a = acos(clamp(dot(v, f), -1.0, 1.0)); vec3 c = mix(vec3(0.95, 0.91, 0.82), vec3(0.80, 0.42, 0.34), smoothstep(0.7, 1.5, a) * 0.8);
	float r = atan(v.y - f.y, v.x - f.x); vec3 ir = mix(vec3(0.36, 0.20, 0.06), vec3(0.72, 0.46, 0.14), 0.5 + 0.5 * sin(r * 23.0) * smoothstep(0.2, 0.5, a)); c = mix(ir, c, smoothstep(0.50, 0.54, a)); c = mix(c, vec3(0.10, 0.05, 0.02), smoothstep(0.07, 0.0, abs(a - 0.51))); c = mix(vec3(0.01), c, smoothstep(0.24, 0.28, a));
	float top = mix(1.05, -0.85, lid); float cl = smoothstep(top - 0.03, top + 0.03, v.y - 0.12 * v.x * v.x) + smoothstep(-0.62, -0.68, v.y); cl = clamp(cl, 0.0, 1.0); ALBEDO = mix(c, skin * (0.75 + 0.25 * smoothstep(0.0, 0.5, abs(v.y - top))), cl); ROUGHNESS = mix(0.06, 0.6, cl); SPECULAR = 0.6;
}
