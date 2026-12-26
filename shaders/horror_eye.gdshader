shader_type spatial;
render_mode unshaded;
uniform float burn = 1.0;
void fragment() { float r = length(UV - 0.5) * 2.0; vec3 c = mix(vec3(1.0, 0.75, 0.35) * 3.0, vec3(1.0, 0.10, 0.02) * 2.2, smoothstep(0.05, 0.35, r)); ALBEDO = mix(c, vec3(0.05, 0.0, 0.0), smoothstep(0.60, 0.95, r)) * burn; }
