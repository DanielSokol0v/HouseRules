shader_type spatial;
// лесное озеро ночью: мелкая рябь, лунная дорожка, у берега светлее и прозрачнее
render_mode specular_schlick_ggx, depth_draw_never;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap; uniform sampler2D depth_tex : hint_depth_texture, filter_nearest; uniform vec3 deep : source_color = vec3(0.012, 0.035, 0.060); uniform vec3 shallow : source_color = vec3(0.05, 0.12, 0.12); uniform vec3 sky_a : source_color = vec3(0.24, 0.27, 0.50); uniform vec3 moon = vec3(-0.45, 0.42, -0.79);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float h(vec2 p) { return texture(noise, p * 0.070 + TIME * vec2(0.010, 0.006)).r + 0.55 * texture(noise, p * 0.19 - TIME * vec2(0.013, 0.017)).r; }
void fragment() {
	vec2 p = wp.xz; float e = 0.12; float a = h(p); vec3 n = normalize(vec3(a - h(p + vec2(e, 0.0)), 0.30, a - h(p + vec2(0.0, e)))); NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float z = texture(depth_tex, SCREEN_UV).r; vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0); float gap = clamp(VERTEX.z - v.z / v.w, 0.0, 6.0); float sh = exp(-gap * 0.9);
	vec3 V = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz); vec3 r = reflect(-V, n); float f = 0.03 + 0.97 * pow(1.0 - clamp(dot(n, V), 0.0, 1.0), 5.0); float foam = smoothstep(0.45, 0.0, gap + (texture(noise, p * 0.6 + TIME * 0.02).r - 0.5) * 0.5);
	ALBEDO = mix(deep, shallow, sh); ROUGHNESS = 0.08; SPECULAR = 0.5; EMISSION = sky_a * f * (0.6 + 0.5 * r.y) + vec3(0.85, 0.88, 1.0) * pow(max(dot(r, normalize(moon)), 0.0), 260.0) * 2.4 + vec3(0.20, 0.26, 0.32) * foam * 0.45; ALPHA = clamp(1.0 - sh * 0.75 + f, 0.25, 1.0);
}
