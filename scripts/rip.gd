class_name Rip extends Node3D
# изгнание: из пола лезут призрачные руки, растягивают зверя, как плюшевую игрушку, и он лопается по швам. Крови нет, внутри вата
const PART := {"head": ["head", "earL", "earR", "jaw"], "armL": ["armL", "foreL"], "armR": ["armR", "foreR"], "legL": ["legL", "footL"], "legR": ["legR", "footR"], "tail": ["tail1", "tail2"], "body": ["hips", "spine"]}
const PULL := {"head": Vector3(0, 1.5, 0.1), "armL": Vector3(1.7, 0.75, 0), "armR": Vector3(-1.7, 0.75, 0), "legL": Vector3(1.1, 0.10, -0.9), "legR": Vector3(-1.1, 0.10, -0.9), "tail": Vector3(0.1, 0.25, 1.5), "body": Vector3(0, 0.5, 0)}
var a: Animal
var hands := {}
var parts := {}
var _res := {}
var _job := -1
static func start(at: Node3D, who: Animal) -> Rip:   # узел стоит там же, где зверь
	var r := Rip.new(); r.a = who; at.add_child(r); r.global_transform = Transform3D(who.global_basis.orthonormalized(), who.global_position); r._cut(); return r
func _cut() -> void:   # разрезать сетку по костям заранее, в другом потоке
	var m := a.mesh.mesh as ArrayMesh; var all: Array = []; var own := {}
	for n: String in PART: for b: String in PART[n]: own[a.skel.find_bone(b)] = n
	for s in m.get_surface_count(): all.append(m.surface_get_arrays(s))
	var names: Array = PART.keys(); var num := PackedByteArray(); num.resize(a.skel.get_bone_count()); for b in num.size(): num[b] = names.find(own.get(b, "body"))
	_job = WorkerThreadPool.add_task(func() -> void:
		for s in all.size():
			var q: Array = all[s]; var ix: PackedInt32Array = q[Mesh.ARRAY_INDEX]; var bo: PackedInt32Array = q[Mesh.ARRAY_BONES]; var we: PackedFloat32Array = q[Mesh.ARRAY_WEIGHTS]; var vn: int = (q[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(); var w := bo.size() / vn; var g := PackedByteArray(); g.resize(vn)
			for i in vn:
				var bw := -1.0; var bi := 0; var o := i * w
				for j in w:
					if we[o + j] > bw: bw = we[o + j]; bi = bo[o + j]
				g[i] = num[bi]
			for n in names.size():
				var out := PackedInt32Array(); out.resize(ix.size()); var c := 0
				for i in range(0, ix.size(), 3):
					var k := g[ix[i]]; if g[ix[i + 1]] != k: k = g[ix[i + 2]]
					if k == n: out[c] = ix[i]; out[c + 1] = ix[i + 1]; out[c + 2] = ix[i + 2]; c += 3
				if c == 0: continue
				out.resize(c); var r := q.duplicate(); r[Mesh.ARRAY_BONES] = null; r[Mesh.ARRAY_WEIGHTS] = null; r[Mesh.ARRAY_INDEX] = out; if not names[n] in _res: _res[names[n]] = []
				_res[names[n]].append([s, r]))
static var _cot: StandardMaterial3D
static func cotton() -> StandardMaterial3D:
	if _cot == null: _cot = StandardMaterial3D.new(); _cot.albedo_color = Color("fff6ea"); _cot.roughness = 1.0; _cot.rim_enabled = true; _cot.rim = 0.25; _cot.normal_enabled = true; _cot.normal_texture = load("res://art/tex/fabric_n.res"); _cot.uv1_scale = Vector3(2, 2, 2); _cot.albedo_color = Color("857c72")
	return _cot
func _puff(n: Node3D, p: Vector3, r: float) -> void:   # вата торчит из шва
	for i in 5: var o := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = r * randf_range(0.5, 0.75); s.height = s.radius * 2.0; s.radial_segments = 14; s.rings = 7; o.mesh = s; o.material_override = cotton(); o.layers = 2; o.position = p + Vector3(randf_range(-1, 1), randf_range(-0.5, 0.5), randf_range(-1, 1)) * r * 0.55; n.add_child(o)
func _burst(p: Vector3, n: int, v: float) -> void:
	for q in 2:
		var g := GPUParticles3D.new(); g.amount = n if q == 0 else 8; g.lifetime = 2.8 if q == 0 else 1.6; g.one_shot = true; g.explosiveness = 0.96; g.position = p; var m := ParticleProcessMaterial.new(); m.direction = Vector3.UP; m.spread = 180.0; m.initial_velocity_min = v * 0.3; m.initial_velocity_max = v; m.gravity = Vector3(0, -1.6 if q == 0 else -9.0, 0); m.damping_min = 1.6 if q == 0 else 0.0; m.damping_max = 2.6 if q == 0 else 0.0; m.scale_min = 0.5; m.scale_max = 1.5; m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; m.emission_sphere_radius = 0.2; m.angular_velocity_min = -200; m.angular_velocity_max = 200; m.particle_flag_rotate_y = q == 1
		if q == 0: var sc := CurveTexture.new(); var cv := Curve.new(); cv.add_point(Vector2(0, 0.6)); cv.add_point(Vector2(0.15, 1.0)); cv.add_point(Vector2(0.7, 0.9)); cv.add_point(Vector2(1, 0)); sc.curve = cv; m.scale_curve = sc
		g.process_material = m; var me: PrimitiveMesh
		if q == 0: var s := SphereMesh.new(); s.radius = 0.055; s.height = 0.09; s.radial_segments = 10; s.rings = 5; s.material = cotton(); me = s
		else: var c := CylinderMesh.new(); c.top_radius = 0.035; c.bottom_radius = 0.035; c.height = 0.014; var bm := StandardMaterial3D.new(); bm.albedo_color = Color("e8b040"); bm.metallic = 0.7; bm.roughness = 0.3; c.material = bm; me = c
		g.draw_pass_1 = me; g.layers = 2; add_child(g); g.emitting = true
func _wait() -> float:
	if _job >= 0 and WorkerThreadPool.is_task_completed(_job): WorkerThreadPool.wait_for_task_completion(_job); _job = -1
	if _job < 0 and parts.size() < _res.size() and is_instance_valid(a): _build()   # по куску за кадр, чтобы не дёргалось
	await get_tree().process_frame; return get_process_delta_time()
func _build() -> void:
	var n := ""; for q: String in _res: if not q in parts: n = q; break
	var h := Node3D.new(); h.visible = false; add_child(h); var piv := a.skel.get_bone_global_rest(a.skel.find_bone(PART[n][0])).origin; var mm := ArrayMesh.new(); var o := MeshInstance3D.new()
	for q: Array in _res[n]: mm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, q[1], [], {}, _fmt(q[0])); mm.surface_set_material(mm.get_surface_count() - 1, a.mesh.get_surface_override_material(q[0]))
	o.mesh = mm; o.position = -piv; o.layers = 2; h.add_child(o); h.position = piv; parts[n] = h
	if n == "body":
		for b in ["head", "armL", "armR", "legL", "legR"]: _puff(h, a.skel.get_bone_global_rest(a.skel.find_bone(b)).origin - piv, 0.09 if b == "head" else 0.055)
	else: _puff(h, Vector3(0, 0.03 if n == "head" else 0.0, 0), {"head": 0.13, "tail": 0.05}.get(n, 0.07))
const HOLE := {"head": Vector3(0.45, 0, 1.25), "armL": Vector3(1.45, 0, 0.45), "armR": Vector3(-1.45, 0, 0.45), "legL": Vector3(1.15, 0, -0.85), "legR": Vector3(-1.15, 0, -0.85), "tail": Vector3(-0.70, 0, 1.15)}
const GRIP := {"head": 2, "armL": 7, "armR": 9, "legL": 11, "legR": 13, "tail": 15}   # за какую кость держит
const ORDER := ["armR", "legL", "head", "armL", "legR", "tail"]
var _crk := {}
var _rub := {}
var _shake := 0.0
var _floor := 0.0
static var _crm: ShaderMaterial
static var _stm: StandardMaterial3D
static func stone() -> StandardMaterial3D:
	if _stm == null: _stm = StandardMaterial3D.new(); _stm.albedo_texture = load("res://art/tex/stone.res"); _stm.normal_enabled = true; _stm.normal_texture = load("res://art/tex/stone_n.res"); _stm.uv1_triplanar = true; _stm.uv1_scale = Vector3.ONE * 1.6; _stm.albedo_color = Color("b8b0c4"); _stm.roughness = 0.9
	return _stm
static var _chm: ArrayMesh
static func chunk() -> ArrayMesh:   # колотый кусок плитки
	if _chm: return _chm
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(-1); var P := [Vector2(-0.5, -0.3), Vector2(0.1, -0.5), Vector2(0.55, -0.1), Vector2(0.3, 0.45), Vector2(-0.35, 0.4)]; var n := 5
	for i in n:
		var a: Vector2 = P[i]; var b: Vector2 = P[(i + 1) % n]; var A := Vector3(a.x, 0.16, a.y); var B := Vector3(b.x, 0.16, b.y); var A0 := Vector3(a.x * 0.8, -0.16, a.y * 0.85); var B0 := Vector3(b.x * 0.8, -0.16, b.y * 0.85)
		for v: Vector3 in [Vector3(0, 0.2, 0), A, B, A, A0, B0, A, B0, B]: st.add_vertex(v)
	st.generate_normals(); st.set_material(stone()); _chm = st.commit(); return _chm
func _open_crack(n: String) -> void:
	if _crm == null: _crm = Gfx.mat("crack")
	var m := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2.ONE * 1.9; m.mesh = p; m.material_override = _crm; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.position = HOLE[n] + Vector3(0, _floor + 0.014, 0); add_child(m); m.set_instance_shader_parameter("seed", randf()); _crk[n] = m; _tw(m, "grow", 0.0, 1.0, 0.55)
func _tw(m: MeshInstance3D, k: String, a: float, b: float, s: float) -> void: m.create_tween().tween_method(func(v: float) -> void: m.set_instance_shader_parameter(k, v), a, b, s).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
func _erupt(n: String) -> void:   # плитка лопается, летят обломки, вокруг дыры остаётся вал
	var at: Vector3 = HOLE[n] + Vector3(0, _floor, 0); _shake = 1.0; _tw(_crk[n], "hole", 0.0, 1.0, 0.16); Snd.at("r_blast", _crk[n], -7.0, randf_range(1.15, 1.4)); Snd.at("slam", _crk[n], 0.0, randf_range(0.8, 1.0))
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = chunk(); mm.instance_count = 15; var o := MultiMeshInstance3D.new(); o.multimesh = mm; o.position = at; o.layers = 3; add_child(o); _rub[n] = o
	for i in 15: var a := i * TAU / 15 + randf() * 0.3; var r := randf_range(0.27, 0.42); var b := Basis(Vector3.UP, randf() * TAU) * Basis(Vector3.RIGHT, randf_range(-0.7, 0.7)); mm.set_instance_transform(i, Transform3D(b.scaled(Vector3.ONE * randf_range(0.10, 0.22)), Vector3(cos(a) * r, 0.03 + randf() * 0.05, sin(a) * r)))
	o.scale = Vector3.ONE * 0.3; o.create_tween().tween_property(o, "scale", Vector3.ONE, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	var g := GPUParticles3D.new(); g.amount = 18; g.lifetime = 1.3; g.position = at; var m := ParticleProcessMaterial.new(); m.direction = Vector3.UP; m.spread = 38.0; m.initial_velocity_min = 2.0; m.initial_velocity_max = 5.5; m.gravity = Vector3(0, -11, 0); m.scale_min = 0.05; m.scale_max = 0.16; m.particle_flag_rotate_y = true; m.angle_max = 360.0; m.angular_velocity_min = -400; m.angular_velocity_max = 400; m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; m.emission_sphere_radius = 0.2; g.process_material = m; g.draw_pass_1 = chunk(); g.layers = 3; add_child(g); Gfx.burst(g)
	for q: Array in [[7, 0.9, 1.6, 0.7, Color(0.36, 0.34, 0.42, 0.34), "smoke", 0.0], [16, 0.5, 6.0, 0.04, Color(0.3, 1.8, 0.8), "streak", -8.0]]: var s := Gfx.bits(q[0], q[1], Vector3(0.2, 0.05, 0.2), Vector3.UP, q[2], Vector2(q[3], q[3] * (9.0 if q[5] == "streak" else 1.0)), q[4], q[5], Vector3(0, q[6], 0), 50.0); s.position = at; add_child(s); Gfx.burst(s)
	Gfx.flash(_crk[n], Color("50ff90"), 4.0, 5.0, 0.5, 0.4)
func _bone(i: int) -> Vector3: return to_local(a.skel.global_transform * a.skel.get_bone_global_pose(i).origin)
func _hold(n: String) -> Vector3:   # точка захвата на теле, она едет вместе с телом
	return _bone(GRIP[n])
const NAPE := Vector3(0, 0.50, 0.20)   # ладонь ложится на макушку сзади, пальцы на лоб
func _crown(p: Vector3, d: float) -> void: hands.head.grip(to_global(p + NAPE), to_global(p + NAPE + Vector3(0, -0.35, -1.0)), global_basis * Vector3(0, 1, 0.2), d)
func _mv(n: String, p: Vector3, to: Vector3, d: float) -> void: hands[n].grip(to_global(p), to_global(to), global_basis * (HOLE[n] as Vector3), d)
func _tick(d: float) -> void:   # тряска камеры
	_shake = maxf(0.0, _shake - d * 2.6); var c := get_viewport().get_camera_3d(); if c: c.h_offset = randf_range(-1, 1) * 0.045 * _shake * _shake; c.v_offset = randf_range(-1, 1) * 0.045 * _shake * _shake
func _gone() -> bool:
	if is_instance_valid(a): return false
	queue_free(); return true
func play_all() -> void:   # около девяти секунд: пол трескается, руки вырываются, хватают, тянут, рвут и утаскивают вниз
	_floor = a.global_position.y - global_position.y; var body := a.position; var t := 0.0; var d := 0.0; a.force = "cower"; Snd.at("hands", self, 0.0, 0.8); Snd.at("creak", self, 2.0, 0.6); var done := {}
	while t < 0.95:   # дрожит пол, ползут трещины
		d = await _wait(); t += d; if _gone(): return
		for i in 6: if t > 0.10 * i and not i in done: done[i] = true; _open_crack(ORDER[i]); Snd.at("wood1", _crk[ORDER[i]], -2.0, 0.7)
		_shake = maxf(_shake, 0.45); _tick(d)
	a.force = "startle"; t = 0.0; done = {}
	while t < 1.75:   # кулаки пробивают пол, раскрываются и нависают
		d = await _wait(); t += d; if _gone(): return
		for i in 6:
			var n: String = ORDER[i]; var ts := 0.13 * i; if t < ts: continue
			var u := (t - ts) / 0.24; var big := 0.60 if n == "head" else 0.46; var hi := {"head": 1.95, "tail": 1.0}.get(n, 0.95 if n.begins_with("leg") else 1.45) as float; var top: Vector3 = HOLE[n] * 1.06 + Vector3(0, _floor + hi, 0)
			if not i in done:
				done[i] = true; _erupt(n); var h := GhostHand.new(); h.root = to_global(HOLE[n] + Vector3(0, _floor - 0.35, 0)); h.position = HOLE[n] + Vector3(0, _floor - 0.5, 0); add_child(h); h.global_position = to_global(HOLE[n] + Vector3(0, _floor - 0.5, 0)); h.scale = Vector3.ONE * big; h.closed = true; hands[n] = h
			var e := 1.0 - pow(1.0 - minf(u, 1.0), 3.0); var over := 0.16 * sin(minf(maxf(u - 0.6, 0.0) / 1.6, 1.0) * PI); if u > 2.0 and hands[n].closed: hands[n].closed = false
			var men := smoothstep(2.2, 4.6, u); var sway := Vector3(sin(t * 5.0 + i * 1.7) * 0.05, sin(t * 6.3 + i) * 0.05, cos(t * 4.4 + i) * 0.05) * minf(u, 1.0); var p: Vector3 = (HOLE[n] + Vector3(0, _floor - 0.5, 0)).lerp(top, e) + Vector3(0, over, 0) + sway; p = p.lerp(p * Vector3(0.80, 1.0, 0.80), men); var to: Vector3 = (p + Vector3(0, 1, 0)).lerp(Vector3(0, _floor + 0.75, 0), men * 0.55); _mv(n, p, to, d)
		_tick(d)
	var was := {}; for n: String in hands: was[n] = to_local(hands[n].global_position)
	a.force = "torn"; t = 0.0; Snd.at("whoosh", self, 2.0, 0.8)
	while t < 0.26:   # бросок со всех сторон
		d = await _wait(); t += d; if _gone(): return
		for n: String in hands:
			var g := _hold(n); var out: Vector3 = (g - Vector3(0, _floor + 0.55, 0)).normalized(); var u := ease(minf(t / 0.26, 1.0), 2.4)
			if n == "head": hands.head.grip(to_global((was[n] as Vector3).lerp(g + NAPE, u) + Vector3(0, 0.3 * sin(u * PI), 0)), to_global(g + Vector3(0, 0.3, -0.6)), global_basis * Vector3(0, 1, 0.2), d * 2.0); continue
			_mv(n, (was[n] as Vector3).lerp(g + out * 0.15, u) + Vector3(0, 0.25 * sin(u * PI), 0), g, d * 2.0)
	for n: String in hands: hands[n].closed = true
	_shake = 0.8; Snd.at("grab", self, 3.0); Snd.at("gasp", self, 0.0, 1.2); t = 0.0; var beat := -1
	while t < 2.35:   # и раз, и два, и три: каждый рывок сильнее
		d = await _wait(); t += d; if _gone(): return
		var b := mini(2, int(t / 0.72)); var u := t - b * 0.72; if b != beat: beat = b; _shake = 0.45 + 0.2 * b; Snd.at("stretch", self, 0.0 + b, 1.15 - 0.12 * b); _seam(6 + 6 * b)
		var lo: float = [0.0, 0.26, 0.50][b]; var hi: float = [0.42, 0.68, 1.0][b]; var k := lerpf(lo, hi, 1.0 - pow(1.0 - minf(u / 0.22, 1.0), 3.0)); if b < 2: k = lerpf(k, [0.26, 0.50][b], smoothstep(0.46, 0.72, u))
		var tug := sin(t * 47.0) * 0.010 * (0.4 + k); a.pull = k; a.position = body + Vector3(tug, 0.20 * smoothstep(0.0, 0.3, t) + 0.30 * k, 0)
		for n: String in hands:
			var g := _hold(n); var out: Vector3 = (g - _bone(1)).normalized(); hands[n].bulge = 1.0 + 1.2 * k
			if n == "head": _crown(g, d * 2.0); continue
			_mv(n, g + out * 0.14, g, d * 2.0)
		_tick(d)
	if _job >= 0: WorkerThreadPool.wait_for_task_completion(_job); _job = -1
	while parts.size() < _res.size(): _build()
	was = {}
	for n: String in parts: var q: Transform3D = global_transform.affine_inverse() * a.skel.global_transform * a.skel.get_bone_global_pose(a.skel.find_bone(PART[n][0])); parts[n].visible = true; parts[n].position = q.origin; parts[n].basis = q.basis.orthonormalized(); was[n] = q   # хлоп: куски там же, где были лапы
	a.position = body; a.pull = 0.0; a.force = ""; a.visible = false; Snd.at("rip", self, 5.0); _shake = 1.3; var mid: Vector3 = was.body.origin + Vector3(0, 0.25, 0); _burst(mid, 90, 4.5); Gfx.ring(self, 1.8, Color("fff0d0"), 0.35, mid.y)
	t = 0.0; var fluff := false; var sunk := {}
	while t < 2.2:   # каждая рука отлетает с добычей и утаскивает её в свою дыру; голова ещё моргает
		d = await _wait(); t += d; var out := 1.0 - pow(1.0 - minf(t / 0.30, 1.0), 3.0)
		for n: String in parts:
			var h: Node3D = parts[n]; var w: Vector3 = was[n].origin; var i := ORDER.find(n)
			if n == "body": var fall := minf(t / 0.62, 1.0); h.position = Vector3(w.x, maxf(_floor + 0.13, w.y + 1.6 * t - 6.5 * t * t) + 0.07 * absf(sin(maxf(0.0, t - 0.62) * 9.0)) * exp(-5.0 * maxf(0.0, t - 0.62)), w.z); h.rotation = Vector3(fall * 1.5, 0, 0.2 * fall); continue
			var side: Vector3 = (w - mid).normalized(); var hole: Vector3 = HOLE[n] + Vector3(0, _floor, 0); var p := w + side * 0.55 * out
			if n == "head": p += Vector3(0, 0.05 * sin(t * 6.0), 0); h.rotation = Vector3(0.12 * sin(t * 5.0), sin(t * 7.0) * 0.5 * smoothstep(0.3, 0.6, t), 0.15 * sin(t * 4.0)); continue
			var dn := smoothstep(0.55 + 0.10 * i, 1.10 + 0.10 * i, t); p = p.lerp(hole + Vector3(0, -0.55, 0), dn * dn) + Vector3(0, 0.45 * sin(dn * PI), 0); h.position = p; h.basis = (was[n].basis as Basis).orthonormalized() * Basis.from_euler(Vector3(sin(t * 15.0 + i) * 0.35, 0, sin(t * 12.0 + i) * 0.35) * (1.0 - dn)); var from := p + (p - mid).normalized() * 0.16; _mv(n, from.lerp(p + Vector3(0, -0.14, 0), smoothstep(0.55, 0.9, dn)), p if dn < 0.7 else p + Vector3(0, -1, 0), d)
			if dn > 0.82 and not n in sunk: sunk[n] = true; Snd.at("grab", _crk[n], -3.0, 0.8); var s := Gfx.bits(9, 0.8, Vector3(0.2, 0.05, 0.2), Vector3.UP, 1.8, Vector2(0.8, 0.8), Color(0.42, 0.40, 0.48, 0.55), "smoke", Vector3.ZERO, 50.0); s.position = hole; add_child(s); Gfx.burst(s)
			if dn >= 1.0: h.visible = false; hands[n].visible = false
		if parts.has("head"): var w2: Vector3 = was.head.origin; parts.head.position = w2 + Vector3(0, 0.30 * out + 0.05 * sin(t * 6.0), 0); _crown(parts.head.position, d)
		_tick(d)
	t = 0.0; var hp: Vector3 = parts.head.position; var hh: Vector3 = HOLE.head + Vector3(0, _floor, 0); Snd.at("gasp", self, 0.0, 1.5)
	while t < 0.62: d = await _wait(); t += d; var u := ease(minf(t / 0.62, 1.0), 2.2); var p := hp.lerp(hh + Vector3(0, -0.9, 0), u) + Vector3(0, 0.35 * sin(u * PI), 0); parts.head.position = p; parts.head.rotation.x = -u; _crown(p, d)
	Snd.at("grab", _crk.head, 0.0, 0.7); parts.head.visible = false; hands.head.visible = false; var r: GhostHand = hands.armR; r.closed = false; r.bulge = 1.0; r.visible = true; t = 0.0; var bp: Vector3 = parts.body.position; var hm: Vector3 = HOLE.armR + Vector3(0, _floor - 0.5, 0); var top := HOLE.armR * 1.0 + Vector3(0, _floor + 1.15, 0)
	while t < 2.0:   # одна рука возвращается за забытым туловищем и машет на прощание
		d = await _wait(); t += d
		if t < 0.35: _mv("armR", hm.lerp(top, ease(t / 0.35, 0.4)), top + Vector3(0, 2, 0), d)
		elif t < 0.95: var u := t - 0.35; _mv("armR", top + Vector3(0.12 * sin(u * 24.0), 0, 0), top + Vector3(0.7 * sin(u * 24.0), 1.5, 0), d * 2.0)
		elif t < 1.25: _mv("armR", top.lerp(bp + Vector3(-0.12, 0.30, 0), ease((t - 0.95) / 0.3, 2.0)), bp, d * 2.0)
		else:
			if not fluff: fluff = true; r.closed = true; Snd.at("grab", self, 2.0); _burst(bp, 20, 2.0)
			var u := ease(clampf((t - 1.32) / 0.6, 0.0, 1.0), 2.0); parts.body.position = bp.lerp(hm + Vector3(0, -0.35, 0), u) + Vector3(0, 0.3 * sin(u * PI), 0); _mv("armR", parts.body.position + Vector3(-0.10, 0.28, 0) * (1.0 - u * 0.6), parts.body.position + Vector3(0, -0.3 * u, 0), d)
	for n: String in hands: hands[n].queue_free()
	for n: String in parts: parts[n].queue_free()
	hands.clear(); parts.clear(); var c := get_viewport().get_camera_3d(); if c: c.h_offset = 0.0; c.v_offset = 0.0
	for n: String in _crk: _tw(_crk[n], "fade", 1.0, 0.0, 1.8); if n in _rub: _rub[n].create_tween().tween_property(_rub[n], "scale", Vector3(1, 0.01, 1), 1.8)
	get_tree().create_timer(2.5).timeout.connect(queue_free)
func _seam(n: int) -> void:   # швы трещат: нитки, пуговицы и клочки ваты
	_burst(_bone(1) + Vector3(0, 0.12, 0), n, 1.8)
func _fmt(s: int) -> int:   # у добавочных каналов свой формат, его надо повторить
	return (a.mesh.mesh as ArrayMesh).surface_get_format(s) & (((1 << 12) - 1) << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
func _exit_tree() -> void:
	if _job >= 0: WorkerThreadPool.wait_for_task_completion(_job); _job = -1
	if is_instance_valid(a): a.scale = Vector3.ONE; a.visible = true; a.pull = 0.0; a.force = ""
