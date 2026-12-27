shader_type spatial;
// мягкое облако: клочья из шума, края тают, у земли и у камеры растворяется
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
varying float sd; varying float vz;
float h(vec2 p) { uvec2 q = uvec2(ivec2(p + 4096.0)); uint x = q.x * 1597334677u ^ q.y * 3812015801u; x = (x ^ (x >> 15u)) * 2246822519u; x ^= x >> 13u; return float(x & 65535u) / 65535.0; }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float fb(vec2 p) { float s = 0.0; float a = 0.5; for (int i = 0; i < 5; i++) { s += a * n(p); p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 2.03 + 9.1; a *= 0.5; } return s; }
void vertex() {
	sd = INSTANCE_CUSTOM.x * 57.0; mat4 m = mat4(INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz), INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * m; vz = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float d = length(p); float f = fb(p * 1.7 + sd + TIME * 0.03); float a = smoothstep(0.20, 0.75, f * 1.25 + 0.30 - d * 0.95) * smoothstep(1.0, 0.55, d);
	float up = clamp(0.5 - p.y * 0.55 + (f - 0.5) * 0.9, 0.0, 1.0); ALBEDO = mix(vec3(0.60, 0.58, 0.76), vec3(1.0, 0.93, 0.84), up);
	vec4 w = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0); ALPHA = a * 0.62 * smoothstep(2.0, 16.0, vz) * clamp((-w.z / w.w - vz) / 9.0, 0.0, 1.0);
}
