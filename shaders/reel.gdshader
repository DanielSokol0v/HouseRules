shader_type spatial;
// барабан автомата: лента из 16 символов на цилиндре
render_mode unshaded;
uniform sampler2D syms : source_color, filter_linear_mipmap; uniform int strip[16]; uniform int row = 0; uniform float at = 0.0; uniform float blur = 0.0; uniform float glow = 1.0; global uniform float power;
void fragment() {
	float y = (UV.y - 0.5) * 2.0; float a = asin(clamp(y * 0.92, -1.0, 1.0)); float s = at + a * 0.78 + 0.5; vec3 c = vec3(0.0); for (int i = 0; i < 4; i++) { float q = s + (float(i) - 1.5) * 0.22 * blur; int k = ((int(floor(q)) % 16) + 16) % 16; vec2 uv = (vec2(float(strip[k]), float(row)) + vec2(UV.x * 0.96 + 0.02, fract(q) * 0.96 + 0.02)) / vec2(5.0, 3.0); c += textureLod(syms, uv, 1.0).rgb * 0.25; }
	ALBEDO = c * (0.28 + 0.72 * cos(a)) * glow * mix(0.35, 1.0, power);
}
