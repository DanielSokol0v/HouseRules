shader_type spatial;
render_mode unshaded;
uniform float lit = 0.0; uniform float dead = 0.0; varying vec3 wp; void vertex() { wp = VERTEX; }
void fragment() { vec3 id = floor(wp / vec3(2.6, 3.6, 4.0)); float h = fract(sin(dot(id, vec3(12.9, 78.2, 37.7))) * 43758.5); float on = smoothstep(h, h + 0.02, lit * 1.05) * (0.86 + 0.14 * sin(TIME * (3.0 + h * 9.0) + h * 40.0));
	vec3 w = mix(vec3(1.0, 0.55, 0.16), vec3(0.25, 1.0, 0.55), dead); ALBEDO = mix(vec3(0.03, 0.05, 0.11), w * 2.2, on); }
