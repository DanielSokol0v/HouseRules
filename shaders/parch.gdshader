shader_type canvas_item;
// пергамент: волокна, пятна, рваный обгоревший край
uniform vec2 size = vec2(400.0, 300.0);
uniform vec4 paper : source_color = vec4(0.93, 0.84, 0.66, 1.0);
uniform float dark = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float fb(vec2 p) { return n(p) * 0.5 + n(p * 2.1 + 7.0) * 0.28 + n(p * 4.3 + 3.0) * 0.15 + n(p * 9.0) * 0.07; }
void fragment() {
	vec2 p = UV * size; vec2 q = min(p, size - p); float e = min(q.x, q.y); float cr = length(max(vec2(16.0) - q, 0.0)); e = min(e, 16.0 - cr);
	e -= fb(p * 0.045) * 7.0 + n(p * 0.35) * 1.6; float a = smoothstep(0.0, 1.4, e);
	float s = fb(p * 0.011 + 3.0); float fib = n(vec2(p.x * 0.05, p.y * 0.9)) * 0.5 + n(vec2(p.x * 0.7, p.y * 0.06)) * 0.5;
	vec3 c = paper.rgb * (0.90 + 0.16 * s) * (0.965 + 0.07 * fib); c = mix(c, c * vec3(0.86, 0.74, 0.55), smoothstep(0.55, 0.78, fb(p * 0.02 + 21.0)) * 0.5);
	float b = 1.0 - smoothstep(0.0, 26.0, e + 6.0 * s); c = mix(c, vec3(0.42, 0.25, 0.12), b * 0.62); c = mix(c, vec3(0.13, 0.06, 0.03), 1.0 - smoothstep(0.5, 4.5, e));
	COLOR = vec4(mix(c, c * 0.16 + vec3(0.03, 0.02, 0.05), dark), a * COLOR.a);
}
