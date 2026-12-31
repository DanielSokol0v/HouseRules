shader_type canvas_item;
// загаданная картинка: 0 крупная мозаика мельчает, 1 силуэт проявляется снизу вверх, 2 видно только круг, и он растёт
uniform float k = 0.0; uniform int how = 0;
void fragment() {
	vec2 u = UV; float n = floor(mix(5.0, 90.0, k * k)); vec4 c;
	if (how == 0) { c = texture(TEXTURE, k > 0.97 ? u : (floor(u * n) + 0.5) / n); }
	else if (how == 1) { c = texture(TEXTURE, u); float a = smoothstep(1.0 - k * 1.1, 1.03 - k * 1.1, u.y); c.rgb = mix(vec3(0.03, 0.02, 0.06), c.rgb, a); }
	else { c = texture(TEXTURE, u); vec2 o = vec2(0.5) + 0.30 * (1.0 - k) * vec2(sin(TIME * 0.7), cos(TIME * 0.9)); float r = mix(0.07, 0.75, k * k); c = mix(vec4(0.03, 0.02, 0.06, 1.0), c, smoothstep(r + 0.01, r, length(u - o))); }
	COLOR = c;
}
