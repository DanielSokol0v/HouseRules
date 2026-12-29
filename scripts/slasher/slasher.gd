class_name Slasher extends Node
# режим «Маньяк»: правила. Решает хозяин комнаты, остальные просят. Экран рисует slasher_ui.gd, боты думают в brain.gd
const PARTS := {"wheel": ["Колесо", 6.0], "battery": ["Аккумулятор", 5.0], "canister": ["Канистра", 5.0], "keys": ["Ключи", 1.5]}
const TOOLS := {"medkit": "Аптечка", "cracker": "Петарды", "toolbox": "Инструменты", "oars": "Вёсла"}
const OPTS := [["pick", "Кто маньяк", [0, 1, 3]], ["kind", "Каким будет", [0, 6, 1, 2, 3, 4, 5]], ["time", "Минут на побег", [8, 10, 12, 15]]]
const SPAWN := [[-33, 33.5], [33, 28.5], [-36, 15], [35.5, 11], [-9, 24], [17, -27], [-25, -23], [12, 14], [-9, -14.5], [33, -14], [1, -9], [-24, 26]]
var play: PlayHall
var ui: SlasherUI
var phase := "off"           # off wait intro play over
var pub := {}                # общее для всех, приходит от хозяина
var opt := {"pick": 0, "kind": 0, "fill": 0, "time": 12}   # fill: боты, только для проверок, в игре одни живые
var left := 0.0
var folk := {}               # id -> Player: люди и боты
var job := {}                # что делаю сам: {do, k, t, need}
var jobs := {}               # чужие дела: id -> do
var cool := 0.0
var dash_cool := 0.0
var _use := {}
var _held := false
var _ub := 9.0
var _slow := 0.0
var _slow_k := 1.0
var _fast := 0.0
var _dash := 0.0
var _chase := 0.0            # сколько секунд подряд маньяк видит жертву
var _beat := 0.0
var _things := {}            # лежащие вещи: номер -> узел
var _seats := {}
var _spec: Camera3D
var _spec_id := 0
var _spy := 0.0              # подсказка Хохотуна: видно всех
var _was := "off"
var _old := {}
var _near_k := 99.0          # как близко маньяк
var _swing := -1.0
var _music := ""
var _car_on: AudioStreamPlayer3D
# только у хозяина
var S := {}
var came := {}
var _turns := {}             # кто сколько раз был маньяком
var brain: SlasherBrain
var pw: SlasherPowers
var eerie := 0.0             # насколько близко Призрачный: рябит в глазах
var fav := {}                # кто каким маньяком хочет быть
func _ready() -> void: name = "Slasher"; ui = SlasherUI.new(); ui.d = self; play.hud.add_child(ui); brain = SlasherBrain.new(); brain.d = self; add_child(brain); pw = SlasherPowers.new(); pw.d = self; add_child(pw)
func _exit_tree() -> void: Voice.rule = Callable(); Voice.ears = []; Gfx.dread(0.0)
func on() -> bool: return phase != "off"
func here() -> bool: return on() and play.place != null and play.place.id == "camp"
func camp() -> CampPlace: return play.place as CampPlace
func killer() -> int: return pub.get("killer", 0)
func bad() -> bool: return phase in ["intro", "play", "over"] and killer() == Net.me()
func st(id: int) -> int: return pub.st[id][0] if "st" in pub and id in pub.st else Life.DEAD
func mine() -> int: return st(Net.me())
func able(id: int) -> bool: return st(id) in [Life.OK, Life.HURT]
func runners() -> Array: return pub.get("st", {}).keys()
func who(id: int) -> Array: return pub.get("names", {}).get(id, ["Кто-то", "rat"])
var _k := {}
var _kn := ""
func K() -> Dictionary:   # против толпы маньяк быстрее приходит в себя
	var n: int = pub.get("cast", []).size() - 1; var sg: String = str(n) + pub.get("kind", "butcher"); if sg == _kn: return _k
	_kn = sg; _k = Killers.of(pub.get("kind", "butcher")); var q := clampf((n - 4) / 7.0, 0.0, 1.0); _k.wipe *= 1.0 - 0.45 * q; _k.cool *= 1.0 - 0.30 * q; _k.cool_k = 1.0 - 0.35 * q; _k.dash_cool = float(Killers.ALL.butcher.q[2]) * (1.0 - 0.45 * q); _k.run += 0.14 * q; return _k
func pos(id: int) -> Vector3: return folk[id].position if id in folk and is_instance_valid(folk[id]) else Vector3(0, -999, 0)
func _by() -> int: var s := multiplayer.get_remote_sender_id(); return s if s else 1
func _all(m: StringName, a := []) -> void:
	for id: int in Net.here.keys(): if id in Net.players: callv("rpc_id", [id, m] + a)
static func flat(a: Vector3, b: Vector3) -> float: return Vector2(a.x - b.x, a.z - b.z).length()
# ---------- хозяин ----------
func _push(t := -1.0) -> void:
	if t >= 0.0: left = t
	pub.t = left
	if S and phase in ["intro", "play", "over"]:
		pub.st = {}; for id: int in S.life: var l: Life = S.life[id]; pub.st[id] = [l.st, l.cages, snappedf(l.t, 0.1), l.by]
	_all(&"_got", [phase, pub])
func opening() -> void: phase = "wait"; S = {}; pub = {"opt": opt, "came": came.keys(), "want": [], "vote": {}, "fav": fav}; _push(0.0)
func close() -> void: phase = "off"; came = {}; pub = {}; S = {}; _push(0.0)
func set_opt(k: String, v: int) -> void: if multiplayer.is_server() and phase == "wait": opt[k] = v; pub.opt = opt; _push()
func ready_all() -> bool: return Net.players.keys().all(func(i: int) -> bool: return i in pub.get("came", []))
func enough() -> bool: return ready_all() and (Net.players.size() > 1 or int(opt.fill) > 1)   # маньяку нужна хотя бы одна жертва
func start() -> void:
	if not multiplayer.is_server() or not phase in ["wait", "over"] or not here(): return
	var ids: Array = Net.players.keys().filter(func(i: int) -> bool: return i in came); if ids.is_empty(): return
	var names := {}; var kinds := Animal.KINDS.duplicate(); for id: int in ids: names[id] = [Net.players[id].name, Net.players[id].kind]; kinds.erase(Net.players[id].kind)
	var bots := maxi(0, int(opt.fill) - ids.size()); if ids.size() + bots < 2: (opening() if phase == "over" else null); return
	kinds.shuffle(); var bn := ["Пряник", "Кнопка", "Валенок", "Батон", "Шпроте", "Пельмень", "Укроп", "Плюшка", "Кефир", "Сырник", "Бублик", "Огурец"]; bn.shuffle(); var bl: Array = []
	for i in bots: names[-1 - i] = [bn[i % 12], kinds[i % kinds.size()]]; bl.append(-1 - i)
	var k: int = 0
	if int(opt.pick) == 2 and bl: k = bl[0]
	elif int(opt.pick) == 3 and pub.vote.values().any(func(q: int) -> bool: return q in ids):   # голосование: больше голосов, при равенстве жребий
		var n_ := {}; for q: int in pub.vote.values(): if q in ids: n_[q] = n_.get(q, 0) + 1
		var top: int = n_.values().max(); k = n_.keys().filter(func(q: int) -> bool: return n_[q] == top).pick_random()
	else:
		var pool: Array = pub.want.filter(func(i: int) -> bool: return i in ids) if int(opt.pick) == 1 else ids.duplicate()
		if pool.is_empty(): pool = ids.duplicate()
		var w := 0.0; for id: int in pool: w += 1.0 / (1.0 + 2.5 * _turns.get(id, 0))
		var r := randf() * w; k = pool[-1]
		for id: int in pool: r -= 1.0 / (1.0 + 2.5 * _turns.get(id, 0)); if r <= 0.0: k = id; break
		if ids.size() == 1 and _turns.get(ids[0], 0) % 2 == 0 and bl and int(opt.pick) == 0 and force != 1: k = bl[0]   # один с ботами: роли по очереди
	if force == 1: k = ids[0]
	var kd: int = int(opt.kind); var kn: String = Killers.ORDER[kd - 1] if kd >= 1 and kd <= 5 else fav.get(k, "") if kd == 6 else ""
	if kn == "":
		var pl := Killers.ORDER.filter(func(q: String) -> bool: return not q in _had); if pl.is_empty(): _had = _had.slice(-1); pl = Killers.ORDER.filter(func(q: String) -> bool: return not q in _had)
		kn = pl.pick_random()
	_had.append(kn)
	for id: int in ids: _turns[id] = maxi(0, _turns.get(id, 0) - 1)
	_turns[k] = 3 if ids.size() > 1 else 1
	var run: Array = ids + bl; run.erase(k); run.shuffle(); var n := run.size(); var c := camp(); c.reset()
	S = {"life": {}, "jobs": Jobs.new(), "noise": Din.new(), "hits": Hits.new(), "kcool": 0.0, "stun": 0.0, "t0": Time.get_ticks_msec(), "ping": {}, "pt": 0.0, "lag": {}, "score": {}, "aid": false, "alone": 2 if n == 1 else 1, "go": {"car": -1.0, "boat": -1.0}, "tm": 0.0, "crack": []}
	for id: int in run: S.life[id] = Life.new(); S.score[id] = {"fix": 0, "save": 0, "heal": 0, "hits": 0}
	S.score[k] = {"hits": 0, "cage": 0, "down": 0}
	var need := {"keys": 1, "wheel": 1, "battery": 1, "canister": 2 if n <= 4 else 3 if n <= 6 else 4 if n <= 8 else 5}; var fl: Array = c.spots.floor.duplicate(); fl.shuffle(); var tp: Array = c.spots.top.duplicate(); tp.shuffle(); var it := {}; var i := 0
	for q: String in ["wheel", "battery", "canister"]: for j in int(need[q]) + 1: it[i] = [q, fl.pop_back(), randf() * TAU]; i += 1
	for j in 2: it[i] = ["keys", tp.pop_back(), randf() * TAU]; i += 1
	for q: Array in [["medkit", 2 + n / 3], ["cracker", 2 + n / 3], ["toolbox", 1 + n / 5]]: for j in int(q[1]): var pl: Array = tp if tp.size() > 0 and (j % 2 == 0 or fl.is_empty()) else fl; if pl: it[i] = [q[0], pl.pop_back(), randf() * TAU]; i += 1
	if fl: it[i] = ["oars", fl.pop_back(), randf() * TAU]
	S.next = 1000
	var sp := SPAWN.duplicate(); sp.shuffle(); var kp := Vector2(sp[0][0], sp[0][1]); sp.sort_custom(func(a: Array, b: Array) -> bool: return Vector2(a[0], a[1]).distance_to(kp) > Vector2(b[0], b[1]).distance_to(kp)); var where := {k: [Vector3(kp.x, 0, kp.y), randf() * TAU]}
	for j in n: var q: Array = sp[(j / 2) % 5]; where[run[j]] = [Vector3(q[0] + (j % 2) * 1.3, 0, q[1] + (j % 4) * 0.4), atan2(q[0], q[1])]
	for id: int in where: where[id][0].y = c.high(where[id][0].x, where[id][0].z) + 0.15
	pub = {"opt": opt, "came": came.keys(), "want": pub.want, "cast": ids + bl, "bots": bl, "names": names, "killer": k, "need": need, "got": {"keys": 0, "wheel": 0, "battery": 0, "canister": 0}, "items": it, "inv": {}, "eng": 0.0, "gate": 0.0, "oars": false, "car": [], "boat": [], "left": {}, "doors": {}, "pals": {}, "hid": {}, "cage": {}, "where": where, "round": randi(), "kind": kn, "fav": fav, "vote": pub.get("vote", {})}
	pub.merge(SlasherPowers.pub_new()); pw.begin(); brain.fresh(); phase = "intro"; _push(8.0)
var _had: Array = []         # какие уже выходили: случай не повторяет, пока не покажет всех
var force := 0               # для проверок: 1 хозяин всегда маньяк
func sec_all() -> float: return float(opt.time) * 60.0
func gone(id: int) -> void:   # игрок вышел
	came.erase(id); if "came" in pub: pub.came = came.keys(); pub.want.erase(id)
	if not on(): return
	if phase in ["intro", "play"]:
		if id == killer(): _over("run", "Маньяк сбежал сам"); return
		if id in S.life: _drop_all(id); _out(id, Life.DEAD); S.life.erase(id); _check()
	_push()
func _serve(d: float) -> void:
	if not Net.online() or S.is_empty(): return
	S.pt -= d
	if S.pt <= 0.0: S.pt = 1.0; for id: int in Net.here: if id != 1 and id in Net.players: _ping.rpc_id(id, Time.get_ticks_msec())
	if phase == "intro" and left <= 0.0: phase = "play"; _push(sec_all())
	if phase != "play": return
	S.tm += d; var now := Time.get_ticks_msec() / 1000.0; var dirty := false; S.kcool = maxf(0.0, S.kcool - d); S.stun = maxf(0.0, S.stun - d); S.noise.tick(d)
	for id: int in folk: if is_instance_valid(folk[id]): S.hits.note(id, now, folk[id].position)
	var hope := false; for id: int in S.life: if S.life[id].able(): hope = true
	for id: int in S.life.keys():
		var l: Life = S.life[id]; var was := l.t; var fast := 1.0 if hope or l.st == Life.CARRY else 5.0
		if id in S.jobs.on: fast = 0.0 if l.st == Life.DOWN else fast
		if l.st in [Life.DOWN, Life.CAGE] and _tended(id): fast = 0.0
		if l.tick(d * fast):
			match l.st:
				Life.DOWN: _out(id, Life.DEAD); _say("s_dead", 9.0)
				Life.CARRY: _wiggle(id)
				Life.CAGE: _out(id, Life.DEAD); _say("s_dead", 9.0)
			dirty = true
		elif was > 0.0 and fast != 1.0 and int(was) != int(l.t): dirty = true
	if not hope and S.alone > 0:   # один в клетке и помочь некому: Хохотун открывает, но не бесконечно
		for id: int in S.life: if S.life[id].st == Life.CAGE and S.life[id].cages < 3 and S.life[id].t < _cage_t(S.life[id].cages) - 14.0: S.alone -= 1; _release(id); _say("s_alone"); dirty = true; break
	for q: Array in S.jobs.tick(d): _finish(q[0], q[1]); dirty = true
	if pw.serve(d): dirty = true
	if phase != "play": return
	for c: Array in S.crack.duplicate(): c[1] -= d; if c[1] <= 0.0: S.crack.erase(c); _bang(c[0], c[2])
	for v: String in ["car", "boat"]:
		if S.go[v] > 0.0: S.go[v] -= d; if S.go[v] <= 0.0 or _full(v): S.go[v] = -1.0; _leave(v); dirty = true
	if pub.gate >= 1.0: for id: int in S.life.keys(): if S.life[id].able() and pos(id).z > 46.0 and absf(pos(id).x) < 5.0: _out(id, Life.OUT); _say("s_out", 9.0); dirty = true
	if not S.aid and S.tm > sec_all() * 0.42: S.aid = true; _all(&"_hint", []); _say("s_aid")
	if int(left) != int(left + d) and int(left) in [120, 30]: _say("s_time")
	if left <= 0.0: for id: int in S.life: if not S.life[id].gone(): _out(id, Life.DEAD)
	if left <= 0.0: _over("killer", "Время вышло, из лагеря больше никто не уйдёт"); return
	if dirty: if not _check(): _push()
func _tended(id: int) -> bool: return S.jobs.busy("raise:%d" % id) or S.jobs.busy("save:%d" % id) or S.jobs.busy("lift:%d" % id)
func _cage_t(n: int) -> float: return Killers.RUNNER.cage1 if n <= 1 else Killers.RUNNER.cage2
func _check() -> bool:
	var live := 0; var out := 0
	for id: int in S.life: live += int(not S.life[id].gone()); out += int(S.life[id].st == Life.OUT)
	if live > 0: return false
	_over("run" if out else "killer", "Сбежали: %d из %d" % [out, S.life.size()] if out else "Из лагеря не ушёл никто"); return true
func _over(win: String, why: String) -> void:
	if phase == "over": return
	S.jobs.on.clear(); phase = "over"; pub.result = {"win": win, "why": why, "score": S.score, "time": int(S.tm), "killer": killer()}; pub.hid = {}; _push(0.0); _say("s_w1" if win == "killer" else "s_w0")
func _say(n: String, gap := 0.0) -> void:   # Хохотун комментирует, но не тараторит
	if gap > 0.0 and S.get("said", -99.0) > S.tm - gap: return
	S.said = S.tm; _all(&"_speak", [n])
func _out(id: int, how: int) -> void:   # выбыл или сбежал
	var l: Life = S.life[id]; if l.gone(): return
	_unhand(id); for i: int in pub.cage.keys(): if pub.cage[i] == id: pub.cage.erase(i); _all(&"_fx", ["drag", id, i])
	l.st = how; l.seq += 1; l.t = 0.0; pub.hid.erase(id); pub.left[id] = int(S.tm); _drop_all(id); if how == Life.DEAD: _all(&"_fx", ["dead", id, 0])
func _unhand(id: int) -> void:
	if S.life[id].st in [Life.DOWN, Life.DEAD, Life.CARRY]: pw.let_go(id)
	if S.jobs.stop(id): _all(&"_busy", [id, "", 0.0])
	for o: int in S.jobs.on.keys(): if S.jobs.on[o].key.get_slice(":", 1) == str(id) and S.jobs.on[o].key.get_slice(":", 0) in ["raise", "save", "heal", "lift"]: S.jobs.stop(o); _all(&"_busy", [o, "", 0.0])
func _drop_all(id: int) -> void: for s in 2: _drop(id, s)
func _drop(id: int, s: int) -> void:
	var v: Array = pub.inv.get(id, ["", ""]); if v[s] == "": return
	var p := pos(id); if p.y < -50.0: p = Vector3(0, 0, 10)
	S.next += 1; pub.items[S.next] = [v[s], Vector3(p.x, maxf(camp().high(p.x, p.z), p.y) + 0.03, p.z) + Basis(Vector3.UP, S.next * 2.4) * Vector3(0.45, 0, 0), randf() * TAU]; v[s] = ""; pub.inv[id] = v
func loud(p: Vector3, r: float, by := 0) -> void:
	if phase != "play": return
	S.noise.make(p, r, by); var k := killer()
	if k in Net.players and pos(k).distance_to(p) < r and pos(k).distance_to(p) > 5.0: _ping_at.rpc_id(k, p)
func _wiggle(id: int) -> void:   # вырвался из рук
	var l: Life = S.life[id]; if l.to(Life.HURT): l.safe = 2.5; l.by = 0; S.stun = 1.6; _all(&"_fx", ["free", id, 0]); _say("s_free", 12.0)
func _release(id: int) -> void:
	var l: Life = S.life[id]; if not l.to(Life.HURT): return
	l.safe = Killers.RUNNER.safe; for i: int in pub.cage.keys(): if pub.cage[i] == id: pub.cage.erase(i); _all(&"_fx", ["open", id, i])
func _full(v: String) -> bool:
	if v == "boat": return pub.boat.size() >= 2
	return S.life.keys().all(func(i: int) -> bool: return S.life[i].gone() or i in pub.car or not S.life[i].able())
func _leave(v: String) -> void:
	var l: Array = pub[v].duplicate(); for id: int in l: if id in S.life: _out(id, Life.OUT)
	_all(&"_fx", ["go_" + v, l[0] if l else 0, 0]); pub[v] = []; pub["gone_" + v] = true; S.score.merge({}); _say("s_out", 6.0)
# чего хочет игрок: проверка и начало дела
func wish(by: int, do: String, k: int) -> void:
	if phase != "play" or S.is_empty(): return
	var p := pos(by); var c := camp(); var evil := by == killer(); var key := "%s:%d" % [do, k]; var l: Life = S.life.get(by)
	if by in S.jobs.on or by in pub.snared: return
	if evil:
		if S.stun > 0.0: return
		var ho := hold()
		match do:
			"lift": if ho == 0 and k in S.life and S.life[k].st == Life.DOWN and flat(p, pos(k)) < 3.0: _begin(by, key, K().lift)
			"cage": if ho and k < c.cages.size() and not k in pub.cage and flat(p, c.cages[k].p) < 3.4: _begin(by, key, K().cage)
			"smash": if pub.pals.get(k, 0) == 1 and flat(p, c.pals[k].p) < 3.2: _begin(by, key, K().pallet); loud(p, 26.0, by)
			"kick": if pub.doors.get(k, 0) == 1 and flat(p, c.leaves[k].p) < 3.0: _begin(by, key, K().door); loud(p, 26.0, by)
			"vault": if flat(p, c.vaults[k].p) < 2.8 and ho == 0: _all(&"_leap", [by, _over_to(c.vaults[k], p), K().vault])
			"peek": if flat(p, c.hides[k].p) < 3.0 and ho == 0: _begin(by, key, K().peek)
			"put": if ho: S.life[ho].to(Life.DOWN, Killers.RUNNER.bleed); S.life[ho].by = 0; _push()
		return
	if l == null or not l.able() or by in pub.car or by in pub.boat: return
	var v: Array = pub.inv.get(by, ["", ""]); var fast := 1.5 if v[1] == "toolbox" else 1.0
	if by in pub.hid:
		if do == "unhide": pub.hid.erase(by); _all(&"_fx", ["creak", by, 0]); _push()
		return
	match do:
		"take": if k in pub.items and p.distance_to(pub.items[k][1]) < 3.2: _begin(by, key, 0.45)
		"fit": if v[0] != "" and pub.got[v[0]] < pub.need[v[0]] and flat(p, c.car.position) < 5.0: _begin(by, "fit:%d" % PARTS.keys().find(v[0]), PARTS[v[0]][1], fast)
		"crank": if _fitted() and pub.eng < 1.0 and flat(p, c.car.position) < 5.0: _begin(by, "crank:0", 18.0 + 1.5 * S.life.size(), fast, true); loud(c.car.position, 90.0, by)
		"lever": if pub.eng >= 1.0 and pub.gate < 1.0 and flat(p, c.lever.position) < 3.2: _begin(by, "lever:0", 9.0, 1.0, true); loud(c.lever.position, 70.0, by)
		"ride": if pub.gate >= 1.0 and not pub.get("gone_car", false) and flat(p, c.car.position) < 5.0: _begin(by, "ride:%d" % by, 0.9)
		"oars": if v[1] == "oars" and not pub.oars and flat(p, c.boat.position) < 5.0: _begin(by, "oars:0", 6.0, 1.0, true)
		"row": if pub.oars and not pub.get("gone_boat", false) and pub.boat.size() < 2 and flat(p, c.boat.position) < 5.0: _begin(by, "row:%d" % by, 0.8)
		"save": if k in S.life and S.life[k].st == Life.CAGE and flat(p, pos(k)) < 3.4: _begin(by, key, 4.0)
		"raise": if k in S.life and S.life[k].st == Life.DOWN and flat(p, pos(k)) < 3.0: _begin(by, key, 4.0)
		"heal": if k in S.life and S.life[k].st == Life.HURT and (k != by or v[1] == "medkit") and flat(p, pos(k)) < 3.0: _begin(by, key, 4.5 if v[1] == "medkit" else 9.0)
		"untrap": if k in pub.snared and flat(p, pos(k)) < 2.6: _begin(by, key, Killers.TRAP_HELP)
		"disarm": if k in pub.traps and pub.traps[k][2] == 0 and flat(p, pub.traps[k][0]) < 2.4: _begin(by, key, 2.6)
		"hide": if flat(p, c.hides[k].p) < 2.8 and not k in pub.hid.values(): pub.hid[by] = k; _all(&"_fx", ["creak", by, 0]); _push()
		"vault": if flat(p, c.vaults[k].p) < 2.8: _all(&"_leap", [by, _over_to(c.vaults[k], p), 0.55]); loud(p, 16.0, by)
		"hurdle": if pub.pals.get(k, 0) == 1 and flat(p, c.pals[k].p) < 2.8: _all(&"_leap", [by, _over_to(c.pals[k], p), 0.6]); loud(p, 14.0, by)
		"fell":
			if pub.pals.get(k, 0) == 0 and flat(p, c.pals[k].p) < 3.0:
				pub.pals[k] = 1; loud(p, 22.0, by); var kp := pos(killer()); if flat(kp, c.pals[k].p) < 1.7: _stun(K().stun)
				_push()
		"door":
			if pub.doors.get(k, 0) != 2 and flat(p, c.leaves[k].p) < 3.0:
				if flat(pos(killer()), c.leaves[k].p) > 0.7: pub.doors[k] = 1 - int(pub.doors.get(k, 0)); loud(p, 9.0, by); _push()
		"drop": _drop(by, 0 if v[0] != "" else 1); _push()
		"tool":
			if v[1] == "cracker": v[1] = ""; pub.inv[by] = v; var f: Vector3 = p + Basis(Vector3.UP, folk[by].yaw) * Vector3(0, 0, -4.5); f.y = c.high(f.x, f.z) + 0.05; S.crack.append([f, 2.6, by]); _all(&"_toss", [p + Vector3(0, 0.8, 0), f]); _push()
			elif v[1] == "medkit" and l.st == Life.HURT: _begin(by, "heal:%d" % by, 4.5)
func hold() -> int:
	for id: int in S.life: if S.life[id].st == Life.CARRY: return id
	return 0
func _fitted() -> bool: return pub.need.keys().all(func(q: String) -> bool: return pub.got[q] >= pub.need[q])
static func _over_to(v: Dictionary, p: Vector3) -> Vector3:   # точка по другую сторону окна
	var n := Basis(Vector3.UP, v.yaw) * Vector3(0, 0, 1); var s := signf((p - v.p).dot(n)); return v.p - n * (s if s != 0.0 else 1.0) * 1.05
func _begin(id: int, key: String, sec: float, rate := 1.0, keep := false) -> void:
	if S.jobs.start(id, key, sec, rate, keep): _all(&"_busy", [id, key, sec / rate, S.jobs.on[id].t / rate])
func _finish(id: int, key: String) -> void:
	_all(&"_busy", [id, "", 0.0]); var do := key.get_slice(":", 0); var k := int(key.get_slice(":", 1)); var v: Array = pub.inv.get(id, ["", ""]); var sc: Dictionary = S.score[id]
	match do:
		"lift": var l: Life = S.life[k]; if l.to(Life.CARRY, Killers.RUNNER.wiggle * K().get("wiggle_k", 1.0)): l.by = id; _say("s_got", 14.0)
		"cage":
			var h := hold(); if h == 0 or k in pub.cage: return
			var l: Life = S.life[h]; l.cages += 1; sc.cage += 1; l.by = 0; l.to(Life.CAGE, _cage_t(l.cages)); pub.cage[k] = h; _all(&"_fx", ["cage", h, k])
			if l.cages >= 3: _out(h, Life.DEAD)
			else: _say("s_cage", 10.0)
		"smash": pub.pals[k] = 2
		"kick": pub.doors[k] = 2
		"peek":
			_all(&"_fx", ["creak", id, 0]); for h: int in pub.hid.keys(): if pub.hid[h] == k: pub.hid.erase(h); var l: Life = S.life[h]; if l.to(Life.CARRY, Killers.RUNNER.wiggle): l.by = id; _all(&"_fx", ["boo", h, 0]); _say("s_found", 5.0)
		"take":
			if not k in pub.items: return
			var it: Array = pub.items[k]; var s := 0 if it[0] in PARTS else 1; if v[s] != "": _drop(id, s); v = pub.inv[id]
			v[s] = it[0]; pub.inv[id] = v; pub.items.erase(k); _all(&"_fx", ["take", id, 0])
		"fit": var q: String = PARTS.keys()[k]; if v[0] == q: v[0] = ""; pub.got[q] += 1; sc.fix += 1; loud(camp().car.position, 34.0, id); _all(&"_fx", ["fit", id, 0]); if _fitted(): _say("s_ready")
		"crank": pub.eng = 1.0; sc.fix += 2; loud(camp().car.position, 120.0, id); _say("s_eng")
		"lever": pub.gate = 1.0; sc.fix += 1; loud(camp().lever.position, 120.0, id); _all(&"_fx", ["gate", id, 0])
		"ride": pub.car.append(id); if S.go.car < 0.0: S.go.car = 18.0; pub.go_car = left - 18.0
		"oars": pub.oars = true; v[1] = ""; sc.fix += 1
		"row": pub.boat.append(id); if S.go.boat < 0.0: S.go.boat = 9.0
		"save": _release(k); sc.save += 1; loud(pos(k), 30.0, id); _say("s_save", 12.0)
		"raise": var l: Life = S.life[k]; if l.to(Life.HURT): l.safe = 1.0; sc.save += 1
		"untrap": pw.let_go(k); sc.save += 1
		"disarm": if k in pub.traps and pub.traps[k][2] == 0: pub.traps.erase(k); loud(pos(id), 12.0, id); _all(&"_fx", ["fit0", id, 0])
		"heal": var l: Life = S.life[k]; if l.to(Life.OK): sc.heal += 1; if v[1] == "medkit": v[1] = ""
func _stun(sec: float) -> void:
	sec *= K().stun_k; S.stun = sec; var h := hold(); if h: _wiggle(h); S.stun = sec
	S.jobs.stop(killer()); _all(&"_fx", ["stun", killer(), int(sec * 10)])
func _bang(p: Vector3, by: int) -> void: loud(p, 60.0, by); _all(&"_boom", [p]); if pos(killer()).distance_to(p) < 3.6: _stun(1.8)
func strike(by: int, from: Vector3, yaw: float) -> void:
	if phase != "play" or by != killer() or S.kcool > 0.0 or S.stun > 0.0 or hold() or pub.veil: return
	S.kcool = K().cool - 0.25; if from.distance_to(pos(by)) > 1.8: from = pos(by)
	var ids: Array = S.life.keys().filter(func(i: int) -> bool: return S.life[i].able() and S.life[i].safe <= 0.0 and not i in pub.hid and not i in pub.car and not i in pub.boat); var lag: float = 0.0 if by <= 1 else S.lag.get(by, 0.1); var now := Time.get_ticks_msec() / 1000.0; var h: int = S.hits.swing(from, yaw, ids, now, lag, K().reach, K().cone)
	if h and wall(from, S.hits.at(h, now - lag)): h = 0
	if h == 0: _all(&"_hit", [by, h]); return
	wound(by, h)
func wound(by: int, h: int) -> void:
	_all(&"_hit", [by, h]); var l: Life = S.life[h]; _unhand(h); S.score[by].hits += 1; loud(pos(h), 24.0, h)
	if l.st == Life.OK: l.to(Life.HURT); l.safe = 0.9; _say("s_hit", 25.0)
	else: l.to(Life.DOWN, Killers.RUNNER.bleed); S.score[by].down += 1; _drop_all(h); _say("s_down", 14.0)
	pw.let_go(h)
	_push()
func wall(a: Vector3, b: Vector3) -> bool: return not play.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a + Vector3(0, 0.95, 0), b + Vector3(0, 0.8, 0), 1)).is_empty()
# просьбы игроков
@rpc("any_peer", "call_local", "reliable") func _vote(id: int) -> void: if multiplayer.is_server() and phase == "wait": pub.vote[_by()] = id; _push()
@rpc("any_peer", "call_local", "reliable") func _fav(k: String) -> void:
	if not multiplayer.is_server(): return
	fav[_by()] = k if k in Killers.ORDER else ""; pub.fav = fav; _push()
@rpc("any_peer", "call_local", "reliable") func _came() -> void: if multiplayer.is_server(): came[_by()] = true; pub.came = came.keys(); _push()
@rpc("any_peer", "call_local", "reliable") func _wants(v: bool) -> void:
	if not multiplayer.is_server() or phase != "wait": return
	pub.want.erase(_by()); if v: pub.want.append(_by())
	_push()
@rpc("any_peer", "call_local", "reliable") func _wish(do: String, k: int) -> void: if multiplayer.is_server(): wish(_by(), do, k)
@rpc("any_peer", "call_local", "reliable") func _stop() -> void: if multiplayer.is_server() and S and S.jobs.stop(_by()): _all(&"_busy", [_by(), "", 0.0])
@rpc("any_peer", "call_local", "reliable") func _strike(from: Vector3, yaw: float) -> void: if multiplayer.is_server(): strike(_by(), from, yaw)
@rpc("any_peer", "call_local", "unreliable") func _shout(r: float) -> void: if multiplayer.is_server() and phase == "play" and _by() in S.life: loud(pos(_by()), clampf(r, 0.0, 30.0), _by())
@rpc("authority", "call_remote", "unreliable") func _ping(t: int) -> void: _pong.rpc_id(1, t)
@rpc("any_peer", "call_remote", "unreliable") func _pong(t: int) -> void: if S: S.lag[_by()] = lerpf(S.lag.get(_by(), 0.08), (Time.get_ticks_msec() - t) / 1000.0, 0.4)
# ---------- у каждого ----------
@rpc("authority", "call_local", "reliable") func _speak(n: String) -> void: if here() and n in Snd.lines: play.speak(n, "talk", 1.0 if Snd.lines[n].kind == "evil" else 0.0)
@rpc("authority", "call_local", "reliable") func _got(ph: String, p: Dictionary) -> void:
	var was := _was; var old := _old; phase = ph; pub = p.duplicate(true) if not multiplayer.is_server() else p; left = p.get("t", 0.0); _was = ph; _old = p.duplicate(true)
	if not here(): ui.refresh(); return
	if was != ph or old.get("round", 0) != pub.get("round", 0): _enter(ph)
	_dress(old); pw.dress(); ui.refresh()
func arrived() -> void:
	Voice.rule = _hear; folk = {}; for id: int in play.players: folk[id] = play.players[id]
	_came.rpc_id(1); if on(): _was = phase; _enter(phase); _dress({})
	ui.refresh()
func leave() -> void:
	_plain(); Voice.plain(); Gfx.dread(0.0); if _spec: _spec.queue_free(); _spec = null
	for id: int in folk.keys(): if id < 0 and is_instance_valid(folk[id]): folk[id].queue_free()
	folk = {}; _things.clear(); _was = "off"; _old = {}; _music = ""
func _plain() -> void:   # все снова обычные звери
	for id: int in play.players: _unpose(play.players[id]); var p: Player = play.players[id]; p.tread = 0.0; p.deep = 0.0; p.lens = 0.0; p.sneak = false; p.low_walk = false; p.pace = Vector2(Player.WALK, Player.RUN); p.hop = true; p.lit = false; p.visible = true; p.frozen = false; p.body.visible = true; p.push = Vector3.ZERO; if p.tall != 1.0: p.wear(Animal.make(p.kind), 1.0, 0.86)
func _unpose(p: Player) -> void: p.pin = Callable(); p.pose = ""; p.rate = 1.0; p.stun = 0.0
func _enter(ph: String) -> void:
	job = {}; jobs = {}; _held = false; _slow = 0.0; _fast = 0.0; _dash = 0.0; _swing = -1.0; cool = 0.0; dash_cool = 5.0; _spy = 0.0; eerie = 0.0; pw.fresh(); var c := camp()
	match ph:
		"wait":
			_clear(); _plain(); c.reset(); if play.me(): play.me().lock_first = false
		"intro":
			_clear(); _plain(); c.reset(); _things.clear()
			_bots_in()
			for id: int in pub.where:
				if not id in folk: continue
				_suit(id)
			if play.me(): play.me().cam.current = true; play.me().frozen = true
			Snd.play("thunder", -4.0); c.flicker(1.4); _speak("s_go%d" % (1 + int(pub.round) % 2))
		"play": Snd.play("ask", -6.0, 0.7); if play.me(): play.me().frozen = false
		"over": if play.me(): play.me().frozen = true
	if ph in ["play", "over"] and _was == ph and not folk.keys().any(func(i: int) -> bool: return i in pub.get("where", {}) and folk[i].lock_first): _bots_in(); for id: int in pub.get("where", {}): if id in folk: _suit(id)   # пришли посреди матча
	if ph == "play" and not Net.me() in pub.cast: get_tree().create_timer(0.3).timeout.connect(_spec_on)
	_tune("m_fire" if ph == "wait" else _night())
func _bots_in() -> void:
	for id: int in pub.bots:
		if id in folk: continue
		var b := Player.make(id, pub.names[id][1], pub.names[id][0]); b.puppet = true; b.name = "Bot%d" % -id; b.position = pub.where[id][0]; play.add_child(b); b.low = -8.0; b.indoors = false; b.floor_kind = _sole; folk[id] = b
func _suit(id: int) -> void:   # одеть и поставить на место
	var p: Player = folk[id]; p.place(pub.where[id][0], pub.where[id][1]); p.pitch = 0.0; p.hop = false; p.lock_first = true; p.sneak = id != killer(); p.home = pub.where[id][0]; if not p.trod.is_connected(_track): p.trod.connect(_track.bind(id))
	if id == killer(): var bt := Butcher.born(pub.kind); p.wear(bt, K().tall, K().eye); p.deep = K().pitch; p.tread = linear_to_db(maxf(0.1, K().step)); if p.mine: bt.view(p.cam)
	if id == killer(): p.pace = Vector2(K().walk, K().run)
	else: p.pace = Vector2(Killers.RUNNER.walk, Killers.RUNNER.run)
func _guests() -> void:   # кто пришёл посреди матча: невидим и ни на что не влияет
	for id: int in play.players:
		if not id in folk: folk[id] = play.players[id]
		if phase in ["intro", "play"] and "cast" in pub and not id in pub.cast: play.players[id].visible = false; if id == Net.me(): play.me().frozen = false; play.me().lit = false
func _clear() -> void:
	for id: int in folk.keys(): if id < 0: if is_instance_valid(folk[id]): folk[id].queue_free()
	folk = {}; for id: int in play.players: folk[id] = play.players[id]
	for k: int in _things: if is_instance_valid(_things[k]): _things[k].queue_free()
	_things.clear(); _spec_off(); if _car_on: _car_on.queue_free(); _car_on = null
func _sole(p: Vector3) -> String: return "wood" if camp() and camp().inside(p) else "soft"
func _tune(n: String) -> void: if _music != n: _music = n; Snd.music(n, {"m_camp": -15.0, "m_camp2": -14.0, "m_fire": -16.0, "m_hunter": -14.0, "m_chase": -9.0, "m_chase_h": -9.0, "m_chase_w": -9.0, "m_chase_b": -9.0, "m_chase_r": -9.0}.get(n, -12.0), 0.5 if n.begins_with("m_chase") else 1.2)
func _dress(old: Dictionary) -> void:   # привести мир в соответствие с тем, что сказал хозяин
	var c := camp(); if not "items" in pub: return
	var now: bool = old.get("round", 0) != pub.round
	for k: int in _things.keys(): if not k in pub.items: _things[k].queue_free(); _things.erase(k)
	for k: int in pub.items:
		if k in _things: continue
		var n := Node3D.new(); n.position = pub.items[k][1]; n.rotation.y = pub.items[k][2]; var m := Kit.kart("c_" + pub.items[k][0]); if pub.items[k][0] == "wheel": m.rotation.z = PI / 2; m.position.y = 0.10
		n.add_child(m); var s := Gfx.sparks(5, 2.2, Vector3(0.18, 0.05, 0.18), Vector3.UP, 0.25, 0.045, Color(1.6, 1.2, 0.5)); s.position.y = 0.15; n.add_child(s); c.add_child(n); _things[k] = n
	for i: int in pub.doors:
		if pub.doors[i] == 2: c.kick(i, now)
		else: c.door(i, pub.doors[i] == 0, now)
	for i: int in pub.pals:
		if pub.pals[i] == 2: c.smash(i, now)
		elif pub.pals[i] == 1: c.drop(i, now)
	for i in c.cages.size(): c.cages[i].leaf.rotation.y = 0.0 if i in pub.cage else -1.9; c.cages[i].fire.set_meta("e", 2.6 if i in pub.cage else 1.1)
	c.fitted(pub.got); if pub.gate >= 1.0 and old.get("gate", 0.0) < 1.0: c.create_tween().tween_method(c.gates_open, 0.0, 1.0, 0.05 if now else 2.2).set_trans(Tween.TRANS_CUBIC); c.get_node("GateWall").process_mode = Node.PROCESS_MODE_DISABLED
	if pub.eng >= 1.0 and _car_on == null and not pub.get("gone_car", false): _car_on = Snd.at("s_motor", c.car, 0.0, 1.0, true); _car_on.max_distance = 70.0; c.beams(true)
	c.oared(pub.oars)
	for id: int in runners():
		if not id in folk: continue
		var p: Player = folk[id]; var s := st(id); var ow: int = old.st[id][0] if "st" in old and id in old.st and not now else -1; if phase == "over": p.visible = true
		if s == ow and pub.hid.get(id, -1) == old.get("hid", {}).get(id, -1) and (id in pub.car) == (id in old.get("car", [])) and (id in pub.boat) == (id in old.get("boat", [])) and (id in pub.snared) == (id in old.get("snared", {})): continue
		var was_pin := p.pin.is_valid(); p.pin = Callable(); p.pose = ""; p.body.visible = true; p.visible = not s in [Life.DEAD, Life.OUT]
		match s:
			Life.HURT: p.pose = "hurt"
			Life.DOWN: p.pose = "crawl"
			Life.CARRY: p.pose = "slung"; var k: int = killer(); p.pin = func() -> Transform3D: return _shoulder(k)
			Life.CAGE:
				p.pose = "hands"; for i: int in pub.cage: if pub.cage[i] == id: var t := Transform3D(Basis(Vector3.UP, c.cages[i].yaw + PI), c.cages[i].p + Vector3(0, 0.27, 0)); p.pin = func() -> Transform3D: return t
				if p.mine: p.yaw = p.pin.call().basis.get_euler().y
		if id in pub.snared and pub.snared[id] in pub.traps: p.pose = "hurt"; var at: Vector3 = pub.traps[pub.snared[id]][0]; var yw := p.yaw; p.pin = func() -> Transform3D: return Transform3D(Basis(Vector3.UP, p.yaw if p.mine else yw), at)
		if id in pub.hid:
			var h: Dictionary = c.hides[pub.hid[id]]; var t := Transform3D(Basis(Vector3.UP, h.yaw + PI), h.p + Basis(Vector3.UP, h.yaw) * Vector3(0, 0, 0.44)); p.pin = func() -> Transform3D: return t
			p.visible = false
			if p.mine: p.yaw = h.yaw + PI; p.lit = false
		elif was_pin and s in [Life.OK, Life.HURT, Life.DOWN] and p.sim: p.place(_drop_at(p.position, id, ow, old), p.yaw)
		if id in pub.car: var i: int = pub.car.find(id); p.pose = "sit"; p.pin = func() -> Transform3D: return c.car.global_transform * Transform3D(Basis(), Vector3(-0.42 + 0.84 * (i % 2), 0.72, 0.15 + 0.85 * (i / 2) + (0.35 if i > 1 else 0.0)))
		if id in pub.boat: var i: int = pub.boat.find(id); p.pose = "sit"; p.pin = func() -> Transform3D: return c.boat.global_transform * Transform3D(Basis(), Vector3(0, 0.22, 0.15 + i * 0.95))
		if p.mine: ui.felt(s, ow)
		if s in [Life.DEAD, Life.OUT] and p.mine: p.lit = false; get_tree().create_timer(0.1 if ow < 0 else 2.2).timeout.connect(_spec_on)
func _drop_at(p: Vector3, id: int, was: int, old: Dictionary) -> Vector3:   # куда поставить после рук, клетки, шкафа
	var c := camp(); if was == Life.CAGE: for i: int in old.get("cage", {}): if old.cage[i] == id: return c.cages[i].p + Basis(Vector3.UP, c.cages[i].yaw) * Vector3(0, 0.1, 1.35)
	if id in old.get("hid", {}): var h: Dictionary = c.hides[old.hid[id]]; return h.p + Basis(Vector3.UP, h.yaw) * Vector3(0, 0.1, 0.95)
	var k := pos(killer()) + Vector3(0, 0.1, 0); return k if was == Life.CARRY else p
func _shoulder(k: int) -> Transform3D:
	if not k in folk or not is_instance_valid(folk[k]): return Transform3D(Basis(), Vector3(0, 0, 0))
	var b: Player = folk[k]; var y := b.body.global_rotation.y if not b.mine else b.yaw; return Transform3D(Basis(Vector3.UP, y + PI / 2 + 0.3), b.global_position + Basis(Vector3.UP, y) * Vector3(-0.42, 1.18, 0.10) if not b.body is Butcher else Basis(Vector3.UP, y) * Vector3(-0.34 - (b.body as Butcher).skel.get_bone_global_rest(Animal.ARML).origin.x * 0.3, (b.body as Butcher).L_.sh, 0.10))
@rpc("authority", "call_local", "reliable") func _busy(id: int, key: String, sec: float, got := 0.0) -> void:
	var p: Player = folk[id] if id in folk and is_instance_valid(folk[id]) else null; if p == null or not is_instance_valid(p): return
	var do := key.get_slice(":", 0)
	if key == "":
		jobs.erase(id)
		if p.pose == "work": p.pose = "hurt" if st(id) == Life.HURT else ""
	else: jobs[id] = do; if id != killer() and not do in ["take", "ride", "row"]: p.pose = "work"
	if id == Net.me(): job = {} if key == "" else {"do": do, "t": got, "need": sec, "k": int(key.get_slice(":", 1))}
	if key != "" and p.body is Butcher: (p.body as Butcher).act(do, sec)
	if do in ["crank", "fit", "lever"]: _racket(id, do)
func _racket(id: int, do: String) -> void:   # пока чинят, слышно, что чинят
	while here() and jobs.get(id, "") == do and id in folk and is_instance_valid(folk[id]):
		Snd.at({"crank": "s_crank", "fit": "s_wrench", "lever": "s_chain"}[do], folk[id], 2.0 if do == "crank" else -3.0, randf_range(0.92, 1.08)).max_distance = 60.0 if do == "crank" else 26.0; await get_tree().create_timer({"crank": 1.6, "fit": 0.9, "lever": 0.8}[do]).timeout
@rpc("authority", "call_local", "reliable") func _leap(id: int, to: Vector3, sec: float) -> void:   # перемахнуть через окно или заслон
	var p: Player = folk[id] if id in folk and is_instance_valid(folk[id]) else null; if p == null: return
	Snd.at("jump", p, -4.0, 0.8 if id == killer() else 1.1); if not p.sim: return
	var a := p.position; var t0 := Time.get_ticks_msec(); var y := atan2(-(to - a).x, -(to - a).z); to.y = maxf(camp().high(to.x, to.z), 0.05 if camp().inside(to) else -9.0) + 0.06
	p.pin = func() -> Transform3D: var u := clampf((Time.get_ticks_msec() - t0) / 1000.0 / sec, 0.0, 1.0); return Transform3D(Basis(Vector3.UP, y), a.lerp(to, smoothstep(0.0, 1.0, u)) + Vector3(0, sin(u * PI) * (0.95 if id != killer() else 0.55), 0))
	await get_tree().create_timer(sec).timeout; if is_instance_valid(p) and (id == killer() or able(id)) and not id in pub.hid: p.pin = Callable(); p.velocity = Vector3.ZERO
@rpc("authority", "call_local", "reliable") func _hit(by: int, h: int) -> void:
	var k: Player = folk.get(by); if k == null: return
	if not k.mine and k.body is Butcher: (k.body as Butcher).chop(0.10)
	if h == 0 or not h in folk:
		if k.mine: _slow = K().miss; _slow_k = K().miss_k
		return
	if by == Net.me(): _slow = K().wipe; _slow_k = K().wipe_k; Snd.play("s_chop", 0.0); ui.mark()
	if h == Net.me(): _fast = Killers.RUNNER.boost_t; ui.flash(); Snd.play("s_chop", 0.0, 1.1); job = {}
	var v: Player = folk[h]; Snd.at("s_chop", v, 2.0); Snd.at("scream", v, -9.0, 1.7); var g := Gfx.bits(34, 1.0, Vector3(0.15, 0.2, 0.15), Vector3.UP, 3.6, Vector2(0.11, 0.11), Color(1.0, 0.96, 0.88), "dot", Vector3(0, -5, 0), 80.0); g.position.y = 0.7; v.add_child(g); Gfx.burst(g); if v.puppet and v.sim: brain.hurt(h)
@rpc("authority", "call_local", "reliable") func _fx(n: String, id: int, k: int) -> void:
	if not here(): return
	var p: Player = folk[id] if id in folk and is_instance_valid(folk[id]) else null; var c := camp(); if p == null or not is_instance_valid(p): return
	match n:
		"creak": Snd.at("creak", p, 0.0, 1.6)
		"take": Snd.at("grab", p, -4.0, 1.3)
		"fit0": Snd.at("s_trapset", p, -4.0, 1.3)
		"rage": Snd.at("s_rage", p, 6.0).max_distance = 80.0; (p.body as Butcher).act("rampage", 0.9)
		"fit": Snd.at("s_wrench", c.car, 4.0, 0.8); Snd.at("slam", c.car, -4.0, 1.4)
		"cage": Snd.at("gate", c.cages[k].node, 4.0, 1.3).max_distance = 80.0; Gfx.ring(c.cages[k].node, 2.6, Color("50ff90"), 0.7, 0.3); Gfx.flash(c.cages[k].node, Color("50ff90"), 5.0, 9.0, 0.8, 1.2)
		"open": Snd.at("gate", c.cages[k].node, 0.0, 1.7); Gfx.ring(c.cages[k].node, 2.0, Color("ffe090"), 0.6, 0.3)
		"drag": _drag(p, c.cages[k].p)
		"dead": Snd.play("s_bell", -4.0); if k == 0 and not p.pin.is_valid(): _drag(p, p.position)
		"free": Snd.at("rip", p, -4.0, 1.4)
		"boo": Snd.at("scream", p, -2.0, 1.4)
		"stun":
			Snd.at("s_grunt", p, 3.0); if p.body is Butcher: (p.body as Butcher).act("stun", k / 10.0)
			if p.sim: p.stun = k / 10.0; p.push = Vector3.ZERO; _dash = 0.0
			var g := Gfx.bits(10, 1.2, Vector3(0.3, 0.05, 0.3), Vector3.UP, 0.6, Vector2(0.3, 0.3), Color(2.0, 1.6, 0.6), "star", Vector3.ZERO, 60.0); g.position.y = 2.0; p.add_child(g); Gfx.burst(g)
		"gate": Snd.at("s_chain", c.lever, 6.0, 0.7).max_distance = 90.0; c.lever.get_node("Arm").rotation.x = 0.7
		"go_car", "go_boat": _ride(n == "go_car")
func _drag(p: Player, at: Vector3) -> void:   # выбывшего утаскивают под землю руки Хохотуна
	var a := Animal.make(p.kind); var n := Node3D.new(); n.position = at + Vector3(0, 0.05, 0); camp().add_child(n); a.force = "startle"; n.add_child(a); a.rotation.y = p.body.rotation.y; p.visible = false; Snd.at("hands", n, 3.0); Gfx.ring(n, 1.8, Color("50ff90"), 0.8, 0.1); var h: Array[GhostHand] = []
	for i in 3: var g := GhostHand.new(); var s := Vector3(sin(i * TAU / 3 + 0.5), 0, cos(i * TAU / 3 + 0.5)); g.root = n.global_position + s * 0.75 - Vector3(0, 0.3, 0); n.add_child(g); g.global_position = g.root; g.scale = Vector3.ONE * 0.42; h.append(g); Gfx.flash(n, Color("50ff90"), 2.0, 5.0, 0.6, 0.3)
	var t := 0.0
	while t < 1.7 and is_instance_valid(n):
		await get_tree().process_frame; if not is_instance_valid(n): return
		var d := get_process_delta_time(); t += d; var u := smoothstep(0.0, 0.35, t); var dn := smoothstep(0.75, 1.6, t); a.position.y = -1.5 * dn
		for i in 3: var s := Vector3(sin(i * TAU / 3 + 0.5), 0, cos(i * TAU / 3 + 0.5)); h[i].closed = t > 0.35; var w: Vector3 = n.global_position + s * lerpf(0.75, 0.26, smoothstep(0.2, 0.4, t)) + Vector3(0, lerpf(-0.3, 1.0 - 0.25 * i, u) - 1.5 * dn, 0); h[i].grip(w, n.global_position + Vector3(0, w.y, 0), s, d)
	if is_instance_valid(n): n.queue_free()
func _ride(car: bool) -> void:   # уезжает вместе с пассажирами
	var c := camp(); var o: Node3D = c.car if car else c.boat; var a := o.position; var t := 0.0; if car: Snd.at("r_boost", o, 4.0, 0.7)
	else: Snd.at("whoosh", o, 0.0, 0.7)
	while t < 6.0 and is_instance_valid(o) and phase in ["play", "over"]:
		await get_tree().process_frame; if not is_instance_valid(o): return
		var d := get_process_delta_time(); t += d; var v := minf(t * 4.0, 11.0) if car else minf(t * 1.2, 2.4); o.position += (Vector3(0.0 if o.position.z > 38.0 else -0.022, 0, 1).normalized() if car else Vector3(-0.35, 0, -1).normalized()) * v * d
		if car: o.rotation.y = lerp_angle(o.rotation.y, PI, d * 1.5)
	if is_instance_valid(o): o.visible = false; if _car_on and car: _car_on.queue_free(); _car_on = null
@rpc("authority", "call_local", "reliable") func _toss(a: Vector3, b: Vector3) -> void:
	if not here(): return
	var n := Kit.kart("c_cracker"); camp().add_child(n); n.position = a; Snd.at("whoosh", n, -6.0, 1.5); var t := n.create_tween(); t.tween_method(func(u: float) -> void: n.position = a.lerp(b, u) + Vector3(0, sin(u * PI) * 1.4, 0); n.rotation = Vector3(u * 9.0, u * 4.0, 0), 0.0, 1.0, 0.7); t.tween_interval(1.9); t.tween_callback(n.queue_free); var s := Gfx.sparks(14, 0.3, Vector3(0.02, 0.02, 0.02), Vector3.UP, 0.8, 0.05, Color(3, 2, 0.6)); s.position.y = 0.3; n.add_child(s)
@rpc("authority", "call_local", "reliable") func _boom(p: Vector3) -> void:
	if not here(): return
	var n := Node3D.new(); n.position = p; camp().add_child(n); get_tree().create_timer(3.0).timeout.connect(n.queue_free)
	for i in 5:
		Snd.at("r_blast", n, 2.0 - i, randf_range(1.3, 1.9)).max_distance = 80.0; Gfx.flash(n, [Color("ff5a5a"), Color("ffe060"), Color("60a0ff")][i % 3], 7.0, 14.0, 0.25, 0.5); var g := Gfx.bits(26, 0.7, Vector3(0.1, 0.1, 0.1), Vector3.UP, 7.0, Vector2(0.05, 0.4), [Color(3, 0.7, 0.5), Color(3, 2.2, 0.5), Color(0.7, 1.4, 3)][i % 3], "streak", Vector3(0, -7, 0), 80.0); n.add_child(g); Gfx.burst(g); await get_tree().create_timer(randf_range(0.10, 0.22)).timeout
		if not is_instance_valid(n): return
@rpc("authority", "call_local", "unreliable") func _ping_at(p: Vector3) -> void: ui.wave(p)
@rpc("authority", "call_local", "reliable") func _hint() -> void: _spy = 6.0; Snd.play("ask", -4.0, 1.4)
func _track(run: bool, id: int) -> void:   # следы бегущих видит только маньяк, клочки ваты за раненым видят все
	if phase != "play" or not id in folk: return
	if id == killer(): return
	var p: Player = folk[id]
	if bad() and pub.kind == "hunter": _print(p.position, Color(0.75, 1.0, 0.25, 0.95 if run else 0.55), 16.0 if run else 9.0)
	elif bad() and run: _print(p.position, Color(1.0, 0.35, 0.18, 0.7), 2.6)
	if st(id) == Life.HURT and randf() < 0.55: _print(p.position + Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.2)), Color(0.95, 0.90, 0.80, 0.8), 14.0, 0.13)
static var _dm: StandardMaterial3D
func _print(p: Vector3, c: Color, sec: float, z := 0.30) -> void:
	if _dm == null: _dm = StandardMaterial3D.new(); _dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; _dm.albedo_texture = Gfx.dot(); _dm.vertex_color_use_as_albedo = true
	var m := MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2(z, z * 1.4); m.mesh = q; var mt: StandardMaterial3D = _dm.duplicate(); mt.albedo_color = c; m.material_override = mt; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.position = p + Vector3(0, 0.05, 0); m.rotation.y = randf() * TAU; camp().add_child(m); var t := m.create_tween(); t.tween_property(mt, "albedo_color:a", 0.0, sec).set_ease(Tween.EASE_IN); t.tween_callback(m.queue_free)
func _hear(id: int, p: Node, mn: int) -> bool:   # выбывшие говорят между собой
	var im := phase == "play" and not bad() and mine() in [Life.DEAD, Life.OUT]; var he := phase == "play" and id != killer() and st(id) in [Life.DEAD, Life.OUT]
	if he and not im: return false
	if not p is AudioStreamPlayer3D: return true
	var table := phase != "play" or (im and he); p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED if table else AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE; p.panning_strength = 0.35 if table else 1.0; var w := not table and play.me() != null and wall(play.me().position, pos(id)); p.max_distance = 0.0 if table else Voice.FAR[clampi(mn, 0, 2)] * (0.65 if w else 1.0); p.bus = "Wall" if w else "Voice"; p.volume_db = 5.0; return true
# камера выбывших
func _spec_on() -> void:
	if not here() or phase != "play" or not mine() in [Life.DEAD, Life.OUT] or bad() or _spec: return
	if not Net.me() in pub.cast: ui.say("Матч уже идёт. Вы смотрите, а в следующем играете", UI.GOLD, 6.0)
	if _spec == null: _spec = Camera3D.new(); _spec.fov = 70.0; play.add_child(_spec)
	_spec.current = true; _spec_next()
func _spec_off() -> void: if _spec: _spec.queue_free(); _spec = null; if play.me(): play.me().cam.current = true
func _spec_next() -> void:
	var l: Array = runners().filter(func(i: int) -> bool: return not st(i) in [Life.DEAD, Life.OUT] and i in folk); if l.is_empty(): l = [killer()]
	_spec_id = l[(l.find(_spec_id) + 1) % l.size()]; ui.refresh()
func watching() -> bool: return _spec != null and phase == "play"
# что рядом
func _look() -> void:
	_use = {}; var m := play.me()
	if m == null: return
	if phase == "wait": if Net.is_host() and not ui.panel and flat(m.position, Vector3.ZERO) < 5.0: _use = {"do": "panel", "k": 0, "text": "настроить матч"}
	if phase != "play" or job: return
	var c := camp(); var p := m.position; _ub = 9.0; var take := func(l: float, r: float, do: String, k: int, t: String) -> void: if l < r and l / r < _ub: _ub = l / r; _use = {"do": do, "k": k, "text": t}
	if bad():
		if m.stun > 0.0: return
		var ho := 0; for id: int in runners(): if st(id) == Life.CARRY: ho = id
		if ho:
			for i in c.cages.size(): if not i in pub.cage: take.call(flat(p, c.cages[i].p), 2.4, "cage", i, "посадить в клетку")
		else:
			for id: int in runners(): if st(id) == Life.DOWN: take.call(flat(p, pos(id)) * 0.6, 1.3, "lift", id, "поднять на плечо: " + who(id)[0])
			for i in c.hides.size(): take.call(flat(p, c.hides[i].p), 1.6, "peek", i, "заглянуть внутрь")
			for i in c.vaults.size(): take.call(flat(p, c.vaults[i].p), 1.25, "vault", i, "перелезть")
		for i: int in pub.pals: if pub.pals[i] == 1: take.call(flat(p, c.pals[i].p), 2.0, "smash", i, "сломать заслон")
		for i: int in pub.doors: if pub.doors[i] == 1: take.call(flat(p, c.leaves[i].p), 1.7, "kick", i, "выбить дверь")
		return
	if Net.me() in pub.hid: _use = {"do": "unhide", "k": 0, "text": "вылезти"}; return
	if not able(Net.me()) or Net.me() in pub.car or Net.me() in pub.boat or Net.me() in pub.snared: return
	var v: Array = pub.inv.get(Net.me(), ["", ""]); var near_car := flat(p, c.car.position) < 3.6
	for i: int in pub.cage: if pub.cage[i] != Net.me(): take.call(flat(p, c.cages[i].p) * 0.6, 1.5, "save", pub.cage[i], "освободить: " + who(pub.cage[i])[0])
	for id: int in runners():
		if id == Net.me(): continue
		if st(id) == Life.DOWN: take.call(flat(p, pos(id)) * 0.6, 1.2, "raise", id, "поставить на ноги: " + who(id)[0])
		elif st(id) == Life.HURT and not id in pub.hid: take.call(flat(p, pos(id)) + 0.5, 1.9, "heal", id, "перевязать: " + who(id)[0])
	for i: int in pub.items: var it: Array = pub.items[i]; if absf(it[1].y - p.y) < 1.6: take.call(flat(p, it[1]) * 0.7, 1.25, "take", i, "взять: " + (PARTS[it[0]][0] if it[0] in PARTS else TOOLS[it[0]]).to_lower())
	if near_car and not pub.get("gone_car", false):
		if v[0] != "" and pub.got[v[0]] < pub.need[v[0]]: take.call(0.2, 1.0, "fit", 0, "поставить: " + PARTS[v[0]][0].to_lower())
		elif pub.need.keys().all(func(q: String) -> bool: return pub.got[q] >= pub.need[q]):
			if pub.eng < 1.0: take.call(0.3, 1.0, "crank", 0, "заводить мотор (громко)")
			elif pub.gate >= 1.0: take.call(0.3, 1.0, "ride", 0, "сесть в машину")
	if pub.eng >= 1.0 and pub.gate < 1.0: take.call(flat(p, c.lever.position), 2.0, "lever", 0, "открыть ворота")
	if not pub.get("gone_boat", false) and flat(p, c.boat.position) < 3.6:
		if pub.oars and pub.boat.size() < 2: take.call(0.3, 1.0, "row", 0, "сесть в лодку")
		elif v[1] == "oars" and not pub.oars: take.call(0.2, 1.0, "oars", 0, "вставить вёсла")
	for id: int in pub.snared: if id != Net.me(): take.call(flat(p, pos(id)) * 0.5, 1.2, "untrap", id, "разжать капкан: " + who(id)[0])
	for i: int in pub.traps: if pub.traps[i][2] == 0: take.call(flat(p, pub.traps[i][0]), 1.7, "disarm", i, "обезвредить капкан")
	for i in c.hides.size(): if not i in pub.hid.values() and c.inside(p) == c.inside(c.hides[i].p): take.call(flat(p, c.hides[i].p), 1.5, "hide", i, "спрятаться")
	for i in c.pals.size(): var z: int = pub.pals.get(i, 0); if z < 2: take.call(flat(p, c.pals[i].p), 1.9 if z == 0 else 1.6, ["fell", "hurdle"][z], i, ["уронить заслон", "перепрыгнуть"][z])
	for i in c.vaults.size(): take.call(flat(p, c.vaults[i].p), 1.3, "vault", i, "перелезть в окно")
	for i in c.leaves.size(): if pub.doors.get(i, 0) < 2: take.call(flat(p, c.leaves[i].p) + 0.3, 1.7, "door", i, "открыть дверь" if pub.doors.get(i, 0) == 1 else "закрыть дверь")
func hint() -> String:
	if phase == "play" and watching(): return "%s  смотреть за другим" % Settings.key("hit")
	return Settings.key("use") + "  " + _use.text if _use else ""
const HOLD := ["fit", "crank", "lever", "oars", "save", "raise", "heal", "lift", "cage", "smash", "kick", "peek", "ride", "row", "untrap", "disarm"]
func _input(e: InputEvent) -> void:
	if not here() or play.me() == null or play.me().bot or e.is_echo() or play.stopped(): return
	var esc: bool = e is InputEventKey and e.physical_keycode == KEY_ESCAPE and e.is_pressed(); var done := true
	if e.is_action_released("use"):
		if job and job.do in HOLD: _stop.rpc_id(1)
		done = false
	elif e.is_action_released("block") and pw.aiming: pw.aiming = false
	elif not e.is_pressed(): return
	elif esc and ui.book: ui.book = false; ui.refresh()
	elif esc and ui.panel and phase == "wait": ui.panel = false; ui.refresh()
	elif e.is_action("use") and _use and not ui.busy(): act()
	elif watching() and e.is_action("hit"): _spec_next()
	elif phase == "play" and bad() and e.is_action("hit"): swing()
	elif phase == "play" and bad() and (e.is_action("sab") or e.is_action("block")): done = pw.press("sab" if e.is_action("sab") else "block")
	elif phase == "wait" and e.is_action("map"): ui.book = not ui.book; ui.refresh()
	elif phase == "play" and not bad() and able(Net.me()) and e.is_action("hit"): _wish.rpc_id(1, "tool", 0)
	elif phase == "play" and not bad() and able(Net.me()) and e.is_action("drop"): _wish.rpc_id(1, "drop", 0)
	elif e.is_action("map") and phase == "play": ui.map = not ui.map
	else: done = false
	if done and not ui.busy(): get_viewport().set_input_as_handled()
func act() -> void:
	if _use.do == "panel": ui.panel = true; ui.refresh(); return
	_wish.rpc_id(1, _use.do, _use.k)
func swing() -> void:
	if pw.fire(): return
	var m := play.me(); if cool > 0.0 or pw.hold > 0.0 or pw.load_ > 1.2 or pub.veil or m.stun > 0.0 or job or runners().any(func(i: int) -> bool: return st(i) == Life.CARRY): return
	cool = K().cool; _swing = K().wind; (m.body as Butcher).chop(K().wind); Snd.at(SWING[pub.kind], m, -2.0, randf_range(0.92, 1.05))
const SWING := {"butcher": "s_swing", "hunter": "s_swing2", "wraith": "s_claw", "brute": "s_swing3", "ranger": "s_swing2"}
func dash() -> void:
	var m := play.me(); if dash_cool > 0.0 or m.stun > 0.0 or job or _slow > 0.0: return
	dash_cool = K().dash_cool; _dash = K().dash_t; _dy = m.yaw; Snd.at("s_grunt", m, 2.0, 0.8); (m.body as Butcher).act("dash", K().dash_t)
func _process(d: float) -> void:
	if not on(): return
	eerie = move_toward(eerie, 0.0, d * 0.5)
	for id: int in folk.keys(): if not is_instance_valid(folk[id]): folk.erase(id)   # кто-то вышел
	if phase == "play": Snd.count("camp", left, 10, false)
	left = maxf(0.0, left - d) if phase in ["intro", "play"] else left; if multiplayer.is_server(): _serve(d)
	if not here() or play.me() == null or play.me().cam == null: return
	_guests()
	var m := play.me(); cool = maxf(0.0, cool - d); dash_cool = maxf(0.0, dash_cool - d); _slow = maxf(0.0, _slow - d); _fast = maxf(0.0, _fast - d); _spy = maxf(0.0, _spy - d); if job: job.t += d
	m.frozen = phase in ["intro", "over"] or ui.busy() or (job.size() > 0 and not job.do in ["take"]); _look(); _pace(m, d)
	if phase == "play" and m.bot: brain.play_me(d)
	if _swing >= 0.0: _swing -= d; if _swing < 0.0: _strike.rpc_id(1, m.position, m.yaw)
	if Voice.on and Voice.level > 0.10 and Voice.manner == 2 and phase == "play" and not bad(): _yell -= d; if _yell <= 0.0: _yell = 1.2; _shout.rpc_id(1, 26.0)
	if killer() in folk and is_instance_valid(folk[killer()]) and folk[killer()].body is Butcher: var bt: Butcher = folk[killer()].body; bt.carry = runners().any(func(i: int) -> bool: return st(i) == Life.CARRY); bt.rage = lerpf(bt.rage, 1.0 if _chase > 2.0 or _hunt > 1.0 else 0.0, d * 2.0)
	_mood(m, d)
	if _spec and _spec_id in folk and is_instance_valid(folk[_spec_id]):
		var o: Player = folk[_spec_id]; var y := m.yaw; var at := o.global_position + Vector3(0, 1.1 * minf(o.tall, 1.5), 0); var w := at + Basis(Vector3.UP, y) * Basis(Vector3.RIGHT, clampf(m.pitch, -1.0, 0.1)) * Vector3(0, 0.3, 3.0); var q := play.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at, w, 1)); if q: w = q.position.lerp(at, 0.12)
		_spec.global_position = _spec.global_position.lerp(w, 1.0 - exp(-10.0 * d)); if _spec.global_position.distance_to(at) > 0.1: _spec.look_at(at)
	elif _spec and phase == "play" and Engine.get_process_frames() % 30 == 0: _spec_next()
	for id: int in folk:
		var p: Player = folk[id]; if not is_instance_valid(p) or p.mine: continue
		p.tag(p.visible and id != killer() and (phase != "play" or (not bad() and p.position.distance_to(m.position) < 9.0)))
	var free_ := ui.busy() or play.stopped(); if not m.bot and DisplayServer.window_is_focused(): var want := Input.MOUSE_MODE_VISIBLE if free_ else Input.MOUSE_MODE_CAPTURED; if Input.mouse_mode != want: Input.mouse_mode = want
var _yell := 0.0
var _dy := 0.0               # куда повёрнут в рывке: круто не свернуть
func _pace(m: Player, d: float) -> void:   # с какой скоростью я сейчас иду
	if phase != "play": m.rate = 1.0; m.push = Vector3.ZERO; return
	var r := 1.0; var k := K()
	if bad():
		var see := false; for id: int in runners(): if able(id) and not id in pub.hid and id in folk: var g := pos(id) - m.position; if g.length() < 15.0 and g.normalized().dot(Basis(Vector3.UP, m.yaw) * Vector3.FORWARD) > 0.3 and not wall(m.position, pos(id)): see = true
		_chase = minf(k.bonus_t, _chase + d) if see else maxf(0.0, _chase - d * 2.0); r = 1.0 + k.bonus * smoothstep(3.0, k.bonus_t, _chase)
		if runners().any(func(i: int) -> bool: return st(i) == Life.CARRY): r *= k.carry_k
		r *= pw.pace()
		if _slow > 0.0: r *= _slow_k
		if _dash > 0.0:
			_dash -= d; m.yaw = _dy + clampf(wrapf(m.yaw - _dy, -PI, PI), -1.3 * d, 1.3 * d); _dy = m.yaw; m.push = Basis(Vector3.UP, m.yaw) * Vector3.FORWARD * float(k.dash); if _dash <= 0.0: m.push = Vector3.ZERO; _slow = k.dash_after; _slow_k = k.dash_k
		else: m.push = Vector3.ZERO
	else:
		if mine() == Life.HURT: r = Killers.RUNNER.hurt_k
		elif mine() == Life.DOWN: r = Killers.RUNNER.crawl / Killers.RUNNER.walk
		if pub.inv.get(Net.me(), ["", ""])[0] in ["wheel", "battery", "canister"]: r *= Killers.RUNNER.part_k
		if _fast > 0.0: r *= Killers.RUNNER.boost
		m.sneak = mine() in [Life.OK, Life.HURT]; m.torch.visible = true; if mine() in [Life.DOWN, Life.CARRY, Life.CAGE]: m.lit = false; m.low_walk = false
	m.rate = r
const CHASE := {"butcher": "m_chase", "hunter": "m_chase_h", "wraith": "m_chase_w", "brute": "m_chase_b", "ranger": "m_chase_r"}
func _mood(m: Player, d: float) -> void:   # сердце, музыка погони, дрожь экрана
	if phase != "play" or bad() or watching() or not killer() in folk: Gfx.dread(0.0); _tune(CHASE[pub.get("kind", "butcher")] if phase == "play" and bad() and _chase > 4.0 else "m_fire" if phase == "wait" else _night()); _near_k = 99.0; return
	var kp := pos(killer()); if m.position.distance_to(pw.ghost_at()) < m.position.distance_to(kp): kp = pw.ghost_at()
	_near_k = m.position.distance_to(kp); var h := clampf(1.0 - (_near_k - 5.0) / 23.0, 0.0, 1.0); _beat -= d * lerpf(0.9, 2.5, h)
	if h > 0.02 and _beat <= 0.0: _beat = 1.0; Snd.play("s_heart", lerpf(-22.0, -1.0, sqrt(h)), lerpf(0.9, 1.1, h))
	var gh := kp.distance_to(pos(killer())) > 0.1; var f := (m.position - kp).normalized() if gh else Basis(Vector3.UP, folk[killer()].yaw) * Vector3.FORWARD; var hot: bool = _near_k < 13.0 and f.dot((m.position - kp).normalized()) > 0.4 and able(Net.me()) and not Net.me() in pub.hid and not wall(kp, m.position) and (gh or not pub.veil); _hunt = clampf(_hunt + (d if hot else -d * 0.4), 0.0, 5.0)
	Gfx.dread(maxf(maxf(0.0, h - 0.45) * 0.5, eerie * 0.75)); _tune(CHASE[pub.get("kind", "butcher")] if _hunt > 0.8 else _night())
var _hunt := 0.0
func _night() -> String:   # тема ночи: Мясник слышит свою, остальным всё тревожнее
	if phase == "over": return "m_fall" if (pub.result.win == "killer") != bad() else "m_result"
	if pub.get("gate", 0.0) >= 1.0: return "m_escape"
	if bad(): return "m_hunter"
	return "m_camp2" if pub.get("eng", 0.0) >= 1.0 or pub.get("got", {}).values().reduce(func(a: float, b: float) -> float: return a + b, 0.0) >= 3 else "m_camp"
