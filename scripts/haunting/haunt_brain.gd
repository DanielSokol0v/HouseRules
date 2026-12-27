class_name HauntBrain extends Node
# боты-помощники: ходят по ходам дома, ищут вещи, решают загадки (просто тратят время), носят дары, держат круг, прячутся
var d: Haunting
var B := {}
var stucks := 0
var known := {}              # места, которые кто-то уже осмотрел
var seen := {}               # замеченные вещи
var rest := false            # проверки: боты стоят
var ease := 1.0              # насколько боты неторопливы; для быстрых проверок 0.1
func fresh() -> void: B = {}; known = {}; seen = {}; _sd = {}; stucks = 0
func scare(id: int) -> void: if id in B: B[id].scare = 7.0
func _physics_process(dt: float) -> void:
	if d == null or d.phase != "play" or not multiplayer.is_server() or not d.here(): return
	for id: int in d.pub.bots: if id in d.folk and is_instance_valid(d.folk[id]): _think(id, dt)
func play_me(dt: float) -> void: _think(Net.me(), dt)
func _want(id: int, do: String, k: int) -> void:
	if id < 0: d.wish(id, do, k)
	else: d._wish.rpc_id(1, do, k)
func _busy(id: int) -> bool: return id in d.jobs
func _go(id: int, b: Dictionary, p: Player, to: Vector3, dt: float, run := true, stop := 0.5) -> bool:
	if Slasher.flat(p.position, to) < stop and absf(p.position.y - to.y) < 1.5: p.wish = Vector2.ZERO; return true
	b.re -= dt; if b.goal.distance_to(to) > 1.2 or b.re <= 0.0 or b.i >= b.path.size(): b.goal = to; b.re = 1.4 + randf() * 0.6; b.path = d.manor().nav.path(p.position, to, true); b.i = 0
	if b.path.is_empty(): p.wish = Vector2.ZERO; return false
	while b.i < b.path.size() - 1 and Slasher.flat(p.position, b.path[b.i]) < 0.36: b.i += 1
	var q: Vector3 = b.path[b.i]; if b.i >= b.path.size() - 1 and Slasher.flat(p.position, q) < 0.35: p.wish = Vector2.ZERO; return absf(p.position.y - to.y) < 1.5
	var g := q - p.position; var y := atan2(-g.x, -g.z); p.yaw = lerp_angle(p.yaw, y, 1.0 - exp(-11.0 * dt)); p.wish = Vector2(0, -1) if absf(angle_difference(p.yaw, y)) < 0.8 else Vector2(0, -0.2); p.dash_run = run and (ease < 0.5 or b.scare > 0.0 or d.stage() != "find" or b.plan in ["aid", "put"]); _door(id, b, p, g); b.stuck += dt
	if b.stuck > 0.6:
		b.stuck = 0.0
		if b.last.distance_to(p.position) < 0.18 and not _busy(id):
			b.jam += 1; b.re = 0.0; if b.jam > 2: p.wish = Vector2(randf_range(-1, 1), randf_range(-1, 1)); stucks += 1; var j := d.manor().nav.near(p.position); if j >= 0: var c := d.manor().nav.a.get_point_position(j); if Slasher.flat(c, p.position) < 1.0: p.position = p.position.lerp(c + Vector3(0, 0.05, 0), 0.6)
		else: b.jam = 0
		b.last = p.position
	return false
func _door(id: int, b: Dictionary, p: Player, g: Vector3) -> void:
	if b.dr > 0.0: b.dr -= get_physics_process_delta_time(); return
	var m := d.manor(); var L: Array = m.leaves.keys()
	for i in L.size():
		var o: Vector3 = m.leaves[L[i]].p - p.position; if absf(o.y) > 1.0 or Vector2(o.x, o.z).length() > 1.35: continue
		if not d.pub.open[L[i]] and not d.locked(L[i]) and o.dot(g) > 0.0: b.dr = 0.7; _want(id, "door", i); return
func _think(id: int, dt: float) -> void:
	if rest: d.folk[id].wish = Vector2.ZERO; return
	if not id in B: B[id] = {"path": PackedVector3Array(), "i": 0, "goal": Vector3.INF, "re": 0.0, "stuck": 0.0, "last": Vector3.ZERO, "jam": 0, "dr": 0.0, "scare": 0.0, "act": randf() * 2.0, "plan": "", "on": -1, "hide": 0.0, "solve": 0.0, "to": Vector3.INF, "fl": 0.0, "bad": {}, "tt": 0.0}
	var b: Dictionary = B[id]; var p: Player = d.folk[id]; var s := d.st(id); b.act = maxf(0.0, b.act - dt); b.scare = maxf(0.0, b.scare - dt); p.low_walk = false; if id < 0: p.lit = true; p.rate = 0.88 if s == Life.HURT else 0.30 if s == Life.DOWN else 1.0
	if not s in [Life.OK, Life.HURT]: p.wish = Vector2.ZERO; return
	var hunt := d.mst in ["hunt", "alert"]; var ml := d.mob.position.distance_to(p.position) if d.mob and d.mob.fade > 0.3 else 99.0; if hunt and (d.tgt == id or ml < 7.0) and not (d.stage() == "hold" and d.ringed(p.position) and d.flames() >= 4): b.scare = maxf(b.scare, 2.5)
	if id in d.pub.hid:
		p.wish = Vector2.ZERO; b.hide -= dt; if b.hide <= 0.0 and (ml > 8.0 or not hunt): _want(id, "unhide", 0)
		return
	if b.scare > 0.0 and d.stage() != "run": _flee(id, b, p, dt, ml); return
	if _busy(id) or b.act > 0.0: p.wish = Vector2.ZERO; return
	var v: Array = d.pub.inv.get(id, ["", ""]); var m := d.manor()
	if s == Life.HURT and v[1] == "medkit" and ml > 9.0: b.act = 0.4; _want(id, "tool", 0); return
	if d.stage() in ["run", "free"]:
		for r: int in d.crew(): if r != id and d.st(r) == Life.DOWN and d.pos(r).distance_to(p.position) < 7.0 and d.left > 30.0: _reach(id, b, p, d.pos(r), "raise", r, dt); return
		_go(id, b, p, Vector3(sin(id) * 0.8, 0, 9.4), dt, true, 0.3); return
	for r: int in d.crew():
		if r != id and d.st(r) == Life.DOWN and not d.jobs.values().has("raise") and _nearest(id, d.pos(r)): b.plan = "aid"; _reach(id, b, p, d.pos(r), "raise", r, dt); return
	if d.stage() == "hold":
		var bi := -1; var bl := 99.0
		for i in 6: if not d.pub.fl[i] and not _taken(id, "sym", i): var l := m.at("sym%d" % i).distance_to(p.position); if l < bl: bl = l; bi = i
		if bi >= 0: b.plan = "sym"; b.on = bi; _reach(id, b, p, m.at("sym%d" % bi), "sym", bi, dt, 0.8); return
		b.plan = ""; var a := id * 1.7; _go(id, b, p, Haunting.C + Vector3(sin(a) * 1.7, 0, cos(a) * 1.7), dt, true, 0.5); return
	if d.stage() == "ritual":
		if "sym" in _docs(): var k: int = d.lore.sym[d.pub.sym] if d.pub.sym < 6 else 0; if _nearest(id, m.at("sym%d" % k)): b.plan = "sym"; _reach(id, b, p, m.at("sym%d" % k), "sym", k, dt, 0.8); return
		if "sym" in _docs(): b.plan = ""; _go(id, b, p, Haunting.C + Vector3(sin(id * 1.7) * 1.7, 0, cos(id * 1.7) * 1.7), dt, true, 0.5); return
	if v[0] in d.lore.relics and "crypt" in d.pub.free: b.plan = "put"; _reach(id, b, p, m.at("altar"), "put", 0, dt, 1.4); return
	for i: int in d.pub.items: if not i in seen and d.pub.items[i][1].distance_to(p.position) < 3.4 and absf(d.pub.items[i][1].y - p.position.y) < 2.0: seen[i] = true
	for i in m.spots.size(): if not i in known and Slasher.flat(m.spots[i].p, p.position) < 2.0 and absf(m.spots[i].p.y - p.position.y) < 2.0: known[i] = true
	var L: Array = m.leaves.keys()
	for i in L.size(): var z: String = Haunting.LOCK.get(L[i], ""); if z != "" and z in d.pub.keys and not z in d.pub.free and not _taken(id, "key", i) and L[i] != "nurs2": b.plan = "key"; b.on = i; _reach(id, b, p, _side(p, L[i]), "key", i, dt, 1.0); return
	for i in Haunting.STN.size():   # загадки, к которым уже есть подсказка
		var n := Haunting.STN[i]; if n in d.pub.solved or _taken(id, "solve", i) or (n in Lore.FROM and not Lore.FROM[n] in d.lore.relics) or i in b.bad: continue
		if n == "fuse" and d.pub.fuses < 3 or n == "radio" and not d.pub.power or n == "shelf" and "crypt" in d.pub.free: continue
		if n != "fuse" and _docs().count(n) < (2 if n == "piano" else 1): continue
		if n == "dolls" and not "nursery" in d.pub.free: continue
		b.plan = "solve"; b.on = i; if _go(id, b, p, m.at(n), dt, true, 1.0): b.solve += dt; if b.solve > 55.0 * ease: b.solve = 0.0; b.act = 0.6; _want(id, "solve", i)
		return
	if not "crypt" in d.pub.free and "cellar" in d.pub.free: for i in 2: if not d.pub.val[i] and not _taken(id, "valve", i): b.plan = "valve"; b.on = i; _reach(id, b, p, m.at(["valA", "valB"][i]), "valve", i, dt, 0.9); return
	var bi := -1; var best := 1e9
	for i: int in d.pub.items:
		if not i in seen or i in b.bad or _taken(id, "item", i): continue
		var n: String = d.pub.items[i][0]; if n in Haunting.TOOLS and v[1] != "" or n in Lore.RELICS and v[0] != "" or n == "hrattle": continue
		var l: float = d.pub.items[i][1].distance_to(p.position); if l < best: best = l; bi = i
	if bi >= 0:
		b.plan = "item"; b.on = bi; b.tt += dt; if b.tt > 35.0: b.bad[bi] = true; b.tt = 0.0
		var at: Vector3 = d.pub.items[bi][1]; if _go(id, b, p, at, dt, true, 1.4) or Slasher.flat(p.position, at) < 1.7 and at.distance_to(p.position) < 2.6: p.wish = Vector2.ZERO; b.act = 0.6; b.tt = 0.0; _want(id, "take", bi)
		return
	if b.plan != "seek" or b.on in known or b.on < 0:
		b.plan = "seek"; b.on = -1; b.tt = 0.0; best = 1e9
		for i in m.spots.size():
			if i in known or _taken(id, "seek", i) or i in b.bad: continue
			var z := d.zone_of(m.spots[i].p); if z != "" and not z in d.pub.free: continue
			var l: float = m.spots[i].p.distance_to(p.position) * randf_range(0.7, 1.4); if l < best: best = l; b.on = i
	if b.on >= 0:
		b.tt += dt; if _go(id, b, p, m.spots[b.on].p, dt, true, 1.3) or b.tt > 30.0: known[b.on] = true; if b.tt > 30.0: b.bad[b.on] = true
		if b.on in known: b.act = randf_range(3.0, 7.0) * ease
		return
	if known.size() >= m.spots.size() - 6: known = {}; b.bad = {}; b.act = 3.0 * ease   # обошли всё: ищут заново
	if b.to == Vector3.INF or _go(id, b, p, b.to, dt, false, 1.2): b.to = m.nav.some(p.position, 4.0, 15.0, 60)
var _sd := {}
func _side(p: Player, k: String) -> Vector3:   # с какой стороны к запертой двери можно подойти
	var key := k + str(d.pub.free.size()); if key in _sd: return _sd[key]
	var lf: Dictionary = d.manor().leaves[k]; var n := Basis(Vector3.UP, lf.yaw) * Vector3(0, 0, 0.95); var best := 1e9; var r: Vector3 = lf.p
	for q: Vector3 in [lf.p + n, lf.p - n]: var w := d.manor().nav.path(p.position, q); var l := Floors.long(w) if w.size() else 1e8; if l < best: best = l; r = q
	_sd[key] = r; return r
func _docs() -> Array: return d.pub.docs.map(func(i: int) -> String: return d.lore.docs[i][2] if d.lore.docs[i].size() > 2 else "")
func _nearest(id: int, q: Vector3) -> bool:
	var l := d.pos(id).distance_to(q); for o: int in d.crew(): if o != id and d.able(o) and (o < 0 or o in B) and d.pos(o).distance_to(q) < l: return false
	return true
func _taken(id: int, plan: String, k: int) -> bool:
	for o: int in B: if o != id and B[o].plan == plan and B[o].on == k and d.able(o): return true
	return false
func _reach(id: int, b: Dictionary, p: Player, at: Vector3, do: String, k: int, dt: float, stop := 1.2) -> void:
	if _go(id, b, p, at, dt, true, stop) or (at.distance_to(p.position) < stop + 0.4): p.wish = Vector2.ZERO; b.act = 0.5; _want(id, do, k)
func _flee(id: int, b: Dictionary, p: Player, dt: float, ml: float) -> void:
	if _busy(id): d.S.jobs.stop(id); d._all(&"_busy", [id, "", 0.0])
	var m := d.manor()
	if ml > 6.5 and b.act <= 0.0:
		for i in m.hides.size(): if m.hides[i].p.distance_to(p.position) < 2.0 and not i in d.pub.hid.values() and d.wall(d.mob.position + Vector3(0, 1.7, 0), p.position + Vector3(0, 0.8, 0)): b.hide = randf_range(8.0, 14.0); b.act = 1.0; _want(id, "hide", i); return
	b.fl -= dt
	if b.fl <= 0.0 or b.to == Vector3.INF or p.position.distance_to(b.to) < 1.5:
		b.fl = 2.4; var best := -1e9; for i in 10: var q := m.nav.some(p.position, 6.0, 18.0, 30); if q != Vector3.INF: var v := q.distance_to(d.mob.position) - 8.0 * maxf(0.0, (q - p.position).normalized().dot((d.mob.position - p.position).normalized())); if v > best: best = v; b.to = q
	if b.to != Vector3.INF: _go(id, b, p, b.to, dt, true)
