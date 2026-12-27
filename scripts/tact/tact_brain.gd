class_name TactBrain extends Node
# боты «ТАКТИКИ» у хозяина: видят по лучу и углу взгляда, слышат выстрелы и бег, стреляют теми же правилами, что и люди
var g: Tact
var B := {}
var plan := {}               # замысел нападения: точка, сбор, время броска
const REACT := [0.62, 0.40, 0.26]
const ERR := [7.0, 4.2, 2.6]         # промах первого наведения, градусы
const HOLD := [0.35, 0.62, 0.82]     # какую часть отдачи гасит
func stop() -> void: B = {}
func lvl() -> int: return clampi(int(g.pub.get("opt", {}).get("skill", 1)), 0, 2)
func _new() -> Dictionary: return {"tgt": 0, "see": 0.0, "lost": Vector3.INF, "lt": 0.0, "path": PackedVector3Array(), "i": 0, "to": Vector3.INF, "re": 0.0, "jam": 0.0, "was": Vector3.ZERO, "side": 0.0, "st": 0.0, "blind": 0.0, "wait": randf_range(0.0, 1.2), "buy": randf_range(1.0, 7.0), "err": Vector2.ZERO, "look": randf() * TAU, "lk": 0.0, "scan": randf() * 0.1, "burst": 0, "rest": 0.0, "spot": Vector3.INF, "face": Vector3.INF, "nade": 0.0, "duck": 0.0, "n": randi() % 9999, "fear": 0.0}
func round_() -> void:
	B = {}; for id: int in g.pub.get("bots", []): if id in g.pub.team: B[id] = _new()
	plan = {}
func _plan() -> void:
	var sites: Array = g.map().info.site.keys(); var s: String = sites.pick_random(); var h: Dictionary = g.map().info.holds; plan = {"site": s, "go": randf_range(16.0, 34.0), "via": _by(h.a, s), "via2": _by(h.a, s), "split": randf() < 0.4, "t": 0.0, "stay": randf_range(0.4, 0.7)}
	var l: Array = h.d.duplicate(); l.shuffle(); var by := {}; for k: String in sites: by[k] = l.filter(func(q: Array) -> bool: return _near(_v(q)) == k)
	var i := 0
	for id: int in B:
		if g.side(id) == 1: var k: String = sites[i % sites.size()]; i += 1; var pool: Array = by[k] if by[k] else l; var q: Array = pool[(i / sites.size()) % pool.size()]; B[id].spot = _v(q); B[id].site = k; B[id].face = _outlook(_v(q))
		else: B[id].via = plan.via2 if plan.split and i % 2 == 1 else plan.via; i += 1
func _by(l: Array, s: String) -> Vector3:   # место сбора по дороге к точке, а не на другом конце города
	var a: Vector3 = g.map().spot(0, 0)[0]; var o := []; var best := 1e9
	for q: Array in l: var w := _len(_route(a, _v(q))) + _len(_route(_v(q), mid(s))); o.append([w, _v(q)]); best = minf(best, w)
	return o.filter(func(q: Array) -> bool: return q[0] < best * 1.3 + 4.0).pick_random()[1]
static func _len(w: PackedVector3Array) -> float:
	var s := 0.0
	for i in range(1, w.size()): s += w[i].distance_to(w[i - 1])
	return s
static func _v(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
func mid(k: String) -> Vector3: var q: Array = g.map().info.site[k]; return Vector3((q[0] + q[2]) * 0.5, q[4], (q[1] + q[3]) * 0.5)
func _near(p: Vector3) -> String: var l: Array = g.map().info.site.keys(); l.sort_custom(func(a: String, b: String) -> bool: return p.distance_to(mid(a)) < p.distance_to(mid(b))); return l[0]
func _outlook(p: Vector3) -> Vector3:   # откуда сюда придут: самая дальняя видимая точка пути нападения
	var w := _route(g.map().spot(0, 0)[0], p); var best := p + Vector3(0, 0, 3)
	for i in w.size(): if w[i].distance_to(p) < 24.0 and g.nades.sees(w[i] + Vector3(0, .7, 0), p + Vector3(0, .8, 0)): best = w[i]; break
	return best
func _route(a: Vector3, b: Vector3) -> PackedVector3Array: var n := g.map().graph(); return n.get_point_path(n.get_closest_point(a), n.get_closest_point(b))
# ---------- новости
func felt(b: int, a: int) -> void:   # ранили: повернуться к обидчику
	if not b in B or not g.body(a) or not g.foes(a, b): return
	var q: Dictionary = B[b]; if q.tgt == 0: q.lost = g.body(a).position; q.lt = 4.0; q.lk = 0.0; q.fear = 0.5
func blind(o: int, at: Vector3) -> void:
	if not o in B: return
	var p := g.body(o); var e := p.position + Vector3(0, .84, 0); if e.distance_to(at) > 22.0 or not g.nades.sees(at, e): return
	var f := (Basis(Vector3.UP, p.yaw) * Vector3.FORWARD).dot((at - e).normalized()); B[o].blind = 2.6 if f > 0.3 else 0.9; B[o].tgt = 0
func heard(by: int, at: Vector3, far: float) -> void:
	for id: int in B: var q: Dictionary = B[id]; if g.alive(id) and g.foes(id, by) and q.tgt == 0 and q.lt <= 0.4 and g.body(id) and g.body(id).position.distance_to(at) < far: q.lost = at + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5)); q.lt = 2.4
# ---------- каждый кадр
func _physics_process(d: float) -> void:
	if B.is_empty() or not multiplayer.is_server() or not g.here() or g._going or g.map().map != g.pub.get("map", ""): return
	if plan.is_empty(): _plan()
	if g.phase == "live": plan.t += d
	for id: int in B:
		var p := g.body(id); if p == null or not id in g.S.f: continue
		if not g.alive(id): p.wish = Vector2.ZERO; continue
		var b: Dictionary = B[id]; var f: Dictionary = g.S.f[id]; var run: float = Guns.RUN * float(Guns.ALL[f.cur].get("run", 1.0)); p.pace = Vector2(run, run * 0.52); p.eye = 0.84
		if g.phase == "buy": p.wish = Vector2.ZERO; p.rate = 0.0; b.buy -= d; b.look = p.yaw; if b.buy <= 0.0: b.buy = randf_range(0.5, 1.2); _shop(id, f)
		if g.phase != "live": p.wish = Vector2.ZERO; p.low_walk = false; continue
		p.rate = 0.0 if f.act in ["plant", "defuse"] else 1.0; _live(id, p, b, f, d)
func _shop(id: int, f: Dictionary) -> void:   # по одной покупке за раз
	var m: int = g.pub.cash[id]; var rich := m + (0 if 1 in f.inv else 0); var ply: int = g.pub.half * (g.goal() - 1); var pistol: bool = int(g.pub.score[0] + g.pub.score[1]) == ply; var team := g.side(id)
	if pistol:
		if f.vest < 100.0 and m >= 650 and id % 2 == 0: g.buy(id, "vest")
		elif m >= 500 and f.inv.get(2, {}).get("k", "") == "nut" and f.vest < 50.0: g.buy(id, ["spit", "baron", "sledge"].pick_random())
		elif m >= 200: g.buy(id, Guns.NADES.pick_random())
		B[id].buy = 99.0 if m < 200 or randf() < 0.4 else 0.6; return
	if not 1 in f.inv:
		if rich < 2600 and rich >= 1100 and g.pub.lose[team] < 2: if m > 1900 or g.pub.lose[team] == 1: g.buy(id, ["wasp", "button", "grump"].pick_random() if m < 2300 else ["wasp", "stub", "hail"].pick_random()); return
		if rich < 2600: B[id].buy = 99.0; return   # копим
		var l := ["stub", "stub"] if m < 3400 else ["thunder", "guard", "guard" if team == 1 else "thunder", "organ", "hail"] if m < 5400 else ["guard", "thunder", "needle", "guard" if team == 1 else "thunder"]
		if m > 6200 and not g.crew(team).any(func(o: int) -> bool: return o in g.S.f and g.S.f[o].inv.get(1, {}).get("k", "") == "verdict"): l = ["verdict", "needle"]
		elif m < 3400 and randf() < 0.3: l = ["hush", "organ"] if m >= 2400 else l
		elif m > 9000 and randf() < 0.12: l = ["grinder"]
		if g.buy(id, l.pick_random()) != "": g.buy(id, "stub")
		return
	if (f.vest < 60.0 or not f.helm) and m >= 1000: g.buy(id, "helm"); return
	if f.vest < 60.0 and m >= 650: g.buy(id, "vest"); return
	if team == 1 and not f.kit and m >= 700: g.buy(id, "kit"); return
	if m >= 500 and f.nades.size() < 1 + lvl(): g.buy(id, Guns.NADES.pick_random()); return
	B[id].buy = 99.0
func _eye(p: Player) -> Vector3: return p.position + Vector3(0, p.eye * (0.62 if p.low_walk else 1.0), 0)
func _spot(id: int, p: Player, o: int, wide: float) -> bool:   # видит ли врага
	var q := g.body(o); if q == null: return false
	var e := _eye(p); var t := q.position + Vector3(0, 0.45 if q.low_walk else 0.62, 0); var v := t - e; if v.length() > 60.0 or (Basis(Vector3.UP, p.yaw) * Vector3.FORWARD).dot(Vector3(v.x, 0, v.z).normalized()) < wide: return false
	return (g.nades.sees(e, t) or g.nades.sees(e, t + Vector3(0, 0.25, 0))) and not g.nades.fogged(e, t)
func _live(id: int, p: Player, b: Dictionary, f: Dictionary, d: float) -> void:
	b.blind -= d; b.lt -= d; b.st -= d; b.rest -= d; b.nade -= d; b.duck -= d; b.fear -= d; b.wait -= d; b.scan -= d
	if b.scan <= 0.0:   # осмотреться
		b.scan = 0.12; var best := 0; var bl := 1e9
		if b.blind <= 0.0: for o: int in g.pub.alive: if g.foes(id, o) and _spot(id, p, o, 0.25 if o != b.tgt else -0.2): var l := p.position.distance_to(g.body(o).position) * (0.7 if o == b.tgt else 1.0); if l < bl: bl = l; best = o
		if best != b.tgt:
			if best: var calm: bool = g.side(id) == 1 and Vector2(p.velocity.x, p.velocity.z).length() < 0.6; b.see = 0.16 if calm else 0.0; var k: float = ERR[lvl()] * (0.55 if calm else 1.0); b.err = Vector2(randf_range(-k, k), randf_range(-k * 0.5, k * 0.5)); b.burst = 0
			elif b.tgt and g.body(b.tgt): b.lost = g.body(b.tgt).position; b.lt = 5.0
			b.tgt = best
		for o: int in g.pub.alive: if best == 0 and b.lt < 0.5 and g.foes(id, o): var q := g.body(o); if q and not q.low_walk and Vector2(q.velocity.x, q.velocity.z).length() > 3.3 and q.position.distance_to(p.position) < 6.0 + 2.0 * lvl(): b.lost = q.position; b.lt = 1.5
	if f.act in ["plant", "defuse"]:
		if b.tgt == 0 or (f.act == "defuse" and g.bomb().t < 6.0) or f.at < 1.2: p.wish = Vector2.ZERO; return
		g.work(id, false)
	if b.tgt: _fight(id, p, b, f, d)
	else: _go(id, p, b, f, d)
func _turn(p: Player, b: Dictionary, to: Vector3, d: float, sp: float) -> void:
	var v := to - _eye(p); if Vector2(v.x, v.z).length() < 0.05: return
	p.yaw = lerp_angle(p.yaw, atan2(-v.x, -v.z), 1.0 - exp(-sp * d)); p.pitch = lerpf(p.pitch, clampf(atan2(v.y, Vector2(v.x, v.z).length()), -1.2, 1.2), 1.0 - exp(-sp * d)); b.look = p.yaw
func _fight(id: int, p: Player, b: Dictionary, f: Dictionary, d: float) -> void:
	var o := g.body(b.tgt); if o == null: b.tgt = 0; return
	b.see += d; b.lost = o.position; var l := p.position.distance_to(o.position); var k: String = f.cur; var lv := lvl(); var now := g.clock
	var gun: Dictionary = f.inv.get(Guns.slot(k), {}) if Guns.is_gun(k) else {}; var w: Dictionary = Guns.ALL[k]
	if gun.is_empty() or (gun.mag <= 0 and gun.res <= 0 and f.act == ""):
		var bst := _arm(f)
		if bst != k: g.swap(id, bst); return
	elif gun.mag <= 0 and f.act == "" and Guns.slot(k) == 1 and 2 in f.inv and f.inv[2].mag > 0 and l < 14.0: g.swap(id, f.inv[2].k); return
	b.err = b.err * exp(-(1.6 + lv * 0.9) * d)
	var low: float = 0.45 if o.low_walk else 0.60; var head: bool = (id + b.n) % 10 < [1, 3, 5][lv]; var at := o.position + Vector3(0, low + (0.18 if head else 0.0), 0) + o.velocity * 0.03
	var e := _eye(p); var v := at - e; var kk: Vector2 = Guns.kick(k, f.idx) * float(HOLD[lv]) if Guns.is_gun(k) else Vector2.ZERO; var ty := atan2(-v.x, -v.z) + deg_to_rad(b.err.x + kk.x); var tp := atan2(v.y, Vector2(v.x, v.z).length()) + deg_to_rad(b.err.y - kk.y); var sp: float = [7.0, 10.0, 15.0][lv]
	p.yaw = lerp_angle(p.yaw, ty, 1.0 - exp(-sp * d)); p.pitch = lerpf(p.pitch, tp, 1.0 - exp(-sp * d)); b.look = p.yaw; var off := absf(angle_difference(p.yaw, ty)) + absf(p.pitch - tp)
	# ноги: шаг вбок между очередями, дробовик и нож идут вплотную
	if b.st <= 0.0: b.st = randf_range(0.5, 1.2); b.side = [-1.0, 1.0, 0.0].pick_random(); if lv > 0 and l > 7.0 and randf() < 0.18: b.duck = randf_range(0.6, 1.3)
	p.low_walk = b.duck > 0.0; var close: bool = k == "knife" or w.cat == "shotgun"; var shooting: bool = b.rest <= 0.0 and b.see > REACT[lv]; var go := Vector2.ZERO
	if k == "knife":
		go = Vector2(0, -1); if l < 1.15 and now >= f.next: g.stab(id, false, p.yaw)
	elif close and l > 4.0: go = Vector2(b.side * 0.4, -1)
	elif b.fear > 0.0 or not shooting: go = Vector2(b.side if b.side != 0.0 else 1.0, 0.0)
	elif w.cat == "smg" and l > 7.0: go = Vector2(b.side * 0.5, -0.8)
	elif l < 3.0: go = Vector2(b.side, 0.5)
	if f.act == "reload": go = Vector2(b.side if b.side != 0.0 else 1.0, 0.6)
	_step(p, go, b, d)
	if k == "knife" or not shooting: return
	var moving := Vector2(p.velocity.x, p.velocity.z).length(); if moving > 1.8 and l > 6.0 and not w.cat in ["smg", "shotgun"]: return
	if off > maxf(0.030, 0.17 / maxf(l, 1.0)) * (3.0 if w.cat == "shotgun" else 1.0) or now < f.next: return
	var zoom: int = 1 if w.get("scope", 0) > 0 and l > 5.0 else 0
	b.n += 1; if not g.shoot(id, k, e, p.yaw, p.pitch, f.idx, Guns.spread(k, f.idx, moving, p._air, p.low_walk, zoom), b.n, zoom): return
	b.burst += 1; var most: int = (30 if l < 6.0 else 9 if l < 13.0 else 4 if l < 24.0 else 2) if w.get("auto", false) else 1
	if b.burst >= most: b.burst = 0; b.rest = randf_range(0.18, 0.45) + 0.012 * l if w.get("auto", false) else float(w.gap) * randf_range(0.2, 0.8) + 0.006 * l + 0.05 * (2 - lv)
static func _arm(f: Dictionary) -> String:
	for s in [1, 2]: if s in f.inv and (f.inv[s].mag > 0 or f.inv[s].res > 0): return f.inv[s].k
	return "knife"
func _go(id: int, p: Player, b: Dictionary, f: Dictionary, d: float) -> void:   # врага не видно: дело по замыслу
	p.low_walk = false; var side := g.side(id); var bm := g.bomb(); var to: Vector3 = p.position; var walk := false; var face := Vector3.INF
	if f.act == "" and f.cur != "heart":
		var bst := _arm(f); if f.cur != bst and not f.cur in f.nades: g.swap(id, bst); return
		var q: Dictionary = f.inv.get(Guns.slot(f.cur), {}) if Guns.is_gun(f.cur) else {}; if q and q.mag < int(Guns.ALL[q.k].mag) * 0.55 and q.res > 0 and b.lt < 3.6: g.reload(id)
	if bm.st == "planted":
		var l := p.position.distance_to(bm.p)
		if side == 1:   # спасать: ближайший останавливает, остальные прикрывают
			to = bm.p; var first := true; for o: int in g.crew(1): if o != id and o in B and g.alive(o) and g.body(o).position.distance_to(bm.p) < l: first = false
			if l < 1.0 and (first or l < 0.6): p.wish = Vector2.ZERO; _turn(p, b, bm.p, d, 8.0); if f.act == "": g.work(id, true)
			if l < 1.0 and first: return
			if not first and l < 3.5: to = p.position; face = _ring(b, p)
		else:
			if b.get("post", "") != bm.site: b.post = bm.site; b.spot = _post(bm.p)
			to = b.spot; if p.position.distance_to(to) < 0.8: face = bm.p + Vector3(0, .5, 0)
	elif side == 0:
		var holder: int = bm.get("by", 0) if bm.st == "held" else 0; var site := mid(plan.site)
		if bm.st == "ground" and _closest(id, bm.p): to = bm.p
		elif plan.t < plan.go:   # сбор, потом бросок
			to = b.via; if p.position.distance_to(to) < 2.4: to = p.position; face = _ring(b, p)
			var up := g.crew(0).filter(func(o: int) -> bool: return g.alive(o)); if plan.t > 9.0 and up.all(func(o: int) -> bool: return not o in B or g.body(o).position.distance_to(B[o].via) < 3.0): plan.go = minf(plan.go, plan.t + 0.5)
		elif holder == id:
			if g.map().in_site(p.position) != "" and p.position.distance_to(b.get("pl", site)) < 1.0 or (g.map().in_site(p.position) != "" and g.left < 12.0):
				p.wish = Vector2.ZERO; if f.cur != "heart": g.swap(id, "heart")
				elif f.act in ["", "draw"]: g.work(id, true)
				return
			if not "pl" in b: b.pl = _in(plan.site)
			to = b.pl
		else:
			if not "spot2" in b: b.spot2 = _in(plan.site)
			to = b.spot2; if p.position.distance_to(to) < 0.9: face = _ring(b, p)
			if g.pub.team.get(holder, 0) == 0 and holder > 0 and g.body(holder) and g.map().in_site(g.body(holder).position) not in ["", plan.site]: plan.site = g.map().in_site(g.body(holder).position); b.erase("spot2")
	else:
		to = b.spot; if p.position.distance_to(to) < 0.7: face = b.face
		if b.lt > 2.0 and b.lost != Vector3.INF: var k := _near(b.lost); if b.lost.distance_to(mid(k)) < 13.0: plan.alarm = k
		var al: String = plan.get("alarm", ""); if al != "" and al != b.get("site", al) and id % 2 == 0 and plan.t > 12.0:   # на другой точке бой: большинство бежит туда
			if not "help" in b: b.help = _post(mid(al))
			to = b.help; if p.position.distance_to(to) < 0.9: face = _ring(b, p)
		if bm.st == "ground" and p.position.distance_to(bm.p) < 14.0 and plan.t > 20.0: to = _post(bm.p) if not "gs" in b else b.gs; b.gs = to
	if b.lt > 0.0 and b.lost != Vector3.INF:   # слышал или видел: смотрит туда, иногда идёт проверить
		face = b.lost + Vector3(0, .6, 0); if side == 1 and bm.st != "planted" and b.lost.distance_to(p.position) > 9.0 and b.lt < 1.5 and (id + b.n) % 3 == 0: to = b.lost
		elif bm.st != "planted" and b.lost.distance_to(p.position) < 12.0 and side == 0 and plan.t < plan.go: to = p.position
		walk = b.lost.distance_to(p.position) < 9.0 and bm.st != "planted"
	if b.nade <= 0.0 and f.nades and f.act == "" and f.cur != "heart": b.nade = 0.7; if _throw(id, p, b, f): return
	if not _walk(p, b, to, d, face, walk) and face == Vector3.INF: face = _ring(b, p)
	if face != Vector3.INF: _turn(p, b, face, d, 5.5)
func _closest(id: int, at: Vector3) -> bool: var l := g.body(id).position.distance_to(at); return not g.crew(0).any(func(o: int) -> bool: return o != id and o in B and g.alive(o) and g.body(o).position.distance_to(at) < l)
func _ring(b: Dictionary, p: Player) -> Vector3:   # оглядываться: туда, где дальше видно
	if g.clock > b.lk:
		b.lk = g.clock + randf_range(1.2, 2.8); var best := -1.0; var sp := g.play.get_world_3d().direct_space_state; var e := _eye(p)
		for i in 6: var a := randf() * TAU; var v := Vector3(sin(a), 0, cos(a)); var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(e, e + v * 20.0, 1)); var l: float = e.distance_to(h.position) if h else 20.0; l *= randf_range(0.6, 1.0); if l > best: best = l; b.eyeat = e + v * 6.0
	return b.get("eyeat", p.position + Vector3.FORWARD * 3.0)
func _in(k: String) -> Vector3:   # случайное проходимое место на точке
	var q: Array = g.map().info.site[k]; var n := g.map().graph(); var l := []; for i: int in n.get_point_ids(): var v := n.get_point_position(i); if v.x > q[0] + .3 and v.x < q[2] - .3 and v.z > q[1] + .3 and v.z < q[3] - .3: l.append(v)
	return l.pick_random() if l else mid(k)
func _post(at: Vector3) -> Vector3:   # откуда сторожить Сердце: видно, но не вплотную
	var n := g.map().graph(); var ids := n.get_point_ids(); for i in 60: var v := n.get_point_position(ids[randi() % ids.size()]); var l := v.distance_to(at); if l > 3.5 and l < 11.0 and g.nades.sees(v + Vector3(0, .8, 0), at + Vector3(0, .5, 0)): return v
	return at
func _throw(id: int, p: Player, b: Dictionary, f: Dictionary) -> bool:
	var k: String = f.nades[0]; var t := Vector3.INF; var bm := g.bomb(); var e := _eye(p)
	if b.lt > 0.5 and k in ["frag", "fire", "flash"] and b.lost != Vector3.INF: t = b.lost
	elif g.side(id) == 0 and plan.t > plan.go - 2.0 and k in ["smoke", "flash"] and bm.st != "planted": t = mid(plan.site)
	elif g.side(id) == 0 and bm.st == "planted" and k in ["smoke", "fire"] and bm.t < 25.0: t = bm.p
	if t == Vector3.INF: return false
	var v := t - e; var l := Vector2(v.x, v.z).length(); if l < 5.5 or l > 16.0: return false
	for o: int in g.crew(g.side(id)): if o != id and g.alive(o) and g.body(o).position.distance_to(t) < 3.5 and k != "smoke": return false
	var fl := Vector3(v.x, 0, v.z).normalized(); var s := 11.5; var tm := l / s; var from := e + fl * 0.3; var up := (v.y + 6.5 * tm * tm) / tm   # падает как в nades: 13 м/с²
	if not g.nades.sees(from, from + fl * minf(l * 0.5, 4.0) + Vector3(0, minf(up * tm * 0.5, 2.0), 0)): return false
	p.yaw = atan2(-fl.x, -fl.z); g.toss(id, k, from, fl * s * 0.92 + Vector3(0, up, 0)); b.nade = randf_range(4.0, 9.0); return true
func _step(p: Player, v: Vector2, b: Dictionary, _d: float) -> void:   # шаг в своих осях, но не с моста и не в стену
	if v == Vector2.ZERO: p.wish = v; return
	var w := Basis(Vector3.UP, p.yaw) * Vector3(v.x, 0, v.y).normalized(); var n := g.map().graph(); var at := p.position + w * 0.7; var c := n.get_closest_position_in_segment(at); if Vector2(c.x - at.x, c.z - at.z).length() > 0.45 or absf(c.y - p.position.y) > 0.6: b.side = -b.side; b.st = 0.5; p.wish = Vector2.ZERO; return
	p.dash_run = false; p.wish = v.limit_length(1.0)
func _walk(p: Player, b: Dictionary, to: Vector3, d: float, face: Vector3, quiet: bool) -> bool:
	b.re -= d; if to.distance_to(p.position) < 0.5: p.wish = Vector2.ZERO; b.path = PackedVector3Array(); return false
	if b.to.distance_to(to) > 0.9 or b.path.is_empty() or b.re <= 0.0: b.to = to; b.path = _route(p.position, to); b.i = 1; b.re = randf_range(2.5, 4.0)
	if b.path.is_empty(): p.wish = Vector2.ZERO; return false
	while b.i < b.path.size() - 1 and Vector2(b.path[b.i].x - p.position.x, b.path[b.i].z - p.position.z).length() < (0.62 if absf(b.path[b.i + 1].y - p.position.y) < 0.08 and absf(b.path[b.i].y - p.position.y) < 0.08 else 0.24): b.i += 1   # на лестнице углы не режем
	var a: Vector3 = b.path[mini(b.i, b.path.size() - 1)]; var v := a - p.position; v.y = 0.0; if v.length() < 0.25 and b.i >= b.path.size() - 1: p.wish = Vector2.ZERO; return false
	v = v.normalized(); for o: int in g.pub.alive: var q := g.body(o); if q and q != p: var s := p.position - q.position; s.y = 0.0; if s.length() < 0.75 and s.length() > 0.01: v += s.normalized() * (0.75 - s.length()) * 1.4 + Vector3(v.z, 0, -v.x) * 0.35
	b.jam += d; if b.jam > 0.7: b.jam = 0.0; if p.position.distance_to(b.was) < 0.25: b.slip = 0.45; b.sd = [-1.0, 1.0].pick_random(); b.re = 0.0; b.jams = b.get("jams", 0) + 1; g.S.stat.jam = g.S.stat.get("jam", 0) + 1; if OS.has_feature("editor") and b.jams > 2: print("ЗАСТРЯЛ ", p.position.snapped(Vector3.ONE * 0.1), " шаг ", a.snapped(Vector3.ONE * 0.1), " цель ", to.snapped(Vector3.ONE * 0.1), " v ", v.snapped(Vector3.ONE * 0.1), " wish ", p.wish)
	if b.jam == 0.0: b.was = p.position
	b.slip = b.get("slip", 0.0) - d; if b.slip > 0.0: v = Vector3(v.z, 0, -v.x) * b.sd + v * 0.3
	if face == Vector3.INF: var k: int = mini(b.i + 5, b.path.size() - 1); var t: Vector3 = b.path[k] + Vector3(0, 0.82, 0); if Vector2(t.x - p.position.x, t.z - p.position.z).length() > 0.6: _turn(p, b, t, d, 7.0)
	var lv := Basis(Vector3.UP, p.yaw).inverse() * v; p.dash_run = quiet; p.wish = Vector2(lv.x, lv.z).limit_length(1.0); return true
