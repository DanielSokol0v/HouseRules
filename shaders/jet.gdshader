shader_type spatial;
// струя фонтана: вода бежит вверх и опадает, высота задаётся масштабом узла, подсветка снизу
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap; uniform vec3 col : source_color = vec3(0.4, 0.8, 1.0); global uniform float power;
void fragment() { float n = texture(noise, vec2(UV.x * 0.8, UV.y * 1.3 + TIME * 1.7)).r * 0.6 + texture(noise, vec2(UV.x * 2.1 + 0.4, UV.y * 2.4 + TIME * 2.9)).r * 0.4; float h = 1.0 - UV.y; float e = 1.0 - pow(abs(dot(normalize(NORMAL), VIEW)), 0.7) * 0.4; float a = smoothstep(0.30, 0.62, n + 0.18 * (1.0 - h)) * smoothstep(1.0, 0.35, h) * e; ALBEDO = mix(col * 1.4, vec3(0.9), h * 0.55) * a * 0.55 * mix(0.15, 1.0, power); }
