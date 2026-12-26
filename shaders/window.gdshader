shader_type spatial;
// ночное окно: луна в тучах, ромбы переплёта, стекающие капли, молния
render_mode unshaded;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap; global uniform float mood; global uniform float flash; varying vec3 wp; void vertex() { wp = VERTEX; }
void fragment() {
	float s = wp.x + wp.z; vec2 d1 = vec2((wp.y + s) * 2.2, (wp.y - s) * 2.2); float lead = min(abs(fract(d1.x) - 0.5), abs(fract(d1.y) - 0.5)); vec2 cell = floor(d1 + 0.5); float tone = 0.88 + 0.24 * fract(sin(dot(cell, vec2(12.9, 78.2))) * 43758.5);
	vec3 dir = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz - INV_VIEW_MATRIX[3].xyz); vec2 sk = vec2(atan(dir.x, dir.z), dir.y); float cl = texture(noise, sk * vec2(0.5, 1.1) + vec2(TIME * 0.004, 0.0)).r; vec2 md = vec2(sin((sk.x - 1.35) * 1.0), sk.y - 0.40); float m = length(md); float moon = (1.0 - smoothstep(0.10, 0.115, m)) * (0.8 + 0.3 * cl) + exp(-m * 5.0) * 0.45;
	vec3 night = mix(vec3(0.035, 0.055, 0.17), vec3(0.09, 0.13, 0.38), smoothstep(0.35, 0.75, cl)) * (1.0 + 0.4 * mood); vec3 c = night + vec3(0.85, 0.92, 1.0) * moon * (0.45 + 0.55 * (1.0 - smoothstep(0.45, 0.7, cl)));
	vec2 dr = vec2(s * 14.0, wp.y * 1.6 + TIME * (0.35 + 0.3 * fract(sin(floor(s * 14.0) * 7.7) * 437.5))); float h = fract(sin(dot(floor(dr), vec2(41.3, 17.9))) * 9437.1); float drop = step(0.62, h) * smoothstep(0.30, 0.05, abs(fract(dr.x) - 0.5)) * smoothstep(0.0, 0.7, fract(dr.y)) * smoothstep(1.0, 0.9, fract(dr.y));
	c = c * tone + vec3(0.10, 0.14, 0.24) * drop; c += vec3(0.75, 0.82, 1.0) * flash * (1.2 + cl * 1.6); ALBEDO = c * mix(0.10, 1.0, smoothstep(0.02, 0.05, lead)) * 1.5;
}
