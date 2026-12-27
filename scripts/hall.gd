class_name Hall extends Node3D
# холл: модель, свет для персонажей, туман, таблички дверей
const NAMES := {"hide": "ПРЯТКИ", "king": "ДУЭЛЬ ЧЕМПИОНОВ", "shoot": "ТАКТИКА", "race": "ЗАГРОБНЫЙ ЗАЕЗД", "logic": "КУЧА МАЛА", "last": "ПОСЛЕДНИЙ ВЫЖИВШИЙ", "wild": "ВЫЖИВАНИЕ", "secret": "ПРИКЛЮЧЕНИЕ"}
var info: Dictionary
var env: Environment
var we := WorldEnvironment.new()
var leaves: Array[Node3D] = []
var chand: OmniLight3D
var moon: Array[SpotLight3D] = []
var key: DirectionalLight3D
var back: DirectionalLight3D
var fx: HallFx
var _haze: Array[OmniLight3D] = []
var _amb := 1.0
var _probe: ReflectionProbe
var game_doors := {}   # id -> петля створки
const CELLAR := Vector3(-6.5, -7.0, -30.9)   # подвал настоящий, под домом: туда ведёт лестница за аркой
var cellar: Place
var deep := 0.0        # 0 зритель в холле, 1 в подвале
var _mix: Environment
var _md := 0.0
var _pw := 1.0
var _bk := 0.0
func _ready() -> void:
	info = JSON.parse_string(FileAccess.get_file_as_string("res://art/hall.json")); add_child(Kit.model("hall_room", true)); add_child(Kit.model("hall_props"))
	var b := StaticBody3D.new(); var cs := CollisionShape3D.new(); cs.shape = load("res://art/hall_col.res"); b.add_child(cs); add_child(b)
	var dm: ArrayMesh = load("res://art/hall_doors.res")
	for d: Dictionary in info.doors:   # каждая створка на своей петле, свет в ней уже просчитан
		var hinge := Node3D.new()
		hinge.transform = Transform3D(Basis(Vector3.UP, d.yaw), Vector3(d.pos[0], d.pos[1], d.pos[2])) * Transform3D(Basis(), Vector3(-0.675 * d.big, 0, 0.03))
		add_child(hinge)
		var mi := MeshInstance3D.new()
		var part := ArrayMesh.new()
		var fl := (Mesh.ARRAY_CUSTOM_RGBA_HALF << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_HALF << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
		for i in dm.get_surface_count():
			var nm := dm.surface_get_name(i)
			if nm.get_slice("|", 0) == "dl_" + d.id:
				part.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dm.surface_get_arrays(i), [], {}, fl)
				part.surface_set_material(part.get_surface_count() - 1, Kit.mat(nm.get_slice("|", 1)))
		mi.mesh = part; mi.transform = hinge.transform.affine_inverse(); hinge.add_child(mi); game_doors[d.id] = hinge; Place.hard(hinge, d.big)
	for s in [-1, 1]:
		var p := Node3D.new()
		p.position = Vector3(s * 1.75, 0, 14.0)
		add_child(p)
		var l := Kit.model("leaf", false, false)
		l.scale.x = 1
		l.rotation.y = PI if s > 0 else 0.0
		p.add_child(l)
		leaves.append(p)
	env = Environment.new()
	we.environment = env
	add_child(we)
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("05060f")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("000000")
	env.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.15
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.ssao_enabled = true
	env.ssao_radius = 0.6
	env.ssao_intensity = 1.6
	env.fog_enabled = true
	env.fog_density = 0.006
	env.fog_light_color = Color("3a3670")
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.04
	chand = OmniLight3D.new(); chand.position = Vector3(0, 6.2, 2); chand.omni_range = 26; chand.omni_attenuation = 0.7; chand.light_cull_mask = 2; chand.shadow_enabled = false; add_child(chand)
	key = DirectionalLight3D.new(); key.rotation = Vector3(-0.75, 0.5, 0); key.light_cull_mask = 2; key.light_specular = 0.4; add_child(key)   # мягкий рисующий свет только для персонажей
	back = DirectionalLight3D.new(); back.rotation = Vector3(-0.35, PI - 0.6, 0); back.light_cull_mask = 6; add_child(back)   # контровой: край шерсти и колпака светится
	for d: Dictionary in info.doors:
		var l := Label3D.new()
		l.text = NAMES[d.id]
		l.font_size = 64
		l.font = load("res://fonts/Inter.woff2"); l.pixel_size = minf(0.0034, 1.30 / l.font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x)   # надпись всегда помещается на табличку
		l.outline_size = 0
		l.modulate = Color("3a2030")
		l.shaded = false
		var yaw: float = d.yaw
		var bg: float = d.big
		l.scale = Vector3.ONE * bg
		l.position = Vector3(d.pos[0], d.pos[1], d.pos[2]) + Basis(Vector3.UP, yaw) * Vector3(0, 2.56, 0.32) * bg; l.rotation.y = yaw; add_child(l)
	_probe = ReflectionProbe.new()
	_probe.position = Vector3(0, 3.0, 2)
	_probe.size = Vector3(20.4, 10.4, 28.4)
	_probe.origin_offset = Vector3(0, -0.5, 0)
	_probe.position.y = 5.0
	_probe.box_projection = true
	_probe.interior = true
	_probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	_probe.max_distance = 60
	_probe.position.z = 0
	add_child(_probe)
	Gfx.air(env, 0.022)
	_haze.append(Gfx.haze(Vector3(0, 6.2, 2), Color("ffb060"), 5.0, 8.0))
	for d: Dictionary in info.doors: add_child(Gfx.haze(Vector3(d.pos[0], d.pos[1] + 1.0, d.pos[2]) + Basis(Vector3.UP, d.yaw) * Vector3(0, 0, 0.7), Color(d.color), 1.6, 2.6))
	for f: Array in info.flames: if absf(f[0]) > 8.0: _haze.append(Gfx.haze(Vector3(f[0] - signf(f[0]) * 0.3, f[1], f[2]), Color("ffa050"), 1.3, 2.4))
	for f: Array in info.fires: _haze.append(Gfx.haze(Vector3(f[0] + 1.0, 0.8, f[2]), Color("ff8030"), 4.0, 3.5))
	for h in _haze: add_child(h)
	Blood.put(self, "ПОДВАЛ УЖАСОВ", Transform3D(Basis(), Vector3(info.down[0], 3.71, -12.965)), Vector2(2.45, 0.56), 0.2, 0.1)
	cellar = Place.make("cellar"); cellar.sub = true; cellar.position = CELLAR; add_child(cellar); _mix = env.duplicate(); (cellar.game_doors as Dictionary).merge(game_doors); game_doors = cellar.game_doors
	for q: Array in [["НАЗАД", Vector3(-1.13, 5.55, 11.5), PI / 2, Vector2(1.5, 0.6)], ["ОН УЖЕ ВНИЗУ", Vector3(1.13, 4.9, 10.0), -PI / 2, Vector2(1.7, 0.9)]]: Blood.put(cellar, q[0], Transform3D(Basis(Vector3.UP, q[2]), q[1]), q[3], 0.16, 0.5)
	mood(0.0)
	fx = HallFx.new(); fx.hall = self; add_child(fx)
func all_doors() -> Array: return info.doors + cellar.info.doors
func _process(_d: float) -> void:   # на лестнице воздух и свет плавно меняются с верхних на нижние
	var c := get_viewport().get_camera_3d(); var v := clampf((-1.2 - c.global_position.y) / 3.2, 0.0, 1.0) if c and absf(c.global_position.x) < 40.0 else 0.0
	if v == 0.0 and deep == 0.0: return
	deep = v; cellar.seen = v; chand.visible = v < 0.99; back.light_energy = _bk * (1.0 - v); RenderingServer.global_shader_parameter_set("mood", lerpf(_md, cellar._mood, v)); RenderingServer.global_shader_parameter_set("power", lerpf(_pw, cellar.pw, v))
	if v == 0.0: we.environment = env; return
	var b := cellar.env; we.environment = _mix
	for k: String in ["tonemap_exposure", "glow_intensity", "glow_bloom", "ssao_intensity", "fog_density", "adjustment_saturation", "adjustment_contrast", "volumetric_fog_density"]: _mix.set(k, lerpf(env.get(k), b.get(k), v))
	for k: String in ["background_color", "ambient_light_color", "fog_light_color", "volumetric_fog_albedo"]: _mix.set(k, (env.get(k) as Color).lerp(b.get(k), v))
func spark(f: float) -> void:   # вспышка молнии на персонажах
	key.light_energy = (_amb + f * 2.2) * (1.0 - deep)
func mood(v: float, pw := 1.0) -> void:
	_md = v; _pw = pw; RenderingServer.global_shader_parameter_set("mood", v)
	RenderingServer.global_shader_parameter_set("power", pw)
	chand.light_color = Color("ffc58a").lerp(Color("b8d4f0"), v)
	key.light_color = Color("ffd9ac").lerp(Color("cfe0ff"), v); _amb = lerpf(0.75 * pw, 0.85, v); key.light_energy = _amb; back.light_color = Color("ff9a5a").lerp(Color("5affb0"), v); back.light_energy = lerpf(0.7 * pw, 0.9, v)
	_bk = back.light_energy
	for h in _haze: h.light_color = Color("ffa850").lerp(Color("40ffb0"), v); h.light_energy = lerpf(pw, 0.55, v)
	chand.light_energy = lerpf(2.6 * pw, 1.7, v)
	env.fog_light_color = Color("4a3a50").lerp(Color("2a3a80"), v)
	env.fog_density = lerpf(0.003, 0.006, v)
	env.ambient_light_color = Color("6a5a70").lerp(Color("4a5480"), v)
func open_front(v: float) -> void:
	leaves[0].rotation.y = 1.75 * v
	leaves[1].rotation.y = -1.75 * v
