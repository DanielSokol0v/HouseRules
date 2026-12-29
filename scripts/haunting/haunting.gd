class_name Haunting extends Node
# режим «Проклятое поместье»: правила. Решает хозяин комнаты, остальные просят. Наблюдатель думает в watcher.gd, пугает omens.gd, экран рисует haunt_ui.gd, боты в haunt_brain.gd
const TOOLS := {"medkit": "Аптечка", "hbatt": "Батарейки", "halarm": "Будильник", "hward": "Оберег"}
const TIP := {"medkit": "лечит вас или друга", "hbatt": "заряжают фонарик", "halarm": "звенит и уводит его", "hward": "сам отгонит его один раз"}
const OPTS := [["diff", "Сложность", [0, 1, 2, 3]], ["fill", "Добить ботами до", [0, 2, 4, 6, 8, 12]], ["time", "Минут до рассвета", [20, 30, 45, 0]]]
const DIFF := [
	{"name": "Лёгкая", "run": 4.55, "see": 9.0, "first": 150.0, "gap": 95.0, "peek": 0.08, "bleed": 100.0, "batt": 480.0, "tools": 1.5, "hold": 24.0, "esc": 100.0},
	{"name": "Обычная", "run": 4.95, "see": 11.5, "first": 105.0, "gap": 70.0, "peek": 0.18, "bleed": 80.0, "batt": 360.0, "tools": 1.0, "hold": 32.0, "esc": 80.0},
	{"name": "Тяжёлая", "run": 5.20, "see": 13.5, "first": 70.0, "gap": 50.0, "peek": 0.32, "bleed": 60.0, "batt": 270.0, "tools": 0.7, "hold": 40.0, "esc": 65.0},
	{"name": "Кошмар", "run": 5.45, "see": 16.0, "first": 40.0, "gap": 34.0, "peek": 0.50, "bleed": 45.0, "batt": 200.0, "tools": 0.45, "hold": 48.0, "esc": 55.0}]
const WALK := 2.9
const RUN := 5.15
const STN: Array[String] = ["clock", "piano", "shelf", "dinner", "fuse", "dolls", "radio", "safe"]
const LOCK := {"cellar": "cellar", "master": "master", "nursery": "nursery", "nurs2": "nursery", "u3": "attic", "u4": "attic"}
const SHUT := {"books": "crypt", "crypt": "crypt", "pic": "pic", "secret": "secret"}   # двери, которые открывает не ключ
const C := Vector3(-9, -3.4, -4.5)   # середина круга
const SAY := {"find": "Соберите дары и отнесите в склеп", "ritual": "Зажгите знаки по порядку", "hold": "Держите круг", "run": "Бегите к выходу", "free": "Дом свободен, выходите"}
var play: PlayHall
var ui: HauntUI
var mind: Watcher
var omens: Omens
var brain: HauntBrain
var phase := "off"           # off wait intro play over
var pub := {}
var opt := {"diff": 1, "fill": 0, "time": 30}
var left := 0.0
var folk := {}
var lore := {}
var job := {}
var jobs := {}
var mob: Stalker             # тело Наблюдателя у каждого
var mst := "gone"            # чем он занят
var tgt := 0
var charge := 1.0            # заряд своего фонарика
var riddle: TaskUI
var watch_ := false          # смотрю чужими глазами
var _use := {}
var _ub := 9.0
var _fast := 0.0
var _beat := 0.0
var _yell := 0.0
var _sh := 0.0
var _things := {}
var _was := "off"
var _old := {}
var _music := ""
var _spec: Camera3D
var _spec_id := 0
var _mp := Vector3.ZERO
var _my := 0.0
var _mv := Vector3.ZERO
var _ringing := {}
var _signs: Array = []
var _candles: Array = []
var _exit: OmniLight3D
var _fear := 0.0
var _track := -1.0
# только у хозяина
var S := {}
var came := {}
func _ready() -> void:
	name = "Haunting"; ui = HauntUI.new(); ui.d = self; play.hud.add_child(ui); mind = Watcher.new(); mind.d = self; add_child(mind); omens = Omens.new(); omens.d = self; add_child(omens); brain = HauntBrain.new(); brain.d = self; add_child(brain)
func _exit_tree() -> void: Voice.rule = Callable(); Voice.ears = []; Gfx.dread(0.0)
func on() -> bool: return phase != "off"
func here() -> bool: return on() and play.place != null and play.place.id == "manor"
func manor() -> ManorPlace: return play.place as ManorPlace
func D() -> Dictionary: return DIFF[clampi(int(pub.get("opt", opt).diff), 0, 3)]
func st(id: int) -> int: return pub.st[id][0] if "st" in pub and id in pub.st else Life.DEAD
func mine() -> int: return st(Net.me())
func able(id: int) -> bool: return st(id) in [Life.OK, Life.HURT]
func crew() -> Array: return pub.get("st", {}).keys()
func who(id: int) -> Array: return pub.get("names", {}).get(id, ["Кто-то", "rat"])
func stage() -> String: return pub.get("stage", "find")
func pos(id: int) -> Vector3: return folk[id].position if id in folk and is_instance_valid(folk[id]) else Vector3(0, -999, 0)
func ringed(p: Vector3) -> bool: return Slasher.flat(p, C) < 3.3 and absf(p.y - C.y) < 1.5
func flames() -> int: return pub.get("fl", []).count(true)
func _by() -> int: var s := multiplayer.get_remote_sender_id(); return s if s else 1
func _all(m: StringName, a := []) -> void:
	for id: int in Net.here.keys():
		if id in Net.players: callv("rpc_id", [id, m] + a)
# ---------- хозяин ----------
func _push(t := -1.0) -> void:
	if t >= 0.0: left = t
	pub.t = left
	if S and phase in ["intro", "play", "over"]:
		pub.st = {}
		for id: int in S.life: var l: Life = S.life[id]; pub.st[id] = [l.st, 0, snappedf(l.t, 0.1)]
	_all(&"_got", [phase, pub])
func opening() -> void: phase = "wait"; S = {}; pub = {"opt": opt, "came": came.keys()}; _push(0.0)
func close() -> void: phase = "off"; came = {}; pub = {}; S = {}; _push(0.0)
func set_opt(k: String, v: int) -> void: if multiplayer.is_server() and phase == "wait": opt[k] = v; pub.opt = opt; _push()
func ready_all() -> bool: return Net.players.keys().all(func(i: int) -> bool: return i in pub.get("came", []))
func total() -> int: return maxi(Net.players.size(), int(pub.get("opt", opt).fill))
func zone_of(p: Vector3) -> String:
	return {"Спальня хозяев": "master", "Детская": "nursery", "Бельевая": "attic", "Чердак": "attic", "Тайная комната": "secret", "Склеп": "crypt", "Погреб": "cellar", "Котельная": "cellar"}.get(manor().room_at(p + Vector3(0, 0.1, 0)), "")
var sd := 0                  # для проверок: заданный расклад
func start() -> void:
	if not multiplayer.is_server() or not phase in ["wait", "over"] or not here(): return
	var ids: Array = Net.players.keys().filter(func(i: int) -> bool: return i in came); if ids.is_empty(): return
	var names := {}; var kinds := Animal.KINDS.duplicate(); for id: int in ids: names[id] = [Net.players[id].name, Net.players[id].kind]; kinds.erase(Net.players[id].kind)
	kinds.shuffle(); var bn := ["Пряник", "Кнопка", "Валенок", "Батон", "Шпроте", "Пельмень", "Укроп", "Плюшка", "Кефир", "Сырник", "Бублик", "Огурец"]; bn.shuffle(); var bl: Array = []
	for i in maxi(0, int(opt.fill) - ids.size()): names[-1 - i] = [bn[i % 12], kinds[i % kinds.size()]]; bl.append(-1 - i)
	var run: Array = ids + bl; var n := run.size(); var m := manor(); m.reset(); var seed_ := sd if sd else randi() % 1000000; lore = Lore.make(seed_, n)
	S = {"life": {}, "jobs": Jobs.new(), "noise": Din.new(), "tm": 0.0, "score": {}, "val": [0.0, 0.0], "fear": 0.0, "blow": 9.0, "alarm": [], "said": -99.0, "sad": 0.0, "miss": 0}
	for id: int in run: S.life[id] = Life.new(); S.score[id] = {"docs": 0, "solve": 0, "relic": 0, "save": 0, "hits": 0}
	var where := {}; for i in n: where[run[i]] = [Vector3((i % 4 - 1.5) * 1.1, 0.1, 7.6 - (i / 4) * 1.1), 0.0]
	var op := {}; for k: String in m.leaves: op[k] = false
	for k: String in ["g0", "g1", "g3", "u0", "u2", "c1"]: op[k] = true
	pub = {"opt": opt, "came": came.keys(), "cast": run, "n": n, "bots": bl, "names": names, "seed": seed_, "items": _hide(n), "inv": {}, "keys": [], "fuses": 0, "power": false, "open": op, "free": [], "solved": [], "docs": [], "put": [], "stage": "find", "sym": 0, "fl": [false, false, false, false, false, false], "hold": 0.0, "val": [false, false], "toy": false, "hid": {}, "where": where, "round": randi()}
	S.next = 1000; mind.fresh(); omens.fresh(); brain.fresh(); phase = "intro"; _push(11.0)
func _hide(n: int) -> Dictionary:   # разложить вещи так, чтобы каждый ключ лежал там, куда уже можно войти
	var m := manor(); var by := {}
	for s: Dictionary in m.spots:
		var z := zone_of(s.p); if Slasher.flat(s.p, Vector3(-14.5, 0, 5.0)) < 0.4 and s.p.y > 1.0 and s.p.y < 2.5: continue   # за каминную полку не дотянуться
		if m.nav.near(s.p - Vector3(0, 0.0 if s.k == "low" else 0.9, 0), 6) < 0: continue
		by.get_or_add(z, []).append(s)
	for z: String in by: by[z].shuffle()
	var it := {}; var c := [0]; var lay := func(kind: String, zones: Array, arg := -1, top := false) -> bool:
		var zs := zones.filter(func(z: String) -> bool: return z in by and by[z].size() > 0); if zs.is_empty(): return false
		var z: String = zs[randi() % zs.size()]
		if "" in zs and randf() < 0.45: z = ""
		var l: Array = by[z]; var j := l.size() - 1
		if top: for q in l.size(): if l[q].k == "top": j = q; break
		var s: Dictionary = l.pop_at(j); it[c[0]] = [kind, s.p, randf() * TAU, arg]; c[0] += 1; return true
	var open: Array = [""]; var zs: Array = Lore.KEYS.keys(); zs.shuffle()
	if n <= 2: zs.erase("cellar"); zs.insert(1 + randi() % 3, "cellar")
	for z: String in zs: lay.call("hkey", [open[-1]] if open.size() == 1 or randf() < 0.6 else open, Lore.KEYS.keys().find(z)); open.append(z)
	for i in 3: lay.call("hfuse", ["", "cellar"] if i else [""])
	for i in int(lore.need): lay.call("hnote", open, i, true)
	for i in Lore.STORY.size(): lay.call("hnote", open, int(lore.need) + i, true)
	if "hmirror" in lore.relics: lay.call("hmirror", ["attic"])
	var k: float = D().tools
	for q: Array in [["medkit", 1.5 + n * 0.5], ["hbatt", 2.0 + n * 0.6], ["halarm", 1.0 + n * 0.3], ["hward", 1.0 + n * 0.3]]: for i in maxi(1, roundi(q[1] * k)): lay.call(q[0], open)
	for z: String in ["crypt", "secret"]: lay.call("hward" if z == "crypt" else "medkit", [z])
	it[c[0]] = ["hnote", m.at("toy") + Vector3(0.5, 0.02, 0.4), 0.3, lore.last]; c[0] += 1; it[c[0]] = ["hrattle", m.at("toy") + Vector3(0, 0.02, -0.3), 0.8, -1]; return it
func gone(id: int) -> void:   # игрок вышел
	came.erase(id); if "came" in pub: pub.came = came.keys()
	if not on(): return
	if phase in ["intro", "play"] and id in S.get("life", {}) and S.life[id].st == Life.DEAD: S.get_or_add("fell", []).append(pub.names[id])
	if phase in ["intro", "play"] and id in S.get("life", {}): _drop(id, 0); _drop(id, 1); _out(id, Life.DEAD); S.life.erase(id); _check()
	_push()
func secs_left() -> bool: return secs() > 0.0 or stage() in ["run", "free"]
func secs() -> float: return float(pub.get("opt", opt).time) * 60.0
func _serve(d: float) -> void:
	if not Net.online() or S.is_empty(): return
	if phase == "intro" and left <= 0.0: phase = "play"; _push(secs() if secs() > 0.0 else 0.0)
	if phase != "play": return
	S.tm += d; S.sad += d; S.noise.tick(d); var dirty := false
	for id: int in S.life.keys():
		var l: Life = S.life[id]; var fast := 1.0
		if l.st == Life.DOWN and S.jobs.busy("raise:%d" % id): fast = 0.0
		if l.tick(d * fast) and l.st == Life.DOWN: _out(id, Life.DEAD); _say("h_dead", 9.0); dirty = true
	for q: Array in S.jobs.tick(d): _finish(q[0], q[1]); dirty = true
	for i in 2:
		if S.val[i] > 0.0:
			S.val[i] -= d; if S.val[i] <= 0.0 and not "crypt" in pub.free: S.val[i] = 0.0; pub.val[i] = false; dirty = true
	for q: Array in S.alarm.duplicate():
		q[1] -= d; q[2] -= d
		if q[2] <= 0.0: q[2] = 1.0; S.noise.make(q[0], 22.0, 0)
		if q[1] <= 0.0: S.alarm.erase(q); _all(&"_ring", [q[3], q[0], false])
	mind.tick(d); omens.tick(d); dirty = _rite(d) or dirty
	if S.sad > 300.0 and int(opt.diff) < 2 and stage() == "find": S.sad = 0.0; _say("h_sad"); _hint()
	if stage() in ["run", "free"]:
		for id: int in S.life.keys(): if S.life[id].able() and pos(id).z > 8.9 and absf(pos(id).x) < 1.7 and pos(id).y < 1.5: _out(id, Life.OUT); S.life[id].st = Life.OUT; dirty = true
	if secs() > 0.0 or stage() in ["run", "free"]:
		if left <= 0.0:
			for id: int in S.life: if not S.life[id].gone(): _out(id, Life.OUT if stage() == "free" else Life.DEAD)
			dirty = true
	if dirty: if not _check(): _push()
func _hint() -> void:   # забытая записка находится сама
	for i: int in pub.items:
		if pub.items[i][0] in ["hkey", "hnote", "hfuse"] and (pub.items[i][0] != "hnote" or int(pub.items[i][3]) < int(lore.need)): _all(&"_glow", [i]); return
func _rite(d: float) -> bool:   # обряд: держать круг, пока он задувает свечи
	if stage() != "hold": return false
	var inn := 0; var live := 0
	for id: int in S.life: if S.life[id].able(): live += 1; inn += int(ringed(pos(id)))
	var was := int(pub.hold * 50.0); S.blow -= d; var lit := flames()
	if inn > 0: pub.hold = minf(1.0, pub.hold + d / D().hold * (0.35 + 0.65 * inn / maxf(1.0, live)) * lit / 6.0)
	else: pub.hold = maxf(0.0, pub.hold - d / D().hold * 0.6)
	if S.blow <= 0.0:
		S.blow = randf_range(4.5, 8.0) * (1.25 if live <= 2 else 1.0) - float(opt.diff) * 0.6; var l: Array = range(6).filter(func(i: int) -> bool: return pub.fl[i])
		if l.size() > 1: var i: int = l[randi() % l.size()]; pub.fl[i] = false; _all(&"_fx", ["puff", 0, i]); return true
	if pub.hold >= 1.0:
		pub.stage = "free" if pub.toy else "run"; left = 75.0 if pub.toy else D().esc; for k: String in pub.open: if not k in ["secret", "pic"]: pub.open[k] = true
		pub.free = Lore.KEYS.keys() + ["crypt"] + pub.free.filter(func(z: String) -> bool: return z in ["pic", "secret"]); _say("h_peace" if pub.toy else "h_run"); mind.finale(pub.toy); return true
	return int(pub.hold * 50.0) != was
func _check() -> bool:
	var live := 0; var out := 0; var stand := 0
	for id: int in S.life: live += int(not S.life[id].gone()); out += int(S.life[id].st == Life.OUT); stand += int(S.life[id].able())
	if live > 0 and stand == 0 and stage() != "free":   # все лежат, поднять некому
		for id: int in S.life: if S.life[id].st == Life.DOWN: _out(id, Life.DEAD)
		live = 0
	if live > 0: return false
	var n: int = S.life.size(); var docs: int = pub.docs.size(); var win := "lost" if out == 0 else "secret" if stage() == "free" else "full" if out == n else "part"
	phase = "over"; S.jobs.on.clear(); pub.hid = {}; pub.result = {"win": win, "out": out, "all": n, "docs": docs, "of": lore.docs.size(), "time": int(S.tm), "score": S.score}; mind.still(); _push(0.0); _say({"lost": "h_w2", "secret": "h_w3", "full": "h_w0", "part": "h_w1"}[win]); return true
func _say(n: String, gap := 0.0) -> void:
	if gap > 0.0 and S.said > S.tm - gap: return
	S.said = S.tm; _all(&"_speak", [n])
func _out(id: int, how: int) -> void:
	var l: Life = S.life[id]; if l.gone(): return
	_unhand(id); _drop(id, 0); _drop(id, 1); l.st = how; l.seq += 1; l.t = 0.0; pub.hid.erase(id); if how == Life.DEAD: _all(&"_fx", ["dead", id, 0])
func _unhand(id: int) -> void:
	if S.jobs.stop(id): _all(&"_busy", [id, "", 0.0])
	for o: int in S.jobs.on.keys(): if S.jobs.on[o].key in ["raise:%d" % id, "heal:%d" % id]: S.jobs.stop(o); _all(&"_busy", [o, "", 0.0])
func _drop(id: int, s: int) -> void:
	var v: Array = pub.inv.get(id, ["", ""]); if v[s] == "": return
	var p := pos(id); if p.y < -50.0: p = Vector3(0, 0, 5)
	var g := manor().nav.near(p); if g >= 0: p.y = manor().nav.a.get_point_position(g).y
	S.next += 1; pub.items[S.next] = [v[s], Vector3(p.x, p.y + 0.02, p.z), randf() * TAU, -1]; v[s] = ""; pub.inv[id] = v
func loud(p: Vector3, r: float, by := 0) -> void: if phase == "play" and r > 0.5: S.noise.make(p, r, by)
func hurt(id: int) -> void:   # он дотянулся
	var l: Life = S.life[id]; if not l.able() or l.safe > 0.0: return
	var v: Array = pub.inv.get(id, ["", ""])
	if v[1] == "hward": v[1] = ""; pub.inv[id] = v; l.safe = 6.0; _all(&"_fx", ["ward", id, 0]); mind.repel(24.0); _push(); return
	pub.hid.erase(id); _unhand(id); S.score[id].hits += 1; S.fear = maxf(0.0, S.fear - 55.0); _all(&"_fx", ["hit", id, 0]); loud(pos(id), 14.0, id)
	if l.st == Life.OK: l.to(Life.HURT); l.safe = 4.0; _say("h_hit", 20.0)
	else: l.to(Life.DOWN, D().bleed); _drop(id, 0); _drop(id, 1); _say("h_down", 14.0)
	if not _check(): _push()
# чего хочет игрок
func wish(by: int, do: String, k: int) -> void:
	if phase != "play" or S.is_empty(): return
	var m := manor(); var p := pos(by); var l: Life = S.life.get(by); var key := "%s:%d" % [do, k]; if by in S.jobs.on or l == null or not l.able(): return
	var v: Array = pub.inv.get(by, ["", ""])
	if by in pub.hid:
		if do == "unhide": pub.hid.erase(by); _all(&"_fx", ["creak", by, 0]); _push()
		return
	match do:
		"take": if k in pub.items and p.distance_to(pub.items[k][1]) < 3.2: _begin(by, key, 0.35)
		"raise": if k in S.life and S.life[k].st == Life.DOWN and p.distance_to(pos(k)) < 3.0: _begin(by, key, 4.0)
		"heal": if k in S.life and S.life[k].st == Life.HURT and v[1] == "medkit" and p.distance_to(pos(k)) < 3.0: _begin(by, key, 3.5)
		"hide": if k < m.hides.size() and p.distance_to(m.hides[k].p) < 2.8 and not k in pub.hid.values(): pub.hid[by] = k; mind.saw_hide(by); _all(&"_fx", ["creak", by, 0]); _push()
		"door":
			var id: String = m.leaves.keys()[k]; if p.distance_to(m.leaves[id].p) > 3.0: return
			if locked(id): _all(&"_fx", ["rattle", by, k]); loud(p, 7.0, by); return
			pub.open[id] = not pub.open[id]; loud(p, 4.0 if folk[by].low_walk else 7.0, by); _push()
		"key":
			var id: String = m.leaves.keys()[k]; if LOCK.get(id, "") in pub.keys and p.distance_to(m.leaves[id].p) < 3.0: pub.free.append(LOCK[id]); pub.open[id] = true; _all(&"_fx", ["key", by, k]); _step(8.0); _push()
		"pull":
			var id: String = m.leaves.keys()[k]; if id in ["pic", "secret"] and p.distance_to(m.leaves[id].p) < 3.0: pub.free.append(id); pub.open[id] = true; _all(&"_fx", ["stone", by, k]); loud(p, 12.0, by); _push()
		"solve": if k < STN.size() and not STN[k] in pub.solved and p.distance_to(m.at(STN[k])) < 3.6: _solve(by, STN[k])
		"valve": if not pub.val[k] and p.distance_to(m.at(["valA", "valB"][k])) < 2.8: _begin(by, key, 4.0); loud(p, 14.0, by)
		"put":
			if p.distance_to(m.at("altar")) > 3.6: return
			if v[0] == "hrattle": pub.toy = true; v[0] = ""; _all(&"_fx", ["toy", by, 0]); _push()
			elif v[0] in lore.relics:
				pub.put.append(v[0]); v[0] = ""; S.score[by].relic += 1; _step(14.0); _all(&"_fx", ["put", by, pub.put.size() - 1])
				if pub.put.size() >= lore.relics.size(): pub.stage = "ritual"; _say("h_ritual")
				_push()
			pub.inv[by] = v
		"sym":
			if k > 5 or p.distance_to(m.at("sym%d" % k)) > 2.4: return
			if pub.fl[k]: return
			if stage() == "hold": _begin(by, key, 0.9)
			elif stage() == "ritual":
				if lore.sym[pub.sym] == k: _begin(by, key, 0.8)
				else: pub.sym = 0; pub.fl = [false, false, false, false, false, false]; S.miss += 1; _all(&"_fx", ["wrong", by, k]); _say("h_wrong", 6.0); _step(12.0); loud(p, 20.0, by); _push()
		"drop": _drop(by, 0 if v[0] != "" else 1); _push()
		"tool":
			match v[1]:
				"medkit": if l.st == Life.HURT: _begin(by, "heal:%d" % by, 3.5)
				"hbatt": v[1] = ""; pub.inv[by] = v; _all(&"_fx", ["batt", by, 0]); _push()
				"halarm": v[1] = ""; pub.inv[by] = v; S.next += 1; var at := p; S.alarm.append([at, 13.0, 1.6, S.next]); _all(&"_ring", [S.next, at, true]); _push()
func locked(id: String) -> bool:
	if id in LOCK: return not LOCK[id] in pub.free
	return id in SHUT and not SHUT[id] in pub.free
func _step(f: float) -> void: S.sad = 0.0; S.fear = minf(100.0, S.fear + f)
func _begin(id: int, key: String, sec: float) -> void: if S.jobs.start(id, key, sec): _all(&"_busy", [id, key, sec])
func _finish(id: int, key: String) -> void:
	_all(&"_busy", [id, "", 0.0]); var do := key.get_slice(":", 0); var k := int(key.get_slice(":", 1)); var v: Array = pub.inv.get(id, ["", ""]); var sc: Dictionary = S.score[id]
	match do:
		"take":
			if not k in pub.items: return
			var it: Array = pub.items[k]; var n: String = it[0]; pub.items.erase(k); _all(&"_fx", ["take", id, 0])
			match n:
				"hkey": pub.keys.append(Lore.KEYS.keys()[it[3]]); _all(&"_news", ["Найден %s" % Lore.KEYS[pub.keys[-1]][0].to_lower(), id]); _step(3.0)
				"hfuse": pub.fuses += 1; _all(&"_news", ["Предохранители: %d из 3" % pub.fuses, id])
				"hnote": pub.docs.append(it[3]); sc.docs += 1; _all(&"_read", [it[3], id]); _step(3.0)
				_:
					var s := 1 if n in TOOLS else 0; if v[s] != "": _drop(id, s); v = pub.inv[id]
					v[s] = n; pub.inv[id] = v; if s == 0: _relic(id, n)
		"raise": var l: Life = S.life[k]; if l.to(Life.HURT): l.safe = 3.0; sc.save += 1
		"heal": var l: Life = S.life[k]; if l.to(Life.OK): v[1] = ""; pub.inv[id] = v; sc.save += int(k != id)
		"valve":
			S.val[k] = 25.0; pub.val[k] = true; _all(&"_fx", ["valve", id, k]); if pub.val[1 - k] and not "crypt" in pub.free: _crypt(id)
		"sym":
			if pub.fl[k]: return
			pub.fl[k] = true; _all(&"_fx", ["lit", id, k]); if stage() == "ritual": pub.sym += 1; _step(5.0); if pub.sym >= 6: pub.stage = "hold"; S.blow = 8.0; _say("h_hold"); mind.siege()
func _crypt(by: int) -> void: pub.free.append("crypt"); pub.open.crypt = true; pub.open.books = "shelf" in pub.solved; S.val = [0.0, 0.0]; pub.val = [true, true]; _all(&"_fx", ["stone", by, manor().leaves.keys().find("books" if "shelf" in pub.solved else "crypt")]); _say("h_crypt"); _step(10.0)
func _relic(id: int, n: String) -> void:
	_all(&"_news", ["Найдено: %s" % (Lore.small(n) if n in Lore.RELICS else "погремушка"), id]); if n in Lore.RELICS: _say("h_relic", 40.0)
func _solve(by: int, n: String) -> void:
	if n == "fuse": if pub.fuses < 3: return
	if n == "radio" and not pub.power: return
	pub.solved.append(n); S.score[by].solve += 1; _step(12.0); loud(pos(by), {"clock": 24.0, "piano": 18.0, "dinner": 10.0}.get(n, 9.0), by); _all(&"_fx", ["solved", by, STN.find(n)])
	match n:
		"fuse": pub.power = true; _say("h_power")
		"radio": pub.docs.append(lore.voice); _all(&"_read", [lore.voice, by])
		"shelf":
			if "crypt" in pub.free: pub.open.books = true
			else: _crypt(by)
		_:
			var q: String = Lore.FROM[n]
			if q in lore.relics:
				var v: Array = pub.inv.get(by, ["", ""]); if v[0] != "": _drop(by, 0); v = pub.inv[by]
				v[0] = q; pub.inv[by] = v; _relic(by, q)
	_push()
func wall(a: Vector3, b: Vector3) -> bool: return not play.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1)).is_empty()
@rpc("any_peer", "call_local", "reliable") func _came() -> void: if multiplayer.is_server(): came[_by()] = true; pub.came = came.keys(); _late(_by()); _push()
func _late(id: int) -> void:   # пришёл посреди ночи: дверь впускает его к остальным
	if not phase in ["intro", "play"] or S.is_empty() or id in S.life or not id in Net.players or not stage() in ["find", "ritual"]: return
	var nm: Array = [Net.players[id].name, Net.players[id].kind]; if nm in S.get("fell", []): return   # его уже поймали: только смотреть
	S.life[id] = Life.new(); S.score[id] = {"docs": 0, "solve": 0, "relic": 0, "save": 0, "hits": 0}; if not id in pub.cast: pub.cast.append(id)
	pub.names[id] = nm; pub.where[id] = [Vector3((pub.cast.size() % 4 - 1.5) * 1.1, 0.1, 7.6), 0.0]
@rpc("any_peer", "call_local", "reliable") func _wish(do: String, k: int) -> void: if multiplayer.is_server(): wish(_by(), do, k)
@rpc("any_peer", "call_local", "reliable") func _stop() -> void: if multiplayer.is_server() and S and S.jobs.stop(_by()): _all(&"_busy", [_by(), "", 0.0])
@rpc("any_peer", "call_local", "unreliable") func _noise(r: float) -> void: if multiplayer.is_server() and phase == "play" and _by() in S.life and not S.life[_by()].gone(): loud(pos(_by()), clampf(r, 0.0, 26.0), _by())
# ---------- у каждого ----------
@rpc("authority", "call_local", "reliable") func _speak(n: String) -> void: if here() and n in Snd.lines: play.speak(n, "talk", 1.0 if Snd.lines[n].kind == "evil" else 0.0)
@rpc("authority", "call_local", "reliable") func _news(t: String, id: int) -> void: if here(): ui.say(t if id == Net.me() else "%s. %s" % [who(id)[0], t]); Snd.play("yes", -12.0)
@rpc("authority", "call_local", "reliable") func _read(i: int, id: int) -> void: if here(): Snd.play("click", -4.0, 0.7); ui.page(i, id == Net.me())
@rpc("authority", "call_local", "reliable") func _glow(i: int) -> void:
	if here() and i in _things: var l := OmniLight3D.new(); l.light_color = Color("7dffb0"); l.light_energy = 3.0; l.omni_range = 4.0; l.position.y = 0.6; _things[i].add_child(l); ui.say("Хохотун подсветил что-то: %s" % manor().room_at(pub.items[i][1]).to_lower(), Color("8dffb0"), 6.0)
@rpc("authority", "call_local", "unreliable_ordered", 2) func _mon(p: Vector3, y: float, s: String, a: String, fade: float, rage: float, stoop: float, id: int) -> void:
	if mob == null or not here(): return
	if p.distance_to(_mp) > 3.0 or not mob.visible: mob.position = p; mob.rotation.y = y
	_mv = p - _mp; _mp = p; _my = y; mst = s; tgt = id; mob.go(a); mob.set_meta("f", fade); mob.set_meta("r", rage); mob.set_meta("s", stoop)
@rpc("authority", "call_local", "reliable") func _trap(k: String) -> void: if here() and phase == "play": omens.arm(k)
@rpc("authority", "call_local", "reliable") func _omen(n: String, p: Vector3, y: float, k: int) -> void: if here() and phase == "play": omens.show(n, p, y, k)
@rpc("authority", "call_local", "reliable") func _ring(k: int, p: Vector3, v: bool) -> void:
	if not here(): return
	if not v:
		if k in _ringing and is_instance_valid(_ringing[k]): _ringing[k].queue_free()
		_ringing.erase(k); return
	var n := Kit.kart("c_halarm"); n.position = p; manor().add_child(n); _ringing[k] = n; Snd.at("click", n, 0.0)
	await get_tree().create_timer(1.6).timeout; if is_instance_valid(n): Snd.at("h_alarm", n, 2.0, 1.0, true).max_distance = 40.0; var t := n.create_tween().set_loops(); t.tween_property(n, "rotation:z", 0.10, 0.03); t.tween_property(n, "rotation:z", -0.10, 0.03)
@rpc("authority", "call_local", "reliable") func _got(ph: String, p: Dictionary) -> void:
	var was := _was; var old := _old; phase = ph; pub = p.duplicate(true) if not multiplayer.is_server() else p; left = p.get("t", 0.0); _was = ph; _old = p.duplicate(true)
	if "seed" in pub and lore.get("sd", -1) != pub.seed: lore = Lore.make(pub.seed, int(pub.get("n", pub.cast.size()))); lore.sd = pub.seed
	if not here(): ui.refresh(); return
	if was != ph or old.get("round", 0) != pub.get("round", 0): _enter(ph)
	_dress(old); ui.refresh()
func arrived() -> void:
	Voice.rule = _hear; folk = {}; for id: int in play.players: folk[id] = play.players[id]
	_stage_set(); _came.rpc_id(1)
	if on(): _was = phase; _enter(phase); _dress({})
	ui.refresh()
func leave() -> void:
	close_riddle(); _plain(); Voice.plain(); Gfx.dread(0.0); if _spec: _spec.queue_free(); _spec = null
	for id: int in folk.keys(): if id < 0 and is_instance_valid(folk[id]): folk[id].queue_free()
	folk = {}; _things.clear(); _ringing.clear(); mob = null; _signs = []; _candles = []; _was = "off"; _old = {}; _music = ""; var m := play.me(); if m: m.cam.cull_mask |= Mirror.GHOST
func _stage_set() -> void:   # знаки у столбов, огни, свет у выхода, сам Наблюдатель
	var m := manor(); mob = Stalker.new(); mob.fade = 0.0; mob.set_meta("f", 0.0); mob.set_meta("r", 0.0); mob.set_meta("s", 0.0); m.add_child(mob); mob.stepped.connect(func() -> void: if mst in ["hunt", "patrol", "search"]: Snd.at("wood%d" % (1 + randi() % 2), mob, 3.0 if mst == "hunt" else -2.0, 0.55).max_distance = 26.0)
	for i in 6:
		var s: Vector3 = m.at("sym%d" % i); var o := (s - C); o.y = 0.0; var top := s + o.normalized() * 0.75 + Vector3(0, 1.075, 0); var g := MeshInstance3D.new(); g.mesh = Lore.sign_mesh(i, 0.17); var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.cull_mode = BaseMaterial3D.CULL_DISABLED; mt.albedo_color = Color("7a2a2a"); g.material_override = mt; g.position = top - o.normalized() * 0.10; g.rotation.y = atan2(-o.x, -o.z) + PI; m.add_child(g)
		var big := MeshInstance3D.new(); big.mesh = Lore.sign_mesh(i, 0.30); big.material_override = mt; var fp := s - o.normalized() * 0.05; big.position = fp + Vector3(0, 0.095, 0); big.rotation.y = g.rotation.y; m.add_child(big); _signs.append(mt)
		var c := Kit.kart("c_hward"); c.position = top + o.normalized() * 0.12; m.add_child(c); var l := OmniLight3D.new(); l.light_color = Color("ffb060"); l.omni_range = 3.6; l.position = c.position + Vector3(0, 0.3, 0); m.add_child(l); _candles.append([c, l])
	_exit = OmniLight3D.new(); _exit.position = Vector3(0, 1.8, 9.2); _exit.light_color = Color("9fd8ff"); _exit.omni_range = 9.0; _exit.light_energy = 0.0; m.add_child(_exit)
func _plain() -> void:
	for id: int in play.players: var p: Player = play.players[id]; _unpose(p); p.sneak = false; p.low_walk = false; p.pace = Vector2(Player.WALK, Player.RUN); p.hop = true; p.lit = false; p.visible = true; p.frozen = false; p.body.visible = true; p.push = Vector3.ZERO
func _unpose(p: Player) -> void: p.pin = Callable(); p.pose = ""; p.rate = 1.0; p.stun = 0.0
func _enter(ph: String) -> void:
	job = {}; jobs = {}; _fast = 0.0; close_riddle(); var m := manor(); var me := play.me(); if me: me.cam.cull_mask &= ~Mirror.GHOST
	match ph:
		"wait": _clear(); _plain(); m.reset(); m.gloom = 0.0; mst = "gone"
		"intro":
			_clear(); _plain(); m.reset(); mst = "gone"; mob.set_meta("f", 0.0); charge = 1.0; m.gloom = 0.0
			_suited = {}; _guests()
			if me: me.cam.current = true; me.frozen = true
			_overture()
		"play":
			if me: me.frozen = false; me.lit = true
		"over": if me: me.frozen = true
	_tune("m_manor" if ph != "over" else {"lost": "m_fall", "secret": "m_dawn", "full": "m_dawn"}.get(pub.result.win, "m_result"))
func _overture() -> void:   # дверь захлопнулась, свет погас
	var go := "h_go%d" % (1 + int(pub.seed) % 2); _speak(go); var r: int = pub.round; await get_tree().create_timer(maxf(5.2, float(Snd.lines[go].len) + 0.2)).timeout
	if not here() or phase != "intro" or pub.get("round", 0) != r: return
	Snd.play("slam", 2.0, 0.7); manor().flash(); await get_tree().create_timer(1.3).timeout
	if not here() or phase != "intro": return
	manor().flicker(1.6); Snd.play("h_appear", -4.0); await get_tree().create_timer(1.5).timeout
	if here(): manor().gloom = 1.0
func _clear() -> void:
	for id: int in folk.keys(): if id < 0 and is_instance_valid(folk[id]): folk[id].queue_free()
	folk = {}; for id: int in play.players: folk[id] = play.players[id]
	for k: int in _things: if is_instance_valid(_things[k]): _things[k].queue_free()
	for k: int in _ringing: if is_instance_valid(_ringing[k]): _ringing[k].queue_free()
	_things.clear(); _ringing.clear(); _spec_off()
var _suited := {}
func _guests() -> void:   # поставить тех, кого ещё не поставили; кто только смотрит, тех не видно
	for id: int in play.players: if not id in folk: folk[id] = play.players[id]
	if not phase in ["intro", "play"] or not "cast" in pub: return
	for id: int in pub.bots:
		if id in folk: continue
		var b := Player.make(id, pub.names[id][1], pub.names[id][0]); b.puppet = true; b.name = "Bot%d" % -id; b.position = pub.where[id][0]; play.add_child(b); b.low = -8.0; b.indoors = false; b.floor_kind = _sole; folk[id] = b
	for id: int in pub.where:
		if not id in folk or _suited.get(id) == folk[id]: continue
		_suited[id] = folk[id]; var p: Player = folk[id]; p.place(pub.where[id][0], pub.where[id][1]); p.pitch = 0.0; p.hop = false; p.lock_first = true; p.sneak = true; p.home = pub.where[id][0]; p.pace = Vector2(WALK, RUN); if not p.trod.is_connected(_trod): p.trod.connect(_trod.bind(id))
		if id == Net.me() and phase == "play" and not st(id) in [Life.DEAD, Life.OUT]: p.visible = true; p.lit = true; p.cam.current = true; _spec_off(); ui.say("Дверь впустила вас. Остальные уже внутри", UI.GOLD, 5.0)
	for id: int in play.players: if not id in pub.where: play.players[id].visible = false; if id == Net.me() and phase == "play" and _spec == null: play.players[id].lit = false; _spec_on()
func _sole(p: Vector3) -> String:
	if manor() == null: return "wood"
	if p.y < -1.0: return "step"
	var r := manor().room_at(p); if r in ["Кухня", "Зимний сад", "Ванная"]: return "step"
	if r in ["Холл", "Галерея"] and absf(p.x) < 1.3: return "soft"
	return "wood"
func _tune(n: String) -> void: if _music != n: _music = n; Snd.music(n, {"m_manor": -15.0, "m_manor2": -15.0, "m_hunt": -8.0, "m_ritual": -8.0}.get(n, -12.0), 1.4 if n != "m_hunt" else 0.35)
func _trod(run: bool, id: int) -> void:   # шаги слышно: бег далеко, крадущегося почти нет
	if multiplayer.is_server() and phase == "play" and not id in pub.hid: loud(pos(id), 9.5 if run else 3.6, id)
func thing(n: String) -> String: return "c_medkit" if n == "medkit" else "c_" + n
func _dress(old: Dictionary) -> void:
	var m := manor(); if not "items" in pub: return
	var now: bool = old.get("round", 0) != pub.round
	for k: int in _things.keys(): if not k in pub.items: _things[k].queue_free(); _things.erase(k)
	for k: int in pub.items:
		if k in _things: continue
		var n := Node3D.new(); n.position = pub.items[k][1]; n.rotation.y = pub.items[k][2]; n.add_child(Kit.kart(thing(pub.items[k][0]))); var hot: bool = not pub.items[k][0] in TOOLS; var s := Gfx.sparks(5 if hot else 3, 2.2, Vector3(0.14, 0.05, 0.14), Vector3.UP, 0.25, 0.04, Color(1.8, 1.3, 0.5) if hot else Color(0.6, 1.0, 1.6)); s.position.y = 0.12; n.add_child(s); m.add_child(n); _things[k] = n
	for k: String in pub.open:
		if m.leaves[k].open == pub.open[k]: continue
		m.swing(k, pub.open[k], now); if pub.open[k] and not now and play.me() and play.me().position.distance_to(m.leaves[k].p) < 2.0: omens.sprung("door")
	for k: String in m.leaves: var b := locked(k); if m.leaves[k].get("bar", null) != b or now: m.leaves[k].bar = b; m.nav.block(m.leaves[k].p, 0.62, b)
	if phase in ["play", "over"]: m.gloom = 0.0 if stage() == "free" else 0.72 if pub.power else 1.0   # со светом в доме чуть спокойнее
	for i in 6:
		var on_: bool = pub.fl[i]; _candles[i][0].visible = stage() in ["ritual", "hold", "run", "free"]; for q in _candles[i][0].mesh.get_surface_count(): if _candles[i][0].mesh.surface_get_name(q).get_slice("|", 1) == "flame": _candles[i][0].set_surface_override_material(q, null if on_ else _dark())
		if on_: _candles[i][0].set_surface_override_material(_flame_at(_candles[i][0]), Kit.kart_mat("flame"))
		_candles[i][1].light_energy = 1.7 if on_ else 0.0; (_signs[i] as StandardMaterial3D).albedo_color = Color(2.6, 1.0, 0.3) if on_ else Color(0.9, 0.12, 0.10) if stage() == "ritual" else Color("5a2024")
	_exit.light_energy = 5.0 if stage() in ["run", "free"] else 0.0
	for i in pub.put.size(): if not i in _laid or now: _lay(i)
	if pub.toy and not 90 in _laid: _lay(90)
	for id: int in crew():
		if not id in folk: continue
		var p: Player = folk[id]; var s := st(id); var ow: int = old.st[id][0] if "st" in old and id in old.st and not now else -1; if phase == "over": p.visible = true
		if s == ow and pub.hid.get(id, -1) == old.get("hid", {}).get(id, -1): continue
		var was_pin := p.pin.is_valid(); p.pin = Callable(); p.pose = ""; p.body.visible = true; p.visible = not s in [Life.DEAD, Life.OUT]
		match s:
			Life.HURT: p.pose = "hurt"
			Life.DOWN: p.pose = "crawl"
		if id in pub.hid:
			var h: Dictionary = m.hides[pub.hid[id]]; var t := Transform3D(Basis(Vector3.UP, h.yaw + PI), h.p + Basis(Vector3.UP, h.yaw) * Vector3(0, 0, 0.44)); p.pin = func() -> Transform3D: return t
			p.visible = false; if p.mine: p.yaw = h.yaw + PI; p.lit = false
		elif was_pin and p.sim and id in old.get("hid", {}): var h: Dictionary = m.hides[old.hid[id]]; p.place(h.p + Basis(Vector3.UP, h.yaw) * Vector3(0, 0.1, 0.95), p.yaw)
		if p.mine:
			ui.felt(s, ow); if s != Life.OK and s != Life.HURT: close_riddle()
			if s in [Life.DEAD, Life.OUT]: p.lit = false; get_tree().create_timer(0.1 if ow < 0 else 2.4).timeout.connect(_spec_on)
var _laid := {}
func _lay(i: int) -> void:   # дар на алтаре
	if i == 0 and _laid.size() > 0 and pub.put.size() == 1: for k: int in _laid: if is_instance_valid(_laid[k]): _laid[k].queue_free()
	if i == 0 and pub.put.size() == 1: _laid.clear()
	var n := Kit.kart("c_hrattle" if i == 90 else "c_" + pub.put[i]); var a := (i * TAU / 6.0) if i != 90 else 0.0; n.position = C + Vector3(0, ManorPlace.ALTAR, 0) + (Vector3(sin(a) * 0.36, 0, cos(a) * 0.24) if i != 90 else Vector3.ZERO); n.rotation.y = a + 0.4; manor().add_child(n); _laid[i] = n; Gfx.ring(n, 0.9, Color("ffb060"), 0.6, 0.05)
static var _dk: StandardMaterial3D
static func _dark() -> StandardMaterial3D:
	if _dk == null: _dk = StandardMaterial3D.new(); _dk.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; _dk.albedo_color = Color(0, 0, 0, 0)
	return _dk
static func _flame_at(o: MeshInstance3D) -> int:
	for q in o.mesh.get_surface_count(): if o.mesh.surface_get_name(q).get_slice("|", 1) == "flame": return q
	return 0
@rpc("authority", "call_local", "reliable") func _busy(id: int, key: String, sec: float) -> void:
	var p: Player = folk[id] if id in folk and is_instance_valid(folk[id]) else null; if p == null or not is_instance_valid(p): return
	var do := key.get_slice(":", 0)
	if key == "":
		jobs.erase(id); if p.pose == "work": p.pose = "hurt" if st(id) == Life.HURT else ""
	else:
		jobs[id] = do; if do != "take": p.pose = "work"
	if id == Net.me(): job = {} if key == "" else {"do": do, "t": 0.0, "need": sec, "k": int(key.get_slice(":", 1))}
	if do == "valve": Snd.at("s_chain", p, 0.0, 0.8)
@rpc("authority", "call_local", "reliable") func _fx(n: String, id: int, k: int) -> void:
	if not here(): return
	var p: Player = folk[id] if id in folk and is_instance_valid(folk[id]) else null; var m := manor(); var L: Array = m.leaves.keys()
	match n:
		"puff": Snd.at("whoosh", _candles[k][0], -4.0, 1.5); var g := Gfx.bits(12, 1.2, Vector3(0.02, 0.02, 0.02), Vector3.UP, 0.5, Vector2(0.14, 0.14), Color(0.5, 0.5, 0.6, 0.5), "dot", Vector3(0, 0.3, 0), 20.0); g.position.y = 0.25; _candles[k][0].add_child(g); Gfx.burst(g); return
	if p == null or not is_instance_valid(p): return
	match n:
		"creak": Snd.at("creak", p, -4.0, 1.6)
		"take": Snd.at("grab", p, -6.0, 1.3)
		"rattle": m.rattle(L[k]); if id == Net.me(): ui.say(why(L[k]), Color("ffb0a0"))
		"key": Snd.at("s_wrench", p, -4.0, 1.7); if id == Net.me(): ui.say("Замок поддался")
		"stone": Snd.at("h_stone", m.leaves[L[k]].node, 5.0).max_distance = 60.0; ui.say("Открылся тайный ход" if L[k] in ["books", "pic", "secret"] else "Решётка склепа открыта")
		"valve": Snd.at("s_chain", p, 2.0, 0.6); ui.say("Вентиль открыт. Второй нужно открыть, пока держится этот" if not "crypt" in pub.free else "Оба вентиля открыты")
		"solved": Snd.play("yes", -4.0); if STN[k] == "clock": Snd.at("h_chime", p, 4.0).max_distance = 60.0
		"put": Snd.at("h_light", p, 0.0); _tune("m_manor2")
		"toy": Snd.at("h_giggle", p, 0.0, 0.9); ui.say("Погремушка тихо звякнула. Дом прислушался", Color("9ad0ff"), 5.0)
		"lit": Snd.at("h_light", _candles[k][0], -4.0, 0.9 + 0.08 * pub.get("sym", 0)); Gfx.ring(_candles[k][0], 1.6, Color("ffb050"), 0.6, 0.0)
		"wrong": Snd.play("h_scream", -6.0, 0.7); m.flicker(1.2); m.flash()
		"batt": Snd.at("click", p, 0.0, 0.8); if id == Net.me(): charge = 1.0; ui.say("Фонарик заряжен")
		"ward": Snd.at("h_light", p, 4.0, 1.3); Gfx.ring(p, 4.0, Color("ffd080"), 0.8, 0.3); Gfx.flash(p, Color("ffc060"), 9.0, 12.0, 0.9); if id == Net.me(): ui.say("Оберег сгорел, но спас вас", UI.GOLD, 4.0)
		"hit":
			Snd.at("scream", p, 0.0, 1.5); Snd.at("rip", p, -2.0); var g := Gfx.bits(34, 1.0, Vector3(0.15, 0.2, 0.15), Vector3.UP, 3.6, Vector2(0.11, 0.11), Color(1.0, 0.96, 0.88), "dot", Vector3(0, -5, 0), 80.0); g.position.y = 0.7; p.add_child(g); Gfx.burst(g)
			if id == Net.me(): _fast = 3.0; ui.flash(); ui.boo(); close_riddle(); job = {}
			if p.puppet and p.sim: brain.scare(id)
		"dead": Snd.play("s_bell", -4.0, 0.8); _fade_out(p)
func _fade_out(p: Player) -> void:   # выбывший становится огоньком
	var n := Node3D.new(); n.position = p.position + Vector3(0, 0.6, 0); manor().add_child(n); var g := Gfx.sparks(30, 1.6, Vector3(0.2, 0.4, 0.2), Vector3.UP, 0.9, 0.06, Color(0.7, 1.3, 2.4)); n.add_child(g); Gfx.flash(n, Color("90c0ff"), 4.0, 6.0, 1.4, 0.0); await get_tree().create_timer(1.6).timeout; if is_instance_valid(n): g.emitting = false; await get_tree().create_timer(2.0).timeout; if is_instance_valid(n): n.queue_free()
func why(k: String) -> String: return "Заперто: нужен ключ " + Lore.KEYS[LOCK[k]][1] if k in LOCK else "Не поддаётся"
func _hear(id: int, p: Node, mn: int) -> bool:
	var im := phase == "play" and mine() in [Life.DEAD, Life.OUT]; var he := phase == "play" and st(id) in [Life.DEAD, Life.OUT]; if he and not im: return false
	if not p is AudioStreamPlayer3D: return true
	var table := phase != "play" or (im and he); p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED if table else AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE; p.panning_strength = 0.35 if table else 1.0; var w := not table and play.me() != null and wall(play.me().position + Vector3(0, 0.95, 0), pos(id) + Vector3(0, 0.8, 0)); p.max_distance = 0.0 if table else Voice.FAR[clampi(mn, 0, 2)] * (0.65 if w else 1.0); p.bus = "Wall" if w else "Voice"; p.volume_db = 5.0; return true
func _spec_on() -> void:
	if not here() or phase != "play" or not mine() in [Life.DEAD, Life.OUT]: return
	if _spec == null: _spec = Camera3D.new(); _spec.fov = 70.0; _spec.cull_mask &= ~Mirror.GHOST; play.add_child(_spec)
	_spec.current = true; _spec_next()
func _spec_off() -> void: if _spec: _spec.queue_free(); _spec = null; if play.me(): play.me().cam.current = true
func _spec_next() -> void:
	var l: Array = crew().filter(func(i: int) -> bool: return not st(i) in [Life.DEAD, Life.OUT] and i in folk); if l: _spec_id = l[(l.find(_spec_id) + 1) % l.size()]
func watching() -> bool: return _spec != null and phase == "play"
func _look() -> void:   # что рядом
	_use = {}; var me := play.me(); if me == null: return
	if phase == "wait": if Net.is_host() and not ui.panel and Slasher.flat(me.position, Vector3(0, 0, 5)) < 5.0: _use = {"do": "panel", "k": 0, "text": "настроить матч"}
	if phase != "play" or job or riddle or not able(Net.me()): return
	if Net.me() in pub.hid: _use = {"do": "unhide", "k": 0, "text": "вылезти"}; return
	var m := manor(); var p := me.position; _ub = 9.0; var f := Basis(Vector3.UP, me.yaw) * Vector3.FORWARD; var take := func(at: Vector3, r: float, do: String, k: int, t: String, w := 1.0) -> void:
		if absf(at.y - p.y) > 1.9: return
		var g := at - p; g.y = 0.0; var l := g.length(); if l > r: return
		if do in ["take", "hide", "solve", "riddle"] and m.room_at(p) != m.room_at(at + Vector3(0, 0.1, 0)) and wall(p + Vector3(0, 1.0, 0), at + Vector3(0, 0.6, 0)): return   # не сквозь стену: иначе шкаф утаскивал в запертую комнату
		var s := l / r * w + (0.35 if l > 0.5 and f.dot(g / l) < 0.2 else 0.0); if s < _ub: _ub = s; _use = {"do": do, "k": k, "text": t}
	var v: Array = pub.inv.get(Net.me(), ["", ""])
	for id: int in crew():
		if id == Net.me() or not id in folk or id in pub.hid: continue
		if st(id) == Life.DOWN: take.call(pos(id), 2.0, "raise", id, "поставить на ноги: " + who(id)[0], 0.4)
		elif st(id) == Life.HURT and v[1] == "medkit": take.call(pos(id), 1.7, "heal", id, "перевязать: " + who(id)[0], 0.7)
	for i: int in pub.items: take.call(pub.items[i][1], 1.75, "take", i, "взять: " + label(pub.items[i][0], pub.items[i][3]), 0.6)
	var L: Array = m.leaves.keys()
	for i in L.size():
		var k: String = L[i]; if not locked(k): take.call(m.leaves[k].p, 1.6, "door", i, "закрыть дверь" if pub.open[k] else "открыть дверь", 1.1)
		elif k in LOCK: take.call(m.leaves[k].p, 1.6, "key" if LOCK[k] in pub.keys else "door", i, "отпереть" if LOCK[k] in pub.keys else "заперто")
		elif k in ["pic", "secret"]: take.call(m.leaves[k].p, 1.4, "pull", i, "потянуть раму" if k == "pic" else "сдвинуть шкаф")
	for i in STN.size():
		var s := STN[i]; if s in pub.solved or (s in Lore.FROM and not Lore.FROM[s] in lore.relics): continue
		var t: String = {"clock": "перевести часы", "piano": "сыграть на рояле", "shelf": "расставить книги", "dinner": "рассадить гостей", "fuse": "починить щиток" if pub.fuses >= 3 else "щиток: предохранителей %d из 3" % pub.fuses, "dolls": "заглянуть в кукольный дом", "radio": "настроить приёмник" if pub.power else "приёмник молчит: нет света", "safe": "открыть сейф"}[s]; take.call(m.at(s), 1.7, "riddle", i, t, 0.8)
	for i in 2: if not pub.val[i] and not "crypt" in pub.free: take.call(m.at(["valA", "valB"][i]), 1.6, "valve", i, "крутить вентиль")
	if v[0] == "hrattle" and stage() in ["find", "ritual"]: take.call(m.at("altar"), 2.0, "put", 0, "положить погремушку на алтарь", 0.4)
	elif v[0] in lore.relics: take.call(m.at("altar"), 2.0, "put", 0, "положить на алтарь: " + label(v[0]), 0.4)
	if stage() in ["ritual", "hold"]: for i in 6: if not pub.fl[i]: take.call(m.at("sym%d" % i), 1.5, "sym", i, "зажечь знак: " + Lore.GLYPH[i].to_lower(), 0.7)
	for i in m.hides.size(): if not i in pub.hid.values(): take.call(m.hides[i].p, 1.5, "hide", i, "спрятаться", 1.2)
func label(n: String, a := -1) -> String:
	match n:
		"hkey": return Lore.KEYS[Lore.KEYS.keys()[a]][0].to_lower()
		"hnote": return "записка"
		"hfuse": return "предохранитель"
		"hrattle": return "погремушка"
	return (TOOLS[n].to_lower() if n in TOOLS else Lore.small(n))
func hint() -> String:
	if riddle or ui.busy(): return ""
	if phase == "play" and watching(): return "%s  смотреть за другим" % Settings.key("hit")
	return Settings.key("use") + "  " + _use.text if _use else ""
const HOLD := ["raise", "heal", "valve", "sym"]
func _input(e: InputEvent) -> void:
	if not here() or play.me() == null or play.me().bot or e.is_echo() or play.stopped(): return
	var esc: bool = e is InputEventKey and e.physical_keycode == KEY_ESCAPE and e.is_pressed(); var done := true
	if e.is_action_released("use"):
		if job and job.do in HOLD: _stop.rpc_id(1)
		done = false
	elif not e.is_pressed(): return
	elif riddle:
		if esc or e.is_action("use"): close_riddle()
		else: done = false
		if done: get_viewport().set_input_as_handled()
		return
	elif ui.book and (esc or e.is_action("map") or e.is_action("use")): ui.shut()
	elif esc and ui.panel and phase == "wait": ui.panel = false; ui.refresh()
	elif e.is_action("use") and _use and not ui.busy(): act()
	elif watching() and e.is_action("hit"): _spec_next()
	elif phase == "play" and able(Net.me()) and e.is_action("hit") and not ui.busy(): _wish.rpc_id(1, "tool", 0)
	elif phase == "play" and able(Net.me()) and e.is_action("drop"): _wish.rpc_id(1, "drop", 0)
	elif e.is_action("map") and phase == "play": ui.open_book()
	else: done = false
	if done and not (ui.busy() and not ui.book): get_viewport().set_input_as_handled()
func act() -> void:
	match _use.do:
		"panel": ui.panel = true; ui.refresh()
		"riddle":
			var s := STN[_use.k]
			if s == "fuse" and pub.fuses < 3: ui.say("Не хватает предохранителей: %d из 3" % pub.fuses, Color("ffb0a0")); Snd.play("no", -10.0); return
			if s == "radio" and not pub.power: ui.say("Сначала нужен свет. Щиток на кухне", Color("ffb0a0")); Snd.play("no", -10.0); return
			open_riddle(s)
		_: _wish.rpc_id(1, _use.do, _use.k)
func open_riddle(s: String) -> void:
	close_riddle(); var k := STN.find(s); riddle = TaskUI.make("wires") if s == "fuse" else Riddle.ask(s, lore); ui.add_child(riddle); riddle.closed.connect(close_riddle); riddle.finished.connect(func() -> void: close_riddle(); _wish.rpc_id(1, "solve", k)); if riddle is Riddle: (riddle as Riddle).loud.connect(func(r: float) -> void: _noise.rpc_id(1, r))
func close_riddle() -> void:
	if riddle and is_instance_valid(riddle): riddle.queue_free(); omens.sprung("page")
	riddle = null
func _process(d: float) -> void:
	if not on(): return
	for id: int in folk.keys(): if not is_instance_valid(folk[id]): folk.erase(id)
	left = maxf(0.0, left - d) if phase in ["intro", "play"] else left; if phase == "play" and secs_left(): Snd.count("manor", left)
	if not here() or play.me() == null or play.me().cam == null: return
	_guests(); var m := play.me(); _fast = maxf(0.0, _fast - d); if job: job.t += d
	if riddle and (STN.any(func(s: String) -> bool: return riddle is Riddle and riddle.kind == s and s in pub.solved) or (riddle.kind == "wires" and pub.power)): close_riddle()
	m.frozen = phase in ["intro", "over"] or ui.busy() or riddle != null or (job.size() > 0 and job.do != "take"); _look(); var s := mine()
	m.rate = 1.0 if phase != "play" else (0.88 if s == Life.HURT else 0.30 if s == Life.DOWN else 1.0) * (1.25 if _fast > 0.0 else 1.0); if s == Life.DOWN: m.lit = false; m.low_walk = false; m.sneak = false
	else: m.sneak = phase == "play"
	if phase == "play" and m.lit: charge = maxf(0.0, charge - d / D().batt)
	if m.torch and m.torch._l:
		var u := 1.0 if charge > 0.12 else 0.35 + 0.65 * charge / 0.12 * (0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.021)) if charge > 0.0 else 0.13; if mst == "hunt" and mob.position.distance_to(m.position) < 9.0: u *= 0.55 + 0.45 * absf(sin(Time.get_ticks_msec() * 0.017) * sin(Time.get_ticks_msec() * 0.0053))
		_torch(m, d, u)
	if phase == "play" and m.bot: brain.play_me(d)
	if Voice.on and Voice.level > 0.08 and phase == "play": _yell -= d; if _yell <= 0.0: _yell = 1.0; _noise.rpc_id(1, [2.0, 8.0, 22.0][clampi(Voice.manner, 0, 2)])
	_body(d); _feel(m, d)
	if _spec and _spec_id in folk and is_instance_valid(folk[_spec_id]):
		var o: Player = folk[_spec_id]; var at := o.global_position + Vector3(0, 1.1, 0); var w := at + Basis(Vector3.UP, m.yaw) * Basis(Vector3.RIGHT, clampf(m.pitch, -1.0, 0.1)) * Vector3(0, 0.3, 2.8); var q := play.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at, w, 1)); if q: w = q.position.lerp(at, 0.12)
		_spec.global_position = _spec.global_position.lerp(w, 1.0 - exp(-10.0 * d)); if _spec.global_position.distance_to(at) > 0.1: _spec.look_at(at)
		if st(_spec_id) in [Life.DEAD, Life.OUT]: _spec_next()
	elif _spec and phase == "play" and Engine.get_process_frames() % 30 == 0: _spec_next()
	for id: int in folk: var p: Player = folk[id]; if is_instance_valid(p) and not p.mine: p.tag(p.visible and (phase != "play" or p.position.distance_to(m.position) < 8.0))
	var free_ := ui.busy() or riddle != null or play.stopped(); if not m.bot and DisplayServer.window_is_focused(): var want := Input.MOUSE_MODE_VISIBLE if free_ else Input.MOUSE_MODE_CAPTURED; if Input.mouse_mode != want: Input.mouse_mode = want
var _near := 1.0
func _torch(m: Player, d: float, u: float) -> void:   # вблизи луч мягче, чтобы не слепил
	var a := m.cam.global_position; var q := PhysicsRayQueryParameters3D.create(a, a - m.cam.global_basis.z * 5.0, 3, [m.get_rid()]); var h := play.get_world_3d().direct_space_state.intersect_ray(q); var l := a.distance_to(h.position) if h else 5.0
	for id: int in folk:
		if folk[id] == m or not folk[id].visible: continue
		var g: Vector3 = folk[id].position + Vector3(0, 0.75, 0) - a; if g.length() < l + 0.4 and g.normalized().dot(-m.cam.global_basis.z) > 0.82: l = maxf(0.3, g.length() * 0.6 - 0.2)
	_near = lerpf(_near, clampf(l / 4.5, 0.09, 1.0), 1.0 - exp(-9.0 * d)); m.torch._l.light_energy = 0.0 if omens.dead_torch > 0.0 else 30.0 * u * _near
func _physics_process(d: float) -> void: if on() and multiplayer.is_server(): _serve(d)
func _body(d: float) -> void:   # тело Наблюдателя плавно идёт за тем, что решил хозяин
	if mob == null: return
	var was := mob.position; mob.position = mob.position.lerp(_mp, 1.0 - exp(-13.0 * d)); mob.rotation.y = lerp_angle(mob.rotation.y, _my, 1.0 - exp(-11.0 * d)); var v := (mob.position - was) / maxf(d, 0.001); mob.speed = lerpf(mob.speed, Vector2(v.x, v.z).length(), 1.0 - exp(-8.0 * d)); mob.fade = move_toward(mob.fade, mob.get_meta("f"), d * 1.6); mob.rage = move_toward(mob.rage, mob.get_meta("r"), d * 1.5); mob.stoop = move_toward(mob.stoop, mob.get_meta("s"), d * 3.5)
	if tgt in folk and is_instance_valid(folk[tgt]): var g: Vector3 = folk[tgt].position - mob.position; mob.look = mob.look.lerp(Vector2(clampf(wrapf(atan2(-g.x, -g.z) - mob.rotation.y, -PI, PI), -1.2, 1.2), clampf(atan2(g.y - 1.2, Vector2(g.x, g.z).length()), -0.8, 0.3)), 1.0 - exp(-6.0 * d))
	else: mob.look = mob.look.lerp(Vector2.ZERO, d)
func _feel(m: Player, d: float) -> void:   # сердце, музыка, края экрана
	var hunt := mst in ["hunt", "grab"] and mob != null and mob.fade > 0.2; var l := mob.position.distance_to(m.position) if mob and mob.fade > 0.2 else 99.0; var k := 0.0
	if phase == "play" and not s_gone(): k = clampf(1.0 - l / (16.0 if hunt else 9.0), 0.0, 1.0) * (1.0 if hunt else 0.6); k = maxf(k, 0.12 if mine() == Life.HURT else 0.45 if mine() == Life.DOWN else 0.0)
	_fear = lerpf(_fear, k, 1.0 - exp(-2.5 * d)); Gfx.dread(_fear * 0.85); _beat -= d
	if _fear > 0.12 and _beat <= 0.0: _beat = lerpf(1.25, 0.46, _fear); Snd.play("s_heart", lerpf(-20.0, -5.0, _fear), 1.0 + 0.15 * _fear)
	if phase == "play": _tune("m_hunt" if hunt and (l < 20.0 or tgt == Net.me()) else "m_ritual" if stage() in ["ritual", "hold"] and m.position.y < -1.5 else "m_hunt" if stage() == "run" else "m_dawn" if stage() == "free" else "m_manor" if stage() == "find" and pub.get("docs", []).size() * 2 < lore.docs.size() else "m_manor2")
	if mob and l < 7.0 and mst in ["watch", "patrol", "search"]:
		_sh -= d; if _sh <= 0.0: _sh = 3.2; Snd.at("h_breath", mob, -6.0).max_distance = 9.0
func s_gone() -> bool: return mine() in [Life.DEAD, Life.OUT]
