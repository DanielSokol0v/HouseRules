class_name MessMe extends Node
# своё управление в «Куче мале»: лапы, уступы, лестницы, верёвка, езда на том, что под ногами, падения
const PACE := Vector2(3.1, 4.9)
var g: Mess
var held := 0
var aim := {}                # на что смотрим: {t: part|player|ring|disp|bell|crank|rope, ...}
var dist := 2.2
var _ride: Node3D
var _rx: Transform3D
var _rv := Vector3.ZERO
var _climb: Array = []       # [откуда, верх, куда, время]
var _peak := 0.0
var _air := false
var _rhold := 0.0
var _crank := false
var _act := ""
var _skip: PhysicsBody3D
var _fly := 0.0
var _by := 0                 # кто меня держит на лапах
var _reel := 0.0
var _dt := 0.0
var _safe := 0.0             # недавно спас нас друг или верёвка
func _ready() -> void: process_physics_priority = -5
func p() -> Player: return g.play.me()
func ready_() -> void:
	held = 0; aim = {}; _climb = []; _ride = null; _by = 0; _act = ""; _crank = false; _peak = -99.0
	for id: int in g.folk: dress(id)
func dress(id: int) -> void:
	var q := g.body(id); if q == null: return
	q.pace = PACE; q.body.extra = _pose.bind(id); q.platform_floor_layers = 0; if q.mine: q.low = -60.0; q.collision_mask = 9 | 32 | 2; q.lock_first = false; q.first = false; q._zoom = 3.8; q._dist = 3.8; q.floor_max_angle = deg_to_rad(52)
func free_() -> void: skip(0); held = 0; _by = 0; _climb = []
func falling() -> bool: return _air and p() != null and p().velocity.y < -7.0
func skip(bid: int) -> void:   # своя ноша не толкает того, кто её держит
	var q := p(); if q == null: return
	if is_instance_valid(_skip): q.remove_collision_exception_with(_skip)
	_skip = g.kin.get(bid); if is_instance_valid(_skip): q.add_collision_exception_with(_skip)
func ok() -> bool: return g.here() and p() != null and not p().bot and not g.ui.busy() and not g.play.stopped() and not g.play.busy
func _say(a: String) -> void: if a != _act: _act = a; g._act.rpc(a)
# ---------- позы лап поверх обычных
func _pose(b: Array, id: int) -> Vector3:
	var q := g.body(id); if q == null: return Vector3.ZERO
	var t: float = q.body._t
	match String(g.acts.get(id, "")):
		"hold": var u := clampf(q.pitch, -0.8, 0.8); b[Animal.ARML] = Vector3(u * 0.8 + 0.15, 1.35, -0.12); b[Animal.ARMR] = Vector3(u * 0.8 + 0.15, -1.35, 0.12); b[Animal.FOREL].y = 0.15; b[Animal.FORER].y = -0.15; b[Animal.HIPS].x -= 0.08
		"carry": b[Animal.ARML] = Vector3(0, 0, 1.25); b[Animal.ARMR] = Vector3(0, 0, -1.25)
		"climb": var s := sin(q.position.y * 7.0); b[Animal.ARML] = Vector3(0.2, 1.1, 0.75 + 0.35 * s); b[Animal.ARMR] = Vector3(0.2, -1.1, -0.75 + 0.35 * s); b[Animal.LEGL].x = 0.7 + 0.5 * s; b[Animal.LEGR].x = 0.7 - 0.5 * s; b[Animal.FOOTL].x = -0.7; b[Animal.FOOTR].x = -0.7
		"mantle": b[Animal.ARML] = Vector3(0.3, 1.2, -0.55); b[Animal.ARMR] = Vector3(0.3, -1.2, 0.55); b[Animal.LEGL].x = 1.2; b[Animal.LEGR].x = 0.1; b[Animal.SPINE].x = -0.35
		"hang": b[Animal.ARML] = Vector3(0.1, 0.5, 1.25); b[Animal.ARMR] = Vector3(0.1, -0.5, -1.25); b[Animal.LEGL].x = sin(t * 3.0) * 0.35; b[Animal.LEGR].x = -sin(t * 3.0 + 0.6) * 0.35
		"fly": var s := sin(t * 17.0); b[Animal.ARML] = Vector3(0, 0, 0.6 + 0.5 * s); b[Animal.ARMR] = Vector3(0, 0, -0.6 + 0.5 * s); b[Animal.LEGL].x = 0.8 * s; b[Animal.LEGR].x = -0.8 * s; b[Animal.HEAD].x = 0.35
		"tote": var s := sin(t * 9.0); b[Animal.ARML] = Vector3(0, 0, 0.5 + 0.2 * s); b[Animal.ARMR] = Vector3(0, 0, -0.5 + 0.2 * s); b[Animal.LEGL].x = 0.5 * s; b[Animal.LEGR].x = -0.5 * s
		"crank": var s := t * 6.0; b[Animal.ARML] = Vector3(0.3 + 0.3 * sin(s), 1.3, -0.3 + 0.3 * cos(s)); b[Animal.ARMR] = Vector3(0.3 + 0.3 * sin(s), -1.3, 0.3 + 0.3 * cos(s)); b[Animal.SPINE].x = -0.2 + 0.1 * sin(s)
	return Vector3.ZERO
# ---------- прицел
func _ray(a: Vector3, b: Vector3, mask: int) -> Dictionary: var q := PhysicsRayQueryParameters3D.create(a, b, mask); q.exclude = [p().get_rid()]; return p().get_world_3d().direct_space_state.intersect_ray(q)
func _look() -> void:
	var q := p(); if q == null or not is_instance_valid(q.cam) or not q.cam.is_inside_tree(): return
	var c := q.cam.global_position; var f := -q.cam.global_basis.z; var eye := q.position + Vector3(0, 0.8, 0); var o := {}
	var far := c.distance_to(eye) + 11.0; var h := _ray(c + f * maxf(0.0, (eye - c).dot(f) - 0.2), c + f * far, 1 | 2 | 32); var hd := 99.0
	if h:
		hd = eye.distance_to(h.position); var n: Node = h.collider
		if n is MessBody and hd < Mess.REACH + 0.4: var pid := (n as MessBody).part_at(h.shape); o = {"t": "part", "b": (n as MessBody).bid, "pid": pid, "k": (n as MessBody).parts.get(pid, {"k": ""}).k, "at": h.position, "d": hd}
		elif n is Player and hd < 2.4: o = {"t": "player", "id": (n as Player).id, "at": h.position, "d": hd}
		if hd < 11.0: _dt = hd; aim["far"] = [n, h]
	var ring := -1; var bd := 0.075; for i in g.map().info.rings.size():   # кольца ловятся с запасом
		var r := MessPlace.v(g.map().info.rings[i]); var v := r - c; var l := v.length(); if eye.distance_to(r) > 10.5: continue
		var an := f.angle_to(v / l); if an < maxf(bd, 0.35 / l): var w := _ray(eye, r - v / l * 0.3, 1); if w.is_empty(): bd = an; ring = i
	var far_: Variant = aim.get("far") if hd < 11.0 else null; aim = o; aim.ring = ring; aim.hit = far_
	if aim.get("t", "") == "":
		for i in g.map().disps.size(): if g.map().disps[i].position.distance_to(q.position) < 2.4 and _facing(g.map().disps[i].position): aim.t = "disp"; aim.at = g.map().disps[i].position + Vector3(0, 1.3, 0)
		if g.map()._fan and g.map()._fan.global_position.distance_to(eye) < 1.9: aim.t = "crank"; aim.at = g.map()._fan.global_position
		if g.map().bell_at().distance_to(q.position) < 5.6 and g.phase == "go": aim.t = "bell"; aim.at = g.map().bell_at()
func _facing(o: Vector3) -> bool: var v := o - p().position; v.y = 0; return (Basis(Vector3.UP, p().yaw) * Vector3.FORWARD).dot(v.normalized()) > 0.3 or v.length() < 1.0
func my_rope() -> int:
	for r: int in g.ropes: if g.ropes[r].a[0] == "f" and g.ropes[r].a[1] == Net.me(): return r
	return -1
func _rope_goal() -> Array:   # куда цеплять верёвку
	if aim.get("ring", -1) >= 0: return ["p", MessPlace.v(g.map().info.rings[aim.ring])]
	var h: Variant = aim.get("hit"); if h == null or not is_instance_valid(h[0]): return []
	var n: Node = h[0]; if n is MessBody: return ["b", (n as MessBody).bid, (n as Node3D).global_transform.affine_inverse() * (h[1].position as Vector3)]
	if n is Player: return ["f", (n as Player).id]
	if n.has_meta("mv"): var i := g.map().movers.find(n); if i >= 0: return ["m", i, (n as Node3D).global_transform.affine_inverse() * (h[1].position as Vector3)]
	return []
# ---------- клавиши
func _input(e: InputEvent) -> void:
	if not g.here() or p() == null or p().bot or e.is_echo() or g.play.stopped(): return
	if g.ui.busy() or g.play.wheel.visible: return
	var used := true; var h: MessBody = g.kin.get(held)
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var s := 1.0 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0
		if held: dist = clampf(dist + s * 0.2, 1.1, Mess.REACH); g._dist.rpc_id(1, dist)
		elif my_rope() >= 0: _reel += -s * 0.45
		else: used = false
	elif e.is_action_pressed("hit"): _hit()
	elif e.is_action_pressed("block"):
		if held: g._glue.rpc_id(1)
		elif aim.get("t", "") == "player" or _by == 0 and _toting(): g._hug.rpc_id(1, aim.get("id", 0))
	elif e.is_action_pressed("drop"): g._throw.rpc_id(1, -p().cam.global_basis.z)
	elif e.is_action_pressed("sab"): _q()
	elif e.is_action_pressed("shop") and held: g._turn.rpc_id(1, 0); Snd.play("o_tick", -12.0)
	elif e.is_action_pressed("duck") and held: g._turn.rpc_id(1, 1); Snd.play("o_tick", -12.0, 1.15)
	elif e.is_action_pressed("use"): _use()
	elif e.is_action_released("use"):
		if _crank: _crank = false; g._pull.rpc_id(1, false); _say("")
	elif e.is_action_pressed("report"): _rhold = 0.001
	elif e.is_action_released("report"):
		if _rhold > 0.0 and _rhold < 0.4: _tap_r()
		_rhold = 0.0
	else: used = false
	if h == null and held and not held in g.kin: held = 0
	if used: get_viewport().set_input_as_handled()
func _toting() -> bool: return g.me_carry() > 0
func _hit() -> void:
	if held: g._take.rpc_id(1, 0, Vector3.ZERO, 0.0); return
	if _toting(): g._hug.rpc_id(1, 0); return
	if aim.get("t", "") == "part":
		var b: MessBody = g.kin.get(aim.b)
		if b: dist = clampf(p().position.distance_to(aim.at) - 0.1, 1.3, Mess.REACH); g._take.rpc_id(1, aim.b, b.to_local(aim.at), dist)
	elif aim.get("t", "") == "player": g._hug.rpc_id(1, aim.id)
func _q() -> void:
	var r := my_rope(); var t := _rope_goal()
	if r >= 0 and (t.is_empty() or (t[0] == g.ropes[r].b[0] and t[0] != "b" and t[1] == g.ropes[r].b[1])): g._tie.rpc_id(1, []); return
	if t.is_empty(): g.ui.say("Верёвка цепляется за кольца, детали и друзей", MessUI.RED, 1.6); return
	g._tie.rpc_id(1, t)
func _use() -> void:
	match aim.get("t", ""):
		"disp": g.ui.store = true; g.ui.refresh(true)
		"bell": g._bell.rpc_id(1)
		"crank": _crank = true; g._pull.rpc_id(1, true); _say("crank")
		"part": if aim.k in MessParts.WORK: g._work.rpc_id(1, aim.b, aim.pid)
func _tap_r() -> void:
	if aim.get("t", "") == "part": g._unglue.rpc_id(1, aim.b, aim.pid); return
	for r: int in g.ropes: if g.ropes[r].by == Net.me() and g.ropes[r].a[0] != "f": g._cut.rpc_id(1, r); return
# ---------- шаг
func _physics_process(d: float) -> void:
	if not g.here(): return
	var q := p(); if q == null or g.play.busy: return
	if _by: _carried_(q); return
	if _climb: _mantle_(q, d); return
	_carry_me(q, d); var fl := q.is_on_floor(); var t := g.my_rope_end()
	var w := g.map().breath(q.position + Vector3(0, 0.4, 0)); if w.y > 0.0: q.velocity.y = maxf(q.velocity.y, minf(w.y, q.velocity.y + 40.0 * d)); _peak = q.position.y; _safe = 0.6
	elif w != Vector3.ZERO and not (q.low_walk or t): q.velocity += w * d * (4.0 if fl else 1.6)
	if g.ui.gale.length() > 0.1 and not t: q.velocity += g.ui.gale * d * (0.8 if Input.is_action_pressed("duck") else 4.2 if fl else 1.5)
	if g.map().zone_at(q.position) == 3 and fl and not q.floor_kind.is_null(): _slip(q, d)
	var lad := _ladder(q); if lad: _ladder_go(q, d)
	elif not fl and q.stun <= 0.0: _mantle(q)
	if fl and not lad: _step(q)
	_rope(q, d); _hammer(q)
	if _fly > 0.0: _fly -= d; q.velocity.x = _rv.x; q.velocity.z = _rv.z; q.push = Vector3(_rv.x, 0, _rv.z); if (fl and _fly < 1.6) or _fly <= 0.0: _fly = 0.0; q.push = Vector3.ZERO
	_fall(q, d, lad); var a := "climb" if lad else "carry" if _toting() else "hold" if held else "crank" if _crank else "fly" if _fly > 0.0 or (not fl and q.velocity.y < -8.0) else "hang" if t and not fl else ""; _say(a)
	if _crank and (g.map()._fan == null or g.map()._fan.global_position.distance_to(q.position) > 2.6): _crank = false; g._pull.rpc_id(1, false)
	if _reel != 0.0: g._reel.rpc_id(1, _reel); _reel = 0.0; Snd.play("o_reel", -14.0, randf_range(0.95, 1.05))
	if fl: _spring(q)
var _sl := Vector3.ZERO
func _slip(q: Player, d: float) -> void:   # лёд и наст: скорость уходит медленно
	var v := Vector3(q.velocity.x, 0, q.velocity.z); _sl = _sl.lerp(v, 1.0 - exp(-2.6 * d)) if _sl.length() < 9.0 else v; q.velocity.x = lerpf(v.x, _sl.x, 0.72); q.velocity.z = lerpf(v.z, _sl.z, 0.72)
func _carry_me(q: Player, d: float) -> void:   # едем вместе с тем, на чём стоим
	if is_instance_valid(_ride):
		var n := _ride.global_transform; var m := n * (_rx.affine_inverse() * q.global_position) - q.global_position; if m.length() < 1.5: q.move_and_collide(m); _rv = m / d if _fly <= 0.0 else _rv; var tw := (n.basis * _rx.basis.inverse()).orthonormalized().get_euler().y; if absf(tw) < 0.2: q.yaw += tw
	var h := _ray(q.position + Vector3(0, 0.3, 0), q.position - Vector3(0, 0.16, 0), 33); var c: Node3D = h.collider if h else null
	if c is MessBody or (c and c.has_meta("mv")): _ride = c; _rx = c.global_transform
	else:
		if is_instance_valid(_ride) and not q.is_on_floor() and _rv.length() < 14.0: q.velocity += _rv * 0.9
		_ride = null; if _fly <= 0.0: _rv = Vector3.ZERO
func _fwd(q: Player) -> Vector3: var w := Vector2(Input.get_axis("left", "right"), Input.get_axis("fwd", "back")) if not q.bot and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else q.wish; return Basis(Vector3.UP, q.yaw) * Vector3(w.x, 0, w.y)
func _ladder(q: Player) -> bool:
	if held or q.stun > 0.0: return false
	var f := _fwd(q); if f.length() < 0.3: f = -(Basis(Vector3.UP, q.yaw).z) if _act == "climb" else Vector3.ZERO
	if f == Vector3.ZERO: return false
	for y: float in [0.25, 0.75]:
		var h := _ray(q.position + Vector3(0, y, 0), q.position + Vector3(0, y, 0) + f.normalized() * 0.62, 32); if h.is_empty(): continue
		var b := h.collider as MessBody; if b == null: continue
		var pid := b.part_at(h.shape); if pid in b.parts and b.parts[pid].k == "ladder" and absf(b.where(pid).basis.y.y) > 0.55: return true
	return false
func _ladder_go(q: Player, d: float) -> void:
	var f := _fwd(q); var up := 2.7 if f.length() > 0.3 else 0.0; if q.pitch < -0.75 and up > 0.0: up = -2.7
	q.velocity.y = up + (15.0 if up > 0 else 21.0) * d; _peak = q.position.y; q.velocity.x *= 0.6; q.velocity.z *= 0.6
func _step(q: Player) -> void:   # невысокий порожек, край доски: шагаем, не прыгая
	var f := _fwd(q); if f.length() < 0.3 or q.velocity.y > 0.5: return
	f = f.normalized(); var a := q.position + f * 0.40 + Vector3(0, 0.42, 0); var h := _ray(a, a - Vector3(0, 0.46, 0), 33); if h.is_empty() or h.normal.y < 0.7: return
	var up: float = h.position.y - q.position.y; if up < 0.03 or up > 0.36 or _ray(q.position + Vector3(0, 0.45, 0), q.position + f * 0.45 + Vector3(0, 0.45 + up, 0), 33): return
	var n := q.get_floor_normal(); if up + n.dot(f) / maxf(n.y, 0.5) * 0.40 < 0.055: return   # просто уклон
	q.move_and_collide(Vector3(0, up + 0.03, 0)); q.move_and_collide(f * 0.12)
func _mantle(q: Player) -> void:   # подтянуться на край
	var f := _fwd(q); if f.length() < 0.3 or q.velocity.y > 4.2 or held: return
	f = f.normalized(); var w := _ray(q.position + Vector3(0, 0.75, 0), q.position + Vector3(0, 0.75, 0) + f * 0.68, 33); if w.is_empty(): w = _ray(q.position + Vector3(0, 0.25, 0), q.position + Vector3(0, 0.25, 0) + f * 0.68, 33)
	if w.is_empty() or absf(w.normal.y) > 0.6: return
	var a := q.position + f * 0.78 + Vector3(0, 1.62, 0); var h := _ray(a, a - Vector3(0, 1.35, 0), 33); if h.is_empty() or h.normal.y < 0.64: return
	var up: float = h.position.y - q.position.y; if up < 0.30 or up > 1.45: return
	if _ray(h.position + Vector3(0, 0.1, 0), h.position + Vector3(0, 1.0, 0), 33) or _ray(q.position + Vector3(0, 0.6, 0), q.position + Vector3(0, up + 0.7, 0), 33): return
	var c: Node3D = h.collider; var mv := c is MessBody or c.has_meta("mv"); _climb = [q.position, Vector3(q.position.x, h.position.y + 0.04, q.position.z), h.position + Vector3(0, 0.05, 0), 0.0, c if mv else null, c.global_transform.affine_inverse() if mv else Transform3D()]; q.pin = _at; q.velocity = Vector3.ZERO; _say("mantle"); Snd.at("o_climb", q, -6.0, randf_range(0.95, 1.1)); _ride = null
func _at() -> Transform3D:
	var t: float = _climb[3]; var x: Vector3 = (_climb[0] as Vector3).lerp(_climb[1], smoothstep(0.0, 0.62, t)).lerp(_climb[2], smoothstep(0.55, 1.0, t)); if is_instance_valid(_climb[4]): x = (_climb[4] as Node3D).global_transform * (_climb[5] as Transform3D) * x
	return Transform3D(Basis(Vector3.UP, p().body.rotation.y), x)
func _mantle_(q: Player, d: float) -> void: _climb[3] += d / 0.38; if _climb[3] >= 1.0: _climb = []; q.pin = Callable(); q.velocity = Vector3.ZERO; _peak = q.position.y; _say("")
func _rope(q: Player, d: float) -> void:   # верёвка держит нас или мы держим того, кто висит
	for r: int in g.ropes:
		var o: Dictionary = g.ropes[r]; var me := Net.me(); var other: Array
		if o.a[0] == "f" and o.a[1] == me: other = o.b
		elif o.b[0] == "f" and o.b[1] == me: other = o.a
		else: continue
		var v := g.end_at(other) - g.end_at(["f", me]); var l := v.length(); if l <= float(o.len) or l < 0.05: continue
		var k := 1.0
		if other[0] == "b":
			var b: MessBody = g.kin.get(other[1]); if b == null: continue
			if not b.freeze and not (b.mass > 90.0): k = clampf(b.mass / 90.0, 0.08, 1.0) * (0.35 if q.is_on_floor() else 1.0)
			if b.freeze and not g.multiplayer.is_server() and not b.anchored(): k = clampf(b.mass / 90.0, 0.08, 1.0) * (0.35 if q.is_on_floor() else 1.0)
		if other[0] == "f":
			var z := g.body(other[1]); if z == null: continue
			if q.is_on_floor() and z._air: k = 0.10
			elif q.is_on_floor(): k = 0.5
		v /= l; var out := -q.velocity.dot(v); if out > 0.0: q.velocity += v * out * k
		var pull := minf((l - float(o.len)) * 9.0, 8.0) * k; if q.velocity.dot(v) < pull: q.velocity += v * (pull - q.velocity.dot(v)) * minf(1.0, d * 14.0) + (Vector3.UP * 12.0 * d * k * maxf(0.0, v.y) if not q.is_on_floor() else Vector3.ZERO)
		if not q.is_on_floor(): _peak = minf(_peak, q.position.y + 2.0); _safe = 0.5
func _hammer(q: Player) -> void:   # каменный молот сметает
	for i in g.map().movers.size():
		if g.map().info.movers[i].k != "ham" or _fly > 0.0: continue
		var m := g.map().movers[i]; var c := m.global_transform * Vector3(0, -6.2, 0); if c.distance_to(q.position + Vector3(0, 0.5, 0)) > 1.25: continue
		var v := m.global_basis.x * signf(cos(g.clock * TAU / float(g.map().info.movers[i].per))); fling(v * 8.5 + Vector3.UP * 4.5, 0); Snd.at("o_hammer", q, 0.0); q.shake(0.6)
func _spring(q: Player) -> void:
	if not _ride is MessBody: return
	var b := _ride as MessBody; for pid: int in b.parts:
		if b.parts[pid].k != "spring": continue
		var x := b.where(pid); if x.basis.y.y < 0.3: continue
		var l := x.affine_inverse() * q.position; if Vector2(l.x, l.z).length() < 0.62 and l.y > 0.0 and l.y < 0.5: q.velocity = x.basis.y.normalized() * 13.2 + Vector3(q.velocity.x, 0, q.velocity.z) * 0.8; _ride = null; g._boing.rpc(b.bid, pid); return
func _fall(q: Player, d: float, lad: bool) -> void:
	_safe = maxf(0.0, _safe - d)
	if q.is_on_floor() or lad:
		if _air and _peak - q.position.y > 6.0 and _safe <= 0.0 and _fly <= 0.0: q.stun = 1.5; q.shake(0.7); g._fell.rpc_id(1, _peak - q.position.y, false); Snd.at("o_thud", q, 0.0, 0.9); if held: g._take.rpc_id(1, 0, Vector3.ZERO, 0.0)
		_air = false; _peak = q.position.y
	else: _air = true; _peak = maxf(_peak, q.position.y)
	if q.position.y < -8.5: g._fell.rpc_id(1, _peak - q.position.y, true); home()
func home() -> void:   # назад к своему привалу; если друзья давно ушли вперёд, к ним
	var q := p(); var c := int(g.pub.get("camp", {}).get(Net.me(), g.first_camp())); var x := g.camp_at(c); var i := Net.players.keys().find(Net.me()); q.place(x.origin + x.basis * Vector3((i % 4 - 1.5) * 0.8, 0.3, 1.0 + (i / 4) * 0.8), x.basis.get_euler().y + PI / 2); q.velocity = Vector3.ZERO; _peak = q.position.y; _air = false; _fly = 0.0; q.push = Vector3.ZERO; _ride = null; _climb = []; q.pin = Callable(); g.ui.blink(); if my_rope() >= 0: g._tie.rpc_id(1, [])
	if held: g._take.rpc_id(1, 0, Vector3.ZERO, 0.0)
func fling(v: Vector3, _id: int) -> void:
	var q := p(); if q == null: return
	_by = 0; q.pin = Callable(); _climb = []; _ride = null; _rv = Vector3(v.x, 0, v.z); q.velocity = v; q.position.y += 0.12; _fly = 2.4; q.push = _rv; _peak = q.position.y; q.shake(0.25)
func shoot(o: Vector3, v: Vector3) -> void: var q := p(); q.place(o - Vector3(0, 0.4, 0), q.yaw); fling(v, 0); q.shake(0.7)
func carried(t: int, by: int) -> void:
	if t != Net.me(): return
	_by = by; var q := p(); if by: q.pin = _held_at; _climb = []; _say("tote"); g.ui.say("Вас несут. %s: вырваться" % Settings.key("jump"), UI.GOLD, 2.4)
	else: q.pin = Callable(); q.velocity = Vector3.ZERO; _peak = q.position.y; _say("")
func _held_at() -> Transform3D:
	var o := g.body(_by); if o == null: return p().global_transform
	return Transform3D(Basis(Vector3.UP, o.body.rotation.y + PI / 2), o.global_position + Vector3(0, 1.18, 0))
func _carried_(_q_: Player) -> void:
	if g.body(_by) == null: carried(Net.me(), 0)
	elif Input.is_action_just_pressed("jump") and ok(): g._free_me.rpc_id(1)
func _process(d: float) -> void:
	if not g.here() or p() == null or g.play.busy: return
	_look()
	if _rhold > 0.0:
		_rhold += d; if _rhold > 1.1: _rhold = -1.0; home()
