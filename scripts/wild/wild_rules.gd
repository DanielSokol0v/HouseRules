class_name WildRules extends RefCounted
# правила шести игр «Дикой потасовки», только у хозяина
const TASKS := {"ko": ["Выкиньте троих", 3], "floor": ["Уложите пятерых", 5], "toss": ["Сделайте 6 бросков", 6], "throwhit": ["Попадите предметом 3 раза", 3], "free": ["Вырвитесь из захвата", 1]}
const TIME := {"team": 240.0, "king": 210.0, "ball": 240.0, "loot": 200.0}
const GOAL := {"team": 50, "king": 45, "ball": 5}
const ROUNDS := 3
var g: Wild
func times() -> Dictionary: return TIME
func goals_() -> Dictionary: return GOAL
var t := 0.0                 # время раунда
var _a := 0.0
var _b := 0.0
var _c := 0.0
var _w := 0.0
var hill := 0
var ball := 0
func men() -> Array: return g.pub.alive
func did(id: int, k: String) -> void:   # личное задание матча
	var f: Dictionary = g.S.f.get(id, {}); if f.is_empty() or f.star or f.task != k or g.phase != "go": return
	f.got += 1; if f.got >= int(TASKS[k][1]): f.star = true; g.event("star", id, g.body(id).position if g.body(id) else Vector3.ZERO)
	g._to(id, &"_task", [f.task, f.got, f.star])
func begin() -> void:   # до свистка
	t = 0.0; _a = 0.0; _b = 0.0; _c = 0.0; _w = 0.0; hill = 0; ball = 0; g.pub.erase("hill"); g.pub.hot = {}
	for id: int in g.S.f: g._to(id, &"_task", [g.S.f[id].task, g.S.f[id].got, g.S.f[id].star])
	match g.mode():
		"ball": _kick_off()
		"king": g.pub.hill = 0; g._push()
		"team": g.pub.zones = [1, 2]; g.pub.own = [-1, -1]; g._push()
		"loot": for i in 3 + g.pub.score.size() / 2: _treasure()
func live() -> void: if g.mode() in times(): g.pub.end = g.clock + float(times()[g.mode()]); g._push()
func _kick_off() -> void: var o := g.map().hills[0]; ball = g.make("chaos", o + Vector3(0, 1.6, 0)).iid; g.pub.ball = ball; g._push()
func left() -> void: if g.mode() in ["last", "storm"]: _check()
func sunk(o: WildItem) -> void:
	if o.k == "chaos": g.event("ballout", 0, o.global_position); g.kill(o); _w = 1.6; return
	var v := o.a().has("v"); g.event("splash_i", 0, o.global_position); g.kill(o); if v: _w = 2.0
func out(id: int, by: int) -> void:   # кого-то выкинули
	if g.phase != "go": _back(id); return
	match g.mode():
		"last", "storm": g.pub.alive.erase(id); _place(id); _check()
		"team":
			if by and g.foe(by, id): var s := g.side(by); g.pub.ts[s] += 3; g.pub.score[by] += 3
			_back(id)
		"king":
			if by: g.pub.score[by] += 2
			_back(id)
		_: _back(id)
func _back(id: int) -> void: g.S.back[id] = 2.6
func _place(id: int) -> void: g.S.f[id].place = g.pub.alive.size() + 1; g.S.f[id].live = t
func _check() -> void:
	if g.phase != "go": return
	var a: Array = g.pub.alive; var solo: bool = g.pub.score.size() == 1
	if a.size() > 1 or (solo and a.size() == 1): return
	for id: int in a: _place(id)
	if g.mode() == "storm":
		for id: int in g.S.f: g.pub.score[id] = int(g.S.f[id].get("live", t))
		var m := 0; for id: int in g.pub.score: m = maxi(m, g.pub.score[id])
		g.finish({"win": a.duplicate() if a else g.pub.score.keys().filter(func(i: int) -> bool: return g.pub.score[i] == m)}); return
	if a: g.pub.score[a[0]] += 3; g.pub.wins[a[0]] = int(g.pub.wins.get(a[0], 0)) + 1
	for id: int in g.S.f: if g.S.f[id].get("place", 9) == 2: g.pub.score[id] += 1
	if g.S.round >= ROUNDS: _end()
	else: g.phase = "round"; g.S.left = 4.0; g.pub.rwin = a[0] if a else 0; g._push(); g.event("round", a[0] if a else 0)
func _end() -> void:   # итог по очкам
	var res := {}; if g.teams(): var s: Array = g.pub.ts; res.side = -1 if s[0] == s[1] else 0 if s[0] > s[1] else 1; res.win = g.pub.team.keys().filter(func(i: int) -> bool: return res.side >= 0 and g.pub.team[i] == res.side)
	if not res.has("win"): var mx: int = g.pub.score.values().max() if g.pub.score else 0; res.win = g.pub.score.keys().filter(func(i: int) -> bool: return g.pub.score[i] == mx and mx > 0)
	g.finish(res)
func on_hill(o: Vector3, r := 1.9) -> Array: return g.folk.keys().filter(func(i: int) -> bool: return i in g.pub.alive and not i in g.S.back and g.body(i) != null and Vector2(g.body(i).position.x - o.x, g.body(i).position.z - o.z).length() < r and absf(g.body(i).position.y - o.y) < 1.2)
func tick(d: float) -> void:
	t += d; var m := g.mode()
	match m:
		"last": _ruin(d, 24.0, 4.2 if g.pub.alive.size() > 4 else 3.2, 58.0); if g.pub.score.size() == 1 and t > 90.0: _place(g.pub.alive[0]); _end(); return
		"storm": _storm(d)
		"team": _team(d)
		"king": _king(d)
		"ball": _ball(d)
		"loot": _loot(d)
	if m in TIME:
		var left_: float = float(g.pub.end) - g.clock; if left_ < 31.0 and not g.pub.hot.has("fin"): g.pub.hot.fin = true; g.event("hurry")
		if left_ <= 0.0 or (m in ["team", "ball"] and maxi(g.pub.ts[0], g.pub.ts[1]) >= int(GOAL[m])) or (m == "king" and g.pub.score.values().max() >= int(GOAL[m])): _end(); return
	_c -= d; if _c <= 0.0: _c = 0.25; g._all(&"_level", [_rise(), _heat()])
func _heat() -> float: return clampf(t / 110.0, 0.0, 1.0) if g.mode() == "storm" else clampf((t - 25.0) / 90.0, 0.0, 0.6) if g.mode() == "last" else 0.0
func _rise() -> float:   # что-то поднимается снизу: сначала нижние полы, потом всё
	var a: float = {"last": 62.0, "storm": 55.0}.get(g.mode(), 9e9); if t < a: return -99.0
	var u := t - a; var b := g.map().base; return minf(6.0, lerpf(b, 0.35, clampf(u / 26.0, 0.0, 1.0)) if u < 40.0 else 0.35 + (u - 40.0) * 0.11)
func _ruin(d: float, from: float, per: float, _late: float) -> void:   # арена разваливается по кускам, дальние плиты первыми
	if t < from: return
	if _a == 0.0: g.event("ruin")
	_a += d; _b -= d; if _b > 0.0: return
	_b = maxf(1.0, per - _a * 0.03); var l: Array = range(g.map().tiles.size()).filter(func(i: int) -> bool: return not g.map().tiles[i].gone)
	l.sort_custom(func(a: int, b: int) -> bool: return g.map().tiles[a].x.origin.length() > g.map().tiles[b].x.origin.length())
	if l: g.tile(l[randi() % mini(4, l.size())], true)
	if randf() < 0.5: strike()
func _storm(d: float) -> void:
	if t > 4.0 and _a == 0.0: _a = 1.0; g.event("storm")
	_b -= d; if t < 5.0 or _b > 0.0: return
	_b = lerpf(3.4, 0.85, clampf(t / 100.0, 0, 1)); strike()
	if t > 18.0 and randf() < 0.45: _ruin_one()
func _ruin_one() -> void: var l: Array = range(g.map().tiles.size()).filter(func(i: int) -> bool: return g.map().tiles[i].st < 0.0); if l: g.tile(l.pick_random(), t > 45.0 and randf() < 0.5)
func strike() -> void:   # беда этой арены: сначала метка, потом удар
	var a: Array = g.pub.alive.filter(func(i: int) -> bool: return g.body(i) != null and not i in g.S.back); if a.is_empty(): return
	var p: Vector3 = g.body(a.pick_random()).position + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2)); var m := g.map(); var r := randf()
	match m.map:
		"factory": _rain(p, "bomb" if r < 0.35 else "barrel" if r < 0.7 else "crate")
		"ship":
			if r < 0.72: _rain(p, "cball", true)
			else: _wave()
		"ice":
			if r < 0.38 and not m.info.slide.is_empty():
				g.event("slide"); var l: Array = m.info.slide; _later(1.6, func() -> void: for i in 2 + int(t > 50.0): var o := WildPlace.v(l.pick_random()); g.make("gsnow", o + Vector3(0, i * 1.2, -i * 1.6), Vector3(randf_range(-1.2, 1.2), 0, 7.0), 9.0))
			else: _rain(p, "icic")
		"manor":
			var ch: Array = range(m.movers.size()).filter(func(i: int) -> bool: return m.movers[i].q.k == "chand" and m.movers[i].st == 0)
			if r < 0.30 and ch: g._all(&"_chand", [ch.pick_random()])
			elif r < 0.65: _fling(p, "chair")
			else: _rain(p, "candela" if r < 0.8 else "chair")
		_: _rain(p, "gift" if r < 0.6 else "beach") if r < 0.8 else _fling(p, "mallet")
func _later(s: float, f: Callable) -> void:
	var ph := g.phase; var rd: int = g.S.get("round", 0); await g.get_tree().create_timer(s).timeout; if g.here() and g.phase == ph and g.S.get("round", -1) == rd: f.call()
func _rain(p: Vector3, k: String, blast := false) -> void:
	var h := g.map().get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.0, 0), p - Vector3(0, 4.0, 0), 1)); if h: p = h.position
	var y := 9.0; var q := g.map().get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.6, 0), p + Vector3(0, 9.6, 0), 1)); if q: y = maxf(2.6, q.position.y - p.y - 1.0)
	g.event("mark_shot" if blast else "mark", 0, p); _later(1.35, func() -> void:
		if blast: g.boom(p + Vector3(0, 0.3, 0), 0, 2.7); return
		var o := g.make(k, p + Vector3(0, y, 0), Vector3(0, -7, 0), 12.0); o.set_meta("thrown", k == "gift"); o.byt = -9.0; if k == "bomb": o.fuse = 2.4)
func _fling(p: Vector3, k: String) -> void:   # мебель летит сама
	var a := randf() * TAU; var o := p + Vector3(cos(a), 0, sin(a)) * 7.0; o.y = p.y + 1.8; g.event("poltergeist", 0, o); _later(0.9, func() -> void: var it := g.make(k, o, (p + Vector3(0, 0.6, 0) - o).normalized() * 13.0, 12.0); it.set_meta("thrown", true))
func _wave() -> void: g.event("wave"); _later(2.0, func() -> void: var s := 1.0 if randf() < 0.5 else -1.0; g.event("wave_l" if s < 0 else "wave_r"); for id: int in g.pub.alive: var q := g.body(id); if q and q.position.y < 1.4 and not q.low_walk and not g.acts.get(id, [""])[0] in ["hang", "zip", "climb"]: g.knock(id, Vector3(0, 2.4, 6.5 * s), 40.0, "water", 0))
func _team(d: float) -> void:
	_a -= d; _b -= d; if _b <= 0.0: _b = 32.0; var o := WildPlace.v(g.map().info.item.pick_random()) + Vector3(0, 1.0, 0); g.make("crown", o, Vector3.ZERO, 30.0); g.event("bonus", 0, o)
	for id: int in g.holds.keys(): var h: Dictionary = g.holds[id]; if h.t == "i" and h.id in g.items and g.items[h.id].k == "crown" and g.side(id) >= 0: g.pub.ts[g.side(id)] += 5; g.pub.score[id] += 5; g.event("crown", id, g.items[h.id].global_position); g.kill(g.items[h.id]); g._push()
	if _a > 0.0: return
	_a = 1.0; var ch := false
	for i in 2:
		var c := [0, 0]; for id: int in on_hill(g.map().hills[g.pub.zones[i]]): c[g.side(id)] += 1; g.S.f[id].hold += 1.0
		var o := -1 if c[0] == c[1] else 0 if c[0] > c[1] else 1; if c[0] > 0 and c[1] > 0: o = -2
		if o != g.pub.own[i]: g.pub.own[i] = o; ch = true
		if o >= 0 and int(t) % 2 == 0: g.pub.ts[o] += 1; ch = true
	if ch: g._push()
func _king(d: float) -> void:
	_a -= d; _w += d; if _w > 27.0 and not g.pub.hot.get("mv", false): g.pub.hot.mv = true; g.event("moving")
	if _w > 32.0: _w = 0.0; g.pub.hot.mv = false; var n := g.map().hills.size(); hill = (hill + 1 + randi() % (n - 1)) % n; g.pub.hill = hill; g._push(); g.event("moved", 0, g.map().hills[hill])
	if _a > 0.0: return
	_a = 1.0; var l := on_hill(g.map().hills[hill]); var own: int = 0 if l.is_empty() else l[0] if l.size() == 1 else -1; if l.size() == 1: g.pub.score[l[0]] += 1; g.S.f[l[0]].hold += 1.0; g.event("tick", l[0], g.map().hills[hill])
	if own != g.pub.get("king", 0) or l.size() == 1: g.pub.king = own; g._push()
func _ball(d: float) -> void:
	if _w > 0.0: _w -= d; if _w <= 0.0: _kick_off()
	if not ball in g.items: return
	var b: WildItem = g.items[ball]
	for i in 2:
		var q: Array = g.map().info.goal[i]; var o := WildPlace.v(q); var l := Basis(Vector3.UP, float(q[3])).inverse() * (b.global_position - o); if absf(l.x) > 1.75 or l.z < -0.15 or l.z > 2.2 or l.y > 2.7 or l.y < -0.5: continue
		var s := 1 - i; g.pub.ts[s] += 1; var by := b.by; if by in g.pub.score: g.pub.score[by] += 1 if g.side(by) == s else 0
		g.event("goal%d" % s, by, b.global_position); g.kill(b); ball = 0; _w = 3.0; g.boom(o + Vector3(0, 0.6, 0), 0, 4.0, true); g._push(); return
	if b.global_position.y < g.map().kill - 0.5: sunk(b)
func _treasure(rare := false) -> void:
	var l: Array = g.map().info.item.filter(func(q: Array) -> bool: return g.map().banks.all(func(b: Node3D) -> bool: return b.position.distance_to(WildPlace.v(q)) > 2.5) and not g.items.values().any(func(o: WildItem) -> bool: return o.global_position.distance_to(WildPlace.v(q)) < 1.0)); if l.is_empty(): l = g.map().info.item
	var r := randf(); var p := WildPlace.v(l.pick_random()) + Vector3(randf_range(-0.6, 0.6), 0.6, randf_range(-0.6, 0.6)); g.make("chest" if rare else "coins" if r < 0.45 else "gem" if r < 0.72 else "crown" if r < 0.90 else "idol", p); if rare: g.event("chest", 0, p)
func _loot(d: float) -> void:
	_b += d; if _b > 45.0: _b = 0.0; _treasure(true)
	_a -= d; if _a > 0.0: return
	_a = 0.2; var n := 0
	for o: WildItem in g.items.values():
		if not o.a().has("v"): continue
		n += 1; for i in 2:
			var bk := WildPlace.v(g.map().info.bank[i]); if Vector2(o.global_position.x - bk.x, o.global_position.z - bk.z).length() > 1.35 or absf(o.global_position.y - bk.y) > 2.2: continue
			var h := g.item_holder(o.iid); if h and g.side(h) != i: continue
			if not h and o.by and g.side(o.by) != i and g.clock - o.byt > 6.0: continue
			var v: int = o.a().v; g.pub.ts[i] += v; var by := h if h else o.by; if by in g.pub.score and g.side(by) == i: g.pub.score[by] += v; g.S.f[by].coin += v
			g.event("bank%d" % v, by, bk); g.kill(o); g._push(); break
	_w -= 0.2; if n < 3 + g.pub.score.size() / 2 and _w <= 0.0: _w = 2.0; _treasure()
func steal(id: int, p: Player) -> void:   # вытащить мешок из чужой тележки
	var i := 1 - g.side(id); if i > 1 or WildPlace.v(g.map().info.bank[i]).distance_to(p.position) > 1.9 or g.pub.ts[i] < 1 or g.holds.get(id, {}) or g.S.vt.get(["steal", id], -9.0) > g.clock - 2.5: return
	g.S.vt[["steal", id]] = g.clock; g.pub.ts[i] -= 1; var o := g.make("coins", p.position + Vector3(0, 1.0, 0)); o.by = id; o.byt = g.clock; g._put(id, {"t": "i", "id": o.iid, "mode": "hold"}); g.event("steal", id, p.position); g._push()
