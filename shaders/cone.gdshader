shader_type spatial;
// луч прожектора: плотнее у лампы, тает к полу и по краям
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 col : source_color = vec3(1.0, 0.85, 0.6); uniform float gain = 0.10;
void fragment() { float e = abs(dot(normalize(NORMAL), normalize(VIEW))); ALBEDO = col; ALPHA = gain * pow(e, 1.6) * smoothstep(1.0, 0.0, UV.y * 1.02) ; }
