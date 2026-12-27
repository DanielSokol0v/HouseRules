class_name DuelBrain extends Node
# боты «Дуэли»: видят только то, что видит человек (замах, блок, дистанцию), и реагируют с задержкой
var d: Duel
var B := {}
func fresh() -> void:
	B = {}
	for id: int in d.pub.bots: B[id] = {"tgt": 0, "re": 0.0, "wait": randf_range(0.6, 1.4), "side": 1.0, "st": 0.0, "skill": randf_range(0.30, 0.85), "seen": -1, "do": "", "dt": 0.0, "g": 0.0, "next": 0, "nt": 0.0, "far": 0.0, "tur": 0.0, "way": PackedVector3Array(), "wi": 0, "wt": 0.0, "see": true, "sw": 0.0}
func felt(id: int, by: int, kind: String) -> void:   # получил удар
	if not id in B: return
	var b: Dictionary = B[id]; if by and by != b.tgt and randf() < 0.5: b.tgt = by
	if kind in ["hit", "heavy"]: b.next = 0; b.wait = randf_range(0.0, 0.35); if randf() < b.skill: b.do = ["roll", "back", "block"][randi() % 3]; b.dt = 0.28 if b.do != "block" else 0.7; b.g = 0.0
func _physics_process(dt: float) -> void:
	if not multiplayer.is_server() or not d.here() or d.S.is_empty(): return
	for id: int in B:
		var p := d.body(id); if p == null: continue
		if d.phase != "fight" or not d.live(id) or not id in d.S.f: p.wish = Vector2.ZERO; p.dash_run = false; continue
		_think(id, p, B[id], d.S.f[id], dt)
func _think(id: int, p: Player, b: Dictionary, f: Dictionary, dt: float) -> void:
	b.re -= dt; b.wait -= dt; b.st -= dt; b.dt -= dt; b.nt -= dt; b.far -= dt; var w: String = d.pub.kit[id][0]; var blade := d.has_blade(id); var gun := d.has_gun(id)
	if b.re <= 0.0 or not d.live(b.tgt):
		b.re = randf_range(1.5, 3.0); var bl := 1e9; var best := 0
		for o: int in d.S.f: if d.live(o) and d.foes(id, o) and d.body(o): var l := Duel.flat(p.position, d.body(o).position) * (0.8 if o == b.tgt else randf_range(0.9, 1.2)); if l < bl: bl = l; best = o
		b.tgt = best
	if not d.live(b.tgt) or d.body(b.tgt) == null: p.wish = Vector2.ZERO; return
	var o := d.body(b.tgt); var e: Dictionary = d.S.f[b.tgt]; var we: String = d.pub.kit[b.tgt][0]; var g := o.position - p.position; var up := g.y; g.y = 0.0; var l := g.length(); b.sw -= dt; if b.sw <= 0.0: b.sw = 0.22; b.see = not d._wall(p.position, o.position)
	if absf(up) > 0.9: l += 1.6   # с другого яруса клинком не достать
	var need := _need(id, p, o, b, l, gun); var walk := need != Vector3.INF; if walk and (l > 4.0 or not b.see): g = _way(p, b, need, dt); g.y = 0.0; l = maxf(l, 3.6)
	p.yaw = lerp_angle(p.yaw, atan2(-g.x, -g.z), 1.0 - exp(-9.0 * dt)); p.pitch = 0.0
	# угроза: противник замахнулся и достанет
	var q := Moves.get_move(we, e.m) if e.m != "" else {}
	if "a" in q and e.n != b.seen and l < Moves.reach(we) + 0.75:
		var left_: float = q.a[0] - e.t
		if left_ < 0.24 - 0.10 * b.skill:
			b.seen = e.n; var r := randf()
			if r < b.skill:
				if q.get("kick", false): b.do = "back"; b.dt = 0.2
				elif blade and not w in Moves.GUN and randf() < 0.45 * b.skill and f.st > 25.0: b.do = "parry"; b.dt = 0.3; b.g = maxf(0.0, left_ - 0.05)
				elif blade and not w in Moves.GUN and randf() < 0.6 and f.st > 30.0: b.do = "block"; b.dt = 0.55; b.g = 0.0
				else: b.do = "roll" if randf() < 0.5 else "side"; b.dt = 0.25
	var hold := false
	if b.dt > 0.0:
		match b.do:
			"parry": b.g -= dt; hold = b.g <= 0.0
			"block": hold = true
			"roll": if d.act(id, "roll", Vector3(b.side, 0, -0.4 if not gun else 0.8).normalized()): b.do = ""
			"side": if d.act(id, "step", Vector3(b.side, 0, 0)): b.do = ""
			"back": if d.act(id, "step", Vector3.BACK): b.do = ""
	b.tur -= dt; if b.tur < -2.5 and blade and not w in Moves.GUN and l < 3.0: b.tur = randf_range(0.5, 1.3) if randf() < 0.45 else -0.5   # иногда идёт за поднятым блоком
	if b.tur > 0.0 and b.wait > 0.0 and f.m == "" and f.st > 35.0: hold = true
	var want := (Moves.reach(w) if blade else 0.8) + 0.10; if gun: want = (2.3 if w == "shotgun" else 5.5) if f.ammo > 0 or f.m == "reload" else 4.5
	if b.far > 0.0: want += 1.4
	if gun:   # держит дистанцию и стреляет
		if f.ammo <= 0 and l > 2.6: d.act(id, "reload", Vector3.ZERO)
		if l > (1.1 if w == "shotgun" else 2.0) and f.ammo > 0 and f.m in ["", "shot"] and b.see:
			hold = true; var a: Vector3 = (o.position + Vector3(0, 0.55, 0) + o.velocity * l / float(Moves.SHOT[Moves.GUN[w].get("kind", "bullet")].v) * b.skill + Vector3(0, 0.0022 * l * l if w == "bow" else 0.0, 0)) - (p.position + Vector3(0, 0.58, 0))
			if b.wait <= 0.0: b.wait = (randf_range(0.7, 1.6) - 0.4 * b.skill) * (1.45 if w in ["bow", "staff"] else 1.0) if w != "rifle" else 0.115 if randf() > 0.13 else randf_range(0.5, 1.1); var er := lerpf(0.10, 0.030, b.skill); d.shoot(id, a.normalized() + Vector3(randf_range(-er, er), randf_range(-er, er) * 0.6, randf_range(-er, er)))
		elif l < 1.3 and b.wait <= 0.0: _hit(id, b, f, e, l, w)
	elif w == "axes" and blade and b.wait <= 0.0 and l > 2.6 and l < 7.5 and f.st > 40.0 and randf() < 0.5 and d.act(id, "toss", (o.position + Vector3(0, 0.62 + 0.005 * l * l, 0) + o.velocity * l / 17.0 * b.skill - p.position - Vector3(0, 0.58, 0)).normalized()): b.wait = randf_range(1.6, 3.0)
	elif b.wait <= 0.0 and not hold and l < (Moves.reach(w) + (0.55 if f.m == "" else 0.2) if blade else 0.95): _hit(id, b, f, e, l, w)
	elif b.next > 0 and f.m.begins_with("l"): _more(id, b, f, w)
	if f.ch and f.cht > b.nt: d._loose(id)
	if d.pub.kit[id][2] != "" and f.cool <= 0.0 and randf() < dt * 0.6:
		var k: String = d.pub.kit[id][2]
		if (k == "lunge" and l > 1.6 and l < 3.4) or (k == "whirl" and l < 1.3) or (k == "shout" and l < 2.2 and f.st < 45.0): d.act(id, k, Vector3.FORWARD)
	if hold != f.g: d.guard(id, hold)
	# ноги
	if b.st <= 0.0: b.st = randf_range(0.7, 1.9); b.side = 1.0 if randf() < 0.5 else -1.0; if randf() < 0.25: b.far = randf_range(0.6, 1.4)
	var v := Vector2(b.side * 0.65, 0.0)
	if l > want + 0.35: v = Vector2(b.side * 0.35, -1.0)
	elif l < want - 0.45: v = Vector2(b.side * 0.6, 0.8)
	var dir := Basis(Vector3.UP, p.yaw) * Vector3(v.x, 0, v.y); var me := Vector2(p.position.x, p.position.z); var push := Vector2.ZERO
	if walk: v = Vector2(0, -1); dir = _way(p, b, need, dt)
	for s: Array in d.arena().solids: var c: Vector2 = me - s[0]; var m: float = c.length() - float(s[1]); if m < 0.9: push += c.normalized() * (0.9 - m) * 2.2
	var rim := minf(13.4 if d.map() == 0 else 99.0, d.ring_at(d.tm) - 1.2 if not d.back() else 99.0); if me.length() > rim: push -= me.normalized() * minf(3.0, (me.length() - rim) * 2.0 + 0.5)
	dir += Vector3(push.x, 0, push.y)
	if d.map() != 0 and not walk:   # не шагать с края в лаву и не упираться в стены
		var a := p.position + dir.limit_length(1.0) * 0.75; var c := d.arena().near(a); var e2 := c - a; e2.y = 0.0; if e2.length() > 0.22: b.side = -b.side if b.st < 0.4 else b.side; var bk := d.arena().near(p.position) - p.position; bk.y = 0.0; dir = e2 * 2.0 + bk
	var lv := Basis(Vector3.UP, p.yaw).inverse() * dir; p.wish = Vector2(lv.x, lv.z).limit_length(1.0); p.dash_run = l > want + 2.2 and not hold and f.st > 25.0
func _need(id: int, p: Player, o: Player, b: Dictionary, l: float, gun: bool) -> Vector3:   # куда идти в обход; INF: и так дойдёт
	if int(d.pub.opt.mode) == 4 and not d.on_hill(id) and l > 1.8: return Vector3(sin(id * 2.1) * 2.0, d.arena().hill_y(), cos(id * 2.1) * 2.0)
	if d.map() == 1 and d.phase == "fight":   # гейзер вот-вот ударит
		for i in ArenaMaps.VENTS.size(): var v: Vector3 = ArenaMaps.VENTS[i]; if ArenaMaps.vent(d.tm, i) >= 0.0 and Duel.flat(v, p.position) < 1.3: return v * 0.86 + Vector3(p.position.x - v.x, 0, p.position.z - v.z).normalized() * 2.0
	if not d.back() and Vector2(p.position.x, p.position.z).length() > d.ring_at(d.tm) - 1.6: return Vector3(0, d.arena().hill_y(), 0)
	if d.map() == 0: return Vector3.INF if b.see or not gun else o.position
	if absf(o.position.y - p.position.y) > 0.5 or not b.see or (l > 3.2 and not gun) or l > 11.0: return o.position
	return Vector3.INF
func _way(p: Player, b: Dictionary, to: Vector3, dt: float) -> Vector3:
	b.wt -= dt; if b.wt <= 0.0: b.wt = randf_range(0.35, 0.6); b.way = d.arena().path(p.position, to); b.wi = 1
	while b.wi < b.way.size() - 1 and Duel.flat(b.way[b.wi], p.position) < 0.35 and absf(b.way[b.wi].y - p.position.y) < 0.7: b.wi += 1
	var g: Vector3 = (b.way[b.wi] if b.wi < b.way.size() else to) - p.position; g.y = 0.0; return g.normalized() if g.length() > 0.05 else Vector3.ZERO
func _hit(id: int, b: Dictionary, f: Dictionary, e: Dictionary, l: float, _w: String) -> void:
	if f.m != "" or f.st < 22.0: b.wait = 0.25; b.far = 0.5; return
	var r := randf(); var m := "l1"
	if (e.g and l < 1.0 and r < 0.55) or not d.has_blade(id): m = "kick"
	elif r < 0.22 or (e.m in ["stag", "guardbreak"] and r < 0.75): m = "h"
	if d.act(id, m, Vector3.FORWARD): b.next = 0 if m != "l1" else randi() % 3; b.nt = randf_range(0.0, 0.6) if m == "h" and randf() < 0.4 else 0.0; b.wait = randf_range(0.7, 1.9) - 0.7 * b.skill
func _more(id: int, b: Dictionary, f: Dictionary, w: String) -> void:
	var q := Moves.get_move(w, f.m); if q.get("next", "") == "" or f.t < q.get("chain", 9.0) or f.st < 14.0: return
	if d.act(id, q.next, Vector3.FORWARD): b.next -= 1
