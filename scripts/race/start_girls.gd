class_name StartGirls extends Node3D
# Луна и Вега: перед стартом поднимают флаги, на «поехали» машут и тают, на последнем круге встречают у финиша. Голос слышит каждый игрок у себя
const SHORT := [1, 3, 5, 6, 7, 8, 10, 11, 16]
const LONG := [2, 4, 9, 12, 13, 14, 15]
var race: Race
var g: Array[GhostGirl] = []
var _on := [0.0, 0.0]
var _rng := RandomNumberGenerator.new()
var _len := 0.0
var _at := 99.0              # сколько прошло с начала реплики
var _calm := 12.0            # пауза между замечаниями по ходу заезда
var _rank := 0
var _go := 0.0
var _s0 := 0.0
var _x0 := 0.0
var _far := false            # лидер хоть раз сменился после разгона
var _said := {}
func setup(r: Race) -> void:
	race = r; name = "Girls"; _rng.seed = hash([r.pub.map, r.pub.get("n", 0), r.pub.get("grid", [[0]])[0][0], r.karts.size()])
	for w in ["luna", "vega"]: var q := GhostGirl.born(w); q.scale = Vector3.ONE * 1.12; add_child(q); q.fade(0.0); g.append(q)
func solo() -> bool: return int(race.pub.get("n", 0) + race.pub.get("grid", [[0]])[0][0]) % 2 == 1   # этот заезд открывают девушки, а не Хохотун
func busy() -> bool: return _at < _len + 0.4
func say(n: String, now := false, db := -5.0) -> bool:
	if not n in Snd.lines or (not now and (busy() or race._line)): return false
	_len = Snd.lines[n].len; _at = 0.0; Snd.play("v_" + n, db); return true
func once(k: String, n: String) -> void: if not k in _said and say(n): _said[k] = 1
func pick(k: String, n: int) -> String: return k + str(_rng.randi_range(1, n))
func count(c: int) -> void: say("g_c%d" % c, true, -7.0); g[c % 2].wave = 0.35
func go() -> void:
	say(pick("g_go", 7), true, -4.0); _go = 0.001; _rank = race.my.rank if race.my else 0
	get_tree().create_timer(1.7).timeout.connect(func() -> void: if race.my and race._stall > -1.0 and race._stalled: say("g_b3") elif race.my and race._jumped: say(pick("g_b", 2)))
func chat(n: String) -> void: if _calm <= 0.0 and say(n): _calm = randf_range(14.0, 22.0)
func tick(d: float) -> void:
	_at += d; _calm -= d; var tr := race.place.track; var ph := race.phase; var k := race.my; var start := (ph == "intro" and race.left < 2.6) or ph == "count" or (ph == "run" and race.clock < 1.0)
	var fin := ph == "end" or (ph == "run" and race.clock > 20.0 and race.karts.values().any(func(q: Kart) -> bool: return q.lap >= tr.laps and q.prog > tr.length * (tr.laps - 0.6)))
	if ph == "intro":
		if race.left < 6.9 and solo(): once("a", "g_a%d" % LONG[_rng.randi() % LONG.size()])
		if race.left < 1.9: once("b", "g_a%d" % SHORT[_rng.randi() % SHORT.size()])
	if ph == "run" and k and not k.done and race.clock > 6.0:
		if k.rank != _rank:
			if k.rank == 1: chat("g_t1" if randf() < 0.6 else "g_t2")
			elif _rank == 1: chat("g_t3")
			elif k.rank < _rank: chat(["g_t4", "g_t5"].pick_random())
			_rank = k.rank
	if k and ph in ["load", "intro", "count"]: _s0 = k.prog + tr.length + 4.6; _x0 = k.at.x   # у каждого перед его машиной, по бокам от неё
	if _go > 0.0: _go += d
	for i in 2:
		var q := g[i]; var sd := -1.0 if i == 0 else 1.0; var s := tr.spot(0, 1.0 if fin or k == null else _s0); var p: Vector3 = s.p + s.r * (sd * (s.hw - 0.9) if fin else (_x0 if k else 0.0) + sd * 2.3); var yaw := atan2(s.t.x, s.t.z) + 0.25
		_on[i] = move_toward(_on[i], 1.0 if start or fin else 0.0, d * (1.6 if start or fin else 1.3)); q.visible = _on[i] > 0.001 or ph == "load"; q.fade(_on[i])
		if not q.visible: continue
		if race.mad: var w := race.mad.warp(p); p = Vector3(w.x, w.y, w.z)
		q.position = p; q.rotation.y = yaw
		if fin: q.raise = 1.0; q.wave = 0.30 + 0.30 * sin(race._t * 5.0 + i * 2.0)
		elif _go > 0.0: q.wave = clampf(_go / 0.55, 0.0, 1.0); q.raise = 1.0 - clampf((_go - 0.15) / 0.5, 0.0, 1.0)
		else: q.raise = 1.0 if ph == "count" and race.left < 3.4 else 0.0; q.wave = move_toward(q.wave, 0.0, d * 1.2)
