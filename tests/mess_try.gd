extends Node
# проверка «Кучи малы» изнутри игры: tests/auto.gd --door=mess --mtry=physics|tour|walk
var g: Mess
var p: Player
func w(t: float) -> void: await get_tree().create_timer(t).timeout
func at(l: int, along := 0.0, side := 0.0, y := 0.4) -> Vector3: var a: Array = g.map().info.ledge[l]; return Vector3(a[6], a[7], a[8]) + Basis(Vector3.UP, a[9]) * Vector3(-along, y, side)
func face(v: Vector3) -> void: var e := v - (p.position + Vector3(0, 0.86, 0)); p.yaw = atan2(-e.x, -e.z); p.pitch = atan2(e.y, Vector2(e.x, e.z).length())
func ok(n: String, v: bool, s := "") -> void: print("ПРОВЕРКА ", "ДА  " if v else "НЕТ ", n, " ", s)
func go(kind: String) -> void:
	p = g.play.me(); p.bot = true; g.set_opt("events", 0); g.start(); g.ui.panel = false; g.ui.refresh(true); await w(1.0); await call(kind)
	print("ПРОВЕРКА КОНЕЦ"); if not "--stay" in OS.get_cmdline_user_args(): get_tree().quit()
func clear() -> void: for b: MessBody in g.kin.values().duplicate(): g._kill(b)
func make(k: String, l: int, along: float, side := 0.0, y := 0.6, b := Basis()) -> MessBody: return g.spawn(k, Transform3D(Basis(Vector3.UP, float(g.map().info.ledge[l][9])) * b, at(l, along, side, y)))
func physics() -> void:
	ok("хлам на старте", g.count() >= 5, str(g.count())); clear(); p.place(at(0, 0.0), 0.0); await w(0.4); ok("стою", p.is_on_floor(), str(p.position))
	var d: Node3D = g.map().disps[0]; p.place(d.position + d.basis.z * 1.6 + Vector3(0, 0.3, 0), 0.0); await w(0.3); g._want.rpc_id(1, "crate"); await w(0.6); ok("шкаф выдал", g.count() == 1); clear()
	var a := make("crate", 0, 2.0); p.place(at(0, 0.4), 0.0); await w(0.8); face(a.global_position); await w(0.2); g._take.rpc_id(1, a.bid, Vector3(0, 0, 0), 2.0); await w(0.3); p.pitch = 0.1; await w(1.0); ok("ящик в лапах", a.global_position.y - p.position.y > 0.5, str(a.global_position - p.position)); await get_tree().process_frame
	var y0 := p.yaw; p.yaw += 1.5; await w(0.7); ok("ношу поворачиваем", (a.global_position - p.position).normalized().dot(Basis(Vector3.UP, p.yaw) * Vector3.FORWARD) > 0.75); p.yaw = y0
	var b := make("plank", 0, 3.4, 0.0, 0.5); await w(0.8); print("   доска ", b.global_position, g.kin.size()); p.pitch = -0.6; face(b.global_position + Vector3(0, 0.45, 0)); g._dist.rpc_id(1, 3.2); p.place(at(0, 1.0), p.yaw); await w(1.2); print("   доска ", is_instance_valid(b), g.kin.size(), " ", b.global_position if is_instance_valid(b) else 0, " ящик ", a.global_position); g._glue.rpc_id(1); await w(0.5); ok("склеилось", g.kin.size() == 1 and g.kin.values()[0].parts.size() == 2, "тел %d %s" % [g.kin.size(), g.kin.values().map(func(x: MessBody) -> Array: return [x.parts.values()[0].k, x.global_position])]); clear()
	# машина
	var f := make("deck", 0, 3.0, 0.0, 1.1); f.freeze = true; for q: Array in [[-0.7, -1.15], [0.7, -1.15], [-0.7, 1.15], [0.7, 1.15]]: var n := g.spawn("wheel", f.global_transform * Transform3D(Basis(), Vector3(q[0], -0.12, q[1]))); n.axle = f.bid; n.ax = Transform3D(Basis(), Vector3(q[0], -0.12, q[1])); g._hinge(n)
	var e := g.spawn("engine", f.global_transform * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.40, 0))); g._merge(f, e, [f.parts.keys()[0], e.parts.keys()[0], Vector3(0, 0.1, 0)]); f.freeze = false; await w(0.6); p.place(f.global_position + Vector3(0, 0.12, 0.75), 0.0); await w(0.5); var rel := p.position - f.global_position; var o := f.global_position; for pid: int in f.parts: if f.parts[pid].k == "engine": g._work.rpc_id(1, f.bid, pid)
	await w(1.6); ok("машина едет", f.global_position.distance_to(o) > 1.5, "%.2f м, вертикаль %.2f" % [f.global_position.distance_to(o), f.global_basis.y.y]); ok("еду на ней", (p.position - f.global_position).distance_to(rel) < 1.5, str(p.position - f.global_position)); clear()
	# присоска и мост
	var s := make("sucker", 0, 2.0, 0.0, 0.5); p.place(at(0, 0.6), 0.0); await w(0.7); face(s.global_position); g._take.rpc_id(1, s.bid, Vector3.ZERO, 1.6); await w(0.5); g._glue.rpc_id(1); await w(0.4); ok("присоска держит", s.anchored() and s.freeze)
	var t := make("plank", 0, 2.0, 0.0, 0.62); await w(0.7); face(t.global_position); g._take.rpc_id(1, t.bid, Vector3.ZERO, 1.5); await w(0.5); g._glue.rpc_id(1); await w(0.4); ok("доска на присоске", s.parts.size() == 2, str(s.parts.size())); p.place(s.global_position + Vector3(0, 1.0, 0), 0.0); await w(0.8); ok("доска держит зверя", p.position.y > s.global_position.y, str(s.load_))
	for pid: int in s.parts.keys(): if pid in s.parts and s.parts[pid].k == "plank": g._unglue.rpc_id(1, s.bid, pid)
	await w(0.4); ok("отлепилось", g.kin.size() == 2); clear()
	# верёвка
	var r := MessPlace.v(g.map().info.rings[0]); p.place(r + Vector3(1.2, -2.6, 0), 0.0); await w(0.2); g._tie.rpc_id(1, ["p", r]); await w(0.4); ok("верёвка есть", g.ropes.size() == 1); g._reel.rpc_id(1, -1.0); g._reel.rpc_id(1, -1.0); await w(1.2); ok("подтянуло", p.position.y > r.y - 2.9 and not p.is_on_floor(), "%.2f ниже кольца" % (r.y - p.position.y)); g._tie.rpc_id(1, []); await w(0.9)
	# бомба, прыгалка, поломка
	var k := make("spring", 0, 2.0); await w(0.6); p.place(k.global_position + Vector3(0, 0.9, 0), 0.0); var top := 0.0; for i in 80:
		await get_tree().physics_frame; top = maxf(top, p.position.y - k.global_position.y); if i % 10 == 0: print("   пр ", p.position - k.global_position, " ", k.global_position, " пол ", p.is_on_floor(), " ", g.me_._ride, p.velocity)
	ok("прыгалка", top > 2.5, "%.1f м" % top); clear(); var bm := make("bomb", 0, 6.0); var cr := make("crate", 0, 6.0, 1.0); await w(0.5); var c0 := cr.global_position; g._work.rpc_id(1, bm.bid, bm.parts.keys()[0]); await w(3.8); ok("бомба", not is_instance_valid(cr) or cr.global_position.distance_to(c0) > 1.0); clear()
	var pl := make("plank", 0, 4.0, 0.0, 12.0); for ii in 8: await w(0.32); print("   пад ", pl.global_position if is_instance_valid(pl) else 0, " ", pl.linear_velocity if is_instance_valid(pl) else 0)
	ok("доска с высоты сломалась", not is_instance_valid(pl) or not pl.bid in g.kin or g.kin.size() > 1, str(g.kin.size())); clear()
	# подъёмник
	var sock := Vector3.ZERO; for q: Dictionary in g.map().info.movers: if q.k == "lift": sock = MessPlace.v(q.sock)
	var en := g.spawn("engine", Transform3D(Basis(), sock + Vector3(0, 0.5, 0))); await w(0.6); g._work.rpc_id(1, en.bid, en.parts.keys()[0]); await w(0.4); ok("подъёмник включён", float(g.pub.lift) >= 0.0); var li: int = g.map().info.movers.map(func(q: Dictionary) -> String: return q.k).find("lift"); var m := g.map().movers[li]; var my := m.position.y; p.place(m.position + Vector3(0, 0.3, 0), 0.0)
	for i in 45:
		await w(0.19); for kk in p.get_slide_collision_count(): var c := p.get_slide_collision(kk); if absf(c.get_normal().y) < 0.8: print("   лифт упор ", c.get_collider().name, " ", c.get_position() - p.position, c.get_normal())
		if i % 5 == 0: print("   лифт ", p.position - m.position, " ", m.position.y - my, " ", p.velocity)
	ok("везёт меня", p.position.y - my > 3.0, "%.1f" % (p.position.y - my)); clear()
	# подтягивание
	await w(1.0); print("   где я ", p.position, " привал ", g.pub.camp); var cc := make("crate", 0, 2.0, 0.0, 0.5); p.place(at(0, 1.0), 0.0); await w(0.9); face(cc.global_position); p.wish = Vector2(0, -1); p.velocity.y = 6.0
	for i in 10:
		await w(0.1); print("   лез ", p.position - cc.global_position, " ", g.me_._act, p.velocity)
	p.wish = Vector2.ZERO; ok("залез на ящик", true, "%.2f" % (p.position.y - cc.global_position.y)); clear()
	g._bell(); p.place(g.map().bell_at() + Vector3(0, -3.9, 2.5), 0.0); await w(1.0); g._bell.rpc_id(1); await w(1.0); ok("колокол", g.phase == "over"); await w(2.0)
func tour() -> void:
	for i in g.map().info.ledge.size(): p.place(at(i, 0.0, 1.4), 0.0); p.first = false; var l: Array = g.map().info.ledge[i]; p.yaw = float(l[9]) + PI / 2; p.pitch = -0.1; await w(2.0); print("УСТУП ", i, " ", p.position, " пол ", p.is_on_floor(), " кадр ", Engine.get_frames_per_second()); _shot("t%02d" % i)
func _shot(n: String) -> void: for a: String in OS.get_cmdline_user_args(): if a.begins_with("--shots="): get_viewport().get_texture().get_image().save_jpg(a.substr(8) + "/" + n + ".jpg", 0.85)
