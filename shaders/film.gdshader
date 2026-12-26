shader_type canvas_item;
// кинокадр: тёплые света и холодные тени, виньетка, лёгкое зерно, цвет чуть расходится к краям; dread 0..1 сжимает кадр, когда рядом страшное
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear; uniform float dread = 0.0; uniform float grain = 0.030; uniform float dead = 0.0;
float h(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
void fragment() {
	vec2 u = SCREEN_UV; vec2 c = u - 0.5; float r2 = dot(c, c); vec2 s = c * r2 * (0.010 + 0.030 * dread);
	vec3 a = vec3(texture(screen, u + s).r, texture(screen, u).g, texture(screen, u - s).b);
	float l = dot(a, vec3(0.299, 0.587, 0.114)); a = mix(vec3(l), a, 0.86 - 0.35 * dread - 0.6 * dead);
	a *= mix(vec3(0.86, 0.96, 1.16), vec3(1.07, 1.0, 0.90), smoothstep(0.03, 0.45, l)); a = mix(a, a * vec3(0.7, 1.05, 0.95), dead);
	a *= 1.0 - smoothstep(0.10, 0.62, r2 * (1.0 + 0.8 * dread)) * (0.62 + 0.3 * dread);
	a += (h(FRAGCOORD.xy + fract(TIME) * vec2(913.0, 577.0)) - 0.5) * grain * (1.0 - 0.6 * l); COLOR = vec4(a, 1.0);
}
