class_name FrayMind extends RefCounted
# головы врагов, только у хозяина: кого бить, как обойти, когда замахнуться. Замах виден всем заранее, от него можно уйти
# дальность удара, скорость, замах, перерыв, держит дистанцию
const WAY := {"moth": [1.5, 3.6, 0.55, 2.4, 0], "shroom": [1.6, 2.0, 0.75, 2.8, 0], "spool": [1.6, 2.8, 0.6, 2.6, 0], "scis": [1.7, 3.1, 0.55, 2.4, 0], "wolf": [1.7, 4.2, 0.5, 2.3, 0], "dummy": [1.8, 1.9, 0.8, 2.8, 0], "slime": [1.5, 1.8, 0.7, 2.6, 0], "pin": [7.5, 2.0, 0.8, 2.9, 5.0], "sheet": [1.7, 2.8, 0.65, 2.6, 0], "bog": [2.0, 1.5, 0.95, 3.0, 0], "sock": [2.0, 2.4, 0.65, 2.6, 0], "mimic": [1.7, 2.6, 0.6, 2.4, 0],
	"queen": [2.3, 3.0, 0.8, 1.9, 0], "tailor": [2.3, 2.7, 0.75, 1.8, 0], "drag": [2.8, 2.2, 0.9, 2.0, 0], "clown": [2.4, 3.2, 0.7, 1.7, 0]}
# особый приём: где бьёт (cone перед собой, self вокруг, spot под цель, each под каждого, "" без места), размер, половина угла, дальность, замах
const ZONE := {"dust": ["cone", 3.6, 0.6, 3.2, 0.8], "goo": ["spot", 1.6, 0, 8.0, 1.0], "spore": ["self", 3.0, 0, 2.6, 1.0], "web": ["spot", 1.4, 0, 9.0, 0.95], "vines": ["spot", 2.0, 0, 8.0, 1.1], "snip": ["cone", 2.8, 0.7, 2.4, 0.7], "howl": ["", 0, 0, 14.0, 0.9], "guard": ["", 0, 0, 9.0, 0.4], "pins": ["cone", 7.0, 0.42, 7.0, 1.0], "fear": ["self", 3.4, 0, 3.0, 0.9], "choke": ["cone", 2.6, 0.5, 2.2, 0.7], "gulp": ["cone", 3.0, 0.6, 2.6, 0.9], "storm": ["cone", 7.5, 0.55, 7.0, 1.15], "cutall": ["self", 4.0, 0, 3.6, 1.1], "flame": ["cone", 7.5, 0.45, 7.0, 1.2], "cheat": ["each", 1.5, 0, 14.0, 1.15]}
var g: Fray
var B: Array = []            # p yaw cool wind sp to prey keep zone side
func born(p: Vector3, yaw: float) -> void: B.append({"p": p, "yaw": yaw, "cool": randf_range(0.5, 2.2), "wind": -1.0, "sp": "", "prey": 0, "keep": 0.0, "t": 0.0, "left": 1, "zone": [], "side": 1.0 if randf() < 0.5 else -1.0, "aim": p})
func floor_(p: Vector3) -> Vector3: return Vector3(p.x, g.F().get("at", Transform3D(Basis(), p)).origin.y if p.y < -50.0 else g.d.land().high(p.x, p.z), p.z)
func room(p: Vector3) -> Vector3:   # ближайшее свободное место: не в стене и не в дереве
	var sp := g.d.land().get_world_3d().direct_space_state; var q := PhysicsShapeQueryParameters3D.new(); var s := SphereShape3D.new(); s.radius = 0.42; q.shape = s; q.collision_mask = 1; var c: Vector3 = g.d.pub.fray.at.origin
	for k in 24:
		var o := p + Vector3(sin(k * 2.4), 0, cos(k * 2.4)) * 0.32 * k * 0.6; o = floor_(o); q.transform.origin = o + Vector3(0, 0.75, 0)
		if sp.intersect_shape(q, 1).is_empty() and sp.intersect_ray(PhysicsRayQueryParameters3D.create(c + Vector3(0, 0.9, 0), o + Vector3(0, 0.9, 0), 1)).is_empty(): return o
	return floor_(c)
func back(i: int, id: int) -> bool:   # со спины, занят другим или спит
	var b: Dictionary = B[i]; var s: Dictionary = g.F().foes[i].st; var v := g.d.pos(id) - (b.p as Vector3); return s.has("sleep") or s.has("stun") or (b.prey != id and b.prey != 0) or absf(angle_difference(atan2(-v.x, -v.z), b.yaw)) > 1.7
func _prey(i: int, W: Array) -> int:
	var T := W.filter(func(o: int) -> bool: return g.st(o).has("taunt")); if T: return T.pick_random()
	var p: Vector3 = B[i].p; var b := 0; var bv := 1e9
	for o: int in W:
		var v := g.d.pos(o).distance_to(p) + randf() * 4.0; for q: Dictionary in B: if q.prey == o: v += 1.6   # не все на одного
		if randf() < [0.0, 0.2, 0.45][int(g.d.pub.opt.diff)]: v -= 5.0 * (1.0 - float(g.d.hero(o).hp) / g.d.most(o))
		if v < bv: bv = v; b = o
	return b
var order: Array = []        # кто из врагов ещё не ходил
var now: Array = []          # кто ходит прямо сейчас
var _gap := 0.0
func start() -> void: order = g.alive(); now = []; _gap = 0.9; for b: Dictionary in B: b.wind = -1.0
func turn(dt: float) -> bool:   # ход врагов: по одному, большая толпа парами и тройками. true, когда все отходили
	var f := g.F(); _gap -= dt; if _gap > 0.0: return false
	while order and now.size() < 1 + int(g.alive().size() > 4) + int(g.alive().size() > 7):
		var i: int = order.pop_front(); var q: Dictionary = f.foes[i]; if q.hp <= 0: continue
		if q.st.has("stun") or q.st.has("sleep"): g._fire({"by": -1 - i, "act": "stop", "hits": [], "sk": "", "log": "%s пропускает ход: %s" % [Tale.FOES[q.k].n, "спит" if q.st.has("sleep") else "не может двинуться"]}); _gap = 0.5; return false
		var b: Dictionary = B[i]; b.t = 3.6; b.keep = 0.0; b.sp = "?" if randf() < float(Tale.FOES[q.k].ch) * 1.3 else ""; b.left = 2 if Tale.FOES[q.k].get("boss", false) and (f.half or f.who.size() > 2) else 1; now.append(i)
	if now.is_empty(): return order.is_empty()
	for i: int in now.duplicate():
		_go(i, dt); if f != g.F() or not g.live(): return false
	return false
func _rest(i: int) -> void:
	var b: Dictionary = B[i]; b.left -= 1; b.wind = -1.0; if b.left > 0 and g.F().foes[i].hp > 0: b.t = 3.4; b.keep = 0.0; b.sp = "?" if randf() < 0.5 else ""
	else: now.erase(i)
	_gap = 0.75
func _go(i: int, dt: float) -> void:
	var f := g.F(); var W := g.ours(); var q: Dictionary = f.foes[i]; if W.is_empty(): return
	if q.hp <= 0 or q.st.has("stun"): B[i].left = 1; _rest(i); return
	var b: Dictionary = B[i]; var way: Array = WAY[q.k]; var T: Dictionary = Tale.FOES[q.k]; var boss: bool = T.get("boss", false); b.t -= dt
	if b.keep <= 0.0 or not b.prey in W: b.prey = _prey(i, W); b.keep = 9.0
	var tp := g.d.pos(b.prey); var v: Vector3 = tp - b.p; v.y = 0.0; var l := v.length() - Fray.fat(q.k) * 0.5; var face := atan2(-v.x, -v.z)
	if b.wind >= 0.0:
		b.wind -= dt; if b.wind > 0.25 and b.zone.is_empty(): b.yaw = lerp_angle(b.yaw, face, 1.0 - exp(-7.0 * dt)); b.aim = tp
		if b.wind < 0.0:
			strike(i); if f == g.F() and g.live(): _rest(i)
		return
	b.yaw = lerp_angle(b.yaw, face, 1.0 - exp(-9.0 * dt))
	if boss and not f.half and q.hp * 2 <= q.max: _call(i, T); _rest(i); return
	var z: Array = ZONE[T.sp]; var sec := 0.0; b.zone = []; if b.sp == "?" and b.t < 1.4: b.sp = ""
	if b.sp == "?" and l < float(z[3]): sec = float(z[4]) + 0.25; b.sp = T.sp; b.yaw = face; b.zone = _zones(z, b, tp, W)
	elif b.sp == "" and l < float(way[0]) and (way[4] <= 0.0 or g.see(-1 - i, b.prey)): sec = float(way[2]) + 0.2; b.aim = tp
	if sec > 0.0: b.wind = sec; g._fire({"by": -1 - i, "act": "wind", "hits": [], "sk": b.sp, "sec": sec, "zone": b.zone, "to": b.prey}); return
	if b.t <= 0.0: b.left = 1; _rest(i); return   # не дотянулся
	b.cool = 0.0; _walk(i, b, way, v, l, q, dt * 1.8)
func _zones(z: Array, b: Dictionary, tp: Vector3, W: Array) -> Array:   # [вид, место, поворот, размер, угол]
	match z[0]:
		"cone": return [["cone", b.p, b.yaw, z[1], z[2]]]
		"self": return [["ring", b.p, 0.0, z[1], 0.0]]
		"spot": return [["ring", floor_(tp), 0.0, z[1], 0.0]]
		"each": return W.map(func(o: int) -> Array: return ["ring", floor_(g.d.pos(o)), 0.0, z[1], 0.0])
	return []
func _in(z: Array, p: Vector3) -> bool:
	var v: Vector3 = p - z[1]; if absf(v.y) > 2.2: return false
	v.y = 0.0; if v.length() > float(z[3]) + 0.2: return false
	return z[0] == "ring" or v.length() < 0.6 or absf(angle_difference(atan2(-v.x, -v.z), z[2])) < float(z[4]) + 0.08
func _walk(i: int, b: Dictionary, way: Array, v: Vector3, l: float, q: Dictionary, dt: float) -> void:
	var n := v.normalized() if v.length() > 0.05 else Vector3.FORWARD; var want: float = way[4] if way[4] > 0.0 else float(way[0]) * (0.75 if b.cool < 0.8 else 1.25); var dir := Vector3.ZERO; var side: Vector3 = Vector3(-n.z, 0, n.x) * float(b.side)
	if l > want + 0.25: dir = n + side * (0.35 if l < 5.0 else 0.0)
	elif l < want - 0.5: dir = -n * 0.7 + side * 0.5
	else: dir = side * 0.45
	for j in B.size():
		if j == i or g.F().foes[j].hp <= 0: continue
		var o: Vector3 = b.p - B[j].p; o.y = 0.0; var r := 0.55 + Fray.fat(q.k) + Fray.fat(g.F().foes[j].k); if o.length() < r: dir += (o.normalized() if o.length() > 0.02 else side) * (1.0 - o.length() / r) * 2.2
	for id: int in g.ours(): var o: Vector3 = b.p - g.d.pos(id); o.y = 0.0; var r := 0.45 + Fray.fat(q.k); if o.length() < r and o.length() > 0.02: dir += o.normalized() * 1.5   # никто не стоит друг в друге
	if dir.length() < 0.05: return
	dir = dir.limit_length(1.0); var st: float = way[1] * (0.6 if q.st.has("weak") else 1.0) * (1.2 if q.st.has("mad") else 1.0) * dt; var sp := g.d.land().get_world_3d().direct_space_state; var p: Vector3 = b.p; var u := Vector3(0, 0.55, 0)
	for a: float in [0.0, 0.7, -0.7, 1.4, -1.4]:
		var t := dir.rotated(Vector3.UP, a * b.side); var r := sp.intersect_ray(PhysicsRayQueryParameters3D.create(p + u, p + u + t.normalized() * (0.45 + Fray.fat(q.k)), 1)); if r and (r.normal as Vector3).y < 0.6: continue
		var to := floor_(p + t * st); var c: Vector3 = g.F().at.origin; if absf(to.y - p.y) > 0.6 + st * 2.0: continue
		if Vector2(to.x - c.x, to.z - c.z).length() > float(g.F().R) + 1.0 and to.distance_to(c) > p.distance_to(c): continue
		b.p = to; if a != 0.0 and randf() < dt * 0.4: b.side = -b.side
		return
	b.side = -b.side
func _call(i: int, T: Dictionary) -> void:   # половина здоровья: зовёт подмогу
	var f := g.F(); f.half = true; var c := mini(4, 1 + f.who.size() / 3); for x in c: var q: Dictionary = g._foe(T.add, Fray.TOUGH * 0.7, 0, -1); q.p = room((B[i].p as Vector3) + Vector3(sin(x * TAU / c), 0, cos(x * TAU / c)) * 2.4); f.foes.append(q); born(q.p, B[i].yaw)
	g.d._say("q_half", 0.0); g._fire({"by": -1 - i, "act": "call", "hits": [], "sk": "", "log": T.n + " зовёт подмогу"}); g.d._push()
func strike(i: int) -> void:
	var f: Dictionary = g.F().foes[i]; var b: Dictionary = B[i]; var me: int = -1 - i; var T: Dictionary = Tale.FOES[f.k]; var W := g.ours(); var e := {"by": me, "act": "hit", "hits": [], "sk": b.sp}; var w: String = T.n; var t: int = b.prey; var way: Array = WAY[f.k]
	if b.sp == "":
		if not t in W: g._fire(e); return
		var p := g.d.pos(t); var l := p.distance_to(b.p) - Fray.fat(f.k) * 0.5; e.to = t
		if (way[4] > 0.0 and p.distance_to(b.aim) > 1.25) or l > float(way[0]) + 0.7 or (way[4] > 0.0 and not g.see(me, t)): e.hits.append([t, 0, "dodge"])   # успел отойти
		else: g._claw(e, i, t, T.d)
		e.log = g._tell(e, w + " бьёт"); g._fire(e); g._check(); return
	e.act = "cast"; e.zone = b.zone; e.log = "%s %s" % [w, Tale.SPECIAL[b.sp]]; var L := W.filter(func(o: int) -> bool: return (b.zone as Array).any(func(z: Array) -> bool: return _in(z, g.d.pos(o)))); if t in W and not t in L and b.zone: e.hits.append([t, 0, "dodge"])
	for o: int in L:
		var s := g.st(o); if s.has("dodge") and 1 + randi() % 20 + g.d.stat(o, "dex") >= 11: e.hits.append([o, 0, "dodge"]); continue   # спасбросок ловкости
		match b.sp:
			"dust", "goo": if g._claw(e, i, o, [1, 4], 2): g.put(s, "blind")
			"spore": g._r = []; g._harm(e, o, g.dice([1, 4]) + 1)
			"web", "vines": if g._claw(e, i, o, [1, 4], 2) and not g.d.hero(o).down: g.put(g.st(o), "stun"); e.hits.append([o, 0, "stun"])
			"snip": g._claw(e, i, o, T.d, 1); var x := mini(6, g.d.pub.gold); g.d.pub.gold -= x; e.log += (" и срезает %d монет" % x) if x else ""
			"pins": g._claw(e, i, o, [1, 4], 1)
			"fear":
				var n := g.d.d20(o); if not e.has("n"): e.n = n; e.b = g.d.stat(o, "cha"); e.ac = 12
				if n + g.d.stat(o, "cha") < 12: g.put(s, "stun"); e.hits.append([o, 0, "stun"]); e.log += ". %s прячется за собственную лапу" % g._name(o)
				else: e.hits.append([o, 0, "miss"])
			"choke": g._claw(e, i, o, [1, 10], 1)
			"gulp": g._claw(e, i, o, [2, 8], -1)
			"storm": g._claw(e, i, o, [1, 8], 1)
			"cutall": g._claw(e, i, o, [2, 4], 1)
			"flame": g._r = []; g._harm(e, o, g.dice([1, 8]) + 1)
			"cheat": if g._claw(e, i, o, [1, 8], 4) and not g.d.hero(o).down: g.put(g.st(o), "blind")
	if b.sp == "howl": for x: int in g.alive(): g.put(g.F().foes[x].st, "mad")
	elif b.sp == "guard": g.put(f.st, "guard")
	elif b.sp == "cheat": e.log = "Хохотун жульничает: ваши кубики стали хуже"
	g._fire(e); g._check()
