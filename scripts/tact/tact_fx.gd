class_name TactFx extends Node
# вид и звук боя: вспышки, трассеры, следы пуль, гильзы, пух, оружие на полу, Сердце
var g: Tact
var _holes: Array[Node3D] = []
var _items := {}
var _heart: Node3D
var _beat := 0.0
var _root: Node3D
var _mats := {}
var _casings: Array[Node3D] = []
var _mus := ""
func root() -> Node3D:
	if not is_instance_valid(_root): _root = Node3D.new(); _root.name = "Fx"; g.play.add_child(_root)
	return _root
func clear() -> void: if is_instance_valid(_root): _root.queue_free(); _root = null
func spot(p: Vector3, sec: float) -> Node3D: var n := Node3D.new(); root().add_child(n); n.position = p; n.create_tween().tween_callback(n.queue_free).set_delay(sec); return n
func round_() -> void:
	for h in _holes: if is_instance_valid(h): h.queue_free()
	for h in _casings: if is_instance_valid(h): h.queue_free()
	for k: int in _items: if is_instance_valid(_items[k]): _items[k].queue_free()
	_holes = []; _casings = []; _items = {}; if is_instance_valid(_heart): _heart.queue_free(); _heart = null
func tune(n: String, db := -16.0, fade := 1.2) -> void: if n != _mus: _mus = n; Snd.music(n, db, fade)
func phase_(ph: String) -> void:
	match ph:
		"wait": tune("m_trange", -15.0)
		"buy":
			tune("m_tbuy" + ("2" if int(g.pub.round) % 2 == 0 else ""), -15.0); Snd.play("t_bell", -9.0)
			if int(g.pub.round) == 1: say("t_start")
			elif g.pub.get("swap", false): say("t_swap")
			elif g.pub.score.max() == g.goal() - 1: say("t_match")
		"live": Snd.play("t_go", -7.0); tune(["m_tash", "m_tplague", "m_tcitadel", "m_tfactory", "m_tcarnival"][maxi(0, TactPlace.MAPS.find(g.pub.map))], -23.0, 2.5)
		"end": var w: bool = int(g.pub.res.win) == g.side(Net.me()); tune("m_twin" if w else "m_tlose", -11.0, 0.3); say("t_g%d" % (randi() % 2) if int(g.pub.res.win) == 0 else "t_o%d" % (randi() % 2))
		"over": tune("m_result", -10.0); say("t_over")
func say(n: String) -> void: if n in Snd.lines: g.play.speak(n, "talk", 1.0 if Snd.lines[n].kind == "evil" else 0.0)
func draw_(p: Player, k: String) -> void: Snd.at("t_draw", p, -16.0, randf_range(0.9, 1.05)); if k == "": pass
func reload_(p: Player, k: String, sec: float) -> void:   # звуки перезарядки по ходу движения
	var w: Dictionary = Guns.ALL[k]; var db := -7.0 if p.mine else -9.0; var pit: float = {"pistol": 1.15, "smg": 1.08, "sniper": .92, "heavy": .8}.get(w.cat, 1.0)
	if w.get("shells", false): _later(sec * 0.6, p, "t_shell", db, randf_range(0.95, 1.08)); return
	_later(sec * 0.17, p, "t_magout", db, pit); _later(sec * 0.55, p, "t_magin", db, pit); _later(sec * 0.72, p, "t_bolt", db, pit)
func _later(s: float, p: Player, n: String, db: float, pit: float) -> void:
	var r := g.rig(p.id); p.create_tween().tween_callback(func() -> void: if g.here() and r and g.rig(p.id) == r and r.move == "reload": Snd.at(n, p, db, pit)).set_delay(s)
func anim(id: int, m: String, sec: float) -> void:
	var p := g.body(id); if p == null: return
	match m:
		"reload": if id != Net.me(): reload_(p, g.rig(id).arm, sec)
		"knife", "stab": if id != Net.me(): Snd.at("t_knife", p, -6.0)
		"plant": Snd.at("t_wind", p, 0.0)
		"defuse": Snd.at("t_keys", p, 0.0)
static func loud(k: String) -> float: return {"pistol": 3.0, "smg": 2.0, "rifle": 6.0, "shotgun": 7.0, "sniper": 9.0, "heavy": 6.0}.get(Guns.ALL[k].cat, 2.0) - (8.0 if k == "hush" else 0.0)
func shot(id: int, k: String, from: Vector3, dirs: Array) -> void:
	var p := g.body(id); var r := g.rig(id); if p == null: return
	var mine := id == Net.me(); var m := from; if r: if not mine: r.act("shot", minf(0.3, maxf(0.12, float(Guns.ALL[k].gap)))); m = r.muzzle(); if m == Vector3.ZERO: m = from + dirs[0] * 0.4
	var a := Snd.at("g_" + k, p, loud(k) - (3.0 if mine else 0.0), randf_range(0.96, 1.04)); a.max_distance = 140.0 if k != "hush" else 30.0; a.unit_size = 11.0
	var c: String = Guns.ALL[k].cat; var z: float = {"pistol": .16, "smg": .16, "rifle": .24, "shotgun": .34, "sniper": .36, "heavy": .28}.get(c, .2); var s := spot(m, 0.9); var fwd: Vector3 = dirs[0]
	if mine and g.me_.zoom > 0 and int(Guns.ALL[k].get("scope", 0)) > 0: z = 0.0   # в оптику вспышку не видно
	if z > 0.0:
		var q := MeshInstance3D.new(); q.mesh = _flash_mesh(); q.material_override = _flash_mat(); q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; s.add_child(q); q.basis = _to(fwd) * Basis(Vector3.BACK, randf() * TAU) * Basis.from_scale(Vector3.ONE * z * randf_range(0.8, 1.2) * (0.55 if mine else 1.0)); get_tree().create_timer(0.045).timeout.connect(func() -> void: if is_instance_valid(q): q.queue_free())
		if Engine.get_process_frames() % 2 == 0 or c in ["sniper", "shotgun", "pistol"]: s.add_child(Gfx.burst(Gfx.bits(4, 0.7, Vector3.ONE * 0.02, fwd, 1.3, Vector2.ONE * (0.16 if mine else 0.24), Color(0.72, 0.70, 0.68, 0.22), "smoke", Vector3(0, 0.5, 0), 14.0)))
		Gfx.flash(s, Color("ffbf70"), 2.6, 4.5, 0.07, 0.0); for n in s.get_children(): if n is Light3D and mine: n.light_cull_mask &= ~2
	_casing(k, p, r, mine)
	var sp := g.play.get_world_3d().direct_space_state; var eye := g.play.get_viewport().get_camera_3d().global_position
	for i in dirs.size():
		var d: Vector3 = dirs[i]; var res := Guns.ray(sp, k, from, d); var end: Vector3 = res[0][-1][1]; var stop := _first(id, res[0]); if stop: end = stop[1]
		if i < 4: _tracer(m, end, c, mine)
		for q: Array in res[1]: if from.distance_to(q[0]) <= from.distance_to(end) + 0.02: _mark(q[0], q[1], q[2], q[3], i)
		if not mine and i == 0: var near := Geometry3D.get_closest_point_to_segment(eye, from, end); if near.distance_to(eye) < 1.6 and near.distance_to(from) > 3.0: var w := spot(near, 0.5); Snd.at("t_whiz%d" % (randi() % 3), w, -3.0, randf_range(0.9, 1.15))
		if g.phase == "wait" and mine: g.map().struck(res[0], k)
func _first(id: int, segs: Array) -> Array:   # где пуля встретила зверя: чтобы полоса не шла сквозь него
	for s: Array in segs:
		var b := []; for o: int in g.pub.get("alive", []): if o != id and g.body(o) and g.foes(id, o): var z := Guns.zone(s[0], s[1], g.body(o).position, g.body(o).body.rotation.y, g.body(o).low_walk); if z and (b.is_empty() or z[2] < b[2]): b = z
		if b: return b
	return []
static func _to(d: Vector3) -> Basis: return Basis.looking_at(d.normalized(), Vector3.UP if absf(d.normalized().y) < 0.98 else Vector3.RIGHT)
static var _fm: ArrayMesh
static func _flash_mesh() -> ArrayMesh:   # три крестом сложенных языка и звезда спереди
	if _fm: return _fm
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3: var x := Vector3(cos(i * PI / 3), sin(i * PI / 3), 0) * 0.42; for v: Array in [[-x, 0, 0], [x, 1, 0], [x + Vector3(0, 0, -1.7), 1, 1], [-x, 0, 0], [x + Vector3(0, 0, -1.7), 1, 1], [-x + Vector3(0, 0, -1.7), 0, 1]]: st.set_uv(Vector2(v[1], v[2] * 0.98 + 0.01)); st.add_vertex(v[0])
	for v: Array in [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]: st.set_uv(Vector2(v[0] * 0.5 + 0.5, -(v[1] * 0.5 + 0.5) - 0.001)); st.add_vertex(Vector3(v[0], v[1], -0.10) * Vector3(0.8, 0.8, 1))
	_fm = st.commit(); return _fm
func _flash_mat() -> ShaderMaterial:
	if not "flash" in _mats: _mats.flash = Gfx.mat("t_flash")
	return _mats.flash
func _tracer(a: Vector3, b: Vector3, c: String, mine: bool) -> void:
	var l := a.distance_to(b); if l < 1.5: return
	var m := MeshInstance3D.new(); if not "tr" in _mats: var q := BoxMesh.new(); q.size = Vector3(0.012, 0.012, 1.0); _mats.trm = q; var t := StandardMaterial3D.new(); t.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; t.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; t.albedo_color = Color(2.2, 1.6, 0.8); t.disable_fog = true; _mats.tr = t
	m.mesh = _mats.trm; m.material_override = _mats.tr; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root().add_child(m); var d := (b - a) / l; var ln := minf(l * 0.5, 3.2 if c == "sniper" else 1.6); var v := 130.0; m.basis = _to(d) * Basis.from_scale(Vector3(1, 1, ln)); var t0 := (0.9 if mine else 0.1) + ln * 0.5; m.position = a + d * t0
	var w := m.create_tween(); w.tween_property(m, "position", b - d * ln * 0.5, maxf(0.02, (l - t0) / v)); w.tween_callback(m.queue_free)
func _casing(k: String, p: Player, r: GunRig, mine: bool) -> void:
	if r == null or k == "baron" or (p.position.distance_to(g.play.get_viewport().get_camera_3d().global_position) > 12.0): return
	var gn: Node3D = (r.eyes as GunHands).main if mine and is_instance_valid(r.eyes) and r.fp else r.main; if not is_instance_valid(gn): return
	var b := RigidBody3D.new(); b.collision_layer = 0; b.collision_mask = 1; b.mass = 0.02; b.gravity_scale = 0.9; var m := MeshInstance3D.new(); var big: bool = Guns.ALL[k].cat == "shotgun"; var kk := "cs1" if big else "cs0"
	if not kk in _mats: var q := CylinderMesh.new(); q.top_radius = .0045 if not big else .009; q.bottom_radius = .0055 if not big else .009; q.height = .024 if not big else .034; q.radial_segments = 8; q.rings = 0; _mats[kk] = q; var t := StandardMaterial3D.new(); t.albedo_color = Color("d8a040") if not big else Color("b03028"); t.metallic = 0.9 if not big else 0.0; t.roughness = 0.3; _mats[kk + "m"] = t
	m.mesh = _mats[kk]; m.material_override = _mats[kk + "m"]; b.add_child(m); var c := CollisionShape3D.new(); if not "css" in _mats: var s := SphereShape3D.new(); s.radius = 0.010; _mats.css = s
	c.shape = _mats.css; b.add_child(c); root().add_child(b); b.global_position = gn.global_transform * Guns.v3(Guns.pts(k).eject); var bs := gn.global_basis.orthonormalized(); b.linear_velocity = p.velocity + bs * Vector3(randf_range(1.1, 1.8), randf_range(1.0, 1.6), randf_range(0.1, 0.6)); b.angular_velocity = Vector3(randf_range(-20, 20), randf_range(-20, 20), randf_range(-20, 20)); b.rotation = Vector3(randf() * 6, randf() * 6, 0)
	_casings.append(b); if _casings.size() > 40: var o: Node3D = _casings.pop_front(); if is_instance_valid(o): o.queue_free()
	b.create_tween().tween_callback(func() -> void: Snd.at("t_case", b, -20.0, randf_range(0.85, 1.25)); b.freeze = false).set_delay(randf_range(0.42, 0.6))
const DUST := {"s": Color(0.82, 0.74, 0.62, 0.42), "w": Color(0.60, 0.42, 0.26, 0.40), "m": Color(0.5, 0.5, 0.55, 0.22), "d": Color(0.80, 0.66, 0.44, 0.5), "c": Color(0.8, 0.7, 0.6, 0.3), "r": Color(0.5, 0.5, 0.55, 0.2)}
func _mark(p: Vector3, n: Vector3, mt: String, out: bool, i: int) -> void:   # дырка, пыль, искры
	if not "hole" in _mats: var q := QuadMesh.new(); q.size = Vector2.ONE; _mats.hq = q; _mats.hole = Gfx.mat("t_hole")
	var h := MeshInstance3D.new(); h.mesh = _mats.hq; h.material_override = _mats.hole; h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root().add_child(h); h.basis = Basis.looking_at(-n, Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT) * Basis(Vector3.BACK, randf() * TAU) * Basis.from_scale(Vector3.ONE * randf_range(0.055, 0.08)); h.position = p + n * 0.004; h.set_instance_shader_parameter("kind", {"w": 1.0, "m": 2.0, "r": 2.0, "c": 3.0}.get(mt, 0.0)); h.set_instance_shader_parameter("seed", randf()); _holes.append(h); h.visibility_range_end = 28.0
	if _holes.size() > 160: var o: Node3D = _holes.pop_front(); if is_instance_valid(o): o.queue_free()
	if i > 3: return
	var s := spot(p + n * 0.02, 1.3); s.add_child(Gfx.burst(Gfx.bits(4 if i else 7, 0.9, Vector3.ONE * 0.02, n, 1.0, Vector2.ONE * 0.26, DUST.get(mt, DUST.s), "smoke", Vector3(0, 0.1, 0), 30.0))); s.add_child(Gfx.burst(Gfx.bits(6, 0.5, Vector3.ONE * 0.01, n, 3.2, Vector2.ONE * 0.022, Color(DUST[mt], 1.0), "dot", Vector3(0, -9, 0), 55.0)))
	if mt in ["m", "r", "s"]: s.add_child(Gfx.burst(Gfx.bits(8 if mt != "s" else 4, 0.28, Vector3.ONE * 0.01, n, 5.0, Vector2(0.012, 0.13), Color(3.0, 2.0, 0.9), "streak", Vector3(0, -9, 0), 70.0)))
	if i == 0 and not out: Snd.at("t_in_" + {"w": "w", "m": "m", "r": "m", "d": "d", "c": "d"}.get(mt, "s"), s, -7.0, randf_range(0.88, 1.14))
func hit(a: int, b: int, dm: int, z: String, at: Vector3, dir: Vector3, k: String) -> void:
	var v := g.body(b); var r := g.rig(b); if v == null or r == null: return
	var o := at; if k != "fire" and k != "heart" and not (b == Net.me() and r.fp): o = r.wound(v.body, at, dir, k == "knife")
	if k != "fire": var s := spot(o, 1.6); s.add_child(Gfx.burst(Gfx.bits(14 if z == "h" else 9, 1.3, Vector3.ONE * 0.04, (-dir + Vector3(0, 0.6, 0)).normalized(), 1.6, Vector2.ONE * 0.05, Color(1.0, 0.98, 0.94, 0.95), "dot", Vector3(0, -1.6, 0), 65.0))); s.add_child(Gfx.burst(Gfx.bits(4, 0.7, Vector3.ONE * 0.04, dir, 0.9, Vector2.ONE * 0.24, Color(1.0, 0.97, 0.92, 0.35), "smoke", Vector3.ZERO, 40.0)))
	var arm: bool = g.hp.get(b, [0, 0, false])[1] > 0; var snd := "t_burnt" if k == "fire" else "t_cut" if k == "knife" else "t_ding" if z == "h" and g.hp.get(b, [0, 0, false])[2] else "t_head" if z == "h" else "t_plate" if arm and z == "b" else "t_body"; Snd.at(snd, v, 1.0, randf_range(0.94, 1.07))
	if a == Net.me() and b != a: Snd.play("t_mark" if z != "h" else "t_markh", -13.0, 1.0)
	if b == Net.me(): g.me_.got_hit(dm, at - dir * 3.0)
func died(id: int, by: int, _k: String, _z: String) -> void:
	var p := g.body(id); Snd.at("scream", p, -9.0, randf_range(1.4, 1.75)); Snd.at("t_fall", p, -2.0); var s := spot(p.position + Vector3(0, .45, 0), 3.0); s.add_child(Gfx.burst(Gfx.bits(34, 2.2, Vector3.ONE * 0.16, Vector3.UP, 1.6, Vector2.ONE * 0.06, Color(1.0, 0.98, 0.94, 0.95), "dot", Vector3(0, -1.0, 0), 80.0)))
	s.add_child(Gfx.burst(Gfx.bits(3, 2.4, Vector3.ONE * 0.1, Vector3.UP, 0.9, Vector2.ONE * 0.5, Color(0.55, 1.6, 0.9, 0.35), "smoke", Vector3(0, 0.5, 0), 20.0)))   # душа уходит вверх
	if by == Net.me() and id != by: Snd.play("t_kill", -9.0)
func item(n: int, q: Dictionary, from: Vector3, v := Vector3.ZERO) -> void:
	if n in _items and is_instance_valid(_items[n]): return
	var o := Node3D.new(); root().add_child(o); var m: Node3D = Guns.model(q.k) if q.k != "kit" else (Kit.kart("c_g_kit") if Guns.has("kit") else Guns.model("frag")); o.add_child(m); m.rotation = Vector3(0, 0, PI / 2); m.position.y = 0.025; o.position = from; var yaw := randf() * TAU; var to: Vector3 = q.p; var tr := g.nades.trail(from, v); tr.append(to); var t := maxf(0.15, tr.size() / 40.0)
	var w := o.create_tween().set_parallel(); w.tween_method(func(u: float) -> void: var i := mini(int(u), tr.size() - 2); o.position = tr[i].lerp(tr[i + 1], clampf(u - i, 0.0, 1.0)), 0.0, tr.size() - 1.0, t); w.tween_property(o, "rotation:y", yaw + 5.0 * t / 0.5, t).from(yaw); w.chain().tween_callback(func() -> void: Snd.at("t_drop", o, -8.0, randf_range(0.9, 1.1))); _items[n] = o
func noitem(n: int, id: int) -> void:
	if n in _items: if is_instance_valid(_items[n]): _items[n].queue_free()
	_items.erase(n); if g.body(id): Snd.at("t_pick", g.body(id), -8.0)
func event(e: String, id: int, at: Vector3) -> void:
	match e:
		"heart_up": _put_heart(Vector3.INF); if g.body(id): Snd.at("t_pick", g.body(id), -6.0, 0.8)
		"heart_down": _put_heart(at); Snd.at("t_drop", _heart, -2.0, 0.6)
		"planted": _put_heart(at); _beat = 0.0; Snd.play("t_alarm", -7.0); say("t_plant"); tune("m_tfuse", -15.0, 0.8)
		"calm": Snd.at("t_calm", _heart if is_instance_valid(_heart) else root(), 3.0); say("t_calm")
		"blast": _boom_heart(at)
func _put_heart(at: Vector3) -> void:
	if is_instance_valid(_heart): _heart.queue_free()
	_heart = null; if at == Vector3.INF: return
	_heart = Guns.model("heart"); root().add_child(_heart); _heart.position = at + Vector3(0, .10, 0)
func _boom_heart(at: Vector3) -> void:
	_put_heart(Vector3.INF); var s := spot(at, 4.0); var a := Snd.at("t_blast", s, 12.0); a.max_distance = 200.0; a.unit_size = 30.0; Gfx.flash(s, Color("ff4a30"), 14.0, 22.0, 1.2, 1.0); Gfx.ring(s, 13.0, Color(2.6, 0.7, 0.4), 0.9, 0.3); Gfx.ring(s, 8.0, Color(2.6, 1.4, 0.5), 0.6, 0.5)
	s.add_child(Gfx.burst(Gfx.bits(70, 1.0, Vector3.ONE * 0.5, Vector3.UP, 11.0, Vector2.ONE * 2.6, Color(3.0, 1.1, 0.4), "flame", Vector3.ZERO, 85.0))); s.add_child(Gfx.burst(Gfx.bits(60, 3.2, Vector3.ONE * 1.2, Vector3.UP, 7.0, Vector2.ONE * 3.6, Color(0.25, 0.16, 0.16, 0.7), "smoke", Vector3(0, 1.0, 0), 80.0))); s.add_child(Gfx.burst(Gfx.bits(80, 1.6, Vector3.ONE * 0.4, Vector3.UP, 16.0, Vector2(0.05, 0.6), Color(4.0, 2.0, 0.7), "streak", Vector3(0, -9, 0), 90.0)))
	var w := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 1.0; sm.height = 2.0; w.mesh = sm; var wm := Gfx.mat("blast", {"noise": Gfx.noise()}); w.material_override = wm; w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; s.add_child(w); var sec: float = Tact.WAVE[0] / Tact.WAVE[1]
	var tw := w.create_tween(); tw.tween_method(func(v: float) -> void: w.scale = Vector3.ONE * maxf(0.1, v * Tact.WAVE[0]); wm.set_shader_parameter("t", v), 0.0, 1.0, sec); tw.tween_callback(w.queue_free)
	for i in 20:   # вал пыли бежит вместе с волной
		var a_ := TAU * i / 20.0; var o := Vector3(cos(a_), 0, sin(a_)); var c := Node3D.new(); s.add_child(c); var b := Gfx.bits(16, 0.9, Vector3(0.6, 0.2, 0.6), Vector3.UP, 1.6, Vector2.ONE * 2.2, Color(0.62, 0.48, 0.40, 0.55), "smoke", Vector3.ZERO, 60.0); b.position.y = 0.4; c.add_child(b)
		var ct := c.create_tween(); ct.tween_property(c, "position", o * Tact.WAVE[0] * 0.85, sec); ct.tween_callback(func() -> void: b.emitting = false)
	var m := g.play.me(); if m == null: return
	g.me_.shake = clampf(1.8 - m.position.distance_to(at) / 30.0, 0.3, 1.5); var l := m.position.distance_to(at); if l > Tact.WAVE[0] or not g.alive(Net.me()): return
	await get_tree().create_timer(l / Tact.WAVE[1]).timeout   # дошло до меня: толкает и сбивает с ног
	if g.here() and is_instance_valid(m): var v := m.position - at; v.y = 0.0; m.gust = v.normalized() * 13.0 * (1.0 - l / Tact.WAVE[0]); m.velocity.y = 5.0 * (1.0 - l / Tact.WAVE[0]); g.me_.shake = 1.5
func _process(d: float) -> void:
	if not g.here(): return
	if g.planted() and is_instance_valid(_heart) and g.phase in ["live", "end"]:   # чем меньше осталось, тем чаще бьётся
		_beat -= d; var u := clampf(float(g.pub.bomb.t) / Tact.FUSE, 0.0, 1.0); if _beat <= 0.0 and g.phase == "live": _beat = lerpf(0.16, 1.05, u); Snd.at("t_beat", _heart, 5.0, lerpf(1.35, 1.0, u)); Gfx.flash(_heart, Color("ff3040"), 2.4, 3.2, 0.25, 0.15)
		_heart.scale = Vector3.ONE * (1.0 + 0.22 * exp(-(lerpf(0.16, 1.05, u) - _beat) * 9.0))
