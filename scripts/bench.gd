class_name Bench extends SubViewport
# стол мини-игры: настоящие предметы под лампой. Правила живут в TaskUI, здесь только вид.
const D := 9.0   # от камеры до плоскости игры; в этой плоскости 100 точек окна = 1 метр
var g: TaskUI
var cam := Camera3D.new()
var key := SpotLight3D.new()
var n: Array = []          # предметы по номерам
var ex: Array = []         # вторые предметы: рычажки, лампы, крышки
var cab: Array = []        # провода
var _look := Vector2.ZERO
var _was := {}
var _won := false
var clown: Clown
var _peek := 0.0   # сколько ещё Хохотуну торчать из-за стола
static func make(o: TaskUI) -> Bench:
	var b := Bench.new(); b.g = o; return b
static func at(p: Vector2, z := 0.0) -> Vector3: return Vector3((p.x - 380) / 100, (250 - p.y) / 100, z)
func add(s: String, p := Vector3.ZERO, to: Node3D = null) -> MeshInstance3D:
	var o := Kit.kart("g_" + s); o.position = p; (to if to else _w).add_child(o); return o
func paint(o: MeshInstance3D, c: Color, emit := -1.0) -> void:   # перекрасить крашеные части
	var k := "%s%.2f" % [c.to_html(), emit]; if o.get_meta("c", "") == k: return
	var fresh := not o.has_meta("c"); o.set_meta("c", k)
	for i in o.mesh.get_surface_count():
		if not o.mesh.surface_get_name(i).get_slice("|", 1) in ["cred", "sheet", "gwarm"]: continue
		var m: ShaderMaterial = o.get_surface_override_material(i)
		if fresh: m = m.duplicate(); o.set_surface_override_material(i, m)
		m.set_shader_parameter("tint", c); if emit >= 0.0: m.set_shader_parameter("emit", emit)
func lab(s: String, p: Vector3, z := 26, c := Color("fff2d8")) -> Label3D:
	var l := Label3D.new(); l.text = s; l.font = UI.bold(800); l.font_size = z * 3; l.pixel_size = 0.01 / 3; l.outline_size = z; l.outline_modulate = Color(0.06, 0.03, 0.08, 0.9); l.modulate = c; l.position = p; _w.add_child(l); return l
var _w := Node3D.new()
func _init() -> void:
	own_world_3d = true; msaa_3d = Viewport.MSAA_4X if Gfx.high else Viewport.MSAA_DISABLED; positional_shadow_atlas_size = 2048; handle_input_locally = false; gui_disable_input = true; render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_w); cam.position = Vector3(0, 0, D); _w.add_child(cam); cam.set_frustum(5.0 / D, Vector2.ZERO, 1.0, 40.0); cam.current = true
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("0a0612"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("7a78b0"); e.ambient_light_energy = 0.75; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.25; e.glow_enabled = true; e.glow_intensity = 0.5; e.glow_bloom = 0.0; e.glow_hdr_threshold = 1.2; e.adjustment_enabled = true; e.adjustment_saturation = 1.28; e.adjustment_contrast = 1.06
	var we := WorldEnvironment.new(); we.environment = e; _w.add_child(we)
	key.position = Vector3(-3.4, 4.6, 7.0); key.light_color = Color("ffe2b8"); key.light_energy = 19.0; key.spot_range = 18.0; key.spot_angle = 34.0; key.spot_angle_attenuation = 0.7; key.light_specular = 0.22; key.shadow_enabled = true; key.shadow_blur = 1.6; key.light_size = 0.25; _w.add_child(key); key.look_at_from_position(key.position, Vector3(0.2, -0.1, 0))
	for q: Array in [[Vector3(5.5, 1.5, 3.0), Color("8a6aff"), 4.0], [Vector3(-5.0, -3.0, 3.0), Color("38c890"), 1.8]]:
		var l := OmniLight3D.new(); l.position = q[0]; l.light_color = q[1]; l.light_energy = q[2]; l.omni_range = 10.0; l.light_specular = 0.35; _w.add_child(l)
func _ready() -> void:
	add("frame"); var board: String = {"curtain": "stage", "valve": "boiler"}.get(g.kind, g.kind); add("b_" + board)
	match g.kind:
		"wires":
			for p in g.pcs:
				paint(add("sock", at(p.home)), g.COL[p.id]); var s := add("sock", at(p.to)); s.rotation.z = PI; paint(s, g.COL[p.id]); var o := add("plug", at(p.home)); paint(o, g.COL[p.id]); n.append(o); lab(str(p.id + 1), at(p.home) + Vector3(-0.48, 0, 0.20), 24); lab(str(p.id + 1), at(p.to) + Vector3(0.48, 0, 0.20), 24)
				var c := MeshInstance3D.new(); c.mesh = ArrayMesh.new(); var m := StandardMaterial3D.new(); m.albedo_color = (g.COL[p.id] as Color).darkened(0.25); m.albedo_texture = load("res://art/tex/fabric.res"); m.roughness = 0.55; m.normal_enabled = true; m.normal_texture = load("res://art/tex/fabric_n.res"); m.normal_scale = 1.6; m.rim_enabled = true; m.rim = 0.3; c.material_override = m; _w.add_child(c); cab.append(c)
		"gears": for p in g.pcs: n.append(add("gear%d" % p.id, at(p.home)))
		"dress":
			for p in g.pcs:
				var s: String = ["hat", "shirt", "gown", "boot"][p.id]; add("trunk", at(p.to)); _ghost(add(s, at(p.to, -0.30)), Color(0.10, 0.05, 0.08), 0.05); var o := add(s, at(p.home)); paint(o, [Color("e85a50"), Color("ffd24a"), Color("5ab4ff"), Color("5fe08a")][p.id]); n.append(o)
		"decor":
			for p in g.pcs: var s: String = ["dmoon", "dfir", "dcastle", "dstar"][p.id]; var q := add(s, at(p.to, -0.30)); _ghost(q, Color(0.75, 0.9, 1.0, 0.30), 0.1); ex.append(q); n.append(add(s, at(p.home)))
		"keys": _ghost(add("key%d" % g.v[0], at(Vector2(380, 190), -0.093)), Color(0.02, 0.01, 0.02), 0.03, 1.10); for p in g.pcs: n.append(add("key%d" % p.id, at(p.home)))
		"mirror": _shards()
		"lights":
			for i in 4:
				var x := 170 + i * 140; var s := add("spot", at(Vector2(x, 128), 0.0)); paint(s, g.COL[i], 0.2); ex.append(s); var o := add("slider", at(Vector2(x, 380))); paint(o, g.COL[i], 0.0); n.append(o); add("mark", at(Vector2(x, 385 - g.aim[i] * 250))); lab(str(i + 1), at(Vector2(x, 430), -0.12), 20, Color("2a1420")).outline_size = 0
				var l := SpotLight3D.new(); l.position = at(Vector2(x, 120), 0.45); l.rotation = Vector3(-1.35, 0, 0); l.light_color = g.COL[i]; l.spot_range = 4.5; l.spot_angle = 24.0; l.light_energy = 0.0; _w.add_child(l); cab.append(l)
				var c := CylinderMesh.new(); c.top_radius = 0.19; c.bottom_radius = 0.62; c.height = 1.9; c.cap_top = false; c.cap_bottom = false; var bm := MeshInstance3D.new(); bm.mesh = c; bm.material_override = Gfx.mat("beam"); bm.position = at(Vector2(x, 128 + 97)); bm.set_instance_shader_parameter("col", Color(g.COL[i], 0.0)); _w.add_child(bm); cab.append(bm)
		"sound":
			for i in 2: n.append(add("dial", at(Vector2(200, 365 + i * 60)))); lab(["Частота", "Сила"][i], at(Vector2(122, 365 + i * 60), -0.28), 19); var o := MeshInstance3D.new(); o.mesh = ImmediateMesh.new(); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.albedo_color = [Color("4dff8f"), Color("ffc04a")][i] * [1.1, 2.2][i]; o.material_override = m; _w.add_child(o); cab.append(o)
		"makeup":
			for i in 2:
				var h := add("dummy", at(Vector2(170, 240), -0.40) if i == 0 else at(Vector2(560, 268), -0.30)); if i == 0: h.scale = Vector3(0.95, 0.95, 0.22)
				n.append(h); var l := []; for q in 3: for z in 4: l.append(add(["brow", "nose", "mouth"][q] + str(z), Vector3.ZERO, h))
				ex.append(l)
			lab("Фото", at(Vector2(170, 398), -0.1), 18); for i in 3: for q in 2: var o := add("arrow", at(Vector2([420, 700][q], 170 + i * 95))); o.rotation.z = q * PI; cab.append(o)
		"fuses":
			lab("Надо", at(Vector2(66, 140), 0.0), 15)
			for i in 10:
				var c := Vector2(150 + i % 5 * 115, 245 + i / 5 * 140); add("fuse", at(c)); var o := add("flip", at(c) + Vector3(0, 0.03, 0.02)); n.append(o); var b := add("bulb", at(Vector2(135 + i % 5 * 115 + (i / 5) * 30, 140))); paint(b, Color("2aff7a") if g.aim[i] else Color("2a1c2c"), 1.6 if g.aim[i] else 0.0); var u := add("bulb", at(c) + Vector3(0, -0.42, 0.11)); u.scale = Vector3.ONE * 0.45; ex.append(u)
		"board":
			for i in 5: var x := 150 + i * 115; add("switch", at(Vector2(x, 275))); n.append(add("lever", at(Vector2(x, 290), 0.02))); lab(str(g.aim[i] + 1), at(Vector2(x, 388), -0.16), 30, Color("ffd24a"))
		"boxes":
			lab("Ищем:", at(Vector2(355, 130), -0.18), 20, Color("3a1c20")).outline_size = 0; var smp := _thing(g.aim[0], at(Vector2(440, 130), -0.18), Color("ffc93a"), 0.50)
			ex.append(smp)
			for i in 8: var c := at(Vector2(155 + i % 4 * 150, 230 + i / 4 * 160)); add("crate", c); n.append(add("lid", c)); _thing(g.aim[0] if i == g.aim[1] else (g.aim[0] + 1 + i % 3) % 4, c + Vector3(0, 0, -0.47), Color("ffc93a") if i == g.aim[1] else Color("8a7a98"), 1.0).scale.z = 0.62
		"gen": n.append(add("needle", at(Vector2(380, 380), -0.12))); for i in 3: ex.append(add("bulb", at(Vector2(320 + i * 60, 440), -0.12)))
		"noise": for i in 4: n.append(add("pad", at(g._pad(i)))); paint(n[i], (g.COL[i] as Color).darkened(0.35), 0.0)
		"curtain":
			for q in 2:
				var o := add("drape", Vector3(-3.5 if q == 0 else 3.5, 0, 0)); if q == 1: o.scale.x = -1.0
				ex.append(o)
			n.append(add("crank", at(Vector2(380, 290), 0.25)))
		"valve": n.append(add("valve", at(Vector2(380, 290), 0.15))); n.append(add("hand", at(Vector2(120, 205), -0.02)))
	_sync(1.0)
func _thing(i: int, p: Vector3, c: Color, k: float) -> MeshInstance3D: var o := add(["hat", "shirt", "gown", "boot"][i], p); o.scale = Vector3.ONE * k; paint(o, c); return o
func _ghost(o: MeshInstance3D, c: Color, flat: float, k := 1.04) -> void:   # тень или контур на месте предмета
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; if c.a < 1.0: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	for i in o.mesh.get_surface_count(): o.set_surface_override_material(i, m)
	o.scale = Vector3(k, k, flat); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func _shards() -> void:   # портрет, разбитый на шесть кусков с общими рваными краями
	var pt := {}; var r := RandomNumberGenerator.new(); r.randomize()
	for i in 13: for j in 19:   # точки решётки: 2 на 3 куска, по 6 отрезков на сторону
		var o := Vector2.ZERO; var ei: bool = i in [0, 12]; var ej: bool = j in [0, 18]
		if i % 6 == 0 and not ei: o.x = r.randf_range(-0.10, 0.10)
		if j % 6 == 0 and not ej: o.y = r.randf_range(-0.09, 0.09)
		pt[Vector2i(i, j)] = Vector2(i / 12.0 * 3.60 - 1.80, 1.95 - j / 18.0 * 3.90) + o
	var tx: Texture2D = g.tx
	for p in g.pcs:
		var ci: int = p.id % 2; var cj: int = p.id / 2; var l := PackedVector2Array(); var c := Vector2((ci - 0.5) * 1.80, 1.30 - cj * 1.30)
		for a in 6: l.append(pt[Vector2i(ci * 6 + a, cj * 6)])
		for a in 6: l.append(pt[Vector2i(ci * 6 + 6, cj * 6 + a)])
		for a in 6: l.append(pt[Vector2i(ci * 6 + 6 - a, cj * 6 + 6)])
		for a in 6: l.append(pt[Vector2i(ci * 6, cj * 6 + 6 - a)])
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var t := Geometry2D.triangulate_polygon(l); var inn := Geometry2D.offset_polygon(l, -0.035); var top: PackedVector2Array = inn[0] if inn else l; var tt := Geometry2D.triangulate_polygon(top)
		var uv := func(q: Vector2) -> Vector2: return Vector2((g.v[0] % 4 + clampf((q.x + 1.80) / 3.60, 0.01, 0.99)) / 4.0, (g.v[0] / 4 + clampf((1.95 - q.y) / 3.90, 0.01, 0.99)) / 2.0)
		var cw := func(tri: PackedInt32Array, src: PackedVector2Array) -> bool: return (src[tri[1]] - src[tri[0]]).cross(src[tri[2]] - src[tri[0]]) > 0.0
		if tt.size() > 2:
			var flip: bool = cw.call(tt, top)
			for q in range(0, tt.size(), 3): for z: int in ([0, 2, 1] if flip else [0, 1, 2]): var w := top[tt[q + z]]; st.set_normal(Vector3(0, 0, 1)); st.set_uv(uv.call(w)); st.add_vertex(Vector3(w.x - c.x, w.y - c.y, 0.07))
		for q in l.size():   # скошенный край: ближняя точка верхнего контура
			var a := l[q]; var b := l[(q + 1) % l.size()]; var a2 := _near(top, a); var b2 := _near(top, b); var nn := Vector3(b.y - a.y, a.x - b.x, 0).normalized(); if nn.dot(Vector3(a.x - c.x, a.y - c.y, 0)) < 0.0: nn = -nn
			nn = (nn + Vector3(0, 0, 0.8)).normalized()
			for w: Array in [[a, 0.0], [a2, 0.07], [b, 0.0], [b, 0.0], [a2, 0.07], [b2, 0.07]]: st.set_normal(nn); st.set_uv(uv.call(w[0])); st.add_vertex(Vector3(w[0].x - c.x, w[0].y - c.y, w[1]))
		var m := StandardMaterial3D.new(); m.albedo_texture = tx; m.roughness = 0.12; m.metallic = 0.25; m.metallic_specular = 0.9; m.clearcoat_enabled = true; m.clearcoat = 1.0; m.clearcoat_roughness = 0.03; m.rim_enabled = true; m.rim = 0.6; m.rim_tint = 0.0; m.cull_mode = BaseMaterial3D.CULL_DISABLED
		var o := MeshInstance3D.new(); o.mesh = st.commit(); o.material_override = m; _w.add_child(o); o.set_meta("c", c); n.append(o)
func _near(p: PackedVector2Array, a: Vector2) -> Vector2:
	var r := p[0]; for q in p: if q.distance_squared_to(a) < r.distance_squared_to(a): r = q
	return r
func put(o: Node3D, p: Vector2, z: float, d: float, sp := 22.0) -> void:   # предмет под курсором, даже если поднят над столом
	var q := at(p); var k := z / D; var to := Vector3(lerpf(q.x, cam.position.x, k), lerpf(q.y, cam.position.y, k), z); var old := o.position; o.position = old.lerp(to, 1.0 - exp(-sp * d)); var ve := (to - o.position) * 0.35
	o.rotation.x = lerpf(o.rotation.x, clampf(-ve.y, -0.5, 0.5), 1.0 - exp(-12.0 * d)); o.rotation.y = lerpf(o.rotation.y, clampf(ve.x, -0.5, 0.5), 1.0 - exp(-12.0 * d))
func tube(o: MeshInstance3D, p: PackedVector3Array, r: float) -> void:
	var am: ArrayMesh = o.mesh; am.clear_surfaces(); var V := PackedVector3Array(); var N := PackedVector3Array(); var U := PackedVector2Array(); var T := PackedFloat32Array(); var I := PackedInt32Array(); var s := 0.0; var K := 10
	for i in p.size():
		var t := (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]).normalized(); var a := t.cross(Vector3(0.05, 0.1, 1)).normalized(); var b := t.cross(a); if i: s += p[i].distance_to(p[i - 1])
		for j in K + 1: var x := j * TAU / K; var w := a * cos(x) + b * sin(x); V.append(p[i] + w * r); N.append(w); U.append(Vector2(s * 2.0, j / float(K) * 0.6)); T.append_array([t.x, t.y, t.z, 1.0])
	for i in p.size() - 1: for j in K: var q := i * (K + 1) + j; I.append_array([q, q + 1, q + K + 1, q + 1, q + K + 2, q + K + 1])
	var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = V; A[Mesh.ARRAY_NORMAL] = N; A[Mesh.ARRAY_TEX_UV] = U; A[Mesh.ARRAY_TANGENT] = T; A[Mesh.ARRAY_INDEX] = I; am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
func _process(d: float) -> void:
	_look = _look.lerp((((g.m - Vector2(380, 250)) / Vector2(380, 250)).clamp(-Vector2.ONE, Vector2.ONE)) * Vector2(0.75, -0.45), 1.0 - exp(-4.0 * d)); cam.position = Vector3(_look.x, _look.y, D); cam.set_frustum(5.0 / D, -_look / D, 1.0, 40.0)
	if g.won and not _won: _won = true; var s := Gfx.sparks(60, 1.2, Vector3(3.0, 0.2, 0.2), Vector3(0, 1, 0), 2.2, 0.06, Color(1.0, 0.8, 0.3, 1.0), Vector3(0, -2.5, 0)); s.position = Vector3(0, -1.6, 0.6); s.one_shot = true; s.explosiveness = 0.9; _w.add_child(s); s.emitting = true
	key.light_energy = lerpf(key.light_energy, 28.0 if g.won else 8.0 if 99 in g._flash else 19.0, 1.0 - exp(-10.0 * d)); _boo(d); _sync(d)
func _boo(d: float) -> void:   # Хохотун выглядывает: порадоваться ошибке или победе
	if (g.won and not _was.has("c")) or (99 in g._flash and _peek <= 0.0):
		_was["c"] = g.won; _peek = 1.6
		if clown == null: clown = Clown.new(); clown.scale = Vector3.ONE * 1.5; clown.position = Vector3(2.5, -5.0, 1.0); clown.rotation.y = PI; _w.add_child(clown)
	if clown == null: return
	_peek -= d; clown.visible = _peek > -0.6; clown.pose = "laugh"; clown.talk = 0.6 + 0.4 * sin(g.t * 22.0); clown.look_at_pos = Vector3(0, 0.5, 6.0); clown.position.y = lerpf(clown.position.y, -2.9 if _peek > 0.3 else -5.2, 1.0 - exp(-9.0 * d))
func _sync(d: float) -> void:
	var e := 1.0 - exp(-14.0 * d); var pc := g.pcs; var sp := 1000.0 if d >= 1.0 else 24.0
	match g.kind:
		"wires":
			for i in 4:
				var p := pc[i]; var h := g.held == i; var off := Vector2(0, 0) if h else Vector2(-31, 0) if p.on else Vector2(40, 0); var o: Node3D = n[i]; put(o, p.pos + off, 0.55 if h else 0.03, d, sp); var tail := o.position + o.basis * Vector3(-0.32, 0, 0.06); var a := at(p.home, 0.04); var k := "%v" % tail
				if _was.get(i) == k: continue
				_was[i] = k; var L := a.distance_to(tail); var sag := clampf(L * 0.12, 0.0, 0.55); var c1 := a + Vector3(maxf(0.25, L * 0.35), -sag, 0.12 + i * 0.13); var c2 := tail + Vector3(-maxf(0.15, L * 0.35), -sag, 0.12 + i * 0.13); var l := []; for q in 27: l.append(a.bezier_interpolate(c1, c2, tail, q / 26.0))
				tube(cab[i], PackedVector3Array(l), 0.062)
		"gears":
			for i in 3:
				var h := g.held == i; put(n[i], pc[i].pos, 0.55 if h else -0.10 if pc[i].on else -0.22, d, sp); if g.won: n[i].rotation.z -= d * [1.6, -2.4, 1.92][i]
		"dress", "decor", "keys", "mirror":
			for i in n.size():
				var h := g.held == i; var z: float = {"dress": -0.26, "decor": -0.27 + i * 0.012, "keys": -0.09, "mirror": -0.30}[g.kind] if pc[i].on else {"dress": -0.38, "decor": -0.26, "keys": 0.06, "mirror": 0.04 + i * 0.03}[g.kind]
				if g.kind == "mirror": put(n[i], (Vector2(n[i].get_meta("c").x * 100 + 380, 280 - n[i].get_meta("c").y * 100) if pc[i].on else pc[i].pos), 0.55 if h else z, d, sp); n[i].rotation.z = lerp_angle(n[i].rotation.z, 0.0 if h or pc[i].on else [0.10, -0.13, 0.08, -0.09, 0.12, -0.07][i], e); n[i].scale = Vector3.ONE * lerpf(n[i].scale.x, 1.0 if h or pc[i].on else 0.70, e)
				else: put(n[i], pc[i].pos, 0.6 if h else z, d, sp)
				if g.kind == "decor": ex[i].visible = not pc[i].on
				if g.kind == "keys" and pc[i].on: n[i].rotation.y = lerpf(n[i].rotation.y, 1.2, e * 0.6)
		"lights":
			for i in 4:
				var v: float = g.v[i]; var ok := absf(v - g.aim[i]) < 0.045; n[i].position = n[i].position.lerp(at(Vector2(170 + i * 140, 385 - v * 250), 0.02), e); paint(n[i], g.COL[i], 1.3 if ok else 0.0); paint(ex[i], g.COL[i], snappedf(0.15 + v * 2.2, 0.05)); cab[i * 2].light_energy = v * 9.0; cab[i * 2 + 1].set_instance_shader_parameter("col", Color(g.COL[i], v * 0.55))
		"sound":
			for q in 2:
				n[q].position = at(Vector2(200 + g.v[q] * 420, 365 + q * 60), -0.02); n[q].rotation.z = -g.v[q] * 7.0; var a: Array = g.aim if q == 0 else g.v; var im: ImmediateMesh = cab[q].mesh; im.clear_surfaces(); im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP); var w := 0.045 if q == 0 else 0.022; var last := Vector2.ZERO
				for i in 201:
					var x := i * 3.0; var f := func(u: float) -> float: return sin(u * 0.01 * (1.0 + a[0] * 6.0) + g.t * 3.0) * (8.0 + a[1] * 85.0) / 100.0
					var y: float = f.call(x); var s: float = (f.call(x + 1.0) - y) * 100.0; var nn := Vector2(-s, 1).normalized() * w; var c := Vector2(x / 100 - 3.0, 0.35 + y); im.surface_add_vertex(Vector3(c.x + nn.x, c.y + nn.y, -0.24 + q * 0.02)); im.surface_add_vertex(Vector3(c.x - nn.x, c.y - nn.y, -0.24 + q * 0.02))
				im.surface_end()
		"makeup":
			for i in 2: var a: Array = g.aim if i == 0 else g.v; for q in 12: ex[i][q].visible = q % 4 == a[q / 4]
			n[1].rotation = Vector3(-_look.y * 0.25, _look.x * 0.35, sin(g.t * 1.4) * 0.03)
			for i in 6: cab[i].position.z = lerpf(cab[i].position.z, -0.10 if g._flash.has(20 + i) else 0.0, e)
		"fuses":
			for i in 10: n[i].rotation.x = lerpf(n[i].rotation.x, -0.42 if g.v[i] else 0.42, e); n[i].position.y = lerpf(n[i].position.y, at(Vector2(0, 245 + i / 5 * 140)).y + (0.14 if g.v[i] else -0.08), e); paint(n[i], Color("38c868") if g.v[i] else Color("d8323a")); paint(ex[i], Color("2aff7a") if g.v[i] == g.aim[i] else Color("ff3020"), 1.6 if g.v[i] == g.aim[i] else 0.7)
		"board": for i in 5: n[i].rotation.x = lerpf(n[i].rotation.x, PI if g.v[i] else 0.0, e * 0.8); paint(n[i], Color("2ae070") if g.v[i] else Color("d8323a"), 0.5 if g.v[i] else 0.0)
		"boxes":
			ex[0].rotation.y = sin(g.t * 1.6) * 0.5
			for i in 8:
				if not g.v[i] or not n[i].visible: continue
				var o: Node3D = n[i]; var t: float = o.get_meta("t", 0.0) + d; o.set_meta("t", t); o.position += Vector3((i % 4 - 1.5) * 0.9, 1.6 - t * 9.0, 2.2) * d; o.rotation += Vector3(-3.5, (i % 2 - 0.5) * 3.0, 1.0) * d; o.visible = t < 1.0
		"gen": n[0].rotation.z = -g._needle() * 1.35; for i in 3: paint(ex[i], Color("2aff7a") if i < g.v[0] else Color("2a1c2c"), 1.6 if i < g.v[0] else 0.0)
		"noise": for i in 4: var on := i in g._flash; paint(n[i], g.COL[i] if on else (g.COL[i] as Color).darkened(0.35), 1.4 if on else 0.0); n[i].position.z = lerpf(n[i].position.z, -0.08 if on else 0.0, e)
		"curtain", "valve":
			var a: float = g.v[0] if g.v else 0.0; n[0].rotation.z = -a; var u := clampf(a / (14.0 if g.kind == "valve" else 20.0), 0, 1)
			if g.kind == "valve": n[1].rotation.z = PI * 1.25 - u * PI * 1.5 + sin(g.t * 30.0) * 0.012; return
			for q in 2: ex[q].scale.x = (1.0 if q == 0 else -1.0) * (1.0 - u * 0.80)
