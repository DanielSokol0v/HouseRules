shader_type canvas_item;
// из ровных букв делает намалёванные: рваный край, потёки, брызги. R толщина, A есть краска
uniform sampler2D src : filter_linear; uniform float ratio = 3.0; uniform float seed = 0.0;
float h(vec2 p) { uvec2 q = uvec2(ivec2(floor(p)) + 4096) * uvec2(1597334673u, 3812015801u); uint n = (q.x ^ q.y) * 1597334673u; return float(n) / 4294967295.0; }
float ns(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 q = vec2(UV.x * ratio, UV.y) + seed * 7.3; vec2 w = vec2(ns(q * 22.0) + ns(q * 60.0) * 0.5 - 0.75, ns(q * 22.0 + 40.0) + ns(q * 60.0 + 9.0) * 0.5 - 0.75) * 0.016;
	vec2 u = UV + vec2(w.x / ratio, w.y); float a = texture(src, u).a; float dry = ns(vec2(q.x * 9.0, q.y * 70.0)); float t = a * mix(1.0, smoothstep(0.12, 0.45, dry), 0.55);
	float N = 34.0 * ratio;
	for (int s = -1; s <= 1; s++) {
		float c = floor(UV.x * N) + float(s); float r = h(vec2(c, 3.0 + seed)); if (r < 0.45) continue;
		float x = (c + 0.5 + (h(vec2(c, 9.0)) - 0.5) * 0.7) / N; float L = 0.05 + 0.42 * pow(h(vec2(c, 5.0 + seed)), 3.0); float wd = (0.0035 + 0.0050 * h(vec2(c, 11.0)));
		for (int k = 1; k <= 40; k++) {
			float d = L * float(k) / 40.0; float y = UV.y - d; if (y < 0.0) break;
			if (texture(src, vec2(x, y)).a > 0.6 && texture(src, vec2(x, y + 0.02)).a < 0.5) {
				float e = d / L; float ww = wd * (1.0 - 0.55 * e) + wd * 0.8 * smoothstep(0.86, 0.97, e); float dx = abs(UV.x - x + (ns(vec2(UV.y * 14.0, c)) - 0.5) * 0.004) * ratio; t = max(t, (1.0 - smoothstep(ww * 0.6, ww, dx)) * (1.0 - smoothstep(0.985, 1.0, e))); break;
			}
		}
	}
	vec2 g = q * 16.0; vec2 gi = floor(g); for (int i = 0; i < 9; i++) { vec2 o = gi + vec2(float(i % 3) - 1.0, float(i / 3) - 1.0); float r = h(o + 77.0); if (r > 0.80) { vec2 p = o + vec2(h(o + 1.0), h(o + 2.0)); float rad = 0.03 + 0.16 * pow(h(o + 5.0), 4.0); vec2 pu = (p / 16.0 - seed * 7.3) / vec2(ratio, 1.0); float near = texture(src, pu + vec2(0.03, 0.04)).a + texture(src, pu - vec2(0.03, 0.05)).a + texture(src, pu).a; if (near > 0.3) t = max(t, 1.0 - smoothstep(rad * 0.7, rad, length(g - p))); } }
	COLOR = vec4(t, dry, 0.0, smoothstep(0.30, 0.52, t));
}
