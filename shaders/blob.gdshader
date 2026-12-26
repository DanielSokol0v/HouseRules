shader_type spatial;
// мягкая тень под персонажем: свет дома просчитан заранее, поэтому тень рисуется пятном
render_mode unshaded, blend_mul, depth_draw_never, shadows_disabled, fog_disabled;
uniform float power = 0.75;
void fragment() { float r = length(UV - 0.5) * 2.0; float k = pow(clamp(1.0 - r, 0.0, 1.0), 1.4) * power; ALBEDO = vec3(1.0 - k) + vec3(0.02, 0.0, 0.05) * k; }
