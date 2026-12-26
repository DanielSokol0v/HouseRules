shader_type spatial;
render_mode unshaded;
global uniform float mood; global uniform float power; uniform float gain = 5.0; varying float hh; varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; hh = UV.y; }
void fragment() { float f = 0.85 + 0.15 * sin(TIME * 13.0 + wp.x * 9.0 + wp.z * 7.0) * sin(TIME * 7.3 + wp.z * 5.0); vec3 w = vec3(1.0, 0.55, 0.18), d = vec3(0.12, 1.0, 0.62); ALBEDO = mix(w * power, d * 0.8, mood) * gain * f; }
