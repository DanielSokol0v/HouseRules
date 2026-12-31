shader_type spatial;
// волосы девушки: пряди с тонкими штрихами вдоль, блик полосой поперёк прядей. UV.x поперёк (целая часть: номер пряди), UV.y вдоль в метрах
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap_anisotropic; uniform vec3 aura : source_color = vec3(0.35, 0.95, 1.0); uniform vec3 tips : source_color = vec3(1.0); uniform float show = 1.0;
float ign(vec2 p) { return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715)))); }
void fragment() {
	if (show < 0.995 && ign(floor(FRAGCOORD.xy)) > show) discard;
	float s = texture(noise, vec2(UV.x * 0.37, UV.y * 0.35)).r, q = texture(noise, vec2(UV.x * 1.3 + 0.3, UV.y * 0.6)).r; float st = clamp((s * 0.6 + q * 0.4 - 0.5) * 2.2, -1.0, 1.0);
	vec3 T = normalize(TANGENT + vec3(1e-5)), B = cross(NORMAL, T), N = normalize(NORMAL + B * st * 0.45 + vec3(1e-5)); if (!FRONT_FACING) N = -N; NORMAL = N;
	vec3 c = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)); c = mix(c, tips, smoothstep(0.30, 0.62, UV.y) * 0.45); c *= 0.86 + 0.34 * st;
	vec3 up = normalize((VIEW_MATRIX * vec4(0.15, 1.0, 0.0, 0.0)).xyz); vec3 h = normalize(VIEW + up * 1.1); float th = dot(normalize(T + N * st * 0.22), h); float band = pow(sqrt(max(0.0, 1.0 - th * th)), 90.0) * smoothstep(-0.1, 0.5, dot(N, VIEW));
	float f = pow(1.0 - clamp(dot(N, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = c; ROUGHNESS = 0.46 - 0.10 * st; SPECULAR = 0.35; EMISSION = aura * f * 0.32 + c * 0.10 + mix(c, vec3(1.0), 0.5) * band * 0.16; BACKLIGHT = c * 0.25;
}
