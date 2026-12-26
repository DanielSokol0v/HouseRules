shader_type spatial;
// язычок свечи: яркая середина, прозрачный край, синеватый низ, дрожит на сквозняке
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
global uniform float mood; global uniform float power; uniform float gain = 5.0; varying float ph;
void vertex() { vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; ph = floor(w.x * 3.0) * 1.7 + floor(w.z * 3.0) * 2.3; float hh = clamp(1.0 - UV.y, 0.0, 0.2); float k = hh * hh * 14.0; VERTEX.x += (sin(TIME * 5.0 + ph) + 0.6 * sin(TIME * 13.0 + ph * 2.0)) * 0.012 * k; VERTEX.z += sin(TIME * 6.1 + ph * 1.3) * 0.010 * k; }
void fragment() {
	float nv = clamp(dot(NORMAL, VIEW), 0.0, 1.0); float f = 0.88 + 0.12 * sin(TIME * 13.0 + ph) * sin(TIME * 7.3 + ph * 2.0); vec3 warm = mix(vec3(1.0, 0.32, 0.05), vec3(1.0, 0.86, 0.52), pow(nv, 1.4)), dead = mix(vec3(0.04, 0.75, 0.42), vec3(0.72, 1.0, 0.86), pow(nv, 1.4));
	ALBEDO = mix(warm * power, dead * 0.85, mood) * gain * f * pow(nv, 1.6);
}
