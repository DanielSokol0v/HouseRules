shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 color : source_color = vec3(0.3, 1.0, 0.55); uniform float power_ = 1.0;
void fragment() { vec2 p = (UV - 0.5) * vec2(1.0, 1.8); float r = length(p), a = atan(p.y, p.x); float s = 0.5 + 0.5 * sin(a * 3.0 + 7.0 / (r + 0.15) - TIME * 5.0); float s2 = 0.5 + 0.5 * sin(a * 5.0 - 5.0 / (r + 0.2) + TIME * 3.0); vec3 c = color * (s * 0.9 + s2 * 0.4) * smoothstep(0.0, 0.5, r) + color * 0.12; c = mix(c, vec3(0.0), smoothstep(0.20, 0.02, r)); ALBEDO = c * power_ * 1.3; }
