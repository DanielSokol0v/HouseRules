shader_type spatial;
// пряди: форму ведут узлы из текстуры, вокруг каждой вьётся пучок волосков. Блик бежит вдоль волоса
render_mode cull_disabled, shadows_disabled;
uniform sampler2D pts : filter_nearest, repeat_disable; uniform float show = 1.0; uniform float thick = 0.0030;
uniform vec3 root : source_color = vec3(0.12, 0.03, 0.012); uniform vec3 mid : source_color = vec3(0.52, 0.13, 0.03); uniform vec3 tip : source_color = vec3(0.60, 0.21, 0.06);
varying vec3 tan_v; varying float tt; varying float rnd; varying float dep;
vec3 at(int g, int i) { return texelFetch(pts, ivec2(clamp(i, 0, 7), g), 0).xyz; }
vec3 curve(int g, float t) { float x = t * 7.0; int i = int(floor(min(x, 6.999))); float f = x - float(i); vec3 a = at(g, i - 1), b = at(g, i), c = at(g, i + 1), d = at(g, i + 2); return 0.5 * ((2.0 * b) + (c - a) * f + (2.0 * a - 5.0 * b + 4.0 * c - d) * f * f + (3.0 * b - a - 3.0 * c + d) * f * f * f); }
void vertex() {
	int g = int(UV2.x + 0.5); float t = UV.y * mix(0.72, 1.0, COLOR.a); rnd = UV2.y; tt = UV.y; vec3 o = COLOR.rgb * 2.0 - 1.0; dep = 1.0 - length(o.xz) * 0.6;
	vec3 p = curve(g, t), q = curve(g, min(t + 0.02, 1.0)) - curve(g, max(t - 0.02, 0.0)); vec3 T = normalize(q + vec3(0.0, -1e-5, 0.0)); vec3 A = normalize(cross(T, vec3(0.3, 0.2, 1.0))); vec3 B = cross(T, A);
	float r = mix(0.034, 0.010 + 0.022 * rnd * rnd, smoothstep(0.0, 0.9, t)); float c = 0.007 * smoothstep(0.05, 0.6, t); p += (A * o.x + B * o.z) * r + (A * sin(t * (9.0 + 9.0 * rnd) + rnd * 40.0) + B * cos(t * (8.0 + 8.0 * rnd) + rnd * 23.0)) * c;
	vec3 v = (MODELVIEW_MATRIX * vec4(p, 1.0)).xyz; vec3 tv = normalize((MODELVIEW_MATRIX * vec4(T, 0.0)).xyz); vec3 s = normalize(cross(tv, normalize(-v))); float sc = length(MODELVIEW_MATRIX[0].xyz);
	v += s * (UV.x - 0.5) * thick * sc * (1.0 - 0.75 * UV.y * UV.y) * (0.7 + 0.6 * rnd); tan_v = tv; NORMAL = normalize(-v - tv * dot(-v, tv)); POSITION = PROJECTION_MATRIX * vec4(v, 1.0); VERTEX = p;
}
float hs(vec2 p) { uvec2 q = uvec2(ivec2(p)); uint n = (q.x * 1597334673u) ^ (q.y * 3812015801u); return float((n * 1597334673u) >> 8u) / 16777216.0; }
void fragment() {
	if (show < 0.999 && hs(floor(FRAGCOORD.xy)) > show) discard;
	vec3 c = mix(root, mid, smoothstep(0.02, 0.45, tt)); c = mix(c, tip, smoothstep(0.55, 1.0, tt) * (0.35 + 0.65 * rnd)); c *= mix(0.45, 1.15, rnd) * mix(0.35, 1.0, dep);
	ALBEDO = c; ROUGHNESS = 0.45; SPECULAR = 0.3; EMISSION = c * 0.05; AO = mix(0.3, 1.0, dep * smoothstep(0.0, 0.3, tt)); AO_LIGHT_AFFECT = 0.6;
}
void light() {
	vec3 T = normalize(tan_v); vec3 H = normalize(LIGHT + VIEW); float tl = dot(T, LIGHT), th = dot(T, H); float df = sqrt(max(0.0, 1.0 - tl * tl)); float wrap = clamp(dot(NORMAL, LIGHT) * 0.5 + 0.5, 0.0, 1.0); float s1 = pow(sqrt(max(0.0, 1.0 - (th + 0.08) * (th + 0.08))), 90.0), s2 = pow(sqrt(max(0.0, 1.0 - (th - 0.12) * (th - 0.12))), 22.0);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * df * wrap * wrap * 0.40; SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * wrap * (s1 * 0.10 * vec3(1.0, 0.75, 0.55) + s2 * 0.05 * vec3(1.0, 0.4, 0.15)) * (0.3 + rnd);
}
