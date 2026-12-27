shader_type spatial;
// след пули: камень, дерево, железо, ткань
render_mode blend_mix, depth_draw_never, shadows_disabled, specular_disabled;
uniform sampler2D noise : repeat_enable; instance uniform float kind = 0.0; instance uniform float seed = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float a = atan(p.y, p.x); float n = texture(noise, vec2(cos(a), sin(a)) * 0.12 + seed).r - 0.5; float r = length(p) * (1.0 + n * (kind == 2.0 ? 0.3 : 1.1));
	float hole = smoothstep(0.26, 0.16, r); float chip = smoothstep(kind == 2.0 ? 0.40 : 0.80, 0.25, r); float rays = kind == 1.0 ? smoothstep(0.35, 0.9, abs(sin(a * 2.0 + seed * 9.0))) * smoothstep(0.95, 0.3, r) * 0.5 : 0.0;
	vec3 c = kind == 1.0 ? vec3(0.50, 0.34, 0.20) : kind == 2.0 ? vec3(0.62, 0.62, 0.66) : kind == 3.0 ? vec3(0.2) : vec3(0.72, 0.66, 0.58); ALBEDO = mix(c, vec3(0.015), hole); ALPHA = max(hole * 0.95, max(chip * 0.55, rays)); ROUGHNESS = 0.9;
}
