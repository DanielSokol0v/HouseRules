shader_type spatial;
// ударная волна по земле: тонкий рваный край и слабый след за ним
render_mode fog_disabled, unshaded, blend_premul_alpha, depth_draw_never, shadows_disabled, cull_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap; instance uniform float t = 0.0; instance uniform vec4 tone : source_color = vec4(1.0); 
void fragment() { vec2 p = UV * 2.0 - 1.0; float r = length(p); float a = atan(p.y, p.x) / 6.2831; float n = texture(noise, vec2(a * 2.0, r * 0.25 - t * 0.2)).r; float e = 0.12 + 0.86 * t; float w = mix(0.16, 0.035, t); float m = exp(-pow((r - e + (n - 0.5) * 0.10) / w, 2.0)) * step(r, 1.0); float in_ = smoothstep(e, e - 0.55, r) * 0.0 + smoothstep(e - 0.6, e, r) * step(r, e) * 0.22 * n; ALBEDO = (tone.rgb * (m + in_) + vec3(1.0) * m * m * 0.35) * (1.0 - t) * 1.8; ALPHA = 0.0; }
