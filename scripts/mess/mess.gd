class_name Mess extends Node
# режим «КУЧА МАЛА»: вместе забраться на гору, собирая мосты и машины из хлама. Физику, склейку и правила считает хозяин комнаты; своё управление в mess_me.gd, экран в mess_ui.gd, механизмы горы в mess_place.gd
const OPTS := [["zone", "Начать с зоны", [0, 1, 2, 3, 4]], ["save", "Привалы", [1, 0]], ["events", "Проделки Хохотуна", [0, 1]]]
const REACH := 3.4           # дальше лапы не достают
const ARM := 900.0           # сила одной лапы, Н
const HZ := 0.066
var play: PlayHall
var me_: MessMe
var ui: MessUI
var phase := "off"           # off wait go over
var pub := {}
var opt := {"zone": 0, "save": 1, "events": 1}
var clock := 0.0
var folk := {}
var acts := {}               # кто что делает лапами: hold climb mantle hang fly tote
var kin := {}                # номер -> MessBody
var ropes := {}              # номер -> {a, b, len, by}
var ropev := {}
var S := {}                  # только у хозяина
var came := {}
var _was := "off"
var _zone := -1
var _tune := ""
var host_clown: Clown
var _sayt := 0.0
func _ready() -> void:
	name = "Mess"; process_physics_priority = -10; me_ = MessMe.new(); me_.g = self; add_child(me_); ui = MessUI.new(); ui.g = self; play.hud.add_child(ui)
func on() -> bool: return phase != "off"
func here() -> bool: return on() and play.place != null and play.place.id == "mess"
func map() -> MessPlace: return play.place as MessPlace
func body(id: int) -> Player: return folk[id] if id in folk and is_instance_valid(folk[id]) else null
func who(id: int) -> String: return Net.players[id].name if id in Net.players else "Кто-то"
func _by() -> int: var s := multiplayer.get_remote_sender_id(); return s if s else 1
func _all(m: StringName, a := []) -> void:
	for id: int in Net.here.keys(): if id in Net.players: callv("rpc_id", [id, m] + a)
func _to(id: int, m: StringName, a := []) -> void: if id > 0 and id in Net.players and id in Net.here: callv("rpc_id", [id, m] + a)
func _push() -> void: _all(&"_got", [phase, pub, clock])
# ---------- хозяин: начало и конец
func opening() -> void:
	phase = "wait"; S = {"n": 0, "pn": 0, "rn": 0, "grab": {}, "tote": {}, "ct": 0.0, "st": 0.0, "ev": 60.0, "f": {}, "fall": 0, "used": 0, "broke": 0, "glue": 0, "lift": -1.0, "draw": 0.0, "crank": {}, "floe": {}, "q": 0, "t0": 0.0, "rest": 0.0}
	pub = {"opt": opt, "came": came.keys(), "camp": {}, "best": 0, "ducks": [], "lift": -1.0, "draw": 0.0, "res": {}, "t0": 0.0}; clock = 0.0; _push()
func close() -> void: phase = "off"; came = {}; pub = {}; S = {}; _push()
func set_opt(k: String, v: int) -> void: if multiplayer.is_server() and phase == "wait": opt[k] = v; pub.opt = opt; _push()
func ready_all() -> bool: return Net.players.keys().all(func(i: int) -> bool: return i in pub.get("came", []))
func first_camp() -> int: return [0, 2, 4, 6, 8][clampi(int(pub.opt.zone), 0, 4)] if pub.get("opt") else 0
func start() -> void:
	if not multiplayer.is_server() or phase != "wait" or not here() or not ready_all(): return
	phase = "go"; S.t0 = clock; pub.t0 = clock; pub.camp = {}; for id: int in came: pub.camp[id] = first_camp(); S.f[id] = _fresh()
	pub.best = first_camp(); _all(&"_event", ["start", 0, Vector3.ZERO]); _push(); _starter()
func _fresh() -> Dictionary: return {"fall": 0, "use": 0, "glue": 0, "saved": 0, "vend": 0.0}
func camp_at(i: int) -> Transform3D: var c: Array = map().info.camps[clampi(i, 0, map().info.camps.size() - 1)]; return Transform3D(Basis(Vector3.UP, c[3]), Vector3(c[0], c[1], c[2]))
func _starter() -> void:   # немного хлама у первого привала
	var l: Array = map().info.ledge[int(map().info.camps[first_camp()][4])]; var o := Vector3(l[3], l[4], l[5]); var y: float = l[9]
	for q: Array in [["plank", -1.4, 1.2], ["plank", -1.4, 1.9], ["short", 0.4, 2.2], ["crate", 2.2, 0.4], ["sucker", 1.0, 1.0], ["barrel", 3.2, 1.4]]: spawn(q[0], Transform3D(Basis(Vector3.UP, y), o + Basis(Vector3.UP, y) * Vector3(q[1], 0.9, q[2])))
func gone(id: int) -> void:
	came.erase(id); if not on() or S.is_empty(): return
	pub.came = came.keys(); S.grab.erase(id); S.f.erase(id); pub.camp.erase(id); S.crank.erase(id)
	for t: int in S.tote.keys(): if t == id or S.tote[t] == id: _loose(t)
	for r: int in ropes.keys(): var q: Dictionary = ropes[r]; if (q.a[0] == "f" and q.a[1] == id) or (q.b[0] == "f" and q.b[1] == id): _rope_off(r)
	_push()
func _ring(id: int) -> void:
	if phase != "go": return
	var t := clock - float(S.t0); pub.res = {"t": t, "by": id, "fall": S.fall, "used": S.used, "broke": S.broke, "glue": S.glue, "ducks": pub.ducks.size(), "f": S.f.duplicate(true), "from": first_camp()}
	phase = "over"; S.left = 60.0; _all(&"_event", ["bell", id, map().bell_at()]); _push(); print("ГОРА ПРОЙДЕНА ", snappedf(t, 0.1), " ", JSON.stringify(pub.res))
# ---------- хозяин: тела
func _new(p: Dictionary, x: Transform3D, links := [], axle := 0, ax := Transform3D()) -> MessBody:
	S.n += 1; var b := MessBody.new(); b.g = self; b.bid = S.n; b.name = "K%d" % S.n; b.parts = p; b.links = links; b.axle = axle; b.ax = ax; map().add_child(b); b.global_transform = x; b.build(); kin[b.bid] = b; _tell(b); return b
func _tell(b: MessBody) -> void: _all(&"_body", [b.data()])
func spawn(k: String, x: Transform3D, ttl := 0.0) -> MessBody:
	S.pn += 1; var b := _new({S.pn: {"k": k, "x": Transform3D(), "on": false, "t": 0.0}}, x); b.ttl = ttl; return b
func count() -> int:
	var n := 0; for b: MessBody in kin.values(): if b.ttl <= 0.0: n += b.parts.size()
	return n
func cap() -> int: return mini(110, 34 + 6 * Net.players.size())
func _kill(b: MessBody) -> void:
	kin.erase(b.bid); for id: int in S.grab.keys(): if S.grab[id].b == b.bid: _release(id)
	for w: MessBody in kin.values(): if w.axle == b.bid: w.axle = 0; if is_instance_valid(w.joint): w.joint.queue_free(); w.joint = null
	for r: int in ropes.keys(): for e: Array in [ropes[r].a, ropes[r].b]: if e[0] == "b" and e[1] == b.bid: _rope_off(r); break
	if is_instance_valid(b.joint): b.joint.queue_free()
	b.queue_free(); _all(&"_lost", [b.bid])
func _vend(id: int, k: String, at: Transform3D) -> void:
	if not id in S.f or clock < S.f[id].vend: return
	S.f[id].vend = clock + 0.35; if count() >= cap() and not _sweep(): _to(id, &"_nope", ["Деталей и так полно. Разберите что-нибудь или скиньте вниз"]); return
	spawn(k, at); S.used += 1; S.f[id].use += 1; _all(&"_event", ["vend", id, at.origin])
func _sweep() -> bool:   # самая забытая одиночная деталь исчезает
	var best: MessBody = null; var bd := 14.0
	for b: MessBody in kin.values():
		if b.parts.size() > 1 or b.anchored() or b.axle or b.ttl > 0.0: continue
		var m := 99.0; for id: int in folk: if body(id): m = minf(m, body(id).position.distance_to(b.global_position))
		if m > bd: bd = m; best = b
	if best: _kill(best)
	return best != null
func _merge(a: MessBody, b: MessBody, link: Array) -> void:   # b становится частью a
	var t := a.global_transform.affine_inverse() * b.global_transform; for pid: int in b.parts: var q: Dictionary = b.parts[pid]; q.x = t * (q.x as Transform3D); a.parts[pid] = q
	for l: Array in b.links: a.links.append([l[0], l[1], t * (l[2] as Vector3)])
	a.links.append(link); kin.erase(b.bid)
	for id: int in S.grab: if S.grab[id].b == b.bid: S.grab[id].b = a.bid; S.grab[id].lp = t * (S.grab[id].lp as Vector3); S.grab[id].rot = null
	for w: MessBody in kin.values(): if w.axle == b.bid: w.axle = a.bid; w.ax = t * w.ax; _hinge(w); _tell(w)
	for r: int in ropes: for e: Array in [ropes[r].a, ropes[r].b]: if e[0] == "b" and e[1] == b.bid: e[1] = a.bid; e[2] = t * (e[2] as Vector3); _all(&"_rope", [r, ropes[r]])
	b.queue_free(); _all(&"_lost", [b.bid]); a.build(); _tell(a)
	for w: MessBody in kin.values(): if w.axle == a.bid: _hinge(w)
func _hinge(w: MessBody) -> void:   # колесо на оси
	if is_instance_valid(w.joint): w.joint.queue_free()
	w.joint = null; var p: MessBody = kin.get(w.axle); if p == null: return
	w.global_transform = p.global_transform * w.ax; var j := HingeJoint3D.new(); j.exclude_nodes_from_collision = true; map().add_child(j); j.global_transform = w.global_transform; j.node_a = p.get_path(); j.node_b = w.get_path(); w.joint = j
func _split(b: MessBody, lone := 0) -> void:   # после поломки: что ещё держится вместе. lone: деталь, которую отлепили
	b.links = b.links.filter(func(l: Array) -> bool: return l[0] in b.parts and (l[1] == 0 or l[1] in b.parts) and l[0] != lone and l[1] != lone)
	if b.parts.is_empty(): _kill(b); return
	var left_ := b.parts.keys(); var groups: Array = []
	while left_:
		var q: Array = [left_.pop_back()]; var g_: Array = []
		while q:
			var p: int = q.pop_back(); g_.append(p); for l: Array in b.links: for e: Array in [[l[0], l[1]], [l[1], l[0]]]: if e[0] == p and e[1] in left_: left_.erase(e[1]); q.append(e[1])
		groups.append(g_)
	groups.sort_custom(func(x: Array, y: Array) -> bool: return x.size() > y.size()); var all := b.parts; var ll := b.links; var x0 := b.global_transform; var vl := b.linear_velocity; var va := b.angular_velocity
	for i in groups.size():
		var ps := {}; for p: int in groups[i]: ps[p] = all[p]
		var lk := ll.filter(func(l: Array) -> bool: return l[0] in ps)
		if i == 0: b.parts = ps; b.links = lk; b.build(); _tell(b)
		else:
			var o: Transform3D = ps[ps.keys()[0]].x; var inv := o.affine_inverse(); for p: int in ps: ps[p].x = inv * (ps[p].x as Transform3D)
			for l: Array in lk: l[2] = inv * (l[2] as Vector3)
			var n := _new(ps, x0 * o, lk); n.linear_velocity = vl + va.cross(n.global_position - x0.origin); n.angular_velocity = va
			for w: MessBody in kin.values(): if w.axle == b.bid and _closest(ll, all, w.ax.origin, groups[i]): w.axle = n.bid; w.ax = inv * w.ax; _tell(w)
			for r: int in ropes: for e: Array in [ropes[r].a, ropes[r].b]: if e[0] == "b" and e[1] == b.bid and _closest(ll, all, e[2], groups[i]): e[1] = n.bid; e[2] = inv * (e[2] as Vector3); _all(&"_rope", [r, ropes[r]])
	for w: MessBody in kin.values(): if w.axle: _hinge(w)
func _closest(_l: Array, all: Dictionary, p: Vector3, g_: Array) -> bool:   # к этой ли группе ближе точка
	var bp := 0; var bd := 1e9; for pid: int in all: var d := _gap(all[pid], p); if d < bd: bd = d; bp = pid
	return bp in g_
static func _gap(q: Dictionary, p: Vector3) -> float: var h: Array = MessParts.ALL[q.k].sh[0]; var l: Vector3 = (q.x as Transform3D).affine_inverse() * p; var z: Vector3 = h[1] / 2.0 if h[0] == "b" else Vector3.ONE * h[1].x; return (l - l.clamp(-z, z)).length()
func _snapb(b: MessBody, pid: int, why: String) -> void:   # деталь сломалась
	if not pid in b.parts: return
	if "--mdbg" in OS.get_cmdline_user_args(): print("ЛОМ ", b.parts[pid].k, " ", why, " ", b.global_position)
	var q: Dictionary = b.parts[pid]; var x := b.where(pid); S.broke += 1; _all(&"_event", ["snap_" + q.k, 0, x.origin]); if why == "load": _all(&"_event", ["over", 0, x.origin])
	var v := b.linear_velocity; b.parts.erase(pid); _split(b)
	if q.k == "plank": for s: float in [-0.92, 0.92]: var n := spawn("short", x * Transform3D(Basis(Vector3.BACK, s * -0.12), Vector3(s, 0, 0))); n.linear_velocity = v; n.age = -0.6
func _blast(b: MessBody, pid: int) -> void:
	var c := b.where(pid).origin; b.parts.erase(pid); _split(b); _all(&"_event", ["blast", 0, c])
	for o: MessBody in kin.values().duplicate():
		if not is_instance_valid(o) or not o.bid in kin: continue
		var near := []; for p: int in o.parts: if o.where(p).origin.distance_to(c) < 3.6 + (0.9 if o.parts[p].k in ["plank", "beam"] else 0.0): near.append(p)
		if near.is_empty(): continue
		if o.links: o.links = o.links.filter(func(l: Array) -> bool: return not l[0] in near and not l[1] in near); _split(o)
	for o: MessBody in kin.values():
		var d := o.global_position - c; if d.length() < 5.0 and not o.freeze: o.sleeping = false; o.apply_central_impulse((d.normalized() + Vector3.UP * 0.6) * (1.0 - d.length() / 5.5) * minf(o.mass, 60.0) * 11.0)
# ---------- хозяин: лапы
func _release(id: int) -> void: if id in S.grab: S.grab.erase(id); _all(&"_held", [id, 0, 0])
@rpc("any_peer", "call_local", "reliable") func _take(bid: int, lp: Vector3, dist: float) -> void:
	var id := _by(); if not multiplayer.is_server() or not here() or id in S.tote: return
	if bid == 0: _release(id); return
	var b: MessBody = kin.get(bid); var p := body(id); if b == null or p == null or p.position.distance_to(b.to_global(lp)) > REACH + 2.5: return
	if b.anchored(): _to(id, &"_nope", ["Прилеплено присоской. %s: отлепить" % Settings.key("report")]); return
	S.grab[id] = {"b": bid, "lp": lp, "dist": clampf(dist, 1.1, REACH), "rot": Basis(Vector3.UP, p.yaw).inverse() * b.global_basis.orthonormalized(), "stuck": 0.0}; b.sleeping = false; _all(&"_held", [id, bid, b.part_near(lp)])
@rpc("any_peer", "call_local", "unreliable_ordered") func _dist(v: float) -> void: var id := _by(); if S and id in S.grab: S.grab[id].dist = clampf(v, 1.1, REACH)
@rpc("any_peer", "call_local", "reliable") func _turn(ax: int) -> void:   # повернуть ношу на 45 градусов
	var id := _by(); if not S or not id in S.grab or S.grab[id].rot == null: return
	var r: Basis = S.grab[id].rot; S.grab[id].rot = (Basis(Vector3.UP if ax == 0 else Vector3.RIGHT, PI / 4) * r).orthonormalized()
@rpc("any_peer", "call_local", "reliable") func _throw(dir: Vector3) -> void:
	var id := _by(); if not S: return
	for t: int in S.tote.keys(): if S.tote[t] == id: _loose(t); _to(t, &"_fling", [dir.normalized() * 10.5 + Vector3.UP * 2.6, id]); _all(&"_event", ["toss", id, body(t).position if body(t) else Vector3.ZERO]); return
	if not id in S.grab: return
	var b: MessBody = kin.get(S.grab[id].b); _release(id); if b and not b.freeze: b.linear_velocity = dir.normalized() * clampf(260.0 / b.mass, 1.0, 11.0) + Vector3.UP * 1.5; _all(&"_event", ["toss", id, b.global_position])
@rpc("any_peer", "call_local", "reliable") func _glue() -> void:
	var id := _by(); if not S or not id in S.grab: return
	var b: MessBody = kin.get(S.grab[id].b); if b == null: return
	var e := _weld(b, id); if e != "": _to(id, &"_nope", [e])
func _near(b: MessBody, pid: int, grow: float, mask: int, skip: Array[RID]) -> Array:   # кого касается деталь
	var s: Array = MessParts.ALL[b.parts[pid].k].sh[0]; var q := PhysicsShapeQueryParameters3D.new(); var z := [s[0], (s[1] as Vector3) + Vector3.ONE * grow * (2.0 if s[0] == "b" else 1.0), s[2]]; q.shape = MessParts.shape(z); q.transform = b.where(pid) * MessParts.tilt(s); q.collision_mask = mask; q.exclude = skip; return map().get_world_3d().direct_space_state.intersect_shape(q, 12)
func _weld(b: MessBody, id: int) -> String:
	var skip: Array[RID] = [b.get_rid()]; for w: MessBody in kin.values(): if w.axle == b.bid: skip.append(w.get_rid())
	for pid: int in b.parts:   # к другой куче
		for h: Dictionary in _near(b, pid, 0.11, 32, skip):
			var o := h.collider as MessBody; if o == null or o.ttl > 0.0: continue
			if o.axle and b.parts.size() == 1 and b.parts[pid].k == "wheel": continue
			var op := o.part_at(h.shape); if not op in o.parts: continue
			var bw: bool = b.parts.size() == 1 and b.parts[pid].k == "wheel"; var ow: bool = o.parts.size() == 1 and o.parts[op].k == "wheel" and o.axle == 0
			if o.axle and not ow: o = kin.get(o.axle); if o == null or o == b: continue
			if o.axle or not op in o.parts: op = o.part_near(o.to_local(b.where(pid).origin))
			var c := _mid(b, pid, o, op)
			if bw or ow:
				var w := b if bw else o; var f := o if bw else b; if w.axle: continue
				if bw: _release(id)
				w.axle = f.bid; var x := f.global_transform.affine_inverse() * w.global_transform; x.basis = _square(x.basis, 0.5); w.ax = x; f.sleeping = false; _hinge(w); _tell(w)
			else:
				var hold: MessBody = o if o.anchored() or o.parts.size() >= b.parts.size() else b; var add := b if hold == o else o; if add.anchored() and hold.anchored(): pass
				var r := hold.global_transform.affine_inverse() * add.global_transform; r.basis = _square(r.basis, 0.22); add.global_transform = hold.global_transform * r; _merge(hold, add, [op if hold == o else pid, pid if hold == o else op, hold.to_local(c)])
			S.glue += 1; if id in S.f: S.f[id].glue += 1
			_all(&"_event", ["glue", id, c]); return ""
	for pid: int in b.parts:   # присоска к скале
		if b.parts[pid].k != "sucker": continue
		var x := b.where(pid); var h := map().get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(x.origin + x.basis.y * 0.15, x.origin - x.basis.y * 0.75, 1))
		if h.is_empty() or (h.collider as Node).has_meta("mv"): continue
		b.global_position += h.position - (x.origin - x.basis.y * 0.17); _release(id); b.links.append([pid, 0, b.to_local(h.position)]); b.linear_velocity = Vector3.ZERO; b.angular_velocity = Vector3.ZERO; b.build(); _tell(b); for w: MessBody in kin.values(): if w.axle == b.bid: _hinge(w)
		_all(&"_event", ["suck", id, h.position]); return ""
	return "Присоску прижмите чашей к скале" if b.has("sucker") else "Не к чему клеить. Приложите деталь вплотную к другой"
static func _square(b: Basis, lim: float) -> Basis:   # почти прямой угол становится прямым
	var a: Array[Vector3] = [Vector3.RIGHT, Vector3.UP, Vector3.BACK]; var o: Array[Vector3] = []; b = b.orthonormalized()
	for i in 2:
		var best := Vector3.ZERO; var bd := -2.0; for v: Vector3 in a: for s: float in [-1.0, 1.0]: if b[i].dot(v * s) > bd: bd = b[i].dot(v * s); best = v * s
		if acos(clampf(bd, -1, 1)) > lim: return b
		o.append(best)
	return Basis(o[0], o[1], o[0].cross(o[1])) if absf(o[0].dot(o[1])) < 0.1 else b
func _mid(b: MessBody, p: int, o: MessBody, op: int) -> Vector3:   # точка стыка
	var a := b.where(p); var c := o.where(op); var z := func(k: String) -> Vector3: var h: Array = MessParts.ALL[k].sh[0]; return h[1] / 2.0 if h[0] == "b" else Vector3(h[1].x, h[1].x if h[0] == "s" else h[1].y / 2.0, h[1].x)
	var v := a.origin; for i in 6: var l := c.affine_inverse() * v; var zz: Vector3 = z.call(o.parts[op].k); v = c * l.clamp(-zz, zz); l = a.affine_inverse() * v; zz = z.call(b.parts[p].k); v = a * l.clamp(-zz, zz)
	return v
@rpc("any_peer", "call_local", "reliable") func _unglue(bid: int, pid: int) -> void:
	var id := _by(); if not S or not here(): return
	var b: MessBody = kin.get(bid); if b == null or not pid in b.parts: return
	var c := b.where(pid).origin
	if b.axle:
		if is_instance_valid(b.joint): b.joint.queue_free()
		b.axle = 0; b.joint = null; b.sleeping = false; _tell(b)
	elif b.links.is_empty(): _to(id, &"_nope", ["Эта деталь ни к чему не приклеена"]); return
	else: _split(b, pid)
	_all(&"_event", ["pop", id, c])
@rpc("any_peer", "call_local", "reliable") func _work(bid: int, pid: int) -> void:   # E на детали
	var id := _by(); if not S or not here(): return
	var b: MessBody = kin.get(bid); if b == null or not pid in b.parts: return
	var q: Dictionary = b.parts[pid]
	match q.k:
		"engine": q.on = not q.on; if q.on: q.t = 1.0 if q.get("t", 0.0) <= 0.0 else -1.0
		"fan": q.on = not q.on
		"rocket": if not q.on: q.on = true; q.t = 5.0
		"bomb": if not q.on: q.on = true; q.t = 3.0
		"cannon": var x := b.where(pid) * Transform3D(Basis(Vector3.RIGHT, 0.80), Vector3(0, 0.02, 0.05)); _to(id, &"_shoot", [x.origin - x.basis.z * 0.6, -x.basis.z * 15.5]); _all(&"_event", ["cannon", id, x.origin - x.basis.z]); (b.apply_impulse(x.basis.z * 160.0, x.origin - b.global_position) if not b.freeze else null); return
	b.sleeping = false; _all(&"_flip", [bid, pid, q.on, q.t])
# ---------- хозяин: верёвки. Конец: ["p", точка] ["b", куча, где] ["m", механизм, где] ["f", зверь]
@rpc("any_peer", "call_local", "reliable") func _tie(e: Array) -> void:
	var id := _by(); if not S or not here(): return
	var mine := -1; for r: int in ropes: if ropes[r].a[0] == "f" and ropes[r].a[1] == id: mine = r
	if e.is_empty(): (_rope_off(mine) if mine >= 0 else null); return
	var p := body(id); if p == null: return
	var at := end_at(e); if at.distance_to(p.position) > 11.5: _to(id, &"_nope", ["Верёвка не достаёт"]); return
	if mine >= 0:   # свой конец привязываем к новому месту
		var q: Dictionary = ropes[mine]; if q.b == e: _rope_off(mine); return
		q.a = e; q.len = clampf(end_at(q.b).distance_to(at) + 0.3, 0.8, 15.0); _all(&"_rope", [mine, q]); _all(&"_event", ["rope", id, at]); return
	var my_: Array = ropes.keys().filter(func(r: int) -> bool: return ropes[r].by == id); if my_.size() >= 3: _rope_off(my_[0])
	S.rn += 1; ropes[S.rn] = {"a": ["f", id], "b": e, "len": clampf(at.distance_to(p.position + Vector3(0, 0.6, 0)) + 0.4, 1.0, 15.0), "by": id}; _all(&"_rope", [S.rn, ropes[S.rn]]); _all(&"_event", ["rope", id, at])
@rpc("any_peer", "call_local", "reliable") func _reel(v: float) -> void:
	var id := _by(); for r: int in ropes: var q: Dictionary = ropes[r]; if q.a[0] == "f" and q.a[1] == id: q.len = clampf(q.len + clampf(v, -1.0, 1.0), 0.7, 15.0); _all(&"_rope", [r, q]); return
func _rope_off(r: int) -> void: ropes.erase(r); _all(&"_rope", [r, {}])
@rpc("any_peer", "call_local", "reliable") func _cut(r: int) -> void: if S and r in ropes: _rope_off(r)
func end_at(e: Array) -> Vector3:
	match e[0]:
		"p": return e[1]
		"b": var b: MessBody = kin.get(e[1]); return b.global_transform * (e[2] as Vector3) if is_instance_valid(b) else Vector3.ZERO
		"m": return map().movers[e[1]].global_transform * (e[2] as Vector3)
	var p := body(e[1]); return p.global_position + Vector3(0, 0.62, 0) if p else Vector3.ZERO
# ---------- хозяин: звери друг друга
@rpc("any_peer", "call_local", "reliable") func _hug(t: int) -> void:   # поднять друга
	var id := _by(); if not S or not here(): return
	for o: int in S.tote.keys(): if S.tote[o] == id: _loose(o); return
	if t == id or t in S.tote or id in S.tote or body(t) == null or body(id) == null or body(t).position.distance_to(body(id).position) > 3.0 or t in S.tote.values(): return
	_release(id); _release(t); S.tote[t] = id; _all(&"_carry", [t, id])
@rpc("any_peer", "call_local", "reliable") func _free_me() -> void: if S: _loose(_by())
func _loose(t: int) -> void: if t in S.tote: S.tote.erase(t); _all(&"_carry", [t, 0])
@rpc("any_peer", "call_local", "reliable") func _fell(h: float, home: bool) -> void:
	var id := _by(); if not S or phase != "go" or not id in S.f: return
	S.fall += 1; S.f[id].fall += 1; S.f[id].low = minf(S.f[id].get("low", 0.0), -h); _all(&"_event", ["fell" if not home else "sea", id, body(id).position if body(id) else Vector3.ZERO])
@rpc("any_peer", "call_local", "reliable") func _saved(id2: int) -> void: var id := _by(); if S and id2 in S.f and id2 != id: S.f[id2].saved += 1; _all(&"_event", ["saved", id2, Vector3.ZERO])
@rpc("any_peer", "call_local", "reliable") func _want(k: String) -> void:   # выбрал деталь у раздатчика
	var id := _by(); if not S or not here() or not k in MessParts.SHOP: return
	var p := body(id); if p == null: return
	for q: Array in map().info.disp: var o := Vector3(q[0], q[1], q[2]); if o.distance_to(p.position) < 4.0: var bs := Basis(Vector3.UP, q[3]); _vend(id, k, Transform3D(bs, o + bs * Vector3(0, 1.25, 1.75))); return
@rpc("any_peer", "call_local", "reliable") func _pull(on_: bool) -> void: var id := _by(); if S: (S.crank.set(id, true) if on_ else S.crank.erase(id))
@rpc("any_peer", "call_local", "reliable") func _bell() -> void: var id := _by(); var p := body(id); if S and p and p.position.distance_to(map().bell_at()) < 6.5: _ring(id)
@rpc("any_peer", "call_local", "reliable") func _begin() -> void: if _by() == 1: start()
@rpc("any_peer", "call_local", "reliable") func _came() -> void:
	var id := _by(); if not multiplayer.is_server() or not on(): return
	came[id] = true; pub.came = came.keys(); if phase == "go" and not id in S.f: S.f[id] = _fresh(); pub.camp[id] = int(pub.best)
	for b: MessBody in kin.values(): _to(id, &"_body", [b.data()])
	for r: int in ropes: _to(id, &"_rope", [r, ropes[r]])
	_push()
# ---------- хозяин: каждый шаг
func _physics_process(d: float) -> void:
	if not here(): return
	clock += d; map().turn(clock, pub.get("lift", -1.0), pub.get("draw", 0.0), d); if multiplayer.is_server() and S: _serve(d)
	else: for b: MessBody in kin.values(): b.glide(d)
func _serve(d: float) -> void:
	S.ct -= d; if S.ct <= 0.0: S.ct = 1.0; _all(&"_time", [clock]); _slow()
	for b: MessBody in kin.values(): b.load_ = 0.0; b.age += d
	_loads(d); for id: int in S.grab.keys(): _hold(id, d)
	for b: MessBody in kin.values().duplicate(): if is_instance_valid(b) and b.bid in kin: _live(b, d)
	for r: int in ropes.keys(): if r in ropes: _tug(ropes[r], d)
	_plant(d)
	if phase == "go":
		S.ev -= d
		if S.ev <= 0.0: S.ev = randf_range(80.0, 130.0) if int(pub.opt.events) == 1 else 9999.0; _prank()
	elif phase == "over": S.left -= d; if S.left <= 0.0: play.move_all("hall"); return
	S.st -= d; if S.st <= 0.0: S.st = HZ; _send()
func _slow() -> void:   # раз в секунду: привалы, уточки, кто далеко упал
	if phase != "go": return
	var ch := false
	for id: int in folk:
		var p := body(id); if p == null or not id in S.f: continue
		var camps: Array = map().info.camps
		for i in camps.size():
			if i <= int(pub.camp.get(id, 0)) or int(pub.opt.get("save", 1)) == 0: continue
			if Vector2(p.position.x - camps[i][0], p.position.z - camps[i][2]).length() < 5.0 and absf(p.position.y - camps[i][1]) < 2.2: pub.camp[id] = i; ch = true; if i > int(pub.best): pub.best = i; _all(&"_event", ["camp", id, camp_at(i).origin])
		for i in map().info.ducks.size(): if not i in pub.ducks and MessPlace.v(map().info.ducks[i]).distance_to(p.position) < 1.3: pub.ducks.append(i); ch = true; _all(&"_event", ["duck", id, MessPlace.v(map().info.ducks[i])])
	if ch: _push()
	for b: MessBody in kin.values().duplicate(): if b.ttl > 0.0: b.ttl -= 1.0; if b.ttl <= 0.0: _kill(b)
func _loads(d: float) -> void:   # вес зверей на кучах
	var w := map().get_world_3d().direct_space_state
	for id: int in folk:
		var p := body(id); if p == null or id in S.tote: continue
		var h := w.intersect_ray(PhysicsRayQueryParameters3D.create(p.position + Vector3(0, 0.35, 0), p.position - Vector3(0, 0.22, 0), 32)); if h.is_empty(): continue
		var b := h.collider as MessBody; if b == null: continue
		if id in S.grab and S.grab[id].b == b.bid: _release(id)   # на своей ноше не летают
		var kg := 40.0 + (40.0 if id in S.tote.values() else 0.0); b.load_ += kg; if not b.freeze: b.sleeping = false; b.apply_force(Vector3.DOWN * kg * 9.8, h.position - b.global_position)
		var pid := b.part_at(h.shape); if pid in b.parts: b.parts[pid].w = b.parts[pid].get("w", 0.0) + kg
	for id: int in folk:   # толкаем телом
		var p := body(id); if p == null or p.velocity.length() < 1.0: continue
		var v := Vector3(p.velocity.x, 0, p.velocity.z).normalized(); var h := w.intersect_ray(PhysicsRayQueryParameters3D.create(p.position + Vector3(0, 0.45, 0), p.position + Vector3(0, 0.45, 0) + v * 0.62, 32)); if h.is_empty(): continue
		var b := h.collider as MessBody; if b and not b.freeze and not (id in S.grab and S.grab[id].b == b.bid): b.sleeping = false; b.apply_force(v * 420.0, h.position - b.global_position)
func _hold(id: int, d: float) -> void:
	var q: Dictionary = S.grab[id]; var b: MessBody = kin.get(q.b); var p := body(id)
	if b == null or p == null or b.freeze or p.stun > 0.0: _release(id); return
	b.sleeping = false; var look := Basis(Vector3.UP, p.yaw) * Basis(Vector3.RIGHT, clampf(p.pitch, -1.0, 0.9)); var to: Vector3 = p.position + Vector3(0, 0.80, 0) - look.z * (float(q.dist) + 0.25); var at := b.global_transform * (q.lp as Vector3); var e := to - at
	if e.length() > 3.2:
		q.stuck += d
		if q.stuck > 0.5: _release(id); return
	else: q.stuck = 0.0
	var n := 0; for o: int in S.grab: if S.grab[o].b == b.bid: n += 1
	var r := at - b.global_position; var va := b.linear_velocity + b.angular_velocity.cross(r); var want := (e * 11.0).limit_length(7.5) + Vector3(p.velocity.x, 0, p.velocity.z) * 0.85; var m := minf(b.mass / n, 95.0); var f := ((want - va) * m * 13.0 + Vector3.UP * minf(b.mass / n, 72.0) * 9.8).limit_length(ARM + 60.0)
	if n == 1 and b.mass < 60.0 and q.rot != null:
		b.apply_central_force(f); var g_: Basis = Basis(Vector3.UP, p.yaw) * (q.rot as Basis); var dq := (g_ * b.global_basis.orthonormalized().inverse()).get_rotation_quaternion(); var an := dq.get_angle(); if an > PI: an -= TAU
		b.angular_velocity = b.angular_velocity.lerp((dq.get_axis() * an * 9.0).limit_length(7.0) if absf(an) > 0.001 else Vector3.ZERO, 0.35)
	else: b.apply_force(f, r); b.angular_velocity *= 0.965
func _live(b: MessBody, d: float) -> void:
	if b.global_position.y < -11.0: _kill(b); return
	if not b.global_transform.is_finite(): _kill(b); return
	var spin := 0.0
	for pid: int in b.parts.keys():
		if not pid in b.parts: continue
		var q: Dictionary = b.parts[pid]; var a: Dictionary = MessParts.ALL[q.k]; var x := b.where(pid); var r := x.origin - b.global_position; var kg: float = q.get("w", 0.0); q.w = 0.0
		if kg > float(a.load): q.bend = q.get("bend", 0.0) + d; if fmod(float(q.bend), 0.5) < d: _all(&"_event", ["creak", 0, x.origin])
		if kg <= float(a.load): q.bend = 0.0
		elif q.bend > 1.4: _snapb(b, pid, "load"); return
		match q.k:
			"balloon": if not b.freeze: b.apply_force(Vector3.UP * 400.0 * clampf(1.0 - (b.linear_velocity.y - 1.2) * 0.5, 0.0, 1.0), r)
			"fan": if q.on and not b.freeze: b.sleeping = false; b.apply_force(x.basis.z * 340.0, r)
			"rocket":
				if q.on:
					q.t -= d; if not b.freeze: b.sleeping = false; b.apply_force(x.basis.y * 1150.0, r)
					if q.t <= 0.0: b.parts.erase(pid); _all(&"_event", ["puff", 0, x.origin]); _split(b); return
			"bomb": if q.on: q.t -= d; if q.t <= 0.0: _blast(b, pid); return
			"engine": if q.on: spin += float(q.t); S.eng = S.get("eng", 0.0)
	if b.axle:   # колесо: мотор на раме крутит его
		var f: MessBody = kin.get(b.axle); if f == null: b.axle = 0
		elif is_instance_valid(b.joint):
			var dr := 0.0; var fwd := Vector3.ZERO; for pid: int in f.parts: if f.parts[pid].k == "engine" and f.parts[pid].on: fwd += f.where(pid).basis.x * float(f.parts[pid].t); dr += 1.0
			b.joint.set_flag(HingeJoint3D.FLAG_ENABLE_MOTOR, dr > 0.0)
			if dr > 0.0: f.sleeping = false; b.sleeping = false; var up := f.global_basis * _upv(f); var s := signf(b.global_basis.z.dot(up.cross(fwd.normalized()))); b.joint.set_param(HingeJoint3D.PARAM_MOTOR_TARGET_VELOCITY, 9.0 * s); b.joint.set_param(HingeJoint3D.PARAM_MOTOR_MAX_IMPULSE, 1.4 * dr)
	if b.anchored():
		var su := 0; for l: Array in b.links: if l[1] == 0: su += 1
		var tot := b.mass + b.load_; for w: MessBody in kin.values(): if w.axle == b.bid: tot += w.mass
		if tot > MessParts.HOLD * su:
			b.idle += d
			if fmod(b.idle, 0.6) < d: _all(&"_event", ["creak", 0, b.global_position])
		else: b.idle = 0.0
		if b.idle > 2.2: b.links = b.links.filter(func(l: Array) -> bool: return l[1] != 0); b.build(); _tell(b); _all(&"_event", ["peel", 0, b.global_position])
	b.crash()
	if b.hits:   # удары
		var h := b.hits; b.hits = {}; if b.age < 0.7 or b.ttl > 0.0: return
		for pid: int in h:
			if not pid in b.parts: continue
			var j: float = h[pid]; if j > 100.0 and "--mdbg" in OS.get_cmdline_user_args(): print("УДАР ", b.parts[pid].k, " ", int(j))
			var a: Dictionary = MessParts.ALL[b.parts[pid].k]
			if j > 90.0 and clock > float(S.get("thud", 0.0)): S.thud = clock + 0.12; _all(&"_event", ["thud_" + b.parts[pid].k, 0, b.where(pid).origin])
			if j > float(a.hit): _snapb(b, pid, "hit"); return
			if j > 330.0 and b.links.size() > 0 and not b.anchored(): _split(b, pid); _all(&"_event", ["pop", 0, b.global_position]); return
func _upv(f: MessBody) -> Vector3: var v := f.global_basis.inverse() * Vector3.UP; var a := v.abs().max_axis_index(); var o := Vector3.ZERO; o[a] = signf(v[a]); return o
func _tug(q: Dictionary, d: float) -> void:   # натянутая верёвка тянет кучи; звери считают себя сами
	var a := end_at(q.a); var b := end_at(q.b); var v := b - a; var l := v.length(); if l <= q.len or l < 0.01: return
	if l > float(q.len) + 5.0: for r: int in ropes.keys(): if ropes[r] == q: _rope_off(r); _all(&"_event", ["pop", 0, a]); return
	v /= l; var other := func(e: Array) -> float: return 700.0 if e[0] == "f" else 2600.0
	for e: Array in [[q.a, v, a, q.b], [q.b, -v, b, q.a]]:
		if e[0][0] != "b": continue
		var o: MessBody = kin.get(e[0][1]); if o == null or o.freeze: continue
		o.sleeping = false; var r: Vector3 = e[2] - o.global_position; var vv := (o.linear_velocity + o.angular_velocity.cross(r)).dot(e[1]); var f := clampf((l - float(q.len)) * 2600.0 - vv * minf(o.mass, 60.0) * 6.0, 0.0, other.call(e[3])); o.apply_force((e[1] as Vector3) * f, r)
func _plant(d: float) -> void:   # подъёмник, мост, льдины
	var inf := map().info; var run := false; var need := false; var dr := false; var sock := Vector3.ZERO
	for q: Dictionary in inf.movers: if q.k == "lift": sock = MessPlace.v(q.sock); need = true
	if need: for b: MessBody in kin.values(): for pid: int in b.parts: if b.parts[pid].k == "engine" and b.parts[pid].on and b.where(pid).origin.distance_to(sock) < 2.3: run = true
	if run != (float(pub.lift) >= 0.0): pub.lift = clock if run else -1.0; _push(); _all(&"_event", ["lift" if run else "lift0", 0, sock])
	var pl := Vector3.ZERO; for q: Dictionary in inf.movers: if q.k == "draw": pl = MessPlace.v(q.plate)
	var kg := 0.0; for b: MessBody in kin.values(): if b.global_position.distance_to(pl) < 1.4: kg += b.mass
	for id: int in folk: if body(id) and body(id).position.distance_to(pl) < 1.0: kg += 40.0
	dr = S.crank.size() > 0 or kg >= 80.0; var v := move_toward(float(S.draw), 1.0 if dr else 0.0, d * (0.16 if dr else 0.035)); if absf(v - float(S.draw)) > 0.0: S.draw = v; pub.draw = v; S.dt = S.get("dt", 0.0) - d; if S.dt <= 0.0: S.dt = 0.1; _all(&"_draw", [v])
	for i in map().floes.size():
		if i in S.floe:
			S.floe[i] -= d
			if S.floe[i] <= 0.0: S.floe.erase(i)
		else: for id: int in folk: if body(id) and absf(body(id).position.x - map().floes[i].position.x) < 1.0 and absf(body(id).position.z - map().floes[i].position.z) < 1.0 and absf(body(id).position.y - map().floes[i].position.y) < 0.5: S.floe[i] = 9.5; _all(&"_crackf", [i]); break
func _lead() -> int:   # кто выше всех
	var b := 0; for id: int in folk: if body(id) and (b == 0 or body(id).position.y > body(b).position.y): b = id
	return b
func _prank() -> void:   # проделка Хохотуна для зоны того, кто выше всех
	var id := _lead(); if id == 0: return
	var p := body(id).position; var z := map().zone_at(p); var kinds: Array = [["gift", "drop", "gift"], ["drop", "quake", "gift"], ["gust", "gift", "gust"], ["gust", "drop", "gift"], ["quake", "drop", "gift"]][z]; prank(kinds.pick_random(), id)
func prank(k: String, id: int) -> void:
	var p := body(id).position; var z := map().zone_at(p); _all(&"_event", [k, id, p]); await get_tree().create_timer(2.6).timeout; if not here() or S.is_empty(): return
	match k:
		"gift": for i in 3: var a := randf() * TAU; spawn(["balloon", "rocket", "spring", "engine", "beam", "deck", "cannon", "sucker"].pick_random(), Transform3D(Basis(Vector3.UP, a), _above(p + Vector3(cos(a), 0, sin(a)) * randf_range(1.0, 2.5), 4.5)))
		"drop", "quake":
			for i in 7 if k == "quake" else 5:
				if not here() or S.is_empty(): return
				var a := randf() * TAU; var b := spawn("rock" if z >= 1 and k == "quake" or z >= 3 else "barrel" if i % 2 else "crate", Transform3D(Basis(Vector3.UP, a), _above(p + Vector3(cos(a), 0, sin(a)) * randf_range(0.5, 4.5), 7.0)), 11.0); b.linear_velocity = Vector3(randf_range(-1, 1), -2, randf_range(-1, 1)); await get_tree().create_timer(0.45).timeout
func _above(p: Vector3, h: float) -> Vector3: var q := map().get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.8, 0), p + Vector3(0, h + 0.8, 0), 1)); return q.position - Vector3(0, 0.7, 0) if q else p + Vector3(0, h, 0)
# ---------- снимки тел: номер, место по 2.6 мм, поворот
func _send() -> void:
	if Net.players.size() < 2: return
	var b := StreamPeerBuffer.new(); var n := 0; S.q = int(S.q) + 1
	for o: MessBody in kin.values():
		if (o.sleeping or o.freeze) and (o.bid + int(S.q)) % 20 != 0: continue
		var p := o.global_position; var q := o.global_basis.orthonormalized().get_rotation_quaternion(); b.put_u16(o.bid); for v: float in [p.x, p.y, p.z]: b.put_16(clampi(roundi(v * 320.0), -32767, 32767))
		for v: float in [q.x, q.y, q.z, q.w]: b.put_16(roundi(v * 32767.0))
		n += 1; if n % 70 == 0: _cast(b.data_array); b = StreamPeerBuffer.new()
	if b.get_size(): _cast(b.data_array)
func _cast(a: PackedByteArray) -> void: for id: int in Net.here: if id != 1 and id in Net.players: _snap.rpc_id(id, a)
@rpc("authority", "call_remote", "unreliable_ordered", 2) func _snap(a: PackedByteArray) -> void:
	if not here(): return
	var b := StreamPeerBuffer.new(); b.data_array = a
	while b.get_available_bytes() >= 16:
		var o: MessBody = kin.get(b.get_u16()); var p := Vector3(b.get_16(), b.get_16(), b.get_16()) / 320.0; var q := Quaternion(b.get_16(), b.get_16(), b.get_16(), b.get_16()) if true else Quaternion(); if is_instance_valid(o): o.snap(Transform3D(Basis((q / 32767.0).normalized()), p), false)
# ---------- у всех
@rpc("authority", "call_local", "reliable") func _got(ph: String, p: Dictionary, c: float) -> void:
	phase = ph; pub = p; if not multiplayer.is_server(): clock = c
	if here() and ph != _was: _was = ph; _enter(ph)
	ui.refresh()
@rpc("authority", "call_local", "unreliable") func _time(c: float) -> void: if not multiplayer.is_server(): clock = c if absf(c - clock) > 0.25 else lerpf(clock, c, 0.3)
@rpc("authority", "call_local", "unreliable_ordered") func _draw(v: float) -> void: pub.draw = v
@rpc("authority", "call_local", "reliable") func _body(a: Array) -> void:
	if multiplayer.is_server() or not here(): return
	var b: MessBody = kin.get(a[0]); var fresh := not is_instance_valid(b)
	if fresh: b = MessBody.new(); b.g = self; b.bid = a[0]; b.name = "K%d" % a[0]; map().add_child(b); kin[a[0]] = b
	b.parts = a[2]; b.links = a[3]; b.axle = a[4]; b.ax = a[5]; b.global_transform = a[1]; b.build()
@rpc("authority", "call_local", "reliable") func _lost(bid: int) -> void:
	if multiplayer.is_server() or not bid in kin: return
	var o: Variant = kin[bid]; kin.erase(bid)
	if is_instance_valid(o): o.queue_free()
@rpc("authority", "call_local", "reliable") func _flip(bid: int, pid: int, on_: bool, t: float) -> void:
	var b: MessBody = kin.get(bid); if is_instance_valid(b) and pid in b.parts: b.parts[pid].on = on_; b.parts[pid].t = t; Snd.at("o_lever", b, -4.0, 1.1 if on_ else 0.9)
@rpc("authority", "call_local", "reliable") func _held(id: int, bid: int, _pid: int) -> void:
	if id == Net.me(): me_.held = bid; if bid: Snd.play("o_take", -8.0, randf_range(0.95, 1.05))
	if id in acts or bid: acts[id] = "hold" if bid else ""
	if body(id) and id == Net.me(): me_.skip(bid)
@rpc("authority", "call_local", "reliable") func _rope(r: int, q: Dictionary) -> void:
	if not multiplayer.is_server(): (ropes.erase(r) if q.is_empty() else ropes.set(r, q))
	if q.is_empty() and r in ropev: ropev[r].queue_free(); ropev.erase(r)
@rpc("authority", "call_local", "reliable") func _carry(t: int, by: int) -> void: (_tote.set(t, by) if by else _tote.erase(t)); me_.carried(t, by); acts[t] = "tote" if by else ""
@rpc("authority", "call_local", "reliable") func _nope(t: String) -> void: ui.say(t, MessUI.RED, 2.2); Snd.play("no", -10.0)
@rpc("authority", "call_local", "reliable") func _fling(v: Vector3, by: int) -> void: me_.fling(v, by)
@rpc("authority", "call_local", "reliable") func _shoot(p: Vector3, v: Vector3) -> void: me_.shoot(p, v)
@rpc("authority", "call_local", "reliable") func _crackf(i: int) -> void: if here(): map().crack(i)
@rpc("any_peer", "call_local", "reliable") func _act(a: String) -> void: acts[_by()] = a
@rpc("authority", "call_local", "reliable") func _event(e: String, id: int, p: Vector3) -> void: if here(): MessFx.event(self, e, id, p)
func arrived() -> void:
	folk = {}; for id: int in play.players: folk[id] = play.players[id]
	kin = {}; ropes = {}; acts = {}; _zone = -1; _tune = ""; me_.ready_(); if on(): _was = phase
	host_clown = Clown.new(); map().add_child(host_clown); host_clown.scale = Vector3.ONE * 1.5; host_clown.position = camp_at(0).origin + Vector3(0, 2.4, 0)
	_came.rpc_id(1); if on(): _enter(phase)
	ui.refresh(true)
func leave() -> void:
	me_.free_(); for id: int in folk: if is_instance_valid(folk[id]): var p: Player = folk[id]; p.pin = Callable(); p.body.extra = Callable(); p.pose = ""; p.pace = Vector2(Player.WALK, Player.RUN); p.push = Vector3.ZERO; p.stun = 0.0; p.collision_mask = (9 if p.mine else 0); p.platform_floor_layers = 0xFFFFFFFF
	for r: int in ropev: if is_instance_valid(ropev[r]): ropev[r].queue_free()
	kin = {}; ropes = {}; ropev = {}; folk = {}; acts = {}; _was = "off"; _tune = ""; host_clown = null
func _enter(ph: String) -> void:
	ui.phase_(ph)
	if ph == "wait": say("o_intro")
	elif ph == "go": say("o_start"); _zone = -1
	elif ph == "over": say("o_top"); _music("m_owin")
func say(n: String) -> void: if n in Snd.lines and _sayt <= 0.0: _sayt = 5.0; play.speak(n, "talk", 1.0 if Snd.lines[n].kind == "evil" else 0.0)
func _music(n: String) -> void: if n != _tune: _tune = n; Snd.music(n, -13.0, 3.0)
func _process(d: float) -> void:
	if not here(): return
	_sayt = maxf(0.0, _sayt - d)
	for id: int in play.players: if not id in folk: folk[id] = play.players[id]; me_.dress(id)
	for id: int in folk.keys(): if not is_instance_valid(folk[id]): folk.erase(id)
	var p := play.me(); if p == null or not is_instance_valid(p.cam): return
	map().see(p.cam.global_position, d); var c := p.cam.global_position; for b: MessBody in kin.values(): if is_instance_valid(b): b.lively(d, b.global_position.distance_squared_to(c) < 1600.0)
	if phase in ["wait", "go"]:
		var z := map().zone_at(p.position); if z != _zone and not me_.falling():
			var up := z > _zone; _zone = z; _music("m_o%d" % z); map().bed(z); if phase == "go" and up and z > int(pub.get("zsaid", -1)): pub.zsaid = z; ui.head(map().info.zones[z], "", UI.GOLD); say("o_z%d" % z)
	MessFx.ropes(self, d); MessFx.clown(self, d)
func hint() -> String: return ""
func me_carry() -> int:
	for t: int in acts: if acts[t] == "tote" and t in _tote and _tote[t] == Net.me(): return t
	return 0
var _tote := {}
func my_rope_end() -> bool: return me_.my_rope() >= 0
@rpc("any_peer", "call_local", "reliable") func _boing(bid: int, pid: int) -> void:
	var b: MessBody = kin.get(bid); if is_instance_valid(b) and pid in b.views: b.views[pid].set_meta("u", 1.0); Snd.at("o_boing", b.views[pid], -2.0, randf_range(0.95, 1.08))
