shader_type spatial;
// дом: свет заранее просчитан в двух настроениях (карта или вершины), рельеф и блики от него считаются здесь, живые лампы ложатся сверху
render_mode specular_schlick_ggx;
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D nrm : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D orm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D lm_warm : filter_linear; uniform sampler2D lm_dark : filter_linear;
uniform sampler2D grime : repeat_enable, filter_linear_mipmap; uniform float age = 1.0; uniform float deep = 0.30;   // age: следы времени, deep: насколько тень проваливается в темноту
uniform bool mapped = false; uniform bool baked = true; uniform vec3 tint : source_color = vec3(1.0); uniform float rough = 0.6; uniform float metal = 0.0; uniform float bump = 1.0; uniform vec3 lamp = vec3(0.0, 5.6, 2.0); uniform bool over = false;   // over: в комнатах без общей люстры рельеф читается светом над головой зрителя
global uniform float mood; global uniform float power; global uniform float flash;
varying vec3 lw; varying vec3 ld; varying vec3 wp;
void vertex() { lw = CUSTOM0.rgb; ld = CUSTOM1.rgb; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 n0 = NORMAL; vec3 m = texture(orm, UV).rgb; vec3 a = texture(tex, UV).rgb * tint;
	vec3 p1 = dFdx(VERTEX), p2 = dFdy(VERTEX); vec2 u1 = dFdx(UV), u2 = dFdy(UV); vec3 q1 = cross(p2, n0), q2 = cross(n0, p1); vec3 T = q1 * u1.x + q2 * u2.x, B = q1 * u1.y + q2 * u2.y; float iv = inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-20));
	vec3 tn = texture(nrm, UV).xyz * 2.0 - 1.0; tn.xy *= bump; tn.z = sqrt(max(0.0, 1.0 - dot(tn.xy, tn.xy))); vec3 n = normalize(mat3(T * iv, -B * iv, n0) * tn); NORMAL = n;
	float r = clamp(rough + (0.5 - m.g) * 0.55 * (1.0 - rough * 0.6), 0.06, 1.0);
	vec3 wn = abs((INV_VIEW_MATRIX * vec4(n0, 0.0)).xyz); vec2 gu = wn.y > 0.6 ? wp.xz : vec2(wp.x + wp.z, wp.y); float g1 = texture(grime, gu * 0.075).r, g2 = texture(grime, gu * vec2(0.41, 0.17) + 0.37).r; float gr = smoothstep(0.30, 0.66, g1 * 0.6 + g2 * 0.4);
	a *= mix(1.0, mix(0.60, 1.05, gr), age); r = clamp(r + (0.45 - gr) * 0.30 * age, 0.06, 1.0); if (wn.y < 0.5) a *= mix(1.0, 0.62 + 0.38 * smoothstep(0.0, 0.8, wp.y + g2 * 0.5), age * step(-0.1, wp.y));
	ALBEDO = a; ROUGHNESS = r; METALLIC = metal; AO = m.r; AO_LIGHT_AFFECT = 0.7; SPECULAR = 0.5;
	if (baked) {
		vec3 W = lw, D = ld; if (mapped) { W = texture(lm_warm, UV2).rgb; D = texture(lm_dark, UV2).rgb; }
		vec3 l = mix(W * power, D, mood); float q = dot(l, vec3(0.3, 0.59, 0.11)); l *= 1.30 * q / (q + deep) + 0.05; l = l / (1.0 + max(l.r, max(l.g, l.b)) * 0.10) + vec3(dot(D, vec3(0.1, 0.2, 0.7))) * vec3(0.75, 0.85, 1.1) * flash * 3.0; vec3 L = normalize((VIEW_MATRIX * vec4(over ? CAMERA_POSITION_WORLD + vec3(0.0, 1.5, 0.0) : lamp, 1.0)).xyz - VERTEX); float base = max(dot(n0, L), 0.0);
		float rel = clamp((max(dot(n, L), 0.0) + 0.35) / (base + 0.35), 0.35, 1.8); vec3 H = normalize(L + VIEW); float e = 2.0 / (r * r * r * r + 0.002); float sp = pow(max(dot(n, H), 0.0), e) * min((e + 8.0) * 0.03, 6.0);
		vec3 f0 = mix(vec3(0.04), a, metal); EMISSION = a * (1.0 - metal * 0.55) * l * rel * m.r + f0 * l * sp * step(0.02, base);
	}
}
