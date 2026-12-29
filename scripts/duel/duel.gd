class_name Duel extends Node
# режим «Дуэль чемпионов»: правила. Попадания считает хозяин комнаты по тем же позам, что все видят; свои движения игрок видит сразу. Экран duel_ui.gd, боты duel_brain.gd
const OPTS := [["map", "Карта", [0, 1, 2]], ["mode", "Режим", [0, 1, 2, 3, 4, 5]], ["goal", "Победа при счёте", [2, 3, 5, 7]], ["fill", "Добить ботами до", [0, 2, 3, 4, 6, 8, 10, 12]]]
const MODES := ["Дуэль", "Каждый за себя", "Стенка на стенку", "Гонка вооружений", "Царь горы", "Последний на ногах"]
const BACK := [1, 3, 4]      # режимы, где павший возвращается
const LADDER := ["rifle", "shotgun", "bow", "staff", "pistol", "hammer", "great", "spear", "axes", "shield", "sword"]   # гонка вооружений: от простого к трудному
const HILL_R := 3.6
const SHIRT := [Color("e8432c"), Color("2f86ee")]
const NAMES := ["Пряник", "Кнопка", "Валенок", "Батон", "Шпрот", "Пельмень", "Укроп", "Плюшка", "Кефир", "Сырник", "Бублик", "Огурец"]
const RING_AT := 60.0        # когда загорается кольцо
var play: PlayHall
var ui: DuelUI
var brain: DuelBrain
var phase := "off"           # off wait pick fight end over
var pub := {}
var opt := {"map": 0, "mode": 0, "goal": 3, "fill": 0}
var left := 0.0
var tm := 0.0                # сколько идёт бой
var folk := {}
var rigs := {}               # id -> FightRig
var vit := {}                # id -> [здоровье, силы]
var kit: Array = ["sword", 1, "lunge"]   # мой набор
var kits := {}               # у хозяина: чей какой
var came := {}
var S := {}
var tgt := 0                 # на ком держу взгляд
var ammo := 6
var cool := 0.0
var _was := "off"
var _old := {}
var _worn := {}
var _buf: Array = []         # нажатое чуть раньше срока
var _dn := -1.0              # сколько держу удар
var _heavy := false
var _kn := {}                # кого толкнуло: [вектор, время]
var _shake := 0.0
var _st_t := 0.0
var _am_t := 0.0             # только что стрелял или зарядил: хозяин ещё не знает
var _bul := {}
var _tomc := 0.0
var _vt := 0.0
var _music := ""
var log_ := {}               # для проверок: чем кончались удары
func _ready() -> void: name = "Duel"; ui = DuelUI.new(); ui.d = self; play.hud.add_child(ui); brain = DuelBrain.new(); brain.d = self; add_child(brain)
func on() -> bool: return phase != "off"
func here() -> bool: return on() and play.place != null and play.place.id == "arena"
func arena() -> ArenaPlace: return play.place as ArenaPlace
func who(id: int) -> Array: return pub.get("names", {}).get(id, [Net.players[id].name, Net.players[id].kind] if id in Net.players else ["Кто-то", "rat"])
func fit(id: int) -> bool: return id in pub.get("fit", [])   # на песке ли он в этом бою
func dead(id: int) -> bool: return id in pub.get("dead", [])
func live(id: int) -> bool: return fit(id) and not dead(id)
func body(id: int) -> Player: return folk[id] if id in folk and is_instance_valid(folk[id]) else null
func rig(id: int) -> FightRig: return rigs.get(id)
func team(id: int) -> int: return pub.get("team", {}).get(id, -1)
func foes(a: int, b: int) -> bool: return a != b and (int(pub.get("opt", opt).mode) != 2 or team(a) != team(b))
func lost(id: int) -> Array: return pub.get("lost", {}).get(id, [])
func wpn(id: int) -> String: return pub.kit.get(id, ["sword"])[0]
func has_blade(id: int) -> bool: var l := lost(id); return not ("r" in l and ("l" in l or wpn(id) == "pistol")) and wpn(id) != "bow"   # есть чем рубить
func has_gun(id: int) -> bool: var l := lost(id); return wpn(id) in Moves.GUN and not ("l" in l and (wpn(id) == "pistol" or "r" in l)) and not (wpn(id) == "bow" and l.any(func(z: String) -> bool: return z in ["r", "l"]))
func legs(id: int) -> int: var l := lost(id); return 2 - int("p" in l) - int("q" in l)
func able(id: int, m: String) -> bool:   # осталось ли, чем это делать
	match m:
		"shot", "reload": return has_gun(id)
		"kick": return legs(id) > 0 or not has_blade(id)
		"roll": return legs(id) > 0
		"l", "l1", "l2", "l3", "h", "lunge", "whirl", "toss": return has_blade(id)
	return true
static func need(m: String) -> float: return 10.0 if m in ["roll", "step", "h"] else 0.0   # обычный удар, пинок и перезарядка доступны и без сил
func watching() -> bool: return phase in ["pick", "fight", "end"] and (not fit(Net.me()) or (dead(Net.me()) and phase != "pick"))
func goal() -> int: return points(int(pub.opt.mode), int(pub.opt.goal))
static func points(m: int, g: int) -> int: return g * 2 if m == 1 else mini(g * 2, LADDER.size()) if m == 3 else g * 10 if m == 4 else g
func back() -> bool: return int(pub.get("opt", opt).mode) in BACK
func map() -> int: return int(pub.get("opt", opt).get("map", 0))
func _by() -> int: var s := multiplayer.get_remote_sender_id(); return s if s else 1
func _all(m: StringName, a := []) -> void:
	for id: int in Net.here.keys(): if id in Net.players: callv("rpc_id", [id, m] + a)
static func flat(a: Vector3, b: Vector3) -> float: return Vector2(a.x - b.x, a.z - b.z).length()
func ring_at(t: float) -> float: return 99.0 if t < RING_AT else lerpf(ArenaMaps.RIM[map()], 4.6, clampf((t - RING_AT) / 22.0, 0.0, 1.0)) * clampf(1.0 - (t - 100.0) / 16.0, 0.0, 1.0)
static func can(w: String, cur: String, t: float, m: String, slack := 0.0) -> bool:   # можно ли начать приём m, пока идёт cur
	if cur == "": return true
	var q := Moves.get_move(w, cur)
	match cur:
		"hurt": return t > (0.16 if m in ["roll", "step"] else 0.24) - slack
		"stag", "guardbreak", "down", "die", "win", "shout": return t > q.d - 0.05 - slack
		"roll": return t > (0.40 if m != "roll" else 0.50) - slack
		"step": return t > 0.22 - slack
		"shot": return m != "shot" or t > (Moves.GUN[w].gap if w in Moves.GUN else 0.42) - slack
		"reload": return m != "reload"
		"parry", "deflect": return true
	if m == "h" and cur.begins_with("l") and cur != "lunge" and t < q.a[0] + slack: return true
	if m in ["roll", "step"]: return t < q.a[0] * 0.75 + slack or t > q.a[1] - slack
	return t >= q.chain - slack
# ---------- хозяин: ход матча ----------
func _push(t := -1.0) -> void:
	if t >= 0.0: left = t
	pub.t = left; pub.tm = tm; _all(&"_got", [phase, pub])
func opening() -> void:
	phase = "wait"; S = {"f": {}, "hits": Hits.new(), "lag": {}, "pt": 0.0, "bul": {}, "bn": 0, "pend": [], "vt": 0.0}; pub = {"opt": opt, "came": came.keys(), "kit": _kits(came.keys()), "round": pub.get("round", 0)}; for id: int in came: S.f[id] = _fresh(id)
	_push(0.0)
func close() -> void: phase = "off"; came = {}; pub = {}; S = {}; _push(0.0)
func set_opt(k: String, v: int) -> void: if multiplayer.is_server() and phase == "wait": opt[k] = v; pub.opt = opt; _push()
func ready_all() -> bool: return Net.players.keys().all(func(i: int) -> bool: return i in pub.get("came", []))
func enough() -> bool: return ready_all() and maxi(Net.players.size(), int(opt.fill)) > 1
func _kits(l: Array) -> Dictionary:
	var o := {}
	for id: int in l: o[id] = kits.get(id, ["sword", 1, "lunge"])
	return o
func _fresh(id: int) -> Dictionary: return {"wear": {}, "hot": 0.0, "id": id, "hp": 100.0, "st": 100.0, "rest": 0.0, "m": "", "t": 0.0, "hit": [], "g": false, "gt": -9.0, "pg": -9.0, "dir": Vector3.ZERO, "ammo": Moves.GUN.get(pub.get("kit", {}).get(id, ["sword"])[0], {"mag": 6}).mag, "cool": 0.0, "rip": 0, "ript": 0.0, "ch": false, "cht": 0.0, "stop": 0.0, "pn": 0, "pt": 0.0, "burn": 0.0, "back": 0.0, "n": 0, "safe": 0.0, "shot": 0.0}
func start() -> void:
	if not multiplayer.is_server() or not phase in ["wait", "over"] or not here(): return
	var ids: Array = Net.players.keys().filter(func(i: int) -> bool: return i in came); var names := {}; var kinds := Animal.KINDS.duplicate()
	for id: int in ids: names[id] = [Net.players[id].name, Net.players[id].kind]; kinds.erase(Net.players[id].kind)
	var n := maxi(0, int(opt.fill) - ids.size())
	if ids.size() + n < 2: (opening() if phase == "over" else null); return
	var bots_from := randi() % Moves.SETS.size(); kinds.shuffle(); var bn := NAMES.duplicate(); bn.shuffle(); var bots: Array = []
	for i in n: var id := -1 - i; names[id] = [bn[i % 12], kinds[i % kinds.size()]]; bots.append(id); kits[id] = [Moves.SETS[(i + bots_from) % Moves.SETS.size()], randi() % 3, Moves.TRICKS[randi() % 3]]
	var cast: Array = ids + bots; cast.shuffle(); S = {"f": {}, "hits": Hits.new(), "lag": S.get("lag", {}), "pt": 0.0, "bul": {}, "bn": 0, "pend": [], "vt": 0.0, "q": cast.duplicate(), "stat": {}}
	for id: int in cast: S.stat[id] = {"kill": 0, "parry": 0, "dmg": 0}
	var tms := {}
	if int(opt.mode) == 2:   # поровну живых и ботов в каждой команде
		var a := ids.duplicate(); a.shuffle(); var o: Array = a + bots; for i in o.size(): tms[o[i]] = i % 2
	pub = {"opt": opt.duplicate(), "came": came.keys(), "cast": cast, "bots": bots, "names": names, "score": {}, "ts": [0, 0], "team": tms, "round": int(pub.get("round", 0)) + 1, "bout": 0, "champ": 0, "fit": [], "dead": [], "where": {}, "kit": {}, "res": {}}
	for id: int in cast: pub.score[id] = 0
	brain.fresh(); _bout()
func _bout() -> void:   # расставить бойцов
	var mode := int(pub.opt.mode); pub.bout += 1; pub.dead = []; pub.lost = {}; pub.res = {}; pub.where = {}; S.f = {}; S.pend = []; S.bul = {}
	if mode == 0:
		var a: int = pub.champ if pub.champ in pub.cast else S.q.pop_front(); S.q.erase(a); var b: int = S.q.pop_front(); pub.fit = [a, b]; pub.next = S.q.duplicate()
		var P := ArenaMaps.pair(map()); pub.where[a] = [P[0], -PI / 2]; pub.where[b] = [P[1], PI / 2]
	elif mode != 2:
		pub.fit = pub.cast.duplicate(); if map() == 0:
			for i in pub.fit.size(): var a: float = i * TAU / pub.fit.size() + 0.2; pub.where[pub.fit[i]] = [Vector3(sin(a) * 11.6, 0.05, cos(a) * 11.6), a]
		else:
			var P := ArenaMaps.spots(map()); for i in pub.fit.size(): pub.where[pub.fit[i]] = [P[i % P.size()], ArenaMaps.face(P[i % P.size()])]
	else:
		pub.fit = pub.cast.duplicate(); var c := [0, 0]; for id: int in pub.fit: c[pub.team[id]] += 1
		var k := [0, 0]
		for id: int in pub.fit: var q: int = pub.team[id]; var w := ArenaMaps.side(map(), q, k[q] - (c[q] - 1) / 2.0); pub.where[id] = [w, [-PI / 2, PI / 2][q] if map() != 1 else [PI, 0.0][q]]; k[q] += 1
	pub.kit = _kits(pub.cast); if mode == 3: for id: int in pub.cast: pub.kit[id] = _step(id)
	for id: int in pub.fit: S.f[id] = _fresh(id)
	phase = "pick"; tm = 0.0; _push(9.0 if pub.bout == 1 else 6.0)
func _step(id: int) -> Array: var k: Array = kits.get(id, ["sword", 1, "lunge"]).duplicate(); k[0] = LADDER[clampi(int(pub.score.get(id, 0)) + LADDER.size() - goal(), 0, LADDER.size() - 1)]; return k   # чем драться при таком счёте; последним всегда меч
func gone(id: int) -> void:   # игрок вышел
	came.erase(id); if "came" in pub: pub.came = came.keys()
	if not on() or S.is_empty(): return
	if phase == "wait": S.f.erase(id)
	if phase in ["pick", "fight", "end"]:
		if live(id): _kill(id, 0)
		pub.cast.erase(id); S.q.erase(id); pub.fit.erase(id); S.f.erase(id); if pub.cast.size() < 2: opening(); return
		if phase == "pick" and pub.fit.size() < 2 or phase == "pick" and int(pub.opt.mode) == 2: _next()
	_push()
func _next() -> void:
	if pub.champ and not pub.champ in pub.cast: pub.champ = 0
	for id: int in pub.fit: if id != pub.champ and not id in S.q and id in pub.cast: S.q.append(id)
	if int(pub.opt.mode) == 2:
		for q in 2: if not pub.cast.any(func(i: int) -> bool: return pub.team[i] == q): _over(); return
	_bout()
func _kill(id: int, by: int) -> void:
	if dead(id): return
	pub.dead.append(id); var f: Dictionary = S.f[id]; f.hp = 0.0; f.m = "die"; f.t = 0.0; f.g = false; f.back = 4.0; if by in S.stat: S.stat[by].kill += 1
	_all(&"_act", [id, "die", Vector3.ZERO, true]); _all(&"_fell", [id, by])
	match int(pub.opt.mode):
		0: var o: Array = pub.fit.filter(func(i: int) -> bool: return i != id); if o: pub.champ = o[0]; pub.score[o[0]] += 1; S.q.append(id); _end(o[0], pub.score[o[0]] >= goal())
		1:
			if by in pub.score: pub.score[by] += 1; if pub.score[by] >= goal(): _end(by, true); return
			_push()
		3:
			if by in pub.score and by != id:
				pub.score[by] += 1; if pub.score[by] >= goal(): _end(by, true); return
				if not dead(by): var f2: Dictionary = S.f[by]; pub.kit[by] = _step(by); pub.lost.erase(by); f2.wear = {}; f2.hp = minf(100.0, f2.hp + 35.0); f2.ammo = Moves.GUN.get(pub.kit[by][0], {"mag": 6}).mag; f2.m = ""; f2.t = 0.0; f2.ch = false; _all(&"_arm", [by])
			_push()
		4: _push()
		5:
			var up: Array = pub.fit.filter(func(i: int) -> bool: return not dead(i))
			if up.size() < 2: var w: int = up[0] if up else id; pub.score[w] += 1; _end(w, pub.score[w] >= goal())
			else: _push()
		2:
			var alive: Array = pub.fit.filter(func(i: int) -> bool: return not dead(i) and pub.team[i] == pub.team[id])
			if alive.is_empty(): var w: int = 1 - pub.team[id]; pub.ts[w] += 1; _end(w, pub.ts[w] >= goal())
			else: _push()
func _end(win: int, last: bool) -> void:
	if phase != "fight" and phase != "pick": return
	phase = "end"; pub.res = {"win": win, "last": last}; S.pend = []; for id: int in pub.fit: if not dead(id): S.f[id].m = ""; S.f[id].g = false
	_push(4.5)
func _over() -> void:
	phase = "over"; var l: Array = pub.cast.duplicate(); var m := int(pub.opt.mode); var win: int = pub.res.get("win", 0)
	l.sort_custom(func(a: int, b: int) -> bool: return pub.score[a] > pub.score[b] if m != 2 and pub.score[a] != pub.score[b] else S.stat[a].dmg > S.stat[b].dmg)
	if m == 2 and not pub.res: win = 0 if pub.ts[0] >= pub.ts[1] else 1
	pub.final = {"win": win, "order": l, "stat": S.stat}; _push(0.0); _all(&"_speak", ["a_w%d" % (randi() % 2)])
func _physics_process(d: float) -> void:
	if not here(): return
	_drive_all(d)
	if multiplayer.is_server() and S: _serve(d)
func _serve(d: float) -> void:
	S.pt -= d; if S.pt <= 0.0: S.pt = 1.0; for id: int in Net.here: if id != 1 and id in Net.players: _ping.rpc_id(id, Time.get_ticks_msec())
	var now := Time.get_ticks_msec() / 1000.0
	if phase in ["pick", "end"]:
		left -= d; if left <= 0.0:
			if phase == "pick":
				phase = "fight"; tm = 0.0; _push(240.0 if back() else 0.0)
			elif pub.res.last: _over()
			else: _next()
			return
	if not phase in ["wait", "fight"]: return
	if phase == "fight" and int(pub.opt.mode) == 4: _hill(d); if phase != "fight": return
	if phase == "fight" and back():
		left -= d
		if left <= 0.0: _end(_best(), true); return
	for id: int in S.f: var p := body(id); if p: S.hits.note(id, now, p.position)
	for id: int in S.f.keys():
		if id in S.f: _tick(S.f[id], d, now)
		if phase != "wait" and phase != "fight": return
	for q: Array in S.pend.duplicate():
		q[0] -= d; if q[0] <= 0.0: S.pend.erase(q); _land(q[1], q[2], q[3], q[4], q[5], q[6]); if not phase in ["wait", "fight"]: return
	_fly(d); S.vt -= d
	if S.vt <= 0.0:
		S.vt = 0.12; var o := {}; for id: int in S.f: o[id] = [snappedf(S.f[id].hp, 0.1), snappedf(S.f[id].st, 0.1), S.f[id].ammo]
		_all(&"_vit", [o])
var _hs := 0.0
func on_hill(id: int) -> bool: var p := body(id); return p != null and live(id) and Vector2(p.position.x, p.position.z).length() < HILL_R and absf(p.position.y - arena().hill_y()) < 1.3
func _hill(d: float) -> void:   # одна секунда хозяином круга: одно очко
	var l: Array = pub.fit.filter(on_hill); var k: int = l[0] if l.size() == 1 else 0; var st := 2 if l.size() > 1 else 0
	if k != pub.get("king", 0) or st != pub.get("fuss", 0): pub.king = k; pub.fuss = st; _push()
	if k == 0: return
	_hs += d; if _hs < 1.0: return
	_hs -= 1.0; pub.score[k] += 1; if pub.score[k] >= goal(): _end(k, true)
	else: _push()
func _world(f: Dictionary, p: Player) -> bool:   # лава и гейзеры; правда, если боец погиб
	if ArenaMaps.hurt(map(), p.position):
		if phase == "wait": p.place(ArenaMaps.spots(1)[4], 0.0); return false
		var by: int = f.get("foe", 0) if Time.get_ticks_msec() / 1000.0 - f.get("foet", -99.0) < 6.0 else 0; _all(&"_fx", ["lava", f.id]); _kill(f.id, by); return true
	if map() == 1 and phase == "fight" and f.safe <= 0.0:
		for i in ArenaMaps.VENTS.size():
			var v: Vector3 = ArenaMaps.VENTS[i]; if flat(v, p.position) > 0.95 or absf(v.y - p.position.y) > 1.6 or ArenaMaps.vent(tm, i) < 1.0 or tm - f.get("vt", -9.0) < 2.0: continue
			f.vt = tm; f.hp -= 24.0; var g := p.position - v; g.y = 0.0; _all(&"_blow", [0, f.id, "boom", 24, g.normalized() if g.length() > 0.05 else Vector3.FORWARD, p.position + Vector3(0, 0.5, 0)])
			if f.hp <= 0.0: _kill(f.id, 0); return true
			_react(f.id, "stag")
	return false
func _best() -> int:
	var b: int = pub.cast[0]
	for id: int in pub.cast: if pub.score[id] > pub.score[b]: b = id
	return b
func _tick(f: Dictionary, d: float, now: float) -> void:
	var id: int = f.id; var w: String = pub.kit.get(id, ["sword"])[0]; var arm: int = pub.kit.get(id, ["", 1])[1]
	if f.m == "die":
		if phase == "fight" and back(): f.back -= d; if f.back <= 0.0: _rise(id)
		return
	f.cool = maxf(0.0, f.cool - d); f.ript = maxf(0.0, f.ript - d); f.safe = maxf(0.0, f.safe - d); f.shot = maxf(0.0, f.shot - d); f.hot = maxf(0.0, f.hot - d * 2.2); f.pt = maxf(0.0, f.pt - d); if f.pt <= 0.0: f.pn = 0
	if f.stop > 0.0: f.stop -= d; return
	f.rest = maxf(0.0, f.rest - d); f.st = clampf(f.st + 34.0 * Moves.BREATH[arm] * (0.35 if f.rest > 0.0 else 1.0) * (0.5 if f.g and not w in Moves.GUN else 1.0) * d, 0.0, 100.0)   # силы копятся всегда, сразу после удара медленнее
	var p := body(id); if p == null: return
	if _world(f, p): return
	if phase == "fight" and not back() and Vector2(p.position.x, p.position.z).length() > ring_at(tm):
		f.hp -= 9.0 * d; f.burn += d; if f.burn > 0.5: f.burn = 0.0; _all(&"_blow", [0, id, "burn", 4, Vector3.ZERO, p.position + Vector3(0, 0.6, 0)])
		if f.hp <= 0.0: _kill(id, 0); return
	if f.m == "": return
	var q := Moves.get_move(w, f.m); var t0: float = f.t; if q.is_empty(): f.m = ""; f.t = 0.0; return
	if f.ch and "hold" in q and f.t + d >= q.hold:
		f.t = q.hold; f.cht += d; if f.cht > 1.15: _loose(id)
		return
	f.t += d
	if f.m == "reload" and f.t >= q.d: f.ammo = Moves.GUN[w].mag
	if "shout" in q and t0 < q.shout and f.t >= q.shout: _yell(id)
	if "slam" in q and t0 < q.slam and f.t >= q.slam:
		_all(&"_slam", [id]); if "quake" in q: _all(&"_fx", ["quake", id]); _splash(id, p.position + Basis(Vector3.UP, p.body.rotation.y) * Vector3(0, 0.1, -1.1), q.quake, 15.0); if not phase in ["wait", "fight"]: return
	if "launch" in q and t0 < q.launch and f.t >= q.launch: launch(id, "axe", f.dir.normalized() if f.dir.length() > 0.1 else Basis(Vector3.UP, p.yaw) * Vector3.FORWARD)
	if "a" in q and f.t > q.a[0] and t0 < q.a[1]: _sweep(f, w, q, maxf(t0, q.a[0]), minf(f.t, q.a[1]), now)
	if f.t >= q.d: f.m = ""; f.t = 0.0
func _sweep(f: Dictionary, w: String, q: Dictionary, a: float, b: float, now: float) -> void:   # клинок между двумя мигами проходит по телам
	var id: int = f.id; var p := body(id); var bt := Transform3D(Basis(Vector3.UP, p.body.rotation.y), p.position); if "r" in lost(id) and not q.get("kick", false): bt.basis = bt.basis * Basis.from_scale(Vector3(-1, 1, 1))
	var lag: float = clampf(S.lag.get(id, 0.0), 0.0, 0.2) if id > 1 else 0.0; var n := maxi(1, ceili((b - a) / 0.007))
	if "spin" in q and f.hit and b > (q.a[0] + q.a[1]) / 2 and not f.get("two", false): f.two = true; f.hit = []
	for i in n + 1:
		var s := Moves.edge(w, f.m, lerpf(a, b, float(i) / n), bt)
		for o: int in S.f:
			if o in f.hit or S.f[o].m == "die" or not foes(id, o): continue
			var c: Vector3 = S.hits.at(o, now - lag); var r := Geometry3D.get_closest_points_between_segments(s[0], s[1], c + Vector3(0, 0.25, 0), c + Vector3(0, 0.82, 0))
			if r[0].distance_to(r[1]) > 0.34 or _wall(p.position, c): continue
			f.hit.append(o); var wait: float = clampf(S.lag.get(o, 0.0), 0.0, 0.14) if o > 1 else 0.0   # у защитника картинка опаздывает: даём ему столько же времени отбить
			var hit: Array = [wait, id, o, q, (1.0 + 0.5 * clampf(f.cht, 0.0, 1.0)) * (0.8 if lost(id).any(func(z: String) -> bool: return z in ["r", "l"]) and not q.get("kick", false) else 1.0), r[1], "" if q.get("kick", false) or q.get("bash", false) else _limb(o, w, f.m, lerpf(a, b, float(i) / n), q.a[1], bt)]
			if wait > 0.01: S.pend.append(hit)
			else: _land(id, o, q, hit[4], hit[5], hit[6])
			if not phase in ["wait", "fight"]: return
func _limb(o: int, w: String, m: String, t0: float, t1: float, bt: Transform3D) -> String:   # какую часть тела клинок пересекает на своём пути
	var best := ""; var bl := 0.05; var t := t0
	while t <= minf(t0 + 0.12, t1):
		var s := Moves.edge(w, m, t, bt); var q := _near_part(o, s[0], s[1]); if q and q[1] < bl: best = q[0]; bl = q[1]
		t += 0.012
	return best
func _near_part(o: int, a: Vector3, b: Vector3) -> Array:   # [часть, зазор]
	var an := body(o).body; var sk := an.skel; var g := sk.global_transform; var best: Array = []; var l := lost(o)
	for q: String in FightRig.LIMB:
		if q in l or (q in ["e", "f"] and "h" in l): continue
		var bone: int = FightRig.LIMB[q][0]; var tr := g * sk.get_bone_global_pose(bone); var p0 := tr.origin; var p1: Vector3
		match q:
			"r", "l": p1 = g * (sk.get_bone_global_pose(bone + 1) * Vector3(0.09 if q == "r" else -0.09, -0.064, 0))
			"p", "q": p1 = g * (sk.get_bone_global_pose(bone + 1) * Vector3(0, -0.10, 0))
			"h": p0 = tr * Vector3(0, 0.02, 0); p1 = tr * Vector3(0, 0.05, 0)   # шея
			"t": p1 = g * (sk.get_bone_global_pose(bone + 1) * Vector3(0, 0.05, 0.12))
			_: p1 = tr * Vector3(0, 0.14, 0)
		var c := Geometry3D.get_closest_points_between_segments(a, b, p0, p1); var z: float = c[0].distance_to(c[1]) - FightRig.LUMPS[q][2] * (1.0 if q != "h" else 0.3)
		if best.is_empty() or z < best[1]: best = [q, z]
	return best
const TOUGH := {"r": 30.0, "l": 30.0, "p": 36.0, "q": 36.0, "h": 999.0, "t": 14.0, "e": 18.0, "f": 18.0}
const KEEN := {"hammer": 0.35, "axes": 1.25, "bow": 0.5, "shotgun": 0.6, "staff": 0.4, "sword": 1.0, "great": 1.35, "shield": 1.0, "pistol": 0.8, "spear": 0.65, "rifle": 0.6}
func _wear(a: int, b: int, part: String, dmg: float, g: Vector3, last: bool, heavy: bool) -> void:   # шов держит, пока не распорют
	if part == "" or phase != "fight" or part in lost(b): return
	var f: Dictionary = S.f[b]; f.wear[part] = f.wear.get(part, 0.0) + dmg; var arm: int = pub.kit[b][1]
	if f.wear[part] < TOUGH[part] * [0.8, 1.0, 1.4][arm] and not (last and (part != "h" or heavy)): return
	var l: Array = lost(b).duplicate(); l.append(part); pub.lost[b] = l; if part in ["r", "l"] and wpn(b) in ["shield", "axes", "bow"]: pub.kit[b] = ["sword"] + pub.kit[b].slice(1)
	if not able(b, "shot") and f.m in ["shot", "reload"]: f.m = ""
	log_["отрезано " + part] = log_.get("отрезано " + part, 0) + 1; _all(&"_cut", [b, a, part, g, l, pub.kit[b]])
func _flown(b: Dictionary, o: int) -> float: var p := body(b.by); return p.position.distance_to(body(o).position) if p else 6.0   # очередь издалека слабее
func _wall(a: Vector3, b: Vector3) -> bool: return not play.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a + Vector3(0, 0.6, 0), b + Vector3(0, 0.6, 0), 1)).is_empty()
func _facing(a: Player, b: Player) -> bool: var g := a.position - b.position; g.y = 0.0; return g.length() < 0.05 or (Basis(Vector3.UP, b.body.rotation.y) * Vector3.FORWARD).dot(g.normalized()) > -0.05
func _dodging(f: Dictionary, w: String) -> bool: var q := Moves.get_move(w, f.m) if f.m != "" else {}; return "safe" in q and f.t + (S.lag.get(f.id, 0.0) * 0.5 if f.id > 1 else 0.0) > q.safe[0] and f.t < q.safe[1]
func _land(a: int, b: int, q: Dictionary, mult: float, at: Vector3, part := "") -> void:   # удар дошёл: уклон, парирование, блок или рана
	if not a in S.f or not b in S.f: return
	var A: Dictionary = S.f[a]; var B: Dictionary = S.f[b]; var pa := body(a); var pb := body(b); if B.m == "die" or pa == null or pb == null: return
	var wb: String = pub.kit[b][0]; var g := pb.position - pa.position; g.y = 0.0; g = g.normalized(); var now := Time.get_ticks_msec() / 1000.0; var kick: bool = q.get("kick", false)
	if _dodging(B, wb): _all(&"_blow", [a, b, "dodge", 0, g, at]); return
	if B.safe > 0.0: return
	_foe(b, a)
	var free: bool = B.m in ["", "parry", "deflect", "hurt"] or ("a" in Moves.get_move(wb, B.m) and B.t > Moves.get_move(wb, B.m).chain); var guard: bool = B.g and not wb in Moves.GUN and has_blade(b) and free and _facing(pa, pb)
	if guard and not kick and now - B.gt < Moves.WIN[wb] + 0.02 + minf(S.lag.get(b, 0.0) if b > 1 else 0.0, 0.14) and B.gt - B.pg > 0.35:
		A.m = "stag"; A.t = 0.0; A.ch = false; A.g = false; B.st = minf(100.0, B.st + 18.0); B.rip = a; B.ript = 1.1; B.m = "parry"; B.t = 0.0; if b in S.get("stat", {}): S.stat[b].parry += 1
		_all(&"_act", [a, "stag", Vector3.ZERO, true]); _all(&"_act", [b, "parry", Vector3.ZERO, true]); _all(&"_blow", [a, b, "parry", 0, g, at]); return
	var dmg: float = q.dmg * float(Moves.MIGHT[wpn(a)]) * mult * Moves.TAKE[pub.kit[b][1]]; var br: float = q.get("br", 0.0); var crush: bool = mult > 1.4 or br >= 1.0
	if guard:
		if kick or crush: _break(a, b, g, at); return
		B.st -= dmg * Moves.GUARD_K[wb] * (1.0 + br * 0.6); B.rest = 0.7; if B.st <= 0.0: _break(a, b, g, at); return
		_all(&"_blow", [a, b, "block", 0, g, at]); return
	var crit: bool = A.ript > 0.0 and A.rip == b and not kick; if crit: dmg *= 1.5; A.ript = 0.0
	if phase == "wait": dmg = 0.0
	B.hp -= dmg; if a in S.get("stat", {}): S.stat[a].dmg += int(minf(dmg, dmg + B.hp))
	_all(&"_blow", [a, b, "crit" if crit else "kick" if kick else "heavy" if q.stag >= 0.5 else "hit", roundi(dmg), g, at]); A.stop = 0.05; B.stop = 0.05
	if dmg > 0.0: _wear(a, b, part, dmg * KEEN[wpn(a)] * (1.3 if q.stag >= 0.5 else 1.0), g, B.hp <= 0.0, q.stag >= 0.4 or crit)
	if B.hp <= 0.0: _kill(b, a); return
	B.pn += 1; B.pt = 1.3; var tough: bool = wb == "great" and B.m == "h" and B.t > 0.25 and q.stag < 0.5   # замах двуручника лёгким ударом не сбить
	if tough or (B.pn > 2 and q.stag < 0.5 and not crit): return
	_react(b, "down" if (mult > 1.4 and q.stag >= 0.5) else "stag" if q.stag >= 0.6 else "hurt")
func _break(a: int, b: int, g: Vector3, at: Vector3) -> void: S.f[b].st = maxf(0.0, S.f[b].st * 0.5); S.f[b].rest = 1.2; S.f[b].g = false; _react(b, "guardbreak"); _all(&"_grd", [b, false]); _all(&"_blow", [a, b, "break", 0, g, at])
func _foe(id: int, by: int) -> void: S.f[id].foe = by; S.f[id].foet = Time.get_ticks_msec() / 1000.0   # кто последним задел: ему и засчитают падение в лаву
func _react(id: int, m: String) -> void: var f: Dictionary = S.f[id]; f.m = m; f.t = 0.0; f.ch = false; f.cht = 0.0; f.hit = []; _all(&"_act", [id, m, Vector3.ZERO, true])
func _yell(id: int) -> void:   # боевой клич: силы и толчок вокруг
	var f: Dictionary = S.f[id]; f.st = 100.0; if phase == "fight": f.hp = minf(100.0, f.hp + 12.0)
	_all(&"_fx", ["yell", id])
	for o: int in S.f: if foes(id, o) and S.f[o].m != "die" and flat(body(id).position, body(o).position) < 2.6 and not _dodging(S.f[o], pub.kit[o][0]): _foe(o, id); _react(o, "stag"); _all(&"_blow", [id, o, "push", 0, (body(o).position - body(id).position).normalized(), body(o).position + Vector3(0, 0.6, 0)])
func _rise(id: int) -> void:   # снова в бой, подальше от остальных
	var best := Vector3.ZERO; var bl := -1.0
	for c: Vector3 in ArenaMaps.spots(map()):
		var m := 99.0
		for o: int in S.f: if o != id and not dead(o) and body(o): m = minf(m, flat(c, body(o).position))
		if m > bl: bl = m; best = c
	pub.kit[id] = kits.get(id, pub.kit[id]) if int(pub.opt.mode) != 3 else _step(id); S.f[id] = _fresh(id); S.f[id].safe = 1.6; pub.dead.erase(id); pub.lost.erase(id); pub.where[id] = [best, atan2(best.x, best.z)]; _push(); _all(&"_back", [id, best, atan2(best.x, best.z)])
# что хочет боец
func act(id: int, m: String, dir: Vector3) -> bool:
	if not phase in ["fight", "wait"] or not id in S.f: return false
	var f: Dictionary = S.f[id]; var w: String = pub.kit[id][0]; if f.m == "die" or (m == "toss" and w != "axes"): return false
	var trick := m in Moves.TRICKS; if trick and (pub.kit[id][2] != m or f.cool > 0.3): return false
	if not able(id, m) or (m == "reload" and f.ammo >= Moves.GUN[w].mag): return false
	var q := Moves.get_move(w, m); if q.is_empty() or m in ["hurt", "stag", "guardbreak", "down", "die", "win", "parry", "deflect", "shot"]: return false
	var lame := 1.6 if legs(id) < 2 and m in ["roll", "step"] else 1.0
	if not can(w, f.m, f.t, m, 0.10 if id > 1 else 0.02) or f.st < need(m) - 1.0: return false
	f.st = maxf(0.0, f.st - q.get("st", 0) * lame * (1.15 if pub.kit[id][1] == 2 and m == "roll" else 1.0)); if q.get("st", 0) > 0: f.rest = 0.45
	f.m = m; f.t = 0.0; f.hit = []; f.two = false; f.dir = dir; f.ch = m == "h"; f.cht = 0.0; f.n += 1; if trick: f.cool = Moves.TRICK_COOL
	log_["%s: %s" % ["бот" if id < 0 else "я", m]] = log_.get("%s: %s" % ["бот" if id < 0 else "я", m], 0) + 1; _all(&"_act", [id, m, dir, false]); return true
func guard(id: int, v: bool) -> void:
	if not id in S.get("f", {}) or S.f[id].g == v: return
	var f: Dictionary = S.f[id]; f.g = v; if v: f.pg = f.gt; f.gt = Time.get_ticks_msec() / 1000.0
	_all(&"_grd", [id, v])
func _loose(id: int) -> void: if id in S.get("f", {}) and S.f[id].ch: S.f[id].ch = false; _all(&"_free", [id])
func shoot(id: int, dir: Vector3) -> void:
	if not phase in ["fight", "wait"] or not id in S.f: return
	var f: Dictionary = S.f[id]; var p := body(id); if p == null or not has_gun(id) or f.ammo <= 0 or f.shot > 0.05 or not f.m in ["", "shot", "reload"]: return
	var G: Dictionary = Moves.GUN[wpn(id)]; f.ammo -= 1; f.shot = G.gap; f.hot = minf(1.0, f.hot + 0.14); var kind: String = G.get("kind", "bullet"); var pw := 1.0
	if kind == "arrow": pw = clampf(minf(dir.length(), (Time.get_ticks_msec() / 1000.0 - f.gt) / 0.62 + 0.25), 0.2, 1.0)
	var sp: float = G.spread * (0.5 + f.hot if G.auto else 1.0) * (2.6 if lost(id).any(func(z: String) -> bool: return z in ["r", "l"]) and G.auto else 1.0) * (1.6 if p.velocity.length() > 2.0 and kind != "pellet" else 1.0)
	f.m = "shot"; f.t = 0.0; _all(&"_act", [id, "shot", Vector3.ZERO, false]); launch(id, kind, dir.normalized(), sp, int(G.get("n", 1)), pw)
func launch(id: int, kind: String, dir: Vector3, sp := 0.0, n := 1, pw := 1.0) -> void:   # выпустить снаряд любого вида
	log_["пуск " + kind] = log_.get("пуск " + kind, 0) + 1
	var p := body(id); var Q: Dictionary = Moves.SHOT[kind]; var ks: Array = []; var vs: Array = []; var from := p.position + Vector3(0, 0.58, 0) + dir * 0.45; var aim := 0
	if "turn" in Q:   # череп выбирает ближайшего к прицелу
		var bl := 0.55
		for o: int in S.f: if o != id and S.f[o].m != "die" and foes(id, o) and body(o): var a := (body(o).position + Vector3(0, 0.55, 0) - from).angle_to(dir); if a < bl: bl = a; aim = o
	for i in n: var u := (dir + Vector3(randf_range(-sp, sp), randf_range(-sp, sp), randf_range(-sp, sp))).normalized(); S.bn += 1; ks.append(S.bn); vs.append(u * float(Q.v) * (0.45 + 0.55 * pw)); S.bul[S.bn] = {"p": from, "v": vs[-1], "by": id, "t": 0.0, "kind": kind, "pw": pw, "tgt": aim, "vol": ks[0]}
	_all(&"_bang", [ks, id, from, vs, kind, aim])
func steer(v: Vector3, from: Vector3, o: int, turn: float, d: float) -> Vector3:   # доворот черепа, одинаковый у всех
	var p := body(o); if o == 0 or p == null or dead(o): return v
	var w := p.position + Vector3(0, 0.5, 0) - from; if w.length() < 0.2 or w.angle_to(v) > 1.5: return v
	return v.normalized().slerp(w.normalized(), clampf(turn * d / maxf(0.05, w.angle_to(v)), 0.0, 1.0)) * v.length()
func _splash(by: int, at: Vector3, r: float, dmg: float, direct := 0) -> void:   # взрыв черепа и удар молота по земле
	for o: int in S.f.keys():
		if not o in S.f or S.f[o].m == "die" or not foes(by, o) or body(o) == null or S.f[o].safe > 0.0 or _dodging(S.f[o], pub.kit[o][0]): continue
		var c := body(o).position + Vector3(0, 0.5, 0); var l := c.distance_to(at); if l > r and o != direct: continue
		_foe(o, by); var f: Dictionary = S.f[o]; var dm: float = 0.0 if phase == "wait" else dmg * (1.0 if o == direct else lerpf(0.9, 0.35, l / r)) * Moves.TAKE[pub.kit[o][1]] * (0.45 if f.g and not pub.kit[o][0] in Moves.GUN else 1.0); f.hp -= dm; if by in S.get("stat", {}): S.stat[by].dmg += int(dm)
		var g := c - at; g.y = 0.0; _all(&"_blow", [by, o, "boom", roundi(dm), g.normalized(), c])
		if f.hp <= 0.0:
			_kill(o, by); if not phase in ["wait", "fight"]: return
		elif f.hp > 0.0: _react(o, "stag" if o == direct or l < r * 0.45 else "hurt")
func _fly(d: float) -> void:   # снаряды летят у хозяина, остальные видят такие же
	var sp := play.get_world_3d().direct_space_state
	for k: int in S.bul.keys():
		if not k in S.bul: continue
		var b: Dictionary = S.bul[k]; var Q: Dictionary = Moves.SHOT[b.kind]; if "turn" in Q: b.v = steer(b.v, b.p, b.tgt, Q.turn, d)
		b.v.y -= float(Q.g) * d; var a: Vector3 = b.p; var c: Vector3 = a + b.v * d; b.t += d; var w := sp.intersect_ray(PhysicsRayQueryParameters3D.create(a, c, 1)); if w: c = w.position
		var hit := near_line(a, c, b.by, float(Q.r))
		if hit:
			var o: int = hit[0]; var f: Dictionary = S.f[o]; var wb: String = pub.kit[o][0]; var p := body(o); var g: Vector3 = b.v.normalized(); var now := Time.get_ticks_msec() / 1000.0
			if _dodging(f, wb) or f.safe > 0.0: b.p = c; continue
			var G: Dictionary = Moves.GUN.get(wpn(b.by), Moves.GUN.pistol) if b.kind != "axe" else {"dmg": 21.0, "head": 27.0, "shield": 26.0, "auto": false}; var pel: bool = b.kind == "pellet"
			var gd: bool = f.g and not wb in Moves.GUN and has_blade(o) and f.m in ["", "parry", "deflect"] and (Basis(Vector3.UP, p.body.rotation.y) * Vector3.FORWARD).dot(-g) > 0.2
			if gd and not pel and now - f.gt < Moves.WIN[wb] + 0.10 and f.gt - f.pg > 0.3 and f.st > 5.0:   # отбил клинком, снаряд летит обратно
				f.st = maxf(0.0, f.st - (10.0 if not G.auto else 3.0)); f.rest = 0.5; var back := -g; if body(b.by): back = (body(b.by).position + Vector3(0, 0.6, 0) - hit[1]).normalized()
				b.v = (back + Vector3(randf_range(-0.05, 0.05), 0, randf_range(-0.05, 0.05))).normalized() * b.v.length() * 0.9; b.tgt = b.by; b.by = o; b.p = hit[1] + back * 0.4; b.t = 0.0; _all(&"_act", [o, "deflect", Vector3.ZERO, true]); _all(&"_bend", [k, b.p, b.v, o, b.tgt]); continue
			S.bul.erase(k); _foe(o, b.by); var lk: String = "попал " + b.kind + (" щит" if gd else ""); log_[lk] = log_.get(lk, 0) + 1
			if "boom" in Q:
				_all(&"_poof", [k, hit[1], 3, o, g]); _splash(b.by, hit[1], Q.boom, G.dmg, o); if not phase in ["wait", "fight"]: return
			elif gd and wb == "shield" or gd and b.kind == "axe":
				f.st -= float(G.shield); f.rest = 0.6; _all(&"_poof", [k, hit[1], 1, o, g])
				if f.st <= 0.0: _break(b.by, o, g, hit[1])
			else:
				var head: bool = hit[1].y - p.position.y > 0.62; var far := _flown(b, o); var fall := lerpf(1.0, 0.5, clampf((far - 4.0) / 7.0, 0.0, 1.0)) if G.auto else lerpf(1.0, 0.22, clampf((far - 2.4) / 6.5, 0.0, 1.0)) if pel else 0.35 + 0.65 * float(b.pw)
				var dm: float = float(G.head if head else G.dmg) * fall * Moves.TAKE[pub.kit[o][1]] * (0.5 if gd else 1.0); var np := _near_part(o, hit[1] - g * 0.4, hit[1] + g * 0.4); if phase == "wait": dm = 0.0
				f.hp -= dm; if b.by in S.get("stat", {}): S.stat[b.by].dmg += int(dm)
				_all(&"_poof", [k, hit[1], 0, o, g]); _all(&"_blow", [b.by, o, "head" if head else "shot", roundi(dm), g, hit[1]])
				if np and np[1] < 0.03 and (np[0] != "h" or (b.kind == "axe" and f.hp <= 0.0)): _wear(b.by, o, np[0], dm * (1.3 if b.kind != "axe" else 1.6), g, b.kind == "axe" and f.hp <= 0.0, b.kind == "axe")
				if pel: f.vol = (f.get("vol", [0, 0])[1] + 1 if f.get("vol", [0, 0])[0] == b.vol else 1); f.vol = [b.vol, f.vol]
				if f.hp <= 0.0: _kill(o, b.by)
				elif pel and f.vol[1] == 5: _react(o, "stag"); _all(&"_blow", [b.by, o, "push", 0, g, hit[1]])
				elif b.kind == "axe" or (b.kind == "arrow" and b.pw > 0.85):
					_react(o, "stag" if b.kind == "axe" else "hurt")
				elif not G.auto and not pel and (f.m == "reload" or (f.m == "" and head)): _react(o, "hurt")
				if not phase in ["wait", "fight"]: return
			continue
		if w: log_["стена " + b.kind] = log_.get("стена " + b.kind, 0) + 1
		if w: S.bul.erase(k); _all(&"_poof", [k, c, 2 if not "boom" in Q else 3, 0, (b.v as Vector3).normalized()]); if "boom" in Q: _splash(b.by, c, Q.boom, 15.0); if not phase in ["wait", "fight"]: return
		if w: continue
		b.p = c
		if b.t > (1.5 if not "boom" in Q else 3.2):
			S.bul.erase(k)
			if "boom" in Q: _all(&"_poof", [k, c, 3, 0, Vector3.UP])
func near_line(a: Vector3, c: Vector3, by: int, r: float) -> Array:   # первый боец на пути отрезка
	var best: Array = []; var bl := 1e9
	for o: int in pub.get("fit", S.get("f", {}).keys()) if phase != "wait" else pub.get("came", []):
		var p := body(o); if p == null or dead(o) or not foes(by, o): continue
		var q := Geometry3D.get_closest_points_between_segments(a, c, p.position + Vector3(0, 0.25, 0), p.position + Vector3(0, 0.80, 0)); var l := q[0].distance_to(a)
		if q[0].distance_to(q[1]) < r and l < bl: bl = l; best = [o, q[0]]
	return best
# ---------- просьбы ----------
@rpc("any_peer", "call_local", "reliable") func _came() -> void: if multiplayer.is_server(): came[_by()] = true; pub.came = came.keys(); _wait_in(_by()); _push()
func _wait_in(id: int) -> void:
	if phase == "wait": S.f[id] = _fresh(id); pub.kit = _kits(came.keys())
	elif phase in ["pick", "fight", "end"] and not id in pub.cast and id in Net.players:   # пришёл посреди матча: смотрит, а со следующего боя дерётся
		pub.cast.append(id); pub.names[id] = [Net.players[id].name, Net.players[id].kind]; pub.score[id] = 0; S.stat[id] = {"kill": 0, "parry": 0, "dmg": 0}; pub.kit[id] = kits.get(id, ["sword", 1, "lunge"])
		if int(pub.opt.mode) == 0: S.q.append(id); pub.next = S.q.duplicate()
		if int(pub.opt.mode) == 2: pub.team[id] = _less()
func _less() -> int:   # в какой команде меньше бойцов
	var c := [0, 0]; for q: int in pub.team: if q in pub.cast: c[pub.team[q]] += 1
	return 0 if c[0] <= c[1] else 1
func _folk_in() -> void:   # кого ещё нет на арене: новые игроки и боты
	for id: int in play.players: if not id in folk: folk[id] = play.players[id]
	for id: int in pub.get("bots", []): if not id in folk and id in pub.cast: var b := Player.make(id, pub.names[id][1], pub.names[id][0]); b.puppet = true; b.name = "Bot%d" % -id; b.position = Vector3(0, -40 - id, 0); play.add_child(b); b.low = -90.0; b.indoors = false; b.floor_kind = _sole; folk[id] = b
@rpc("any_peer", "call_local", "reliable") func _kit(k: Array) -> void:
	if not multiplayer.is_server() or k.size() != 3 or not k[0] in Moves.SETS or not k[2] in Moves.TRICKS: return
	kits[_by()] = [k[0], clampi(int(k[1]), 0, 2), k[2]]; if phase in ["wait", "pick"] and "kit" in pub: pub.kit[_by()] = kits[_by()]; if _by() in S.f: S.f[_by()] = _fresh(_by())
	_push()
@rpc("any_peer", "call_local", "reliable") func _do(m: String, dir: Vector3) -> void: if multiplayer.is_server() and not act(_by(), m, dir.limit_length(1.0)): _nak.rpc_id(_by(), S.get("f", {}).get(_by(), {}).get("m", ""))
@rpc("any_peer", "call_local", "reliable") func _hold(v: bool) -> void: if multiplayer.is_server(): guard(_by(), v)
@rpc("any_peer", "call_local", "reliable") func _let() -> void: if multiplayer.is_server(): _loose(_by())
@rpc("any_peer", "call_local", "reliable") func _shoot(dir: Vector3) -> void: if multiplayer.is_server(): shoot(_by(), dir.limit_length(1.0))
@rpc("any_peer", "call_local", "unreliable") func _tom(from: Vector3, v: Vector3) -> void: if multiplayer.is_server() and here() and not live(_by()): _all(&"_splat", [from, v.limit_length(26.0)])
@rpc("authority", "call_remote", "unreliable") func _ping(t: int) -> void: _pong.rpc_id(1, t)
@rpc("any_peer", "call_remote", "unreliable") func _pong(t: int) -> void: if S: S.lag[_by()] = lerpf(S.lag.get(_by(), 0.06), (Time.get_ticks_msec() - t) / 1000.0, 0.4)
# ---------- у каждого ----------
@rpc("authority", "call_local", "reliable") func _speak(n: String) -> void: if here() and n in Snd.lines: play.speak(n, "talk", 1.0 if Snd.lines[n].kind == "evil" else 0.0)
@rpc("authority", "call_local", "reliable") func _got(ph: String, p: Dictionary) -> void:
	var was := _was; var old := _old; phase = ph; pub = p.duplicate(true) if not multiplayer.is_server() else p; left = p.get("t", 0.0); tm = p.get("tm", 0.0); _was = ph; _old = p.duplicate(true)
	if not here(): ui.refresh(); return
	if was != ph or old.get("bout", 0) != pub.get("bout", 0): _enter(ph)
	_stage()
	_dress(); ui.refresh()
@rpc("authority", "call_local", "unreliable") func _vit(o: Dictionary) -> void:
	for id: int in o:
		if id == Net.me() and has_gun(id) and _am_t <= 0.0 and rig(id) and rig(id).move != "reload": ammo = o[id][2]   # патроны считает хозяин
		if id == Net.me() and _st_t > 0.0 and id in vit: vit[id][0] = o[id][0]
		else: vit[id] = o[id]
@rpc("authority", "call_local", "reliable") func _nak(_m: String) -> void: var r := rig(Net.me()); if r and not multiplayer.is_server() and r.move in ["l1", "l2", "l3", "h", "kick", "roll", "step", "reload", "toss"] + Moves.TRICKS and r.t < 0.35: r.move = ""; _heavy = false
@rpc("authority", "call_local", "reliable") func _act(id: int, m: String, dir: Vector3, force: bool) -> void:
	var r := rig(id); var p := body(id); if r == null or p == null: return
	if id == Net.me() and not force: return   # своё движение уже идёт
	r.play(m, 0.0, dir); r.charge = m == "h"; _noise(p, r.w, m)
	if m == "reload" and id == Net.me(): ammo = Moves.GUN[r.w].mag
	if force and id == Net.me(): _heavy = false; _buf = []
func _noise(p: Player, w: String, m: String) -> void:
	if m in ["l1", "l2", "l3", "h", "lunge", "whirl", "toss"]:
		Snd.at("d_big" if w in ["great", "hammer"] or m in ["h", "whirl"] else "d_swing", p, -3.0, randf_range(0.92, 1.1) * (1.25 if w in ["pistol", "axes"] else 1.0))
	elif m == "reload" and w in ["shotgun", "bow", "staff"]: Snd.at({"shotgun": "d_shells", "bow": "d_quiver", "staff": "d_charge"}[w], p, -1.0)
	elif m == "reload" and w == "rifle": Snd.at("d_reload", p, 0.0, 0.82)
	elif m == "kick": Snd.at("d_swing", p, -5.0, 0.75)
	elif m in ["roll", "step"]:
		Snd.at("d_roll" if m == "roll" else "soft1", p, -4.0, randf_range(0.95, 1.1)); _dust(p.position, 5)
	elif m == "reload": Snd.at("d_reload", p, -2.0)
	elif m == "shout": Snd.at("d_shout", p, 3.0, 0.8 + 0.08 * (Animal.KINDS.find(p.kind) % 6))
@rpc("authority", "call_local", "reliable") func _free(id: int) -> void: if id in rigs: rigs[id].charge = false
@rpc("authority", "call_local", "reliable") func _grd(id: int, v: bool) -> void: if id != Net.me() or not v: _up[id] = v
var _up := {}
@rpc("authority", "call_local", "reliable") func _slam(id: int) -> void:
	var p := body(id); var r := rig(id); if p == null or r == null or not here(): return
	var at := p.position + Basis(Vector3.UP, p.body.rotation.y) * Vector3(0, 0.05, -1.35); Snd.at("d_slam", p, 2.0); _dust(at, 16); var n := _spot(at, 1.5); Gfx.ring(n, 1.6, Color(1.3, 0.95, 0.6), 0.45, 0.10); _jolt(p.position, 0.5)
@rpc("authority", "call_local", "reliable") func _fx(n: String, id: int) -> void:
	var p := body(id); if p == null or not here(): return
	if n == "lava": Snd.at("d_boom", p, 0.0, 0.7); Snd.at("fire", p, 0.0, 1.3); var s := _spot(p.position, 2.5); s.add_child(_puff(40, 1.1, Color(3.0, 1.0, 0.25), "flame", 3.0, 0.4, 2.0, Vector3.UP)); Gfx.flash(s, Color("ff7a28"), 6.0, 6.0, 0.6)
	if n == "quake": var at := p.position + Basis(Vector3.UP, p.body.rotation.y) * Vector3(0, 0.05, -1.1); Snd.at("d_quake", p, 4.0); var s := _spot(at, 1.6); for i in 3: Gfx.ring(s, 1.4 + 0.6 * i, Color(1.6, 1.0, 0.5), 0.35 + 0.12 * i, 0.08)
	if n == "quake": _dust(p.position, 18); _jolt(p.position, 0.9)
	if n == "yell": Gfx.ring(p, 2.8, Color(1.8, 1.0, 0.4), 0.55, 0.12); Gfx.flash(p, Color("ffb050"), 4.0, 6.0, 0.5); _jolt(p.position, 0.35); arena().roar(0.8, 1.5)
@rpc("authority", "call_local", "reliable") func _fell(id: int, by: int) -> void:
	var p := body(id); if p == null or not here(): return
	Snd.at("scream", p, -8.0, 1.6); Snd.play("d_cheer", -4.0, randf_range(0.95, 1.05)); arena().roar(1.0, 3.5); _dust(p.position, 14); ui.feed(id, by); _up[id] = false; if tgt == id: tgt = 0
	if by == Net.me() or id == Net.me(): Snd.play("d_gong", -9.0, 1.4)
	if id == Net.me(): _eye_on = by if by else 0
@rpc("authority", "call_local", "reliable") func _arm(id: int) -> void:   # гонка вооружений: следующее оружие
	var p := body(id); if p == null or not here(): return
	Gfx.ring(p, 1.2, Color("ffd060"), 0.5); Snd.at("d_reload" if ResourceLoader.exists("res://audio/d_reload.wav") else "d_shells", p, -2.0); if id == Net.me(): cool = 0.0; _pull = false; _trig = false; get_tree().create_timer(0.05).timeout.connect(func() -> void: if here() and "kit" in pub: ammo = mag(); ui.say(Moves.NAMES[wpn(id)], UI.GOLD, 1.2))
@rpc("authority", "call_local", "reliable") func _back(id: int, at: Vector3, yaw: float) -> void:
	var p := body(id); if p == null: return
	p.place(at, yaw); var r := rig(id); if r: r.move = ""
	Gfx.ring(p, 1.4, Color("60ffa0"), 0.6); Snd.at("ghost", p, -8.0, 1.5); _dress(); if id == Net.me(): ammo = mag(); cool = 0.0; tgt = 0; p.pitch = -0.08; p._dist = 0.0
@rpc("authority", "call_local", "reliable") func _blow(a: int, b: int, kind: String, n: int, g: Vector3, at: Vector3) -> void:   # что вышло из удара: искры, звук, толчок
	var v := body(b); if v == null or not here(): return
	log_[("бот" if a < 0 else "я" if a > 0 else "огонь") + " " + kind] = log_.get(("бот" if a < 0 else "я" if a > 0 else "огонь") + " " + kind, 0) + 1
	var ra := rig(a); var rb := rig(b); var me_: bool = Net.me() in [a, b]; if kind in ["hit", "heavy", "crit", "head", "shot", "kick", "burn", "boom"] and b in vit: vit[b][0] = maxf(0.0, vit[b][0] - n)
	var kn := {"hit": 2.0, "heavy": 3.6, "crit": 3.0, "kick": 4.2, "block": 2.0, "break": 2.4, "push": 6.5, "head": 1.6, "shot": 1.0, "boom": 4.4}; if kind in kn and v.sim: _kn[b] = [g * kn[kind], 0.13]
	if kind in ["block", "parry"] and body(a) and body(a).sim: _kn[a] = [-g * (1.4 if kind == "block" else 3.0), 0.12]
	if kind in ["hit", "heavy", "crit", "kick"]: for r: FightRig in [ra, rb]: if r: r.stop = 0.05
	match kind:
		"hit", "heavy", "crit", "kick":
			_mark(b, at, g, kind != "kick"); Snd.at("d_kick" if kind == "kick" else "d_hit" if kind == "hit" else "d_hit2", v, 2.0 if kind != "hit" else 0.0, randf_range(0.93, 1.08)); var c := Color(1.0, 0.95, 0.85); var s := _spot(at, 1.4); s.add_child(_puff(18 if kind == "hit" else 34, 0.8, c, "dot", 3.4 if kind == "hit" else 5.0, 0.07, -6.0, g)); s.add_child(_puff(5 if kind != "crit" else 12, 0.35, Color(2.4, 1.7, 0.7), "star", 2.0, 0.22, 0.0, g)); if kind == "crit": Gfx.flash(s, Color("ffd070"), 5.0, 5.0, 0.3, 0.0); arena().roar(0.9, 1.6)
		"block": Snd.at("d_block", v, 1.0, randf_range(0.92, 1.1)); _sparks(at, 16, Color(3.0, 1.9, 0.8))
		"parry": Snd.at("d_parry", v, 4.0); _sparks(at, 46, Color(3.6, 2.8, 1.5)); var s := _spot(at, 1.0); Gfx.flash(s, Color("fff0c0"), 7.0, 6.0, 0.35, 0.0); Gfx.ring(v, 1.1, Color(2.0, 1.7, 0.9), 0.35, 0.55); arena().roar(0.75, 1.4)
		"break": Snd.at("d_break", v, 4.0); _sparks(at, 26, Color(3.0, 1.2, 0.6)); _dust(v.position, 8)
		"dodge": Snd.at("d_swing", v, -12.0, 1.5)
		"burn": Snd.at("fire", v, -6.0, 1.6); var s := _spot(at, 1.0); s.add_child(_puff(10, 0.6, Color(0.4, 2.0, 0.9), "flame", 1.4, 0.3, 0.0, Vector3.UP))
		"push": _dust(v.position, 8)
		"boom": _mark(b, at, g, true)
		"head", "shot": Snd.at("d_hit", v, -1.0, 1.35); _mark(b, at, g, false, true)
	if me_: _shake = maxf(_shake, {"parry": 0.5, "crit": 0.8, "heavy": 0.7, "break": 0.7, "hit": 0.35, "kick": 0.4, "block": 0.25, "head": 0.5, "shot": 0.3, "boom": 0.8}.get(kind, 0.0) * (1.0 if b == Net.me() else 0.6)); ui.blow(a, b, kind, n)
	if n > 0 or kind in ["parry", "break"]: ui.pop(v.position + Vector3(0, 1.15, 0), kind, n, me_)
	if v.puppet and multiplayer.is_server(): brain.felt(b, a, kind)
func _mark(id: int, at: Vector3, g: Vector3, cut: bool, bullet := false) -> void:   # след на шкуре и пух из него
	var v := body(id); var r := rig(id); if v == null or r == null: return
	var o := at; if cut or bullet: o = r.wound(v.body, at, g, cut)
	_fluff(o, -g, 5 if bullet else 7 if cut else 2); if bullet: _fluff(at + g * 0.14, g, 5)   # навылет
func _fluff(p: Vector3, g: Vector3, n: int) -> void:   # облачко набивки: мелочь тает, клочья ложатся на песок
	var s := _spot(p, 3.2); s.add_child(Gfx.burst(Gfx.bits(n * 4, 2.4, Vector3.ONE * 0.05, (g + Vector3(0, 0.7, 0)).normalized(), 1.5, Vector2.ONE * 0.055, Color(1.0, 0.98, 0.94, 0.95), "dot", Vector3(0, -0.9, 0), 70.0))); s.add_child(Gfx.burst(Gfx.bits(maxi(2, n / 2), 0.9, Vector3.ONE * 0.04, (g + Vector3(0, 0.4, 0)).normalized(), 0.7, Vector2.ONE * 0.28, Color(1.0, 0.98, 0.95, 0.30), "smoke", Vector3(0, -0.15, 0), 60.0)))
	for i in mini(3, 1 + n / 4):
		var t := Kit.kart("c_dfluff" if randf() < 0.5 else "c_dfluffb"); arena().add_child(t); t.position = p; t.scale = Vector3.ONE * randf_range(0.6, 1.25); _keep(t); var a := randf() * TAU; var to := p + (g * randf_range(0.2, 0.7) + Vector3(cos(a), 0, sin(a)) * randf_range(0.15, 0.55)); to.y = arena_floor(to) + 0.004; var tm_ := randf_range(0.8, 1.5); var top := p.y + randf_range(0.10, 0.32)
		var tw := t.create_tween().set_parallel(); tw.tween_property(t, "position:x", to.x, tm_).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD); tw.tween_property(t, "position:z", to.z, tm_).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD); tw.tween_property(t, "rotation", Vector3(0, randf() * 6.0, 0), tm_); var ty := t.create_tween(); ty.tween_property(t, "position:y", top, tm_ * 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD); ty.tween_property(t, "position:y", to.y, tm_ * 0.7).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
func arena_floor(p: Vector3) -> float: var h := play.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.8, 0), p - Vector3(0, 1.5, 0), 1)); return h.position.y if h else 0.0
var _litter: Array[Node3D] = []
func _keep(n: Node3D) -> void:   # лежит до конца боя, но не больше семидесяти клочьев
	_litter.append(n); if _litter.size() > 70: var o: Node3D = _litter.pop_front(); if is_instance_valid(o): o.queue_free()
func _sweep_up() -> void:
	for n in _litter: if is_instance_valid(n): n.queue_free()
	_litter = []
@rpc("authority", "call_local", "reliable") func _cut(id: int, by: int, part: String, g: Vector3, all_: Array, k: Array) -> void:   # отлетела часть тела
	if not "lost" in pub: pub.lost = {}
	pub.lost[id] = all_; if "kit" in pub: pub.kit[id] = k
	var v := body(id); var r := rig(id); if v == null or r == null or not here(): return
	var j := v.body.skel.global_transform * v.body.skel.get_bone_global_pose(FightRig.LIMB[part][0]).origin
	for b: RigidBody3D in r.lose(v.body, part): arena().add_child(b); _keep(b); b.linear_velocity = g * randf_range(1.6, 2.8) + Vector3(randf_range(-0.6, 0.6), randf_range(2.0, 3.0), randf_range(-0.6, 0.6)); b.angular_velocity = Vector3(randf_range(-7, 7), randf_range(-7, 7), randf_range(-7, 7))
	_worn[id] = str(pub.kit[id], team(id)); if part in ["r", "l"] and r.w in ["axes", "bow"]: _worn[id] = ""; _dress()   # достаёт запасной меч
	_fluff(j, g, 12); Snd.at("rip", v, 3.0, randf_range(0.95, 1.1)); arena().roar(1.0, 2.5); Snd.at("d_cheer", v, -10.0, 1.15); get_tree().create_timer(0.12).timeout.connect(func() -> void: if here() and phase == "fight" and not (id == Net.me() and dead(id)): ui.cut(id, by, part))
func mag() -> int: return Moves.GUN.get(wpn(Net.me()), {"mag": 6}).mag
func _spot(p: Vector3, sec: float) -> Node3D: var n := Node3D.new(); n.position = p; arena().add_child(n); get_tree().create_timer(sec).timeout.connect(n.queue_free); return n
func _puff(n: int, life: float, c: Color, k: String, sp: float, z: float, gr: float, g: Vector3) -> GPUParticles3D: return Gfx.burst(Gfx.bits(n, life, Vector3.ONE * 0.05, (g + Vector3(0, 0.5, 0)).normalized(), sp, Vector2.ONE * z, c, k, Vector3(0, gr, 0), 75.0))
func _sparks(p: Vector3, n: int, c: Color) -> void: var s := _spot(p, 1.0); s.add_child(Gfx.burst(Gfx.bits(n, 0.45, Vector3.ONE * 0.03, Vector3.UP, 6.0, Vector2(0.022, 0.20), c, "streak", Vector3(0, -11, 0), 95.0)))
func _dust(p: Vector3, n: int) -> void: if here(): var s := _spot(p + Vector3(0, 0.1, 0), 1.6); s.add_child(Gfx.burst(Gfx.bits(n, 1.1, Vector3(0.25, 0.04, 0.25), Vector3.UP, 1.1, Vector2.ONE * 0.55, Color(0.80, 0.62, 0.42, 0.34), "smoke", Vector3.ZERO, 80.0)))
func _jolt(p: Vector3, k: float) -> void: var m := play.me(); if m: _shake = maxf(_shake, k * clampf(1.0 - m.position.distance_to(p) / 9.0, 0.0, 1.0))
@rpc("authority", "call_local", "reliable") func _bang(ks: Array, id: int, from: Vector3, vs: Array, kind: String, aim: int) -> void:
	if not here(): return
	var p := body(id); var r := rig(id); var v: Vector3 = vs[0]; if p: Snd.at({"bullet": "d_shot", "pellet": "d_blast", "arrow": "d_bow", "skull": "d_cast", "axe": "d_toss"}[kind], p, 5.0 if kind in ["bullet", "pellet"] else 1.0, randf_range(0.95, 1.05)).max_distance = 70.0
	var m := r.muzzle() if r and (r.main or r.other) else from
	if kind in ["bullet", "pellet"]:
		var big := 1.0 if kind == "bullet" else 1.7; var s := _spot(m, 1.2); s.add_child(Gfx.burst(Gfx.bits(int(7 * big), 0.14, Vector3.ONE * 0.02, v.normalized(), 2.5 * big, Vector2(0.24, 0.24) * big, Color(3.4, 2.0, 0.8), "star", Vector3.ZERO, 20.0))); s.add_child(Gfx.burst(Gfx.bits(int(6 * big * big), 0.9, Vector3.ONE * 0.03, v.normalized(), 1.6 * big, Vector2.ONE * 0.32 * big, Color(0.75, 0.72, 0.7, 0.35), "smoke", Vector3(0, 0.4, 0), 18.0))); Gfx.flash(s, Color("ffc070"), 4.0 * big, 5.0 * big, 0.09, 0.0)
		for n in s.get_children(): if n is Light3D: n.light_cull_mask &= ~2   # свою лапу не засвечивать
	elif kind == "skull": var s := _spot(m, 0.8); s.add_child(Gfx.burst(Gfx.bits(14, 0.45, Vector3.ONE * 0.05, v.normalized(), 1.8, Vector2.ONE * 0.16, Color(0.5, 2.6, 1.1), "star", Vector3.ZERO, 60.0))); Gfx.flash(s, Color("50ff9a"), 2.2, 4.0, 0.25, 0.0)
	for i in ks.size(): var b := _ball(kind); arena().add_child(b); b.global_position = m; _aim(b, vs[i]); _bul[ks[i]] = [b, vs[i], 0.0, kind, aim]
func _ball(kind: String) -> Node3D:   # как снаряд выглядит в полёте; +Y вперёд
	match kind:
		"arrow": var o := Kit.kart("c_darrow"); return o
		"axe": return Kit.kart("c_daxe")
		"skull":
			var n := Node3D.new(); var o := Kit.kart("c_dskull"); o.rotation = Vector3(PI / 2, 0, 0); o.scale = Vector3.ONE * 1.5; n.add_child(o); var t := Gfx.bits(26, 0.55, Vector3.ONE * 0.04, Vector3.DOWN, 0.4, Vector2.ONE * 0.22, Color(0.35, 2.0, 0.9), "flame", Vector3(0, 0.5, 0), 25.0); t.local_coords = false; n.add_child(t); var l := OmniLight3D.new(); l.light_color = Color("50ff9a"); l.light_energy = 1.6; l.omni_range = 3.2; n.add_child(l); return n
	var b := MeshInstance3D.new(); var c := CapsuleMesh.new(); c.radius = 0.022 if kind == "bullet" else 0.012; c.height = 0.62 if kind == "bullet" else 0.34; b.mesh = c; var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.albedo_color = Color(3.0, 2.0, 0.9); b.material_override = mt; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return b
static func _aim(b: Node3D, v: Vector3) -> void: var y := v.normalized(); var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized(); b.global_basis = Basis(x, y, x.cross(y))
@rpc("authority", "call_local", "reliable") func _bend(k: int, p: Vector3, v: Vector3, by: int, aim: int) -> void:
	if not here(): return
	_sparks(p, 24, Color(3.6, 2.8, 1.5)); var s := _spot(p, 0.8); Snd.at("d_parry", s, 2.0, 1.25); if k in _bul and is_instance_valid(_bul[k][0]): _bul[k][0].global_position = p; _bul[k][1] = v; _bul[k][2] = 0.0; _bul[k][4] = aim; _aim(_bul[k][0], v)
	if by == Net.me(): ui.blow(0, by, "bend", 0)
@rpc("authority", "call_local", "reliable") func _poof(k: int, p: Vector3, kind: int, on_: int, g: Vector3) -> void:
	if k in _bul and is_instance_valid(_bul[k][0]):
		var b: Node3D = _bul[k][0]
		if here() and _bul[k][3] in ["arrow", "axe"] and kind != 1: _stick(b, p, g, on_, _bul[k][3])
		else: b.queue_free()
	_bul.erase(k); if not here(): return
	if kind == 3:
		var s := _spot(p, 1.4); Snd.at("d_boom", s, 2.0, randf_range(0.92, 1.08)); s.add_child(Gfx.burst(Gfx.bits(26, 0.6, Vector3.ONE * 0.1, Vector3.UP, 3.0, Vector2.ONE * 0.34, Color(0.4, 2.4, 1.0), "flame", Vector3.ZERO, 180.0))); s.add_child(Gfx.burst(Gfx.bits(10, 1.1, Vector3.ONE * 0.1, Vector3.UP, 1.2, Vector2.ONE * 0.7, Color(0.25, 0.75, 0.45, 0.35), "smoke", Vector3(0, 0.3, 0), 120.0))); Gfx.flash(s, Color("50ff9a"), 5.0, 6.0, 0.35, 0.0); Gfx.ring(s, 1.4, Color(0.5, 2.2, 1.0), 0.4, 0.05); _jolt(p, 0.45); return
	if kind: _sparks(p, 12, Color(3.0, 2.0, 0.9)); var s := _spot(p, 0.6); Snd.at("d_block" if kind == 1 else "knock", s, -4.0, 1.5)
func _stick(b: Node3D, p: Vector3, g: Vector3, on_: int, kind: String) -> void:   # стрела и топор остаются там, куда попали
	var v := body(on_); _aim(b, g); b.global_position = p - g * (0.50 if kind == "arrow" else 0.40); Snd.at("d_stick", b, 0.0, randf_range(0.9, 1.1)); var sec := 6.0 if kind == "arrow" else 0.45
	if v and rig(on_) and kind == "arrow": b.reparent(rig(on_)._on(v.body, Animal.HEAD if p.y - v.position.y > 0.62 else Animal.SPINE)); FightRig._lay(b, 2)
	get_tree().create_timer(sec).timeout.connect(func() -> void: if is_instance_valid(b): b.queue_free())
@rpc("authority", "call_local", "unreliable") func _splat(from: Vector3, v: Vector3) -> void:   # помидор с трибуны
	if not here(): return
	var o := Kit.kart("c_dtomato"); arena().add_child(o); o.position = from; var t := 0.0; Snd.at("whoosh", o, -10.0, 1.6)
	while t < 3.0:
		await get_tree().physics_frame; if not is_instance_valid(o) or not here(): return
		var d := get_physics_process_delta_time(); t += d; v.y -= 11.0 * d; var to := o.position + v * d; var q := PhysicsRayQueryParameters3D.create(o.position, to, 1); var h := o.get_world_3d().direct_space_state.intersect_ray(q); var f := near_line(o.position, to, 0, 0.32); o.rotate_x(9.0 * d)
		if f or h:
			var at: Vector3 = f[1] if f else h.position; o.queue_free(); var s := _spot(at, 7.0); Snd.at("d_splat", s, 0.0, randf_range(0.9, 1.15)); if f and f[0] == Net.me() and not watching(): ui.splat()
			s.add_child(_puff(20, 0.7, Color(0.95, 0.12, 0.05), "dot", 2.8, 0.08, -8.0, Vector3.UP))
			if h: var m := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 0.16; c.bottom_radius = 0.20; c.height = 0.016; m.mesh = c; var mt := StandardMaterial3D.new(); mt.albedo_color = Color(0.72, 0.07, 0.04); mt.roughness = 0.25; m.material_override = mt; s.add_child(m); _aim(m, h.normal)
			return
		o.position = to
	if is_instance_valid(o): o.queue_free()
func arrived() -> void:
	folk = {}; for id: int in play.players: folk[id] = play.players[id]
	_came.rpc_id(1); _kit.rpc_id(1, kit); if on(): _was = phase; _enter(phase); _dress()
	if phase in ["fight", "end"]: _folk_in(); var s := _seat(play.players.size()); play.me().place(s[0], s[1]); play.me().home = s[0]
	ui.refresh()
func leave() -> void:
	_clear(); for id: int in folk.keys(): if is_instance_valid(folk[id]): _plain(folk[id])
	folk = {}; _was = "off"; _old = {}; _music = ""; _bul = {}; vit = {}
func _plain(p: Player) -> void: p.strafe = false; p.side = 0.0; p.lens = 0.0; p.lock_third = false; p.lock_first = false; p.eye = 0.86; p.rate = 1.0; p.push = Vector3.ZERO; p.hop = true; p.frozen = false; p.pace = Vector2(Player.WALK, Player.RUN); p.wish = Vector2.ZERO
func _clear() -> void:
	for id: int in rigs.keys(): var p := body(id); if p: rigs[id].remove(p.body)
	rigs = {}; _worn = {}; for id: int in folk.keys(): if id < 0 and is_instance_valid(folk[id]): folk[id].queue_free()
	folk = {}; for id: int in play.players: folk[id] = play.players[id]
func _seat(i: int) -> Array: return ArenaPlace.seat(i) if map() == 0 else ArenaMaps.seat(map(), i)
func _stage() -> void:   # построить ту карту, которую выбрал хозяин
	if not here() or arena().map == map(): return
	arena().build(map()); for id: int in folk: if is_instance_valid(folk[id]) and (folk[id].mine or id < 0): folk[id].place(ArenaMaps.spots(map())[4] + Vector3(randf_range(-1.2, 1.2), 0.15, 0), ArenaMaps.face(ArenaMaps.spots(map())[4]))
	_music = ""; _tune(ArenaMaps.BED[map()])
func _enter(ph: String) -> void:
	for id: int in folk.keys(): if not is_instance_valid(folk[id]): folk.erase(id); rigs.erase(id); _worn.erase(id)
	_buf = []; _heavy = false; _dn = -1.0; _kn = {}; _up = {}; tgt = 0; ammo = mag() if "kit" in pub else 6; cool = 0.0; _shake = 0.0; _eye_on = 0; if ph in ["pick", "wait", "over"]: _sweep_up(); _worn = {}
	_stage(); var a := arena(); a.fire_r = 99.0
	for k: int in _bul: if is_instance_valid(_bul[k][0]): _bul[k][0].queue_free()
	_bul = {}
	match ph:
		"wait": _clear(); for id: int in folk: _plain(folk[id]); folk[id].lit = false; if folk[id].mine and Vector2(folk[id].position.x, folk[id].position.z).length() > (14.6 if map() == 0 else 0.0): folk[id].place(ArenaMaps.spots(map())[5 if map() == 1 else 4] + Vector3(randf_range(-1.5, 1.5), 0.1, 0), 0.0)
		"pick":
			if int(pub.bout) == 1: _clear()
			_folk_in()
			var k := 0; var ids := folk.keys(); ids.sort()
			for id: int in ids:
				var p: Player = folk[id]; p.visible = true; p.pose = ""; _plain(p); p.hop = false; vit[id] = [100.0, 100.0]; if id in rigs: rigs[id].move = ""
				if id in pub.where: p.place(pub.where[id][0], pub.where[id][1]); p.home = pub.where[id][0]; p.pitch = -0.08
				else: var s := _seat(k); k += 1; p.place(s[0], s[1]); p.home = s[0]; p.pitch = -0.24
			if play.me(): play.me().cam.current = true
			if int(pub.bout) == 1: _speak("a_go%d" % (int(pub.round) % 2)); a.roar(0.9, 3.0); Snd.play("d_cheer", -5.0)
			else: _speak("a_n%d" % (int(pub.bout) % 3))
		"fight": Snd.play("d_gong", -2.0); Snd.play("v_nfight", 1.0); a.roar(1.0, 2.0)
		"end":
			Snd.play("d_cheer", 0.0); a.roar(1.0, 5.0); for id: int in pub.fit: if not dead(id) and id in rigs and (int(pub.opt.mode) == 2 and team(id) == pub.res.win or int(pub.opt.mode) != 2 and id == pub.res.win): rigs[id].play("win")
	_tune(["m_duel", "m_duel2", "m_duel3"][(int(pub.get("bout", 1)) + int(pub.get("round", 0)) - 1) % 3] if ph in ["fight", "end"] else "m_result" if ph == "over" else ArenaMaps.BED[map()])
func _sole(p: Vector3) -> String: return "step" if map() != 0 or p.length() < 4.6 or p.y > 1.0 else "soft"
func _tune(n: String) -> void: if _music != n: _music = n; Snd.music(n, -15.0 if n in ArenaMaps.BED else -11.0, 0.6 if n.begins_with("m_duel") else 1.4)
func _dress() -> void:   # оружие и доспехи тем, кто на песке
	if phase == "over" or not "kit" in pub: return
	for id: int in folk.keys():
		var p := body(id); if p == null: continue
		var arm: bool = id in pub.kit and (phase == "wait" or fit(id) or (id != Net.me())); var sig: String = str(pub.kit[id], team(id)) if arm else ""
		if sig == _worn.get(id, ""): continue
		_worn[id] = sig; if id in rigs: rigs[id].remove(p.body); rigs.erase(id)
		if arm: FightRig.soft(p.body); var r := FightRig.new(); r.dress(p.body, pub.kit[id][0], pub.kit[id][1], SHIRT[team(id)] if team(id) >= 0 else Color.TRANSPARENT); rigs[id] = r; for q: String in lost(id): r.lose(p.body, q, false)
func hint() -> String: return ""
func choose(k: Array) -> void: kit = k.duplicate(); _kit.rpc_id(1, kit); ui.refresh(true)
# ---------- движение тех, кого двигаем здесь ----------
func _drive_all(d: float) -> void:
	for id: int in folk.keys():
		var p := body(id); var r := rig(id); if p == null or not p.sim: continue
		if r == null or not (live(id) or phase == "wait"): p.push = Vector3.ZERO; p.rate = 0.0 if phase in ["pick", "fight", "end"] else 1.0; continue
		var q := r.spec(); var f := Basis(Vector3.UP, p.body.rotation.y); var w := r.w; var v := Vector3.ZERO; var k: float = Moves.PACE[w] * Moves.FEET[r.armor]
		if r.stop > 0.0: v = Vector3(0.001, 0, 0)
		elif "go" in q and r.t < q.d * 0.9:
			v = f * r.dir * q.go * lerpf(1.15, 0.35, r.t / q.d) * (0.92 if r.armor == 2 else 1.0)
		elif "push" in q and r.t > q.push[0] and r.t < q.push[1]:
			v = f * Vector3(0, 0, -q.push[2]); for o: int in folk: if o != id and body(o) and live(o): var g := body(o).position - p.position; g.y = 0.0; if g.length() < 0.95 and g.normalized().dot(f * Vector3.FORWARD) > 0.5: v = Vector3(0.001, 0, 0)
		if id in _kn: _kn[id][1] -= d; v = _kn[id][0]; if _kn[id][1] <= 0.0: _kn.erase(id)
		p.push = v; p.rate = k * (0.52 if r.move == "" and (r.block or (r.aim and _up.get(id, false))) else 1.0 if r.move == "" else 0.7 if r.move == "shot" else 0.5 if r.move == "reload" else 0.0 if r.move in ["die", "down", "guardbreak", "win"] else 0.18)
		if r.charge: p.rate = k * 0.35
		var lg := legs(id); p.rate *= [0.34, 0.62, 1.0][lg]; p.pace = Vector2(3.0, 5.0 if lg == 2 else 3.0)
		if not r.move in ["roll", "down", "die"]:   # бойцы не проходят друг сквозь друга
			for o: int in folk: if o != id and body(o) and (live(o) or phase == "wait"): var g := p.position - body(o).position; g.y = 0.0; var l := g.length(); if l < 0.58 and l > 0.001: p.position += g / l * (0.58 - l) * 0.35
func _input(e: InputEvent) -> void:
	if not here() or play.me() == null or play.me().bot or e.is_echo() or play.stopped(): return
	if e.is_action_pressed("drop") and phase != "over": ui.panel = not ui.panel; ui.refresh(true); get_viewport().set_input_as_handled(); return
	if ui.busy() or play.wheel.visible: return
	var r := rig(Net.me()); var ok: bool = r != null and (phase == "wait" or (phase == "fight" and live(Net.me()))); var used := true
	if watching():
		if (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_MIDDLE and e.pressed) or e.is_action_pressed("map"): _next_eye(); get_viewport().set_input_as_handled()
		elif e.is_action_pressed("hit"): (_next_eye() if fit(Net.me()) else _toss())
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_MIDDLE and e.pressed and ok: tgt = _pick_t(tgt)
	elif e.is_action_pressed("map") and ok:
		_auto = tgt == 0; tgt = _pick_t(0) if _auto else 0
	elif e.is_action_pressed("hit"):
		if ok and has_gun(Net.me()) and r.w == "bow":
			_pull = ammo > 0 and r.move != "reload"; (_want("reload") if ammo <= 0 else Snd.at("d_draw", play.me(), -6.0))
		elif ok and has_gun(Net.me()): _raise = 1.4; _trig = true; _fire()   # из огнестрела стреляет обычный удар, прицел по желанию
		elif ok and able(Net.me(), "l"): _dn = 0.0; _want("l")
		elif ok: _want("kick")
	elif e.is_action_released("hit"):
		if _pull: _pull = false; if ok and r.w == "bow" and r.draw > 0.12: _fire()
		_trig = false; _dn = -1.0; if _heavy: _heavy = false; if r: r.charge = false; _let.rpc_id(1)
		used = false
	elif not ok: used = false
	elif e.is_action_pressed("sab") and r.w == "axes" and able(Net.me(), "toss"): _want("toss", -play.me().cam.global_basis.z)
	elif e.is_action_pressed("sab"):
		_want("l" if has_gun(Net.me()) and able(Net.me(), "l") else "kick")   # с ружьём в лапах: приклад или кинжал
	elif e.is_action_pressed("use"): _want("trick")
	elif e.is_action_pressed("report") and has_gun(Net.me()) and ammo < mag(): _want("reload")
	elif e.is_action_pressed("jump"):
		var w := Input.get_vector("left", "right", "fwd", "back"); _want("roll" if w.length() > 0.2 else "step", Vector3(w.x, 0, w.y).normalized() if w.length() > 0.2 else Vector3.BACK)
	elif e.is_action_pressed("duck"):
		var w := Input.get_vector("left", "right", "fwd", "back"); _want("step", Vector3(w.x, 0, w.y).normalized() if w.length() > 0.2 else Vector3.BACK)
	else: used = false
	if used: get_viewport().set_input_as_handled()
func _want(m: String, dir := Vector3.FORWARD) -> void: _buf = [m, dir, 0.30]; _try()
func _try() -> void:   # начать приём, как только тело освободится
	if _buf.is_empty(): return
	var r := rig(Net.me()); var m: String = _buf[0]; if r == null: _buf = []; return
	if m == "trick": m = r_trick(); if cool > 0.0: _buf = []; ui.no(); return
	if m == "l": var q := r.spec(); m = q.next if r.move.begins_with("l") and r.move != "lunge" and q.get("next", "") != "" else "l1"
	if not able(Net.me(), m): _buf = []; ui.no(); return
	if not can(r.w, r.move, r.t, m): return
	var v: Array = vit.get(Net.me(), [100.0, 100.0]); var sp := Moves.get_move(r.w, m); if v[1] < need(m): _buf = []; ui.no(); return
	var dir: Vector3 = _buf[1]; _buf = []; v[1] = maxf(0.0, v[1] - sp.get("st", 0)); vit[Net.me()] = v; if sp.get("st", 0) > 0: _st_t = 0.5
	r.play(m, 0.0, dir); _noise(play.me(), r.w, m); if m == "h": r.charge = true; _heavy = true
	if m == "reload": get_tree().create_timer(sp.d).timeout.connect(func() -> void: if rig(Net.me()) == r and r.move in ["reload", ""] and has_gun(Net.me()): ammo = mag(); _am_t = 0.6)
	if m in Moves.TRICKS: cool = Moves.TRICK_COOL
	_do.rpc_id(1, m, dir)
func r_trick() -> String: return pub.kit.get(Net.me(), kit)[2]
func _fire() -> void:
	var r := rig(Net.me()); var m := play.me(); if r == null or not has_gun(Net.me()) or not can(r.w, r.move, r.t, "shot"): return
	var G: Dictionary = Moves.GUN[r.w]; var pw := maxf(0.2, r.draw) if r.w == "bow" else 1.0
	if ammo <= 0: Snd.play("click", -6.0, 0.7); _want("reload"); return
	ammo -= 1; _am_t = 0.6; var c := m.cam.global_position; var f := -m.cam.global_basis.z; var to := c + f * 40.0; var h := m.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(c, to, 1)); if h: to = h.position
	var n := near_line(c + f * 0.2, to, Net.me(), 0.34); if n: to = n[1]
	if not _up.get(Net.me(), false) and not G.get("kind", "") in ["arrow", "pellet", "skull"]: to += (m.cam.global_basis.x * randf_range(-1, 1) + m.cam.global_basis.y * randf_range(-1, 1)) * c.distance_to(to) * 0.018   # от бедра пули разлетаются
	var from := m.position + Vector3(0, 0.58, 0); r.play("shot"); _shake = maxf(_shake, {"arrow": 0.06, "pellet": 0.62, "skull": 0.16}.get(G.get("kind", ""), 0.16 if G.auto else 0.3)); m.pitch += {"arrow": 0.004, "pellet": 0.07, "skull": 0.012}.get(G.get("kind", ""), 0.010 if G.auto else 0.03); m.yaw += randf_range(-0.008, 0.008); _shoot.rpc_id(1, (to - from).normalized() * pw)
func _toss() -> void:
	if _tomc > 0.0: return
	_tomc = 0.7; var c := play.me().cam; var a := _spec if _spec and _spec.current else c; var from := play.me().position + Vector3(0, 1.3, 0); var f := -a.global_basis.z; var to := a.global_position + f * 30.0; var h := play.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a.global_position, to, 1)); if h: to = h.position
	var n := near_line(a.global_position, to, 0, 0.45); if n: to = n[1]
	var tt := maxf(0.35, from.distance_to(to) / 15.0); _tom.rpc_id(1, from + (to - from).normalized() * 0.8, (to - from) / tt + Vector3(0, 5.5 * tt, 0))
var _spec: Camera3D          # зритель смотрит со стороны
var _eye_on := 0
var _trig := false
var _pull := false           # тяну тетиву
var _raise := 0.0            # после выстрела ствол ещё поднят
func _next_eye() -> void: var l: Array = pub.fit.filter(func(i: int) -> bool: return live(i) and body(i) != null); if l: _eye_on = l[(l.find(_eye_on) + 1) % l.size()]
func _look_on(d: float) -> void:
	var m := play.me()
	if not watching(): if _spec: _spec.queue_free(); _spec = null; m.cam.current = true
	if not watching(): return
	if body(_eye_on) == null or not (live(_eye_on) or phase == "end"): _next_eye()
	if _spec == null: _spec = Camera3D.new(); _spec.fov = 62; _spec.attributes = m.cam.attributes; _spec.far = m.cam.far; play.add_child(_spec); _spec.global_transform = m.cam.global_transform; _spec.current = true
	if not _spec.current: _spec.current = true   # новый раунд возвращал камеру в глаза
	var o := body(_eye_on); if o == null: o = m
	var at := o.global_position + Vector3(0, 0.75, 0); var w := at + Basis(Vector3.UP, m.yaw) * Basis(Vector3.RIGHT, clampf(m.pitch - 0.18, -1.2, 0.15)) * Vector3(0, 0.1, 2.9); var q := play.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at, w, 1)); if q: w = q.position.lerp(at, 0.12)
	_spec.global_position = _spec.global_position.lerp(w, 1.0 - exp(-9.0 * d)); if _spec.global_position.distance_to(at) > 0.1: _spec.look_at(at)
func _pick_t(was: int) -> int:   # на кого смотреть: ближе к середине экрана и к нам
	var m := play.me(); var best := 0; var bl := 1e9; var f := Basis(Vector3.UP, m.yaw) * Vector3.FORWARD
	for id: int in folk:
		var p := body(id); if p == null or id == Net.me() or id == was or not foes(Net.me(), id) or not (live(id) or phase == "wait"): continue
		var g := p.position - m.position; g.y = 0.0; var c := g.length() * (1.6 - g.normalized().dot(f)); if c < bl: bl = c; best = id
	return best if best or was == 0 else was
func _process(d: float) -> void:
	var hi: float = -196.0 if here() else -120.0; if play._sub and play._sub.offset_top != hi: play._sub.offset_top = hi; play._sub.offset_bottom = hi + 50.0   # слова клоуна выше подсказок
	if not here(): return
	if phase == "fight": tm += d
	if not multiplayer.is_server(): left = maxf(0.0, left - d)
	if phase == "pick": Snd.count("pick", left, 3, false)
	elif phase == "fight" and left > 0.0: Snd.count("duel", left)
	var a := arena(); a.clock = tm if phase in ["fight", "end"] else 0.0 if phase == "pick" else -1.0; a.fire_r = ring_at(tm) if phase == "fight" and not back() else 99.0; a.hill.visible = int(pub.get("opt", opt).mode) == 4 and phase in ["pick", "fight"]; if a.hill.visible: (a.hill.material_override as ShaderMaterial).set_shader_parameter("power", 0.35 if not pub.get("king", 0) else 0.9);
	_tomc = maxf(0.0, _tomc - d); _st_t = maxf(0.0, _st_t - d); _am_t = maxf(0.0, _am_t - d); cool = maxf(0.0, cool - d)
	a.clown.pose = play.clown.pose; a.clown.talk = play.clown.talk; a.clown.vow = play.clown.vow; a.clown.target_evil = play.clown.target_evil
	for k: int in _bul.keys():
		var q: Array = _bul[k]; q[2] += d
		if not is_instance_valid(q[0]): _bul.erase(k)
		elif q[2] > 3.4: q[0].queue_free(); _bul.erase(k)
		else:
			var Q: Dictionary = Moves.SHOT[q[3]]; if "turn" in Q: q[1] = steer(q[1], q[0].global_position, q[4], Q.turn, d)
			q[1].y -= float(Q.g) * d; q[0].global_position += q[1] * d
			if q[3] == "axe": q[0].rotate_object_local(Vector3.BACK, -19.0 * d)
			elif q[3] in ["arrow", "skull"]: _aim(q[0], q[1])
	for id: int in folk.keys():
		var p := body(id); var r := rig(id); if p == null: continue
		if p.puppet or not p.mine: p.tag(false)
		if r == null: continue
		var g: bool = _up.get(id, false) and not dead(id); r.block = g and not r.w in Moves.GUN and has_blade(id); r.aim = (g or (id == Net.me() and _raise > 0.0)) and has_gun(id) and r.move in ["", "shot"]; r.hip = not g; r.fp = p.mine and p.lock_first and p.body.first_person and not watching(); r.pitch = p.pitch; r.vel = Basis(Vector3.UP, p.body.rotation.y).inverse() * p.velocity; r.shown = not (p.mine and p.body.first_person) or r.fp
		if r.fp and not is_instance_valid(r.eyes): r.eyes = FightHands.new(p.body, r); p.cam.add_child(r.eyes)
	_mine(d)
func _mine(d: float) -> void:
	var m := play.me(); if m == null or m.cam == null: return
	var w_ := watching(); _look_on(d)
	var r := rig(Net.me()); var ok: bool = r != null and (phase == "wait" or (phase == "fight" and live(Net.me()))); var stop := ui.busy() or play.stopped()
	m.frozen = stop or phase in ["over"] or (phase in ["pick", "end"] and not w_); m.lock_first = not w_ and phase != "over"; m.lock_third = not m.lock_first; m.lens = 0.0 if not r else 56.0 if r.aim and _up.get(Net.me(), false) else 82.0; m.eye = 0.74 if not r else 0.34 if r.move == "down" else 0.52 if r.move == "roll" else 0.58 if legs(Net.me()) == 0 else 0.74; m.hop = false; m.lit = false
	if not m.bot and DisplayServer.window_is_focused(): var want := Input.MOUSE_MODE_VISIBLE if stop else Input.MOUSE_MODE_CAPTURED; if Input.mouse_mode != want: Input.mouse_mode = want
	if tgt and (body(tgt) == null or not (live(tgt) or phase == "wait")): tgt = _pick_t(0)
	if r:
		var g: bool = ok and not stop and not m.bot and Input.is_action_pressed("block")
		if r.w == "bow": _pull = _pull and ok and not stop and has_gun(Net.me()) and (r.move == "" or r.move == "shot"); g = _pull
		if m.bot: g = _up.get(Net.me(), false)
		if g != _up.get(Net.me(), false): _up[Net.me()] = g; _hold.rpc_id(1, g)
		if _buf: _buf[2] -= d; _try(); if _buf and _buf[2] <= 0.0: _buf = []
		if _dn >= 0.0 and ok: _dn += d; if _dn > 0.15 and not _heavy and r.move.begins_with("l") and r.move != "lunge" and r.t < r.spec().a[0]: _buf = ["h", Vector3.FORWARD, 0.05]; _try()
		var run: bool = not m.bot and Input.is_action_pressed("run") and r.move == "" and not g and Vector2(m.velocity.x, m.velocity.z).length() > 1.0; m.strafe = not run
		if phase == "fight" and tgt == 0 and _auto: tgt = _pick_t(0)
		if tgt and body(tgt) and ok and not r.aim and not m.bot:
			var v := body(tgt).position - m.position; m.yaw = lerp_angle(m.yaw, atan2(-v.x, -v.z), 1.0 - exp(-(5.0 if v.length() > 1.0 else 2.5) * d)); m.pitch = lerpf(m.pitch, atan2(-0.16, maxf(0.6, v.length())), 1.0 - exp(-4.0 * d))
		_raise = maxf(0.0, _raise - d)
		if _trig and ok and not stop and has_gun(Net.me()) and Moves.GUN[r.w].auto: _raise = 1.4; _fire()
	else: m.strafe = false; m.side = 0.0
	_shake = move_toward(_shake, 0.0, d * 2.4); var s := _shake * _shake * 0.10; m.cam.h_offset = randf_range(-s, s); m.cam.v_offset = randf_range(-s, s)
var _auto := false           # взгляд сам держится на противнике
