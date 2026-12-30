shader_type spatial;
// взрывная волна: стенка сжатого воздуха, гнёт картинку за собой и светится по краю
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D scr : hint_screen_texture, repeat_disable, filter_linear_mipmap; uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float t = 0.0; varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	float n = texture(noise, vec2(atan(lp.z, lp.x) * 0.95, lp.y * 1.4 - t * 0.7)).r; float e = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.2); float low = smoothstep(0.55, 0.0, abs(lp.y)); float k = (1.0 - t) * (0.25 + 0.75 * low);
	vec3 c = textureLod(scr, SCREEN_UV - NORMAL.xy * 0.045 * k * (0.4 + e), 0.0).rgb;
	ALBEDO = c + vec3(2.4, 0.85, 0.35) * k * (e * 0.55 + low * smoothstep(0.42, 0.75, n) * 0.35); ALPHA = clamp(k * 2.2, 0.0, 1.0) * smoothstep(0.0, 0.06, 1.0 - t);
}
