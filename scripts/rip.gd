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
func _hand(n: String, from: Vector3, sz: float) -> GhostHand: var h := GhostHand.new(); h.position = from; add_child(h); h.scale = Vector3.ONE * sz; hands[n] = h; return h
func _set_hand(n: String, p: Vector3, to: Vector3) -> void:   # куда поставить и куда смотрят пальцы (свои координаты)
	var h: GhostHand = hands[n]; h.position = p; var g := global_basis * (to - p); if g.length() > 0.05: h.aim(g.normalized())
func play_all() -> void:   # около семи секунд
	var home := {}; var i := 0; var body := a.position; var foot := a.global_position.y - global_position.y; Snd.at("hands", self, 0.0)
	for n: String in PULL:
		if n == "body": continue
		var d: Vector3 = PULL[n]; var out := Vector3(d.x, 0, d.z); out = out.normalized() * 1.75 if out.length() > 0.3 else Vector3(0.9, 0, 1.3); home[n] = out + Vector3(0, foot - 0.5, 0); _hand(n, home[n], 0.42 if n != "head" else 0.60)
	var t := 0.0   # лезут из пола и покачиваются
	while t < 1.15:
		t += await _wait(); i = 0; if not is_instance_valid(a): queue_free(); return
		for n: String in hands: i += 1; var u := smoothstep(0.08 * i, 0.55 + 0.08 * i, t); var top: Vector3 = home[n] * Vector3(1, 0, 1) + Vector3(0.10 * sin(t * 6.0 + i), 1.5 + 0.12 * sin(t * 5.0 + i * 2.0) - 0.4 * float(n.begins_with("leg")), 0.08 * cos(t * 5.0 + i)); _set_hand(n, (home[n] as Vector3).lerp(top, u), top + Vector3(-top.x * 0.25, 2, 0.01 - top.z * 0.25))
	var grab := {"head": Vector3(0, 1.08, 0), "armL": Vector3(0.30, 0.42, 0), "armR": Vector3(-0.30, 0.42, 0), "legL": Vector3(0.09, 0.10, -0.03), "legR": Vector3(-0.09, 0.10, -0.03), "tail": Vector3(0, 0.36, 0.28)}; var was := {}; for n: String in hands: was[n] = hands[n].position
	t = 0.0   # хватают
	while t < 0.28: t += await _wait(); for n: String in hands: var u := ease(minf(t / 0.28, 1.0), 2.5); _set_hand(n, (was[n] as Vector3).lerp(grab[n], u) + Vector3(0, 0.3 * sin(u * PI), 0), grab[n])
	for n: String in hands: hands[n].closed = true
	if not is_instance_valid(a): queue_free(); return
	Snd.at("grab", self, 3.0); Snd.at("gasp", self, 0.0, 1.2); Snd.at("stretch", self, 2.0); t = 0.0
	while t < 1.7:   # тянут каждый к себе
		t += await _wait(); if not is_instance_valid(a): queue_free(); return
		var k := t / 1.7; var tug := sin(t * 17.0) * 0.05 * (0.4 + k); var up := smoothstep(0.0, 0.35, k) * 0.42; var wx := 1.0 + 0.55 * k * k + tug; var wy := 1.0 + 0.34 * k * k - tug; a.scale = Vector3(wx, wy, 1.0 + 0.25 * k); a.position = body + Vector3(tug * 1.4, up, 0); a.rotation.z = tug * 1.5
		for n: String in hands: var g: Vector3 = grab[n]; var p := Vector3(g.x * wx, g.y * wy + up, g.z * 1.3) + Vector3(tug * 1.4, 0, 0); _set_hand(n, p + (p - Vector3(0, 0.55 + up, 0)).normalized() * 0.24, Vector3(0, 0.55 + up, 0))
	if _job >= 0: WorkerThreadPool.wait_for_task_completion(_job); _job = -1
	var up0 := 0.42
	while parts.size() < _res.size(): _build()
	for n: String in parts: parts[n].visible = true; parts[n].position += Vector3(0, up0, 0)   # хлоп!
	a.scale = Vector3.ONE; a.position = body; a.rotation.z = 0.0; a.visible = false; Snd.at("rip", self, 5.0); _burst(Vector3(0, 0.95, 0), 90, 4.5)
	was = {}; for n: String in parts: was[n] = parts[n].position
	t = 0.0; var fluff := false
	while t < 1.9:   # руки разлетаются с добычей и уходят в пол; голова ещё висит и моргает
		t += await _wait(); var out := 1.0 - pow(1.0 - minf(t / 0.35, 1.0), 3.0); var dn := smoothstep(0.75, 1.45, t)
		for n: String in parts:
			var d: Vector3 = PULL[n]; var p: Vector3 = (was[n] as Vector3) + d * 0.62 * out; var h: Node3D = parts[n]
			if n == "body": p = was[n] + Vector3(0, 0.5 * sin(minf(t / 0.7, 1.0) * PI) - smoothstep(0.35, 0.75, t) * (up0 + 0.12), 0); h.rotation = Vector3(minf(t * 2.4, 1.5), 0, 0.2)
			elif n == "head": p = was[n] + Vector3(0, 0.25 * out + 0.05 * sin(t * 6.0), 0); h.rotation = Vector3(0.12 * sin(t * 5.0), sin(t * 7.0) * 0.5 * smoothstep(0.3, 0.6, t), 0.15 * sin(t * 4.0))
			else: p = p.lerp((home[n] as Vector3) + Vector3(0, -0.4, 0), dn); h.rotation = Vector3(sin(t * 14.0 + p.x) * 0.5, 0, sin(t * 11.0) * 0.6)
			h.position = p
			if n in hands: var from := Vector3(0, 0.7 + up0, 0); _set_hand(n, p + ((p - from).normalized() * 0.16 if n != "head" else Vector3(0, 0.50, 0.05)), p)
	t = 0.0; var hp: Vector3 = parts.head.position; Snd.at("grab", self, 0.0, 0.8); Snd.at("gasp", self, 0.0, 1.5)
	while t < 0.55: t += await _wait(); var u := ease(t / 0.55, 2.2); var p := hp.lerp(home.head + Vector3(0, -0.6, 0), u); parts.head.position = p; parts.head.rotation.x = -u; _set_hand("head", p + Vector3(0, 0.45, 0.05), p)
	parts.head.visible = false; for n: String in hands: if n != "armR": hands[n].visible = false
	hands.armR.closed = false; t = 0.0; var bp: Vector3 = parts.body.position; var hm: Vector3 = home.armR
	while t < 1.9:   # одна рука возвращается за забытым туловищем и машет на прощание
		t += await _wait(); var over := Vector3(bp.x, bp.y + 0.35, bp.z); var top := hm * Vector3(1, 0, 1) + Vector3(0, 1.0, 0)
		if t < 0.35: _set_hand("armR", hm.lerp(top, ease(t / 0.35, 0.4)), top + Vector3(0, 1, 0.01))
		elif t < 0.85: var u := t - 0.35; _set_hand("armR", top + Vector3(0.22 * sin(u * 25.0), 0, 0), top + Vector3(0.6 * sin(u * 25.0), 1.5, 0.01))
		elif t < 1.15: _set_hand("armR", top.lerp(over, ease((t - 0.85) / 0.3, 2.0)), bp)
		else:
			if not fluff: fluff = true; hands.armR.closed = true; Snd.at("grab", self, 2.0); _burst(bp, 20, 2.0)
			var u := ease(clampf((t - 1.2) / 0.55, 0.0, 1.0), 2.0); parts.body.position = bp.lerp(hm + Vector3(0, -0.5, 0), u); _set_hand("armR", parts.body.position + Vector3(0, 0.32, 0), parts.body.position)
	for n: String in hands: hands[n].queue_free()
	for n: String in parts: parts[n].queue_free()
	hands.clear(); parts.clear(); get_tree().create_timer(2.5).timeout.connect(queue_free)
func _fmt(s: int) -> int:   # у добавочных каналов свой формат, его надо повторить
	return (a.mesh.mesh as ArrayMesh).surface_get_format(s) & (((1 << 12) - 1) << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
func _exit_tree() -> void:
	if _job >= 0: WorkerThreadPool.wait_for_task_completion(_job); _job = -1
	if is_instance_valid(a): a.scale = Vector3.ONE; a.visible = true
