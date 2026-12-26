shader_type spatial;
render_mode unshaded;
global uniform float mood; uniform float flash = 0.0; varying vec3 wp; void vertex() { wp = VERTEX; }
void fragment() { float g = smoothstep(4.0, 9.0, wp.y); float dia = 0.75 + 0.25 * step(0.06, min(abs(fract((wp.y + wp.z + wp.x) * 2.2) - 0.5), abs(fract((wp.y - wp.z - wp.x) * 2.2) - 0.5))); ALBEDO = mix(vec3(0.10, 0.17, 0.42), vec3(0.22, 0.26, 0.85), mood) * (0.7 + 0.9 * g) * dia * 1.4 + vec3(0.8, 0.85, 1.0) * flash * 3.0; }
