shader_type spatial;
// лунное сияние поверх машины и зверя
render_mode fog_disabled, unshaded, blend_add, depth_draw_never;
void fragment() { float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6); float s = 0.5 + 0.5 * sin(TIME * 9.0 + VERTEX.y * 7.0); ALBEDO = mix(vec3(0.45, 0.6, 1.0), vec3(1.0, 0.92, 0.6), s) * (0.22 + f * 1.3); }
