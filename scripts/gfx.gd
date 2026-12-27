class_name Gfx
# графика: high красиво, иначе быстро; сами настройки в settings.gd
static var high := true
static var _read := false
static func start() -> void:
	if _read: return
	_read = true; Settings.start(); Settings.apply(); if DisplayServer.get_name() != "headless": _film.call_deferred()
static func apply() -> void:
	Animal.fluffy = high; var r: Window = (Engine.get_main_loop() as SceneTree).root; r.msaa_3d = Viewport.MSAA_2X if high else Viewport.MSAA_DISABLED; r.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if high else Viewport.SCREEN_SPACE_AA_FXAA
static func res() -> float: return (Engine.get_main_loop() as SceneTree).root.scaling_3d_scale   # во сколько раз мельче рисуем мир
static var film: ShaderMaterial
static func _film() -> void:   # обработка кадра: под интерфейсом, поверх мира
	if film: return
	var l := CanvasLayer.new(); l.layer = -1; l.name = "Film"; film = ShaderMaterial.new(); film.shader = load("res://shaders/film.gdshader"); var c := ColorRect.new(); c.material = film; c.set_anchors_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; l.add_child(c); (Engine.get_main_loop() as SceneTree).root.add_child(l)
static func fallen(v: float) -> void:   # мир глазами призрака
	if film: film.set_shader_parameter("dead", v)
static func dread(v: float) -> void:
	if film: film.set_shader_parameter("dread", v)
static func air(e: Environment, thick := 0.02, col := Color("8a90b8")) -> void:   # объёмный воздух: лучи фонариков и ламп видно в пыли; отражения в полу
	e.volumetric_fog_enabled = high; e.volumetric_fog_density = thick; e.volumetric_fog_albedo = col; e.volumetric_fog_length = 26.0; e.volumetric_fog_detail_spread = 1.6; e.volumetric_fog_ambient_inject = 0.0; e.volumetric_fog_gi_inject = 0.0; e.volumetric_fog_sky_affect = 0.0
	e.ssr_enabled = high; e.ssr_max_steps = 40; e.ssr_fade_in = 0.1; e.ssr_fade_out = 1.6; e.ssr_depth_tolerance = 0.35
static func haze(p: Vector3, c: Color, energy: float, r: float) -> OmniLight3D:   # лампа, которая светит только в воздухе: стены и так просчитаны
	var o := OmniLight3D.new(); o.position = p; o.light_color = c; o.light_energy = 1.0; o.light_volumetric_fog_energy = energy; o.omni_range = r; o.light_cull_mask = 0; o.light_specular = 0.0; o.visible = high; o.distance_fade_enabled = true; o.distance_fade_begin = 22.0; o.distance_fade_length = 6.0; return o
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
	var q := QuadMesh.new(); q.size = Vector2.ONE * size; var s := StandardMaterial3D.new(); s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; s.vertex_color_use_as_albedo = true; s.albedo_texture = dot(); s.disable_receive_shadows = true; s.disable_fog = true; q.material = s; g.draw_pass_1 = q; return g
static var _fx := {}
const BITS := ["streak", "flame", "smoke", "star", "dot"]
static func bits(n: int, life: float, box: Vector3, dir: Vector3, speed: float, size: Vector2, color: Color, kind := "dot", grav := Vector3.ZERO, spread := 35.0) -> GPUParticles3D:   # частицы с характером: росчерки, пламя, дым, звёзды
	var g := GPUParticles3D.new(); g.amount = maxi(2, n if high else n / 2); g.lifetime = life; var m := ParticleProcessMaterial.new(); g.process_material = m; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents = box; m.direction = dir; m.spread = spread; m.initial_velocity_min = speed * 0.45; m.initial_velocity_max = speed; m.gravity = grav; m.scale_min = 0.6; m.scale_max = 1.25; m.particle_flag_align_y = kind == "streak"
	var up := kind in ["smoke", "flame"]; var sc := Curve.new(); sc.max_value = 2.0; sc.add_point(Vector2(0, 0.45 if up else 1.0)); sc.add_point(Vector2(0.35, 1.0)); sc.add_point(Vector2(1, 1.55 if up else 0.1)); var st := CurveTexture.new(); st.curve = sc; m.scale_curve = st
	if up: m.damping_min = speed * 0.5; m.damping_max = speed * 1.1; m.angular_velocity_min = -50.0; m.angular_velocity_max = 50.0
	var cr := Gradient.new(); cr.offsets = PackedFloat32Array([0.0, 0.08, 0.6, 1.0]); cr.colors = PackedColorArray([Color(1, 1, 1, 0.0 if kind == "smoke" else 1.0), Color.WHITE, Color(1, 1, 1, 0.7), Color(1, 1, 1, 0)]); var gt := GradientTexture1D.new(); gt.gradient = cr; gt.use_hdr = true; m.color_ramp = gt; m.color = color
	if not kind in _fx: _fx[kind] = mat("fx", {"kind": BITS.find(kind)})
	var q := QuadMesh.new(); q.size = size; q.material = _fx[kind]; g.draw_pass_1 = q; return g
static func burst(g: GPUParticles3D) -> GPUParticles3D: g.one_shot = true; g.explosiveness = 0.94; g.emitting = true; return g
static func ring(under: Node3D, size: float, c: Color, sec := 0.45, y := 0.12) -> void:   # волна по земле
	var m := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2.ONE * size * 2.0; m.mesh = p; if not "ring" in _fx: _fx["ring"] = mat("ring")
	m.material_override = _fx["ring"]; m.position.y = y; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; under.add_child(m); m.set_instance_shader_parameter("tone", c); var w := m.create_tween(); w.tween_method(func(v: float) -> void: m.set_instance_shader_parameter("t", v), 0.0, 1.0, sec).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD); w.tween_callback(m.queue_free)
static func flash(under: Node3D, c: Color, e: float, r: float, sec := 0.35, y := 0.8) -> void:   # короткий свет от вспышки
	if not high: return
	var l := OmniLight3D.new(); l.light_color = c; l.light_energy = e; l.omni_range = r; l.position.y = y; l.light_specular = 0.4; under.add_child(l); var w := l.create_tween(); w.tween_property(l, "light_energy", 0.0, sec).set_ease(Tween.EASE_OUT); w.tween_callback(l.queue_free)
static func dot() -> Texture2D:
	if _d: return _d
	var g := Gradient.new(); g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)]); var t := GradientTexture2D.new(); t.gradient = g; t.fill = GradientTexture2D.FILL_RADIAL; t.fill_from = Vector2(0.5, 0.5); t.fill_to = Vector2(0.5, 0.0); t.width = 32; t.height = 32; _d = t; return t
static var _d: Texture2D
