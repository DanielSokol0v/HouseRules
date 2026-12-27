class_name MessPlace extends Place
# гора «Кучи малы»: вид из Blender (art/mm_*.res), твёрдое art/mess_col.res, места из art/mess.json. Воздух меняется с высотой: пять зон
# солнце: цвет, сила; небо: верх, горизонт, земля; дымка: цвет, плотность; выдержка; рассеянный свет
const AIR := [
	{"sun": ["ffd8a0", 2.3], "sky": ["4a86c8", "f0cfa0", "8a6a4a"], "fog": ["e8c494", 0.0050], "exp": 1.08, "amb": ["c4a890", 0.75]},
	{"sun": ["ffe0c0", 1.7], "sky": ["5a7898", "c8c4c0", "5a5660"], "fog": ["b4b0b4", 0.0065], "exp": 1.12, "amb": ["a4a6b4", 0.80]},
	{"sun": ["fff2d8", 2.5], "sky": ["2f7be0", "bfe4ff", "8ab8e0"], "fog": ["c0e0fa", 0.0032], "exp": 1.05, "amb": ["b4c8e4", 0.80]},
	{"sun": ["e8f0ff", 2.0], "sky": ["5a8cc8", "d8e6f6", "a8bcd8"], "fog": ["d4e2f2", 0.0075], "exp": 1.02, "amb": ["b0c4e4", 0.80]},
	{"sun": ["ffb074", 2.6], "sky": ["3a3478", "ff9a6a", "4a3458"], "fog": ["e89a84", 0.0040], "exp": 1.12, "amb": ["a48cb4", 0.80]}]
const DUST := [["c8a070", 0.5, 1.0], ["6a6468", 0.5, 0.6], ["a8c890", 0.2, 1.2], ["f4f8ff", 0.8, 2.0], ["a88a90", 0.4, 1.2]]
var zone := -1
var solid: StaticBody3D
var _sunl: DirectionalLight3D
var _sky := ProceduralSkyMaterial.new()
var _air: Dictionary = {}
var _fx: Array[Node3D] = []       # пыль, пар, лепестки, снег, угли: живут вокруг зрителя
static func create() -> MessPlace: var p := MessPlace.new(); p.id = "mess"; return p
func _ready() -> void:
	info = JSON.parse_string(FileAccess.get_file_as_string("res://art/mess.json")); info.merge({"doors": [], "gates": [], "rooms": [], "signs": []})
	solid = StaticBody3D.new(); solid.name = "Rock"; solid.collision_layer = 1; solid.collision_mask = 0; var c := CollisionShape3D.new(); c.shape = load("res://art/mess_col.res"); solid.add_child(c); add_child(solid)
	for f in ResourceLoader.list_directory("res://art"):
		if not f.begins_with("mm_") or not f.ends_with(".res"): continue
		var o := MeshInstance3D.new(); o.mesh = load("res://art/" + f); o.layers = 16; o.name = f.get_basename(); add_child(o)
		for i in o.mesh.get_surface_count(): o.set_surface_override_material(i, Kit.tact_mat(o.mesh.surface_get_name(i).get_slice("|", 1)))
	_sky.sun_angle_max = 14.0; var s := Sky.new(); s.sky_material = _sky; s.radiance_size = Sky.RADIANCE_SIZE_64; s.process_mode = Sky.PROCESS_MODE_INCREMENTAL; env.background_mode = Environment.BG_SKY; env.sky = s
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.glow_enabled = true; env.glow_intensity = 0.5; env.glow_bloom = 0.03; env.glow_hdr_threshold = 1.2; env.ssao_enabled = Gfx.high; env.ssao_radius = 0.7; env.ssao_intensity = 1.8; env.fog_enabled = true; env.fog_sky_affect = 0.20; env.adjustment_enabled = true; env.adjustment_saturation = 1.12; env.adjustment_contrast = 1.05
	var v := Vector3(0.55, 0.62, -0.55).normalized(); _sunl = DirectionalLight3D.new(); _sunl.basis = Basis.looking_at(-v); _sunl.shadow_enabled = true; _sunl.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; _sunl.directional_shadow_max_distance = 55.0; _sunl.shadow_bias = 0.04; _sunl.shadow_normal_bias = 1.3; add_child(_sunl)
	for q: Array in info.lamps: var l := OmniLight3D.new(); l.position = Vector3(q[0], q[1], q[2]); l.light_color = Color("ffb868"); l.light_energy = 1.4 * float(q[3]); l.omni_range = 5.0; l.light_cull_mask = 0xFFFFF & ~16; l.distance_fade_enabled = true; l.distance_fade_begin = 22.0; l.distance_fade_length = 6.0; add_child(l)
	for q: Array in info.fire: var fl := Gfx.bits(14, 0.7, Vector3(0.16, 0.03, 0.16), Vector3.UP, 1.1, Vector2(0.42, 0.55), Color(2.4, 1.1, 0.35), "flame", Vector3(0, 1.2, 0), 12.0); fl.position = Vector3(q[0], q[1], q[2]); fl.visibility_range_end = 40.0; add_child(fl)
	_sea(); _clouds(); _paint(0, 1.0); _apply()
func zone_at(p: Vector3) -> int:   # зона по высоте уступов
	var z := 0; for l: Array in info.ledge: if p.y > float(l[4]) - 2.5: z = int(l[2])
	return z
func _mixc(k: String, i: int, to: Dictionary, w: float) -> Color: return (_air[k + str(i)] as Color).lerp(Color(to[k][i]), w)
func _paint(z: int, w: float) -> void:   # подтянуть воздух к зоне
	var a: Dictionary = AIR[z]; var u: Array = DUST[z]
	if _air.is_empty(): for k: String in ["sun", "fog", "amb"]: _air[k + "0"] = Color(a[k][0]); _air[k + "1"] = float(a[k][1])
	if not _air.has("sky0"): for i in 3: _air["sky%d" % i] = Color(a.sky[i])
	if not _air.has("exp"): _air.exp = a.exp; _air.du = Color(u[0]); _air.d1 = u[1]; _air.d2 = u[2]
	for k: String in ["sun", "fog", "amb"]: _air[k + "0"] = _mixc(k, 0, a, w); _air[k + "1"] = lerpf(_air[k + "1"], a[k][1], w)
	for i in 3: _air["sky%d" % i] = _mixc("sky", i, a, w)
	_air.exp = lerpf(_air.exp, a.exp, w); _air.du = (_air.du as Color).lerp(Color(u[0]), w); _air.d1 = lerpf(_air.d1, u[1], w); _air.d2 = lerpf(_air.d2, u[2], w)
	_sunl.light_color = _air.sun0; _sunl.light_energy = _air.sun1; _sky.sky_top_color = _air.sky0; _sky.sky_horizon_color = _air.sky1; _sky.ground_horizon_color = _air.sky1; _sky.ground_bottom_color = _air.sky2
	env.fog_light_color = _air.fog0; env.fog_density = _air.fog1; env.ambient_light_color = _air.amb0; env.ambient_light_energy = _air.amb1; env.tonemap_exposure = _air.exp
	Kit.tact_air(_air.sky0, _air.sky1, _air.du, _air.d1, _air.d2); Kit.surround(_air.sky0, _air.sky1, Vector3(0.55, 0.62, -0.55).normalized())
var _left := 0.0             # сколько ещё подтягивать
var _tick := 0.0
func see(p: Vector3, d: float) -> void:   # зритель тут: воздух и летучее его зоны
	var z := zone_at(p)
	if z != zone: zone = z; _left = 5.0; _air_bits(z)
	if _left > 0.0: _left -= d; _tick -= d; if _tick <= 0.0: _tick = 0.1; _paint(z, 0.12)
	for f in _fx: f.position = p + Vector3(0, 3.0, 0)
func _air_bits(z: int) -> void:
	for f in _fx: (f as GPUParticles3D).emitting = false; var t := f.create_tween(); t.tween_interval(8.0); t.tween_callback(f.queue_free)
	_fx = []; var n: GPUParticles3D
	match z:
		0: n = Gfx.sparks(170, 9.0, Vector3(14, 4, 14), Vector3(0.5, 0.05, 0.2), 0.12, 0.02, Color(1.0, 0.84, 0.55, 0.55))
		1: n = Gfx.sparks(130, 6.0, Vector3(14, 4, 14), Vector3(0.2, 0.5, 0.1), 0.25, 0.02, Color(1.8, 0.75, 0.25, 0.8))
		2: n = Gfx.sparks(120, 9.0, Vector3(14, 4, 14), Vector3(1.0, -0.15, 0.5), 0.35, 0.035, Color(1.0, 0.93, 0.85, 0.7))
		3: n = Gfx.sparks(420, 6.0, Vector3(14, 5, 14), Vector3(1.6, -1.1, 0.7), 0.35, 0.035, Color(1.0, 1.0, 1.0, 0.85))
		_: n = Gfx.sparks(160, 8.0, Vector3(14, 4, 14), Vector3(0.3, 0.6, 0.2), 0.3, 0.025, Color(2.0, 0.9, 0.4, 0.8))
	add_child(n); _fx.append(n)
func _sea() -> void:   # внизу море облаков
	for i in 3: var q := QuadMesh.new(); q.size = Vector2(420, 420); var o := MeshInstance3D.new(); o.mesh = q; o.material_override = Gfx.mat("mist", {"amount": 0.55}); o.position = Vector3(0, -13.0 + i * 1.3, 0); o.rotation = Vector3(-PI / 2, 0, 0); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o)
func _clouds() -> void: pass
func _process(d: float) -> void: _t += d
func _apply() -> void: RenderingServer.global_shader_parameter_set("mood", 0.0); RenderingServer.global_shader_parameter_set("flash", 0.0); RenderingServer.global_shader_parameter_set("power", 1.0)
static func v(a: Array, i := 0) -> Vector3: return Vector3(a[i], a[i + 1], a[i + 2])
