class_name QuestPlace extends Place
# мир «Приключения»: кабинет ведущего, тот же кабинет огромным вокруг стола, семь плиток на столе и подземелья под ними. Собирается по раскладке из atlas.gd
const STUDY := Vector3(0, -300, 0)
const BIG := 64.0            # во сколько раз кабинет больше для фигурок
const LOOK := {   # земля: текстура, два цвета, тропа, лужи, шаг текстуры; воздух
	"village": ["ground", "7fa04e", "a3b05a", "c9a674", "6a7a86", 3.0], "forest": ["ground", "4c7a3e", "6f6a34", "8d6a48", "55707a", 3.0], "swamp": ["ground", "5d7038", "4a5348", "6c5a40", "4f6a3c", 3.0], "grave": ["ground", "62706a", "565c74", "7f7884", "4a566a", 3.0], "castle": ["ground", "82a05a", "9aa860", "b4aa9c", "7088a0", 3.0],
	"cave": ["sand", "b0906c", "85705a", "a08870", "6a7078", 4.0], "shroom": ["ground", "7c5a98", "4f7a88", "a686b0", "5a4a90", 3.0], "field": ["sand", "d6b456", "b09a44", "a87c4c", "7a8a90", 4.0], "snow": ["velvet", "eef3ff", "cfdcf2", "b9c6de", "a8c8e8", 2.0]}
var plan := {}
var spots: Array = []        # то же, что в раскладке, плюс node, pup
var W: Node3D                # всё, что пересобирается
var doors_ := {}             # n подземелья -> {lock: Node3D, secret: Node3D}
var _b: StaticBody3D
var _sun: DirectionalLight3D
var _fill: DirectionalLight3D
var _rain: GPUParticles3D
var _snow: GPUParticles3D
var _slots: Array = []
var _bolt := 0.0
var _mix := [0.0, 0.0]       # ночь, гроза
var mood := "day"
var where := "study"         # где сейчас мои глаза
var _sails: Array[Node3D] = []
var _flames: Array[OmniLight3D] = []
var _bob: Array[Node3D] = []
var fire: OmniLight3D
static var _cols: Dictionary
static func create() -> QuestPlace: var p := QuestPlace.new(); p.id = "quest"; return p
func _ready() -> void:
	info = {"doors": [], "gates": [], "rooms": [], "signs": []}; if _cols.is_empty(): _cols = JSON.parse_string(FileAccess.get_file_as_string("res://art/camp_col.json"))
	Kit.surround(Color("8a6a5a"), Color("3a2c44"), Vector3(0.4, 0.75, 0.5).normalized()); env.background_mode = Environment.BG_COLOR; env.background_color = Color("1a1220"); env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = 1.35; env.glow_enabled = true; env.glow_intensity = 0.65; env.glow_bloom = 0.03; env.glow_hdr_threshold = 1.05
	env.ssao_enabled = Gfx.high; env.ssao_radius = 0.8; env.ssao_intensity = 1.8; env.fog_enabled = true; env.fog_sky_affect = 0.0; env.adjustment_enabled = true; env.adjustment_saturation = 1.12; env.adjustment_contrast = 1.04; if Gfx.high: Gfx.air(env, 0.010, Color("b0a0a0")); env.ssr_enabled = false
	_sun = DirectionalLight3D.new(); _sun.shadow_enabled = true; _sun.shadow_blur = 1.2; _sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if Gfx.high else DirectionalLight3D.SHADOW_ORTHOGONAL; _sun.directional_shadow_max_distance = 62.0 if Gfx.high else 34.0; add_child(_sun); _sun.look_at_from_position(Vector3.ZERO, Vector3(-0.42, -0.80, -0.50))
	_fill = DirectionalLight3D.new(); _fill.light_specular = 0.2; add_child(_fill); _fill.look_at_from_position(Vector3.ZERO, Vector3(0.6, -0.35, 0.7)); _study(); Snd.bed("wind", -30.0, self); _tick(0.0)
# ---------- кабинет ----------
func _study() -> void:
	var s := Node3D.new(); s.position = STUDY; add_child(s); var b := StaticBody3D.new(); s.add_child(b); var put := func(n: String, p: Vector3, yaw := 0.0) -> void: var t := Transform3D(Basis(Vector3.UP, yaw), p); var o := Kit.kart("c_" + n); o.transform = t; s.add_child(o); _solid(n, t, b)
	put.call("qroom", Vector3.ZERO); put.call("qtable", Vector3.ZERO)
	for i in 12: var a := (i + 0.5) * TAU / 12; put.call("qchair", Vector3(sin(a), 0, cos(a)) * 2.15, a)
	var lp := func(p: Vector3, c: Color, e: float, r: float, sh := false) -> OmniLight3D: var l := OmniLight3D.new(); l.position = p; l.light_color = c; l.light_energy = e; l.omni_range = r; l.shadow_enabled = sh and Gfx.high; l.set_meta("e", e); s.add_child(l); return l
	fire = lp.call(Vector3(0, 0.9, 4.2), Color("ff8a3c"), 3.2, 9.0, true); _flames.append(fire); _flames.append(lp.call(Vector3(1.0, 1.35, 0.5), Color("ffc070"), 1.5, 4.5)); _flames.append(lp.call(Vector3(-1.0, 1.3, 0.5), Color("ffc070"), 1.2, 4.5)); lp.call(Vector3(0, 4.2, -0.5), Color("ffd8a0"), 2.0, 10.0); lp.call(Vector3(-3.6, 2.6, -4.6), Color("7a98ff"), 1.4, 5.0); lp.call(Vector3(3.6, 2.6, -4.6), Color("7a98ff"), 1.4, 5.0)
	var bl := Node3D.new(); bl.position = Vector3(0, 0.34, 4.55); s.add_child(bl); _blaze(bl, 0.75); var du := Gfx.sparks(90, 12.0, Vector3(5, 2, 4), Vector3(1, 0.1, 0.2), 0.05, 0.02, Color(1.0, 0.8, 0.5, 0.5)); du.position.y = 2.0; s.add_child(du); Snd.at("fire", bl, -6.0, 0.95, true).max_distance = 12.0
func _blaze(n: Node3D, k := 1.0) -> void:
	for q in [["flame", 20, 0.8, Vector2(0.55, 0.75), Color(2.2, 0.85, 0.22), 1.3], ["dot", 10, 1.4, Vector2(0.05, 0.05), Color(3.0, 1.2, 0.3), 1.6]]: var g := Gfx.bits(q[1], q[2], Vector3(0.22, 0.05, 0.12) * k, Vector3.UP, q[5] * k, q[3] * k, q[4], q[0], Vector3(0, 0.5, 0), 14.0); n.add_child(g)
# ---------- сборка ----------
func _solid(n: String, t: Transform3D, body: StaticBody3D = null) -> void: for b: Array in _cols.get(n, []): _box(t * Transform3D(Basis(Vector3(b[3], b[4], b[5]), Vector3(b[6], b[7], b[8]), Vector3(b[9], b[10], b[11])), Vector3(b[0], b[1], b[2])), body)
func _box(t: Transform3D, body: StaticBody3D = null) -> void: var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = t.basis.get_scale(); c.shape = s; c.transform = t.orthonormalized(); (body if body else _b).add_child(c)
func _rod(p: Vector3, r: float, h: float) -> void: var c := CollisionShape3D.new(); var s := CylinderShape3D.new(); s.radius = r; s.height = h; c.shape = s; c.position = p + Vector3(0, h / 2, 0); _b.add_child(c)
func put(n: String, p: Vector3, yaw := 0.0, k := 1.0, solid := true, under: Node3D = null) -> MeshInstance3D:   # n без «c_» для наших, с «p_» для чужих
	var o := Kit.kart(n if n.begins_with("p_") or n.begins_with("it_") else "c_" + n); var t := Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * k), p); o.transform = t; (under if under else W).add_child(o)
	if solid and n in _cols: _solid(n, t if under == null else under.transform * t)
	return o
func _lamp(p: Vector3, c := Color("ffb468"), e := 1.8, r := 7.0, live := false) -> OmniLight3D:
	var l := OmniLight3D.new(); l.position = p; l.light_color = c; l.light_energy = e; l.omni_range = r; l.omni_attenuation = 1.2; l.shadow_enabled = false; l.distance_fade_enabled = true; l.distance_fade_begin = 34.0; l.distance_fade_length = 10.0; l.set_meta("e", e); W.add_child(l); if live: _flames.append(l)
	return l
func high(x: float, z: float) -> float:   # рельеф плитки: холмики там, где ничего не стоит
	var k := Atlas.tile(Vector3(x, 0, z)); if k < 0: return 0.0
	var h := Atlas.hub(k); var q := Vector2(x - h.x, z - h.z); var m := 1.0
	for e in 6: var a := e * TAU / 6; m = minf(m, smoothstep(0.4, 4.0, Atlas.AP - (q.x * sin(a) + q.y * cos(a)))); var u := Vector2(sin(a), cos(a)); var al := q.dot(u); if al > 0.0: m = minf(m, smoothstep(1.4, 3.6, absf(q.x * u.y - q.y * u.x)))
	m = minf(m, smoothstep(6.5, 9.5, q.length())); for c: Array in _slots: m = minf(m, smoothstep(c[2], c[2] + 2.6, Vector2(x - c[0], z - c[1]).length()))
	return m * (0.45 + 0.42 * sin(x * 0.46 + 1.0) * cos(z * 0.41) + 0.16 * sin(x * 1.1 + z * 0.7)) if m > 0.0 else 0.0
func _busy(x: float, z: float, r: float) -> bool:
	for c: Array in _slots: if Vector2(x - c[0], z - c[1]).length() < float(c[2]) + r: return true
	return false
func _road(x: float, z: float, k: int) -> float:   # до ближайшей тропы
	var h := Atlas.hub(k); var q := Vector2(x - h.x, z - h.z); var b := maxf(0.0, q.length() - 3.6) if k else maxf(0.0, q.length() - 5.4)
	for e in 6: var a := e * TAU / 6; var u := Vector2(sin(a), cos(a)); if q.dot(u) > 0.0: b = minf(b, absf(q.x * u.y - q.y * u.x))
	for s in 6:
		var a := Atlas.face(s); var u := Vector2(sin(a), cos(a)); var al := q.dot(u); if al > 0.0 and al < 11.0: b = minf(b, absf(q.x * u.y - q.y * u.x) + 1.15)
	return b
func build(sd: int, story: String) -> void:
	if plan and plan.seed == sd and plan.story == story: return
	wipe(); plan = Atlas.make(sd, story); W = Node3D.new(); W.name = "World"; add_child(W); _b = StaticBody3D.new(); W.add_child(_b); spots = []; for s: Dictionary in plan.spots: spots.append(s.duplicate())
	_slots = []
	for s: Dictionary in spots: if s.tile >= 0: _slots.append([s.p.x, s.p.z, 5.0 if s.sc == "gate" else 3.6 if s.sc != "foe" else 2.6])
	for s in 6: var p := Atlas.slot(0, s, 13.8); _slots.append([p.x, p.z, 4.8])
	seed(sd); _table(); for k in 7: _ground(k); _wood(k)
	_village(); for s: Dictionary in spots: _dress(s)
	for D: Dictionary in plan.deeps: _crypt(D)
	randomize(); _weather()
func wipe() -> void:
	if W: W.queue_free(); W = null
	plan = {}; spots = []; doors_ = {}; _sails.clear(); _bob.clear(); _flames = _flames.filter(func(l: OmniLight3D) -> bool: return is_instance_valid(l) and not l.is_queued_for_deletion() and l.get_parent().get_parent() == self); _rain = null; _snow = null; fight_free()
# ---------- стол ----------
func _table() -> void:
	var y := Atlas.TABLE - 0.81 * BIG; var g := Node3D.new(); g.position = Vector3(0, y, 0); g.scale = Vector3.ONE * BIG; W.add_child(g)
	for q: Array in [["qroom", Vector3.ZERO, 0.0], ["qtable", Vector3.ZERO, 0.0]]: var o := put(q[0], q[1], q[2], 1.0, false, g); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 8: var a := (i + 0.5) * TAU / 8 + PI; if i != 0 and i != 7: put("qchair", Vector3(sin(a), 0, cos(a)) * 2.15, a, 1.0, false, g).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_box(Transform3D(Basis.from_scale(Vector3(210, 2, 210)), Vector3(0, Atlas.TABLE - 1.0, 0)))
	for i in 24: var a := i * TAU / 24; _box(Transform3D(Basis(Vector3.UP, a).scaled(Vector3(26, 16, 1)), Vector3(sin(a), 0, cos(a)) * 95.5 + Vector3(0, 5, 0)))
	var t := Atlas.TABLE; for q: Array in [["p_mug", 82, 0.55, 0.9, 1.0, 5.0, 7.0], ["p_teapot", 84, 4.35, 2.2, 1.0, 6.5, 9.0], ["p_cookie", 74, 0.05, 0.3, 1.0, 3.0, 1.0], ["p_cookie", 78, 0.12, 1.1, 1.0, 3.0, 1.0], ["p_match", 77, 1.52, 0.4, 1.0, 0.0, 0.0], ["p_sugar", 74, 5.72, 0.6, 1.0, 1.9, 3.5], ["p_bigcandle", 82.0, 1.98, 0.0, 1.0, 1.9, 9.0], ["p_bigcandle", 85.0, 2.75, 0.0, 0.8, 1.6, 7.0], ["p_spoon", 80, 3.75, 1.5, 1.0, 0.0, 0.0], ["p_salt", 76, 5.05, 0.4, 1.0, 2.1, 7.0], ["p_jar", 84, 2.5, 0.0, 0.8, 2.9, 7.0], ["p_books", 82, 3.22, 0.7, 7.0, 0.0, 0.0]]:
		var p := Vector3(sin(q[2]), 0, cos(q[2])) * float(q[1]) + Vector3(0, t, 0); put(q[0], p, q[3], q[4], false); if q[5] > 0.0: _rod(p, q[5], q[6])
		if q[0] == "p_bigcandle": _lamp(p + Vector3(0, 11.5 * float(q[4]), 0), Color("ffb060"), 5.0, 26.0, true)
		if q[0] == "p_books": _box(Transform3D(Basis(Vector3.UP, q[3]).scaled(Vector3(7, 5.6, 5.6)), p + Vector3(0, 2.8, 0)))
	for q: Array in [[78, 5.4, 4.2, 0.9], [71, 2.1, 3.0, 2.0]]: var d := Die.make(q[2]); d.position = Vector3(sin(q[1]) * q[0], t + 0.80 * float(q[2]), cos(q[1]) * q[0]); d.still(1 + int(q[0]) % 20); d.rotate_y(q[3]); W.add_child(d); _rod(d.position - Vector3(0, 0.8 * float(q[2]), 0), q[2] * 0.8, q[2] * 1.6)
	for e in 6:   # канты и линейки-сходни вниз на стол
		var a := e * TAU / 6 + 0.0; for k in 7:
			var h := Atlas.hub(k); var n := Vector3(sin(a), 0, cos(a)); var p := h + n * (Atlas.AP + 0.25); var beyond := h + n * Atlas.STEP; var outer := true; for j in 7: if Atlas.hub(j).distance_to(beyond) < 1.0: outer = false
			if not outer and (h.x > beyond.x + 0.01 or (absf(h.x - beyond.x) < 0.02 and h.z > beyond.z)): continue
			put("qedge", p, a, 1.0, false); _box(Transform3D(Basis(Vector3.UP, a).scaled(Vector3(24.3, 1.0, 0.56)), p + Vector3(0, -0.47, 0)))
			if outer:
				put("qskirt", p, a, 1.0, false); _box(Transform3D(Basis(Vector3.UP, a).scaled(Vector3(24, 1.8, 1.0)), p + Vector3(0, -0.98, 0) - n * 0.4))
				if k > 0 and e == k - 1: _ruler(p + n * 0.1, a)
func _ruler(p: Vector3, a: float) -> void:
	var L := 7.4; var tilt := asin(1.9 / L); var b := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, tilt); var c := p + Vector3(0, -0.98, 0) + Vector3(sin(a), 0, cos(a)) * (L * cos(tilt) / 2); var m := MeshInstance3D.new(); var x := BoxMesh.new(); x.size = Vector3(2.4, 0.14, L); m.mesh = x; m.material_override = Kit.mat("woodlight", false, false); m.transform = Transform3D(b, c); W.add_child(m); _box(Transform3D(b.scaled_local(Vector3(2.4, 0.14, L)), c))
	for i in 15: var t := MeshInstance3D.new(); var y := BoxMesh.new(); y.size = Vector3(0.9 if i % 5 == 0 else 0.5, 0.006, 0.05); t.mesh = y; var s := StandardMaterial3D.new(); s.albedo_color = Color("2a1a18"); t.material_override = s; t.position = Vector3(1.2 - y.size.x / 2, 0.073, -L / 2 + 0.25 + i * 0.49); m.add_child(t)
# ---------- земля ----------
func _ground(k: int) -> void:
	var n := 26 if Gfx.high else 18; var h := Atlas.hub(k); var b: String = plan.tiles[k]; var v := PackedVector3Array(); var c := PackedColorArray(); var id := PackedInt32Array(); var row := {}; var g := FastNoiseLite.new(); g.seed = plan.seed + k; g.frequency = 0.09
	var U := Vector2(sin(TAU / 12), cos(TAU / 12)) * Atlas.R / n; var V := Vector2(sin(-TAU / 12), cos(-TAU / 12)) * Atlas.R / n
	for i in range(-n, n + 1):
		for j in range(-n, n + 1):
			if absi(i + j) > n: continue
			var q := U * i + V * j; row[Vector2i(i, j)] = v.size(); var x := h.x + q.x; var z := h.z + q.y; v.append(Vector3(q.x, high(x, z), q.y)); var w := 1.0 - smoothstep(0.9, 2.3, _road(x, z, k)); var wet := 0.0; var gn := g.get_noise_2d(q.x, q.y)
			if b == "swamp": wet = smoothstep(0.10, 0.32, gn) * (1.0 - w) * smoothstep(21.0, 18.0, q.length())
			elif b in ["village", "forest", "field"]: wet = 0.35 * smoothstep(0.25, 0.45, gn) * w
			elif b == "snow": wet = smoothstep(0.28, 0.42, gn) * smoothstep(21.0, 18.0, q.length()) * 0.8
			c.append(Color(w, clampf(0.5 + gn, 0.0, 1.0), wet))
	for i in range(-n, n + 1):
		for j in range(-n, n + 1):
			var a := Vector2i(i, j); if not a in row: continue
			var p := Vector2i(i + 1, j); var q := Vector2i(i, j + 1); var r := Vector2i(i + 1, j - 1)
			if p in row and q in row: id.append_array(PackedInt32Array([row[a], row[p], row[q]]))
			if p in row and r in row: id.append_array(PackedInt32Array([row[a], row[r], row[p]]))
	if (v[id[1]] - v[id[0]]).cross(v[id[2]] - v[id[0]]).y > 0.0: for i in range(0, id.size(), 3): var t := id[i + 1]; id[i + 1] = id[i + 2]; id[i + 2] = t
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = v; ar[Mesh.ARRAY_COLOR] = c; ar[Mesh.ARRAY_INDEX] = id; var st := SurfaceTool.new(); st.create_from_arrays(ar); st.generate_normals(); var ms := st.commit(); var m := MeshInstance3D.new(); m.mesh = ms; m.position = h; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var L: Array = LOOK[b]
	m.material_override = Gfx.mat("quest_ground", {"tex": load("res://art/tex/%s.res" % L[0]), "nrm": load("res://art/tex/%s_n.res" % L[0]), "road": load("res://art/tex/sand.res"), "road_n": load("res://art/tex/sand_n.res"), "ca": Color(L[1]), "cb": Color(L[2]), "cp": Color(L[3]), "cw": Color(L[4]), "size": L[5], "gloss": 0.25 if b == "snow" else 0.0}); W.add_child(m)
	var cs := CollisionShape3D.new(); cs.shape = ms.create_trimesh_shape(); cs.position = h; _b.add_child(cs)
	var rim := Gfx.sparks(24, 9.0, Vector3(16, 1.6, 16), Vector3(1, 0.2, 0.3), 0.2, 0.05, {"swamp": Color(0.6, 1.6, 0.5), "shroom": Color(1.5, 0.7, 1.7), "grave": Color(0.5, 1.3, 1.1), "snow": Color(1.2, 1.3, 1.6)}.get(b, Color(1.5, 1.1, 0.5))); rim.position = h + Vector3(0, 1.5, 0); W.add_child(rim)
# ---------- растительность: участками ----------
const GROW := {   # что растёт: [модель, штук, от тропы, размер от, до, ствол]
	"village": [["pine3", 5, 3.0, 0.7, 1.0, 0.25], ["bush", 9, 2.6, 0.5, 0.8, 0.0], ["p_tuft", 170, 1.6, 0.5, 1.1, 0.0], ["fern", 14, 2.2, 0.6, 1.0, 0.0]],
	"forest": [["pine0", 13, 3.0, 0.55, 0.8, 0.30], ["pine2", 8, 3.2, 0.5, 0.7, 0.32], ["pine1", 9, 3.0, 0.6, 0.85, 0.28], ["bush", 9, 2.6, 0.6, 0.9, 0.0], ["fern", 45, 1.8, 0.7, 1.5, 0.0], ["p_tuft", 150, 1.5, 0.5, 1.1, 0.0], ["deadlog", 2, 3.0, 0.7, 0.9, 0.5]],
	"swamp": [["p_mangrove", 5, 3.4, 0.45, 0.6, 0.35], ["p_reeds", 22, 2.0, 0.6, 1.0, 0.0], ["p_lily", 9, 2.2, 0.5, 0.8, 0.0], ["fern", 24, 1.8, 0.7, 1.4, 0.0], ["p_tuft", 120, 1.5, 0.5, 1.1, 0.0], ["stump", 3, 2.8, 0.6, 0.8, 0.5]],
	"grave": [["p_deadtree", 6, 3.0, 0.8, 1.1, 0.25], ["p_tomb0", 7, 2.4, 0.7, 0.85, 0.35], ["p_tomb1", 6, 2.4, 0.6, 0.8, 0.3], ["p_tomb2", 3, 2.8, 0.7, 0.8, 0.4], ["p_tomb3", 4, 2.4, 0.7, 0.9, 0.3], ["p_tuft", 90, 1.5, 0.5, 1.0, 0.0]],
	"castle": [["pine3", 6, 3.0, 0.8, 1.1, 0.25], ["bush", 9, 2.6, 0.6, 0.9, 0.0], ["p_tuft", 170, 1.5, 0.5, 1.1, 0.0], ["rock1", 4, 2.6, 0.7, 1.0, 0.5], ["fern", 12, 2.0, 0.7, 1.1, 0.0]],
	"cave": [["rock0", 7, 2.8, 0.7, 1.2, 0.7], ["rock1", 9, 2.4, 0.7, 1.2, 0.5], ["rock2", 5, 3.2, 0.7, 1.0, 1.0], ["pine3", 4, 3.0, 0.6, 0.8, 0.22], ["p_tuft", 60, 1.6, 0.5, 0.9, 0.0]],
	"shroom": [["p_shroom", 22, 2.4, 0.5, 1.7, 0.3], ["fern", 36, 1.8, 0.7, 1.5, 0.0], ["stump", 3, 2.8, 0.6, 0.8, 0.5], ["p_tuft", 80, 1.6, 0.5, 1.0, 0.0], ["bush", 5, 2.6, 0.6, 0.8, 0.0]],
	"field": [["qwheat", 95, 1.9, 0.9, 1.25, 0.0], ["qhay", 6, 2.6, 0.9, 1.1, 0.6], ["p_tuft", 60, 1.5, 0.5, 1.0, 0.0], ["bush", 5, 2.6, 0.5, 0.8, 0.0], ["pine3", 2, 3.2, 0.8, 1.0, 0.25]],
	"snow": [["pine0", 7, 3.0, 0.5, 0.7, 0.28], ["pine1", 9, 3.0, 0.5, 0.75, 0.26], ["qsnowman", 2, 2.8, 0.6, 0.8, 0.5], ["rock1", 4, 2.6, 0.8, 1.1, 0.5], ["qicec", 3, 2.8, 0.4, 0.7, 0.4]]}
func _wood(k: int) -> void:
	var b: String = plan.tiles[k]; var h := Atlas.hub(k); var taken: Array = []
	for q: Array in GROW[b]:
		var n: int = q[1]; var small := n > 30; if small and not Gfx.high: n /= 3
		n = int(n * 1.6); var L: Array = []; var tr := 0
		while L.size() < n and tr < n * 25:
			tr += 1; var a := randf() * TAU; var r := sqrt(randf()) * 21.0; var p := h + Vector3(sin(a), 0, cos(a)) * r; var ok: bool = Atlas.tile(p) == k and _road(p.x, p.z, k) > float(q[2]); if not ok: continue
			for e in 6: var u := e * TAU / 6; var d := p - h; if d.x * sin(u) + d.z * cos(u) > Atlas.AP - (0.5 if small else 1.6): ok = false
			if not ok or _busy(p.x, p.z, -1.6 if small else 0.4): continue
			if not small: for t: Array in taken: if Vector2(p.x - t[0], p.z - t[1]).length() < t[2] + 1.0: ok = false
			if not ok: continue
			var s := randf_range(q[3], q[4]); p.y = high(p.x, p.z) - 0.03; L.append(Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3(s, s * randf_range(0.9, 1.12), s)), p)); if not small: taken.append([p.x, p.z, 1.2])
			if q[5] > 0.0: _rod(p - Vector3(0, 0.3, 0), q[5] * s / 0.7, 3.0)
		_swarm(q[0], L, h, small)
func _swarm(n: String, l: Array, at: Vector3, small := false, wind := true) -> void:
	if l.is_empty(): return
	var src: Mesh = load("res://art/%s.res" % (n if n.begins_with("p_") else "c_" + n)).duplicate(); for i in src.get_surface_count(): src.surface_set_material(i, Kit.kart_mat(src.surface_get_name(i).get_slice("|", 1), wind and not n in ["rock0", "rock1", "rock2", "qsnowman", "qicec"] and not n.begins_with("p_tomb")))
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = src; mm.instance_count = l.size(); for i in l.size(): mm.set_instance_transform(i, (l[i] as Transform3D).translated(-at))
	var o := MultiMeshInstance3D.new(); o.multimesh = mm; o.position = at; W.add_child(o); if small: o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.visibility_range_end = 52.0; o.visibility_range_end_margin = 4.0
# ---------- деревня ----------
func _village() -> void:
	for q: Array in [["qhouse0", 0, 0.0, 13.8], ["qtavern", 1, 0.0, 14.6], ["qforge", 2, 0.0, 13.6], ["qstall", 3, 0.0, 12.0], ["qhouse1", 4, 0.0, 14.0], ["qhouse2", 5, 0.0, 14.6]]: var a: float = Atlas.face(q[1]) + q[2]; var p := Vector3(sin(a), 0, cos(a)) * float(q[3]); put(q[0], p, a); if not q[0] in ["qstall", "qforge"]: _lamp(p - Vector3(sin(a), 0, cos(a)) * 3.6 + Vector3(0, 2.0, 0), Color("ffb468"), 1.7, 7.0)
	for q: Array in [["wagon", 0.42, 16.6, 0.9, 0.7], ["qhay", 1.0, 15.0, 0.4, 1.0], ["woodpile", 2.55, 16.6, 0.8, 0.8], ["qhay", 3.05, 9.0, 1.4, 0.9], ["picnic", 1.98, 8.6, 0.7, 0.8], ["signpost", 5.98, 6.4, 0.2, 0.8], ["stump", 4.2, 8.2, 0.2, 0.6]]: var p := Vector3(sin(q[1]), 0, cos(q[1])) * float(q[2]); p.y = high(p.x, p.z); put(q[0], p, q[3], q[4])
	for i in 6: var a := i * TAU / 6 + 0.13; var p := Vector3(sin(a), 0, cos(a)) * 7.6; put("lamppost", p, a + PI, 0.75); _lamp(p + Basis(Vector3.UP, a + PI) * Vector3(0, 2.0, 0.4), Color("ffb060"), 1.6, 7.5)
	_lamp(Vector3(sin(Atlas.face(2)), 0, cos(Atlas.face(2))) * 13.6 + Vector3(0, 1.0, 0), Color("ff7a30"), 2.6, 6.0, true)
# ---------- места ----------
func _dress(s: Dictionary) -> void:
	var n := Node3D.new(); n.position = s.p; n.rotation.y = s.yaw; W.add_child(n); s.node = n; var t: String = plan.tiles[s.tile] if s.tile >= 0 else ""; var on := func(m: String, p := Vector3.ZERO, yaw := 0.0, k := 1.0, solid := true) -> MeshInstance3D: return put(m, p, yaw, k, solid, n)
	if s.get("folk", "") != "": s.pup = _doll(n, s.folk, 1.0, Vector3.ZERO, 0.0); _rod(s.p, 0.32, 1.2)
	match s.sc:
		"well": on.call("qwell"); s.r = 2.8
		"board": on.call("qboard")
		"chest", "deepchest": on.call("qchest_b", Vector3.ZERO, 0.0, 1.15 if s.sc == "deepchest" else 1.0); s.lid = on.call("qchest_l", Vector3(0, 0.38, 0.20) * (1.15 if s.sc == "deepchest" else 1.0), 0.0, 1.15 if s.sc == "deepchest" else 1.0); if s.tile >= 0: on.call("rock1", Vector3(1.5, -0.05, 0.9), 0.5); on.call("bush", Vector3(-1.5, 0, 1.2), 0.3, 0.6)
		"mimic": on.call("qchest_b"); s.lid = on.call("qchest_l", Vector3(0, 0.38, 0.20))
		"shrine": on.call("qshrine"); _lamp(s.p + Vector3(0, 1.0, 0), Color("70e0ff"), 1.6, 5.5)
		"idol": on.call("qidol", Vector3.ZERO, 0.0, 1.25); _lamp(s.p + Vector3(0, 1.3, 0) - _fwd(s.yaw) * -0.9, Color("ff5030"), 1.2, 4.0); on.call("hcandle", Vector3(0.9, 0, -0.5)); on.call("hcandle", Vector3(-0.9, 0, -0.4))
		"mono": on.call("qmono", Vector3.ZERO, 0.0, 1.1); _lamp(s.p + _fwd(s.yaw) * 1.0 + Vector3(0, 1.4, 0), Color("60ffc0"), 1.3, 4.5)
		"stone": on.call("rock2", Vector3(0, -0.1, 0), 0.4, 0.8); var w: Node3D = on.call("dsword", Vector3(0, 1.62, 0), 0.0, 1.15); w.rotation = Vector3(PI + 0.12, 0.3, 0.1); s.lid = w; _rod(s.p, 0.9, 1.3); _lamp(s.p + Vector3(0, 2.2, 0), Color("ffe6a0"), 1.6, 5.0)
		"cart": var o: Node3D = on.call("wagon", Vector3(0, -0.22, 0.3), 1.3, 0.8, false); o.rotation.z = 0.16; _box(Transform3D(n.transform.basis * Basis(Vector3.UP, 1.3).scaled(Vector3(1.9, 1.8, 3.9)), s.p + Vector3(0, 0.6, 0))); on.call("woodpile", Vector3(2.4, 0, 1.2), 0.2, 0.7)
		"dig", "tomb": on.call("qmolehill", Vector3(0, 0, -0.4 if s.sc == "tomb" else 0.0), 0.0, 1.2); if s.sc == "tomb": on.call("p_tomb1", Vector3(0, 0, 0.7)); _rod(s.p + n.basis * Vector3(0, 0, 0.7), 0.4, 1.4); on.call("candle_" if false else "hcandle", Vector3(0.7, 0, 0.4))
		"camp": on.call("campfire", Vector3.ZERO, 0.0, 0.85); on.call("seatlog", Vector3(0, 0, 1.9), 0.0, 0.8); on.call("tent", Vector3(-2.6, 0, 2.0), -0.5, 0.75, false); on.call("p_cauldron", Vector3(1.6, 0, 0.8), 0.0, 0.45); _lamp(s.p + Vector3(0, 0.8, 0), Color("ff8c3c"), 2.6, 7.0, true); var f := Node3D.new(); f.position.y = 0.12; n.add_child(f); _blaze(f, 0.8); _rod(s.p, 0.75, 0.6)
		"cauldron": on.call("p_cauldron", Vector3.ZERO, 0.0, 0.8); _rod(s.p, 0.75, 1.1); _lamp(s.p + Vector3(0, 1.5, 0), Color("a0ff60"), 1.8, 5.0); _steam(n, Vector3(0, 1.1, 0), Color(0.45, 0.8, 0.35, 0.35)); on.call("p_shroom", Vector3(1.5, 0, 0.7), 0.3, 0.5)
		"snowman": on.call("qsnowman")
		"hive": on.call("qhive", Vector3.ZERO, 0.0, 1.25); var b := Gfx.sparks(14, 2.4, Vector3(0.7, 0.4, 0.7), Vector3.UP, 0.7, 0.07, Color(1.6, 1.1, 0.2)); b.position.y = 1.2; n.add_child(b)
		"icec": on.call("qicec", Vector3.ZERO, 0.0, 1.25); on.call("qicec", Vector3(1.8, 0, 0.8), 1.7, 0.7); _lamp(s.p + Vector3(0, 1.4, 0), Color("90d0ff"), 1.6, 6.0)
		"kite": on.call("pine0", Vector3(0, -0.1, 0.3), 0.6, 0.62); _rod(s.p, 0.34, 3.0); s.lid = _kite(n, Vector3(-0.9, 3.3, -1.1)); s.pup = _doll(n, "wolf", 1.0, Vector3(1.6, 0, -0.7), 0.3)
		"tome": on.call("dstump" if s.tile >= 0 else "qcoffin", Vector3.ZERO, 0.0, 0.7); var o: Node3D = on.call("qk_book", Vector3(0, 0.95, 0), 0.0, 1.5); o.rotation.x = 0.6; _bob.append(o); o.set_meta("y", 0.95); s.lid = o; _rod(s.p, 0.6, 0.7); _lamp(s.p + Vector3(0, 1.6, 0), Color("ff80c0"), 1.3, 4.0)
		"hat": on.call("qscare" if t == "field" else "qsnowman", Vector3.ZERO, 0.0, 1.0); s.lid = on.call("qhat_bard", Vector3(0.0, 2.12 if t == "field" else 2.02, 0), 0.4, 1.1)
		"gate": _gate(s, n)
		"foe":
			s.pups = []; var L: Array = s.foes; for i in L.size(): s.pups.append(_doll(n, L[i], Tale.FOES[L[i]].s, Vector3((i - 1) * 1.3, 0, 0.45 * absf(i - 1.0)), randf_range(-0.4, 0.4)))
		# ключи сюжета
		"k_ball": on.call("qicec", Vector3(-1.7, 0, 1.2), 0.4, 0.9); on.call("qicec", Vector3(1.7, 0, 1.3), 2.0, 0.8); s.big = on.call("qsnowman", Vector3.ZERO, 0.0, 1.45); _prize(s, n, Vector3(0, 0.55, 1.6), 2.2)
		"k_lamp": on.call("p_hut", Vector3(0, -0.1, 3.4), PI, 0.55, false); _rod(s.p + n.basis * Vector3(0, 0, 3.6), 1.6, 3.0); on.call("p_cauldron", Vector3(0.9, 0, 0.4), 0.0, 0.8); _rod(s.p + n.basis * Vector3(0.9, 0, 0.4), 0.7, 1.0); _steam(n, Vector3(0.9, 1.1, 0.4), Color(0.4, 0.85, 0.35, 0.4)); s.pup = _doll(n, "toad", 1.1, Vector3(-0.5, 0, 0.1), -0.2); _prize(s, n, Vector3(0.9, 2.3, 0.4), 1.2)
		"k_needle": on.call("qmill", Vector3(0, 0, 1.5)); var g := Node3D.new(); g.position = Vector3(0, 4.6, 1.5 - 1.85); n.add_child(g); g.add_child(Kit.kart("c_qsails")); _sails.append(g); _prize(s, g, Vector3(0, 2.0, -0.25), 1.0)
		"k_shears": on.call("dstump", Vector3(0, 0, 0.4), 0.3, 1.25); _rod(s.p + n.basis * Vector3(0, 0, 0.4), 1.1, 0.9); _prize(s, n, Vector3(0, 1.45, 0.4), 1.7, PI); for q: Array in [[-1.9, 1.0], [1.9, 0.9], [0.2, 2.2]]: _doll(n, "spool", 0.9, Vector3(q[0], 0, q[1]), 0.3); on.call("pine2", Vector3(-3.0, -0.1, 2.4), 0.4, 0.6)
		"k_spool": on.call("p_tomb2", Vector3(1.4, 0, 0.9)); on.call("p_tomb0", Vector3(-1.4, 0, 1.0), 0.2); on.call("p_deadtree", Vector3(0, 0, 2.8), 1.0, 1.1); s.pup = _doll(n, "sheet", 1.35, Vector3.ZERO, 0.0); _prize(s, n, Vector3(0.75, 0.9, -0.3), 1.3); _lamp(s.p + Vector3(0, 1.4, 0), Color("80ffd0"), 1.6, 5.5)
		"k_button": on.call("qthrone", Vector3(0, 0, 0.9), 0.0, 0.62); s.pup = _doll(n, "shroom", 1.5, Vector3(0, 0.24, 0.5), 0.0); for q: Array in [[-1.6, -0.2], [1.6, -0.1]]: _doll(n, "shroom", 0.75, Vector3(q[0], 0, q[1]), -0.5 * signf(q[0])); on.call("p_shroom", Vector3(-2.6, 0, 1.8), 0.4, 1.7); on.call("p_shroom", Vector3(2.7, 0, 1.6), 2.4, 1.5); _prize(s, n, Vector3(0, 2.15, 0.35), 0.8)
		"k_match": var sl := _pool(n, 2.1, Color("b03a8a")); sl.position.y = 0.03; _prize(s, n, Vector3(0, 1.3, 0.2), 4.4); s.pup = _doll(n, "slime", 1.3, Vector3(0.9, 0, -0.8), 0.2); for i in 7: var a := i * TAU / 7 + 0.3; on.call("rock1", Vector3(sin(a) * 2.4, -0.12, cos(a) * 2.4), a, 0.7) if absf(wrapf(a - PI, -PI, PI)) > 0.6 else null
		"k_tape": on.call("qscare", Vector3.ZERO, 0.0, 1.25); _prize(s, n, Vector3(0, 0.78, -0.12), 1.3); on.call("qhay", Vector3(1.7, 0, 0.9), 0.7); on.call("qwheat", Vector3(-1.5, 0, 0.8), 0.0, 1.2)
		"k_foil": s.pup = _doll(n, "wolf", 1.25, Vector3(0, 0, 0.2), 0.0); for q: Array in [[-1.5, 0.9], [1.5, 0.8]]: _doll(n, "wolf", 0.85, Vector3(q[0], 0, q[1]), 0.3 * signf(-q[0])); _prize(s, n, Vector3(0, 1.32, -0.18), 1.7); on.call("pine1", Vector3(0.4, 0, 2.8), 0.7, 0.6)
		# подземелья
		"lever": for i in 3: var o: Node3D = on.call("lever", Vector3((i - 1) * 0.75, 0, 0), PI); var ar: Node3D = Kit.kart("c_leverarm"); ar.position = Vector3(0, 0.80, 0.16); ar.rotation.x = -0.7; o.add_child(ar); var kb := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = 0.10; sp.height = 0.2; kb.mesh = sp; var km := StandardMaterial3D.new(); km.albedo_color = [Color("e03a3a"), Color("3a6ae0"), Color("f0c030")][i]; km.roughness = 0.25; kb.material_override = km; kb.position = Vector3(0, 0.42, 0); ar.add_child(kb)
		"clue": var o: Node3D = on.call("p_frame", Vector3(0, 1.75, 1.35), PI, 0.9); var l := Label3D.new(); l.text = "x   x\n ~~~"; l.font = UI.bold(900); l.font_size = 60; l.pixel_size = 0.005; l.position = Vector3(0, 1.8, 1.2); l.rotation.y = PI; l.modulate = Color("2a1420"); n.add_child(l); o.position.z = 1.35
		"altar": on.call("qcoffin", Vector3.ZERO, PI / 2); for q in [-0.7, 0.7]: on.call("hcandle", Vector3(q, 0.78, 0.0)); _lamp(s.p + Vector3(0, 1.5, -0.5), Color("d050ff"), 2.0, 6.0)
		"secret": var g := Gfx.bits(10, 2.0, Vector3(0.6, 0.8, 0.1), Vector3(0, 0, -1), 0.6, Vector2(0.35, 0.35), Color(0.7, 0.8, 1.0, 0.16), "smoke"); g.position = Vector3(0, 1.1, 0.8); n.add_child(g)
		"mark": s.lid = Die.make(0.22); (s.lid as Die).still(13); s.lid.position.y = 0.55; n.add_child(s.lid); _bob.append(s.lid); s.lid.set_meta("y", 0.55); _lamp(s.p + Vector3(0, 0.9, 0), Color("ff3050"), 1.6, 4.0)
		"trap": on.call("qspikes")
		"prisoner": on.call("cage", Vector3.ZERO, 0.0, 0.8); s.lid = Kit.kart("c_cagegate"); s.lid.position = Vector3(-0.25, 0, 0.55); s.lid.scale = Vector3.ONE * 0.8; n.add_child(s.lid); s.pup = _doll(n, "hedge", 0.85, Vector3.ZERO, 0.0)
		"boss": s.boss = Tale.STORIES[plan.story].boss; if plan.deeps[s.deep_n].th == "castle": on.call("qthrone", Vector3(0, 0, 1.4))
		"out": on.call("p_mdoor" if false else "qddoor", Vector3(-0.98, 0, -0.9), 0.0); _lamp(s.p + Vector3(0, 1.8, 0), Color("a0c8ff"), 2.0, 6.0)
	if s.get("boss", "") != "": s.pup = _doll(n, s.boss, 1.0, Vector3(0, 0.42 if plan.deeps[s.deep_n].th == "castle" and false else 0.0, 0.0), 0.0)
	var sk := Gfx.sparks(9, 2.2, Vector3(0.5, 0.25, 0.5), Vector3.UP, 0.35, 0.05, Color(1.9, 1.4, 0.5)); sk.position.y = 0.9; s.mark = sk; sk.visible = s.sc != "foe"; n.add_child(sk)
func _doll(n: Node3D, k: String, z: float, p: Vector3, yaw: float) -> Puppet: var o := Puppet.make(k, z); o.position = p; o.rotation.y = yaw; n.add_child(o); return o
func _fwd(yaw: float) -> Vector3: return Vector3(-sin(yaw), 0, -cos(yaw))
func _prize(s: Dictionary, n: Node3D, p: Vector3, k: float, roll := 0.0) -> void: var o := Kit.kart("c_" + String(Tale.ITEMS[s.sc].m)); o.position = p; o.scale = Vector3.ONE * k; o.rotation.z = roll; n.add_child(o); s.lid = o; var g := Gfx.sparks(12, 1.6, Vector3(0.3, 0.3, 0.3), Vector3.UP, 0.3, 0.06, Color(2.4, 1.8, 0.6)); g.position = p; n.add_child(g); s.shine = g
func _steam(n: Node3D, p: Vector3, c: Color) -> void: var g := Gfx.bits(9, 2.4, Vector3(0.3, 0.05, 0.3), Vector3.UP, 0.7, Vector2(0.6, 0.6), c, "smoke", Vector3(0, 0.2, 0), 16.0); g.position = p; n.add_child(g)
func _pool(n: Node3D, r: float, c: Color) -> MeshInstance3D: var m := MeshInstance3D.new(); var y := CylinderMesh.new(); y.top_radius = r; y.bottom_radius = r; y.height = 0.06; m.mesh = y; var t := StandardMaterial3D.new(); t.albedo_color = c; t.roughness = 0.08; t.rim_enabled = true; t.rim = 0.6; t.emission_enabled = true; t.emission = c; t.emission_energy_multiplier = 0.15; m.material_override = t; n.add_child(m); return m
func _kite(n: Node3D, p: Vector3) -> Node3D:
	var k := Node3D.new(); k.position = p; k.rotation = Vector3(0.5, 0.4, 0.5); n.add_child(k); var im := ImmediateMesh.new(); var P := [Vector3(0, 0.75, 0), Vector3(0.5, 0.15, 0), Vector3(0, -0.75, 0), Vector3(-0.5, 0.15, 0), Vector3(0, 0.15, -0.08)]; var C := [Color("e85a50"), Color("ffd24a"), Color("4ab0d0"), Color("8a5ad0")]; im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4: im.surface_set_color(C[i]); im.surface_add_vertex(P[4]); im.surface_add_vertex(P[i]); im.surface_add_vertex(P[(i + 1) % 4])
	im.surface_end(); var m := MeshInstance3D.new(); m.mesh = im; var t := StandardMaterial3D.new(); t.vertex_color_use_as_albedo = true; t.cull_mode = BaseMaterial3D.CULL_DISABLED; t.roughness = 0.8; m.material_override = t; k.add_child(m); return k
func _gate(s: Dictionary, n: Node3D) -> void:
	match s.deep:
		"cave": put("qcavem", Vector3(0, 0, 0.6), 0.0, 1.0, true, n)
		"castle": put("qkeep", Vector3(0, 0, 2.4), 0.0, 0.85, true, n)
		"crypt": put("p_crypt", Vector3(0, -0.05, 2.6), PI, 0.42, false, n); _box(Transform3D(n.transform.basis.scaled_local(Vector3(5.6, 4.0, 7.2)), n.transform * Vector3(0, 2.0, 2.8)))
	_lamp(n.transform * Vector3(0, 2.0, -2.6), {"cave": Color("ff9050"), "castle": Color("ffc070"), "crypt": Color("70ffc0")}[s.deep], 2.2, 8.0, true)
# ---------- подземелья ----------
func _crypt(D: Dictionary) -> void:
	var cells := {}; var c0: Vector3 = D.at; var M := {"qw": [], "qa": [], "qf": [], "ql": [], "qc": [], "qp": []}; var th: String = D.th; doors_[D.n] = {}
	for q: Vector2i in D.kind: for i in range(-1, 2): for j in range(-1, 2): cells[q * 4 + Vector2i(i, j)] = 1
	for h: Array in D.halls: cells[h[0] * 4 + (h[1] - h[0]) * 2] = 2
	var shut := {}; for h: Array in D.halls: if h[2] == "secret": shut[h[0] * 4 + (h[1] - h[0])] = h[1] - h[0]
	for q: Vector2i in cells:
		var p := c0 + Vector3(q.x, 0, q.y) * 4.0; M["ql" if th == "castle" and posmod(q.x, 4) != 0 else "qf"].append(Transform3D(Basis(Vector3.UP, 0.0 if th == "castle" else (absi(q.x * 7 + q.y * 3) % 4) * PI / 2), p)); M.qc.append(Transform3D(Basis(), p))
		for d in Atlas.DIR:
			var o: int = cells.get(q + d, 0); var t := Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.y)), p + Vector3(d.x, 0, d.y) * 2.0)
			if o == 0: M.qw.append(t)
			elif cells[q] == 1 and o == 2:
				if shut.get(q, Vector2i.ZERO) == d: var w := AnimatableBody3D.new(); w.sync_to_physics = false; w.transform = t; W.add_child(w); w.add_child(Kit.kart("c_qw_" + th)); var x := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(4, 3.4, 0.5); x.shape = bx; x.position = Vector3(0, 1.7, -0.12); w.add_child(x); doors_[D.n].secret = w
				else: M.qa.append(t)
	for q: Vector2i in D.kind:
		var c := c0 + Vector3(q.x, 0, q.y) * 16.0; var k: String = D.kind[q]
		if k in ["entry", "treasure", "altar"]: for x in [-2.0, 2.0]: for z in [-2.0, 2.0]: M.qp.append(Transform3D(Basis(), c + Vector3(x, 0, z)))
		var glow: Color = {"crypt": Color("78e0b0"), "castle": Color("ffb060"), "cave": Color("ff9a60")}[th]; var li := _lamp(c + Vector3(0, 2.7, 0), glow, 5.0 if k != "boss" else 6.5, 12.0); li.distance_fade_begin = 24.0; li.light_volumetric_fog_energy = 0.5
		for d in Atlas.DIR:   # факелы и утварь у глухих стен
			if cells.get(q * 4 + d * 2, 0): continue
			var v := Vector3(d.x, 0, d.y); var sd := Vector3(v.z, 0, -v.x); var yaw := atan2(-v.x, -v.z)
			for u in [-2.0, 2.0]: if (u < 0) == ((q.x + q.y) % 2 == 0): var p: Vector3 = c + v * 5.86 + sd * u + Vector3(0, 1.75, 0); put("qtorch", p, yaw, 1.15, false); _lamp(p + (-v) * 0.5 + Vector3(0, 0.4, 0), Color("ff9040"), 3.0, 7.0, true)
			if k in ["boss", "secret"] and d == Vector2i(0, 1): continue
			match th:
				"crypt": put("qcoffin", c + v * 4.9 + sd * 1.0, yaw, 1.0); put("p_candles", c + v * 5.4 - sd * 0.6, 0.0, 0.8, false); put("qrub", c + v * 5.2 - sd * 3.2, 0.4, 0.7, false)
				"castle": put("arack" if (d.x + d.y) > 0 else "p_mchair", c + v * 5.4 + sd * 0.8, yaw + PI if (d.x + d.y) < 0 else yaw, 1.0); put("abanner", c + v * 5.8 - sd * 1.6 + Vector3(0, 3.2, 0), yaw, 0.8, false); put("p_books", c + v * 5.2 - sd * 3.4, 0.4, 0.7, false)
				"cave": put("qicec", c + v * 5.2 + sd * 1.4, yaw, 0.55); put("rock0", c + v * 5.4 - sd * 2.4, 0.7, 0.8); put("p_shroom", c + v * 5.2 - sd * 0.8, yaw, 0.6, false)
	for n: String in M:
		var m := "qf_crypt" if n == "ql" else n + "_" + th; _swarm(m, M[n], c0, false, false); for t: Transform3D in M[n]: _solid(m, t)
	if D.has("lock"): var h := Node3D.new(); h.transform = Transform3D(Basis(Vector3.UP, D.lock[1]), D.lock[0]) * Transform3D(Basis(), Vector3(-0.98, 0, -0.14)); W.add_child(h); h.add_child(Kit.kart("c_qddoor")); var bd := AnimatableBody3D.new(); bd.sync_to_physics = false; var x := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(1.96, 2.9, 0.16); x.shape = bx; x.position = Vector3(0.98, 1.45, 0); bd.add_child(x); h.add_child(bd); doors_[D.n].lock = h
	var du := Gfx.sparks(60, 9.0, Vector3(20, 1.4, 20), Vector3(1, 0.1, 0.2), 0.08, 0.025, Color(1.0, 0.85, 0.6, 0.5)); du.position = c0 + Vector3(0, 1.6, 0); W.add_child(du)
func open_lock(n: int, now := false) -> void: var h: Node3D = doors_.get(n, {}).get("lock"); if h and not h.has_meta("o"): h.set_meta("o", 1); _swing(h, "rotation:y", h.rotation.y - 1.7, now)
func open_secret(n: int, now := false) -> void: var w: Node3D = doors_.get(n, {}).get("secret"); if w and not w.has_meta("o"): w.set_meta("o", 1); _swing(w, "position:y", w.position.y - 3.6, now)
func _swing(o: Node3D, k: String, v: float, now: bool) -> void:
	if now: o.set_indexed(k, v); return
	Snd.at("h_stone", o, 2.0, 0.9); o.create_tween().tween_property(o, k, v, 1.3).set_trans(Tween.TRANS_CUBIC)
func settle(s: Dictionary, now := false) -> void:   # место пройдено
	if s.get("shut", false): return
	s.shut = true; if "mark" in s and is_instance_valid(s.mark): s.mark.emitting = false; if s.has("shine"): s.shine.emitting = false
	match s.sc:
		"chest", "deepchest": _turn(s.lid, "rotation:x", 1.9, now)
		"mimic": for c in s.node.get_children(): if c is MeshInstance3D: c.visible = false
		"stone", "mark", "kite", "tome", "hat": s.lid.visible = false
		"trap": _turn(s.node.get_child(0), "position:y", -0.40, now)
		"prisoner": _turn(s.lid, "rotation:y", -1.9, now); s.pup.play("cheer"); get_tree().create_timer(6.0).timeout.connect(func() -> void: if is_instance_valid(s.pup): s.pup.visible = false)
		"foe": for p: Puppet in s.pups: p.visible = false
		"boss": s.pup.visible = false
		_: if s.sc.begins_with("k_"): s.lid.visible = false
func _turn(o: Node3D, k: String, v: float, now: bool) -> void:
	if now: o.set_indexed(k, v)
	else: o.create_tween().tween_property(o, k, v, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
# ---------- где драться ----------
func arena(p: Vector3) -> Transform3D:   # середина боя; наши со стороны +Z смотрят в -Z
	if p.y < -100.0 and p.y > -200.0:
		for D: Dictionary in plan.deeps:
			if absf(p.x - D.at.x) < 128.0: var q := Atlas.room(D, p); var c: Vector3 = D.at + Vector3(q.x, 0, q.y) * 16.0; return Transform3D(Basis(Vector3.UP, PI if D.kind.get(q, "") == "boss" else 0.0), c + (Vector3(0, 0, -0.4) if D.kind.get(q, "") == "boss" else Vector3.ZERO))
	var k := Atlas.tile(p); if k > 0: return Transform3D(Basis(Vector3.UP, 0.0), Atlas.hub(k))
	if k == 0 or p.length() < 60.0: return Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, 12.0))
	var a := atan2(p.x, p.z); return Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * 74.0, Atlas.TABLE, cos(a) * 74.0))
func fight_free() -> void: pass
func room_at(p: Vector3) -> String:
	if p.y < -200.0: return "Кабинет ведущего"
	if p.y < -100.0:
		for D: Dictionary in plan.get("deeps", []): if absf(p.x - D.at.x) < 128.0: return {"entry": "Прихожая", "guard": "Караулка", "riddle": "Зал трёх рычагов", "trap": "Коридор неприятностей", "boss": "Логово", "treasure": "Сокровищница", "altar": "Чёрный алтарь", "secret": "Тайник", "prison": "Темница", "vault": "Кладовая"}.get(D.kind.get(Atlas.room(D, p), ""), "Ход")
	var k := Atlas.tile(p); return Tale.BIOMES[plan.tiles[k]].n if k >= 0 and plan else "Столешница"
# ---------- погода и свет ----------
func _weather() -> void:
	_rain = Gfx.bits(520, 0.75, Vector3(13, 0.2, 13), Vector3(0.12, -1, 0.05), 17.0, Vector2(0.018, 0.55), Color(0.7, 0.8, 1.0, 0.5), "streak", Vector3.ZERO, 2.0); _rain.emitting = false; W.add_child(_rain); _snow = Gfx.sparks(220, 6.0, Vector3(19, 5, 19), Vector3(0.2, -1, 0.1), 0.9, 0.09, Color(1.1, 1.15, 1.3), Vector3(0, -0.12, 0)); W.add_child(_snow); _snow.position = Vector3(0, 6, 0); var at := (plan.tiles as Array).find("snow"); _snow.visible = at > 0; if at > 0: _snow.position = Atlas.hub(at) + Vector3(0, 6, 0)
func _tick(d: float) -> void:
	var c := get_viewport().get_camera_3d() if is_inside_tree() else null; var p := c.global_position if c else STUDY; where = "study" if p.y < -200.0 else "deep" if p.y < -80.0 else "world"; var w := where == "world"
	_mix[0] = move_toward(_mix[0], float(mood == "night"), d * 0.5); _mix[1] = move_toward(_mix[1], float(mood == "storm"), d * 0.5); var n: float = _mix[0]; var s: float = _mix[1]; _sun.visible = w; _fill.visible = w
	_sun.light_color = Color("ffe2b4").lerp(Color("8ea6ff"), n).lerp(Color("a8b4c8"), s); _sun.light_energy = lerpf(lerpf(1.55, 0.50, n), 0.65, s); _fill.light_color = Color("ff9a60").lerp(Color("5a70d0"), maxf(n, s)); _fill.light_energy = lerpf(0.42, 0.20, maxf(n, s))
	_bolt = maxf(0.0, _bolt - d * 3.0); if s > 0.9 and w and randf() < d * 0.12: _bolt = 1.0; Snd.play("slam", -14.0, 0.35)
	if _bolt > 0.0: _sun.light_energy += 2.5 * _bolt * absf(sin(_bolt * 21.0))
	env.ambient_light_color = Color("8a7a88").lerp(Color("5a64a0"), n).lerp(Color("6a7488"), s) if w else Color("7a6468") if where == "study" else Color("6a6488"); env.ambient_light_energy = lerpf(0.62, 0.50, maxf(n, s)) if w else 0.55 if where == "study" else 0.95; env.fog_light_color = Color("5a4048").lerp(Color("222a58"), n).lerp(Color("4a5464"), s) if w else Color("241820"); env.fog_density = lerpf(0.0012, 0.006, maxf(s, n * 0.4)) if w else 0.004 if where == "study" else 0.022
	if _rain: _rain.emitting = mood == "storm" and w; if c: _rain.position = p + Vector3(0, 9, 0)
	if W: W.visible = where != "study" or mood == "peek"
func _process(d: float) -> void:
	_t += d; _tick(d); for g in _sails: if is_instance_valid(g): g.rotation.z += d * 0.55
	for i in _flames.size(): if is_instance_valid(_flames[i]): _flames[i].light_energy = float(_flames[i].get_meta("e")) * (1.0 + 0.13 * sin(_t * 11.0 + i) + 0.10 * sin(_t * 17.3 + i * 2.0))
	for o in _bob: if is_instance_valid(o): o.position.y = float(o.get_meta("y")) + 0.07 * sin(_t * 2.0); o.rotation.y += d * 0.8
func gate(_i: int, _v: bool) -> void: pass
func flicker(s := 0.4) -> void: _flick = s
