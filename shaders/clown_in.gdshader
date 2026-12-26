shader_type spatial;
// зубы, дёсны и язык клоуна: влажный блеск
render_mode depth_prepass_alpha;
uniform float show = 1.0;
void fragment() { vec3 c = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)); ALBEDO = c; ROUGHNESS = 0.16; SPECULAR = 0.6; EMISSION = c * 0.10; ALPHA = show; }
