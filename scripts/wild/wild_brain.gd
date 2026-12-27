class_name WildBrain extends Node
# кукла Хохотуна у хозяина: выбирает цель по правилам игры, не бежит в пропасть, дерётся теми же приёмами
var g: Wild
var b: WildBody
var goal := Vector3.ZERO
var foe := 0
var _re := 0.0
var _act := 0.0
var _side := 1.0
var _stuck := 0.0
var _was := Vector3.ZERO
var _busy := 0.0
var skill := randf_range(0.5, 1.0)
func _near(l: Array) -> int:
	var best := 0; var bd := 1e9
	for id: int in l: if id != b.id and g.body(id) and g.foe(b.id, id) and g.bodies.get(id, b).gone <= 0.0 and g.body(id).position.y > -20.0: var d := g.body(id).position.distance_to(b.p.position) * randf_range(0.8, 1.2); if d < bd: bd = d; best = id
	return best
func _think() -> void:
	var p := b.p; foe = _near(g.folk.keys()); goal = g.body(foe).position if foe else p.position; var hv := b.holds(); var it := b.item()
	match g.mode():
		"king": if g.phase == "go" and g.map().hills: var h := g.map().hills[int(g.pub.get("hill", 0))]; if h.distance_to(p.position) > 1.6: goal = h; foe = foe if foe and g.body(foe).position.distance_to(p.position) < 2.0 else 0
		"team": if g.phase == "go" and b.id % 2 == 0: goal = g.map().hills[g.pub.zones[(-b.id / 2) % 2]] if not foe or g.body(foe).position.distance_to(p.position) > 3.0 else goal
		"storm": if g.phase == "go" and (b.id + int(g.clock / 5.0)) % 4 != 0: foe = 0; var l: Array = g.map().info.spawn.filter(func(q: Array) -> bool: return _solid(WildPlace.v(q))); goal = WildPlace.v(l[(absi(b.id) * 7 + int(g.clock / 6.0)) % l.size()]) if l else p.position   # тут важнее уцелеть
		"ball":
			var o: WildItem = g.items.get(g.pub.get("ball", 0)); if is_instance_valid(o) and b.id % 3 != 0:
				var q := WildPlace.v(g.map().info.goal[1 - g.side(b.id)]); var v := (q - o.global_position) * Vector3(1, 0, 1); goal = o.global_position - v.normalized() * 1.2; foe = 0; if p.position.distance_to(o.global_position) < 1.9 and (o.global_position - p.position).normalized().dot(v.normalized()) > 0.4: goal = o.global_position + v.normalized()
		"loot":
			if it and it.a().has("v"): goal = WildPlace.v(g.map().info.bank[g.side(b.id)]); foe = 0
			elif hv.is_empty():
				var bd := 1e9; for o: WildItem in g.items.values(): if o.a().has("v") and not g.item_holder(o.iid) and o.global_position.y > g.map().kill: var d := o.global_position.distance_to(p.position); if d < bd: bd = d; goal = o.global_position; foe = foe if foe and g.body(foe).position.distance_to(p.position) < 1.4 else 0
	if hv.is_empty() and randf() < 0.35 and g.mode() in ["last", "storm", "team", "king"]:   # подобрать оружие поблизости
		for o: WildItem in g.items.values(): if not g.item_holder(o.iid) and o.global_position.distance_to(p.position) < 4.0 and not o.a().has("no") and o.fuse < 0.0: goal = o.global_position; foe = 0; break
func _solid(o: Vector3) -> bool: var h := b.ray(o + Vector3(0, 0.7, 0), o - Vector3(0, 1.3, 0)); return not h.is_empty() and h.position.y > g.map().kill + 0.2 and not (h.collider.has_meta("tile") and g.map().tiles[int(h.collider.get_meta("tile"))].st >= 0.0)
func _physics_process(d: float) -> void:
	if not is_instance_valid(b): return
	var p := b.p; if not g.here() or not is_instance_valid(p) or b.gone > 0.0 or g.phase in ["count", "over", "round"]: if is_instance_valid(p): p.wish = Vector2.ZERO
	if not g.here() or not is_instance_valid(p) or b.gone > 0.0 or g.phase in ["count", "over", "round"]: return
	_re -= d; _act -= d; _busy = maxf(0.0, _busy - d); if _re <= 0.0: _re = randf_range(0.35, 0.7); _think()
	if b.by: if _act <= 0.0: _act = randf_range(0.14, 0.3); b.jump()
	if b.by: return
	if b.hang: if _act <= 0.0: _act = 0.6; b._mantle()
	if b.hang: return
	var v := (goal - p.position) * Vector3(1, 0, 1); var l := v.length(); var hv := b.holds(); var it := b.item()
	if hv.get("t", "") == "p" or (it and it.a().has("boom")):   # несём: к ближайшему краю и бросаем
		if hv.get("t", "") == "p" and hv.mode == "hold" and _act <= 0.0: _act = 0.8; b.lift()
		var e := _edge(); v = e - p.position; l = v.length(); if (l < 1.5 or _busy <= 0.0) and _act <= 0.0: p.yaw = atan2(-v.x, -v.z); p.pitch = 0.1; b.throw(); _act = 0.8
	else: _busy = 3.0
	v = v.normalized() if l > 0.05 else b.look(); var go := v; var ok := _solid(p.position + v * 0.95)
	if not ok and p.is_on_floor():   # впереди пусто: перепрыгнуть или обойти
		var far := false; for k: float in [2.2, 3.0]: if _solid(p.position + v * k): far = true; break
		if far and p.velocity.length() > 3.6 and b.able(): p.velocity.y = p.leap; go = v
		elif far:
			go = v if _solid(p.position + v * 0.55) else v * 0.2
		else:
			go = Vector3.ZERO; for a: float in [0.7, -0.7, 1.4, -1.4, 2.2, -2.2]: var w := v.rotated(Vector3.UP, a * _side); if _solid(p.position + w * 1.0): go = w; break
	p.wish = Vector2(go.x, go.z).rotated(p.yaw) if go != Vector3.ZERO else Vector2.ZERO; p.yaw = lerp_angle(p.yaw, atan2(-v.x, -v.z), 1.0 - exp(-9.0 * d)); p.wish = Vector2((Basis(Vector3.UP, -p.yaw) * go).x, (Basis(Vector3.UP, -p.yaw) * go).z); p.dash_run = l > 2.6 and b.sta > 30.0; p.pitch = 0.0
	if l < 0.8 and foe: p.wish *= 0.2
	_stuck = _stuck + d if p.position.distance_to(_was) < 0.02 and p.wish.length() > 0.4 else 0.0; _was = p.position; if _stuck > 0.5: _stuck = 0.0; _side = -_side; if p.is_on_floor(): p.velocity.y = p.leap
	if _act > 0.0 or not b.able(): return
	if foe and g.body(foe) == null: foe = 0
	if foe and hv.get("t", "") != "p":
		var e := g.body(foe).position - p.position; var r := e.length(); p.yaw = lerp_angle(p.yaw, atan2(-e.x, -e.z), 0.5) if r < 2.2 else p.yaw
		if it and not it.a().get("w", false) and r < 6.0 and r > 1.5: p.yaw = atan2(-e.x, -e.z); p.pitch = 0.1; b.throw(); _act = 1.0
		elif r < (2.0 if it else 1.35) and absf(e.y) < 1.0:
			var q := randf(); _act = randf_range(0.35, 0.9) / skill
			if it or q < 0.55: b.punch()
			elif q < 0.75: b.shove()
			else: b.take(true)
		elif r < 3.0 and r > 2.0 and p.dash_run and randf() < 0.02: b.punch(); _act = 1.0
	elif hv.is_empty() and l < 1.5 and not foe: b.take(true); _act = 0.7
	if g.mode() == "ball" and g.pub.get("ball", 0) in g.items and hv.is_empty(): var o: WildItem = g.items[g.pub.ball]; if is_instance_valid(o) and o.global_position.distance_to(p.position) < 1.9: b.punch() if randf() < 0.7 else b.shove(); _act = randf_range(0.4, 0.8)
func _edge() -> Vector3:   # ближайшее место, за которым ничего нет
	var p := b.p.position; var best := p + Vector3(6, 0, 0); var bd := 99.0
	for i in 12: var a := TAU * i / 12.0; var v := Vector3(cos(a), 0, sin(a)); for k in range(1, 9): if not _solid(p + v * k): if k < bd: bd = k; best = p + v * (k - 0.3)
	return best
