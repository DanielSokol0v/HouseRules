class_name TactPlace extends Place
# карта «ТАКТИКИ»: твёрдое, точки и сетка ходов из чертежа art/tact/<карта>.json, вид из Blender (art/tm_<карта>_*.res), пока его нет, серые коробки
const MAPS := ["ash", "plague", "citadel", "factory", "carnival"]
const TITLE := {"range": "Оружейная", "ash": "Пепельный перевал", "plague": "Чумной квартал", "citadel": "Чёрная цитадель", "factory": "Заброшенная фабрика", "carnival": "Карнавал мертвецов"}
const ABOUT := {"ash": "Торговый город в пустыне. Длинная улица, мост и тоннели.", "plague": "Старый город после мора. Узкие улицы, арки и дворы.", "citadel": "Крепость с галереями и башнями. Держите высоту.", "factory": "Цеха, мостики над конвейером и коридоры в два этажа.", "carnival": "Кукольный театр, комната зеркал и карусель, которая всё ещё едет."}
# солнце: откуда, цвет, сила; небо: верх, горизонт, земля; дымка: цвет, плотность; выдержка
const AIR := {
	"range": {"sun": [Vector3(0.3, 1, 0.2), "ffd9a0", 0.0], "sky": ["100c14", "18121c", "0a080c"], "fog": ["2a1c18", 0.004], "exp": 1.35, "amb": ["8a7a78", 0.55]},
	"ash": {"sun": [Vector3(0.55, 0.62, 0.38), "ffd29a", 2.1], "sky": ["4d6f9a", "e2b988", "7a5c40"], "fog": ["d9ae7e", 0.0045], "exp": 1.05, "amb": ["b9a7a0", 0.75]},
	"plague": {"sun": [Vector3(-0.5, 0.45, 0.55), "c8d0ff", 1.1], "sky": ["2c3a4a", "8a9a8a", "2a3028"], "fog": ["7a8c7c", 0.012], "exp": 1.15, "amb": ["93a59a", 0.7]},
	"citadel": {"sun": [Vector3(0.6, 0.30, -0.45), "ff9a62", 2.0], "sky": ["2a2440", "d0684a", "2a1c24"], "fog": ["a85e50", 0.005], "exp": 1.10, "amb": ["8a7494", 0.75]},
	"factory": {"sun": [Vector3(-0.35, 0.8, -0.3), "ffe6c0", 1.3], "sky": ["56606a", "a8a08c", "38342e"], "fog": ["8a8272", 0.007], "exp": 1.10, "amb": ["9a968e", 0.7]},
	"carnival": {"sun": [Vector3(0.4, 0.6, -0.5), "8fa6ff", 1.0], "sky": ["0c1030", "4a2a5a", "0c0a14"], "fog": ["4a3a6a", 0.009], "exp": 1.25, "amb": ["7a70a8", 0.75]}}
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
	tex = load("res://art/tact/%s_map.png" % m); var by := {}; var look := not ResourceLoader.exists("res://art/tm_%s_room.res" % m)
	for b: Array in info.solid:
		var k: String = b[12]
		if not k in by: var s := StaticBody3D.new(); s.collision_layer = 1; s.collision_mask = 0; s.set_meta("mat", k); add_child(s); by[k] = s; solids.append(s)
		var x := Vector3(b[3], b[4], b[5]); var y := Vector3(b[6], b[7], b[8]); var z := Vector3(b[9], b[10], b[11]); var c := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(x.length(), y.length(), z.length()); c.shape = bx; c.transform = Transform3D(Basis(x.normalized(), y.normalized(), z.normalized()), Vector3(b[0], b[1], b[2])); by[k].add_child(c)
		if look: var o := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = bx.size; o.mesh = bm; o.transform = c.transform; o.material_override = _grey(k); add_child(o)
	if not look: _dress()
	_apply()
static var _gm := {}
static func _grey(k: String) -> Material:
	if not k in _gm: var m := StandardMaterial3D.new(); m.albedo_color = Color({"s": "a89478", "w": "8a5a34", "m": "70808c", "d": "c8aa78", "c": "a04838", "r": "5a6a78"}.get(k, "888888")); m.roughness = 0.9; m.uv1_triplanar = true; m.uv1_world_triplanar = true; m.uv1_scale = Vector3.ONE; m.albedo_texture = load("res://art/tex/stone.res") if k == "s" else null; _gm[k] = m
	return _gm[k]
func struck(_segs: Array, _k: String) -> void: pass
func _dress() -> void: pass
func _air() -> void:
	var a: Dictionary = AIR[map]; var sky := ProceduralSkyMaterial.new(); sky.sky_top_color = Color(a.sky[0]); sky.sky_horizon_color = Color(a.sky[1]); sky.ground_horizon_color = Color(a.sky[1]); sky.ground_bottom_color = Color(a.sky[2]); sky.sun_angle_max = 12.0; var s := Sky.new(); s.sky_material = sky; env.background_mode = Environment.BG_SKY; env.sky = s
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(a.amb[0]); env.ambient_light_energy = a.amb[1]; env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = a.exp; env.glow_enabled = true; env.glow_intensity = 0.5; env.glow_bloom = 0.03; env.glow_hdr_threshold = 1.2; env.ssao_enabled = Gfx.high; env.ssao_radius = 0.7; env.ssao_intensity = 1.8
	env.fog_enabled = true; env.fog_light_color = Color(a.fog[0]); env.fog_density = a.fog[1]; env.fog_sky_affect = 0.25; env.adjustment_enabled = true; env.adjustment_saturation = 1.10; env.adjustment_contrast = 1.06
	_sunl = DirectionalLight3D.new(); var v: Vector3 = a.sun[0]; _sunl.basis = Basis.looking_at(-v.normalized()); _sunl.light_color = Color(a.sun[1]); _sunl.light_energy = a.sun[2]; _sunl.visible = float(a.sun[2]) > 0.0; _sunl.shadow_enabled = true; _sunl.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; _sunl.directional_shadow_max_distance = 46.0; _sunl.shadow_bias = 0.04; _sunl.shadow_normal_bias = 1.2; add_child(_sunl); Kit.surround(Color(a.sky[0]), Color(a.sky[1]), v.normalized())
func _process(_d: float) -> void: pass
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
