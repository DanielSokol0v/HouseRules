shader_type spatial;
// тень падающего ножа: темнеет и сужается к удару, края мигают красным
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled; uniform float k = 0.0; uniform float seed = 0.0;
void fragment() { float y = abs(UV.y - 0.5) * 2.0; float x = abs(UV.x - 0.5) * 2.0; float w = mix(1.0, 0.45, k); float in_ = smoothstep(w, w * 0.6, y) * smoothstep(1.0, 0.93, x); float ed = smoothstep(0.10, 0.03, abs(y - w * 0.88)) * step(0.35, fract(UV.x * 9.0)) * smoothstep(1.0, 0.95, x); float bl = 0.5 + 0.5 * sin(TIME * mix(6.0, 22.0, k)); ALBEDO = mix(vec3(0.02, 0.0, 0.03), vec3(2.2, 0.15, 0.05), ed * bl); ALPHA = clamp(in_ * 0.62 * k + ed * bl * 0.9 * smoothstep(0.0, 0.15, k), 0.0, 1.0) * step(0.001, k); }
