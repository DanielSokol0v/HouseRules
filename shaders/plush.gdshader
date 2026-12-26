shader_type spatial;
// зверь: мех, ткань и глянец (UV.x ткань, UV.y глянец), рельеф ворса и плетения, пушистый край
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D fuzz : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 glow : source_color = vec4(0.0);
varying vec3 op; varying vec3 on;
void vertex() { op = VERTEX; on = NORMAL; }
// мягкий короткий ворс: рельеф берётся из уменьшающихся копий текстуры, поэтому вдали он гаснет сам, без ряби и грязи
vec3 bumpn(vec2 uv, float e) { float h = texture(fuzz, uv).r; return vec3(texture(fuzz, uv + vec2(e, 0.0)).r - h, texture(fuzz, uv + vec2(0.0, e)).r - h, h); }
void fragment() {
	vec3 w = pow(abs(on), vec3(4.0)); w /= max(w.x + w.y + w.z, 0.001); float cloth = clamp(UV.x, 0.0, 1.0), gl = clamp(UV.y, 0.0, 1.0); float near_ = smoothstep(4.5, 1.2, -VERTEX.z) * (1.0 - gl);
	vec2 sc = mix(vec2(3.0, 1.6), vec2(6.0), cloth); vec3 bx = bumpn(op.zy * sc, 0.004), by = bumpn(op.xz * sc, 0.004), bz = bumpn(op.xy * sc, 0.004);
	vec3 g = vec3(0.0, bx.y, bx.x) * w.x + vec3(by.x, 0.0, by.y) * w.y + vec3(bz.x, bz.y, 0.0) * w.z; float h = bx.z * w.x + by.z * w.y + bz.z * w.z;
	vec3 N = normalize(NORMAL + vec3(0.0, 0.0, 1e-5)); vec3 gv = (VIEW_MATRIX * MODEL_MATRIX * vec4(g, 0.0)).xyz; gv -= N * dot(gv, N); N = normalize(N - gv * 0.55 * near_); NORMAL = N;
	vec3 c = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)); float nv = clamp(dot(N, VIEW), 0.0, 1.0); float rim = pow(1.0 - nv, 3.0);
	ALBEDO = c * (1.0 + (h - 0.5) * 0.10 * near_) + (c * 0.5 + 0.06) * rim * 0.5 * (1.0 - gl);
	float ao = clamp(COLOR.a, 0.0, 1.0); AO = mix(1.0, ao, 0.7); AO_LIGHT_AFFECT = 0.25; ROUGHNESS = mix(mix(0.78, 0.9, cloth), 0.2, gl); SPECULAR = mix(0.3, 0.6, gl); RIM = 0.45 * (1.0 - gl); RIM_TINT = 0.6;
	EMISSION = glow.rgb * glow.a * (rim + 0.15);
}
