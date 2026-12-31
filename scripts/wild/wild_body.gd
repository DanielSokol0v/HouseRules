class_name WildBody extends Node
# один боец там, где его двигают: свой у себя, боты у хозяина. Равновесие, силы, удары, захваты, падения, уступы
const PACE := Vector2(3.2, 5.7)
var g: Wild
var id := 0
var p: Player
var bal := 100.0             # равновесие: ноль, и с ног
var sta := 100.0             # силы
var down := 0.0              # сколько ещё лежать
var inv := 0.0               # неуязвим
var cd := 0.0                # пауза между ударами
var hand := false
var fly := false             # летит кувырком от удара
var slide := 0.0
var zip := -1
var zt := 0.0
var climb: Array = []        # подтягивается: [откуда, над краем, куда, время, на чём, его место]
var hang: Array = []         # висит: [на чём, место, нормаль]
var hcd := 0.0
var act := ""
var acts := 0.0              # сколько ещё занят движением
var by := 0                  # кто меня держит
var bmode := ""
var mash := 0
var ride: Node3D
var _rx := Transform3D()
var _rv := Vector3.ZERO
var duck := false            # просит присесть
var grab := false            # держит захват
var gone := 0.0              # после вылета: сколько до возвращения
var top := 0.0
var _hits: Array = []        # удары, которые ещё не дошли: [время, вид]
func holds() -> Dictionary: return g.holds.get(id, {})
func item() -> WildItem: var h := holds(); return g.items.get(h.id) if h.get("t", "") == "i" and is_instance_valid(g.items.get(h.id)) else null
func fresh() -> void:
	bal = 100.0; sta = 100.0; down = 0.0; inv = 1.6; cd = 0.0; fly = false; slide = 0.0; zip = -1; climb = []; hang = []; by = 0; bmode = ""; mash = 0; ride = null; _rv = Vector3.ZERO; gone = 0.0; acts = 0.0; _hits = []; grab = false; act = "-"; say("")
	if p: p.pin = Callable(); p.stun = 0.0; p.push = Vector3.ZERO; p.rate = 1.0; p.frozen = false
func say(a: String, sec := 0.0) -> void:   # новое движение: видят все
	acts = sec; if a == act and sec == 0.0: return
	act = a; g.tell_act(id, a)
func able() -> bool: return down <= 0.0 and not fly and by == 0 and climb.is_empty() and zip < 0 and gone <= 0.0 and p.stun <= 0.0
func look() -> Vector3: return Basis(Vector3.UP, p.yaw) * Vector3.FORWARD
func aim() -> Vector3: return (Basis(Vector3.UP, p.yaw) * Basis(Vector3.RIGHT, clampf(p.pitch + 0.12, -0.7, 0.9))) * Vector3.FORWARD
func ray(a: Vector3, b: Vector3, m := 1) -> Dictionary: var q := PhysicsRayQueryParameters3D.create(a, b, m); q.exclude = [p.get_rid()]; return p.get_world_3d().direct_space_state.intersect_ray(q)
# ---------- движения по желанию
func _pay(n: float) -> bool:
	if sta < n: g.tired(id); return false
	sta -= n; return true
func punch() -> void:
	if hang: return
	if not able() or cd > 0.0: return
	var h := holds(); var it := item(); p.body.rotation.y = p.yaw
	if h.get("t", "") == "i":
		if it == null: return
		if not it.a().get("w", false): throw(); return
		var slow: float = it.a().get("slow", 1.0); if not _pay(7.0 + it.mass * 0.7): return
		var slam := it.k == "mallet" or it.k == "chair"; say("slam" if slam else "swing", 0.72 if slam else 0.5); cd = 0.55 * slow; _hits.append([0.38 if slam else 0.22, "slam" if slam else "swing"]); g.sound(p, "w_whoosh", -8.0, 1.15 - 0.2 * slow); return
	if h.get("t", "") == "p" and h.mode == "lift": throw(); return
	if p.velocity.length() > 4.4 and not p.is_on_floor() and h.is_empty() or (p.dash_run and p.velocity.length() > 4.7 and h.is_empty()):   # с разбега: обеими ногами
		if not _pay(18.0): return
		say("kick", 0.75); cd = 0.95; var v := look() * 7.0; p.velocity = Vector3(v.x, maxf(p.velocity.y, 3.0), v.z); _hits.append([0.10, "kick"]); _hits.append([0.24, "kick"]); g.sound(p, "w_whoosh", -5.0, 0.8); return
	if not _pay(6.0): return
	hand = not hand; say("punchl" if hand else "punchr", 0.34); cd = 0.36; _hits.append([0.11, "punch"]); g.sound(p, "w_whoosh", -12.0, randf_range(1.2, 1.4)); if p.is_on_floor(): p.velocity += look() * 1.6
func shove() -> void:
	if not able() or cd > 0.0 or not holds().is_empty() or hang or not _pay(12.0): return
	p.body.rotation.y = p.yaw; say("shove", 0.42); cd = 0.6; _hits.append([0.13, "shove"]); g.sound(p, "w_whoosh", -9.0, 0.95)
func take(on: bool) -> void:   # захват: пока держим кнопку
	grab = on; if not on: if holds().get("t", "") == "p" and holds().mode == "hold": g.ask(id, "drop", Vector3.ZERO)
	if on and able() and holds().is_empty(): p.body.rotation.y = p.yaw; g.ask(id, "grab", look())
	elif on and holds().get("t", "") == "i": g.ask(id, "drop", Vector3.ZERO); grab = false
func lift() -> void:
	if not able(): return
	if holds().get("t", "") == "p" and holds().mode == "hold":
		if _pay(14.0): g.ask(id, "lift", Vector3.ZERO)
	elif holds().is_empty(): g.ask(id, "use", look())
func throw() -> void:
	if not able() or holds().is_empty(): return
	p.body.rotation.y = p.yaw; say("throw", 0.40); cd = 0.45; sta = maxf(0.0, sta - 10.0); g.ask(id, "throw", aim()); g.sound(p, "w_whoosh", -6.0, 0.9)
func jump() -> void:   # для своего: рывок, если держат; с уступа вверх; с верёвки вниз
	if by: mash += 1; g.ask(id, "squirm", Vector3.ZERO); return
	if hang: _mantle(); return
	if zip >= 0: _unzip(4.0); return
	if act == "climb": p.velocity = -look() * 3.0 + Vector3.UP * 4.0; hcd = 0.6
# ---------- удар дошёл до нас: зовёт хозяин
func hit(v: Vector3, b: float, kind: String, _who: int) -> void:
	if p == null or gone > 0.0: return
	if inv > 0.0 and kind != "fall": return
	var weak := 1.0 + (100.0 - bal) / 100.0 * 0.8; bal -= b; if hang: hang = []; p.pin = Callable(); hcd = 0.7
	if zip >= 0: zip = -1; p.pin = Callable()
	climb = []; if not by: p.pin = Callable()
	var out := bal <= 0.0 or kind in ["throw", "blast"]; v *= weak; ride = null; _rv = Vector3.ZERO; _hits = []; slide = 0.0
	p.velocity = Vector3(p.velocity.x * 0.3 + v.x, maxf(v.y, p.velocity.y * 0.3), p.velocity.z * 0.3 + v.z); if v.y > 0.5: p.position.y += 0.06
	if out:
		bal = 0.0; fly = true; top = p.position.y; down = 0.0; say("fly"); if not holds().is_empty(): g.ask(id, "drop", Vector3.ZERO)
	else: p.stun = 0.16 + b * 0.006; say("stag" if kind != "bounce" else "wob", 0.42 if kind != "bounce" else 0.7)
	if p.mine: p.shake(clampf(v.length() * 0.05, 0.1, 0.7))
func held_by(o: int, mode: String) -> void:
	by = o; bmode = mode; mash = 0
	if o:
		p.pin = _at; hang = []; climb = []; zip = -1; fly = false; say("tote" if mode == "lift" else "held")
	else: p.pin = Callable(); p.velocity = Vector3.ZERO; if act in ["tote", "held"]: say("")
func _at() -> Transform3D:
	var o := g.body(by); if o == null: return p.global_transform
	var b := Basis(Vector3.UP, o.body.rotation.y); if bmode == "lift": return Transform3D(b * Basis(Vector3.UP, PI / 2), o.global_position + Vector3(0, 1.16, 0))
	var a := o.global_position + b * Vector3(0, 0.02, -0.70); var h := ray(o.global_position + Vector3(0, 0.6, 0), a + Vector3(0, 0.6, 0) + b * Vector3(0, 0, -0.25)); if h: a = Vector3(h.position.x, a.y, h.position.z) + b * Vector3(0, 0, 0.30)
	return Transform3D(b * Basis(Vector3.UP, PI), a)
# ---------- шаг
func _physics_process(d: float) -> void:
	if g == null or not g.here() or not is_instance_valid(p) or g.play.busy: return
	inv = maxf(0.0, inv - d); cd = maxf(0.0, cd - d); hcd = maxf(0.0, hcd - d)
	if acts > 0.0: acts -= d; if acts <= 0.0 and act not in ["fly", "down"]: say("")
	for h: Array in _hits.duplicate(): h[0] -= d; if h[0] <= 0.0: _hits.erase(h); g.ask(id, h[1], look())
	if gone > 0.0: return
	var fl := p.is_on_floor(); var m := g.map(); var wet := g.slip(p.position); p.weigh = g.gravity(); p.leap = 6.0 if g.gravity() > 0.7 else 5.0
	if by:
		var hh: Dictionary = g.holds.get(by, {})   # держащий улетел или отпустил, а весть потерялась
		if g.body(by) == null or hh.get("t", "") != "p" or hh.id != id or p.position.y < m.kill: held_by(0, "")
		else: return
	if zip >= 0: _zipping(d); return
	if climb: climb[3] += d / 0.38; if climb[3] >= 1.0: climb = []; p.pin = Callable(); p.velocity = Vector3.ZERO; say("")
	if climb: return
	if hang: _hanging(d); return
	_carry(d, fl)
	if fly:
		p.stun = maxf(p.stun, 0.1); p.grip = 0.05; top = maxf(top, p.position.y)
		if fl and p.velocity.y < 0.6: fly = false; down = 1.7 + randf() * 0.5; say("down"); g.sound(p, "w_thud", -2.0, randf_range(0.9, 1.1)); g.ask(id, "fell", Vector3.ZERO); if p.mine: p.shake(0.3)
	elif down > 0.0:
		down -= d; p.stun = 0.1; p.grip = 0.12 if wet else 0.30
		if down <= 0.0: say("rise", 0.55); p.stun = 0.45; bal = 60.0; inv = 0.9
	else:
		bal = minf(100.0, bal + 12.0 * d); var busy := holds(); p.grip = 0.15 if wet else 0.62; if p.stun > 0.0: p.grip *= 0.35
		var r := g.quick() * g.drag(id); var it := item(); if it: r *= clampf(1.08 - it.mass * 0.011, 0.52, 1.0)
		if busy.get("t", "") == "p":
			r *= 0.62; sta -= (18.0 if busy.mode == "lift" else 9.0) * d; if sta <= 0.0: g.ask(id, "drop", Vector3.ZERO); g.tired(id)
		elif it and it.a().get("big", false): sta = maxf(0.0, sta - it.mass * 0.10 * d)
		else: sta = minf(100.0, sta + (22.0 if p.velocity.length() < 4.0 else 13.0) * d)
		if sta < 8.0: r *= 0.75
		p.rate = r; p.pace = PACE
		if slide > 0.0:
			slide -= d; p.push = Vector3.ZERO; p.stun = 0.05; p.grip = 0.10; if slide <= 0.0 or p.velocity.length() < 1.6: slide = 0.0; say("")
			elif fmod(slide, 0.1) < d: g.ask(id, "trip", look())
		elif duck and fl and p.velocity.length() > 4.2 and able() and holds().is_empty() and _pay(8.0): slide = 0.75; say("slide"); p.velocity += p.velocity.normalized() * 2.4; g.sound(p, "w_slide", -7.0)
	_world(d, fl, m)
	if able() and not fl and hcd <= 0.0: _ledge()
	if able() and fl and slide <= 0.0: _step()
	if act == "climb" and not _ladder(d): say("")
	elif act != "climb": _ladder(d)
	if p.position.y < m.kill: _out()
	else: _zipgrab()
func _out() -> void:
	if g.phase in ["go", "count"]: gone = 99.0; p.pin = _away; g.ask(id, "out", p.position)
	else: g.ask(id, "splash", p.position); g.home(self)
	if g.phase == "go" and not holds().is_empty(): g.ask(id, "drop", Vector3.ZERO)
func _away() -> Transform3D: return Transform3D(Basis(), Vector3(0, -40, 0))
func _carry(d: float, fl: bool) -> void:   # едем вместе с тем, на чём стоим
	if is_instance_valid(ride):
		var n := ride.global_transform; var m := n * (_rx.affine_inverse() * p.global_position) - p.global_position; if m.length() < 1.5: p.move_and_collide(m); _rv = m / d
		var tw := (n.basis.orthonormalized() * _rx.basis.orthonormalized().inverse()).get_euler().y; if absf(tw) < 0.2: p.yaw += tw
	var h := ray(p.position + Vector3(0, 0.3, 0), p.position - Vector3(0, 0.16, 0), 1); var c: Node3D = h.collider if h else null
	if c and c.has_meta("mv"): ride = c; _rx = c.global_transform
	else:
		if is_instance_valid(ride) and not fl and _rv.length() < 14.0: p.velocity += _rv * 0.8
		ride = null; _rv = Vector3.ZERO
	if h and c.has_meta("tile") and fl: g.trod(int(c.get_meta("tile")))
func _world(d: float, fl: bool, m: WildPlace) -> void:   # ветер, пар, ленты, батуты, качка, молоты
	var w := m.breath(p.position + Vector3(0, 0.4, 0)); if w.y > 0.0: p.velocity.y = maxf(p.velocity.y, minf(w.y, p.velocity.y + 45.0 * d))
	elif w != Vector3.ZERO: p.velocity += w * d * ((0.35 if duck else 1.5) if fl else 0.9) * (0.5 if m.slick() and fl else 1.0)
	if fl: var f := m.flow(p.position); if f != Vector3.ZERO: p.move_and_collide(f * d)
	if m.roll != Vector2.ZERO and fl: p.velocity += Vector3(-m.roll.y, 0, m.roll.x) * d * 26.0
	if m.map in ["ship", "liner"] and p.mine: p.lean = lerpf(p.lean, m.roll.y * cos(p.yaw) * 0.9 + m.roll.x * sin(p.yaw) * 0.9, 1.0 - exp(-3.0 * d))
	for i in m.springs.size():
		var o := m.springs[i]; var v := p.position - o.position; if Vector2(v.x, v.z).length() < 1.0 and v.y < 0.62 and v.y > -0.1 and p.velocity.y < 2.0: p.velocity.y = 11.5; p.position.y = maxf(p.position.y, o.position.y + 0.42); g.boing(i); top = p.position.y
	if inv > 0.0 or fly: return
	for e: Dictionary in m.movers:
		var n: Node3D = e.n[0]
		match String(e.q.k):
			"pend": var c := n.global_transform * Vector3(0, -3.85, 0); if c.distance_to(p.position + Vector3(0, 0.5, 0)) < 0.98: _bash((p.position - c) * Vector3(1, 0, 1), 9.0, 4.5, 70.0, "iron")
			"spin":
				if e.q.has("sway"):
					var l := n.global_transform.affine_inverse() * (p.position + Vector3(0, 0.5, 0)); var sp := cos(g.clock * TAU / float(e.q.per)) * TAU / float(e.q.per) * float(e.q.sway)
					if l.x > 0.4 and l.x < 5.7 and absf(l.y) < 0.55 and absf(l.z) < 0.52 and absf(sp) * l.x > 0.8 and not (duck and fl): _bash(n.global_basis.z * -signf(sp), 3.0 + absf(sp) * l.x * 1.2, 3.0, 45.0, "wood")
			"bop": if Vector2(n.position.x - p.position.x, n.position.z - p.position.z).length() < 0.78 and p.position.y < n.position.y + 1.9 and p.position.y > n.position.y - 0.4: e.v = Vector3.ONE; _bash((p.position - n.position) * Vector3(1, 0, 1), 6.5, 2.6, 12.0, "bounce")
			"glove": var c := n.global_transform * Vector3(0, 0, -0.75); if e.get("out", false) and c.distance_to(p.position + Vector3(0, 0.55, 0)) < 0.85: _bash(-n.global_basis.z, 11.0, 3.4, 60.0, "rubber")
			"chand": if e.st == 2 and n.position.distance_to(p.position + Vector3(0, 1.0, 0)) < 1.45 and e.t < 0.2: _bash((p.position - n.position) * Vector3(1, 0, 1), 6.0, 4.0, 90.0, "iron")
func _bash(v: Vector3, k: float, up: float, b: float, snd: String) -> void: g.sound(p, "w_" + (snd if snd != "bounce" else "rubber"), 0.0, randf_range(0.8, 1.0)); hit(v.normalized() * k + Vector3.UP * up, b, "bounce" if snd == "bounce" else "world", 0); inv = maxf(inv, 0.35)
func fwd() -> Vector3: var w := Vector2(Input.get_axis("left", "right"), Input.get_axis("fwd", "back")) if p.mine and not p.bot and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else p.wish; return Basis(Vector3.UP, p.yaw) * Vector3(w.x, 0, w.y)
func _step() -> void:   # невысокий порожек
	var f := fwd(); if f.length() < 0.3 or p.velocity.y > 0.5: return
	f = f.normalized(); var a := p.position + f * 0.40 + Vector3(0, 0.46, 0); var h := ray(a, a - Vector3(0, 0.50, 0)); if h.is_empty() or h.normal.y < 0.7: return
	var up: float = h.position.y - p.position.y; if up < 0.03 or up > 0.40 or ray(p.position + Vector3(0, 0.5, 0), p.position + f * 0.45 + Vector3(0, 0.5 + up, 0)): return
	var n := p.get_floor_normal(); if up + n.dot(f) / maxf(n.y, 0.5) * 0.40 < 0.055: return
	p.move_and_collide(Vector3(0, up + 0.03, 0)); p.move_and_collide(f * 0.12)
func _ledge() -> void:   # падая мимо края, цепляемся: видно по лапам и по надписи
	if p.velocity.y > 1.5 or not holds().is_empty(): return
	var f := fwd(); f = f.normalized() if f.length() > 0.3 else look()
	for v: Vector3 in ([f, -f] if grab else [f]):
		var w := ray(p.position + Vector3(0, 0.80, 0), p.position + Vector3(0, 0.80, 0) + v * 0.72); if w.is_empty(): w = ray(p.position + Vector3(0, 0.45, 0), p.position + Vector3(0, 0.45, 0) + v * 0.72)
		if w.is_empty() or absf(w.normal.y) > 0.5: continue
		var a: Vector3 = w.position - w.normal * 0.28; a.y = p.position.y + 1.62; var h := ray(a, a - Vector3(0, 1.2, 0)); if h.is_empty() or h.normal.y < 0.7: continue
		var up: float = h.position.y - p.position.y; if up < 0.35 or up > 1.55 or ray(h.position + Vector3(0, 0.1, 0), h.position + Vector3(0, 0.95, 0)): continue
		var c: Node3D = h.collider; var at: Vector3 = Vector3(w.position.x, h.position.y - 1.12, w.position.z) + w.normal * 0.36; var x := Transform3D(Basis(Vector3.UP, atan2(w.normal.x, w.normal.z)), at)
		if h.collider.has_meta("tile") and g.map().tiles[int(h.collider.get_meta("tile"))].st >= 0.0: continue
		hang = [c, c.global_transform.affine_inverse() * x, 0.0, c.global_transform.affine_inverse() * (h.position as Vector3)]; p.pin = _hung; p.velocity = Vector3.ZERO; ride = null; say("hang"); g.sound(p, "w_grab", -5.0, 1.1); if up < 0.9 and f.dot(fwd()) > 0.3: _mantle()
		return
func _hung() -> Transform3D: return (hang[0] as Node3D).global_transform * (hang[1] as Transform3D) if hang and is_instance_valid(hang[0]) else p.global_transform
func _hanging(d: float) -> void:
	if not is_instance_valid(hang[0]): hang = []; p.pin = Callable(); say(""); return
	hang[2] += d; sta = maxf(0.0, sta - 7.0 * d); var c: Node3D = hang[0]; var lost: bool = not is_instance_valid(c) or (c.has_meta("tile") and g.map().tiles[int(c.get_meta("tile"))].st > 1.2)
	if lost or sta <= 0.0 or duck: hang = []; p.pin = Callable(); hcd = 0.8; say(""); return
	if hang[2] > 0.25 and fwd().dot(-_hung().basis.z) > 0.4: _mantle()
func _mantle() -> void:
	if hang.is_empty() or not is_instance_valid(hang[0]): hang = []; p.pin = Callable(); return
	var c: Node3D = hang[0]; var to: Vector3 = c.global_transform * (hang[3] as Vector3) + Vector3(0, 0.05, 0); climb = [p.position, Vector3(p.position.x, to.y, p.position.z), to, 0.0, c, c.global_transform.affine_inverse()]; hang = []; p.pin = _rise; say("mantle"); g.sound(p, "o_climb", -7.0, randf_range(0.95, 1.1))
func _rise() -> Transform3D:
	var t: float = climb[3]; var x: Vector3 = (climb[0] as Vector3).lerp(climb[1], smoothstep(0.0, 0.62, t)).lerp(climb[2], smoothstep(0.55, 1.0, t)); if is_instance_valid(climb[4]): x = (climb[4] as Node3D).global_transform * (climb[5] as Transform3D) * x
	return Transform3D(Basis(Vector3.UP, p.body.rotation.y), x)
func _ladder(d: float) -> bool:
	if not able() or not holds().is_empty() or hcd > 0.0: return false
	for q: Array in g.map().info.ledge:
		var o := WildPlace.v(q); var v := p.position - o; if Vector2(v.x, v.z).length() > 0.75 or v.y < -0.2 or v.y > float(q[3]) + 0.1: continue
		var f := fwd(); if f.length() < 0.3 and act != "climb": return false
		if act != "climb": if f.dot(o - p.position) < 0.0: return false
		var up := 2.8 if f.length() > 0.3 and p.pitch > -0.8 else -2.6 if f.length() > 0.3 else 0.0; p.velocity.y = up + (15.0 if up > 0 else 21.0) * p.weigh * d; p.velocity.x = (o.x - p.position.x) * 3.0; p.velocity.z = (o.z - p.position.z) * 3.0
		if act != "climb": say("climb")
		if v.y > float(q[3]) - 0.25 and up > 0.0: p.velocity = Vector3(0, 5.2, 0) + Basis(Vector3.UP, float(q[4])) * Vector3(0, 0, 2.6); hcd = 0.7; return false
		return true
	return false
func _zipgrab() -> void:   # канатная дорога: подпрыгнуть и ухватиться
	if p.is_on_floor() or not able() or hcd > 0.0 or not holds().is_empty(): return
	for i in g.map().info.zip.size(): var a := WildPlace.v(g.map().info.zip[i]); if a.distance_to(p.position + Vector3(0, 1.3, 0)) < 1.15: zip = i; zt = 0.0; p.pin = _onzip; say("zip"); g.sound(p, "w_zip", -4.0); return
func _onzip() -> Transform3D: var q: Array = g.map().info.zip[zip]; var a := WildPlace.v(q); var b := WildPlace.v(q, 3); var v := b - a; return Transform3D(Basis(Vector3.UP, atan2(-v.x, -v.z)), a.lerp(b, clampf(zt, 0, 1)) - Vector3(0, 1.32, 0))
func _zipping(d: float) -> void: var q: Array = g.map().info.zip[zip]; zt += d * (3.0 + 6.0 * zt) / WildPlace.v(q).distance_to(WildPlace.v(q, 3)); if zt >= 1.0: _unzip(2.0)
func _unzip(up: float) -> void: var x := _onzip(); zip = -1; p.pin = Callable(); p.velocity = -x.basis.z * 5.0 + Vector3.UP * up; hcd = 0.6; say("")
