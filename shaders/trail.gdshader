shader_type spatial;
// след клинка
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D noise : repeat_enable; uniform vec3 tone : source_color = vec3(1.0, 0.86, 0.62);
void fragment() { float e = clamp(UV.y, 0.0, 1.0); float u = clamp(UV.x, 0.0, 1.0); float a = u * u * smoothstep(0.0, 0.9, e) * (0.55 + 0.45 * smoothstep(0.75, 1.0, e)); a *= 0.75 + 0.5 * texture(noise, vec2(UV.x * 0.3, UV.y * 0.8)).r; ALBEDO = mix(tone, vec3(1.0), pow(e, 6.0)) * a * 0.75; }
