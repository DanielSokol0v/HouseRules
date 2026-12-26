shader_type spatial;
// бегущие стрелки на ускорителях и трамплинах
render_mode unshaded, cull_disabled;
uniform vec3 color : source_color = vec3(0.3, 1.0, 0.55); uniform vec3 back : source_color = vec3(0.04, 0.02, 0.09); uniform float rep = 3.0; uniform float speed = 1.6;
void fragment() { float x = abs(UV.x - 0.5) * 2.0; float v = fract(UV.y * rep + x * 0.55 - TIME * speed * -1.0); float k = smoothstep(0.0, 0.08, v) * smoothstep(0.55, 0.45, v) * smoothstep(0.98, 0.86, x); ALBEDO = mix(back, color * 1.9, k) + color * 0.8 * smoothstep(0.90, 0.97, x); }
