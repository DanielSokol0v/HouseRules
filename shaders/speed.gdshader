shader_type canvas_item;
// полосы скорости по краям экрана
uniform float amount = 0.0; uniform sampler2D noise : repeat_enable;
void fragment() { vec2 p = (UV - 0.5) * vec2(1.7, 1.0); float r = length(p); float a = atan(p.y, p.x); float n = texture(noise, vec2(a * 1.6, TIME * 1.7 - r * 0.25)).r; float s = smoothstep(0.56, 0.70, n) * smoothstep(0.42, 0.85, r); COLOR = vec4(vec3(0.85, 0.95, 1.0), s * amount * 0.65); }
