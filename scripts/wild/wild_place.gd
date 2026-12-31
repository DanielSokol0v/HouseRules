class_name WildPlace extends Place
# арены «Дикой потасовки»: вид из Blender (art/w<карта>_*.res), твёрдое и механизмы из art/wild/<карта>*.json. Положение механизмов считается от общих часов: у всех одинаково
const MAPS := ["factory", "ship", "ice", "manor", "fair"]
const NAMES := {"factory": "СТАРАЯ ФАБРИКА", "ship": "ПИРАТСКИЙ КОРАБЛЬ", "ice": "ЛЕДЯНОЕ ОЗЕРО", "manor": "ЗАБРОШЕННЫЙ ОСОБНЯК", "fair": "БЕЗУМНЫЙ КАРНАВАЛ"}
const BOX := {"plat": [2.4, 0.2, 2.4, 0, -0.06, 0], "gond": [2.44, 0.2, 2.44, 0, -0.1, 0], "berg": [2.7, 0.9, 2.7, 0, -0.46, 0], "mast": [5.6, 0.32, 0.34, 2.8, 0, 0], "shelfd": [2.0, 2.6, 0.42, 1.0, 1.3, 0], "bopper": [0.8, 2.3, 0.8, 0, 1.15, 0], "glove": [0.62, 0.6, 0.62, 0, 0, -0.75], "hook": [1.0, 1.0, 1.0, 0, -3.85, 0], "chand": [1.5, 0.5, 1.5, 0, -1.15, 0]}
const DUST := {"factory": ["6a5a48", 0.8, 0.5], "ship": ["c8b090", 0.1, 1.6], "ice": ["f4f8ff", 0.7, 1.6], "manor": ["54506a", 0.9, 0.5], "fair": ["6a4a68", 0.4, 0.8], "liner": ["5a3a30", 0.0, 0.6], "studio": ["5a4660", 0.0, 0.6]}
var map := "factory"
var solid: StaticBody3D
var movers: Array = []       # {q, n: [тела], x: [исходные места], ...}
var tiles: Array = []        # {n, x, st: -1 цела, t}
var vents: Array = []
var springs: Array[Node3D] = []
var goals: Array[Node3D] = []
var banks: Array[Node3D] = []
var hills: Array[Vector3] = []
var tide: Node3D             # то, что поднимается снизу
var rise := -99.0            # на сколько поднялось: высота поверхности
var base := -6.0
var kill := -6.0             # ниже этого вылет
var heat := 0.0              # 0..1: насколько всё ускорилось
var roll := Vector2.ZERO     # качка: наклон палубы
var _rim: Node3D
var _bits: GPUParticles3D
var _sunl: DirectionalLight3D
var _sky: ProceduralSkyMaterial
var _low0: Array = []
static func create(m := "factory") -> WildPlace: var p := WildPlace.new(); p.id = "wild"; p.map = m; return p
static func v(a: Array, i := 0) -> Vector3: return Vector3(a[i], a[i + 1], a[i + 2])
func _ready() -> void: build(map)
func build(m: String) -> void:
	map = m; for c in get_children(): remove_child(c); c.queue_free()
	info = JSON.parse_string(FileAccess.get_file_as_string("res://art/wild/%s.json" % m)); info.merge({"doors": [], "gates": [], "rooms": [], "signs": []}); game_doors = {}
	movers = []; tiles = []; vents = []; springs = []; goals = []; banks = []; hills = []; tide = null; _rim = null; heat = 0.0; roll = Vector2.ZERO; kill = float(info.low); rise = -99.0
	solid = StaticBody3D.new(); solid.collision_layer = 1; solid.collision_mask = 0; add_child(solid)
	for b: Array in JSON.parse_string(FileAccess.get_file_as_string("res://art/wild/%s_hard.json" % m)):
		var x := v(b, 3); var y := v(b, 6); var z := v(b, 9); var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = Vector3(x.length(), y.length(), z.length()); c.shape = s; c.transform = Transform3D(Basis(x.normalized(), y.normalized(), z.normalized()).orthonormalized(), v(b)); solid.add_child(c)
	var pre := "w%s_" % m
	for f in ResourceLoader.list_directory("res://art"):
		if not f.begins_with(pre) or not f.ends_with(".res"): continue
		var o := MeshInstance3D.new(); o.mesh = load("res://art/" + f); o.layers = 16; o.name = f.get_basename(); add_child(o)
		for i in o.mesh.get_surface_count(): o.set_surface_override_material(i, Kit.tact_mat(o.mesh.surface_get_name(i).get_slice("|", 1)))
	_air(); _low(); _gear(); _apply()
func _air() -> void:
	var a: Dictionary = info.air; _sky = ProceduralSkyMaterial.new(); _sky.sky_top_color = Color(a.sky[0]); _sky.sky_horizon_color = Color(a.sky[1]); _sky.ground_horizon_color = Color(a.sky[1]); _sky.ground_bottom_color = Color(a.sky[2]); _sky.sun_angle_max = 14.0; var s := Sky.new(); s.sky_material = _sky; s.radiance_size = Sky.RADIANCE_SIZE_64
	env.background_mode = Environment.BG_SKY; env.sky = s; env.sky_rotation = Vector3.ZERO; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(a.amb[0]); env.ambient_light_energy = a.amb[1]; env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = a.exp; env.glow_enabled = true; env.glow_intensity = 0.5; env.glow_bloom = 0.03; env.glow_hdr_threshold = 1.2
	env.ssao_enabled = Gfx.high; env.ssao_radius = 0.7; env.ssao_intensity = 1.8; env.fog_enabled = true; env.fog_light_color = Color(a.fog[0]); env.fog_density = a.fog[1]; env.fog_sky_affect = 0.2; env.adjustment_enabled = true; env.adjustment_saturation = 1.12; env.adjustment_contrast = 1.06
	var d := v(a.dir).normalized(); _sunl = DirectionalLight3D.new(); _sunl.basis = Basis.looking_at(-d); _sunl.light_color = Color(a.sun[0]); _sunl.light_energy = a.sun[1]; _sunl.shadow_enabled = true; _sunl.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; _sunl.directional_shadow_max_distance = 48.0; _sunl.shadow_bias = 0.04; _sunl.shadow_normal_bias = 1.3; add_child(_sunl)
	if map == "factory": _sunl.light_cull_mask = 0xFFFFF & ~16
	var u: Array = DUST.get(map, DUST.ice); Kit.tact_air(Color(a.sky[0]), Color(a.sky[1]), Color(u[0]), u[1], u[2]); Kit.surround(Color(a.sky[0]), Color(a.sky[1]), d)
	for q: Array in info.lamps: var l := OmniLight3D.new(); l.position = v(q); l.light_color = Color("ffb868"); l.light_energy = 1.4 * float(q[3]); l.omni_range = 6.0; l.light_cull_mask = 0xFFFFF & ~16; l.distance_fade_enabled = true; l.distance_fade_begin = 24.0; l.distance_fade_length = 6.0; add_child(l)
	for q: Array in info.fire: var k: float = q[3]; var fl := Gfx.bits(int(6 + 9 * k), 0.7, Vector3(0.16, 0.03, 0.16) * k, Vector3.UP, 0.9 * k + 0.2, Vector2(0.42, 0.55) * k, Color(2.4, 1.1, 0.35), "flame", Vector3(0, 1.2, 0), 12.0); fl.position = v(q); fl.visibility_range_end = 45.0; add_child(fl)
	var g: GPUParticles3D
	match String(info.bits):
		"spark": g = Gfx.sparks(150, 6.0, Vector3(16, 5, 12), Vector3(0.1, 1, 0.1), 0.6, 0.022, Color(2.2, 0.9, 0.3, 0.9))
		"spray": g = Gfx.sparks(110, 7.0, Vector3(20, 4, 14), Vector3(1, 0.1, 0.4), 1.0, 0.024, Color(1.0, 0.95, 0.9, 0.5))
		"snow": g = Gfx.sparks(560, 7.0, Vector3(20, 6, 20), Vector3(0.8, -1.1, 0.4), 0.4, 0.035, Color(1, 1, 1, 0.9))
		"moth": g = Gfx.sparks(150, 9.0, Vector3(14, 4, 12), Vector3(0.4, 0.2, 0.3), 0.15, 0.024, Color(1.0, 0.85, 0.5, 0.6))
		_: g = Gfx.sparks(200, 8.0, Vector3(16, 6, 14), Vector3(0.4, -0.8, 0.2), 0.35, 0.05, Color(1.5, 0.8, 1.2, 0.9))
	g.position.y = 4.0; add_child(g); _bits = g
func _low() -> void:   # что внизу: расплав, море, прорубь, туман
	tide = Node3D.new(); add_child(tide); base = -8.3 if map == "factory" else float(info.get("sea", info.get("water", info.get("mist", -7.5)))); var o := MeshInstance3D.new(); var p := PlaneMesh.new(); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	match map:
		"factory": p.size = Vector2(56, 46); o.material_override = Gfx.mat("lava"); var l := OmniLight3D.new(); l.light_color = Color("ff7a30"); l.light_energy = 2.5; l.omni_range = 16.0; l.position.y = 2.0; l.light_cull_mask = 0xFFFFF & ~16; tide.add_child(l)
		"ship": p.size = Vector2(420, 420); o.material_override = Gfx.mat("water", {"deep": Color("0c3a4c"), "slime": Color("2a7a86"), "glow": Color("ffd8a8")})
		_ when info.has("water"): p.size = Vector2(30, 30) if map == "ice" else Vector2(110, 110); o.material_override = Gfx.mat("water", {"deep": Color("0a2c4a"), "slime": Color("3a86b0"), "glow": Color("c8ecff")})
		_:
			for i in 3: var q := QuadMesh.new(); q.size = Vector2(120, 120); var n := MeshInstance3D.new(); n.mesh = q; n.material_override = Gfx.mat("mist", {"amount": 0.55}); n.position.y = -0.4 + i * 0.7; n.rotation.x = -PI / 2; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; tide.add_child(n)
	if p.size != Vector2(2, 2): o.mesh = p; tide.add_child(o)
	tide.position.y = base
func _body(k: String, x: Transform3D, h: Array, mv := true) -> AnimatableBody3D:
	var b := AnimatableBody3D.new(); b.sync_to_physics = false; b.collision_layer = 1; b.collision_mask = 0; if mv: b.set_meta("mv", true)
	if h: var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = Vector3(h[0], h[1], h[2]); c.shape = s; c.position = Vector3(h[3], h[4], h[5]); b.add_child(c)
	var o := Kit.kart("c_v_" + k); o.layers = 2; b.add_child(o); add_child(b); b.transform = x; return b
func _gear() -> void:
	for q: Dictionary in info.mov:
		var x := Transform3D(Basis(Vector3.UP, float(q.yaw)), v(q.p)); var e := {"q": q, "n": [], "x": x, "t": 0.0, "st": 0, "v": Vector3.ZERO}
		match String(q.k):
			"wheel":
				for i in int(q.n): e.n.append(_body("gond", x, BOX.gond))
				_rim = Kit.kart("c_v_rimw"); _rim.layers = 2; _rim.position = x.origin; add_child(_rim)
			"stair":
				var b := _body("stairs", x, []); var c := CollisionShape3D.new(); var s := BoxShape3D.new(); var an := atan2(2.4, 3.2); s.size = Vector3(4.0, 0.2, 1.7); c.shape = s; c.transform = Transform3D(Basis(Vector3.BACK, an), Vector3(1.6, 1.2, 0) + Basis(Vector3.BACK, an) * Vector3(0, -0.08, 0)); b.add_child(c); e.n.append(b)
			"spin":
				if q.m == "disc":
					var b := _body("disc", x, []); var c := CollisionShape3D.new(); var s := CylinderShape3D.new(); s.radius = 3.2; s.height = 0.5; c.shape = s; c.position.y = -0.25; b.add_child(c); e.n.append(b)
				else: e.n.append(_body(q.m, x, BOX[q.m]))
			_: e.n.append(_body(q.m, x, BOX[q.m]))
		movers.append(e)
	for q: Array in info.tile:
		var b := _body(q[4], Transform3D(Basis(Vector3.UP, q[3]), v(q)), [2.0, 0.3, 2.0, 0, -0.15, 0], false); b.set_meta("tile", tiles.size()); tiles.append({"n": b, "x": b.transform, "st": -1.0, "gone": false})
	for q: Array in info.spring: var o := Kit.kart("c_v_tramp"); o.layers = 2; o.position = v(q); add_child(o); springs.append(o)
	for q: Array in info.hill: hills.append(v(q))
	for q: Dictionary in info.vent:
		var p := v(q.p); var g: GPUParticles3D
		if q.k == "steam": g = Gfx.bits(34, 0.9, Vector3(0.35, 0.05, 0.35), Vector3.UP, 7.5, Vector2(1.0, 1.0), Color(0.95, 0.95, 1.0, 0.42), "smoke", Vector3.ZERO, 9.0)
		else: g = Gfx.bits(80, 1.3, Vector3(9.0, 2.2, 9.0), v(q.dir), 13.0, Vector2(0.05, 1.4), Color(0.95, 1.0, 1.1, 0.5), "streak", Vector3.ZERO, 4.0); p -= v(q.dir) * 6.0
		g.position = p; add_child(g); g.emitting = false; vents.append({"q": q, "fx": g, "was": false})
	for q: Array in info.zip: _line(v(q), v(q, 3))
func _line(a: Vector3, b: Vector3) -> void: var o := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 0.03; c.bottom_radius = 0.03; c.height = a.distance_to(b); c.radial_segments = 6; o.mesh = c; o.material_override = Kit.kart_mat("coir"); o.layers = 2; var y := (b - a).normalized(); var x := y.cross(Vector3.UP).normalized(); o.basis = Basis(x, y, x.cross(y)); o.position = (a + b) / 2.0; add_child(o)
func extras(mode: String) -> void:   # ворота и копилки нужны не всем правилам
	for o: Node3D in goals + banks: o.queue_free()
	goals = []; banks = []
	if mode == "ball":
		for i in 2: var q: Array = info.goal[i]; var o := Kit.kart("c_v_goal"); o.layers = 2; o.position = v(q); o.rotation.y = float(q[3]); add_child(o); goals.append(o); _halo(o.position, [WildUI.TEAM[0], WildUI.TEAM[1]][i], 1.9)
	elif mode == "loot": for i in 2: var o := Kit.kart("c_v_bank"); o.layers = 2; o.position = v(info.bank[i]); add_child(o); banks.append(o)
var _hal: Array[Node3D] = []
func _halo(p: Vector3, c: Color, r: float) -> Node3D:
	var o := MeshInstance3D.new(); var m := TorusMesh.new(); m.inner_radius = r - 0.09; m.outer_radius = r; m.rings = 48; m.ring_segments = 5; o.mesh = m; var s := StandardMaterial3D.new(); s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.albedo_color = c * 1.7; o.material_override = s; o.scale.y = 0.35; o.position = p + Vector3(0, 0.05, 0); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o); _hal.append(o); return o
func wipe() -> void:
	for o in _hal: if is_instance_valid(o): o.queue_free()
	_hal = []
static func trap(t: float, per: float, w: float) -> float: return MessPlace.trap(t, per, w)
var _pc := -1.0
var _hc := 0.0               # часы механизмов: с жаром идут быстрее
func turn(c: float, d: float) -> void:   # c общие часы
	_t += d
	for e: Dictionary in movers:
		var q: Dictionary = e.q; var x: Transform3D = e.x; var ph: float = q.get("ph", 0.0); var n: Array = e.n; var was: Vector3 = n[0].position
		match String(q.k):
			"lift": x.origin.y += float(q.amp) * trap(c + ph, q.per, 0.2)
			"pend": var a := sin(c * TAU / float(q.per)) * float(q.amp); var ax := Vector3(sin(c * 0.11), 0, cos(c * 0.11)); x.basis = Basis(ax, a) * x.basis
			"spin":
				if q.has("sway"): x.basis = Basis(Vector3.UP, float(q.off) + sin(c * TAU / float(q.per)) * float(q.sway))
				else: x.basis = Basis(Vector3.UP, c * float(q.rate) * (1.0 if fposmod(c, 44.0) < 22.0 else 1.0))
			"stair": x.basis = Basis(Vector3.UP, float(q.yaw) + (PI / 2 if is_zero_approx(float(q.yaw)) else -PI / 2) * (0.5 + 0.5 * trap(c + ph, q.per, 0.32)))
			"door": x.origin.x += float(q.open) * (0.5 + 0.5 * trap(c + ph, q.per, 0.3))
			"orbit": var a := c * TAU / float(q.per) + ph / 8.0 * PI; x.origin += Vector3(cos(a) * float(q.r), sin(c * 1.1 + ph) * 0.05, sin(a) * float(q.r)); x.basis = Basis(Vector3.UP, -a * 0.6)
			"bop": var a := sin(c * 2.6 + ph) * 0.22; x.basis = Basis(Vector3(cos(c * 0.7 + ph), 0, sin(c * 0.7 + ph)), a + e.v.length() * sin(c * 9.0) * 0.4); e.v = (e.v as Vector3).move_toward(Vector3.ZERO, d * 1.2)
			"glove": var u := fposmod(c + ph, float(q.per)); e.out = u < 0.28; x.origin += x.basis * Vector3(0, 0, -float(q.reach) * (smoothstep(0.0, 0.14, u) if u < 0.5 else 1.0 - smoothstep(0.5, 1.5, u)))
			"chand":
				if e.st == 1:
					e.t += d; x.origin += Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 0.03; if e.t > 1.2: e.st = 2; e.t = 0.0; e.y = 0.0; e.vy = 0.0
				elif e.st == 2:
					e.vy += 16.0 * d; e.y = minf(e.y + e.vy * d, float(e.x.origin.y) - 1.46); x.origin.y -= e.y; if e.y >= float(e.x.origin.y) - 1.46 and e.t == 0.0: e.t = 0.01; Snd.at("w_chand", n[0], 2.0); _debris(x.origin - Vector3(0, 1.3, 0), Color(1.0, 0.85, 0.5))
					if e.t > 0.0: e.t += d; if e.t > 5.0: e.st = 3
				elif e.st == 3: e.y = move_toward(e.y, 0.0, d * 2.2); x.origin.y -= e.y; if e.y <= 0.0: e.st = 0; e.t = 0.0
			"wheel":
				for i in n.size(): var a := c * TAU / float(q.per) + TAU * i / n.size(); n[i].transform = Transform3D(Basis(), x.origin + Vector3(0, cos(a), sin(a)) * float(q.r) - Vector3(0, 0.0, 0))
				_rim.rotation.x = c * TAU / float(q.per); continue
		n[0].transform = x; if d > 0.0 and not q.k in ["bop"]: e.v = (x.origin - was) / d
	for i in tiles.size():
		var e: Dictionary = tiles[i]; if e.st < 0.0: continue
		e.st += d; var t: float = e.st; var n: Node3D = e.n; (n.get_child(0) as CollisionShape3D).disabled = t > 1.3 and (e.gone or t < 9.4)
		if t < 1.3: n.position = e.x.origin + Vector3(randf_range(-1, 1), -t * 0.03, randf_range(-1, 1)) * 0.03
		elif t < 9.4 or e.gone:
			n.visible = t < 4.0; n.position = e.x.origin - Vector3(0, minf(30.0, 8.0 * (t - 1.3) * (t - 1.3)), 0); n.rotation.x = (t - 1.3) * 0.8 * (1.0 if i % 2 else -1.0)
		elif t < 10.2: n.visible = true; n.transform = Transform3D(e.x.basis.scaled(Vector3.ONE * lerpf(0.05, 1.0, smoothstep(9.4, 10.2, t))), e.x.origin)
		else: n.transform = e.x; e.st = -1.0
	for e: Dictionary in vents:
		var q: Dictionary = e.q; var off: float = float(q.off) * (1.0 - 0.5 * heat); var on_ := fposmod(c + float(q.ph), float(q.on) + off) < float(q.on)
		if on_ != e.was: e.was = on_; (e.fx as GPUParticles3D).emitting = on_; if on_: Snd.at("o_steam" if q.k == "steam" else "o_wind", e.fx, -4.0 if q.k == "steam" else 0.0, randf_range(0.93, 1.07))
	for o in springs: var u: float = o.get_meta("u", 0.0); if u > 0.0: u = maxf(0.0, u - d * 1.8); o.set_meta("u", u); o.scale.y = 1.0 + sin(u * 22.0) * 0.5 * u
	if map == "ship": roll = Vector2(sin(c * 0.62), sin(c * 0.41 + 1.0) * 0.5) * (0.022 + 0.05 * heat); env.sky_rotation = Vector3(roll.x, 0, roll.y); tide.rotation = Vector3(roll.x, 0, roll.y) * 0.45
	tide.position.y = lerpf(tide.position.y, maxf(base, rise) + (sin(c * 0.62) * 0.18 if map == "ship" else 0.0), 1.0 - exp(-2.0 * d)); kill = maxf(float(info.low), rise + 0.12 if rise > -50.0 else -99.0)
func _debris(p: Vector3, c: Color, n := 24) -> void: var b := Gfx.burst(Gfx.bits(n, 0.9, Vector3(0.7, 0.05, 0.7), Vector3.UP, 4.0, Vector2(0.10, 0.10), c, "dot", Vector3(0, -9, 0), 70.0)); b.position = p; add_child(b); var t := b.create_tween(); t.tween_interval(2.0); t.tween_callback(b.queue_free)
func drop(i: int, forever: bool) -> void:   # плита трещит и падает
	var e: Dictionary = tiles[i]; if e.st >= 0.0: e.gone = e.gone or forever; return
	e.st = 0.0; e.gone = forever; Snd.at("o_ice" if info.has("ice") else "o_crack", e.n, -4.0, randf_range(0.9, 1.1)); _debris(e.x.origin, Color(0.85, 0.95, 1.1) if info.has("ice") else Color(0.6, 0.42, 0.26), 12)
func fall(i: int) -> void: var e: Dictionary = movers[i]; if e.q.k == "chand" and e.st == 0: e.st = 1; e.t = 0.0; Snd.at("o_creak", e.n[0], 2.0)
func mend() -> void:   # всё целое перед новым раундом
	for e: Dictionary in tiles: e.st = -1.0; e.gone = false; e.n.visible = true; e.n.transform = e.x; (e.n.get_child(0) as CollisionShape3D).disabled = false
	for e: Dictionary in movers: if e.q.k == "chand": e.st = 0; e.t = 0.0
	rise = -99.0; heat = 0.0
func breath(p: Vector3) -> Vector3:   # ветер и пар в точке, y вверх
	for e: Dictionary in vents:
		if not e.was: continue
		var o := v(e.q.p); var r := Vector2(p.x - o.x, p.z - o.z).length()
		if e.q.k == "steam":
			if r < 0.95 and p.y > o.y - 0.3 and p.y < o.y + 2.4: return Vector3(0, float(e.q.v), 0)
		elif r < float(e.q.r): return v(e.q.dir) * float(e.q.v) * (0.8 + 0.6 * heat)
	return Vector3.ZERO
func flow(p: Vector3) -> Vector3:   # скорость ленты под ногами
	for b: Array in info.belt: if absf(p.x - b[0]) < b[3] / 2.0 and absf(p.z - b[2]) < b[4] / 2.0 and absf(p.y - b[1]) < 0.5: return Vector3(float(b[5]) * (1.0 + heat), 0, 0)
	return Vector3.ZERO
func slick() -> bool: return map == "ice"
func bed() -> void: Snd.bed("b_w_" + map, -20.0, self)
func sole(p: Vector3) -> String:
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.3, 0), p - Vector3(0, 0.5, 0), 1)); if h.is_empty(): return "step"
	match map:
		"factory": return "t_iron" if h.collider.has_meta("mv") or h.collider.has_meta("tile") or p.y > 1.5 or absf(absf(p.x) - 8.0) < 2.0 else "step"
		"ship", "fair": return "wood"
		"ice": return "step" if h.collider.has_meta("tile") else "o_snow"
	return "wood" if h.collider.has_meta("mv") or h.collider.has_meta("tile") or p.y > 1.5 else "step"
func spot(i: int) -> Vector3: var l: Array = info.spawn; return v(l[posmod(i * 5 + i / l.size(), l.size())])
func _process(_d: float) -> void: pass
func _apply() -> void: RenderingServer.global_shader_parameter_set("mood", 0.0); RenderingServer.global_shader_parameter_set("flash", 0.0); RenderingServer.global_shader_parameter_set("power", 1.0)
