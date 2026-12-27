shader_type spatial;
// водопад: струи бегут вниз, края рвутся, у дна пена
render_mode cull_disabled, specular_schlick_ggx;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
void vertex() { VERTEX.z += 0.10 * sin(UV.x * 17.0 + TIME * 5.0) * UV.y; }
void fragment() { float a = texture(noise, vec2(UV.x * 1.6, UV.y * 0.35 - TIME * 0.55)).r, b = texture(noise, vec2(UV.x * 4.1 + 0.3, UV.y * 0.7 - TIME * 0.95)).r; float s = smoothstep(0.38, 0.72, a * 0.6 + b * 0.4); float e = smoothstep(0.0, 0.16, UV.x + (b - 0.5) * 0.2) * smoothstep(1.0, 0.84, UV.x + (a - 0.5) * 0.2); ALBEDO = mix(vec3(0.16, 0.36, 0.44), vec3(0.88, 0.96, 1.0), s + 0.5 * smoothstep(0.75, 1.0, UV.y)); ROUGHNESS = 0.2; ALPHA = e * (0.55 + 0.45 * s); EMISSION = ALBEDO * 0.12; }
