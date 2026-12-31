class_name CasinoNeon extends Node3D
# Вегас на борту: неоновые вывески, бегущие лампочки, табло большого куша и поющий фонтан. Только картинка
const PINK := Color("ff2a86"); const CYAN := Color("20dcff"); const GOLD := Color("ffb42a"); const VIO := Color("a44cff"); const RED := Color("ff2a30"); const LIME := Color("5cff6a")
var signs: Array = []        # [материал, цвет, как мигает]
var jets: Array[MeshInstance3D] = []
var spots: Array[OmniLight3D] = []
var jack := 0                # что показывает табло: догоняет настоящее число
var want := 2000
var win := 0.0               # секунды праздника после большого выигрыша
var _tick: Array = []
var _bulb: SphereMesh
var _m := {}
static var _abc := {}        # знак -> сетка трубок высотой 1
static func _arc(x: float, y: float, rx: float, ry: float, a: float, b: float) -> Array:
	var r := []; for i in 17: var t := deg_to_rad(lerpf(a, b, i / 16.0)); r.append(Vector2(x + cos(t) * rx, y + sin(t) * ry))
	return r
static func _pts(a: Array) -> Array:
	var r := []; for i in range(0, a.size(), 2): r.append(Vector2(a[i], a[i + 1]))
	return r
static func strokes(c: String) -> Array:   # линии буквы: x от 0, низ 0, верх 1; последним числом ширина
	var V := _pts
	var O := _arc(0.36, 0.5, 0.36, 0.5, 90, 450)
	match c:
		"А": return [V.call([0, 0, 0.35, 1, 0.70, 0]), V.call([0.13, 0.36, 0.57, 0.36]), 0.70]
		"Б": return [V.call([0.56, 1, 0, 1, 0, 0]) + _arc(0.30, 0.29, 0.28, 0.29, -90, 90) + V.call([0, 0.58]), 0.58]
		"В": return [V.call([0, 0, 0, 1]) + _arc(0.28, 0.76, 0.24, 0.24, 90, -90) + V.call([0, 0.52]), V.call([0.28, 0.52]) + _arc(0.32, 0.26, 0.26, 0.26, 90, -90) + V.call([0, 0]), 0.58]
		"Д": return [V.call([0, -0.16, 0, 0.06, 0.70, 0.06, 0.70, -0.16]), V.call([0.10, 0.06, 0.20, 1, 0.58, 1, 0.58, 0.06]), 0.70]
		"Е": return [V.call([0.52, 1, 0, 1, 0, 0, 0.52, 0]), V.call([0, 0.51, 0.44, 0.51]), 0.52]
		"Ж": return [V.call([0.42, 0, 0.42, 1]), V.call([0, 1, 0.42, 0.5, 0, 0]), V.call([0.84, 1, 0.42, 0.5, 0.84, 0]), 0.84]
		"З": return [_arc(0.26, 0.75, 0.26, 0.25, 150, -90) + _arc(0.27, 0.25, 0.29, 0.25, 90, -150), 0.56]
		"И", "Й": return [V.call([0, 1, 0, 0, 0.60, 1, 0.60, 0])] + ([_arc(0.30, 1.24, 0.17, 0.11, 200, 340)] if c == "Й" else []) + [0.60]
		"К": return [V.call([0, 0, 0, 1]), V.call([0.56, 1, 0.03, 0.46]), V.call([0.18, 0.62, 0.60, 0]), 0.60]
		"Л": return [V.call([0, 0, 0.10, 0.04, 0.18, 1, 0.62, 1, 0.62, 0]), 0.62]
		"М": return [V.call([0, 0, 0, 1, 0.38, 0.35, 0.76, 1, 0.76, 0]), 0.76]
		"Н": return [V.call([0, 0, 0, 1]), V.call([0.60, 0, 0.60, 1]), V.call([0, 0.52, 0.60, 0.52]), 0.60]
		"О", "0": return [O, 0.72]
		"П": return [V.call([0, 0, 0, 1, 0.60, 1, 0.60, 0]), 0.60]
		"Р", "P": return [V.call([0, 0, 0, 1]) + _arc(0.28, 0.71, 0.29, 0.29, 90, -90) + V.call([0, 0.42]), 0.57]
		"С": return [_arc(0.36, 0.5, 0.36, 0.5, 50, 310), 0.62]
		"Т": return [V.call([0, 1, 0.64, 1]), V.call([0.32, 1, 0.32, 0]), 0.64]
		"У": return [V.call([0, 1, 0.33, 0.36]), V.call([0.62, 1, 0.24, 0.10, 0.06, 0]), 0.62]
		"Ф": return [V.call([0.40, 0, 0.40, 1.04]), _arc(0.40, 0.55, 0.40, 0.30, 90, 450), 0.80]
		"Ч": return [V.call([0, 1]) + _arc(0.28, 0.70, 0.28, 0.26, 180, 290) + V.call([0.58, 0.54]), V.call([0.58, 1, 0.58, 0]), 0.58]
		"Ш": return [V.call([0, 1, 0, 0, 0.84, 0, 0.84, 1]), V.call([0.42, 0, 0.42, 1]), 0.84]
		"Ы": return [V.call([0, 1, 0, 0]) + _arc(0.28, 0.28, 0.26, 0.28, -90, 90) + V.call([0, 0.56]), V.call([0.78, 0, 0.78, 1]), 0.78]
		"Ь": return [V.call([0, 1, 0, 0]) + _arc(0.28, 0.28, 0.28, 0.28, -90, 90) + V.call([0, 0.56]), 0.56]
		"V": return [V.call([0, 1, 0.33, 0, 0.66, 1]), 0.66]
		"I": return [V.call([0, 0, 0, 1]), 0.0]
		"1": return [V.call([0.08, 0.78, 0.34, 1, 0.34, 0]), 0.72]
		"2": return [_arc(0.34, 0.69, 0.31, 0.31, 170, -30) + V.call([0.02, 0, 0.68, 0]), 0.72]
		"3": return [_arc(0.32, 0.75, 0.28, 0.25, 150, -90) + _arc(0.33, 0.25, 0.32, 0.25, 90, -150), 0.72]
		"4": return [V.call([0.68, 0.28, 0, 0.28, 0.46, 1, 0.46, 0]), 0.72]
		"5": return [V.call([0.60, 1, 0.12, 1, 0.07, 0.55]) + _arc(0.32, 0.32, 0.32, 0.32, 120, -140), 0.72]
		"6": return [V.call([0.52, 1, 0.12, 0.55]) + _arc(0.35, 0.31, 0.32, 0.31, 150, -210), 0.72]
		"7": return [V.call([0.02, 1, 0.68, 1, 0.26, 0]), 0.72]
		"8": return [_arc(0.35, 0.76, 0.26, 0.24, 270, -90), _arc(0.35, 0.26, 0.33, 0.26, 90, 450), 0.72]
		"9": return [V.call([0.18, 0, 0.58, 0.45]) + _arc(0.35, 0.69, 0.32, 0.31, -30, 330), 0.72]
		"-": return [V.call([0, 0.5, 0.34, 0.5]), 0.34]
	return [0.30]
static func glyph(c: String) -> Array:   # [сетка, ширина]
	if c in _abc: return _abc[c]
	var S := strokes(c); var w: float = S.pop_back(); var m: ArrayMesh = null; var r := 0.068
	if S:
		var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
		for P: Array in S:
			var R := []; for i in P.size():   # кольца поперёк линии: на изломе по биссектрисе
				var a: Vector2 = (P[i] - P[i - 1]).normalized() if i > 0 else Vector2.ZERO; var b: Vector2 = (P[i + 1] - P[i]).normalized() if i < P.size() - 1 else Vector2.ZERO; var shut: bool = P[0].distance_to(P[-1]) < 0.001; if shut and i == 0: a = (P[-1] - P[-2]).normalized()
				if shut and i == P.size() - 1: b = (P[1] - P[0]).normalized()
				var t := (a + b).normalized() if (a + b).length() > 0.1 else (a if a != Vector2.ZERO else b); var n := t.orthogonal(); var k := minf(1.0 / maxf(0.45, absf(t.dot(a if a != Vector2.ZERO else b))), 1.8); var q := []; for j in 8: var u := j * TAU / 8.0; q.append(Vector3(P[i].x + n.x * cos(u) * r * k, P[i].y + n.y * cos(u) * r * k, sin(u) * r))
				R.append(q)
			for i in R.size() - 1: for j in 8: for v: Vector3 in [R[i][j], R[i + 1][j], R[i + 1][(j + 1) % 8], R[i][j], R[i + 1][(j + 1) % 8], R[i][(j + 1) % 8]]: s.add_vertex(v)
			for e: int in [0, -1]: var o := Vector3(P[e].x, P[e].y, 0); for j in 8: for v: Vector3 in [o, R[e][j], R[e][(j + 1) % 8]]: s.add_vertex(v)
		m = s.commit()
	_abc[c] = [m, w]; return _abc[c]
func text(t: String, p: Vector3, yaw: float, z: float, c: Color, how := 0) -> Array:   # неоновая вывеска: трубки по буквам, середина в p
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.cull_mode = BaseMaterial3D.CULL_DISABLED; var b := Basis(Vector3.UP, yaw); var w := -0.24; for q in t: w += glyph(q)[1] + 0.24
	var x := -w / 2; var r := []; for q in t:
		var g := glyph(q); var o := MeshInstance3D.new(); o.mesh = g[0]; o.material_override = m; o.layers = 2; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o); o.transform = Transform3D(b.scaled(Vector3.ONE * z), p + b * Vector3(x * z, -z * 0.5, 0)); x += g[1] + 0.24; r.append(o)
	signs.append([m, c, how]); return r
func bulbs(P: Array, c: Color, gap := 4.0, r := 0.035, speed := 7.0) -> void:
	if _bulb == null: _bulb = SphereMesh.new(); _bulb.radius = 1.0; _bulb.height = 2.0; _bulb.radial_segments = 8; _bulb.rings = 4
	var key := "%s%s%s" % [c, gap, speed]; if not key in _m: var m := ShaderMaterial.new(); m.shader = load("res://shaders/bulbs.gdshader"); m.set_shader_parameter("col", c); m.set_shader_parameter("gap", gap); m.set_shader_parameter("speed", speed); _m[key] = m
	var q := MultiMesh.new(); q.transform_format = MultiMesh.TRANSFORM_3D; q.mesh = _bulb; q.instance_count = P.size(); for i in P.size(): q.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * r), P[i]))
	var o := MultiMeshInstance3D.new(); o.multimesh = q; o.material_override = _m[key]; o.layers = 2; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o)
static func run(a: Array, step: float) -> Array:   # точки по ломаной с шагом
	var r := []; for i in a.size() - 1: var n := maxi(1, roundi(a[i].distance_to(a[i + 1]) / step)); for j in n: r.append(a[i].lerp(a[i + 1], float(j) / n))
	return r
func frame(p: Vector3, yaw: float, w: float, h: float, c: Color, gap := 4.0, r := 0.035, step := 0.16) -> void:
	var b := Basis(Vector3.UP, yaw); var f := func(x: float, y: float) -> Vector3: return p + b * Vector3(x * w / 2, y * h / 2, 0)
	bulbs(run([f.call(-1, -1), f.call(-1, 1), f.call(1, 1), f.call(1, -1), f.call(-1, -1)], step), c, gap, r)
func board(p: Vector3, yaw: float, w: float, h: float) -> void: var o := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(w, h, 0.08); o.mesh = b; var m := StandardMaterial3D.new(); m.albedo_color = Color("140812"); m.roughness = 0.35; m.metallic = 0.3; o.material_override = m; o.position = p - Basis(Vector3.UP, yaw).z * 0.07; o.rotation.y = yaw; o.layers = 2; add_child(o)
func glow(p: Vector3, c: Color, e: float, r: float) -> void: var l := OmniLight3D.new(); l.position = p; l.light_color = c; l.light_energy = e; l.omni_range = r; l.set_meta("e", e); add_child(l); spots.append(l)
func _ready() -> void:
	if has_meta("quiz"): return   # в студии только вывески, их ставит сама студия
	# большой зал
	board(Vector3(0, 4.42, -8.72), 0.0, 9.4, 1.30); text("БОЛЬШОЙ КУШ", Vector3(0, 4.42, -8.68), 0.0, 0.84, PINK, 1); frame(Vector3(0, 4.42, -8.66), 0.0, 9.4, 1.30, GOLD, 4.0, 0.042)
	board(Vector3(0, 4.45, 8.86), PI, 7.6, 1.30); text("ДЖЕКПОТ", Vector3(1.85, 4.45, 8.76), PI, 0.40, CYAN, 0); _tick = text("0000000", Vector3(-0.95, 4.45, 8.76), PI, 0.62, GOLD, 0); frame(Vector3(0, 4.45, 8.80), PI, 7.6, 1.30, RED, 3.0, 0.042)
	text("БАР", Vector3(11.80, 4.55, -1.5), -PI / 2, 0.74, CYAN, 2); text("ШОУ", Vector3(11.80, 4.55, 1.5), -PI / 2, 0.74, PINK, 3); bulbs(run([Vector3(11.80, 0.1, -3.55), Vector3(11.80, 3.78, -3.55), Vector3(11.80, 3.78, 3.55), Vector3(11.80, 0.1, 3.55)], 0.16), GOLD)
	text("VIP", Vector3(-11.80, 3.55, -4.45), PI / 2, 0.72, VIO, 2); text("КАССА", Vector3(-11.80, 3.55, 4.40), PI / 2, 0.52, GOLD, 0); for z: Array in [[-4.40, 0.92, VIO], [4.40, 1.06, GOLD]]: bulbs(run([Vector3(-11.80, 0.1, z[0] - z[1]), Vector3(-11.80, 2.95, z[0] - z[1]), Vector3(-11.80, 2.95, z[0] + z[1]), Vector3(-11.80, 0.1, z[0] + z[1])], 0.15), z[2])
	text("УДАЧА", Vector3(11.80, 4.30, -5.9), -PI / 2, 0.62, LIME, 3); text("777", Vector3(-11.80, 3.30, -2.2), PI / 2, 0.70, RED, 3)
	for s: float in [-1.0, 1.0]:   # островки автоматов
		for q: float in [0.0, PI]: text("777" if s < 0 else "ФОРТУНА", Vector3(5.2 * s, 2.32, 6.1 + (0.10 if q == 0.0 else -0.10)), q, 0.46 if s < 0 else 0.34, RED if s < 0 else CYAN, 3)
		board(Vector3(5.2 * s, 2.32, 6.17), 0.0, 3.0, 0.62)
		for z: float in [5.92, 6.28]: bulbs(run([Vector3(5.2 * s - 1.7, 1.95, z), Vector3(5.2 * s + 1.7, 1.95, z)], 0.12), GOLD, 3.0, 0.03, 9.0)
		for z: float in [-5.2, 5.2]:
			for x: float in [3.4, 8.0]:   # огни вьются вокруг колонн
				var P := []; for i in 72: var a := i * 0.42; P.append(Vector3(x * s + cos(a) * 0.30, 0.5 + i * 0.058, z + sin(a) * 0.30))
				bulbs(P, [PINK, GOLD][int(x > 5.0)], 6.0, 0.022, 9.0)
	bulbs(run([Vector3(-11.8, 5.28, -8.8), Vector3(11.8, 5.28, -8.8), Vector3(11.8, 5.28, 8.8), Vector3(-11.8, 5.28, 8.8), Vector3(-11.8, 5.28, -8.8)], 0.24), GOLD, 5.0, 0.038, 6.0)
	for x: float in [-6.0, -3.0, 0.0, 3.0, 6.0]: bulbs(run([Vector3(x * 1.0, 5.38, -8.7), Vector3(x, 5.38, 8.7)], 0.36), [PINK, CYAN][int(absf(x)) / 3 % 2], 3.0, 0.030, 5.0)
	# бар и сцена, ложа
	text("КОКТЕЙЛИ", Vector3(17, 4.35, -8.70), 0.0, 0.46, PINK, 2); bulbs(run([Vector3(14.2, 3.78, -8.5), Vector3(19.8, 3.78, -8.5)], 0.14), CYAN); text("ШТОРМ-ШОУ", Vector3(17, 4.50, 8.80), PI, 0.52, GOLD, 1); bulbs(run([Vector3(12.3, 5.3, -8.8), Vector3(21.7, 5.3, -8.8), Vector3(21.7, 5.3, 8.8), Vector3(12.3, 5.3, 8.8), Vector3(12.3, 5.3, -8.8)], 0.26), VIO, 5.0, 0.036)
	text("ВЫСОКИЕ СТАВКИ", Vector3(-17, 4.35, -8.70), 0.0, 0.42, GOLD, 1); bulbs(run([Vector3(-21.7, 5.3, -8.8), Vector3(-12.3, 5.3, -8.8), Vector3(-12.3, 5.3, -0.3), Vector3(-21.7, 5.3, -0.3), Vector3(-21.7, 5.3, -8.8)], 0.26), VIO, 5.0, 0.036)
	# снаружи: вывеска во всю стену кормы и над прогулочной палубой
	board(Vector3(22.38, 4.45, 0), PI / 2, 9.6, 1.5); text("БОЛЬШОЙ КУШ", Vector3(22.44, 4.45, 0), PI / 2, 0.90, PINK, 1); frame(Vector3(22.46, 4.45, 0), PI / 2, 9.6, 1.5, GOLD, 4.0, 0.05, 0.2); bulbs(run([Vector3(22.46, 0.1, -1.36), Vector3(22.46, 3.05, -1.36), Vector3(22.46, 3.05, 1.36), Vector3(22.46, 0.1, 1.36)], 0.16), CYAN)
	text("КАЗИНО", Vector3(0, 4.2, 9.36), 0.0, 0.95, CYAN, 2); bulbs(run([Vector3(-1.36, 0.1, 9.42), Vector3(-1.36, 3.1, 9.42), Vector3(1.36, 3.1, 9.42), Vector3(1.36, 0.1, 9.42)], 0.16), GOLD)
	for q: Array in [[Vector3(0, 3.6, -7.2), PINK, 2.2, 7.0], [Vector3(0, 3.6, 7.2), Color("ff7a30"), 1.8, 7.0], [Vector3(10.2, 3.2, 0), CYAN, 1.5, 6.0], [Vector3(-10.2, 2.6, -3.4), VIO, 1.5, 5.5], [Vector3(-5.2, 2.6, 6.1), RED, 1.4, 4.5], [Vector3(5.2, 2.6, 6.1), CYAN, 1.4, 4.5], [Vector3(17, 3.4, -7.0), PINK, 1.4, 6.0], [Vector3(24.4, 3.6, 0), PINK, 2.0, 8.0], [Vector3(0, 1.0, 0), CYAN, 1.6, 4.0]]: glow(q[0], q[1], q[2], q[3])
	_fountain()
func _fountain() -> void:   # чаша в центре зала: двенадцать струй по кругу и высокая посередине
	var w := MeshInstance3D.new(); var d := CylinderMesh.new(); d.top_radius = 1.13; d.bottom_radius = 1.13; d.height = 0.02; w.mesh = d; var m := StandardMaterial3D.new(); m.albedo_color = Color("062c40"); m.emission_enabled = true; m.emission = Color("18a8d8"); m.emission_energy_multiplier = 0.9; m.roughness = 0.22; m.metallic_specular = 0.25; m.metallic = 0.0; w.material_override = m; w.position = Vector3(0, 0.40, 0); w.layers = 2; add_child(w)
	for i in 13: var c := CylinderMesh.new(); c.top_radius = 0.055 if i < 12 else 0.10; c.bottom_radius = 0.030 if i < 12 else 0.05; c.height = 1.0; c.cap_top = false; c.cap_bottom = false; c.radial_segments = 12; var o := MeshInstance3D.new(); o.mesh = c; var a := i * TAU / 12.0; o.set_meta("o", Vector3(cos(a) * 0.86, 0.40, sin(a) * 0.86) if i < 12 else Vector3(0, 0.86, 0)); var j := Gfx.mat("jet").duplicate() as ShaderMaterial; o.material_override = j; o.layers = 2; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o); jets.append(o)
func step(c: float, d: float, dark: float) -> void:
	win = maxf(0.0, win - d); var on := 1.0 - 0.94 * dark; var party := win > 0.0
	for q: Array in signs:
		var k := 1.0; match int(q[2]):
			1: k = 0.80 + 0.20 * sin(c * 2.4)
			2: k = 1.0 if fposmod(c * 0.8, 6.0) > 0.35 or fposmod(c * 11.0, 1.0) > 0.5 else 0.25
			3: k = 1.0 if fposmod(c * 1.5, 1.0) < 0.62 else 0.42
		if party: k = 1.5 if fposmod(c * 6.0, 1.0) < 0.5 else 0.5
		var x: Color = q[1]; (q[0] as StandardMaterial3D).albedo_color = Color(x.r * 2.1 + 0.18, x.g * 2.1 + 0.18, x.b * 2.1 + 0.18) * k * on
	for i in spots.size(): spots[i].light_energy = float(spots[i].get_meta("e")) * on * (0.85 + 0.15 * sin(c * 1.7 + i * 2.0)) * (1.6 if party else 1.0)
	if spots.is_empty(): return
	spots[-1].light_color = Color.from_hsv(0.50 + 0.28 * (0.5 + 0.5 * sin(c * 0.35)), 0.7, 1.0)
	if jack != want: jack = want if absi(jack - want) < 3 else jack + int((want - jack) * minf(1.0, d * 5.0)) + signi(want - jack); var z := str(jack).pad_zeros(7); for i in 7: _tick[i].mesh = glyph(z[i])[0]; _tick[i].visible = i >= 7 - str(jack).length()
	var act := int(c / 7.0) % 4; var u := fposmod(c, 7.0) / 7.0; var soft := smoothstep(0.0, 0.08, u) * smoothstep(1.0, 0.92, u)
	for i in jets.size():   # фонтан танцует: волна, вздох, поочерёдно, вместе
		var o := jets[i]; var a := i * TAU / 12.0; var h: float = [0.55 + 0.35 * sin(c * 3.0 + a), 0.35 + 0.65 * absf(sin(c * 1.3)), 0.95 if i % 2 == int(c * 1.8) % 2 else 0.30, 0.5 + 0.4 * sin(c * 2.0 + a * 3.0)][act]
		if i == 12: h = [1.3, 1.0 + 0.6 * absf(sin(c * 1.3)), 1.5, 0.8 + 0.6 * sin(c * 2.0)][act]
		h = lerpf(0.30, h, soft) * (0.25 + 0.75 * (1.0 - dark)) * (1.35 if party else 1.0); var y := lerpf(o.scale.y, h, 1.0 - exp(-7.0 * d)); var p: Vector3 = o.get_meta("o"); o.scale = Vector3(1, maxf(0.05, y), 1); o.position = p + Vector3(0, y / 2, 0); (o.material_override as ShaderMaterial).set_shader_parameter("col", Color.from_hsv(0.50 + 0.28 * (0.5 + 0.5 * sin(c * 0.35 + i * 0.12)), 0.65, 1.0))
