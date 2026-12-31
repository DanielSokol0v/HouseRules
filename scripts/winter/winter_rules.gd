class_name WinterRules extends WildRules
# правила зимних забав, только у хозяина. Подарки и гора берут правила «Потасовки»
const TIMES := {"snow": 180.0, "fire": 180.0, "loot": 180.0, "tree": 150.0}
const GOALS := {"snow": 30, "fire": 30}
func times() -> Dictionary: return TIMES
func goals_() -> Dictionary: return GOALS if g.teams() else {"snow": 15, "fire": 15}
func w() -> Winter: return g as Winter
func did(_id: int, _k: String) -> void: pass
func begin() -> void:
	t = 0.0; _a = 0.0; _b = 0.0; _c = 0.0; _w = 0.0; g.pub.erase("hill"); g.pub.hot = {}; g.pub.hung = []
	for id: int in g.S.f: g.S.snow[id] = 5 if w().game() != "fire" else 3; w()._tell(id)
	match w().game():
		"gift": for i in 4 + g.pub.score.size() / 2: _treasure()
		"tree": for i in 6 + g.pub.score.size(): _toy()
func iced(id: int, by: int) -> void:   # заморожен или взорван
	if by: g.pub.score[by] += 1; if g.teams(): g.pub.ts[g.side(by)] += 1
	g.S.back[id] = 3.0
func out(id: int, by: int) -> void:
	if g.phase == "go" and w().game() in ["snow", "fire"]: iced(id, by); return
	if g.phase == "go" and w().game() == "tree": _back(id); return
	super(id, by)
func tick(d: float) -> void:
	match w().game():
		"peak": super(d); return
		"gift": t += d; _loot(d)
		"tree": t += d; _tree(d)
		_: t += d; _rolls(d)
	var m := g.mode(); var left_: float = float(g.pub.end) - g.clock; if left_ < 31.0 and not g.pub.hot.has("fin"): g.pub.hot.fin = true; g.event("hurry")
	var top := 0; for v: int in (g.pub.ts if g.teams() else g.pub.score.values()): top = maxi(top, v)
	if left_ <= 0.0 or (m in goals_() and top >= int(goals_()[m])): if w().game() == "tree": g.event("finale")
	if left_ <= 0.0 or (m in goals_() and top >= int(goals_()[m])): _end()
func _treasure(rare := false) -> void:
	var l: Array = g.map().info.item.filter(func(q: Array) -> bool: return g.map().banks.all(func(b: Node3D) -> bool: return b.position.distance_to(WildPlace.v(q)) > 2.5) and not g.items.values().any(func(o: WildItem) -> bool: return o.global_position.distance_to(WildPlace.v(q)) < 1.0)); if l.is_empty(): l = g.map().info.item
	var r := randf(); var p := WildPlace.v(l.pick_random()) + Vector3(randf_range(-0.6, 0.6), 0.7, randf_range(-0.6, 0.6)); g.make("presb" if rare else "pres" if r < 0.55 else "pres2" if r < 0.88 else "presg", p); if rare: g.event("chest", 0, p)
func _toy(gold := false) -> void:   # игрушки прячутся по всей деревне, подальше от ёлки
	var tr: Array = g.map().info.tree; var l: Array = g.map().info.item.filter(func(q: Array) -> bool: return Vector2(q[0] - tr[0], q[2] - tr[2]).length() > 8.0 and not g.items.values().any(func(o: WildItem) -> bool: return o.global_position.distance_to(WildPlace.v(q)) < 0.8)); if l.is_empty(): return
	var p := WildPlace.v(l.pick_random()) + Vector3(randf_range(-0.7, 0.7), 0.6, randf_range(-0.7, 0.7)); g.make("orng" if gold else ["orn1", "orn2", "orn3"].pick_random(), p); if gold: g.event("golden", 0, p)
func _tree(d: float) -> void:
	_b += d; if _b > 32.0: _b = 0.0; _toy(true)
	_a -= d; if _a > 0.0: return
	_a = 0.2; var tr: Array = g.map().info.tree; var c := Vector2(tr[0], tr[2]); var n := 0
	for o: WildItem in g.items.values():
		if not o.a().has("v"): continue
		n += 1; var h := g.item_holder(o.iid); var by := h if h else o.by if g.clock - o.byt < 3.0 else 0; if by == 0 or not by in g.pub.score or Vector2(o.global_position.x, o.global_position.z).distance_to(c) > float(tr[3]) + 1.3: continue   # донесли или точно добросили
		var v: int = o.a().v; g.pub.score[by] += v; g.S.f[by].coin += v; if g.teams(): g.pub.ts[g.side(by)] += v
		g._all(&"_hang", [o.k, g.pub.hung.size()]); g.pub.hung.append(o.k); g.event("hung", by, o.global_position); g.kill(o); g._push()
	_w -= 0.2; if n < 6 + g.pub.score.size() and _w <= 0.0: _w = 1.2; _toy()
func _rolls(d: float) -> void:   # большие снежные комья: их толкают лапами, а в крепости они ещё и сходят с горы
	_b -= d; if _b > 0.0 or w().game() != "snow": return
	_b = 16.0; var n := 0; for o: WildItem in g.items.values(): n += int(o.k == "roll")
	if n < 4: var q: Array = g.map().info.item.pick_random(); g.make("roll", WildPlace.v(q) + Vector3(0, 0.8, 0), Vector3.ZERO, 45.0)
	if g.map().info.get("slide") and t > 20.0 and randf() < 0.6: g.event("rolls"); for i in 3: g.make("gsnow", WildPlace.v(g.map().info.slide.pick_random()) + Vector3(0, i * 1.5, 0), Vector3(randf_range(-1.5, 1.5), 0, 7.5), 9.0)
func strike() -> void:   # ледяная гора: лавина, глыбы, снег с неба
	var a: Array = g.pub.alive.filter(func(i: int) -> bool: return g.body(i) != null and not i in g.S.back); if a.is_empty(): return
	var p: Vector3 = g.body(a.pick_random()).position + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2)); var r := randf()
	if r < 0.35: g.event("slide"); var l: Array = g.map().info.slide; _later(1.6, func() -> void: for i in 2 + int(t > 50.0): g.make("gsnow", WildPlace.v(l.pick_random()) + Vector3(0, i * 1.2, -i * 1.6), Vector3(randf_range(-1.2, 1.2), 0, 7.0), 9.0))
	else: _rain(p, "icic" if r < 0.8 else "roll")
