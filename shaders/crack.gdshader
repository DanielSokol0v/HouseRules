shader_type spatial;
// пол трескается, в трещинах зелёный свет, посередине дыра, из которой лезет рука
render_mode fog_disabled, unshaded, blend_premul_alpha, depth_draw_never, shadows_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap; instance uniform float grow = 0.0; instance uniform float hole = 0.0; instance uniform float seed = 0.0; instance uniform float fade = 1.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); vec2 w = p + (vec2(texture(noise, p * 0.35 + seed).r, texture(noise, p * 0.35 + seed + 0.5).r) - 0.5) * 0.75 * r + (vec2(texture(noise, p * 1.9 + seed).r, texture(noise, p * 1.9 + seed + 0.3).g) - 0.5) * 0.09; float a = atan(w.y, w.x) / 6.2831 + 0.5; float n = 7.0; float id = floor(a * n); float h = fract(sin(id * 12.98 + seed * 91.0) * 43758.5); float x = abs(fract(a * n) - 0.35 - 0.3 * h); float wd = 6.2831 * r / n; float len = grow * (0.45 + 0.55 * h);
	float line = smoothstep(1.0, 0.3, x * wd / (0.028 * max(0.0, 1.0 - r / max(len, 0.01)) + 0.001)) * step(r, len); float x2 = abs(fract(a * n * 2.0 + r * 1.7 + h) - 0.5); float l2 = smoothstep(1.0, 0.2, x2 * wd * 0.5 / (0.012 * max(0.0, 1.0 - r / max(len * 0.8, 0.01)) + 0.001)) * step(0.28, r) * step(r, len * 0.8); float cr = max(line, l2 * 0.8);
	float edge = 0.30 * hole * (0.8 + 0.5 * texture(noise, vec2(a * 1.0, seed)).r); float hl = smoothstep(edge + 0.015, edge - 0.015, r); vec3 g = vec3(0.12, 1.0, 0.45); float pulse = 0.75 + 0.25 * sin(TIME * 9.0 + seed * 20.0); float dep = smoothstep(edge, 0.0, r);
	vec3 e = g * (cr * (1.0 - hl) * 0.75 * smoothstep(1.1, 0.2, r / max(grow, 0.01)) + hl * dep * dep * 0.16 + smoothstep(0.10, 0.0, abs(r - edge)) * hole * 0.35) * pulse + g * exp(-r * 4.0) * 0.25 * grow * pulse * (1.0 - r); ALBEDO = e * fade; ALPHA = clamp(hl * 0.97 + cr * 0.95, 0.0, 1.0) * fade;
}
