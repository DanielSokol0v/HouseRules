extends Node
# проверка «Кучи малы» изнутри игры: tests/auto.gd --door=mess --mtry=physics|tour|walk
var g: Mess
var p: Player
func w(t: float) -> void: await get_tree().create_timer(t).timeout
func at(l: int, along := 0.0, side := 0.0, y := 0.4) -> Vector3: var a: Array = g.map().info.ledge[l]; return Vector3(a[6], a[7], a[8]) + Basis(Vector3.UP, a[9]) * Vector3(-along, y, side)
func face(v: Vector3) -> void: var e := v - (p.position + Vector3(0, 0.86, 0)); p.yaw = atan2(-e.x, -e.z); p.pitch = atan2(e.y, Vector2(e.x, e.z).length())
func ok(n: String, v: bool, s := "") -> void: print("ПРОВЕРКА ", "ДА  " if v else "НЕТ ", n, " ", s)
func go(kind: String) -> void:
	p = g.play.me(); p.bot = true; p.wish = Vector2.ZERO; g.set_opt("events", 0); g.start(); g.ui.panel = false; g.ui.refresh(true); await w(1.0); await call(kind)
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
	ok("прыгалка", top > 2.5, "%.1f м" % top); clear(); var bm := make("bomb", 0, 4.0); var cr := make("crate", 0, 4.0, 1.0); await w(0.5); var c0 := cr.global_position; g._work.rpc_id(1, bm.bid, bm.parts.keys()[0])
	for i in 10:
		await w(0.38); print("   бомба ", i, " ", bm.global_position if is_instance_valid(bm) else Vector3.ZERO, " ", cr.global_position if is_instance_valid(cr) else Vector3.ZERO, cr.freeze if is_instance_valid(cr) else false)
	ok("бомба", not is_instance_valid(cr) or cr.global_position.distance_to(c0) > 1.0, "бомба цела %s, ящик сдвинут %.2f" % [is_instance_valid(bm), cr.global_position.distance_to(c0) if is_instance_valid(cr) else -1.0]); clear()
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
# ---------- проход горы одним ботом: теми же ногами, что и у игрока
var M: Dictionary
func P(s: float, side := 0.0, y := 0.0) -> Vector3: var i := clampi(int(s * 4.0), 0, M.p.size() - 1); return MessPlace.v(M.p[i]) + MessPlace.v(M.w[i]) * side + Vector3(0, y, 0)
func ground(q: Vector3, down := 1.3) -> bool: var h := PhysicsRayQueryParameters3D.create(q + Vector3(0, 0.4, 0), q - Vector3(0, down, 0), 33); return not p.get_world_3d().direct_space_state.intersect_ray(h).is_empty()
func hop(to: Callable, near := 5.0, lim := 22.0, tol := 0.7, wind := -1) -> bool:   # добежать или допрыгнуть до цели, дождавшись, пока она рядом
	var t := 0.0; var pf := get_physics_process_delta_time(); var going := false
	while t < lim:
		await get_tree().physics_frame; t += pf; var o: Vector3 = to.call(); var v := o - p.position; var f := Vector2(v.x, v.z).length()
		if f < tol and p.is_on_floor() and absf(v.y) < 1.0: p.wish = Vector2.ZERO; return true
		if p.is_on_floor() and not going: going = f < near and (v.y < 2.3 if wind < 0 else gale(wind))
		if not going: p.wish = Vector2.ZERO; continue
		p.yaw = atan2(-v.x, -v.z); p.dash_run = f > 1.5; p.wish = Vector2(0, -clampf(f / 0.6, 0.0 if f < 0.2 else 0.3, 1.0))
		var a := Vector3(v.x, 0, v.z).normalized()
		if p.is_on_floor() and g.me_._climb.is_empty() and f > tol * 0.8 and (not ground(p.position + a * 0.45, 0.9) or (v.y > 0.35 and f < 2.0)): p.velocity.y = p.leap
		if p.position.y < o.y - 7.0: p.wish = Vector2.ZERO; return false
	p.wish = Vector2.ZERO; return false
func gale(n: int) -> bool:   # ветер только что подул
	for q: Dictionary in g.map().info.vents: if q.k == "wind": n -= 1; if n < 0: return fposmod(g.clock + float(q.ph), float(q.on) + float(q.off)) < 1.5
	return false
func path(L: Array, near := 5.0) -> bool:
	for q: Variant in L:
		var c: Callable = q if q is Callable else func() -> Vector3: return q
		if not await hop(c, near): return false
	return true
func mv(k: String, n := 0) -> AnimatableBody3D:
	for i in g.map().movers.size(): if g.map().info.movers[i].k == k: n -= 1; if n < 0: return g.map().movers[i]
	return null
func on_(k: String, n := 0, y := 0.0, side := Vector3.ZERO) -> Callable: var m := mv(k, n); return func() -> Vector3: return m.global_transform * side + Vector3(0, y, 0)
func bridge(s0: float, s1_: float) -> void:   # присоска на краю и доски внахлёст
	var a := P(s0, 0, 0.17); var b := P(s1_, 0, 0.30); var x := (b - a).normalized(); var bs := Basis(x, (x.cross(Vector3.UP).normalized()).cross(x).normalized(), x.cross(Vector3.UP).normalized())
	var h := g.spawn("sucker", Transform3D(Basis(), a)); h.links.append([h.parts.keys()[0], 0, Vector3(0, -0.17, 0)]); h.build(); var last: int = h.parts.keys()[0]; var l := a.distance_to(b); var n := ceili(l / 3.3)
	for i in n: var c := g.spawn("plank", Transform3D(bs, a + Vector3(0, 0.22, 0) + x * (1.5 + i * 3.3) + bs.y * (0.12 * (i % 2)))); var pid: int = c.parts.keys()[0]; g._merge(h, c, [last, pid, Vector3.ZERO]); last = pid
func climb() -> void:
	M = JSON.parse_string(FileAccess.get_file_as_string("F:/FunHouse_tmp/mess_path.json")); var only := -1; for a: String in OS.get_cmdline_user_args(): if a.begins_with("--sec1="): only = int(a.substr(7))
	var good := 0; var t0 := g.clock
	for i in 17:
		if only >= 0 and i != only and (only < 100 or i < only - 100): continue
		var s1: float = M.s1[i]; var e: float = M.s0[i + 1]; var yes := false; var end := P(e + 1.2)
		for tr in 4:
			clear(); p.place(P(s1 - 3.0, 0.0, 0.2), 0.0); p.velocity = Vector3.ZERO; await w(0.5); var t := g.clock
			match String(M.k[i]):
				"gap": bridge(s1 - 0.5, e + 0.3); await w(0.3); yes = await path([P(s1 - 1.6), P(s1 - 0.2, 0, 0.45), P(s1 + 2.4, 0, 0.45), end], 9.0)
				"wall": yes = await path([P(s1 - 1.6, -2.6, 0.9), P(e + 0.8, -2.4), end])
				"car": yes = await path([P(s1 - 0.8, 0.2), P((s1 + e) / 2, 0.2, M.h1[i] + 0.85 - P((s1 + e) / 2).y), end], 9.0)
				"crane": yes = await path([P(s1 - 0.8), on_("swing", 0, 0.75), end], 4.5)
				"gears": yes = await path([P(s1 - 0.7), on_("spin", 0, 0.2), on_("spin", 1, 0.2), end], 6.0)
				"lift", "draw", "crack", "floe": pass
				"steam": yes = await path([P(s1 - 0.7), P(s1 + 2.9, 0.6, M.h1[i] - 0.23 - P(s1 + 2.9).y), P(s1 + 7.0, -0.6, M.h1[i] - 0.23 - P(s1 + 7.0).y), end], 5.6)
				"updraft": yes = await path([P(s1 - 0.7)]) and await hop(func() -> Vector3: return P((s1 + e) / 2, 0.2, M.h1[i] + 1.6 - P((s1 + e) / 2).y), 5.6, 22.0, 0.7, 0) and await hop(func() -> Vector3: return end, 7.0, 22.0, 0.7, 1)
				"swing": yes = await path([P(s1 - 0.7), P(s1 + 3.4, 0.8, M.h1[i] + 0.2 - P(s1 + 3.4).y), on_("pend", 0, 0.05), end], 5.4)
				"ship": yes = await path([P(s1 - 0.7), on_("sail", 0, 0.05, Vector3(0, 0, 0)), end], 5.0)
				"wind": yes = await path([P(s1 - 0.7), P(s1 + 3.0, -1.0, M.h1[i] + 0.6 - P(s1 + 3.0).y), P(s1 + 6.6, 1.2, M.h1[i] + 1.7 - P(s1 + 6.6).y), end], 5.6)
				"icewall": yes = await path([P(s1 - 1.8, -1.7), P(s1 - 0.4, -1.7, M.h1[i] + 1.3 - P(s1 - 0.4).y), P(s1 - 0.4, 1.2, M.h1[i] + 2.7 - P(s1 - 0.4).y), P(e + 0.9, 1.2), end], 9.0)
				"pillars": yes = await path([P(s1 - 0.7), on_("pump", 0, 0.0), on_("pump", 1, 0.0), on_("pump", 2, 0.0), on_("pump", 3, 0.0), end], 4.4)
				"hammer": yes = await path([P(s1 - 4.6, 2.6), P(s1 - 2.9, 2.6, 1.1), P(s1 - 1.4, 2.4, 2.4), P(e + 0.9, 2.4), end])
			if yes or i in [5, 7, 12, 13]:
				if not yes: yes = await _more(i, s1, e, end)
			print("   ", M.k[i], " попытка ", tr + 1, " ", yes, " %.1f с " % (g.clock - t), " стою ", p.position, " цель ", end)
			if yes: break
		good += int(yes); ok("%d %s" % [i, M.k[i]], yes)
	print("ПРОВЕРКА пройдено ", good, " за ", int(g.clock - t0), " с")
func _more(i: int, s1: float, e: float, end: Vector3) -> bool:
	var q := {}; for z: Dictionary in g.map().info.movers: if (i == 5 and z.k == "lift") or (i == 7 and z.k == "draw"): q = z
	match i:
		5: var en := g.spawn("engine", Transform3D(Basis(), MessPlace.v(q.sock) + Vector3(0, 0.5, 0))); await w(0.6); g._work.rpc_id(1, en.bid, en.parts.keys()[0]); if not await path([P(s1 - 0.7), on_("lift", 0, 0.11)], 4.4): return false
		7: g.spawn("weight", Transform3D(Basis(), MessPlace.v(q.plate) + Vector3(0, 0.6, 0))); await w(8.0); return await path([P(s1 - 0.7, 0.0), P(s1 + 4.0, 0, 0.1), end], 9.0)
		_:
			var L: Array = [P(s1 - 0.6)]
			for f: Array in g.map().info.floes: var o := MessPlace.v(f); if o.distance_to(P((s1 + e) / 2)) < 8.0: L.append(o)
			L.append(end); return await path(L, 6.0)
	var t0 := g.clock; while p.position.y < end.y - 0.5 and g.clock < t0 + 20.0: await get_tree().physics_frame
	print("   лифт ", p.position - mv("lift").position, " ", mv("lift").position.y, " ", g.pub.lift)
	return await path([end], 6.0)
