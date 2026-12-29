shader_type spatial;
// клетчатый флаг: волны растут от древка к краю, белые клетки светятся
render_mode cull_disabled;
uniform vec3 aura : source_color = vec3(0.35, 0.95, 1.0); uniform float power = 1.0; uniform float show = 1.0; varying float hw;
vec3 wave(vec2 u) { float k = u.x; float t = TIME * 5.0; return vec3(k * 0.62 * (1.0 - 0.10 * k), (0.5 - u.y) * 0.44 - 0.07 * k * k + 0.03 * k * sin(t * 0.8 - k * 4.0), k * (0.085 * sin(t - k * 7.5 + u.y * 1.6) + 0.035 * sin(t * 1.7 - k * 13.0))); }
void vertex() { vec3 p = wave(UV); NORMAL = normalize(cross(wave(UV + vec2(0.0, 0.02)) - p, wave(UV + vec2(0.02, 0.0)) - p)); VERTEX = p; hw = p.z; }
void fragment() { if (show < 0.995 && fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) > show) discard; vec2 g = floor(UV * vec2(7.0, 5.0)); float k = mod(g.x + g.y, 2.0); if (!FRONT_FACING) NORMAL = -NORMAL; ALBEDO = mix(vec3(0.015, 0.015, 0.03), vec3(0.92), k); ROUGHNESS = 0.7; EMISSION = aura * k * (0.35 + 0.25 * power); BACKLIGHT = vec3(0.3) * k; }
