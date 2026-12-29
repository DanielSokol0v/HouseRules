class_name TactPlace extends Place
# карта «ТАКТИКИ»: твёрдое, точки и сетка ходов из чертежа art/tact/<карта>.json, вид из Blender (art/tm_<карта>_*.res), пока его нет, серые коробки
const MAPS := ["ash", "plague", "citadel", "factory", "carnival"]
const TITLE := {"range": "Оружейная", "ash": "Пепельный перевал", "plague": "Чумной квартал", "citadel": "Чёрная цитадель", "factory": "Заброшенная фабрика", "carnival": "Карнавал мертвецов"}
const ABOUT := {"ash": "Торговый город в пустыне. Длинная улица, мост и тоннели.", "plague": "Старый город после мора. Узкие улицы, арки и дворы.", "citadel": "Крепость с галереями и башнями. Держите высоту.", "factory": "Цеха, мостики над конвейером и коридоры в два этажа.", "carnival": "Кукольный театр, комната зеркал и карусель, которая всё ещё едет."}
# солнце: откуда, цвет, сила; небо: верх, горизонт, земля; дымка: цвет, плотность; выдержка
const AIR := {
	"range": {"sun": [Vector3(0.3, 1, 0.2), "ffd9a0", 0.0], "sky": ["100c14", "18121c", "0a080c"], "fog": ["2a1c18", 0.004], "exp": 1.7, "amb": ["8a7a78", 0.55]},
	"ash": {"sun": [Vector3(0.55, 0.62, 0.38), "ffe0b4", 2.1], "sky": ["3a78c4", "e8cfa8", "7a5c40"], "fog": ["e0c49c", 0.0035], "exp": 1.05, "amb": ["b9a7a0", 0.75]},
	"plague": {"sun": [Vector3(-0.5, 0.45, 0.55), "c8d0ff", 1.1], "sky": ["2c3a4a", "8a9a8a", "2a3028"], "fog": ["8a9c8a", 0.008], "exp": 1.3, "amb": ["93a59a", 0.7]},
	"citadel": {"sun": [Vector3(0.6, 0.30, -0.45), "ffbc88", 2.2], "sky": ["3a3a6a", "e89a70", "2a1c24"], "fog": ["b88a80", 0.004], "exp": 1.22, "amb": ["8a7494", 0.75]},
	"factory": {"sun": [Vector3(-0.35, 0.8, -0.3), "ffe6c0", 1.3], "sky": ["56606a", "a8a08c", "38342e"], "fog": ["8a8272", 0.007], "exp": 1.10, "amb": ["9a968e", 0.7]},
	"carnival": {"sun": [Vector3(0.4, 0.6, -0.5), "b8c4ff", 1.3], "sky": ["141a4a", "6a3a7a", "0c0a14"], "fog": ["5a4a7a", 0.006], "exp": 1.4, "amb": ["7a70a8", 0.75]}}
var map := "range"
var nav: AStar3D
var solids: Array[StaticBody3D] = []
var tex: Texture2D           # план для угла экрана
var _sunl: DirectionalLight3D
var _kids: Array[Node] = []
static func create(m := "range") -> TactPlace: var p := TactPlace.new(); p.id = "tact"; p.map = m; return p
func _ready() -> void: build(map)
func build(m: String) -> void:
	map = m; for c in get_children(): remove_child(c); c.queue_free()
	info = JSON.parse_string(FileAccess.get_file_as_string("res://art/tact/%s.json" % m)); info.merge({"doors": [], "gates": [], "rooms": [], "signs": []}); solids = []; nav = null; game_doors = {}; _air()
	tex = load("res://art/tact/%s_map.png" % m); var by := {}; var grey := not ResourceLoader.exists("res://art/tm_%s_11.res" % m)
	for b: Array in info.solid:
		var k: String = b[12]
		if not k in by: var s := StaticBody3D.new(); s.collision_layer = 1; s.collision_mask = 0; s.set_meta("mat", k); add_child(s); by[k] = s; solids.append(s)
		var x := Vector3(b[3], b[4], b[5]); var y := Vector3(b[6], b[7], b[8]); var z := Vector3(b[9], b[10], b[11]); var c := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(x.length(), y.length(), z.length()); c.shape = bx; c.transform = Transform3D(Basis(x.normalized(), y.normalized(), z.normalized()), Vector3(b[0], b[1], b[2])); by[k].add_child(c)
		if grey: var o := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = bx.size; o.mesh = bm; o.transform = c.transform; o.material_override = _grey(k); add_child(o)
	Guns.mask = 1
	if not grey: _dress(); _lively(); _shell()
	_apply()
static var _gm := {}
static func _grey(k: String) -> Material:
	if not k in _gm: var m := StandardMaterial3D.new(); m.albedo_color = Color({"s": "a89478", "w": "8a5a34", "m": "70808c", "d": "c8aa78", "c": "a04838", "r": "5a6a78"}.get(k, "888888")); m.roughness = 0.9; m.uv1_triplanar = true; m.uv1_world_triplanar = true; m.uv1_scale = Vector3.ONE; m.albedo_texture = load("res://art/tex/stone.res") if k == "s" else null; _gm[k] = m
	return _gm[k]
func struck(segs: Array, _k: String) -> void:   # пули по мишеням тира
	for m in marks:
		if m.down > 0.0: continue
		var o: Node3D = m.n; for s: Array in segs:
			var z := o.position.z; if (s[0].z - z) * (s[1].z - z) > 0.0: continue
			var h: Vector3 = (s[0] as Vector3).lerp(s[1], (z - s[0].z) / (s[1].z - s[0].z)) - o.position; if absf(h.x) > 0.25 or h.y < 0.1 or h.y > 1.25: continue
			var top := h.y > 0.78; m.down = 1.6; Snd.at("t_markh" if top else "t_mark", o, -4.0, randf_range(0.95, 1.05)); o.add_child(Gfx.burst(Gfx.bits(10, 0.5, Vector3.ONE * 0.05, Vector3.BACK, 2.0, Vector2.ONE * 0.05, Color(0.85, 0.65, 0.42), "dot", Vector3(0, -5, 0), 50.0)))
			var w := o.create_tween(); w.tween_property(o, "rotation:x", -1.45, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN); w.tween_property(o, "rotation:x", -1.30, 0.07); w.tween_property(o, "rotation:x", -1.45, 0.07); w.tween_interval(0.9); w.tween_property(o, "rotation:x", 0.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); break
var marks: Array = []
var horses: Array = []
func _lively() -> void:   # огонь, карусель, мишени, стойки с оружием
	marks = []; horses = []; if map != "range": Snd.bed({"carnival": "b_fair"}.get(map, "b_" + map), -21.0, self)
	for q: Array in look.get("fire", []): var k: float = q[3]; var fl := Gfx.bits(int(6 + 10 * k), 0.7, Vector3(0.16, 0.03, 0.16) * k, Vector3.UP, 0.9 * k + 0.2, Vector2(0.42, 0.55) * k, Color(2.4, 1.1, 0.35), "flame", Vector3(0, 1.2, 0), 12.0); fl.position = Vector3(q[0], q[1], q[2]); fl.visibility_range_end = 32.0; add_child(fl)
	for q: Dictionary in look.get("spin", []):
		var c := Node3D.new(); c.position = Vector3(q.p[0], q.p[1], q.p[2]); add_child(c); horses.append(c)
		for i in 9: var h := Kit.kart("c_t_horse%d" % (i % 3)); var a := TAU * i / 9.0; h.set_meta("a", a); h.position = Vector3(cos(a), 0.35, sin(a)) * Vector3(q.r, 1, q.r); h.rotation.y = -a; c.add_child(h)
	if map == "range":
		for q: Array in [[-3.0, -6.6, 0.0], [2.2, -7.4, 0.0], [0.0, -9.6, 1.2], [-2.6, -12.4, 0.0], [3.4, -13.2, 0.7]]: var o := Kit.kart("c_t_dummy"); o.position = Vector3(q[0], 0.0, q[1]); add_child(o); marks.append({"n": o, "x": q[0], "go": q[2], "down": 0.0})
		var arms: Array = Guns.ALL.keys().filter(func(k: String) -> bool: return Guns.is_gun(k) and Guns.slot(k) == 1); var n := 0
		for q: Array in look.get("racks", []):
			for i in 6: var o := Guns.model(arms[n % arms.size()]); n += 1; o.transform = Transform3D(Basis(Vector3.UP, q[3]), Vector3(q[0], q[1], q[2])) * Transform3D(Basis(Vector3.BACK, 0.0) * Basis(Vector3.UP, PI / 2 if i % 2 else -PI / 2), Vector3((-0.24 if i % 2 else 0.24) * q[4], 0.36 + 0.29 * i, 0.06)); add_child(o)
const DUST := {"range": ["3a3034", 0.2, 0.3], "ash": ["d8b27c", 1.0, 1.3], "plague": ["4c5a3a", 0.7, 0.7], "citadel": ["5a4a48", 0.6, 1.2], "factory": ["6a5a48", 0.8, 0.5], "carnival": ["4a3a30", 0.6, 1.0]}
var look := {}                # огни, лошади и прочее живое
const SOFT := ["bulb", "neon", "w_lit", "torch", "pglow", "puddle", "moss", "straw", "page", "wax"]   # свет, трава и мелочь пулю не держат
static func stuff(k: String) -> String:   # из чего сделано то, что видно
	if k in SOFT or k.begins_with("leaf"): return ""
	if k in ["sail", "sailr", "sheet", "linen", "coir", "w_curt", "pane2"]: return "c"
	if k in ["sandm", "sackc", "ground"]: return "d"
	if k == "mirg" or k in ["cast", "brass", "steel", "tin", "copper", "rusty", "gold", "bronze", "bonegold", "f_cor", "f_corr", "f_corg", "f_haz"]: return "m"
	if k in ["beam", "beamd", "wood", "woodlight", "dwood", "floorwood", "bark", "red", "green", "teal", "cream", "cred"] or k.begins_with("n_") or k.begins_with("w_"): return "w"
	return "s"
func _shell() -> void:   # пуля летит по самой модели: между перил и досок пусто, доску пробивает, камень нет
	var by := {}; var pre := "tm_%s_" % map
	for f in ResourceLoader.list_directory("res://art"):
		if not f.begins_with(pre) or not f.ends_with(".res") or f.contains("_far"): continue
		var m: ArrayMesh = load("res://art/" + f)
		for i in m.get_surface_count():
			var k := stuff(m.surface_get_name(i).get_slice("|", 1)); if k == "": continue
			var a := m.surface_get_arrays(i); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ix: Variant = a[Mesh.ARRAY_INDEX]; var o := PackedVector3Array()
			if ix: o.resize(ix.size()); for j: int in ix.size(): o[j] = v[ix[j]]
			else: o = v
			if not k in by: by[k] = PackedVector3Array()
			by[k].append_array(o)
	for k: String in by:
		var c := ConcavePolygonShape3D.new(); c.set_faces(by[k]); var s := StaticBody3D.new(); s.collision_layer = 64; s.collision_mask = 0; s.set_meta("mat", k); var q := CollisionShape3D.new(); q.shape = c; s.add_child(q); add_child(s)
	if by: Guns.mask = 64
func _dress() -> void:
	look = JSON.parse_string(FileAccess.get_file_as_string("res://art/tact/%s_look.json" % map)); var pre := "tm_%s_" % map
	for f in ResourceLoader.list_directory("res://art"):
		if not f.begins_with(pre) or not f.ends_with(".res"): continue
		var o := MeshInstance3D.new(); o.mesh = load("res://art/" + f); o.layers = 16; o.name = f.get_basename(); add_child(o)
		if f.contains("_far"): o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in o.mesh.get_surface_count(): o.set_surface_override_material(i, Kit.tact_mat(o.mesh.surface_get_name(i).get_slice("|", 1)))
	var a: Dictionary = AIR[map]; var u: Array = DUST[map]; Kit.tact_air(Color(a.sky[0]), Color(a.sky[1]), Color(u[0]), u[1], u[2])
	for q: Array in info.lamps: var l := OmniLight3D.new(); l.position = Vector3(q[0], q[1] - 0.3, q[2]); l.light_color = Color("ffb868"); l.light_energy = 1.4 * float(q[3]); l.omni_range = 5.5; l.light_cull_mask = 0xFFFFF & ~16; l.light_specular = 0.6; l.distance_fade_enabled = true; l.distance_fade_begin = 22.0; l.distance_fade_length = 6.0; add_child(l)
func _air() -> void:
	var a: Dictionary = AIR[map]; var sky := ProceduralSkyMaterial.new(); sky.sky_top_color = Color(a.sky[0]); sky.sky_horizon_color = Color(a.sky[1]); sky.ground_horizon_color = Color(a.sky[1]); sky.ground_bottom_color = Color(a.sky[2]); sky.sun_angle_max = 12.0; var s := Sky.new(); s.sky_material = sky; env.background_mode = Environment.BG_SKY; env.sky = s
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(a.amb[0]); env.ambient_light_energy = a.amb[1]; env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = a.exp; env.glow_enabled = true; env.glow_intensity = 0.5; env.glow_bloom = 0.03; env.glow_hdr_threshold = 1.2; env.ssao_enabled = Gfx.high; env.ssao_radius = 0.7; env.ssao_intensity = 1.8
	env.fog_enabled = true; env.fog_light_color = Color(a.fog[0]); env.fog_density = a.fog[1]; env.fog_sky_affect = 0.25; env.adjustment_enabled = true; env.adjustment_saturation = 1.10; env.adjustment_contrast = 1.06
	_sunl = DirectionalLight3D.new(); var v: Vector3 = a.sun[0]; _sunl.basis = Basis.looking_at(-v.normalized()); _sunl.light_color = Color(a.sun[1]); _sunl.light_energy = a.sun[2]; _sunl.visible = float(a.sun[2]) > 0.0; _sunl.shadow_enabled = true; _sunl.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; _sunl.directional_shadow_max_distance = 46.0; _sunl.shadow_bias = 0.04; _sunl.shadow_normal_bias = 1.2; add_child(_sunl); Kit.surround(Color(a.sky[0]), Color(a.sky[1]), v.normalized())
func _process(d: float) -> void:
	_t += d
	for c: Node3D in horses: c.rotation.y -= d * 0.35; for h: Node3D in c.get_children(): h.position.y = 0.42 + 0.20 * sin(_t * 1.5 + float(h.get_meta("a")) * 3.0)
	for m: Dictionary in marks: m.down = maxf(0.0, m.down - d); if m.go > 0.0: m.n.position.x = m.x + sin(_t * 0.8) * m.go
func _apply() -> void: RenderingServer.global_shader_parameter_set("mood", 0.0); RenderingServer.global_shader_parameter_set("flash", 0.0); RenderingServer.global_shader_parameter_set("power", 1.0)
func graph() -> AStar3D:   # сетка ходов нужна только хозяину с ботами
	if nav: return nav
	nav = AStar3D.new(); nav.reserve_space(info.nav.size()); for i: int in info.nav.size(): var p: Array = info.nav[i]; nav.add_point(i, Vector3(p[0], p[1], p[2]))
	for l: Array in info.link: nav.connect_points(l[0], l[1], false)
	return nav
func spot(side: int, i: int) -> Array: var l: Array = info.spawn["ad"[side]]; var s: Array = l[i % l.size()]; return [Vector3(s[0], s[1], s[2]), float(s[3])]
func in_site(p: Vector3) -> String:
	for k: String in info.site: var q: Array = info.site[k]; if p.x > q[0] and p.x < q[2] and p.z > q[1] and p.z < q[3]: return k
	return ""
func in_buy(side: int, p: Vector3) -> bool: var q: Array = info.buy.get("ad"[side], []); return q.size() == 4 and p.x > q[0] and p.x < q[2] and p.z > q[1] and p.z < q[3]
func region(p: Vector3) -> String:
	var best := ""; for r: Array in info.regs: if p.x > r[1] and p.x < r[3] and p.z > r[2] and p.z < r[4] and p.y > float(r[5]) - 0.7: best = r[0]
	return best
func on_map(p: Vector3) -> Vector2: var b: Array = info.box; return Vector2((p.x - b[0]) / (b[2] - b[0]), (p.z - b[1]) / (b[3] - b[1]))
func sole(p: Vector3) -> String:
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.3, 0), p - Vector3(0, 0.5, 0), 1)); return {"w": "wood", "m": "t_iron", "d": "soft"}.get(Guns.mat_of(h), "step") if h else "step"
