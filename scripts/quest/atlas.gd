class_name Atlas
# раскладка мира по зерну: какие плитки где лежат, что на них стоит, комнаты подземелий. Одинаково у всех игроков; моделей тут нет
const R := 24.0              # угол плитки
const AP := 20.785           # до середины грани
const STEP := 42.07          # между серединами плиток
const DEEP_Y := -150.0
const CELL := 4.0
const TABLE := -1.9          # столешница
static func hub(k: int) -> Vector3: return Vector3.ZERO if k == 0 else Vector3(sin((k - 1) * TAU / 6), 0, cos((k - 1) * TAU / 6)) * STEP   # 0 деревня, 1..6 вокруг
static func slot(k: int, s: int, r := 13.5) -> Vector3: var a := s * TAU / 6 + TAU / 12; return hub(k) + Vector3(sin(a), 0, cos(a)) * r
static func face(s: int) -> float: return s * TAU / 6 + TAU / 12   # лицом к середине плитки
static func tile(p: Vector3) -> int:   # на какой плитке точка, -1 нигде
	if p.y < -20.0: return -1
	var b := -1; var d := 999.0
	for k in 7: var g := Vector2(p.x - hub(k).x, p.z - hub(k).z).length(); if g < d: d = g; b = k
	if d > R: return -1
	var q := p - hub(b)
	for e in 6: var a := e * TAU / 6; if q.x * sin(a) + q.z * cos(a) > AP + 0.3: return -1
	return b
static func make(sd: int, story: String) -> Dictionary:
	var g := RandomNumberGenerator.new(); g.seed = sd; var st: Dictionary = Tale.STORIES[story]; var use: Array = st.keys.keys()
	for b: String in Tale.BIOMES: if Tale.BIOMES[b].get("deep", "") == st.end: use.append(b)
	var rest: Array = Tale.BIOMES.keys().filter(func(b: String) -> bool: return b != "village" and not b in use); _mix(g, rest)
	while use.size() < 6: use.append(rest.pop_back())
	_mix(g, use); var tiles: Array = ["village"] + use; var P := {"seed": sd, "story": story, "tiles": tiles, "spots": [], "deeps": [], "lock": ["yrb", "byr", "rby"][g.randi() % 3]}
	var add := func(sc: String, p: Vector3, yaw: float, k: int, x := {}) -> Dictionary: var s := {"id": P.spots.size(), "sc": sc, "p": p, "yaw": yaw, "tile": k, "r": 2.6}; s.merge(x, true); P.spots.append(s); return s
	# деревня: дома по кругу, жители перед ними
	var V := hub(0)
	for q: Array in [["owl", 0, 9.2, -0.16, "owl"], ["tavern", 1, 10.4, 0.0, ""], ["cat", 1, 9.2, 0.42, "cat"], ["bear", 2, 10.6, 0.0, "bear"], ["mole", 3, 13.2, 0.0, "mole"], ["hedge", 4, 9.6, 0.22, "hedge"], ["beaver", 5, 9.4, -0.20, "beaver"], ["board", 5, 11.6, 0.30, ""]]:
		var a: float = face(q[1]) + q[3]; add.call(q[0], V + Vector3(sin(a), 0, cos(a)) * float(q[2]), a, 0, {"folk": q[4]})
	add.call("well", V, 0.3, 0)
	# побочные вещи по подходящим плиткам
	var want := {}; for k in range(1, 7): want[k] = []
	for s: String in Tale.SIDES:
		var ok: Array = range(1, 7).filter(func(k: int) -> bool: return tiles[k] in Tale.SIDES[s]["in"]); if ok.is_empty(): ok = range(1, 7)
		ok.sort_custom(func(a: int, b: int) -> bool: return want[a].size() < want[b].size()); want[ok[0]].append(Tale.SIDES[s].spot)
	var wild := ["shrine", "idol", "mono", "stone", "cart", "dig", "camp", "cauldron", "shrine", "mimic", "dig"]; _mix(g, wild)
	for k in range(1, 7):
		var b: String = tiles[k]; var sl := range(6); _mix(g, sl); var L: Array = []
		if b in st.keys: L.append(st.keys[b])
		if Tale.BIOMES[b].has("deep"): L.append("gate")
		L.append_array(want[k]); L.append("chest"); if b == "snow" and st.keys.get("snow", "") != "k_ball": L.append("snowman")
		while L.size() < 6 and wild: L.append(wild.pop_back())
		for i in mini(6, L.size()):
			var s: int = sl[i]; var sc: String = L[i]; var far := 16.0 if sc == "gate" else 13.5; var x := {"slot": s}
			if sc == "gate": x.deep = Tale.BIOMES[b].deep; x.r = 5.6 if x.deep == "castle" else 4.8
			elif sc in ["k_needle", "icec", "kite"]: x.r = 3.6
			elif sc in ["k_match", "cart", "k_shears"]: x.r = 3.4
			add.call(sc, slot(k, s, far), face(s), k, x)
		var fr := range(6); _mix(g, fr); var kinds: Array = Tale.BIOMES[b].foes
		for i in (2 if k % 2 else 1): var a: float = fr[i] * TAU / 6; add.call("foe", hub(k) + Vector3(sin(a), 0, cos(a)) * 11.5, a, k, {"foes": [kinds[g.randi() % 3], kinds[g.randi() % 3], kinds[g.randi() % 3]], "r": 3.4})
	# на столешнице за краем мира: то, что ведущий спрятал
	for q: Array in [["mark", 82.0, 2.05], ["mark", 86.0, PI + 0.22], ["chest", 80.0, -1.25]]: add.call(q[0], Vector3(sin(q[2]) * q[1], TABLE, cos(q[2]) * q[1]), q[2], -1)
	var n := 0
	for s: Dictionary in P.spots.duplicate(): if s.sc == "gate": P.deeps.append(_deep(g, s, n, s.deep == st.end, P, add)); s.to = n; n += 1
	return P
static func _mix(g: RandomNumberGenerator, a: Array) -> void: for i in range(a.size() - 1, 0, -1): var j := g.randi() % (i + 1); var t: Variant = a[i]; a[i] = a[j]; a[j] = t
const DIR: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
static func _deep(g: RandomNumberGenerator, gate: Dictionary, n: int, main: bool, P: Dictionary, add: Callable) -> Dictionary:
	var at := Vector3(n * 260.0 - 260.0, DEEP_Y, 0); var way: Array[Vector2i] = [Vector2i.ZERO]; var long := 5 if main else 3; var tr := 0
	while way.size() < long and tr < 400:   # главный ход не пересекает себя
		tr += 1; var q: Vector2i = way[-1] + DIR[g.randi() % 4]; if q in way or DIR.filter(func(d: Vector2i) -> bool: return q + d in way).size() > 1: continue
		way.append(q)
	var kind := {}; var jobs: Array = ["entry", "guard", "riddle", "trap", "boss"] if main else ["entry", "guard", "vault"]; var halls: Array = []   # [откуда, куда, вид]
	for i in way.size(): kind[way[i]] = jobs[i] if i < way.size() - 1 else jobs[-1]; if i > 0: halls.append([way[i - 1], way[i], "lock" if main and i == way.size() - 1 else ""])
	var more: Array = ["treasure", "altar", "secret"] if main else ["prison"]; var m := 0; tr = 0
	while m < more.size() and tr < 900:   # боковые комнаты
		tr += 1; var from: Vector2i = way[1 + g.randi() % maxi(1, way.size() - 2)]; var q: Vector2i = from + DIR[g.randi() % 4]; if q in kind: continue
		kind[q] = more[m]; halls.append([from, q, "secret" if more[m] == "secret" else ""]); m += 1
	var D := {"n": n, "th": gate.deep, "at": at, "kind": kind, "halls": halls, "main": main, "gate": gate.id}; var c := func(q: Vector2i) -> Vector3: return at + Vector3(q.x * 4 * CELL, 0, q.y * 4 * CELL)
	var put := func(sc: String, q: Vector2i, x: float, z: float, o := {}) -> void: var p: Vector3 = c.call(q) + Vector3(x, 0, z); add.call(sc, p, atan2(x, z), -2, o.merged({"deep_n": n}))
	var foes: Array = {"crypt": ["sheet", "spool", "moth"], "castle": ["dummy", "scis", "pin"], "cave": ["sock", "slime", "pin"]}[gate.deep]
	for q: Vector2i in kind:
		match kind[q]:
			"entry": put.call("out", q, -4.3, -4.3, {"r": 2.4}); put.call("clue" if main else "chest", q, 4.2, 4.2)
			"guard": put.call("foe", q, 0.0, 0.6, {"foes": [foes[0], foes[1], foes[g.randi() % 3]], "r": 4.4}); put.call("trap", q, 4.0, -4.0)
			"riddle": put.call("lever", q, -4.2, 4.2); put.call("foe", q, 0.0, 0.6, {"foes": [foes[1], foes[2], foes[g.randi() % 3]], "r": 4.4})
			"trap": put.call("prisoner", q, 4.2, 4.2); put.call("trap", q, -4.0, 4.0); put.call("chest", q, 4.2, -4.2)
			"treasure": put.call("deepchest", q, 0.0, 3.0); put.call("mimic", q, -4.0, 4.0)
			"altar": put.call("altar", q, 0.0, 2.6)
			"prison": put.call("prisoner", q, 0.0, 3.4)
			"vault": put.call("foe", q, 0.0, 0.6, {"foes": [foes[0], foes[1], foes[2]], "r": 4.4, "hard": 1}); put.call("deepchest", q, 4.0, 4.0); put.call("shrine", q, -4.0, 4.0)
			"secret": put.call("mark", q, 0.0, 2.0); put.call("chest", q, 3.8, 3.8)
			"boss": put.call("boss", q, 0.0, 3.4, {"r": 3.6})
	for h: Array in halls: if h[2] == "secret": var d: Vector2i = h[1] - h[0]; var v := Vector3(d.x, 0, d.y); add.call("secret", c.call(h[0]) + v * 5.0, atan2(v.x, v.z), -2, {"deep_n": n, "r": 2.2}); D.secret = [c.call(h[0]) + v * 6.0, atan2(-v.x, -v.z)]
	for h: Array in halls: if h[2] == "lock": var d: Vector2i = h[1] - h[0]; var v := Vector3(d.x, 0, d.y); D.lock = [c.call(h[0]) + v * 6.0, atan2(-v.x, -v.z)]
	D.start = c.call(Vector2i.ZERO); return D
static func room(D: Dictionary, p: Vector3) -> Vector2i: var q := p - (D.at as Vector3); return Vector2i(roundi(q.x / 16.0), roundi(q.z / 16.0))
