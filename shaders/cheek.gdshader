shader_type spatial;
render_mode blend_mix, depth_draw_never;
uniform float blush = 0.55;
void fragment() { ALBEDO = vec3(1.0, 0.18, 0.2); ALPHA = blush * smoothstep(1.0, 0.1, length(UV - 0.5) * 2.0); ROUGHNESS = 0.9; }
