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
	for q: Array in info.slab: _thick(q, 1.4)   # поверхность из треугольников пропускает тонкие доски, выпуклые плиты нет
	for q: Array in info.get("hull", []): _thick(q, 0.0)
	for f in ResourceLoader.list_directory("res://art"):
		if not f.begins_with("mm_") or not f.ends_with(".res"): continue
		var o := MeshInstance3D.new(); o.mesh = load("res://art/" + f); o.layers = 16; o.name = f.get_basename(); add_child(o)
		for i in o.mesh.get_surface_count(): o.set_surface_override_material(i, Kit.tact_mat(o.mesh.surface_get_name(i).get_slice("|", 1)))
	_sky.sun_angle_max = 14.0; var s := Sky.new(); s.sky_material = _sky; s.radiance_size = Sky.RADIANCE_SIZE_64; s.process_mode = Sky.PROCESS_MODE_INCREMENTAL; env.background_mode = Environment.BG_SKY; env.sky = s
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.glow_enabled = true; env.glow_intensity = 0.5; env.glow_bloom = 0.03; env.glow_hdr_threshold = 1.2; env.ssao_enabled = Gfx.high; env.ssao_radius = 0.7; env.ssao_intensity = 1.8; env.fog_enabled = true; env.fog_sky_affect = 0.20; env.adjustment_enabled = true; env.adjustment_saturation = 1.12; env.adjustment_contrast = 1.05
	var v := Vector3(0.55, 0.62, -0.55).normalized(); _sunl = DirectionalLight3D.new(); _sunl.basis = Basis.looking_at(-v); _sunl.shadow_enabled = true; _sunl.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; _sunl.directional_shadow_max_distance = 55.0; _sunl.shadow_bias = 0.04; _sunl.shadow_normal_bias = 1.3; add_child(_sunl)
	for q: Array in info.lamps: var l := OmniLight3D.new(); l.position = Vector3(q[0], q[1], q[2]); l.light_color = Color("ffb868"); l.light_energy = 1.4 * float(q[3]); l.omni_range = 5.0; l.light_cull_mask = 0xFFFFF & ~16; l.distance_fade_enabled = true; l.distance_fade_begin = 22.0; l.distance_fade_length = 6.0; add_child(l)
	for q: Array in info.fire: var fl := Gfx.bits(14, 0.7, Vector3(0.16, 0.03, 0.16), Vector3.UP, 1.1, Vector2(0.42, 0.55), Color(2.4, 1.1, 0.35), "flame", Vector3(0, 1.2, 0), 12.0); fl.position = Vector3(q[0], q[1], q[2]); fl.visibility_range_end = 40.0; add_child(fl)
	_sea(); _gear(); _paint(0, 1.0); _apply()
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
func _process(d: float) -> void: _t += d
func _apply() -> void: RenderingServer.global_shader_parameter_set("mood", 0.0); RenderingServer.global_shader_parameter_set("flash", 0.0); RenderingServer.global_shader_parameter_set("power", 1.0)
static func v(a: Array, i := 0) -> Vector3: return Vector3(a[i], a[i + 1], a[i + 2])
# ---------- механизмы: положение считается от общих часов, поэтому у всех одинаково
var movers: Array[AnimatableBody3D] = []
var floes: Array[AnimatableBody3D] = []
var _fst: Array = []          # льдина: сколько прошло с трещины, -1 цела
var _x0: Array[Transform3D] = []
var _vent: Array = []
var _fan: Node3D              # колесо ворота
var bell: Node3D
var flags: Array[Node3D] = []
var disps: Array[Node3D] = []
var ducks: Array[Node3D] = []
var _beds := {}
const HARD := {"m_gear": ["c", Vector3(2.0, 0.40, 0), Vector3.ZERO], "m_ship": ["b", Vector3(4.4, 0.6, 2.1), Vector3(0.1, -0.24, 0)], "m_draw": ["b", Vector3(8.0, 0.22, 2.36), Vector3(4.0, 0.0, 0)], "m_pillar": ["b", Vector3(1.7, 8.0, 1.7), Vector3(0, -4.0, 0)], "m_plat": ["b", Vector3(2.4, 0.18, 2.4), Vector3(0, -0.03, 0)], "m_hammer": ["b", Vector3(1.0, 0.92, 1.5), Vector3(0, -6.2, 0)], "m_lift": ["b", Vector3(3.0, 0.22, 3.0), Vector3(0, 0.02, 0)], "m_box": ["b", Vector3(2.6, 1.5, 1.6), Vector3.ZERO]}
func _mov(k: String, x: Transform3D, h: Array) -> AnimatableBody3D:
	var b := AnimatableBody3D.new(); b.sync_to_physics = false; b.collision_layer = 1; b.collision_mask = 0; b.set_meta("mv", true); var c := CollisionShape3D.new(); c.shape = MessParts.shape(h); c.position = h[2]; b.add_child(c); var o := Kit.kart("c_" + k); o.layers = 2; b.add_child(o); add_child(b); b.transform = x; return b
func _gear() -> void:
	for q: Dictionary in info.movers:
		var yw: float = q.yaw + (PI if q.k == "draw" else 0.0); var x := Transform3D(Basis(Vector3.UP, yw), v(q.p)); movers.append(_mov(q.m, x, HARD[q.m])); _x0.append(x)
	for f: Array in info.floes: var b := _mov("m_floe", Transform3D(Basis(Vector3.UP, f[3]).scaled(Vector3.ONE), v(f)), ["b", Vector3(1.75, 0.30, 1.85), Vector3(0, -0.15, 0)]); floes.append(b); _fst.append(-1.0)
	for q: Array in info.disp: var o := Kit.kart("c_m_disp"); o.layers = 2; o.position = v(q); o.rotation.y = q[3]; add_child(o); disps.append(o); _stat(o.transform * Transform3D(Basis(), Vector3(0, 0.9, 0)), Vector3(1.1, 1.8, 0.72)); var l := OmniLight3D.new(); l.position = v(q) + Basis(Vector3.UP, q[3]) * Vector3(0, 1.7, 0.9); l.light_color = Color("ffcf90"); l.light_energy = 0.7; l.omni_range = 3.5; l.distance_fade_enabled = true; l.distance_fade_begin = 18.0; add_child(l)
	for q: Array in info.camps: var o := Kit.kart("c_m_flagc"); o.layers = 2; o.position = v(q); add_child(o); var f := Kit.kart("c_m_flagd"); f.layers = 2; f.position.y = -1.5; f.visible = false; o.add_child(f); flags.append(f)
	for q: Array in info.ducks: var o := Kit.kart("c_m_duck"); o.layers = 2; o.position = v(q); add_child(o); ducks.append(o)
	bell = Kit.kart("c_m_bell"); bell.layers = 2; bell.position = v(info.bell) + Vector3(0, 0.75, 0); add_child(bell)
	for q: Dictionary in info.movers:
		if q.k == "draw": var o := Kit.kart("c_m_crank"); o.layers = 2; o.position = v(q.crank); o.rotation.y = q.yaw; add_child(o); _stat(o.transform * Transform3D(Basis(), Vector3(0, 0.45, 0)), Vector3(0.4, 0.9, 0.4)); _fan = Kit.kart("c_m_crankw"); _fan.layers = 2; _fan.position = Vector3(0, 0.80, 0.10); o.add_child(_fan); _pad(v(q.plate), Color("ffb84a"))
		elif q.k == "lift": _pad(v(q.sock), Color("7ae8c0"))
	for q: Dictionary in info.vents:
		var pos := v(q.p); var g: GPUParticles3D
		match q.k:
			"smoke": g = Gfx.bits(9, 7.0, Vector3(0.3, 0.1, 0.3), Vector3(0.35, 1, 0.1), 1.6, Vector2(3.2, 3.2), Color(0.36, 0.34, 0.38, 0.35), "smoke", Vector3(0.25, 0.1, 0), 12.0)
			"steam": g = Gfx.bits(34, 0.9, Vector3(0.35, 0.05, 0.35), Vector3.UP, 7.5, Vector2(1.0, 1.0), Color(0.95, 0.95, 1.0, 0.42), "smoke", Vector3.ZERO, 9.0)
			"wind": g = Gfx.bits(46, 1.5, Vector3(1.4, 0.3, 1.4), Vector3.UP, 9.5, Vector2(0.05, 1.1), Color(0.9, 1.0, 1.1, 0.45), "streak", Vector3.ZERO, 3.0)
			"gust": g = Gfx.bits(40, 1.1, Vector3(5.0, 1.8, 1.5), v(q.dir), 11.0, Vector2(0.05, 1.3), Color(0.95, 1.0, 1.1, 0.5), "streak", Vector3.ZERO, 4.0); pos -= v(q.dir) * 5.0
		g.position = pos; g.visibility_range_end = 70.0; add_child(g); g.emitting = q.k == "smoke"; q["fx"] = g; q["was"] = false; _vent.append(q)
	for r: Array in info.get("ropes", []): var o := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 0.03; c.bottom_radius = 0.03; c.height = 1.0; c.radial_segments = 6; o.mesh = c; o.material_override = Kit.kart_mat("cast"); o.layers = 2; add_child(o); r.append(o)
func _stat(x: Transform3D, s: Vector3) -> void: var b := StaticBody3D.new(); b.collision_layer = 1; b.collision_mask = 0; var c := CollisionShape3D.new(); var h := BoxShape3D.new(); h.size = s; c.shape = h; b.add_child(c); add_child(b); b.transform = x
func _pad(p: Vector3, c: Color) -> void:   # площадка на полу: сюда ставят мотор или груз
	var o := MeshInstance3D.new(); var m := TorusMesh.new(); m.inner_radius = 0.86; m.outer_radius = 0.98; m.rings = 40; m.ring_segments = 6; o.mesh = m; var s := StandardMaterial3D.new(); s.albedo_color = c; s.emission_enabled = true; s.emission = c; s.emission_energy_multiplier = 1.6; o.material_override = s; o.scale = Vector3(1, 0.4, 1); o.position = p + Vector3(0, 0.05, 0); add_child(o)
func bell_at() -> Vector3: return v(info.bell)
static func trap(t: float, per: float, w: float) -> float:   # -1..1 с остановками по краям
	var u := fposmod(t / per, 1.0); var a := 0.5 - w; u = fposmod(u, 1.0)
	if u < w: return -1.0
	if u < 0.5: return -cos((u - w) / a * PI)
	if u < 0.5 + w: return 1.0
	return cos((u - 0.5 - w) / a * PI)
func turn(c: float, lift: float, draw: float, d: float) -> void:
	for i in movers.size():
		var q: Dictionary = info.movers[i]; var x: Transform3D = _x0[i]; var ph: float = q.get("ph", 0.0)
		match q.k:
			"swing", "sail", "pump": var a := v(q.amp); var u := trap(c + ph, q.per, q.wait); x.origin += x.basis * Vector3(a.x * u, 0, 0) + Vector3(0, a.y * (u if a.x == 0.0 or q.k == "sail" else 0.0), 0) + (Vector3(0, sin(c * 1.3) * 0.05, 0) if q.k == "sail" else Vector3.ZERO)
			"spin": x.basis = x.basis * Basis(Vector3.UP, c * float(q.rate))
			"lift": x.origin.y += float(q.up) * (0.5 + 0.5 * trap(c - lift, 15.0, 0.18)) if lift >= 0.0 else 0.0; if lift < 0.0: x.origin.y = maxf(x.origin.y, movers[i].position.y - d * 1.5)
			"draw": x.basis = x.basis * Basis(Vector3.BACK, float(q.rise) * (1.0 - draw)); _fan.rotation.z = draw * 14.0
			"pend": var an := sin(c * TAU / float(q.per)) * float(q.amp[0]) / 8.4; x = x * Transform3D(Basis(), Vector3(0, 8.6, 0)) * Transform3D(Basis(Vector3.BACK, an), Vector3.ZERO) * Transform3D(Basis(), Vector3(0, -8.6, 0))
			"ham": x.basis = x.basis * Basis(Vector3.BACK, sin(c * TAU / float(q.per)) * float(q.amp))
		movers[i].transform = x
	for i in floes.size():
		if _fst[i] < 0.0: continue
		_fst[i] += d; var t: float = _fst[i]; var f: Array = info.floes[i]; var o := v(f); var n := floes[i]; (n.get_child(0) as CollisionShape3D).disabled = t > 1.5 and t < 8.4
		if t < 1.5: n.position = o + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 0.02 * t
		elif t < 8.4: n.position = o - Vector3(0, minf(30.0, 9.0 * (t - 1.5) * (t - 1.5)), 0); n.rotation.x = (t - 1.5) * 0.7
		elif t < 9.2: n.rotation = Vector3(0, f[3], 0); n.position = o; n.scale = Vector3.ONE * lerpf(0.05, 1.0, smoothstep(8.4, 9.2, t))
		else: n.position = o; n.scale = Vector3.ONE; _fst[i] = -1.0
	for q: Dictionary in _vent:
		if q.k == "smoke": continue
		var on_ := fposmod(c + float(q.ph), float(q.on) + float(q.off)) < float(q.on); if on_ != q.was: q.was = on_; (q.fx as GPUParticles3D).emitting = on_; if on_: Snd.at("o_steam" if q.k == "steam" else "o_wind", q.fx, -5.0 if q.k == "steam" else -9.0, randf_range(0.93, 1.07))
	for r: Array in info.get("ropes", []): if r.size() > 4: var a := v(r); var b := movers[int(r[3])].position + Vector3(0, 2.35, 0); var o: Node3D = r[4]; o.position = (a + b) / 2.0; o.scale = Vector3(1, a.distance_to(b), 1); var y := (b - a).normalized(); o.basis = Basis(y.cross(Vector3.RIGHT).normalized(), y, Vector3.RIGHT).orthonormalized().scaled(Vector3(1, a.distance_to(b), 1)) if absf(y.x) < 0.9 else o.basis
func crack(i: int) -> void:
	if _fst[i] >= 0.0: return
	_fst[i] = 0.0; Snd.at("o_ice", floes[i], -3.0, randf_range(0.9, 1.1)); var b := Gfx.burst(Gfx.bits(16, 0.8, Vector3(0.6, 0.05, 0.6), Vector3.UP, 2.6, Vector2(0.10, 0.10), Color(0.85, 0.95, 1.1), "dot", Vector3(0, -8, 0), 60.0)); b.position = v(info.floes[i]); add_child(b)
func breath(p: Vector3) -> Vector3:   # какой ветер в этой точке: скорость, y вверх
	for q: Dictionary in _vent:
		if q.k == "smoke" or not q.was: continue
		var o := v(q.p); var r := Vector2(p.x - o.x, p.z - o.z).length()
		match q.k:
			"steam": if r < 0.95 and p.y > o.y - 0.3 and p.y < o.y + 2.2: return Vector3(0, float(q.v), 0)
			"wind": if r < float(q.r) and p.y > o.y and p.y < o.y + float(q.h): return Vector3(0, float(q.v) * clampf((o.y + float(q.h) - p.y) / 2.5, 0.0, 1.0), 0)
			"gust": if r < float(q.r) and absf(p.y - o.y) < 4.0: return v(q.dir) * float(q.v)
	return Vector3.ZERO
func bed(z: int) -> void:   # фон зоны
	for k: int in _beds: if k != z and is_instance_valid(_beds[k]): var t := create_tween(); t.tween_property(_beds[k], "volume_db", -60.0, 3.0)
	if not z in _beds: _beds[z] = Snd.bed("b_o%d" % z, -60.0, self)
	if is_instance_valid(_beds[z]): create_tween().tween_property(_beds[z], "volume_db", -19.0, 3.0)
func sole(p: Vector3) -> String:
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.3, 0), p - Vector3(0, 0.5, 0), 33)); if h.is_empty(): return "step"
	if h.collider is MessBody: var b := h.collider as MessBody; var k: String = b.parts.get(b.part_at(h.shape), {"k": "crate"}).k; return "wood" if k in ["plank", "short", "crate"] else "t_iron"
	if h.collider.has_meta("mv"): return "wood" if zone_at(p) in [0, 2] else "t_iron"
	return ["soft", "step", "soft", "o_snow", "step"][zone_at(p)]
func _thick(q: Array, deep: float) -> void:
	var h := ConvexPolygonShape3D.new(); var P := PackedVector3Array()
	for i in q.size() / 3:
		P.append(v(q, i * 3))
		if deep > 0.0: P.append(v(q, i * 3) - Vector3(0, deep, 0))
	h.points = P; var c := CollisionShape3D.new(); c.shape = h; solid.add_child(c)
