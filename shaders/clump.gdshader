shader_type spatial;
// слипшиеся клочья злого клоуна: форму ведут узлы физики из текстуры, каждый клок это сплюснутый жгут, который сходится в острый конец
uniform sampler2D pts : filter_nearest, repeat_disable; uniform sampler2D noise : repeat_enable, filter_linear_mipmap; uniform float show = 1.0; uniform float fat = 0.036;
uniform vec3 root : source_color = vec3(0.30, 0.075, 0.02); uniform vec3 mid : source_color = vec3(0.62, 0.17, 0.035); uniform vec3 tip : source_color = vec3(0.035, 0.012, 0.012);
varying vec2 uv; varying float rnd;
vec3 at(int g, int i) { return texelFetch(pts, ivec2(clamp(i, 0, 7), g), 0).xyz; }
vec3 curve(int g, float t) { float x = t * 7.0; int i = int(floor(min(x, 6.999))); float f = x - float(i); vec3 a = at(g, i - 1), b = at(g, i), c = at(g, i + 1), d = at(g, i + 2); return 0.5 * ((2.0 * b) + (c - a) * f + (2.0 * a - 5.0 * b + 4.0 * c - d) * f * f + (3.0 * b - a - 3.0 * c + d) * f * f * f); }
vec3 point(int g, float t, float an, vec3 o, float k, out vec3 mid_) {
	float s = t * mix(0.55, 1.0, o.y); vec3 c = curve(g, s); vec3 T = normalize(curve(g, min(s + 0.03, 1.0)) - curve(g, max(s - 0.03, 0.0)) + vec3(0.0, -1e-5, 0.0)); vec3 A = normalize(cross(T, vec3(0.3, 0.2, 1.0))), B = cross(T, A);
	c += (A * (o.x * 2.0 - 1.0) + B * (o.z * 2.0 - 1.0)) * (0.022 + 0.040 * t * t) + (A * sin(t * 7.0 + k * 40.0) + B * cos(t * 6.0 + k * 23.0)) * 0.012 * t; mid_ = c;
	float r = fat * (0.75 + 0.5 * k) * mix(0.75, 1.0, smoothstep(0.0, 0.3, t)) * pow(max(1.0 - t, 0.0), 0.62) * (1.0 + 0.16 * sin(an * 3.0 + k * 19.0 + t * 5.0) + 0.10 * sin(t * 21.0 + k * 31.0)); return c + (A * cos(an) + B * sin(an) * 0.72) * r;
}
void vertex() {
	int g = int(UV2.x + 0.5); rnd = UV2.y; float an = UV.x * 6.2831853, t = UV.y; vec3 c, c2; vec3 p = point(g, t, an, COLOR.rgb, rnd, c); vec3 e = point(g, t, an + 0.15, COLOR.rgb, rnd, c2) - p; vec3 n = p - c; vec3 q = point(g, min(t + 0.04, 0.99), an, COLOR.rgb, rnd, c2) - point(g, max(t - 0.04, 0.0), an, COLOR.rgb, rnd, c2);
	vec3 m = cross(e, q); m *= dot(m, n) < 0.0 ? -1.0 : 1.0; NORMAL = length(m) > 1e-9 ? normalize(m) : normalize(q); VERTEX = p; uv = vec2(UV.x, t);
}
float hs(vec2 p) { uvec2 q = uvec2(ivec2(p)); uint n = (q.x * 1597334673u) ^ (q.y * 3812015801u); return float((n * 1597334673u) >> 8u) / 16777216.0; }
void fragment() {
	if (show < 0.999 && hs(floor(FRAGCOORD.xy)) > show) discard;
	float st = texture(noise, vec2(uv.x * 2.0 + rnd * 7.0, uv.y * 0.22 + rnd)).r; float fine = texture(noise, vec2(uv.x * 5.0 + rnd * 3.0, uv.y * 0.30)).r; float gr = smoothstep(0.32, 0.62, st * 0.6 + fine * 0.4);
	vec3 c = mix(root, mid, smoothstep(0.0, 0.35, uv.y)); c = mix(c, tip, smoothstep(0.42 + 0.25 * (st - 0.5), 0.92, uv.y)); c *= mix(0.35, 1.25, gr) * mix(0.75, 1.1, rnd);
	ALBEDO = c; ROUGHNESS = mix(0.75, 0.42, gr); SPECULAR = 0.4; EMISSION = c * 0.03; AO = mix(0.35, 1.0, smoothstep(0.0, 0.3, uv.y)) * mix(0.6, 1.0, gr); AO_LIGHT_AFFECT = 0.7;
}
