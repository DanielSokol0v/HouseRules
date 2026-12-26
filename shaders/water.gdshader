shader_type spatial;
// болотная вода: рябь, тина, светящиеся пузыри
render_mode specular_schlick_ggx, cull_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap; uniform vec3 deep : source_color = vec3(0.02, 0.09, 0.08); uniform vec3 slime : source_color = vec3(0.16, 0.34, 0.10); uniform vec3 glow : source_color = vec3(0.2, 1.0, 0.5);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz; float t = TIME; float a = texture(noise, p * 0.05 + t * 0.008).r, b = texture(noise, p * 0.09 - t * 0.011).r; vec2 g = vec2(texture(noise, p * 0.09 - t * 0.011 + vec2(0.01, 0.0)).r - b, texture(noise, p * 0.09 - t * 0.011 + vec2(0.0, 0.01)).r - b) * 2.2; NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(-g.x, 1.0, -g.y)), 0.0)).xyz);
	float s = smoothstep(0.52, 0.60, texture(noise, p * 0.035).r * 0.65 + a * 0.35); ALBEDO = mix(deep, slime * (0.6 + b), s); ROUGHNESS = mix(0.06, 0.75, s); SPECULAR = 0.6; vec2 c = p * 0.35; vec2 i = floor(c); float h = fract(sin(dot(i, vec2(12.9, 78.2))) * 43758.5); float r = fract(t * 0.25 + h); float d = length(fract(c) - 0.5 - (vec2(h, fract(h * 17.0)) - 0.5) * 0.5); EMISSION = glow * step(0.8, h) * (1.0 - r) * smoothstep(0.03, 0.0, abs(d - r * 0.28)) * 0.7;
}
