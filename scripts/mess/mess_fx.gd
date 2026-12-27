class_name MessFx
# что видно и слышно в «Куче мале»: верёвки, ведущий, события
static func at(g: Mess, n: String, p: Vector3, db := 0.0, pitch := 1.0) -> void: var o := Node3D.new(); g.map().add_child(o); o.position = p; Snd.at(n, o, db, pitch); var t := o.create_tween(); t.tween_interval(6.0); t.tween_callback(o.queue_free)
static func puff(g: Mess, p: Vector3, n: int, c: Color, z := 0.5, sp := 2.0, kind := "smoke") -> void: var b := Gfx.burst(Gfx.bits(n, 0.9 if kind == "smoke" else 0.7, Vector3.ONE * 0.2, Vector3.UP, sp, Vector2.ONE * z, c, kind, Vector3(0, 0.4, 0) if kind == "smoke" else Vector3(0, -9, 0), 80.0)); b.position = p; g.map().add_child(b); var t := b.create_tween(); t.tween_interval(3.0); t.tween_callback(b.queue_free)
static func event(g: Mess, e: String, id: int, p: Vector3) -> void:
	var me := id == Net.me(); var r := randf_range(0.93, 1.08)
	if e.begins_with("snap_"):
		var k := e.substr(5); var wood := k in ["plank", "short", "crate"]; at(g, "o_crack" if wood else "o_metal", p, 0.0, r); puff(g, p, 22, Color(0.62, 0.42, 0.24) if wood else Color(0.6, 0.62, 0.68), 0.08, 5.0, "dot"); puff(g, p, 8, Color(0.6, 0.55, 0.5, 0.5), 0.8); if randf() < 0.3: g.say("o_break"); return
	if e.begins_with("thud_"): var k := e.substr(5); at(g, "o_knockw" if k in ["plank", "short", "crate", "barrel", "ladder"] else "o_metal", p, -9.0, r); puff(g, p, 4, Color(0.7, 0.62, 0.5, 0.4), 0.6); return
	match e:
		"start": g.ui.head("НАВЕРХ!", "позвоните в колокол на вершине", UI.GOLD); Snd.play("o_flag", -4.0)
		"vend": at(g, "o_vend", p, -4.0, r); puff(g, p, 8, Color(0.9, 0.85, 0.75, 0.5), 0.6)
		"glue", "suck": at(g, "o_glue" if e == "glue" else "o_suck", p, -1.0, r); puff(g, p, 12, Color(1.4, 0.45, 0.9), 0.07, 2.4, "dot")
		"pop", "peel": at(g, "o_pop", p, -1.0, r); puff(g, p, 12, Color(1.4, 0.45, 0.9), 0.07, 3.0, "dot"); if e == "peel": near(g, p, "Присоска не выдержала: больше 260 кило")
		"creak": at(g, "o_creak", p, -2.0, r); near(g, p, "Трещит! Слишком тяжело")
		"blast": at(g, "d_blast", p, 2.0, r); puff(g, p, 26, Color(3.0, 1.4, 0.5), 1.4, 5.0, "flame"); puff(g, p, 18, Color(0.3, 0.28, 0.28, 0.6), 2.2, 4.0); shake(g, p, 9.0, 0.9); var q := g.play.me(); if q and q.position.distance_to(p) < 4.0: g.me_.fling((q.position - p).normalized() * 7.0 + Vector3.UP * 6.0, 0)
		"puff": puff(g, p, 14, Color(0.6, 0.6, 0.62, 0.5), 0.8)
		"toss": at(g, "d_toss", p, -4.0, r)
		"cannon": at(g, "o_cannon", p, 2.0, r); puff(g, p, 20, Color(0.8, 0.78, 0.75, 0.6), 1.3, 5.0); shake(g, p, 7.0, 0.5)
		"rope": at(g, "o_rope", p, -4.0, r)
		"camp": at(g, "o_flag", p, 0.0); g.ui.head("ПРИВАЛ", "%s дошёл первым. Кто упадёт, начнёт отсюда" % g.who(id) if not me else "Вы дошли первым. Упадёте, начнёте отсюда", Color("ffd9a0")); puff(g, p + Vector3(0, 1.6, 0), 30, Color(2.0, 1.5, 0.6), 0.12, 5.0, "star"); if randf() < 0.45: g.say(["o_camp", "o_camp2"].pick_random())
		"duck": at(g, "o_duck", p, 2.0); g.ui.say("%s: золотая уточка, %d из %d" % ["Найдена" if me else g.who(id), g.pub.get("ducks", []).size() + 1, g.map().ducks.size()], UI.GOLD, 3.0); puff(g, p, 24, Color(2.2, 1.7, 0.5), 0.12, 4.0, "star"); g.say("o_duck_v")
		"fell": at(g, "o_thud", p, -2.0, r); if randf() < 0.35: g.say(["o_fall", "o_fall2", "o_fall3"].pick_random())
		"sea": if randf() < 0.4: g.say(["o_sea", "o_fall2"].pick_random())
		"lift": at(g, "o_motor", p, -4.0); g.ui.say("Подъёмник ожил", UI.GOLD, 2.0)
		"gift": g.ui.head("ПОДАРКИ!", "Хохотун скидывает детали с неба", Color("ffb0e0")); g.say("o_gift"); Snd.play("d_shells", -8.0)
		"drop": g.ui.head("БЕРЕГИТЕСЬ!", "сверху что-то катится", MessUI.RED); g.say("o_drop"); shake(g, p, 30.0, 0.3)
		"quake": g.ui.head("ГОРА ДРОЖИТ!", "", MessUI.RED); g.say("o_quake"); Snd.play("d_quake", -2.0); shake(g, p, 60.0, 1.4)
		"gust": g.ui.head("ШКВАЛ!", "%s: присесть, или держитесь верёвкой" % Settings.key("duck"), Color("bfe4ff")); g.say("o_gust"); _gale(g, p)
		"bell": at(g, "o_bell", p, 4.0); g.map().bell.create_tween().tween_method(func(t: float) -> void: g.map().bell.rotation.z = sin(t * 9.0) * 0.5 * exp(-t * 0.5), 0.0, 8.0, 8.0); puff(g, p, 60, Color(2.4, 1.8, 0.6), 0.16, 9.0, "star"); shake(g, p, 14.0, 0.4)
static func _gale(g: Mess, p: Vector3) -> void:
	await g.get_tree().create_timer(2.4).timeout; if not g.here(): return
	var a := atan2(p.z, p.x) + PI / 2; var v := Vector3(cos(a), 0, sin(a)) * 3.1; Snd.play("o_wind", -3.0); var b := Gfx.bits(120, 1.1, Vector3(9, 3, 9), v.normalized(), 15.0, Vector2(0.05, 1.8), Color(0.95, 1.0, 1.1, 0.6), "streak", Vector3.ZERO, 3.0); b.position = p + Vector3(0, 1.5, 0); g.map().add_child(b); g.ui.gale = v; await g.get_tree().create_timer(3.4).timeout
	g.ui.gale = Vector3.ZERO; if is_instance_valid(b): b.emitting = false; var t := b.create_tween(); t.tween_interval(2.0); t.tween_callback(b.queue_free)
static func near(g: Mess, p: Vector3, t: String) -> void: var q := g.play.me(); if q and q.position.distance_to(p) < 9.0: g.ui.say(t, MessUI.RED, 1.4)
static func shake(g: Mess, p: Vector3, r: float, k: float) -> void: var q := g.play.me(); if q and q.position.distance_to(p) < r: q.shake(k * (1.0 - q.position.distance_to(p) / r))
static func ropes(g: Mess, d: float) -> void:   # провисшая верёвка: девять звеньев
	for r: int in g.ropes:
		var o: Dictionary = g.ropes[r]; if not r in g.ropev or not is_instance_valid(g.ropev[r]): var h := Node3D.new(); g.map().add_child(h); g.ropev[r] = h; _links(h)
		var a := g.end_at(o.a); var b := g.end_at(o.b); var h: Node3D = g.ropev[r]; var l := a.distance_to(b); var sag := sqrt(maxf(0.0, float(o.len) * float(o.len) - l * l)) * 0.42; var w := sin(g.clock * 2.0 + r) * 0.03; var last := a
		for i in 9: var t := (i + 1) / 9.0; var p := a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t) * 0.6, 0) + Vector3(w, 0, w) * sin(t * PI); var n: Node3D = h.get_child(i); var y := p - last; var ln := maxf(0.01, y.length()); y /= ln; var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.UP).normalized(); n.global_transform = Transform3D(Basis(x, y * ln * 1.03, x.cross(y)), (p + last) / 2.0); last = p
		(h.get_child(9) as Node3D).global_position = b
static func _links(h: Node3D) -> void:
	for i in 9: var o := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 0.026; c.bottom_radius = 0.026; c.height = 1.0; c.radial_segments = 7; c.rings = 1; o.mesh = c; o.material_override = Kit.kart_mat("coir"); o.layers = 2; h.add_child(o)
	var k := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = 0.07; s.height = 0.14; k.mesh = s; k.material_override = Kit.kart_mat("coir"); k.layers = 2; h.add_child(k)
static func clown(g: Mess, d: float) -> void:   # ведущий парит у следующего привала и смотрит на самого ближнего
	var c := g.host_clown; if not is_instance_valid(c): return
	var i := int(g.pub.get("best", 0)); var x := g.camp_at(i); var to := x.origin + x.basis * Vector3(2.2, 2.5 + sin(g.clock * 0.9) * 0.2, 0.4) if g.phase != "over" else g.map().bell_at() + Vector3(3.2, -1.4 + sin(g.clock) * 0.2, 0); c.position = c.position.lerp(to, 1.0 - exp(-1.2 * d)); var q := g.play.me(); if q: var v := q.position - c.position; c.rotation.y = lerp_angle(c.rotation.y, atan2(v.x, v.z), 1.0 - exp(-3.0 * d))
	if g.play._line: c.voice(g.play._line[0], g.play._line[1])
	for k in g.map().flags.size(): var f := g.map().flags[k]; var up := k <= int(g.pub.get("camp", {}).get(Net.me(), -1)); if up: f.visible = true; f.position.y = lerpf(f.position.y, 0.0, 1.0 - exp(-3.0 * d)); f.rotation.y = sin(g.clock * 1.4 + k) * 0.25
	for k in g.map().ducks.size(): var o := g.map().ducks[k]; o.visible = not k in g.pub.get("ducks", []); o.rotation.y += d * 1.2
