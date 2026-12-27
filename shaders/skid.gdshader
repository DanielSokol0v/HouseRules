shader_type spatial;
// след шин: тёмная резина, при заряженном заносе след светится цветом искр
render_mode fog_disabled, unshaded, blend_premul_alpha, depth_draw_never, shadows_disabled, cull_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
void vertex() { VERTEX = (inverse(MODEL_MATRIX) * vec4(VERTEX, 1.0)).xyz; }
void fragment() { float x = abs(UV.x * 2.0 - 1.0); float n = texture(noise, vec2(UV.x * 0.3, UV.y * 0.5)).r; float g = COLOR.a; float rib = 0.6 + 0.4 * smoothstep(0.2, 0.4, abs(fract(UV.x * 3.0) - 0.5)); float m = smoothstep(1.0, 0.75, x) * g; float gl = max(COLOR.r, max(COLOR.g, COLOR.b)); ALPHA = m * 0.55 * rib * smoothstep(0.25, 0.5, n + 0.1); ALBEDO = COLOR.rgb * m * (exp(-x * x * 5.0) * 1.8 + 0.2) + vec3(0.012) * ALPHA; }
