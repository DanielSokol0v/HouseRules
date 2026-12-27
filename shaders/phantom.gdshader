shader_type spatial;
// призрачное: просвечивает насквозь, светится по краям, внутри течёт туман, низ растворяется
render_mode fog_disabled, blend_premul_alpha, depth_draw_never, cull_back, unshaded, shadows_disabled;
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap; uniform sampler2D grime : repeat_enable, filter_linear_mipmap; uniform vec3 tint : source_color = vec3(0.55, 1.0, 0.85); uniform float gain = 1.0; uniform float dens = 1.0;
instance uniform vec3 pull : instance_index(0) = vec3(0.0);
varying vec3 lp; varying float ao;
void vertex() { float w = CUSTOM0.r, ph = CUSTOM0.g * 40.0; ao = CUSTOM1.r; lp = VERTEX; VERTEX += (pull * 0.9 + vec3(sin(TIME * 2.3 + ph), 0.4 * sin(TIME * 3.1 + ph), sin(TIME * 1.9 + ph)) * 0.12) * w; VERTEX += NORMAL * 0.012 * sin(TIME * 2.6 + lp.z * 7.0 + lp.y * 9.0); }
void fragment() {
	float l = dot(texture(tex, UV).rgb, vec3(0.4, 0.4, 0.2)); float f = pow(1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 1.7);
	float m = texture(grime, lp.zy * vec2(0.45, 0.6) + vec2(TIME * 0.10, -TIME * 0.06)).r * 0.6 + texture(grime, lp.zy * 1.3 + vec2(-TIME * 0.07, TIME * 0.09) + lp.x).r * 0.4; m = smoothstep(0.34, 0.66, m);
	float low = smoothstep(-0.05, 0.55, lp.y + (m - 0.5) * 0.35); float wood = smoothstep(0.05, 0.45, l); float g = (0.10 + 0.22 * m + 0.16 * wood * ao + 1.05 * f) * mix(0.25, 1.0, low) * gain * (0.94 + 0.06 * sin(TIME * 7.0));
	vec3 c = mix(tint * vec3(0.35, 0.75, 0.9), mix(tint, vec3(1.0), 0.45), clamp(f + m * 0.25, 0.0, 1.0)); ALBEDO = c * g * 0.85; ALPHA = clamp((0.20 + 0.18 * m + 0.35 * f) * dens, 0.0, 0.8) * mix(0.35, 1.0, low);
}
