// безумие Хохотуна: мир впереди закручивается, тянется и гнётся. Рядом с машиной всё на месте, поэтому физика не страдает. Та же формула в scripts/race/madness.gd
global uniform vec4 mad_c;   // центр и включено ли
global uniform vec4 mad_f;   // куда едем и закрутка
global uniform vec4 mad_b;   // изгиб вбок, вверх, растяжение, волна
global uniform vec4 mad_t;   // время, уровень безумия, дыхание стен, личное безумие
vec4 warp(vec3 p) {   // xyz новое место, w угол закрутки
	if (mad_c.w < 0.5) return vec4(p, 0.0);
	vec3 f = mad_f.xyz, r = normalize(cross(f, vec3(0.0, 1.0, 0.0))), u = cross(r, f), d = p - mad_c.xyz; float z = dot(d, f), x = dot(d, r), y = dot(d, u); float q = max(0.0, abs(z) - 9.0);
	float a = mad_f.w * q * q / (40.0 * (q + 40.0)), c = cos(a), s = sin(a), g = 1.0 + mad_t.z * sin(z * 0.16 - mad_t.x * 3.0) * min(q / 20.0, 1.0); vec2 v = vec2(x * c - y * s, x * s + y * c) * g;
	v += mad_b.xy * q * q / (q + 50.0); v.y += mad_b.w * sin(z * 0.09 - mad_t.x * 2.2) * min(q / 25.0, 1.0) * 3.0; z += sign(z) * q * mad_b.z; return vec4(mad_c.xyz + r * v.x + u * v.y + f * z, a);
}
vec3 warp_n(vec3 n, float a) { vec3 f = mad_f.xyz; return n * cos(a) - cross(f, n) * sin(a) + f * dot(f, n) * (1.0 - cos(a)); }
