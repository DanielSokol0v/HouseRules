class_name SlasherBrain extends Node
# боты «Маньяка»: думают только у хозяина, ходят по сетке. Умеют играть за обе стороны
var d: Slasher
var stucks := 0
var seen := {}               # вещи, которые боты уже видели, и осмотренные места
var been := {}
var nav: Nav
var B := {}                  # id -> что в голове
var auto := false            # для проверок: за людей у этой машины тоже играет бот
func fresh() -> void:
	B = {}; _pal = {}; _pc = {}; stucks = 0; seen = {}; been = {}; var c := d.camp(); nav = Nav.make(Rect2(-47, -34, 94, 82), c.boxes, c.trunks)
var _pal := {}               # заслон: лежит или сломан
var _pc := {}                # какие клетки он занял
func _wallpal(i: int, v: bool) -> void:
	if not v:
		for c: Vector2i in _pc.get(i, []): nav.g.set_point_solid(c, false)
		return
	var q: Dictionary = d.camp().pals[i]; var l := []; var x := Basis(Vector3.UP, q.yaw) * Vector3(1, 0, 0); for s in range(-9, 10): for z in [-0.3, 0.0, 0.3]: var c := nav.cell(q.p + x * (s * 0.16) + Basis(Vector3.UP, q.yaw) * Vector3(0, 0, z)); if nav.g.is_in_boundsv(c) and not nav.g.is_point_solid(c): nav.g.set_point_solid(c, true); l.append(c)
	_pc[i] = l
var _blk := []
func block(w: Array, v: bool) -> void:   # глыбы громилы на сетке
	if nav == null: return
	for c: Vector2i in _blk: nav.g.set_point_solid(c, false)
	_blk = []; if not v: return
	var x := Basis(Vector3.UP, w[1]) * Vector3(1, 0, 0); var z := Basis(Vector3.UP, w[1]) * Vector3(0, 0, 1)
	for s in range(-10, 11): for t in range(-3, 4): var c := nav.cell(w[0] + x * (s * 0.16) + z * (t * 0.25)); if nav.g.is_in_boundsv(c) and not nav.g.is_point_solid(c): nav.g.set_point_solid(c, true); _blk.append(c)
func hurt(id: int) -> void: if id in B: B[id].scare = 7.0
func _physics_process(dt: float) -> void:
	if d == null or d.phase != "play" or not multiplayer.is_server() or nav == null: return
	for i: int in d.pub.pals: if d.pub.pals[i] != _pal.get(i, 0): _pal[i] = d.pub.pals[i]; _wallpal(i, d.pub.pals[i] == 1)
	for id: int in d.pub.bots: if id in d.folk and is_instance_valid(d.folk[id]): _think(id, dt)
func play_me(dt: float) -> void:   # проверки: человек управляется ботом
	if nav == null: var c := d.camp(); nav = Nav.make(Rect2(-47, -34, 94, 82), c.boxes, c.trunks)
	_think(Net.me(), dt)
func _want(id: int, do: String, k: int) -> void:
	if id < 0: d.wish(id, do, k)
	else: d._wish.rpc_id(1, do, k)
func _think(id: int, dt: float) -> void:
	if not id in B: B[id] = {"path": PackedVector3Array(), "i": 0, "goal": Vector3.INF, "re": 0.0, "stuck": 0.0, "last": Vector3.ZERO, "scare": 0.0, "seen": Vector3.INF, "lost": 0.0, "wait": randf() * 1.5, "plan": "", "cool": 0.0, "dash": 8.0, "slow": 0.0, "patrol": 0, "hide": 0.0, "fast": 0.0, "act": 0.0, "bad": {}}
	var b: Dictionary = B[id]; var p: Player = d.folk[id]; b.act = maxf(0.0, b.act - dt); b.fast = maxf(0.0, b.fast - dt); b.slow = maxf(0.0, b.slow - dt); b.cool = maxf(0.0, b.cool - dt); b.dash = maxf(0.0, b.dash - dt)
	if id == d.killer(): _killer(id, b, p, dt)
	else: _runner(id, b, p, dt)
	p.yaw = p.yaw
func _busy(id: int) -> bool: return id in d.jobs
func _go(id: int, b: Dictionary, p: Player, to: Vector3, dt: float, run := true, stop := 0.5) -> bool:   # идти к точке; true когда пришли
	if Slasher.flat(p.position, to) < stop: p.wish = Vector2.ZERO; return true
	b.re -= dt; if b.goal.distance_to(to) > 1.2 or b.re <= 0.0 or b.i >= b.path.size(): b.goal = to; b.re = 1.2 + randf() * 0.5; b.path = nav.path(p.position, to); b.i = 0
	if b.path.is_empty(): p.wish = Vector2.ZERO; return Slasher.flat(p.position, to) < 2.4
	while b.i < b.path.size() - 1 and Slasher.flat(p.position, b.path[b.i]) < 0.42: b.i += 1
	var q: Vector3 = b.path[b.i]; if b.i >= b.path.size() - 1 and Slasher.flat(p.position, q) < 0.4: p.wish = Vector2.ZERO; return true
	var g := q - p.position; var y := atan2(-g.x, -g.z); p.yaw = lerp_angle(p.yaw, y, 1.0 - exp(-10.0 * dt)); p.wish = Vector2(0, -1) if absf(angle_difference(p.yaw, y)) < 0.9 else Vector2(0, -0.25); p.dash_run = run
	b.stuck += dt
	if b.stuck > 0.5:
		b.stuck = 0.0
		if b.last.distance_to(p.position) < 0.18 and not _busy(id):
			b.jam = int(b.get("jam", 0)) + 1; b.re = 0.0; if b.jam > 2: p.wish = Vector2(randf_range(-1, 1), randf_range(-1, 1)); b.path = PackedVector3Array(); stucks += 1; _unjam(id, p)
		else: b.jam = 0
		b.last = p.position
	return false
func _unjam(_id: int, p: Player) -> void: var c := nav.near(p.position); if c.x >= 0: var q := nav.pos(c); if Slasher.flat(q, p.position) < 0.9: p.position += (q - p.position) * Vector3(0.5, 0, 0.5)
func _door(id: int, p: Player) -> bool:   # закрытая дверь на пути
	for i: int in d.pub.doors: if d.pub.doors[i] == 1 and Slasher.flat(p.position, d.camp().leaves[i].p) < 1.15: _want(id, "kick" if id == d.killer() else "door", i); return true
	return false
func _killer(id: int, b: Dictionary, p: Player, dt: float) -> void:
	var c := d.camp(); var K := d.K(); p.rate = (K.wipe_k if b.slow > 0.0 else 1.0) * (1.0 + K.bonus * smoothstep(3.0, 14.0, b.lost)); p.push = Vector3.ZERO
	if p.stun > 0.0 or _busy(id): p.wish = Vector2.ZERO; return
	var ho := 0
	for r: int in d.runners():
		if d.st(r) == Life.CARRY: ho = r
	if ho:
		p.rate *= K.carry_k; var bi := -1; var bl := 1e9; for i in c.cages.size(): if not i in d.pub.cage: var l := Slasher.flat(p.position, c.cages[i].p); if l < bl: bl = l; bi = i
		if bi < 0: _want(id, "put", 0); return
		var at: Vector3 = c.cages[bi].p + Basis(Vector3.UP, c.cages[bi].yaw) * Vector3(0, 0, 1.9); if _go(id, b, p, at, dt, true, 1.0) and b.act <= 0.0: b.act = 0.4; _want(id, "cage", bi)
		_door(id, p); return
	var t := 0; var tl := 1e9   # кого вижу
	for r: int in d.runners():
		if not d.able(r) or not r in d.folk or r in d.pub.hid or r in d.pub.car or r in d.pub.boat: continue
		var g := d.pos(r) - p.position; var l := g.length(); var f := Basis(Vector3.UP, p.yaw) * Vector3.FORWARD; var far := 24.0 if not d.folk[r].low_walk else 8.0
		if l < far and l < tl and (l < 3.0 or f.dot(g.normalized()) > 0.1) and (l < 1.5 or not d.wall(p.position, d.pos(r))): t = r; tl = l
	if t: b.seen = d.pos(t); b.tm = 4.0; b.lost = minf(14.0, b.lost + dt); b.who = t
	else: b.lost = maxf(0.0, b.lost - dt)
	for r: int in d.runners():
		if d.st(r) == Life.DOWN and (t == 0 or Slasher.flat(p.position, d.pos(r)) < 3.5): if _go(id, b, p, d.pos(r), dt, true, 1.3) and b.act <= 0.0: b.act = 0.3; _want(id, "lift", r)
		if d.st(r) == Life.DOWN and t == 0: _door(id, p); return
	if t:
		var g: Vector3 = d.pos(t) + d.folk[t].velocity * 0.18 - p.position; var y := atan2(-g.x, -g.z)
		if tl < K.reach - 0.3 and b.cool <= 0.0 and not d.pub.veil: p.yaw = y; b.cool = K.cool; b.hit = K.wind; if p.body is Butcher: (p.body as Butcher).chop(K.wind)
		if d.pub.kind == "butcher" and tl > 3.5 and tl < 8.0 and b.dash <= 0.0 and b.slow <= 0.0 and absf(angle_difference(p.yaw, y)) < 0.35: b.dash = K.dash_cool; b.run = K.dash_t; if p.body is Butcher: (p.body as Butcher).act("dash", K.dash_t)
	p.rate *= d.pw.pace() if p.mine else 1.2 if d.pub.veil else 0.86 if d.S and d.S.pw.load > 0.0 else 1.0
	if b.get("hit", -1.0) < 0.0 and d.pw.bot(id, b, p, t, tl, dt): return
	if b.get("run", 0.0) > 0.0: b.run -= dt; p.push = Basis(Vector3.UP, p.yaw) * Vector3.FORWARD * float(K.dash); if b.run <= 0.0: b.slow = K.dash_after
	if b.get("hit", -1.0) >= 0.0:
		b.hit -= dt
		if b.hit < 0.0:
			if id < 0: d.strike(id, p.position, p.yaw)
			else: d._strike.rpc_id(1, p.position, p.yaw)
			b.slow = K.wipe if t and tl < 2.0 else K.miss
	for i: int in d.pub.pals: if d.pub.pals[i] == 1 and Slasher.flat(p.position, c.pals[i].p) < 1.7 and t: _want(id, "smash", i); return
	if _door(id, p): return
	if t:
		if tl < 2.2 and not d.wall(p.position, d.pos(t)): var g := d.pos(t) - p.position; p.yaw = lerp_angle(p.yaw, atan2(-g.x, -g.z), 1.0 - exp(-12.0 * dt)); p.wish = Vector2(0, -1) if tl > 0.9 else Vector2.ZERO; p.dash_run = true
		else: _go(id, b, p, d.pos(t), dt, true, 0.6)
		return
	b.tm = maxf(0.0, b.get("tm", 0.0) - dt)
	if b.seen != Vector3.INF:
		if _go(id, b, p, b.seen, dt, true, 1.2) or b.tm <= 0.0:   # потерял: смотрит шкафы рядом
			b.seen = Vector3.INF; b.peek = -1; for i in c.hides.size(): if Slasher.flat(p.position, c.hides[i].p) < 7.0 and randf() < 0.45: b.peek = i
		return
	if int(b.get("peek", -1)) >= 0:
		var h: Dictionary = c.hides[b.peek]; if _go(id, b, p, h.p + Basis(Vector3.UP, h.yaw) * Vector3(0, 0, 1.1), dt, true, 0.8): _want(id, "peek", b.peek); b.peek = -1
		return
	var nz: Dictionary = d.S.noise.best(p.position) if d.S else {}; if nz and nz.by != id: b.ear = nz.p; b.et = 9.0
	b.et = maxf(0.0, b.get("et", 0.0) - dt)
	if b.et > 0.0:
		if _go(id, b, p, b.ear, dt, true, 2.0): b.et = 0.0; p.yaw += dt * 3.0
		return
	var pt: Array = [c.car.position + Vector3(-3.0, 0, 0), Vector3(-10, 0, 4), Vector3(24, 0, 1), Vector3(6, 0, -22), Vector3(-25, 0, -12), Vector3(19, 0, -10), Vector3(17, 0, 16), Vector3(-6, 0, -16)]; if d.pub.cage: pt = d.pub.cage.keys().map(func(i: int) -> Vector3: return c.cages[i].p + Vector3(3 + i % 3, 0, 4)) + [pt[randi() % 8]]
	if b.wait > 0.0: b.wait -= dt; p.wish = Vector2.ZERO; p.yaw += dt * 1.6; return
	if _go(id, b, p, pt[b.patrol % pt.size()], dt, true, 1.6): b.patrol = randi() % 97; b.wait = randf_range(0.6, 2.0)
func _runner(id: int, b: Dictionary, p: Player, dt: float) -> void:
	var c := d.camp(); var s: int = d.st(id); var K: Player = d.folk.get(d.killer()); var R: Dictionary = Killers.RUNNER; b.scare = maxf(0.0, b.scare - dt); p.low_walk = false; var inv: Array = d.pub.inv.get(id, ["", ""])
	p.rate = (R.hurt_k if s == Life.HURT else R.crawl / R.walk if s == Life.DOWN else 1.0) * (R.part_k if inv[0] in ["wheel", "battery", "canister"] else 1.0) * (R.boost if b.scare > 7.0 - R.boost_t else 1.0)
	if not s in [Life.OK, Life.HURT] or id in d.pub.snared or id in d.pub.car or id in d.pub.boat or K == null: p.wish = Vector2.ZERO; return
	var kp := K.position; var gp := d.pw.ghost_at(); var gh: bool = gp.distance_to(p.position) < 14.0 and gp.distance_to(p.position) < kp.distance_to(p.position); if gh: kp = gp   # обман работает и на ботов
	var kl := kp.distance_to(p.position); var see := kl < (4.5 if d.pub.veil and not gh else 17.0) and not d.wall(kp, p.position); if see and (kl < 10.0 or b.scare > 0.0): b.scare = maxf(b.scare, 3.0)
	if id in d.pub.hid:
		p.wish = Vector2.ZERO; b.hide -= dt; if b.hide <= 0.0 and kl > 9.0: _want(id, "unhide", 0)
		return
	if b.scare > 0.0:   # бежать
		if _busy(id):
			if id < 0: d.S.jobs.stop(id); d._all(&"_busy", [id, "", 0.0])
			else: d._stop.rpc_id(1)
		for i in c.pals.size():
			var z: int = d.pub.pals.get(i, 0); var pl := Slasher.flat(p.position, c.pals[i].p); if pl < 1.5 and z == 0 and kl < 5.0 and b.act <= 0.0: b.act = 1.0; _want(id, "fell", i); return
			elif pl < 1.4 and z == 1 and b.act <= 0.0: b.act = 1.5; _want(id, "hurdle", i); return
		if not see and kl > 9.0 and b.act <= 0.0: for i in c.hides.size(): if Slasher.flat(p.position, c.hides[i].p) < 2.0 and not i in d.pub.hid.values(): b.hide = randf_range(6.0, 12.0); b.act = 1.0; _want(id, "hide", i); return
		b.fl = b.get("fl", 0.0) - dt
		if b.fl <= 0.0 or b.get("to", Vector3.INF) == Vector3.INF or Slasher.flat(p.position, b.to) < 2.0:
			b.fl = 2.2; var best := -1e9
			for i in 14:
				var a := randf() * TAU; var q := p.position + Vector3(sin(a), 0, cos(a)) * randf_range(9.0, 20.0); q.x = clampf(q.x, -44, 44); q.z = clampf(q.z, -30, 41); if not nav.open(q): continue
				var v := q.distance_to(kp) - 5.0 * maxf(0.0, (q - p.position).normalized().dot((kp - p.position).normalized())) * 3.0; if v > best: best = v; b.to = q
		_go(id, b, p, b.get("to", p.position), dt, true); _door(id, p); return
	if _busy(id): p.wish = Vector2.ZERO; return
	if kl < 20.0 and not see and s == Life.OK: p.low_walk = kl < 12.0
	if b.act > 0.0: p.wish = Vector2.ZERO; return
	# помощь
	if inv[1] == "medkit" and s == Life.HURT: b.act = 0.5; _want(id, "tool", 0); return
	var best := 1e9; var hp := 0; var how := ""
	for r: int in d.runners():
		if r == id or not r in d.folk: continue
		var rs := d.st(r); var l := Slasher.flat(p.position, d.pos(r)); if _taken(id, "aid", r): continue
		if r in d.pub.snared and l < minf(best, 25.0) and kl > 6.0: best = l; hp = r; how = "untrap"
		elif rs == Life.CAGE and l < best: best = l; hp = r; how = "save"
		elif rs == Life.DOWN and kl > 7.0 and l < minf(best, 40.0): best = l; hp = r; how = "raise"
		elif rs == Life.HURT and l < minf(best, 7.0) and not r in d.pub.hid: best = l; hp = r; how = "heal"
	if hp and (how != "save" or d.pos(hp).distance_to(kp) > 7.0):
		b.plan = "aid"; b.on = hp; if _go(id, b, p, d.pos(hp) if how != "save" else _cage_front(hp), dt, true, 1.3 if how != "save" else 0.8): b.act = 0.35; _want(id, how, hp)
		_door(id, p); return
	b.plan = ""
	if d.pub.gate >= 1.0: _reach(id, b, p, c.car.position, "ride", dt); return
	if d.pub.eng >= 1.0: _reach(id, b, p, c.lever.position, "lever", dt); return
	var done: bool = d.pub.need.keys().all(func(q: String) -> bool: return d.pub.got[q] >= d.pub.need[q])
	if inv[0] != "" and d.pub.got[inv[0]] < d.pub.need[inv[0]]: _reach(id, b, p, c.car.position, "fit", dt); return
	if done: _reach(id, b, p, c.car.position, "crank", dt); return
	var sp: Array = c.spots.floor + c.spots.top   # что вокруг видно, то и знает
	for i in sp.size(): if not i in been and Slasher.flat(p.position, sp[i]) < 3.2: been[i] = true
	for i: int in d.pub.items: if not i in seen: var v: Vector3 = d.pub.items[i][1]; if Slasher.flat(p.position, v) < 5.0 and not d.wall(p.position, v): seen[i] = true
	var bi := -1; best = 1e9
	for i: int in d.pub.items:
		var it: Array = d.pub.items[i]; if not it[0] in Slasher.PARTS or not i in seen or _taken(id, "item", i) or i in b.bad: continue
		var have: int = d.pub.got[it[0]]; for r: int in d.pub.inv: if r != id and d.pub.inv[r][0] == it[0]: have += 1
		if have >= d.pub.need[it[0]]: continue
		var l := Slasher.flat(p.position, it[1]); if l < best: best = l; bi = i
	if bi >= 0:
		b.plan = "item"; b.on = bi; b.tt = b.get("tt", 0.0) + dt; if b.tt > 40.0: b.bad[bi] = true; b.tt = 0.0
		if _go(id, b, p, d.pub.items[bi][1], dt, kl > 22.0 or true, 1.1): b.act = 0.7; b.tt = 0.0; _want(id, "take", bi)
		_door(id, p); return
	if b.get("spot", -1) < 0 or b.spot in been:   # искать: ближнее неосмотренное место, не то же, что у других
		b.spot = -1; best = 1e9
		for i in sp.size():
			if i in been or _taken(id, "seek", i): continue
			var l := Slasher.flat(p.position, sp[i]) * randf_range(0.7, 1.5); if l < best: best = l; b.spot = i
		b.st = 0.0
	if b.spot >= 0:
		b.plan = "seek"; b.on = b.spot; b.st += dt; if _go(id, b, p, sp[b.spot], dt, true, 1.4) or b.st > 25.0: been[b.spot] = true; b.act = randf_range(0.5, 1.6)
		_door(id, p); return
	_go(id, b, p, Vector3(sin(id * 2.3 + d.left * 0.05) * 14.0, 0, 6 + cos(id * 1.7 + d.left * 0.05) * 14.0), dt, false, 1.5); _door(id, p)
func _cage_front(r: int) -> Vector3:
	var c := d.camp(); for i: int in d.pub.cage: if d.pub.cage[i] == r: return c.cages[i].p + Basis(Vector3.UP, c.cages[i].yaw) * Vector3(0, 0, 1.5)
	return d.pos(r)
func _taken(id: int, plan: String, k: int) -> bool:
	for o: int in B: if o != id and B[o].plan == plan and B[o].get("on", -1) == k and d.able(o): return true
	return false
func _reach(id: int, b: Dictionary, p: Player, at: Vector3, do: String, dt: float) -> void:
	var n := B.keys().find(id); var a := n * 1.3; var to := at + (Vector3(sin(a) * 1.8, 0, cos(a) * 3.0) if do != "lever" else Vector3(0.0, 0, -1.0)); if _go(id, b, p, to, dt, true, 0.9) or Slasher.flat(p.position, at) < (3.2 if do != "lever" else 1.6): p.wish = Vector2.ZERO; b.act = 0.5; _want(id, do, 0)
	_door(id, p)
