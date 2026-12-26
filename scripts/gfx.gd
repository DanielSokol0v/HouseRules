class_name Gfx
# настройка графики: 1 красиво, 0 быстро. Хранится в user://gfx.cfg
static var high := true
static var _read := false
static func start() -> void:
	if _read: return
	_read = true; var c := ConfigFile.new()
	if c.load("user://gfx.cfg") == OK: high = c.get_value("gfx", "high", true)
	apply()
static func toggle() -> void:
	high = not high; var c := ConfigFile.new(); c.set_value("gfx", "high", high); c.save("user://gfx.cfg"); apply()
static func apply() -> void:
	Animal.fluffy = high; var r: Window = (Engine.get_main_loop() as SceneTree).root; r.scaling_3d_scale = 1.0 if high else 0.75; r.msaa_3d = Viewport.MSAA_2X if high else Viewport.MSAA_DISABLED; r.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if high else Viewport.SCREEN_SPACE_AA_FXAA
static func noise() -> Texture2D:   # общий бесшовный шум для огня, лучей и тумана
	if _n: return _n
	var f := FastNoiseLite.new(); f.frequency = 0.018; f.fractal_octaves = 4; var im := f.get_seamless_image(256, 256); im.generate_mipmaps(); _n = ImageTexture.create_from_image(im); return _n
static var _n: Texture2D
static func mat(sh: String, p := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % sh); m.set_shader_parameter("noise", noise())
	for k: String in p: m.set_shader_parameter(k, p[k])
	return m
static func sparks(n: int, life: float, box: Vector3, dir: Vector3, speed: float, size: float, color: Color, grav := Vector3.ZERO) -> GPUParticles3D:   # мелкие светящиеся точки
	var g := GPUParticles3D.new(); g.amount = maxi(1, n if high else n / 3); g.lifetime = life; g.preprocess = life; var m := ParticleProcessMaterial.new(); g.process_material = m
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents = box; m.direction = dir; m.spread = 40.0; m.initial_velocity_min = speed * 0.4; m.initial_velocity_max = speed; m.gravity = grav; m.scale_min = 0.4; m.scale_max = 1.3
	m.turbulence_enabled = true; m.turbulence_noise_strength = 0.25; m.turbulence_noise_scale = 3.0; m.turbulence_influence_min = 0.02; m.turbulence_influence_max = 0.08
	var cr := Gradient.new(); cr.offsets = PackedFloat32Array([0.0, 0.2, 0.7, 1.0]); cr.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0.8), Color(1, 1, 1, 0)]); var gt := GradientTexture1D.new(); gt.gradient = cr; m.color_ramp = gt; m.color = color
	var q := QuadMesh.new(); q.size = Vector2.ONE * size; var s := StandardMaterial3D.new(); s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; s.vertex_color_use_as_albedo = true; s.albedo_texture = dot(); s.disable_receive_shadows = true; q.material = s; g.draw_pass_1 = q; return g
static func dot() -> Texture2D:
	if _d: return _d
	var g := Gradient.new(); g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)]); var t := GradientTexture2D.new(); t.gradient = g; t.fill = GradientTexture2D.FILL_RADIAL; t.fill_from = Vector2(0.5, 0.5); t.fill_to = Vector2(0.5, 0.0); t.width = 32; t.height = 32; _d = t; return t
static var _d: Texture2D
