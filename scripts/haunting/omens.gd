class_name Omens extends Node
# режиссёр страха: копит напряжение, выбирает явления без повторов и даёт отдышаться. Хозяин решает что и где, каждый показывает у себя
const ALL := {"slam": 1.0, "fall": 1.0, "knock": 0.8, "steps": 1.2, "whisper": 0.7, "figure": 1.2, "mirror": 1.1, "flick": 0.8, "words": 0.9, "radio": 0.5, "giggle": 0.8, "ball": 0.7, "piano": 0.6, "dark": 0.8, "swing": 0.8}
const WORDS := ["ДЕВЯНОСТО ДЕВЯТЬ", "Я ВИЖУ ВАС", "КТО НЕ СПРЯТАЛСЯ", "НЕ ОБОРАЧИВАЙТЕСЬ", "ОН СЧИТАЕТ", "ВАС СТАЛО БОЛЬШЕ", "ИГНАТ, НАЙДИ НАС"]
var d: Haunting
var t := 20.0
var last := {}               # когда явление было в последний раз
var count := {}
func fresh() -> void: t = 16.0; last = {}; count = {}; next_trap = randf_range(110.0, 220.0); had = {}; trap = ""
func tick(dt: float) -> void:
	var S := d.S; var busy := d.mind.st in ["hunt", "alert", "grab"]; S.fear = clampf(S.fear + dt * ((0.30 + 0.35 * d.pub.put.size() / maxf(1.0, d.lore.relics.size())) if not busy else -1.2), 0.0, 100.0)
	if busy: t = maxf(t, 12.0); return
	next_trap -= dt
	if next_trap <= 0.0 and not d.stage() in ["hold", "run", "free"]:   # ловушка на одного человека: сработает от его же движения, поэтому её не угадать
		next_trap = randf_range(120.0, 270.0) / (1.0 + 0.25 * (d.S.life.size() - 1)); var v: int = d.mind.pick(); if v in Net.players: var l := TRAPS.filter(func(q: String) -> bool: return q != had.get(v, "")); had[v] = l.pick_random(); d._trap.rpc_id(v, had[v])
	t -= dt; if t > 0.0 or d.stage() in ["hold", "run", "free"]: return
	t = lerpf(34.0, 13.0, S.fear / 100.0) * randf_range(0.7, 1.3); var id: int = d.mind.pick(); if id == 0: return
	var pool := []; var w := 0.0
	for k: String in ALL: if S.tm - last.get(k, -999.0) > 150.0: var q := _where(k, id); if q: pool.append([k, q, ALL[k]]); w += ALL[k]
	if pool.is_empty(): return
	var r := randf() * w; for q: Array in pool: r -= q[2]; if r <= 0.0: last[q[0]] = S.tm; count[q[0]] = count.get(q[0], 0) + 1; S.fear = minf(100.0, S.fear + 4.0); _fire(q[0], q[1], id); return
func _fire(k: String, q: Array, _id: int) -> void:
	if k == "slam" or k == "swing": var n: String = d.manor().leaves.keys()[q[2]]; d.pub.open[n] = k == "swing"; if k == "slam": d._all(&"_omen", [k, q[0], q[1], q[2]]); d._push(); return
	if k == "swing": d._push(); return
	d._all(&"_omen", [k, q[0], q[1], q[2]])
func _where(k: String, id: int) -> Array:   # подходит ли это явление человеку прямо сейчас: [место, поворот, номер]
	var m := d.manor(); var p := d.pos(id); var pl: Player = d.folk[id]; var f := Basis(Vector3.UP, pl.yaw) * Vector3.FORWARD
	match k:
		"slam", "swing":
			var i := 0
			for n: String in m.leaves:
				var l: float = m.leaves[n].p.distance_to(p); if l > 2.2 and l < 8.0 and not d.locked(n) and d.pub.open[n] == (k == "slam") and not d.folk.keys().any(func(o: int) -> bool: return d.pos(o).distance_to(m.leaves[n].p) < 1.3): return [m.leaves[n].p, 0.0, i]
				i += 1
		"fall": for i in m.info.falls.size(): var q := ManorPlace.v3(m.info.falls[i]); var l := q.distance_to(p); if l < 7.0 and l > 1.8 and absf(q.y - p.y - 1.2) < 1.8: return [q, randf() * TAU, i]
		"steps", "whisper", "giggle", "knock": return [p - f * (6.0 if k == "steps" else 3.0) + Vector3(0, 0.6, 0), pl.yaw, 0]
		"figure":
			for i in 20: var q := m.nav.some(p, 8.0, 15.0, 40); if q != Vector3.INF and absf(q.y - p.y) < 1.0 and d.mind.faced(id, q) > 0.6 and d.mind.clear(q, p) and d.mind.st == "gone": return [q, atan2(-(p - q).x, -(p - q).z), 0]
		"mirror":
			for i in m.mirrors.size(): var g: Vector3 = m.mirrors[i].global_position - p; g.y -= 1.2; if g.length() < 4.5 and f.dot(g.normalized()) > 0.4 and m.mirrors[i].global_basis.z.dot(-g) > 0.3: return [p + Vector3(0, clampf(m.mirrors[i].global_position.y - p.y - 1.05, 0.0, 1.1), 0) + m.mirrors[i].global_basis.z * 0.75 + m.mirrors[i].global_basis.x * 0.5, atan2(g.x, g.z) + PI, i]
		"flick", "dark": return [p, 0.0, 0]
		"words":
			for a in 12:
				var v := Basis(Vector3.UP, pl.yaw + (a - 6) * 0.28) * Vector3.FORWARD; var h := d.play.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.5, 0), p + Vector3(0, 1.5, 0) + v * 7.0, 1))
				if h and absf(h.normal.y) < 0.1 and h.position.distance_to(p) > 2.0:
					var x: Vector3 = Vector3.UP.cross(h.normal); var ok := true
					for s in [-1.1, 1.1]: var c := d.play.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(h.position + h.normal * 0.4 + x * s, h.position - h.normal * 0.3 + x * s, 1)); if c.is_empty() or c.position.distance_to(h.position + x * s) > 0.06: ok = false
					if ok: return [h.position + h.normal * 0.02, atan2(h.normal.x, h.normal.z), randi() % WORDS.size()]
		"radio": if p.distance_to(m.at("radio")) < 12.0 and not "radio" in d.pub.solved: return [m.at("radio") + Vector3(0, 1.0, 0), 0.0, 0]
		"piano": if p.distance_to(m.at("piano")) < 16.0 and absf(p.y) < 1.0: return [m.at("piano") + Vector3(0, 0.9, 0.8), 0.0, randi()]
		"ball":
			for i in 14: var q := m.nav.some(p, 4.5, 8.0, 40); if q != Vector3.INF and absf(q.y - p.y) < 0.3 and d.mind.faced(id, q) > 0.3 and d.mind.clear(q, p): return [q, atan2(-(p - q).x, -(p - q).z), 0]
	return []
const TRAPS := ["behind", "door", "page", "blackout"]
var next_trap := 150.0
var had := {}                # какая ловушка была у человека в прошлый раз
# ---------- у каждого ----------
var trap := ""               # чего ждёт моя ловушка
var _tt := 0.0
var _ty := 0.0
var _slow_yaw := 0.0
var dead_torch := 0.0        # фонарик не горит
func arm(k: String) -> void:
	trap = k; _tt = 90.0; _slow_yaw = d.play.me().yaw if d.play.me() else 0.0
	if k == "blackout": _tt = 0.1
func sprung(k: String) -> void:   # человек сделал то, чего ждала ловушка
	if trap != k: return
	trap = ""; await get_tree().create_timer({"door": 0.28, "page": 0.22}.get(k, 0.0)).timeout; _rush()
func _process(dt: float) -> void:
	dead_torch = maxf(0.0, dead_torch - dt); if trap == "" or not d.here() or d.phase != "play": return
	var m := d.play.me(); if m == null or not d.able(m.id): trap = ""; return
	_tt -= dt; _slow_yaw = lerp_angle(_slow_yaw, m.yaw, 1.0 - exp(-1.6 * minf(dt, 0.04)))
	if trap == "behind" and absf(angle_difference(_slow_yaw, m.yaw)) > 1.5: sprung("behind"); return
	if _tt > 0.0: return
	if trap == "blackout": trap = ""; _blackout(); return
	trap = ""   # не дождалась
func _blackout() -> void:   # фонарик гаснет, тишина, вздох, и он уже перед вами
	dead_torch = 2.1; Snd.play("click", -4.0, 0.7); await get_tree().create_timer(0.9).timeout; if not d.here(): return
	Snd.play("h_breath", 2.0, 0.9); await get_tree().create_timer(1.15).timeout; _rush()
func _rush() -> void:   # бросок в лицо
	var m := d.play.me(); if not d.here() or d.phase != "play" or m == null or m.cam == null or d.watching() or d.mst == "hunt": return
	var s := Stalker.new(); s.figure = true; s.rage = 1.0; s.solo = true; d.manor().add_child(s); s.go("grab"); for i in 14: s._process(0.05)
	s.set_process(false); s._smoke.visible = false; dead_torch = 0.95   # поза готова заранее, чтобы лицо не дрожало мимо кадра
	var l := OmniLight3D.new(); l.light_color = Color("ff8a60"); l.light_energy = 1.3; l.omni_range = 2.4; l.position = Vector3(0.35, 1.55, -0.95); s.add_child(l); var k := OmniLight3D.new(); k.light_color = Color("8fb0ff"); k.light_energy = 0.9; k.omni_range = 2.4; k.position = Vector3(-0.5, 2.7, -0.7); s.add_child(k)
	Snd.play("h_scream", 4.0, 1.06); Snd.play("slam", -2.0, 0.6); d.ui.flash(); var u := 0.0
	while u < 1.0:
		var c := get_viewport().get_camera_3d(); if not is_instance_valid(s) or c == null: return
		var z := lerpf(1.9, 0.36, 1.0 - pow(1.0 - clampf(u / 0.17, 0.0, 1.0), 3.0)); var y := c.global_basis.get_euler().y; var j := 0.03 * (1.0 - u)
		s.global_rotation = Vector3(0, y + PI, 0); var hd: Vector3 = s.skel.global_transform * s.skel.get_bone_global_pose(s.skel.find_bone("head")).origin; s.global_position += c.global_position + c.global_basis * Vector3(randf_range(-j, j), -0.15 + randf_range(-j, j), -z) - hd; s.fade = 1.0 - smoothstep(0.68, 1.0, u); s.mesh.transparency = 1.0 - s.fade; s._aura.set_shader_parameter("power", s.fade); l.light_energy = 1.3 * s.fade; k.light_energy = 0.9 * s.fade; m.pitch = lerpf(m.pitch, 0.0, 0.12); 
		await get_tree().process_frame; u += get_process_delta_time()
	s.queue_free(); Snd.play("h_breath", -4.0, 0.8)
func _spot(p: Vector3, sec: float) -> Node3D: var n := Node3D.new(); n.position = p; d.manor().add_child(n); get_tree().create_timer(sec).timeout.connect(func() -> void: if is_instance_valid(n): n.queue_free()); return n
func show(k: String, p: Vector3, y: float, i: int) -> void:
	var m := d.manor(); var L: Array = m.leaves.keys()
	match k:
		"cry": Snd.at("h_scream", _spot(p + Vector3(0, 2, 0), 3.0), 5.0, randf_range(0.85, 1.0)).max_distance = 60.0; m.flicker(0.9)
		"melt": var n := _spot(p + Vector3(0, 1.2, 0), 4.0); Snd.at("whisper", n, 4.0, 1.2); var g := Gfx.bits(40, 1.6, Vector3(0.25, 0.9, 0.25), Vector3.UP, 0.7, Vector2(0.4, 0.4), Color(0.02, 0.02, 0.04, 0.6), "dot", Vector3(0, 0.3, 0), 60.0); n.add_child(g); Gfx.burst(g)
		"free": var n := _spot(p + Vector3(0, 1.4, 0), 6.0); Snd.play("h_light", 0.0, 0.8); Gfx.flash(n, Color("ffe8b0"), 9.0, 16.0, 2.4); var g := Gfx.sparks(90, 3.0, Vector3(0.4, 1.1, 0.4), Vector3.UP, 1.1, 0.06, Color(2.6, 2.0, 1.0)); n.add_child(g)
		"handle": m.rattle(L[i])
		"wardrobe": var n := _spot(p + Vector3(0, 1, 0), 3.0); Snd.at("creak", n, 5.0, 0.8); Snd.at("slam", n, -2.0, 1.4)
		"slam": m.slam(L[i]); m.leaves[L[i]].open = false
		"fall": _fall(p, y)
		"knock": Snd.at("knock", _spot(p, 4.0), 3.0, 0.8)
		"whisper": Snd.at("whisper", _spot(p, 6.0), 6.0, randf_range(0.8, 1.0))
		"giggle": Snd.at("h_giggle", _spot(p, 6.0), 0.0, randf_range(0.95, 1.1))
		"steps": _steps(p, y)
		"figure": _figure(p, y, false)
		"mirror": _figure(p, y, true)
		"flick": m.flicker(1.8); Snd.play("zap", -16.0, 0.6)
		"dark": _dark()
		"words": _words(p, y, i)
		"radio": Snd.at("h_static", _spot(p, 5.0), 4.0).max_distance = 22.0; get_tree().create_timer(2.2).timeout.connect(func() -> void: if d.here(): Snd.at("v_laugh2", _spot(p, 5.0), 2.0, 0.8))
		"piano": _piano(p, i)
		"ball": _ball(p, y)
func _steps(p: Vector3, y: float) -> void:   # кто-то идёт следом и останавливается
	var n := _spot(p, 8.0); var f := Basis(Vector3.UP, y) * Vector3.FORWARD
	for i in 6:
		if not is_instance_valid(n): return
		n.position = p + f * i * 0.75; Snd.at("wood%d" % (i % 2 + 1), n, 4.0, 0.62); await get_tree().create_timer(0.62 - 0.03 * i).timeout
	if is_instance_valid(n): Snd.at("h_breath", n, 0.0)
func _figure(p: Vector3, y: float, glass: bool) -> void:
	var s := Stalker.new(); s.figure = true; s.fade = 0.0; s.position = p; s.rotation.y = y; d.manor().add_child(s); if glass: s.mesh.layers = Mirror.GHOST; s._smoke.layers = Mirror.GHOST; s._blob.layers = Mirror.GHOST
	else: s._eye.albedo_color = Color.BLACK
	if glass: var gl := OmniLight3D.new(); gl.light_color = Color("a0ffc8"); gl.light_energy = 1.6; gl.omni_range = 1.6; gl.light_cull_mask = Mirror.GHOST; gl.position = Vector3(0, 2.0, -0.7); s.add_child(gl)
	Snd.at("h_appear", s, -9.0 if glass else -5.0, 1.1); var u := 0.0; var long := 3.4 if glass else 2.2
	while u < long:
		await get_tree().process_frame; if not is_instance_valid(s): return
		u += get_process_delta_time(); s.fade = smoothstep(0.0, 0.35, u) * (1.0 - smoothstep(long - 0.4, long, u)); if glass and u > 1.4: s.act = "wave"
	s.queue_free()
func _fall(p: Vector3, y: float) -> void:   # ваза падает и бьётся
	var b := RigidBody3D.new(); b.position = p + Vector3(0, 0.1, 0); b.collision_layer = 0; b.collision_mask = 1; var c := CollisionShape3D.new(); var s := CapsuleShape3D.new(); s.radius = 0.10; s.height = 0.31; c.shape = s; c.position.y = 0.155; b.add_child(c); var v := Kit.kart("c_hvase"); b.add_child(v); d.manor().add_child(b); b.contact_monitor = true; b.max_contacts_reported = 2; b.linear_velocity = Basis(Vector3.UP, y) * Vector3(1.5, 0.6, 0); b.angular_velocity = Vector3(randf_range(-4, 4), 1, randf_range(-4, 4)); Snd.at("knock", b, -8.0, 1.6); var t := 0.0
	while t < 3.0:
		await get_tree().physics_frame; if not is_instance_valid(b): return
		t += get_physics_process_delta_time(); if t > 0.18 and b.get_contact_count() > 0 and b.position.y < p.y - 0.25: break
	var n := _spot(b.global_position - d.manor().global_position, 12.0); b.queue_free(); Snd.at("h_smash", n, 5.0).max_distance = 30.0; var m := StandardMaterial3D.new(); m.albedo_color = Color("e8e4dc"); m.roughness = 0.25
	for i in 9:
		var r := RigidBody3D.new(); r.collision_layer = 0; r.collision_mask = 1; var q := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = Vector3(0.09, 0.02, 0.07) * randf_range(0.6, 1.2); q.shape = x; r.add_child(q); var o := MeshInstance3D.new(); var bm := PrismMesh.new(); bm.size = Vector3(x.size.x, x.size.z, 0.014); o.mesh = bm; o.rotation.x = PI / 2; o.material_override = m; o.layers = 2; r.add_child(o); r.position = Vector3(randf_range(-0.08, 0.08), 0.06, randf_range(-0.08, 0.08)); n.add_child(r); r.linear_velocity = Vector3(randf_range(-1.6, 1.6), randf_range(0.8, 2.0), randf_range(-1.6, 1.6)); r.angular_velocity = Vector3(randf_range(-9, 9), 0, randf_range(-9, 9))
	if d.multiplayer.is_server() and d.phase == "play": d.loud(n.position, 12.0)
func _dark() -> void:   # свечи гаснут по всему дому
	var m := d.manor(); Snd.play("whoosh", -6.0, 0.6); m.out = 7.0
func _words(p: Vector3, y: float, i: int) -> void:   # буквы проступают на стене и тают
	var l := Label3D.new(); l.text = WORDS[i]; l.font = UI.bold(900); l.font_size = 96; l.pixel_size = 0.0026; l.outline_size = 0; l.modulate = Color(0.55, 0.02, 0.03, 0.0); l.shaded = false; l.double_sided = false; l.width = 760; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.position = p; l.rotation = Vector3(0, y, randf_range(-0.05, 0.05)); d.manor().add_child(l); Snd.at("s_chain", l, -14.0, 1.8); var t := l.create_tween(); t.tween_property(l, "modulate:a", 0.92, 1.6); t.tween_interval(9.0); t.tween_property(l, "modulate:a", 0.0, 3.0); t.tween_callback(l.queue_free)
func _piano(p: Vector3, s: int) -> void:   # рояль сам играет три ноты: иногда это подсказка
	var n := _spot(p, 9.0); var l: Array = d.lore.notes.slice(0, 3) if s % 3 == 0 else [s % 8, (s / 8) % 8, (s / 64) % 8]
	for q: int in l:
		if is_instance_valid(n): Snd.at("h_note", n, 6.0, pow(2.0, (Lore.SEMI[q] - 12) / 12.0)).max_distance = 30.0
		await get_tree().create_timer(0.85).timeout
func _ball(p: Vector3, y: float) -> void:   # мяч выкатывается из темноты
	var b := RigidBody3D.new(); b.position = p + Vector3(0, 0.25, 0); b.collision_layer = 0; b.collision_mask = 1; b.angular_damp = 0.8; b.linear_damp = 0.25; var c := CollisionShape3D.new(); var s := SphereShape3D.new(); s.radius = 0.17; c.shape = s; b.add_child(c); var v := Kit.kart("c_hball"); v.position.y = -0.17; b.add_child(v); d.manor().add_child(b); b.linear_velocity = Basis(Vector3.UP, y) * Vector3(0, 0, -2.4); Snd.at("h_giggle", b, -8.0, 1.1); var t := b.create_tween(); t.tween_interval(14.0); t.tween_property(v, "scale", Vector3.ONE * 0.01, 0.6); t.tween_callback(b.queue_free)
	for i in 4: if is_instance_valid(b): Snd.at("soft1", b, 2.0 - i * 3, 1.4); await get_tree().create_timer(0.55).timeout
