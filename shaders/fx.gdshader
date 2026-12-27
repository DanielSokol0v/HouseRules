shader_type spatial;
// частицы: 0 искра-росчерк вдоль полёта, 1 пламя, 2 дым и пыль, 3 звезда, 4 мягкая точка. Мягко гаснут у земли, а не режутся об неё
render_mode fog_disabled, unshaded, blend_premul_alpha, depth_draw_never, shadows_disabled, cull_disabled, skip_vertex_transform;
uniform int kind = 0; uniform sampler2D noise : repeat_enable, filter_linear_mipmap; uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
varying flat float seed; varying flat float life; varying float vz;
void vertex() {
	seed = fract(sin(float(INSTANCE_ID) * 12.9898) * 43758.5); life = INSTANCE_CUSTOM.y; vec3 c = MODEL_MATRIX[3].xyz; float s = length(MODEL_MATRIX[0].xyz); vec3 w;
	if (kind == 0) { vec3 ax = normalize(MODEL_MATRIX[1].xyz); vec3 x = normalize(cross(ax, CAMERA_POSITION_WORLD - c) + vec3(1e-5)); w = c + x * VERTEX.x * s + ax * VERTEX.y * s; }
	else { float a = INSTANCE_CUSTOM.x + seed * 6.28 * float(kind != 3); vec2 q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy; w = c + (INV_VIEW_MATRIX[0].xyz * q.x + INV_VIEW_MATRIX[1].xyz * q.y) * s; }
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz; vz = VERTEX.z; NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0; vec3 c = COLOR.rgb; float a = COLOR.a; vec3 o; float al = 0.0;
	if (kind == 0) { float y = p.y * 0.5 + 0.5; float w = exp(-p.x * p.x * 9.0) * smoothstep(0.0, 0.25, y) * smoothstep(1.0, 0.35, y); float h = exp(-p.x * p.x * 60.0) * smoothstep(1.0, 0.5, y) * smoothstep(0.0, 0.1, y); o = (c * w + vec3(1.0) * h * 0.8) * a; }
	else if (kind == 1) { float n = texture(noise, UV * 0.42 + seed * 7.0 + vec2(0.0, life * 0.35)).r; float d = 1.0 - length(p); float m = smoothstep(0.0, 0.30, d * 1.15 + (n - 0.5) * 2.2 - life * 0.95) * smoothstep(0.0, 0.2, d); float core = smoothstep(0.35, 0.95, d + (n - 0.5) * 1.6 - life * 1.1); o = (c * vec3(0.9, 0.55, 0.4) + mix(c, vec3(1.0, 0.95, 0.8) * max(c.r, max(c.g, c.b)), 0.6) * core * 1.6) * m * a; al = m * a * (0.25 + 0.4 * life); }
	else if (kind == 2) { float n = texture(noise, UV * 0.36 + seed * 5.0 + life * 0.08).r; float n2 = texture(noise, UV * 0.36 + seed * 5.0 + life * 0.08 + vec2(0.03, -0.05)).r; float d = 1.0 - length(p); float m = smoothstep(0.05, 0.6, d + (n - 0.5) * 1.5 - life * 0.35) * smoothstep(0.0, 0.25, d); float sh = clamp(0.62 - p.y * 0.18 + (n - n2) * 5.0, 0.25, 1.25); al = m * a; o = c * sh * al; }
	else if (kind == 3) { vec2 q = abs(p); float s = 0.018 / (q.x * q.y * 3.0 + 0.018 + dot(p, p) * 0.10); s *= smoothstep(1.0, 0.3, length(p)); float tw = 0.6 + 0.4 * sin(TIME * 22.0 + seed * 40.0); o = (c + vec3(0.6) * smoothstep(0.5, 1.0, s)) * s * tw * a * 1.4; }
	else { float d = max(0.0, 1.0 - length(p)); o = c * d * d * a * 1.3; }
	float z = texture(depth_tex, SCREEN_UV).r; vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0); float gap = vz - v.z / v.w; float f = kind == 0 ? 1.0 : clamp(gap / (kind == 2 ? 0.5 : 0.22), 0.0, 1.0); f *= smoothstep(0.35, 1.3, -vz);
	ALBEDO = o * f; ALPHA = al * f;
}
