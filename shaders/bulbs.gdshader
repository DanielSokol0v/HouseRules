shader_type spatial;
// лампочки вывесок: огонь бежит по цепочке
render_mode unshaded;
uniform vec3 col : source_color = vec3(1.0, 0.75, 0.35); uniform float gap = 4.0; uniform float speed = 7.0; uniform float boost = 1.0; global uniform float power; varying float k;
void vertex() { float n = float(INSTANCE_ID); k = smoothstep(gap - 1.6, gap - 0.4, mod(n - floor(TIME * speed), gap)); }
void fragment() { ALBEDO = mix(col * 0.55, col * 2.6 + 0.35, max(k, boost - 1.0)) * mix(0.04, 1.0, power); }
