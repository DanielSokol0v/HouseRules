shader_type canvas_item;
// безумие на экране: края чернеют и ползут, краски уходят в чёрное, белое и красное. Без резких вспышек
uniform sampler2D scr : hint_screen_texture, filter_linear_mipmap, repeat_disable; uniform sampler2D noise : repeat_enable, filter_linear_mipmap; uniform float lv = 0.0; uniform float own = 0.0;
void fragment() {
	vec2 p = SCREEN_UV - 0.5; float r = length(p * vec2(1.0, 0.85)); float an = atan(p.y, p.x); float n = texture(noise, vec2(an * 0.48 + TIME * 0.02, r * 0.5 - TIME * 0.05)).r; float k = lv * 0.15 + own * 0.6;
	float w = smoothstep(0.18, 0.75, r) * k; float tw = own * 0.05 * sin(TIME * 1.6) * smoothstep(0.1, 0.7, r); vec2 q = mat2(vec2(cos(tw), sin(tw)), vec2(-sin(tw), cos(tw))) * p; q *= 1.0 - 0.03 * k * sin(TIME * 2.3) * r; q += vec2(sin(q.y * 14.0 + TIME * 2.0), cos(q.x * 12.0 - TIME * 1.7)) * 0.006 * w; q *= 1.0 - 0.05 * own;
	vec2 u = clamp(q + 0.5, 0.001, 0.999); float ca = 0.006 * w; vec3 c = vec3(textureLod(scr, u + p * ca, 0.0).r, textureLod(scr, u, 0.0).g, textureLod(scr, u - p * ca, 0.0).b); float g = dot(c, vec3(0.3, 0.55, 0.15)); float red = smoothstep(0.10, 0.42, c.r - max(c.g, c.b)); vec3 bw = mix(vec3(smoothstep(0.06, 0.75, g)) * vec3(1.0, 0.95, 0.90), vec3(1.0, 0.07, 0.08) * (0.25 + g * 1.7), red);
	c = mix(c, bw, clamp(own * 0.45 + lv * 0.08, 0.0, 0.5)); float ink = smoothstep(0.62, 0.95, r + (n - 0.5) * 0.45 + k * 0.10) * clamp(k * 1.6, 0.0, 1.0); c = mix(c, vec3(0.05, 0.0, 0.01), ink * 0.92); COLOR = vec4(c, 1.0);
}
