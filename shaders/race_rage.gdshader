shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never;
// безумие накрыло гонщика: красный кант и чёрные полосы ползут по машине
void vertex() { VERTEX += NORMAL * 0.004; }
void fragment() { float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2); vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz; float s = smoothstep(0.62, 0.72, sin(w.y * 22.0 + sin(w.x * 9.0 + TIME * 5.0) * 1.6 - TIME * 9.0) * 0.5 + 0.5); ALBEDO = mix(vec3(1.4, 0.04, 0.05), vec3(0.03, 0.0, 0.01), s * (1.0 - f)); ALPHA = clamp(f * 0.9 + s * 0.35, 0.0, 0.9); }
