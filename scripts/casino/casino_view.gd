class_name CasinoView extends Node3D
# стол, как его видят: сукно, карты, фишки, колесо, кости, барабаны. Рисует по st, который прислал хозяин; ничего не решает
const NAME := {"roul": "РУЛЕТКА", "craps": "КРЭПС", "jack": "ОЧКО", "poker": "ПОКЕР", "fruit": "САД ХОХОТУНА", "sea": "МОРСКОЙ КЛАД", "ghost": "ПОЛНОЧЬ"}
const FELT := {"roul": Rect2(-0.52, -0.375, 2.10, 0.75), "craps": Rect2(-1.26, -0.525, 2.52, 1.05), "jack": Rect2(-1.20, -0.75, 2.40, 1.50), "poker": Rect2(-1.20, -0.75, 2.40, 1.50)}
const TOP := {"roul": 0.639, "craps": 0.5635, "jack": 0.624, "poker": 0.624, "slot": 0.85}
const PX := 2.4 / 1024.0     # один пиксель рисунка полукруглого стола в метрах
static var _cards := {}
static var _mats := {}
var i := 0
var k := "roul"
var skin := ""
var vip := false
var seats: Array = []
var st := {}
var left := 0.0              # сколько осталось до конца состояния: тикает сам
var mine: Array = []         # мои закрытые карты
var u := 0.0                 # время с начала состояния
var hot := ""                # клетка под мышкой
var _put := {}               # ключ -> узел
var _want := {}
var _wheel: Node3D
var _ball: MeshInstance3D
var _dice: Array[Node3D] = []
var _reel: Array[ShaderMaterial] = []
var _lever: Node3D
var _hot: MeshInstance3D
var _sign: Label3D
var _spin := 0.0
var _ph := ""
var _seen := {}
var _box: Array[Node3D] = []
var _lab: Array[Label3D] = []
static func make(n: int, q: Dictionary) -> CasinoView: var t := CasinoView.new(); t.i = n; t.k = q.k; t.skin = q.get("skin", ""); t.vip = q.get("vip", false); t.position = WildPlace.v(q.p); t.rotation.y = q.yaw; t.seats.resize(CasinoTable.SEATS[t.k]); t.seats.fill(0); return t
static func tex_mat(f: String, cut := false) -> StandardMaterial3D:
	if not f in _mats:
		var m := StandardMaterial3D.new(); m.albedo_texture = load("res://art/casino/%s.png" % f); m.roughness = 0.92; m.metallic_specular = 0.2; m.emission_enabled = true; m.emission_texture = m.albedo_texture; m.emission_energy_multiplier = 0.14 if f != "cards" else 0.22; m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; if cut: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.alpha_scissor_threshold = 0.5; m.roughness = 0.45
		_mats[f] = m
	return _mats[f]
static func plan() -> PackedVector2Array:   # обвод полукруглого стола, как D_ в casino_kit.py
	var r := PackedVector2Array(); for q: Array in [[1, 1, 0.66, 0.0], [-1, 1, 0.66, PI / 2], [-1, -1, 0.14, PI], [1, -1, 0.14, PI * 1.5]]: for j in 10: var a: float = q[3] + PI / 2 * j / 9.0; r.append(Vector2(q[0] * (1.2 - q[2]) + q[2] * cos(a), q[1] * (0.75 - q[2]) + q[2] * sin(a)))
	return r
static func flat(p: PackedVector2Array, r: Rect2) -> ArrayMesh:
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var ix := Geometry2D.triangulate_polygon(p); for j in ix.size(): var q := p[ix[j]]; s.set_normal(Vector3.UP); s.set_uv((q - r.position) / r.size); s.add_vertex(Vector3(q.x, 0, q.y))
	var m := s.commit(); var b := StandardMaterial3D.new(); b.cull_mode = BaseMaterial3D.CULL_DISABLED; return m
static func card(n: int) -> ArrayMesh:   # карта лежит лицом вверх, под ней рубашка; -1 рубашкой вверх
	if n in _cards: return _cards[n]
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var w := 0.095; var h := 0.133
	for f in 2:
		var c := n if (f == 0) == (n >= 0) else (52 if n >= 0 else 52); var o := Vector2(c % 13 / 13.0, c / 13 / 5.0); if c == 52: o = Vector2(0, 0.8)
		var y := 0.0012 if f == 0 else 0.0; var Q := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]; for t: int in ([0, 1, 2, 0, 2, 3] if f == 0 else [0, 2, 1, 0, 3, 2]): var q: Vector2 = Q[t]; s.set_normal(Vector3.UP if f == 0 else Vector3.DOWN); s.set_uv(o + Vector2((q.x * (1 if f == 0 else -1) + 1) / 26.0, (q.y + 1) / 10.0)); s.add_vertex(Vector3(q.x * w, y, q.y * h))
	_cards[n] = s.commit(); return _cards[n]
func _add(m: Mesh, mat: Material, p := Vector3.ZERO) -> MeshInstance3D: var o := MeshInstance3D.new(); o.mesh = m; o.material_override = mat; o.position = p; o.layers = 2; add_child(o); return o
func _kit(n: String, p := Vector3.ZERO, under: Node3D = null) -> MeshInstance3D: var o := Kit.kart("c_z_" + n); o.layers = 2; o.position = p; (under if under else self).add_child(o); return o
func _ready() -> void:
	_kit(k); var b := StaticBody3D.new(); b.collision_layer = 1; b.collision_mask = 0; add_child(b); var z: Array = {"roul": [3.1, 0.66, 1.28, 0.19], "craps": [3.0, 0.84, 1.46, 0.0], "jack": [2.4, 0.66, 1.5, 0.0], "poker": [2.4, 0.66, 1.5, 0.0], "slot": [0.82, 1.5, 0.58, 0.0]}[k]
	var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = Vector3(z[0], z[1], z[2]); c.shape = s; c.position = Vector3(z[3], z[1] / 2, 0); b.add_child(c)
	if k in ["roul", "craps"]: var r: Rect2 = FELT[k]; _add(flat(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), r), tex_mat(k), Vector3(0, TOP[k] - 0.002, 0)); var g := StandardMaterial3D.new(); g.albedo_color = Color("0c4630") if k == "roul" else Color("10304a"); g.roughness = 0.95; var pl := PlaneMesh.new(); pl.size = Vector2(2.42, 1.10) if k == "roul" else Vector2(2.70, 1.22); _add(pl, g, Vector3(0.44 if k == "roul" else 0.0, TOP[k] - 0.006, 0))
	if k in ["jack", "poker"]: _add(flat(plan(), FELT[k]), tex_mat(k), Vector3(0, TOP[k] - 0.002, 0))
	if k in ["jack", "poker", "slot"]: for j in seats.size(): var x := seat(j); _kit("stool", x.origin * Vector3(1, 0, 1))
	if k == "roul":
		_wheel = Node3D.new(); _wheel.position = Vector3(-0.98, 0.725, 0); add_child(_wheel); _kit("wheel", Vector3.ZERO, _wheel); var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES); var P := [[0.197, 0.0375], [0.314, 0.0255], [0.400, 0.0335]]
		for a in 74: for e in 2: for q: Array in [[a, e], [a + 1, e], [a + 1, e + 1], [a, e], [a + 1, e + 1], [a, e + 1]]: var an: float = q[0] * TAU / 74.0; var r: float = P[q[1]][0]; t.set_normal(Vector3.UP); t.set_uv(Vector2(0.5, 0.5) + Vector2.from_angle(an) * r / 0.400 * 0.4961); t.add_vertex(Vector3(cos(an) * r, P[q[1]][1], sin(an) * r))
		var o := MeshInstance3D.new(); o.mesh = t.commit(); var m := tex_mat("wheel").duplicate() as StandardMaterial3D; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.roughness = 0.35; m.emission_enabled = true; m.emission_texture = m.albedo_texture; m.emission_energy_multiplier = 0.55; o.material_override = m; o.layers = 2; _wheel.add_child(o)
		var sp := SphereMesh.new(); sp.radius = 0.020; sp.height = 0.040; var w := StandardMaterial3D.new(); w.albedo_color = Color("f8f4ea"); w.roughness = 0.2; _ball = _add(sp, w, Vector3(-0.98, 0.70, 0.27))
	if k == "craps": for j in 2: _dice.append(_kit("die", Vector3(0.3 + j * 0.12, TOP.craps + 0.044, -0.2)))
	if k == "slot":
		for j in 3:
			var q := QuadMesh.new(); q.size = Vector2(0.176, 0.25); var m := ShaderMaterial.new(); m.shader = load("res://shaders/reel.gdshader"); m.set_shader_parameter("syms", load("res://art/casino/syms.png")); var S := PackedInt32Array(); for x: int in Luck.SLOT[skin].reel: S.append(x)
			m.set_shader_parameter("strip", S); m.set_shader_parameter("row", ["fruit", "sea", "ghost"].find(skin)); m.set_shader_parameter("at", float([0, 5, 9][j])); _add(q, m, Vector3((j - 1) * 0.192, 0.85, 0.198)); _reel.append(m)
		_lever = _kit("lever", Vector3(0.42, 0.72, 0.05)); _sign = _label(Vector3(0, 1.42, 0.085), 30, UI.GOLD); _sign.text = NAME[skin]; _sign.width = 200
	else: _sign = _label(Vector3(0, 1.75, -0.7), 44, UI.GOLD); _sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED; _sign.visible = false
	var h := StandardMaterial3D.new(); h.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; h.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; h.albedo_color = Color(1, 0.9, 0.5, 0.35); var pm := PlaneMesh.new(); pm.size = Vector2.ONE; _hot = _add(pm, h); _hot.visible = false
func _label(p: Vector3, z: int, c: Color) -> Label3D: var l := Label3D.new(); l.font = UI.bold(900); l.font_size = z; l.pixel_size = 0.0021; l.modulate = c; l.outline_size = 10; l.outline_modulate = Color(0.1, 0.03, 0.05); l.position = p; add_child(l); return l
# ---------- места
func seat(j: int) -> Transform3D:   # где сидит, лицом к столу, в осях стола
	var p := Vector3.ZERO; var to := Vector3.ZERO
	match k:
		"roul": p = Vector3(-0.30 + j * 0.46, 0, 0.98) if j < 5 else Vector3(2.08, 0, 0); to = Vector3(p.x, 0, 0) if j < 5 else Vector3.ZERO
		"craps": p = Vector3(-1.05 + j * 0.52, 0, 1.08) if j < 5 else Vector3(1.86, 0, 0); to = Vector3(p.x, 0, 0) if j < 5 else Vector3.ZERO
		"slot": p = Vector3(0, 0.40, 0.74)
		_: var a := _arc(j); p = Vector3(sin(a) * 1015, 0, cos(a) * 1015 - 580) * PX; p.y = 0.40
	var e := to - p; return Transform3D(Basis(Vector3.UP, atan2(-e.x, -e.z)), p)
func _arc(j: int) -> float: return (j - (seats.size() - 1) / 2.0) * (0.25 if k == "jack" else 0.205)
func spot(j: int, r: float) -> Vector3: var a := _arc(j); return Vector3(sin(a) * r, 0, cos(a) * r - 580) * PX + Vector3(0, TOP[k], 0)   # точка перед местом j
func eye(j: int) -> Array:   # откуда смотрит камера севшего и куда, в осях стола
	match k:
		"roul":
			if st.get("ph", "") == "spin" or st.get("ph", "") == "done" and u < 1.6: return [Vector3(-0.98, 1.75, 0.85), Vector3(-0.98, 0.66, 0.0)]
			return [Vector3(0.45, 1.98, 0.95), Vector3(0.42, 0.62, 0.06)]
		"craps": return [Vector3(0, 2.10, 1.25), Vector3(0, 0.55, 0.05)]
		"slot": return [Vector3(0, 1.12, 1.18), Vector3(0, 0.93, 0)]
	var a := _arc(j); return [Vector3(sin(a) * 1.15, 1.85, 1.30), Vector3(sin(a) * 0.35, 0.60, 0.10)]
func cell(a: Vector3, f: Vector3) -> String:   # клетка под лучом (мировые точка и направление)
	if not k in ["roul", "craps"]: return ""
	var x := global_transform.affine_inverse(); var o := x * a; var d := x.basis * f; if d.y > -0.01: return ""
	var p := o + d * ((float(TOP[k]) - o.y) / d.y); var r: Rect2 = FELT[k]; var q := (Vector2(p.x, p.z) - r.position) / r.size; var C := CasinoTable.cells(k); for c: String in C: if (C[c] as Rect2).has_point(q): return c
	return ""
func _cell_at(c: String) -> Rect2: var r: Rect2 = FELT[k]; var q: Rect2 = CasinoTable.cells(k)[c]; return Rect2(r.position + q.position * r.size, q.size * r.size)
# ---------- состояние
func apply(s: Array, t: Dictionary) -> void:
	seats = s; var was := _ph; st = t; left = t.left; _ph = t.ph; if _ph != was or t.get("n", 0) != _seen.get("n", 0): u = 0.0; _seen.n = t.get("n", 0); _turned(was)
	_want = {}
	match k:
		"roul", "craps": _bets()
		"jack": _jack()
		"poker": _poker()
	for q: String in _put.keys(): if not q in _want: var o: Node3D = _put[q]; _put.erase(q); var w := o.create_tween(); w.tween_property(o, "position", o.position + (Vector3(0, 0.02, -0.45) if left > -9 else Vector3.ZERO), 0.25); w.parallel().tween_property(o, "scale", Vector3.ONE * 0.05, 0.25); w.tween_callback(o.queue_free)
func _turned(was: String) -> void:
	if was == "": return
	match [k, _ph]:
		["roul", "spin"]: Snd.at("z_spin", self, 0.0)
		["roul", "done"]: Snd.at("z_drop", self, 0.0)
		["craps", "roll"]: Snd.at("z_dice", self, 2.0)
		["slot", "spin"]: Snd.at("z_reel", self, -3.0); _lever.create_tween().tween_property(_lever, "rotation:x", 0.0, 0.7).from(1.2).set_trans(Tween.TRANS_BACK)
func _thing(q: String, res: Mesh, mat: Material, x: Transform3D, from: Vector3, snd := "", wait := 0.0) -> void:
	_want[q] = true; var o: MeshInstance3D = _put.get(q)
	if o == null:
		o = _add(res, mat, from); o.basis = x.basis.scaled(Vector3.ONE * (1.5 if mat == null else 1.0)); if mat == null: for z in res.get_surface_count(): o.set_surface_override_material(z, Kit.kart_mat(res.surface_get_name(z).get_slice("|", 1)))
		_put[q] = o; o.visible = wait <= 0.0; var w := o.create_tween(); if wait > 0.0: w.tween_interval(wait); w.tween_callback(func() -> void: o.visible = true)
		w.tween_property(o, "position", x.origin, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT); if snd: w.tween_callback(func() -> void: Snd.at(snd, self, -6.0, randf_range(0.93, 1.08)))
	elif o.mesh != res:   # открылась: переворот
		var w := o.create_tween(); w.tween_property(o, "scale:x", 0.05, 0.12); w.tween_callback(func() -> void: o.mesh = res; Snd.at("z_card", self, -6.0)); w.tween_property(o, "scale:x", 1.0, 0.12)
	elif o.position.distance_to(x.origin) > 0.004: o.create_tween().tween_property(o, "position", x.origin, 0.2)
func _chips(q: String, n: int, p: Vector3, from: Vector3) -> void:   # столбик фишек на сумму n
	var j := 0; var y := 0.0; for c: int in [500, 100, 25, 5]:
		while n >= c and j < 14: n -= c; var a := j * 1.7; _thing("%s_%d_%d" % [q, j, c], (load("res://art/c_z_c%d.res" % c) as Mesh), null, Transform3D(Basis(Vector3.UP, a), p + Vector3(cos(a) * 0.002, y, sin(a) * 0.002)), from, "z_chip" if j == 0 else "", 0.02 * j); j += 1; y += 0.0189
func _bets() -> void:
	var b: Dictionary = st.bets; for c: String in b:
		var r := _cell_at(c); var ids: Array = b[c].keys(); for id: int in ids: var s := maxi(0, seats.find(id)); var a := s * TAU / 6.0; var o := r.get_center() + Vector2.from_angle(a) * minf(r.size.x, r.size.y) * 0.24; _chips("%s_%d" % [c, id], b[c][id], Vector3(o.x, TOP[k], o.y), seat(s).origin * Vector3(1, 0, 1) + Vector3(0, 0.8, 0))
	if k == "craps":
		var pt: int = st.point; if pt: var r := _cell_at("p%d" % pt); _thing("puck%d" % pt, load("res://art/c_z_puck.res"), null, Transform3D(Basis(), Vector3(r.get_center().x + r.size.x * 0.32, TOP.craps, r.position.y + 0.07)), Vector3(0, 0.8, -0.6))
func _hand(q: String, h: Array, p: Vector3, yaw: float, from: Vector3, gap := 0.052, wait := 0.0) -> void:
	var b := Basis(Vector3.UP, yaw); for j in h.size(): _thing("%s_%d" % [q, j], card(h[j]), tex_mat("cards", true), Transform3D(b, p + b * Vector3((j - (h.size() - 1) / 2.0) * gap, 0.002 + j * 0.0022, -j * 0.010)), from, "z_card", wait + j * 0.16)
func _jack() -> void:
	var shoe := Vector3(0.86, 0.75, -0.52); var D := Vector3(0, TOP.jack, (172 - 320) * PX); _hand("d", st.dl, D, 0.0, shoe, 0.15, 0.3)
	for id: int in st.bets: var s := seats.find(id); if s >= 0: _chips("b%d" % id, st.bets[id], spot(s, 655), seat(s).origin * Vector3(1, 0, 1) + Vector3(0, 0.8, 0))
	for id: int in st.hands: var s := seats.find(id); if s >= 0: _hand("h%d" % id, st.hands[id], spot(s, 760), _arc(s), shoe)
func _poker() -> void:
	var mid := Vector3(0, 0.75, -0.6); _hand("c", st.com, Vector3(0, TOP.poker, (128 - 320) * PX), 0.0, mid, 0.205); var pot := 0
	for id: int in st.put:
		pot += int(st.put[id]) - int(st.now.get(id, 0)); var s := seats.find(id); if s >= 0 and int(st.now.get(id, 0)) > 0: _chips("n%d" % id, st.now[id], spot(s, 650), seat(s).origin * Vector3(1, 0, 1) + Vector3(0, 0.8, 0))
	if pot > 0 and st.ph != "done": _chips("pot", pot, Vector3(-0.66, TOP.poker, (128 - 320) * PX), Vector3(0, 0.65, 0.1))
	for id: int in st.ord:
		var s := seats.find(id); if s < 0 or id in st.out: continue
		var h: Array = st.show.get(id, mine if id == Net.me() and mine else [-1, -1]); _hand("h%d" % id, h, spot(s, 765), _arc(s), mid, 0.10)
	if st.ord: var s := seats.find(st.ord[-1]); if s >= 0: _thing("btn", load("res://art/c_z_puck.res"), null, Transform3D(Basis(), spot(s, 700) + Vector3(0.17, 0, 0)), mid)
func cheer(c: Color) -> void: var b := Gfx.burst(Gfx.bits(70, 1.4, Vector3(0.6, 0.05, 0.4), Vector3.UP, 4.5, Vector2(0.07, 0.07), c, "star", Vector3(0, -5, 0), 50.0)); b.position = Vector3(0, 1.0, 0); add_child(b); var t := b.create_tween(); t.tween_interval(2.5); t.tween_callback(b.queue_free)
# ---------- движение
func _process(d: float) -> void:
	u += d; if left > 0.0: left = maxf(0.0, left - d)
	var cam := get_viewport().get_camera_3d(); if cam and cam.global_position.distance_squared_to(global_position) > 900.0: return
	_hot.visible = hot != ""; if hot: var r := _cell_at(hot); _hot.position = Vector3(r.get_center().x, TOP[k] + 0.003, r.get_center().y); _hot.scale = Vector3(r.size.x, 1, r.size.y)
	match k:
		"roul":
			var go: bool = st.get("ph", "bet") != "bet"; _spin += d * (0.5 if not go else 1.5); _wheel.rotation.y = _spin; var o := Vector3(-0.98, 0, 0); var n: int = st.get("n", 0); var a := TAU * Luck.WHEEL.find(n) / 37.0 - PI / 2 - _spin; var r := 0.262; var y := 0.773
			if _ph == "spin" and u < 7.2:
				var q := 1.0 - u / 7.2; a += 34.0 * q * q; if u < 4.8: r = 0.462; y = 0.818
				else: var w := (u - 4.8) / 2.4; r = lerpf(0.462, 0.262, smoothstep(0.0, 0.75, w)); y = lerpf(0.818, 0.773, smoothstep(0.0, 0.6, w)) + absf(sin(w * PI * 3.5)) * 0.05 * (1.0 - w)
			_ball.position = o + Vector3(cos(a) * r, y, sin(a) * r)
		"craps":
			for j in 2:
				var n: int = st.get("dice", [3, 4])[j]; var rg := RandomNumberGenerator.new(); rg.seed = int(st.get("n", 0)) * 7 + j; var e := Vector3(-0.35 + rg.randf_range(-0.35, 0.35) + j * 0.17, TOP.craps + 0.044, rg.randf_range(-0.28, 0.30)); var w := 1.0 if _ph != "roll" else clampf(u / 1.9, 0.0, 1.0)
				var up: Basis = {1: Basis(), 6: Basis(Vector3.RIGHT, PI), 2: Basis(Vector3.RIGHT, -PI / 2), 5: Basis(Vector3.RIGHT, PI / 2), 3: Basis(Vector3.BACK, PI / 2), 4: Basis(Vector3.BACK, -PI / 2)}[n]; var q := 1.0 - w; var ax := Vector3(rg.randf_range(-1, 1), rg.randf_range(-0.4, 0.4), rg.randf_range(-1, 1)).normalized()
				var s0 := Vector3(1.35, 0.95, 0.2 + j * 0.1); var wall := Vector3(-1.20, TOP.craps + 0.12, e.z * 0.6); var p := s0.lerp(wall, w / 0.45) if w < 0.45 else wall.lerp(e, 1.0 - pow(1.0 - (w - 0.45) / 0.55, 2.0)); p.y = lerpf(s0.y, wall.y, w / 0.45) + sin(w / 0.45 * PI) * 0.12 if w < 0.45 else e.y + absf(cos((w - 0.45) / 0.55 * PI * 2.5)) * 0.11 * pow(1.0 - (w - 0.45) / 0.55, 1.5)
				_dice[j].position = p; _dice[j].basis = Basis().scaled(Vector3.ONE * 1.6) * Basis(ax, 26.0 * q * q) * Basis(Vector3.UP, rg.randf() * TAU) * up
		"slot":
			var A: Array = st.get("at", [0, 5, 9]); var P: Array = _seen.get("at", A)
			for j in 3:
				var T := 1.1 + j * 0.65; var e := float(A[j]); var bl := 0.0; if _ph == "spin" and u < T: var w := u / T; var q := pow(1.0 - w, 1.6); e = float(A[j]) - (34.0 + j * 14.0) * q; bl = clampf(q * 1.6, 0.0, 1.0); _seen["r%d" % j] = false
				elif _ph == "spin" and not _seen.get("r%d" % j, true): _seen["r%d" % j] = true; Snd.at("z_stop", self, -4.0, 1.0 + j * 0.08)
				_reel[j].set_shader_parameter("at", e); _reel[j].set_shader_parameter("blur", bl); _reel[j].set_shader_parameter("glow", 1.0 + (0.7 * absf(sin(u * 9.0)) if _ph == "show" and int(st.get("win", 0)) > 0 else 0.0))
	if k == "slot": _chests()
func _chests() -> void:   # бонус автомата: три сундука выезжают на полку, выбирают мышью
	var on: bool = _ph == "bonus" or (_ph == "show" and st.has("chest")); if on == _box.is_empty():
		if on:
			for j in 3: var o := Kit.kart("c_v_chest"); o.layers = 2; add_child(o); var b := o.mesh.get_aabb(); o.scale = Vector3.ONE * 0.24 / b.size.x; o.position = Vector3((j - 1) * 0.28, 0.68, 0.36); _box.append(o); var l := _label(Vector3((j - 1) * 0.28, 0.98, 0.42), 44, UI.GOLD); l.no_depth_test = true; _lab.append(l)
			Snd.at("z_happy", self, -4.0)
		else:
			for o: Node3D in _box + _lab: o.queue_free()
			_box = []; _lab = []
	for j in _box.size(): var open := _ph == "show"; _box[j].position.y = 0.68 + 0.02 * absf(sin(u * 4.0 + j)) * float(not open); _box[j].rotation.x = 0.0; _lab[j].text = "×%d" % st.chest[j] if open else "?"; _lab[j].modulate = UI.GOLD if not open or st.pick == j else Color(0.6, 0.55, 0.5)
func pick(a: Vector3, f: Vector3) -> int:
	var x := global_transform.affine_inverse(); var o := x * a; var d := (x.basis * f).normalized(); for j in _box.size(): var c := _box[j].position + Vector3(0, 0.09, 0); if (o + d * maxf(0.0, (c - o).dot(d))).distance_to(c) < 0.14: return j
	return -1
