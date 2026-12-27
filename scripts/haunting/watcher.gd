class_name Watcher extends Node
# Наблюдатель: думает только у хозяина. Стоит и смотрит, бродит, ищет, гонится, теряет, тает. Любит одиноких и шумных
var d: Haunting
var on := false
var p := Vector3.ZERO
var yaw := 0.0
var st := "gone"
var t := 0.0                 # сколько ещё в этом состоянии
var act := "stand"
var fade := 0.0
var rage := 0.0
var stoop := 0.0
var tgt := 0
var path := PackedVector3Array()
var i := 0
var goal := Vector3.INF
var next_hunt := 100.0       # раньше этого не охотится
var seen := Vector3.INF      # где видел в последний раз
var lost := 0.0
var _re := 0.0
var _door := 0.0
var _dk := ""
var _send := 0.0
var _look := 0.0             # сколько секунд на него светят
var _peek: Array = []
var _saw := {}               # кого видел входящим в шкаф
var _live := 0.0
var _stuck := 0.0
var _lp := Vector3.ZERO
var hunts := 0
var log_ := {}               # для проверок: сколько раз что делал
func fresh() -> void: on = true; st = "gone"; t = randf_range(22.0, 34.0); fade = 0.0; rage = 0.0; tgt = 0; next_hunt = d.D().first; hunts = 0; _saw = {}; log_ = {}; act = "stand"; p = Vector3(0, -20, 0)
func still() -> void: on = false; st = "gone"; fade = 0.0; _tell()
func _to(s: String, sec: float) -> void: st = s; t = sec; path.clear(); i = 0; _re = 0.0; _live = 0.0; log_[s] = log_.get(s, 0) + 1
func live() -> Array: return d.S.life.keys().filter(func(q: int) -> bool: return d.S.life[q].able() and d.pos(q).y > -50.0)
func _eye(q: Vector3) -> Vector3: return q + Vector3(0, 0.85, 0)
func clear(a: Vector3, b: Vector3) -> bool: return not d.wall(a + Vector3(0, 1.75, 0), _eye(b))
func alone(id: int) -> float:   # насколько человек один, 0..1
	var b := 12.0; for o: int in live(): if o != id: b = minf(b, d.pos(o).distance_to(d.pos(id)))
	return b / 12.0
func pick() -> int:   # чаще одинокие, реже недавно раненные и лёгкая жалость к новичкам
	var l := live().filter(func(q: int) -> bool: return d.S.life[q].safe <= 0.0); if l.is_empty(): return 0
	var w := {}; var s := 0.0; for q: int in l: w[q] = 0.35 + alone(q) + 0.25 / (1.0 + d.S.score[q].hits); s += w[q]
	var r := randf() * s; for q: int in l: r -= w[q]; if r <= 0.0: return q
	return l[-1]
func faced(id: int, q: Vector3) -> float:   # смотрит ли игрок в эту сторону
	var f: Player = d.folk[id]; var g := q - f.position; g.y = 0.0; return (Basis(Vector3.UP, f.yaw) * Vector3.FORWARD).dot(g.normalized())
func hidden(q: Vector3) -> bool:   # никто не увидит, как он появится
	for id: int in live(): var l := d.pos(id).distance_to(q); if l < 6.5 or (l < 15.0 and faced(id, q) > 0.2 and clear(q, d.pos(id))): return false
	return true
func appear(q: Vector3, s: String, sec: float) -> void: p = q; _to(s, sec); fade = 1.0; stoop = 0.0; act = "stand"; rage = 0.0
func vanish(sec: float) -> void: _to("gone", sec); fade = 0.0; rage = 0.0; tgt = 0
func repel(sec: float) -> void: act = "scream"; _to("fade", 0.9); t = 0.9; next_hunt = maxf(next_hunt, sec); d._all(&"_omen", ["cry", p, 0.0, 0])
func saw_hide(id: int) -> void: if st == "hunt" and (id == tgt or d.pos(id).distance_to(p) < 9.0) and clear(p, d.pos(id)): _saw[id] = 9.0
func siege() -> void: next_hunt = 0.0; if st == "gone": t = 6.0
func finale(peace: bool) -> void:
	if peace:   # он узнал погремушку: подходит, кланяется и уходит светом
		p = Haunting.C + Vector3(0, 0, 3.0); yaw = 0.0; fade = 1.0; rage = 0.0; act = "wave"; _to("peace", 9.0)
	else: next_hunt = 0.0; vanish(7.0)
func _see(id: int) -> bool:
	if id in d.pub.hid: return false
	var q := d.pos(id); var g := q - p; var l := g.length(); var f: Player = d.folk[id]; var far: float = d.D().see * (1.25 if f.lit else 0.85) * (0.6 if f.low_walk else 1.0); if l > far or absf(g.y) > 2.6: return false
	g.y = 0.0; if l > 2.2 and (Basis(Vector3.UP, yaw) * Vector3.FORWARD).dot(g.normalized()) < 0.25: return false
	return clear(p, q)
func _hear() -> Dictionary:   # самое громкое, что доносится; через этажи слышно хуже
	var b := {}; var k := 0.12
	for q: Dictionary in d.S.noise.l: var g: Vector3 = q.p - p; var l := Vector2(g.x, g.z).length() + absf(g.y) * 2.2; var v: float = 1.0 - l / (q.r * 1.15); if v > k: k = v; b = q
	return b
func go(to: Vector3, sp: float, dt: float, near := 0.5) -> bool:
	if Vector2(p.x - to.x, p.z - to.z).length() < near and absf(p.y - to.y) < 1.4: return true
	_re -= dt; var nav := d.manor().nav
	if _re <= 0.0 or goal.distance_to(to) > 1.5: _re = 0.4 if st == "hunt" else 1.2; goal = to; path = nav.path(p, to); i = 0
	if path.is_empty(): return true
	if _door > 0.0:   # вежливый: сперва берётся за ручку
		_door -= dt; act = "stand"; if _door <= 0.0 and _dk != "" and not d.locked(_dk): d.pub.open[_dk] = true; d._push()
		return false
	while i < path.size() - 1 and Vector2(p.x - path[i].x, p.z - path[i].z).length() < 0.35: i += 1
	var q := path[i]; var g := q - p; var h := Vector2(g.x, g.z).length(); var m := d.manor(); stoop = 0.0
	for k: String in m.leaves:
		var lf: Dictionary = m.leaves[k]; if absf(lf.p.y - p.y) > 1.0: continue
		var l := Vector2(lf.p.x - p.x, lf.p.z - p.z).length(); if l < 1.0: stoop = 1.0
		if l < 1.15 and not d.pub.open[k] and not d.locked(k) and (h < 0.05 or (lf.p - p).dot(g) > 0.0): _dk = k; _door = 1.5 if st == "hunt" else 1.1; d._all(&"_omen", ["handle", lf.p, 0.0, m.leaves.keys().find(k)]); return false
	if i >= path.size() - 1 and h < 0.4: return true
	var v := minf(sp * dt, g.length()); p += g.normalized() * v; if h > 0.05: yaw = lerp_angle(yaw, atan2(-g.x, -g.z), 1.0 - exp(-9.0 * dt))
	_stuck += dt; if _stuck > 1.5: _stuck = 0.0; if _lp.distance_to(p) < 0.2: path.clear(); _re = 0.0
	if _stuck == 0.0: _lp = p
	return false
func face(q: Vector3, dt: float) -> void: var g := q - p; if Vector2(g.x, g.z).length() > 0.2: yaw = lerp_angle(yaw, atan2(-g.x, -g.z), 1.0 - exp(-6.0 * dt))
func hunt(id: int) -> void:
	tgt = id; _to("alert", 0.75); act = "scream"; rage = 1.0; lost = 0.0; seen = d.pos(id); hunts += 1; d._all(&"_omen", ["cry", p, 0.0, 0]); if hunts % 2 == 1: d._say("h_hunt" if randf() < 0.6 else "h_hunt2", 25.0)
func _lit_up(dt: float) -> bool:   # на него светят или к нему подошли
	var hot := false
	for id: int in live():
		var l := d.pos(id).distance_to(p); if l < 4.0 and absf(d.pos(id).y - p.y) < 1.5: return true
		if d.folk[id].lit and l < 15.0 and faced(id, p) > 0.95 and clear(p, d.pos(id)): hot = true
	_look = _look + dt if hot else maxf(0.0, _look - dt); return _look > 2.6
func tick(dt: float) -> void:
	if not on: return
	t -= dt; next_hunt -= dt; _live += dt; for k: int in _saw.keys(): _saw[k] -= dt; if _saw[k] <= 0.0: _saw.erase(k)
	var K := d.D(); var late := d.stage() in ["hold", "run"]; var keen: bool = next_hunt <= 0.0 and (late or d.S.fear > 38.0)
	match st:
		"gone": if t <= 0.0: _come(keen, late)
		"watch":
			act = "stand"; if tgt in d.folk: face(d.pos(tgt), dt)
			if _lit_up(dt):
				_look = 0.0; if keen and randf() < 0.45: hunt(tgt if tgt else pick())
				else: d.S.fear = minf(100.0, d.S.fear + 7.0); vanish(randf_range(14.0, 26.0)); d._all(&"_omen", ["melt", p, 0.0, 0])
			elif t <= 0.0:
				if keen and tgt in live(): hunt(tgt)
				else: vanish(randf_range(12.0, 24.0))
		"patrol", "search": _roam(dt, K, keen)
		"alert": face(seen, dt); if t <= 0.0: _to("hunt", 38.0); act = "hunt"
		"hunt": _chase(dt, K, late)
		"grab": if t <= 0.0: _to("fade", 0.7); act = "scream"
		"fade":
			if t <= 0.0: d.S.fear = minf(d.S.fear, maxf(18.0, d.S.fear - 45.0)); next_hunt = K.gap * (0.45 if late else 1.0) * randf_range(0.85, 1.2) if next_hunt < K.gap * 0.4 else next_hunt; vanish(8.0 if late else randf_range(16.0, 30.0))
			elif t < 0.6: fade = 0.0
		"peace": act = "wave" if t > 4.0 else "stand"; fade = 1.0 if t > 2.5 else 0.0; if t <= 0.0: on = false; d._all(&"_omen", ["free", p, 0.0, 0])
	_send -= dt; if _send <= 0.0: _send = 0.066; _tell()
func _tell() -> void: d._all(&"_mon", [p, yaw, st, act, fade, rage, stoop, tgt])
func _come(keen: bool, late: bool) -> void:   # откуда появиться
	var id := pick(); if id == 0: t = 4.0; return
	var c := d.pos(id); var nav := d.manor().nav
	if not keen or randf() < 0.25 and not late:
		for k in 40:   # стоит и смотрит: там, откуда его видно, но не сразу
			var q := nav.some(c, 5.5, 13.0, 60); if q == Vector3.INF or absf(q.y - c.y) > 1.0: continue
			if clear(q, c) and faced(id, q) < 0.55: tgt = id; appear(q, "watch", randf_range(7.0, 12.0)); face(c, 1.0); _look = 0.0; return
	for k in 30:
		var q := nav.some(c, 7.0 if late else 9.0, 24.0, 60); if q == Vector3.INF or not hidden(q): continue
		if nav.path(q, c).is_empty(): continue
		if d.stage() == "hold" and d.ringed(q): continue
		tgt = id; appear(q, "patrol", randf_range(35.0, 60.0)); yaw = randf() * TAU; seen = c if keen else Vector3.INF; if d.stage() == "run": rage = 0.6
		return
	t = 3.0
func _spot() -> int:   # кого он сейчас видит
	var b := 0; var bl := 1e9; for id: int in live(): if d.S.life[id].safe <= 0.0 and _see(id): var l := d.pos(id).distance_to(p); if l < bl: bl = l; b = id
	return b
func _roam(dt: float, K: Dictionary, keen: bool) -> void:
	rage = move_toward(rage, 0.0, dt * 0.4); var b := _spot()
	if b:
		if keen or d.pos(b).distance_to(p) < 3.2: hunt(b); return
		tgt = b; act = "stand"; face(d.pos(b), dt); if _lit_up(dt) or _live > 6.0: _look = 0.0; vanish(randf_range(14.0, 24.0)); d._all(&"_omen", ["melt", p, 0.0, 0])
		return
	var n := _hear()
	if n and (st == "patrol" or n.p.distance_to(goal) > 4.0): seen = n.p; tgt = 0; if st != "search": _to("search", 26.0)
	if t <= 0.0: vanish(randf_range(14.0, 28.0)); return
	if seen != Vector3.INF:
		act = "stand"
		if go(seen, 2.9 if st == "search" else 1.9, dt, 1.1):
			seen = Vector3.INF; act = "search"; _peek = []; _door = 0.0; _pause = 3.6
			var m := d.manor(); for h in m.hides.size(): if m.hides[h].p.distance_to(p) < 6.5 and randf() < K.peek: _peek.append(h)
		return
	if _pause > 0.0: _pause -= dt; act = "search"; return
	act = "stand"
	if _peek:
		var h: int = _peek[0]; var m := d.manor(); var at: Vector3 = m.hides[h].p + Basis(Vector3.UP, m.hides[h].yaw) * Vector3(0, 0, 1.0)
		if go(at, 2.2, dt, 0.7): _peek.pop_front(); _open_hide(h)
		return
	if _wander == Vector3.INF or go(_wander, 1.7, dt, 0.8):
		var c := d.pos(tgt) if tgt in d.folk else p; if c.y < -50.0: c = p
		_wander = d.manor().nav.some(c, 3.0, 12.0, 60); if randf() < 0.4: _pause = randf_range(1.0, 2.5)
var _pause := 0.0
var _wander := Vector3.INF
func _open_hide(h: int) -> void:
	d._all(&"_omen", ["wardrobe", d.manor().hides[h].p, 0.0, h])
	for id: int in d.pub.hid.keys(): if d.pub.hid[id] == h: tgt = id; _grab(id)
func _grab(id: int) -> void: d.hurt(id); if st != "fade": _to("grab", 1.1); act = "grab"; rage = 1.0
func _chase(dt: float, K: Dictionary, late: bool) -> void:
	if not tgt in live():
		var b := _spot()
		if b == 0: _to("search", 12.0); return
		tgt = b
	var q := d.pos(tgt); var l := q.distance_to(p); act = "hunt"; rage = 1.0
	if tgt in d.pub.hid:
		if tgt in _saw:
			var h: Dictionary = d.manor().hides[d.pub.hid[tgt]]; if go(h.p + Basis(Vector3.UP, h.yaw) * Vector3(0, 0, 1.0), K.run, dt, 0.75): _open_hide(d.pub.hid[tgt])
		else: seen = q + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3)); _to("search", 16.0)
		return
	if d.stage() == "hold" and d.ringed(q) and d.flames() >= 4:   # огонь не пускает: ходит вокруг
		var o := p - Haunting.C; o.y = 0.0; var a := atan2(o.x, o.z) + dt * 0.55; if o.length() < 5.4: p = p.lerp(Haunting.C + Vector3(sin(a), 0, cos(a)) * 4.6, 1.0 - exp(-3.0 * dt)); p.y = Haunting.C.y; face(Haunting.C, dt); act = "stand"
		else: go(Haunting.C + Vector3(sin(a), 0, cos(a)) * 4.6, K.run * 0.7, dt, 0.5)
		for id: int in live(): if not d.ringed(d.pos(id)) and d.pos(id).distance_to(p) < 6.0: tgt = id
		if t <= 0.0: vanish(6.0)
		return
	var see := clear(p, q) or l < 1.6; if see: lost = 0.0; seen = q
	else: lost += dt
	if lost > 4.5 or t <= 0.0: tgt = 0; _to("search", 14.0); return
	if l < 1.25 and absf(q.y - p.y) < 1.3 and see: face(q, 1.0); _grab(tgt); return
	if see and l < 3.0 and absf(q.y - p.y) < 0.5: _door = 0.0; var g := q - p; g.y = 0.0; p += g.normalized() * minf(K.run * dt, l); var nv := d.manor().nav; var j := nv.near(p); if j >= 0: p.y = lerpf(p.y, nv.a.get_point_position(j).y, 0.3)
	if see and l < 3.0 and absf(q.y - p.y) < 0.5: face(q, dt * 2.0); path.clear(); _re = 0.0
	else: go(q if see else seen, K.run * (1.06 if late else 1.0), dt, 0.6)
