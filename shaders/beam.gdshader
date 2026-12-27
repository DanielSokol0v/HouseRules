shader_type spatial;
// луч прожектора: ярче у стекла, тает к краям и вниз
render_mode fog_disabled, unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
instance uniform vec4 col : source_color = vec4(1.0);
void fragment() { float e = abs(dot(normalize(NORMAL), VIEW)); ALBEDO = col.rgb * col.a * pow(1.0 - UV.y * 2.0 + 0.0 > 0.0 ? 1.0 - UV.y * 2.0 : 0.0, 1.4) * smoothstep(0.0, 0.8, e); }
