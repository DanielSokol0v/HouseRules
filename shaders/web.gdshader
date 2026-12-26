shader_type spatial;
// паутина в углу: радиальные нити и провисающие кольца, рвётся по шуму
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float seed = 0.0; global uniform float mood; global uniform float flash;
float h1(float x) { return fract(sin(x * 91.7 + seed * 13.1) * 43758.5); }
void vertex() { VERTEX.z += 0.02 * sin(TIME * 0.9 + UV.x * 4.0 + seed) * UV.x * UV.y; }
void fragment() {
	vec2 p = vec2(UV.x, UV.y); float r = length(p), a = atan(p.y, p.x) / 1.5708 * 7.0; float i = floor(a), f = fract(a); float aa = fwidth(r) * 1.2; float ra = abs(f - 0.5); float ray = 1.0 - smoothstep(0.0, 1.0, (0.5 - ra) * 1.5708 / 7.0 * r / (0.0025 + aa * 0.5));
	float sag = r + 0.055 * r * (1.0 - 4.0 * ra * ra); float k = sag * 9.0 + h1(i) * 0.25; float ring = 1.0 - smoothstep(0.0, 1.0, abs(fract(k) - 0.5) / (9.0 * (0.002 + aa * 0.5))); ring *= step(0.28, h1(i * 7.0 + floor(k)));
	float w = max(ray, ring * 0.8) * (1.0 - smoothstep(0.70 + 0.28 * h1(i + 3.0), 0.72 + 0.28 * h1(i + 3.0), r)); ALBEDO = mix(vec3(0.42, 0.40, 0.50), vec3(0.42, 0.60, 0.62), mood) + flash; ALPHA = w * 0.55;
}
