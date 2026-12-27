class_name Realm extends Node3D
# долина «Приключения»: рельеф с горами по краю, небо, трава, вода, туман, погода и свой воздух в каждом краю. Что где стоит, решает land.gd
const TALL := {"village": 0.0, "forest": 1.2, "swamp": -1.7, "grave": 1.5, "castle": 4.4, "cave": 3.2, "shroom": -0.3, "field": 0.7, "snow": 5.0}   # высота края над деревней
const SOIL := {   # земля: два цвета, тропа, лужи
	"village": ["5f8a35", "88963c", "a98256", "566a70"], "forest": ["37602a", "5b5a28", "74563a", "44606a"], "swamp": ["46562c", "39463a", "5a4a34", "3a5436"], "grave": ["4d5a4c", "474c5e", "6c6670", "3e4a58"], "castle": ["5e8a3c", "84923e", "a39a8c", "5a7086"], "cave": ["8c7048", "6c5a3c", "8e745a", "5a6068"], "shroom": ["5a3f78", "35606a", "8c6e98", "4a3a80"], "field": ["b8963a", "8a8434", "96693e", "6a7a80"], "snow": ["dfe8fb", "bccbe8", "a9b6d0", "8fb8e0"]}
const AIR := {   # воздух: туман, густота, солнце, сила, рассеянный, сила, небо у горизонта, выше, зенит
	"village": ["e6b48c", 0.0042, "ffdca4", 1.75, "8c86b4", 0.62, "f7c08c", "9fb4d8", "3f6cb4"], "forest": ["8fb08c", 0.0085, "ffe9a8", 1.55, "5f8a7c", 0.58, "e8d49c", "86b0a8", "2f6a82"], "swamp": ["7d9a68", 0.0190, "d8e08c", 0.95, "5c7a54", 0.70, "b8c07c", "6f8c70", "33523f"],
	"grave": ["8a90b4", 0.0150, "b8c4ff", 0.90, "6a6c9c", 0.72, "b4a8c4", "6c70a0", "2c3060"], "castle": ["f0b088", 0.0046, "ffcf90", 1.85, "9488b8", 0.60, "ffb27c", "b090c0", "4460ac"], "cave": ["d8a070", 0.0080, "ffc486", 1.60, "a07a78", 0.60, "f0a870", "c0948c", "5a6494"],
	"shroom": ["b080d0", 0.0130, "f0b4ff", 1.05, "7a62b4", 0.78, "e4a0d8", "8a68c0", "34308a"], "field": ["f6c474", 0.0050, "ffd488", 2.00, "a08c84", 0.62, "ffc470", "c4b498", "4a80bc"], "snow": ["cfe0f8", 0.0140, "e8f0ff", 1.35, "8ea6d8", 0.78, "e4ecff", "a4c0ea", "4c78c4"]}
const LAWN := {"village": [0.75, 0.30, 0.9], "forest": [0.70, 0.36, 0.5], "swamp": [0.60, 0.50, 0.15], "grave": [0.42, 0.34, 0.1], "castle": [0.85, 0.30, 1.0], "cave": [0.16, 0.30, 0.1], "shroom": [0.62, 0.34, 0.7], "field": [0.30, 0.36, 1.2], "snow": [0.0, 0.2, 0.0]}   # густота, рост, цветы
const BLOOM := {"village": ["f8f2e0", "f2b63a", "e85a78"], "forest": ["b8d0ff", "f8f2e0"], "swamp": ["e8e070"], "grave": ["d8d8f0"], "castle": ["e84a50", "f8f2e0", "f0a0d0"], "cave": ["f0a050"], "shroom": ["70f0e0", "ff90e0"], "field": ["e8402e", "e8402e", "5a7ae0"], "snow": ["ffffff"]}
const POCKET := {3: 14.0, 4: 15.0, 6: 13.5}   # потайные поляны в горах: край -> как далеко за ним
var tiles: Array = []
var slots: Array = []        # x, z, радиус, высота
var hub_y: Array[float] = []
var sky: ShaderMaterial
var soil: ShaderMaterial
var lawn: ShaderMaterial
var env: Environment
var sun: DirectionalLight3D
var fill: DirectionalLight3D
var bolt := 0.0
var soak := 0.0
var _n1 := FastNoiseLite.new()
var _n2 := FastNoiseLite.new()
var _air: Array = []
var _drift := {}             # край -> частицы
var _birds: Array = []
var _t := 0.0
static func ang(e: int) -> Vector2: var a := e * TAU / 6; return Vector2(sin(a), cos(a))
func begin(sd: int, t: Array) -> void:
	tiles = t; _n1.seed = sd; _n1.frequency = 0.045; _n1.fractal_octaves = 2; _n2.seed = sd + 7; _n2.frequency = 0.021; _n2.fractal_type = FastNoiseLite.FRACTAL_RIDGED; _n2.fractal_octaves = 4; hub_y.clear(); slots.clear(); for b: String in t: hub_y.append(TALL[b])
func slot(x: float, z: float, r: float) -> void: slots.append([x, z, r, base(x, z)])
func _w(x: float, z: float) -> PackedFloat32Array:   # чьё это место: доли семи краёв
	var o := PackedFloat32Array(); o.resize(7); var d := PackedFloat64Array(); d.resize(7); var m := 1e30
	for k in 7: var h := Atlas.hub(k); var q := ((x - h.x) * (x - h.x) + (z - h.z) * (z - h.z)) / 361.0; d[k] = q * q; m = minf(m, d[k])
	var s := 0.0; for k in 7: o[k] = exp(-minf(d[k] - m, 60.0)); s += o[k]
	for k in 7: o[k] /= s
	return o
func base(x: float, z: float) -> float:
	var w := _w(x, z); var h := 0.0
	for k in 7: h += w[k] * hub_y[k]
	return h
func out(x: float, z: float) -> float:   # на сколько метров вышли за крайние плитки, внутри отрицательно
	var b := 0; var d := 1e9
	for k in 7: var h := Atlas.hub(k); var q := (x - h.x) * (x - h.x) + (z - h.z) * (z - h.z); if q < d: d = q; b = k
	if b == 0: return -20.0
	var h := Atlas.hub(b); var v := -99.0
	for e: int in [b - 1, b, b + 4]: var u := ang(posmod(e, 6)); v = maxf(v, (x - h.x) * u.x + (z - h.z) * u.y - Atlas.AP)
	return v
func pocket(x: float, z: float) -> float:   # до потайной поляны или хода к ней
	var b := 99.0
	for k: int in POCKET: var u := ang(k - 1); var r0 := Atlas.STEP + Atlas.AP - 3.0; var r1: float = Atlas.STEP + Atlas.AP + POCKET[k]; var al := x * u.x + z * u.y; var ac := absf(x * u.y - z * u.x); b = minf(b, Vector2(maxf(0.0, maxf(r0 - al, al - r1)), ac).length() - 1.7); b = minf(b, Vector2(x - u.x * r1, z - u.y * r1).length() - 6.4)
	return b
func road(x: float, z: float) -> float:   # до ближайшей тропы
	var k := 0; var d := 1e9
	for i in 7: var g := Atlas.hub(i); var v := (x - g.x) * (x - g.x) + (z - g.z) * (z - g.z); if v < d: d = v; k = i
	var h := Atlas.hub(k); var q := Vector2(x - h.x, z - h.z); q += Vector2(sin(z * 0.31 + k), cos(x * 0.27 + k)) * 0.8 * smoothstep(5.0, 12.0, q.length()) * smoothstep(21.0, 15.0, q.length()); var b := maxf(0.0, q.length() - (3.4 if k else 5.4))
	for e in 6:
		if k > 0 and not (posmod(e - k + 1, 6) in [2, 3, 4]) and not (e == k - 1 and k in POCKET): continue
		var u := ang(e); if q.dot(u) > 0.0: b = minf(b, absf(q.x * u.y - q.y * u.x) + (0.0 if k == 0 or e != k - 1 else 0.9))
	for s in 6:
		var a := Atlas.face(s); var u := Vector2(sin(a), cos(a)); var al := q.dot(u); if al > 0.0 and al < 11.0: b = minf(b, absf(q.x * u.y - q.y * u.x) + 0.7)
	return b
func high(x: float, z: float) -> float:
	var w := _w(x, z); var h := 0.0; var k := 0
	for i in 7: h += w[i] * hub_y[i]; if w[i] > w[k]: k = i
	var hb := Atlas.hub(k); var r := Vector2(x - hb.x, z - hb.z).length(); var o := out(x, z); var m := smoothstep(1.6, 7.0, road(x, z)) * smoothstep(5.0, 11.0, r); var n := _n1.get_noise_2d(x, z); var y := h + m * (0.55 + 1.5 * n + 0.18 * sin(x * 1.1 + z * 0.7))
	if tiles[k] == "swamp": y -= m * 1.25 * smoothstep(-0.05, 0.25, _n1.get_noise_2d(x * 1.6 + 40.0, z * 1.6)) * w[k]
	elif tiles[k] in ["cave", "snow", "castle"]: y += m * w[k] * 0.9 * maxf(0.0, n)
	if o > 0.0:
		var q := pocket(x, z); var c := smoothstep(0.0, 4.6, q); var up := smoothstep(0.4, 7.5, o) * (6.5 + 3.0 * n) + smoothstep(7.0, 60.0, o) * (14.0 + 30.0 * (_n2.get_noise_2d(x, z) * 0.5 + 0.5)); y = lerpf(h, y + up, c)
	for s: Array in slots: var d: float = Vector2(x - s[0], z - s[1]).length(); if d < s[2] + 3.4: y = lerpf(s[3], y, smoothstep(s[2], s[2] + 3.4, d))
	return y
# ---------- рельеф ----------
func build(body: StaticBody3D) -> void:
	var X := PackedFloat32Array(); var step := 1.15 if Gfx.high else 1.6; var v := -78.0; var far: Array[float] = []; var q := 78.0; var g := step
	while v <= 78.0: X.append(v); v += step
	q = X[-1]
	while q < 175.0: g *= 1.16; q += g; far.append(q)
	var L := PackedFloat32Array(); for i in range(far.size() - 1, -1, -1): L.append(-far[i])
	L.append_array(X); for f in far: L.append(f)
	var n := L.size(); var rows: Array = []; rows.resize(n); var tn := []; for b: String in tiles: tn.append([Color(SOIL[b][0]), Color(SOIL[b][1]), Color(SOIL[b][2])])
	var id := WorkerThreadPool.add_group_task(func(j: int) -> void:
		var P := PackedVector3Array(); var C := PackedColorArray(); var U := PackedFloat32Array(); var z := L[j]
		for i in n:
			var x := L[i]; P.append(Vector3(x, high(x, z), z)); var w := _w(x, z); var a := Color(0, 0, 0); var b := Color(0, 0, 0); var s := 0.0; var gn := clampf(0.5 + _n1.get_noise_2d(x * 2.0 + 9.0, z * 2.0) * 1.3, 0.0, 1.0); var top := 0
			for k in 7: if w[k] > 0.002: a += (tn[k][0] as Color).lerp(tn[k][1], gn) * w[k]; b += (tn[k][2] as Color) * w[k]; if w[k] > w[top]: top = k
			var o := out(x, z); var way := 1.0 - smoothstep(0.7, 2.4, road(x, z)) if o < 1.0 else 0.8 - smoothstep(-2.5, 0.5, pocket(x, z)); var wet := 0.0; var t: String = tiles[top]
			if t == "snow": wet = smoothstep(0.62, 0.8, gn) * 0.8 * (1.0 - way) * float(o < -2.0)
			elif t in ["village", "forest", "field"]: wet = 0.4 * way * smoothstep(0.7, 0.9, gn)
			a = a.srgb_to_linear(); b = b.srgb_to_linear(); C.append(Color(a.r, a.g, a.b, wet)); U.append_array(PackedFloat32Array([b.r, b.g, b.b, clampf(way, 0.0, 1.0)]))
		rows[j] = [P, C, U], n, -1, true); WorkerThreadPool.wait_for_group_task_completion(id)
	var P := PackedVector3Array(); var C := PackedColorArray(); var U := PackedFloat32Array(); for r: Array in rows: P.append_array(r[0]); C.append_array(r[1]); U.append_array(r[2])
	var N := PackedVector3Array(); N.resize(P.size())
	for j in n: for i in n: var a := P[j * n + maxi(i - 1, 0)]; var b := P[j * n + mini(i + 1, n - 1)]; var c := P[maxi(j - 1, 0) * n + i]; var d := P[mini(j + 1, n - 1) * n + i]; N[j * n + i] = Vector3((a.y - b.y) / (b.x - a.x), 1.0, (c.y - d.y) / (d.z - c.z)).normalized()
	soil = Gfx.mat("quest_land", {"stone": Color("8a7a7c")}); for t: Array in [["turf", "ground"], ["dirt", "ground"], ["rock", "plaster"]]: soil.set_shader_parameter(t[0], load("res://art/tex/%s.res" % t[1])); soil.set_shader_parameter(t[0] + "_n", load("res://art/tex/%s_n.res" % t[1]))
	var part := 6; var tri := PackedVector3Array()   # куски, чтобы не рисовать то, что за спиной
	for pq in part * part:
		var pi := pq % part; var pj := pq / part; var i0 := pi * (n - 1) / part; var i1 := (pi + 1) * (n - 1) / part; var j0 := pj * (n - 1) / part; var j1 := (pj + 1) * (n - 1) / part; var A := []; A.resize(Mesh.ARRAY_MAX); var p2 := PackedVector3Array(); var n2 := PackedVector3Array(); var c2 := PackedColorArray(); var u2 := PackedFloat32Array(); var ix := PackedInt32Array(); var wd := i1 - i0 + 1
		for j in range(j0, j1 + 1): p2.append_array(P.slice(j * n + i0, j * n + i1 + 1)); n2.append_array(N.slice(j * n + i0, j * n + i1 + 1)); c2.append_array(C.slice(j * n + i0, j * n + i1 + 1)); u2.append_array(U.slice((j * n + i0) * 4, (j * n + i1 + 1) * 4))
		for j in j1 - j0: for i in i1 - i0: var a := j * wd + i; ix.append_array(PackedInt32Array([a, a + 1, a + wd, a + 1, a + wd + 1, a + wd]))
		A[Mesh.ARRAY_VERTEX] = p2; A[Mesh.ARRAY_NORMAL] = n2; A[Mesh.ARRAY_COLOR] = c2; A[Mesh.ARRAY_CUSTOM0] = u2; A[Mesh.ARRAY_INDEX] = ix; var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); var m := MeshInstance3D.new(); m.mesh = am; m.material_override = soil; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON; add_child(m)
		if absf(P[j0 * n + i0].x) < 100.0 and absf(P[j0 * n + i0].z) < 100.0 or absf(P[j1 * n + i1].x) < 100.0 and absf(P[j1 * n + i1].z) < 100.0: for q2 in ix: tri.append(p2[q2])
	var cs := CollisionShape3D.new(); var sh := ConcavePolygonShape3D.new(); sh.set_faces(tri); cs.shape = sh; body.add_child(cs); _walls(body)
func _walls(body: StaticBody3D) -> void:   # невидимая граница: дальше кручи
	var wall := func(p: Vector2, u: Vector2, wide: float) -> void: var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(wide, 60, 1.0); c.shape = b; c.transform = Transform3D(Basis(Vector3.UP, atan2(u.x, u.y)), Vector3(p.x, 10, p.y)); body.add_child(c)
	for k in range(1, 7):
		var h := Vector2(Atlas.hub(k).x, Atlas.hub(k).z)
		for e: int in [k - 1, k, k + 4]:
			var u := ang(posmod(e, 6)); var s := Vector2(u.y, -u.x); var c: Vector2 = h + u * (Atlas.AP + 3.2)
			if e == k - 1 and k in POCKET:
				for g in [-1.0, 1.0]: wall.call(c + s * g * 9.0, u, 13.0); wall.call(h + s * g * 2.9 + u * (Atlas.AP + 5.5), s, 7.0)
			else: wall.call(c, u, 27.0)
	for k: int in POCKET: var u := ang(k - 1); var c: Vector2 = u * (Atlas.STEP + Atlas.AP + float(POCKET[k])); for i in 14: var a := i * TAU / 14; var v := Vector2(sin(a), cos(a)); if v.dot(-u) < 0.88: wall.call(c + v * 7.6, v, 3.5)
# ---------- трава, вода, туман ----------
func _clump(seed_: int) -> ArrayMesh:
	var g := RandomNumberGenerator.new(); g.seed = seed_; var P := PackedVector3Array(); var U := PackedVector2Array(); var C := PackedColorArray(); var N := PackedVector3Array(); var I := PackedInt32Array()
	for b in (11 if Gfx.high else 7):
		var a := g.randf() * TAU; var r := sqrt(g.randf()) * 0.42; var o := Vector3(sin(a) * r, 0, cos(a) * r); var t := g.randf() * TAU; var w := Vector3(cos(t), 0, sin(t)) * g.randf_range(0.017, 0.030); var l := Vector3(sin(t * 3.0), 0, cos(t * 3.0)) * g.randf_range(0.05, 0.24); var h := g.randf_range(0.55, 1.15); var i := P.size()
		P.append_array(PackedVector3Array([o - w, o + w, o - w * 0.8 + l * 0.3 + Vector3(0, h * 0.55, 0), o + w * 0.8 + l * 0.3 + Vector3(0, h * 0.55, 0), o + l + Vector3(0, h, 0)])); U.append_array(PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(0, 0.55), Vector2(1, 0.55), Vector2(0.5, 1.0)])); for q in 5: C.append(Color(1, 1, 1, 0)); N.append(Vector3.UP)
		I.append_array(PackedInt32Array([i, i + 1, i + 2, i + 1, i + 3, i + 2, i + 2, i + 3, i + 4]))
	return _mesh(P, U, C, N, I)
func _flower() -> ArrayMesh:   # стебель, лепестки цветом экземпляра, жёлтая середина
	var P := PackedVector3Array([Vector3(-0.012, 0, 0), Vector3(0.012, 0, 0), Vector3(0, 0.9, 0)]); var U := PackedVector2Array([Vector2(0, 0), Vector2(0, 0), Vector2(0, 0.9)]); var st := Color("4f7a34").srgb_to_linear(); var C := PackedColorArray([st, st, st]); var N := PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP]); var I := PackedInt32Array([0, 1, 2])
	for i in 6:
		var a := i * TAU / 6; var j := P.size(); var d := Vector3(sin(a), 0, cos(a)); var s := Vector3(d.z, 0, -d.x); P.append_array(PackedVector3Array([Vector3(0, 0.90, 0), d * 0.09 + s * 0.05 + Vector3(0, 0.95, 0), d * 0.15 + Vector3(0, 0.93, 0), d * 0.09 - s * 0.05 + Vector3(0, 0.95, 0)])); for q in 4: U.append(Vector2(0, 1.0 if q else 0.7)); C.append(Color(1, 1, 1, 0)); N.append(Vector3.UP)
		I.append_array(PackedInt32Array([j, j + 1, j + 2, j, j + 2, j + 3]))
	var y := Color("ffc93a").srgb_to_linear(); var j := P.size(); for i in 5: var a := i * TAU / 5; P.append(Vector3(sin(a) * 0.04, 0.955, cos(a) * 0.04)); U.append(Vector2(0, 1)); C.append(y); N.append(Vector3.UP)
	I.append_array(PackedInt32Array([j, j + 1, j + 2, j, j + 2, j + 3, j, j + 3, j + 4])); return _mesh(P, U, C, N, I)
func _mesh(P: PackedVector3Array, U: PackedVector2Array, C: PackedColorArray, N: PackedVector3Array, I: PackedInt32Array) -> ArrayMesh: var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = P; A[Mesh.ARRAY_TEX_UV] = U; A[Mesh.ARRAY_COLOR] = C; A[Mesh.ARRAY_NORMAL] = N; A[Mesh.ARRAY_INDEX] = I; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A); return m
func plant(busy: Callable) -> void:
	lawn = Gfx.mat("quest_grass", {"far": 42.0 if Gfx.high else 26.0}); var cm := [_clump(1), _clump(2), _clump(3)]; var fl := _flower(); var jobs: Array = []; for k in 7: for s in 6: jobs.append([k, s])
	var res: Array = []; res.resize(jobs.size()); var full := 2100 if Gfx.high else 520
	var id := WorkerThreadPool.add_group_task(func(j: int) -> void:
		var k: int = jobs[j][0]; var g := RandomNumberGenerator.new(); g.seed = 100 + j; var b: String = tiles[k]; var L: Array = LAWN[b]; var h := Atlas.hub(k); var c0 := Color(SOIL[b][0]).srgb_to_linear(); var c1 := Color(SOIL[b][1]).srgb_to_linear(); var o := [[], []]
		for f in 2:
			var want := int(full * L[0]) if f == 0 else int(90 * L[2] * (1.0 if Gfx.high else 0.5)); var tr := 0
			while o[f].size() < want and tr < want * 6:
				tr += 1; var a: float = (jobs[j][1] + g.randf()) * TAU / 6 + TAU / 12; var r := sqrt(g.randf()) * 24.0; var x := h.x + sin(a) * r; var z := h.z + cos(a) * r; if out(x, z) > 1.5 or road(x, z) < 1.35 + g.randf() * 0.8 or busy.call(x, z): continue
				var y := high(x, z); if b == "swamp" and y < hub_y[k] - 0.5: continue
				var gn := clampf(0.5 + _n1.get_noise_2d(x * 2.0 + 9.0, z * 2.0) * 1.3, 0.0, 1.0); if f == 0 and g.randf() > 0.35 + gn: continue
				var s: float = L[1] * g.randf_range(0.7, 1.35); var col := c0.lerp(c1, gn) * g.randf_range(1.05, 1.5) if f == 0 else Color((BLOOM[b] as Array)[g.randi() % (BLOOM[b] as Array).size()]).srgb_to_linear(); o[f].append([Transform3D(Basis(Vector3.UP, g.randf() * TAU).scaled(Vector3(1.0, s, 1.0) if f == 0 else Vector3(0.75, s * 1.15, 0.75)), Vector3(x, y - 0.03, z) - h), col])
		res[j] = o, jobs.size(), -1, true); WorkerThreadPool.wait_for_group_task_completion(id)
	for j in jobs.size():
		for f in 2:
			var l: Array = res[j][f]
			if l.is_empty(): continue
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = cm[j % 3] if f == 0 else fl; mm.instance_count = l.size(); for i in l.size(): mm.set_instance_transform(i, l[i][0]); mm.set_instance_custom_data(i, l[i][1])
			var o := MultiMeshInstance3D.new(); o.multimesh = mm; o.position = Atlas.hub(jobs[j][0]); o.material_override = lawn; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.extra_cull_margin = 1.0; add_child(o)
func dress() -> void:
	for k in 7:
		var b: String = tiles[k]; var h := Atlas.hub(k); var y := hub_y[k]
		if b == "swamp": var w := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(54, 54); w.mesh = p; w.position = h + Vector3(0, y - 0.42, 0); w.material_override = Gfx.mat("water", {"deep": Color("16301f"), "slime": Color("4a6a24"), "glow": Color("7dff6a")}); w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(w)
		var fogs: Array = {"swamp": [["6f9a6a", 0.26], 2], "grave": [["8494d0", 0.34], 3], "forest": [["a8ccb0", 0.16], 2], "shroom": [["b070e8", 0.24], 2], "snow": [["dce8ff", 0.22], 2]}.get(b, [])
		for i in (0 if fogs.is_empty() else int(fogs[1]) if Gfx.high else 1): var m := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(62, 62); m.mesh = p; m.position = h + Vector3(0, y + 0.35 + i * 0.45, 0); m.material_override = Gfx.mat("quest_mist", {"col": Color(fogs[0][0]), "amount": fogs[0][1] * (1.0 - 0.22 * i)}); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)
	# водопад прикрывает ход к одной из полян
	var u := ang(2); var fp := u * (Atlas.STEP + Atlas.AP + 2.2); var f := MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2(4.6, 8.4); q.orientation = PlaneMesh.FACE_Z; q.subdivide_width = 8; q.subdivide_depth = 12; f.mesh = q; f.rotation.y = atan2(u.x, u.y); f.position = Vector3(fp.x, base(fp.x, fp.y) + 4.0, fp.y); f.material_override = Gfx.mat("quest_fall"); add_child(f); var sp := Gfx.bits(26, 1.3, Vector3(2.2, 0.1, 0.4), Vector3.UP, 1.1, Vector2(1.0, 1.0), Color(0.9, 0.97, 1.0, 0.30), "smoke", Vector3(0, -0.6, 0), 60.0); sp.position = f.position - Vector3(0, 4.0, 0); add_child(sp); Snd.at("rain", f, -4.0, 0.7, true).max_distance = 26.0
	_live()
func _live() -> void:   # то, что летает: у каждого края своё, ездит вместе с камерой
	for q: Array in [["forest", Gfx.bits(34, 7.0, Vector3(15, 1, 15), Vector3(0.5, -1, 0.2), 0.9, Vector2(0.10, 0.10), Color(0.85, 0.62, 0.18), "dot", Vector3(0.1, -0.10, 0.05), 50.0), 6.5], ["village", Gfx.sparks(50, 9.0, Vector3(14, 3, 14), Vector3(1, 0.2, 0.4), 0.35, 0.05, Color(1.4, 1.05, 0.55, 0.9)), 2.5], ["swamp", Gfx.sparks(70, 6.0, Vector3(13, 1.6, 13), Vector3(0.3, 0.6, 0.2), 0.4, 0.075, Color(0.9, 2.2, 0.5)), 1.4], ["grave", Gfx.sparks(46, 7.0, Vector3(13, 1.4, 13), Vector3.UP, 0.45, 0.08, Color(0.5, 1.9, 1.5)), 1.0], ["shroom", Gfx.sparks(90, 8.0, Vector3(13, 3, 13), Vector3(0.1, 1, 0.1), 0.35, 0.07, Color(1.9, 0.9, 2.2)), 2.0], ["field", Gfx.sparks(80, 7.0, Vector3(14, 2.4, 14), Vector3(1, 0.1, 0.5), 1.2, 0.05, Color(1.7, 1.2, 0.5)), 1.8], ["snow", Gfx.sparks(420, 6.0, Vector3(16, 5, 16), Vector3(0.5, -1, 0.2), 1.5, 0.085, Color(1.1, 1.15, 1.3), Vector3(0, -0.2, 0)), 4.5], ["castle", Gfx.sparks(40, 8.0, Vector3(14, 3, 14), Vector3(1, 0.3, 0.2), 0.5, 0.05, Color(1.6, 1.0, 0.7)), 3.0], ["cave", Gfx.sparks(60, 6.0, Vector3(14, 2, 14), Vector3(1, 0.1, 0.3), 1.0, 0.04, Color(1.3, 0.9, 0.6)), 1.6]]: var g: GPUParticles3D = q[1]; g.emitting = false; g.preprocess = 0.0; add_child(g); _drift[q[0]] = [g, q[2]]
	for i in 3: var f := Node3D.new(); add_child(f); _birds.append([f, randf() * TAU, 26.0 + 14.0 * i, 17.0 + 4.0 * i]); for j in 6: var m := MeshInstance3D.new(); m.mesh = _bird(); m.position = Vector3((j - 2.5) * 1.6, 0.3 * sin(j * 2.0), 1.1 * absf(j - 2.5)); var t := StandardMaterial3D.new(); t.albedo_color = Color("2a2434"); t.cull_mode = BaseMaterial3D.CULL_DISABLED; t.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.material_override = t; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; f.add_child(m)
func _bird() -> ArrayMesh: var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(0, 0, -0.35), Vector3(0, 0, 0.25), Vector3(-0.75, 0.22, 0.12), Vector3(0.75, 0.22, 0.12)]); A[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 3, 1]); var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A); return m
# ---------- воздух ----------
func light(e: Environment, s: DirectionalLight3D, f: DirectionalLight3D) -> void: env = e; sun = s; fill = f; sky = Gfx.mat("quest_sky"); var k := Sky.new(); k.sky_material = sky; k.radiance_size = Sky.RADIANCE_SIZE_32; k.process_mode = Sky.PROCESS_MODE_INCREMENTAL; e.sky = k
func here(p: Vector3) -> int:
	var w := _w(p.x, p.z); var b := 0
	for k in 7: if w[k] > w[b]: b = k
	return b
func tick(d: float, p: Vector3, night: float, storm: float, feet: Array) -> void:
	_t += d; var w := _w(p.x, p.z); var c: Array = [Color(0, 0, 0), 0.0, Color(0, 0, 0), 0.0, Color(0, 0, 0), 0.0, Color(0, 0, 0), Color(0, 0, 0), Color(0, 0, 0)]
	for k in 7:
		if w[k] < 0.003: continue
		var a: Array = AIR[tiles[k]]
		for i in 9:
			if a[i] is String: c[i] = (c[i] as Color) + Color(a[i]) * w[k]
			else: c[i] += float(a[i]) * w[k]
	if _air.is_empty(): _air = c
	else: for i in 9: _air[i] = lerp(_air[i], c[i], 1.0 - exp(-1.6 * d))
	var A := _air; bolt = maxf(0.0, bolt - d * 2.6); if storm > 0.9 and randf() < d * 0.14: bolt = 1.0; Snd.play("thunder", -6.0, randf_range(0.8, 1.05))
	var fl := bolt * absf(sin(bolt * 21.0)); var nf := Color("28305e"); var sf := Color("56606e"); soak = move_toward(soak, storm, d * 0.12)
	env.background_mode = Environment.BG_SKY; env.fog_sky_affect = 0.0; env.fog_light_color = (A[0] as Color).lerp(nf, night * 0.88).lerp(sf, storm * 0.8); env.adjustment_contrast = 1.16; env.adjustment_saturation = 1.22; env.fog_density = 0.62 * A[1] * (1.0 + 0.5 * night + 1.3 * storm); env.fog_light_energy = 1.0; env.fog_sun_scatter = 0.18 * (1.0 - storm); env.fog_aerial_perspective = 0.35; env.fog_height = -1.0; env.fog_height_density = 0.05
	env.ambient_light_color = (A[4] as Color).lerp(Color("4c58a8"), night * 0.8).lerp(Color("6a7488"), storm * 0.7); env.ambient_light_energy = lerpf(A[5], 0.62, maxf(night, storm)) + fl * 0.8
	sun.light_color = (A[2] as Color).lerp(Color("93a8ff"), night).lerp(Color("aab4c8"), storm); sun.light_energy = lerpf(lerpf(A[3], 0.62, night), 0.55, storm) + 2.4 * fl; sun.light_volumetric_fog_energy = lerpf(2.2, 1.0, maxf(night, storm)); fill.light_color = (A[7] as Color).lerp(Color("5a70d0"), maxf(night, storm)); fill.light_energy = lerpf(0.34, 0.18, maxf(night, storm))
	sky.set_shader_parameter("low", (A[6] as Color).lerp(Color("2c2e66"), night).lerp(Color("5c6470"), storm)); sky.set_shader_parameter("mid", (A[7] as Color).lerp(Color("161a48"), night).lerp(Color("3c4452"), storm)); sky.set_shader_parameter("top", (A[8] as Color).lerp(Color("060820"), night).lerp(Color("222834"), storm)); sky.set_shader_parameter("sun", A[2]); sky.set_shader_parameter("night", night); sky.set_shader_parameter("storm", storm); sky.set_shader_parameter("flash", fl)
	soil.set_shader_parameter("soak", soak); soil.set_shader_parameter("shade", lerpf(0.38, 0.1, maxf(night, storm))); soil.set_shader_parameter("sky", A[7])
	if lawn:
		lawn.set_shader_parameter("gust", 1.0 + 1.4 * storm); var F := PackedVector3Array(); for i in 12: F.append(feet[i] if i < feet.size() else Vector3(0, -900, 0))
		lawn.set_shader_parameter("feet", F)
	var b: String = tiles[here(p)]; for k: String in _drift: var g: GPUParticles3D = _drift[k][0]; g.emitting = k == b; if k == b: g.global_position = Vector3(p.x, high(p.x, p.z) + float(_drift[k][1]), p.z)
	for q: Array in _birds: q[1] += d * 0.10; var f: Node3D = q[0]; f.visible = storm < 0.5; f.position = Vector3(sin(q[1]) * q[2], q[3] + 2.0 * sin(q[1] * 3.0), cos(q[1]) * q[2]); f.rotation.y = q[1] - PI / 2; for i in f.get_child_count(): (f.get_child(i) as Node3D).scale.y = 1.6 * sin(_t * 7.0 + i * 1.3)
