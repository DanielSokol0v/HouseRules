class_name Tact extends Node
# режим «ТАКТИКА»: правила раунда, деньги, попадания, Сердце. Всё важное решает хозяин комнаты; своё управление в tact_me.gd, вид и звук в tact_fx.gd, гранаты в nades.gd, экран в tact_ui.gd, боты в tact_brain.gd
const SIDE := ["Чёрная Гильдия", "Орден Стражей"]
const OPTS := [["map", "Карта", [0, 1, 2, 3, 4, 5]], ["goal", "Побед до", [0, 5, 7, 10, 13]], ["fill", "Добить ботами до", [0, 2, 4, 6, 8, 10, 12]], ["skill", "Боты", [0, 1, 2]]]
const FREEZE := 15.0
const BUY_ON := 20.0         # сколько ещё можно докупать после начала
const PLANT := 4.0
const DEFUSE := 7.0
const NEAR := 1.5            # откуда достают до Сердца
const FUSE := 40.0
const WAVE := [30.0, 45.0]   # взрывная волна: докуда и как быстро
const START := 800
const TOP := 16000
const NAMES := ["Гвоздь", "Кочерга", "Шуруп", "Наждак", "Дядя Стёпа", "Табурет", "Кактус", "Скрепыш", "Валенок", "Плинтус", "Холодец", "Сухарь"]
var play: PlayHall
var me_: TactMe
var fx: TactFx
var nades: Nades
var ui: TactUI
var brain: TactBrain
var phase := "off"           # off wait buy live end over
var pub := {}
var opt := {"map": 5, "goal": 0, "fill": 0, "skill": 1}
var left := 0.0
var clock := 0.0            # часы хозяина: идут вместе с игрой
var folk := {}
var rigs := {}
var hp := {}                 # id -> [здоровье, броня, шлем]
var my := {}                 # моё снаряжение, как его видит хозяин
var S := {}                  # только у хозяина
var came := {}
var _was := ""
var log_ := {}
func _ready() -> void:
	name = "Tact"; fx = TactFx.new(); fx.name = "Fx"; fx.g = self; add_child(fx); nades = Nades.new(); nades.name = "Nades"; nades.g = self; add_child(nades); me_ = TactMe.new(); me_.g = self; add_child(me_); brain = TactBrain.new(); brain.g = self; add_child(brain); ui = TactUI.new(); ui.g = self; play.hud.add_child(ui)
func on() -> bool: return phase != "off"
func here() -> bool: return on() and play.place != null and play.place.id == "tact"
func map() -> TactPlace: return play.place as TactPlace
func body(id: int) -> Player: return folk[id] if id in folk and is_instance_valid(folk[id]) else null
func rig(id: int) -> GunRig: return rigs.get(id)
func who(id: int) -> Array: return pub.get("names", {}).get(id, [Net.players[id].name, Net.players[id].kind] if id in Net.players else ["Кто-то", "rat"])
func side(id: int) -> int: return pub.get("team", {}).get(id, -1)   # 0 Гильдия (нападает), 1 Орден
func alive(id: int) -> bool: return id in pub.get("alive", [])
func crew(s: int) -> Array: return pub.get("team", {}).keys().filter(func(i: int) -> bool: return pub.team[i] == s)
func foes(a: int, b: int) -> bool: return a != b and side(a) != side(b)
func goal() -> int: return int(pub.opt.goal) if int(pub.opt.goal) > 0 else 13 if pub.team.size() >= 8 else 7
func long_() -> float: return 110.0 if pub.team.size() >= 6 else 95.0
func bomb() -> Dictionary: return pub.get("bomb", {"st": ""})
func live_or_wait() -> bool: return phase == "wait" or alive(Net.me())
func planted() -> bool: return bomb().st == "planted"
func can_buy(id: int) -> bool: return phase == "wait" or (alive(id) and side(id) >= 0 and (phase == "buy" or (phase == "live" and pub.get("open", false))) and body(id) != null and map().in_buy(side(id), body(id).position))
func _by() -> int: var s := multiplayer.get_remote_sender_id(); return s if s else 1
func _all(m: StringName, a := []) -> void:
	for id: int in Net.here.keys(): if id in Net.players: callv("rpc_id", [id, m] + a)
func _to(id: int, m: StringName, a := []) -> void: if id > 0 and id in Net.players and id in Net.here: callv("rpc_id", [id, m] + a)
func _push(t := -1.0) -> void:
	if t >= 0.0: left = t
	pub.t = left; _all(&"_got", [phase, pub])
# ---------- хозяин: лобби и команды
func opening() -> void:
	phase = "wait"; S = {"f": {}, "h": {}, "lag": {}, "pt": 0.0, "it": 0}; pub = {"opt": opt, "came": came.keys(), "team": {}, "names": {}, "map": "range", "round": 0, "alive": []}; brain.stop(); _push(0.0)
func close() -> void: phase = "off"; came = {}; pub = {}; S = {}; brain.stop(); _push(0.0)
func set_opt(k: String, v: int) -> void: if multiplayer.is_server() and phase == "wait": opt[k] = v; pub.opt = opt; _push()
func ready_all() -> bool: return Net.players.keys().all(func(i: int) -> bool: return i in pub.get("came", []) and side(i) >= 0)
func fits(id: int, t: int) -> bool:   # можно ли ему в эту команду: разница не больше одного
	var n := [0, 0]
	for o: int in pub.team: if o != id: n[pub.team[o]] += 1
	return n[t] < 6 and n[t] + 1 - n[1 - t] <= 1
func enough() -> bool: return ready_all() and pub.team.size() > 0 and (int(opt.fill) > 1 or (crew(0).size() > 0 and crew(1).size() > 0))
func start() -> void:
	if not multiplayer.is_server() or not phase in ["wait", "over"] or not here() or not enough(): return
	var bn := NAMES.duplicate(); bn.shuffle(); var kinds := Animal.KINDS.duplicate(); kinds.shuffle(); pub.names = {}; pub.bots = []
	for id: int in pub.team: pub.names[id] = [Net.players[id].name, Net.players[id].kind]; kinds.erase(Net.players[id].kind)
	var i := 0
	while pub.team.size() < int(opt.fill): i += 1; var t := 0 if crew(0).size() <= crew(1).size() else 1; pub.team[-i] = t; pub.names[-i] = [bn[i % 12], kinds[i % maxi(1, kinds.size())]]; pub.bots.append(-i)
	var m := int(opt.map); pub.merge({"opt": opt.duplicate(), "map": TactPlace.MAPS[m if m < 5 else randi() % 5], "score": [0, 0], "round": 0, "half": 0, "lose": [0, 0], "cash": {}, "kd": {}, "item": {}, "res": {}, "bomb": {"st": ""}, "hist": []}, true); S.f = {}
	if not FileAccess.file_exists("res://art/tact/%s.json" % pub.map): pub.map = "ash"
	for id: int in pub.team: pub.cash[id] = START; pub.kd[id] = {"k": 0, "d": 0, "a": 0, "dmg": 0, "mvp": 0}; S.f[id] = _fresh(id)
	S.stat = {"win": [0, 0], "time": [], "why": {}, "gun": {}, "nade": {}}; _next()
func _fresh(id: int) -> Dictionary: return {"id": id, "hp": 100.0, "vest": 0.0, "helm": false, "kit": false, "inv": {2: {"k": "nut", "mag": 15, "res": 60}}, "nades": [], "heart": false, "cur": "nut", "act": "", "want": false, "at": 0.0, "idx": 0.0, "last": 0.0, "next": 0.0, "n": 0, "by": {}, "burn": 0.0, "hold": 0.0, "pick": 0.0, "paid": {}}
func _even() -> void:   # после ухода игроков снова не больше одного разницы: первыми переходят боты, потом те, кто пришёл позже
	for guard in 12:
		var a := crew(0); var b := crew(1); if absi(a.size() - b.size()) <= 1: return
		var big := a if a.size() > b.size() else b; var bots: Array = big.filter(func(i: int) -> bool: return i < 0)
		if bots: _drop_bot(bots[0])
		else: var id: int = big[-1]; pub.team[id] = 1 - side(id); S.f[id] = _fresh(id); _to(id, &"_nope", ["Вас перевели в другую команду, чтобы было поровну"])
func _drop_bot(id: int) -> void: pub.team.erase(id); pub.bots.erase(id); S.f.erase(id); pub.alive.erase(id)
func gone(id: int) -> void:
	came.erase(id); if not on() or S.is_empty(): return
	pub.came = came.keys(); if alive(id) and phase in ["buy", "live", "end"]: _kill(id, 0, "", "", false)
	pub.team.erase(id); S.f.erase(id); pub.get("cash", {}).erase(id); S.h.erase(id)
	if phase in ["buy", "live", "end"] and not pub.team.keys().any(func(i: int) -> bool: return i > 0): opening(); return
	_push()
# ---------- хозяин: раунды
func _next() -> void:
	if phase == "off": return
	var g := goal(); var played: int = pub.score[0] + pub.score[1]
	if pub.score.max() >= g: _over(); return
	if pub.half == 0 and played == g - 1 and played > 0:   # смена сторон
		pub.half = 1; for id: int in pub.team: pub.team[id] = 1 - pub.team[id]
		pub.score = [pub.score[1], pub.score[0]]; pub.lose = [0, 0]; for id: int in pub.team: pub.cash[id] = START; S.f[id] = _fresh(id)
		pub.swap = true
	else: pub.swap = false
	_even(); if crew(0).is_empty() or crew(1).is_empty(): _over(); return
	pub.round += 1; pub.res = {}; pub.item = {}; pub.alive = pub.team.keys(); pub.bomb = {"st": "held", "by": 0, "p": Vector3.ZERO, "t": 0.0, "site": ""}; pub.open = true; pub.where = {}; nades.wipe.rpc()
	for s in 2:
		var l := crew(s); l.shuffle(); for i in l.size(): pub.where[l[i]] = map().spot(s, i) if map().map == pub.map else [Vector3(0, 60 + i, 0), 0.0]
	for id: int in pub.team:
		var f: Dictionary = S.f.get(id, _fresh(id)); if f.hp <= 0.0: f = _fresh(id)
		f.merge({"hp": 100.0, "act": "", "want": false, "at": 0.0, "idx": 0.0, "heart": false, "by": {}, "burn": 0.0, "hold": 0.0, "rk": 0, "rd": 0}, true); S.f[id] = f; if not id in pub.cash: pub.cash[id] = START; pub.kd[id] = {"k": 0, "d": 0, "a": 0, "dmg": 0, "mvp": 0}
		for s: int in f.inv: _full(f.inv[s])
		f.cur = _best(f)
	var g_ := crew(0); var hum: Array = g_.filter(func(i: int) -> bool: return i > 0); var h: int = (hum if hum and randf() < 0.7 else g_).pick_random(); S.f[h].heart = true; pub.bomb.by = h
	S.h = {}; S.erase("wave"); phase = "buy"; S.t0 = clock; for id: int in S.f: S.f[id].paid = {}
	_hands(); _push(FREEZE); for id: int in pub.team: _give(id); _vit(id)
	brain.round_()
func _full(q: Dictionary) -> void: var a: Dictionary = Guns.ALL[q.k]; q.mag = a.mag; q.res = a.res
func _best(f: Dictionary) -> String: return f.inv[1].k if 1 in f.inv else f.inv[2].k if 2 in f.inv else "knife"
func _hands() -> void: pub.hands = {}; pub.gear = {}; for id: int in S.f: pub.hands[id] = S.f[id].cur; pub.gear[id] = [S.f[id].vest > 0.0, S.f[id].helm, S.f[id].kit, S.f[id].inv.get(1, {}).get("k", ""), S.f[id].inv.get(2, {}).get("k", "")]
func _give(id: int) -> void:   # рассказать игроку, что у него есть
	if id in S.f: var f: Dictionary = S.f[id]; _to(id, &"_inv", [{"inv": f.inv, "nades": f.nades, "heart": f.heart, "kit": f.kit, "cur": f.cur, "paid": f.paid}])
func _vit(id: int) -> void: if id in S.f: _all(&"_hp", [id, [ceilf(S.f[id].hp), ceilf(S.f[id].vest), S.f[id].helm]])
func _pay(id: int, n: int, why := "") -> void: if id in pub.cash: pub.cash[id] = clampi(pub.cash[id] + n, 0, TOP); if why != "": _to(id, &"_cash", [n, why])
func _end(win: int, why: String, star := 0) -> void:
	if phase != "live" and phase != "buy": return
	phase = "end"; pub.score[win] += 1; pub.open = false; var lose := 1 - win; pub.lose[win] = maxi(0, pub.lose[win] - 1); var ln: int = 1400 + 500 * mini(3, pub.lose[lose]); pub.lose[lose] += 1
	for id: int in pub.team:
		if side(id) == win:
			_pay(id, 3250 if why in ["kill", "time"] else 3500, "победа")
		else: _pay(id, ln if not (why == "time" and alive(id)) else 0, "поражение")
	if win == 1 and bomb().get("site", "") != "": for id: int in crew(0): _pay(id, 800, "Сердце было заведено")
	if star == 0: var b := -1; for id: int in crew(win): var v: int = S.f[id].get("rk", 0) * 100 + S.f[id].get("rd", 0); if v > b: b = v; star = id
	if star in pub.kd: pub.kd[star].mvp += 1
	pub.res = {"win": win, "why": why, "star": star}; pub.hist.append([win, why]); S.stat.win[win] += 1; S.stat.time.append(clock - S.t0); S.stat.why[why] = S.stat.why.get(why, 0) + 1
	for id: int in S.f: S.f[id].rk = 0; S.f[id].rd = 0
	print("РАУНД ", pub.round, " ", pub.map, " ", SIDE[win], " ", why, " счёт ", pub.score, " ", snappedf(S.stat.time[-1], 0.1), " с"); _push(5.0)
func _over() -> void:
	phase = "over"; brain.stop(); var w: int = 0 if pub.score[0] > pub.score[1] else 1 if pub.score[1] > pub.score[0] else -1; pub.res = {"win": w, "why": "match", "star": 0}; print("МАТЧ ", pub.map, " ", pub.score, " ", JSON.stringify(S.stat)); _push(45.0)
func _physics_process(d: float) -> void: if here() and multiplayer.is_server() and S: _serve(d)
func _serve(d: float) -> void:
	clock += d
	S.pt -= d; if S.pt <= 0.0: S.pt = 1.0; for id: int in Net.here: if id != 1 and id in Net.players: _ping.rpc_id(id, Time.get_ticks_msec())
	var now := clock; left -= d
	match phase:
		"buy": if left <= 0.0: phase = "live"; S.t0 = clock; S.open = BUY_ON; _push(long_())
		"end": if left <= 0.0: _next(); return
		"over": if left <= 0.0: play.move_all("hall"); return
	if not phase in ["buy", "live", "end"]: return
	for id: int in S.f:   # помним, где кто был: выстрел сверяем с тем, что видел стрелок
		var p := body(id); if p == null: continue
		if not id in S.h: S.h[id] = []
		var l: Array = S.h[id]; l.append([now, p.position, p.body.rotation.y, p.low_walk]); while l.size() > 2 and l[0][0] < now - 0.45: l.pop_front()
	for id: int in S.f.keys(): if id in S.f and alive(id): _tick(S.f[id], d)
	if "wave" in S: _roll(d)
	if phase != "live": return
	if pub.open: S.open -= d; if S.open <= 0.0: pub.open = false; _push()
	var b := bomb()
	if b.st == "planted":
		b.t -= d; if b.t <= 0.0: _blast(); return
	elif left <= 0.0: _end(1, "time"); return
	_wipe()
func _wipe() -> void:
	if phase != "live": return
	var a := [0, 0]; for id: int in pub.alive: a[side(id)] += 1
	if a[1] == 0: _end(0, "kill")
	elif a[0] == 0 and not planted(): _end(1, "kill")
func _tick(f: Dictionary, d: float) -> void:
	var id: int = f.id; f.idx = Guns.cool(f.cur, f.idx, d) if Guns.is_gun(f.cur) and clock - f.last > float(Guns.ALL[f.cur].gap) * 1.15 else f.idx; f.pick = maxf(0.0, f.pick - d); var p := body(id); if p == null: return
	if f.want and not f.act in ["plant", "defuse"]: _begin(f)   # держит клавишу: начнёт, как только остановится и встанет рядом
	if f.act != "":
		f.at -= d
		if f.act in ["plant", "defuse"]:
			if (f.act == "plant" and not _can_plant(id, true)) or (f.act == "defuse" and not _can_defuse(id, true)): _halt(id)
			elif f.at <= 0.0: (_set_heart(id) if f.act == "plant" else _calm_heart(id))
		elif f.at <= 0.0: _done(f)
	if f.pick <= 0.0 and phase != "end" and not f.act in ["plant", "defuse"]:   # подобрать то, на что наступил
		for k: int in pub.item.keys(): if k in pub.item and p.position.distance_to(pub.item[k].p) < 0.75 and _takes(f, pub.item[k].k): _pick(id, k); break
	if bomb().st == "ground" and side(id) == 0 and p.position.distance_to(bomb().p) < 0.8: f.heart = true; pub.bomb = {"st": "held", "by": id, "p": Vector3.ZERO, "t": 0.0, "site": ""}; _give(id); _all(&"_event", ["heart_up", id, p.position]); _push()
func _done(f: Dictionary) -> void:
	var a: String = f.act; f.act = ""
	if a != "reload": return
	var q: Dictionary = f.inv.get(Guns.slot(f.cur), {}); if q.is_empty(): return
	var w: Dictionary = Guns.ALL[q.k]; var n: int = mini(1 if w.get("shells", false) else int(w.mag) - q.mag, q.res); q.mag += n; q.res -= n; _give(f.id)
	if w.get("shells", false) and q.mag < int(w.mag) and q.res > 0: f.act = "reload"; f.at = w.rl; _all(&"_anim", [f.id, "reload", float(w.rl)])
func _takes(f: Dictionary, k: String) -> bool: return (k == "kit" and side(f.id) == 1 and not f.kit) or (k in Guns.ALL and Guns.slot(k) in [1, 2] and not Guns.slot(k) in f.inv)
func _lay_item(k: String, q: Dictionary, p: Vector3, v: Vector3) -> void: S.it += 1; var at := nades.settle(p + Vector3(0, 0.5, 0), v); pub.item[S.it] = {"k": k, "q": q, "p": at}; _all(&"_item", [S.it, pub.item[S.it], p + Vector3(0, 0.5, 0), v])
func _pick(id: int, k: int) -> void:
	var f: Dictionary = S.f[id]; var it: Dictionary = pub.item[k]; pub.item.erase(k); _all(&"_noitem", [k, id])
	if it.k == "kit": f.kit = true
	else: var s := Guns.slot(it.k); if s in f.inv: _lay_item(f.inv[s].k, f.inv[s], body(id).position, Basis(Vector3.UP, body(id).yaw) * Vector3(0, 1, -1.5))
	if it.k != "kit": var s := Guns.slot(it.k); f.inv[s] = it.q; if s == 1 or Guns.slot(f.cur) == s: _take(f, it.k)
	_hands(); _give(id); _push()
func _take(f: Dictionary, k: String) -> void: f.cur = k; f.act = "draw"; f.at = float(Guns.ALL[k].get("draw", 0.4)); f.idx = 0.0; pub.hands[f.id] = k; _all(&"_hold", [f.id, k])
func _halt(id: int) -> void: var f: Dictionary = S.f[id]; if f.act in ["plant", "defuse"]: f.act = ""; _all(&"_anim", [id, "", 0.0])
func _still(id: int) -> bool: var p := body(id); return p != null and not p._air and Vector2(p.velocity.x, p.velocity.z).length() < 1.2
func _can_plant(id: int, on_ := false) -> bool: return phase == "live" and alive(id) and S.f[id].heart and (on_ or _still(id)) and map().in_site(body(id).position) != ""
func at_heart(p: Vector3, far := NEAR) -> bool: var v: Vector3 = p - bomb().p; return planted() and Vector2(v.x, v.z).length() < far and absf(v.y) < 1.4
func _can_defuse(id: int, on_ := false) -> bool: return phase == "live" and alive(id) and side(id) == 1 and (on_ or _still(id)) and at_heart(body(id).position, NEAR + 0.5)
func _set_heart(id: int) -> void:
	var f: Dictionary = S.f[id]; f.act = ""; f.heart = false; var p := body(id); var at := nades.settle(p.position + Basis(Vector3.UP, p.body.rotation.y) * Vector3(0, 0.4, -0.35), Vector3.ZERO); pub.bomb = {"st": "planted", "by": id, "p": at, "t": FUSE, "site": map().in_site(p.position)}
	_pay(id, 300, "Сердце заведено"); _take(f, _best(f)); _give(id); _all(&"_event", ["planted", id, at]); _push()
func _calm_heart(id: int) -> void: S.f[id].act = ""; pub.bomb.st = "calm"; _pay(id, 300, "Сердце остановлено"); _all(&"_event", ["calm", id, bomb().p]); _all(&"_anim", [id, "", 0.0]); _end(1, "calm", id)
func _blast() -> void:
	var at: Vector3 = bomb().p; pub.bomb.st = "gone"; _all(&"_event", ["blast", bomb().by, at])
	_end(0, "blast", bomb().by); S.wave = {"by": bomb().by, "at": at, "r": 0.0, "hit": {}}
static func blow(l: float) -> float: return 500.0 * exp(-l * l / 200.0) if l < WAVE[0] else 0.0   # как в Counter-Strike: до 18 метров насмерть, дальше ранит, стены не спасают
func _roll(d: float) -> void:   # волна идёт от Сердца, достаёт каждого по очереди
	var w: Dictionary = S.wave; w.r += WAVE[1] * d
	for id: int in pub.alive.duplicate():
		var p := body(id); if p == null or id in w.hit: continue
		var v: Vector3 = p.position - w.at; if v.length() > w.r: continue
		w.hit[id] = true; if v.length() < WAVE[0]: _hurt(w.by, id, blow(v.length()), 0.0, "heart", "b", p.position + Vector3(0, .5, 0), v.normalized(), false, true)
	if w.r > WAVE[0]: S.erase("wave")
# ---------- хозяин: урон
func at_time(id: int, t: float) -> Array:   # где он был в этот миг
	var l: Array = S.h.get(id, []); if l.is_empty(): return []
	for i in range(l.size() - 1, 0, -1): if l[i - 1][0] <= t: var u: float = clampf((t - l[i - 1][0]) / maxf(0.0001, l[i][0] - l[i - 1][0]), 0.0, 1.0); return [t, (l[i - 1][1] as Vector3).lerp(l[i][1], u), lerp_angle(l[i - 1][2], l[i][2], u), l[i][3]]
	return l[0]
func shoot(id: int, k: String, from: Vector3, yaw: float, pitch: float, idx: float, sp: float, n: int, zoom: int) -> bool:   # выстрел у хозяина: проверка и попадания
	if not phase in ["live", "end"] or not alive(id) or not id in S.f: return false
	var f: Dictionary = S.f[id]; var p := body(id); var now := clock; if p == null or f.cur != k or not Guns.is_gun(k): return false
	var q: Dictionary = f.inv.get(Guns.slot(k), {}); var w: Dictionary = Guns.ALL[k]; if q.is_empty() or q.k != k or q.mag <= 0: return false
	if f.act == "draw" and f.at > 0.15 or (f.act == "reload" and not w.get("shells", false)) or f.act in ["plant", "defuse"] or now < f.next - 0.16: return false
	if f.act != "": f.act = ""
	f.next = maxf(now, f.next) + float(w.gap); f.last = now; q.mag -= 1; f.idx = clampf(idx, f.idx - 1.6, f.idx + 1.6); var eye := p.position + Vector3(0, p.eye * (0.62 if p.low_walk else 1.0), 0); if from.distance_to(eye) > 1.3: from = eye
	sp = maxf(sp, 0.55 * Guns.spread(k, f.idx, Vector2(p.velocity.x, p.velocity.z).length() * 0.8, false, p.low_walk, zoom)); var lag: float = clampf(S.lag.get(id, 0.0), 0.0, 0.25) if id > 1 else 0.0; var hits := {}; var space := play.get_world_3d().direct_space_state
	for dir in Guns.dirs(k, yaw, pitch, f.idx, sp, id, n):
		var far := 0.0; var got := false
		for s: Array in Guns.ray(space, k, from, dir)[0]:
			var best := []; var bo := 0
			for o: int in pub.alive:
				if o == id or not foes(id, o): continue
				var h := at_time(o, now - lag); if h.is_empty(): continue
				var z := Guns.zone(s[0], s[1], h[1], h[2], h[3]); if z and (best.is_empty() or z[2] < best[2]): best = z; bo = o
			if best:
				var hm := Guns.harm(k, best[0], far + best[2], S.f[bo].vest, S.f[bo].helm); var e: Array = hits.get(bo, [0.0, 0.0, "", best[1], dir, s[2] < 0.99]); e[0] += hm[0] * s[2]; e[1] += hm[1] * s[2]; if e[2] != "h": e[2] = best[0]; e[3] = best[1]
				hits[bo] = e; got = true; break
			far += (s[0] as Vector3).distance_to(s[1])
		if got: continue
	f.idx += 1.0; S.stat.gun[k] = S.stat.gun.get(k, 0) + 1
	brain.heard(id, p.position, 34.0)
	for o: int in Net.here: if o != id and o in Net.players: _bang.rpc_id(o, id, k, from, yaw, pitch, f.idx - 1.0, sp, n)
	for o: int in hits: var e: Array = hits[o]; _hurt(id, o, e[0], e[1], k, e[2], e[3], e[4], e[5])
	if q.mag <= 0 and q.res > 0 and id < 0: reload(id)
	return true
func stab(id: int, heavy: bool, yaw: float) -> void:
	if not phase in ["live", "end"] or not alive(id) or S.f[id].cur != "knife": return
	var f: Dictionary = S.f[id]; var now := clock; if now < f.next - 0.1: return
	f.next = now + (0.9 if heavy else 0.42); var p := body(id); var fw := Basis(Vector3.UP, yaw) * Vector3.FORWARD; var lag: float = clampf(S.lag.get(id, 0.0), 0.0, 0.25) if id > 1 else 0.0; _all(&"_anim", [id, "stab" if heavy else "knife", 0.8 if heavy else 0.42]); var best := 0; var bl := 1.25
	for o: int in pub.alive:
		if not foes(id, o): continue
		var h := at_time(o, now - lag); if h.is_empty(): continue
		var v: Vector3 = h[1] - p.position; if absf(v.y) > 1.1: continue
		v.y = 0.0; var l := v.length(); if l < bl and (l < 0.5 or v.normalized().dot(fw) > 0.6): bl = l; best = o
	if best == 0: return
	var h := at_time(best, now - lag); var back: bool = (Basis(Vector3.UP, h[2]) * Vector3.FORWARD).dot(fw) > 0.45; var dm := (190.0 if back else 58.0) if heavy else (85.0 if back else 34.0); var ap := 0.85 if S.f[best].vest > 0.0 else 1.0; _hurt(id, best, dm * ap, dm * (1.0 - ap) * 0.5, "knife", "b", h[1] + Vector3(0, .5, 0) - fw * .15, fw, false)
func _hurt(a: int, b: int, dm: float, eat: float, k: String, z: String, at: Vector3, dir: Vector3, wall := false, own := false) -> void:
	if not alive(b) or not b in S.f or (not own and a != b and not foes(a, b)): return
	var f: Dictionary = S.f[b]; f.vest = maxf(0.0, f.vest - eat); if f.vest <= 0.0: f.helm = false
	dm = minf(dm, f.hp); f.hp -= dm; if a != b and a in S.f and foes(a, b): f.by[a] = f.by.get(a, 0.0) + dm; pub.kd[a].dmg += int(dm); S.f[a].rd = S.f[a].get("rd", 0) + int(dm)
	log_["%s %s" % [k, z]] = log_.get("%s %s" % [k, z], 0) + 1; if f.hp < 0.5: f.hp = 0.0
	_all(&"_hit", [a, b, roundi(dm), z, at, dir, k]); _vit(b); if b < 0: brain.felt(b, a)
	if f.hp <= 0.0: _kill(b, a, k, z, wall)
func _kill(id: int, by: int, k: String, z: String, wall: bool) -> void:
	if not alive(id): return
	pub.alive.erase(id); var f: Dictionary = S.f[id]; f.hp = 0.0; f.act = ""; pub.kd[id].d += 1; var p := body(id); var at := p.position if p else Vector3.ZERO; var help := 0
	if by in pub.kd and by != id and foes(by, id): pub.kd[by].k += 1; S.f[by].rk = S.f[by].get("rk", 0) + 1; _pay(by, int(Guns.ALL.get(k, {}).get("pay", 300)), "")
	for o: int in f.by: if o != by and f.by[o] > 40.0 and o in pub.kd and foes(o, id): help = o
	if help: pub.kd[help].a += 1; _pay(help, 100, "")
	var v := Basis(Vector3.UP, p.yaw if p else 0.0) * Vector3(0, 0.5, -1.2); if k == "heart" and "wave" in S: v = (at - S.wave.at).normalized() * 5.0 + Vector3(0, 3, 0)   # вещи уносит волной
	# падает лучшее оружие, набор и Сердце
	if 1 in f.inv: _lay_item(f.inv[1].k, f.inv[1], at, v)
	elif 2 in f.inv and f.inv[2].k != "nut": _lay_item(f.inv[2].k, f.inv[2], at, v)
	if f.kit: _lay_item("kit", {}, at, -v)
	if f.heart: _loose_heart(id, at)
	f.inv = {}; f.nades = []; f.paid = {}; f.kit = false; f.vest = 0.0; _all(&"_dead", [id, by, k, z, wall, help]); _push(); if phase == "live": _wipe()
func _loose_heart(id: int, at: Vector3) -> void: S.f[id].heart = false; pub.bomb = {"st": "ground", "by": id, "p": nades.settle(at + Vector3(0, .5, 0), Vector3(randf_range(-1, 1), 1, randf_range(-1, 1))), "t": 0.0, "site": ""}; _all(&"_event", ["heart_down", id, pub.bomb.p])
func reload(id: int) -> void:
	if not id in S.f or not alive(id): return
	var f: Dictionary = S.f[id]; var q: Dictionary = f.inv.get(Guns.slot(f.cur), {}) if Guns.is_gun(f.cur) else {}; if q.is_empty() or f.act != "" or q.res <= 0 or q.mag >= int(Guns.ALL[f.cur].mag): return
	f.act = "reload"; f.at = Guns.ALL[f.cur].rl; _all(&"_anim", [id, "reload", float(f.at)])
func swap(id: int, k: String) -> void:
	if not id in S.f or not alive(id): return
	var f: Dictionary = S.f[id]; var ok: bool = k == "knife" or (k == "heart" and f.heart) or k in f.nades or f.inv.get(Guns.slot(k), {}).get("k", "") == k; if ok and f.cur != k and not f.act in ["plant", "defuse"]: _take(f, k)
func buy(id: int, k: String) -> String:   # пусто: куплено
	if not id in S.f or not can_buy(id) or phase == "wait": return "Лавка закрыта"
	var f: Dictionary = S.f[id]; var c: int = Guns.GEAR[k].cost if k in Guns.GEAR else Guns.ALL[k].cost if k in Guns.ALL else 0; if c <= 0: return "Нет такого"
	if k == "helm" and f.vest >= 100.0: c = 350
	if k == "vest" and f.vest >= 100.0 or k == "helm" and f.helm and f.vest >= 100.0 or k == "kit" and (f.kit or side(id) != 1): return "Уже есть" if k != "kit" or f.kit else "Только для Ордена"
	if k in Guns.NADES and (f.nades.size() >= 4 or f.nades.count(k) >= (2 if k == "flash" else 1)): return "Больше не унести"
	if k in Guns.ALL and Guns.slot(k) in [1, 2] and f.inv.get(Guns.slot(k), {}).get("k", "") == k: return "Уже в лапах"
	if pub.cash[id] < c: return "Не хватает %d" % (c - pub.cash[id])
	pub.cash[id] -= c
	if k == "vest" or k == "helm": f.paid[k] = [c, f.vest, f.helm]   # что вернуть, если передумает
	else: f.paid[k] = [int(f.paid.get(k, [0])[0]) + c]
	if k == "vest": f.vest = 100.0
	elif k == "helm": f.vest = 100.0; f.helm = true
	elif k == "kit": f.kit = true
	elif k in Guns.NADES: f.nades.append(k)
	else:
		var s := Guns.slot(k); if s in f.inv: f.paid.erase(f.inv[s].k)
		if s in f.inv and f.inv[s].k != "nut" and body(id): _lay_item(f.inv[s].k, f.inv[s], body(id).position, Vector3(randf_range(-1, 1), 1, randf_range(-1, 1)))
		f.inv[s] = {"k": k, "mag": Guns.ALL[k].mag, "res": Guns.ALL[k].res}; f.pick = 1.5; _take(f, k)
	_vit(id); _hands(); _give(id); _all(&"_bought", [id, k]); _push(); return ""
func refund(id: int, k: String) -> String:   # вернуть купленное в этом раунде, пока не тронуто
	if not id in S.f or not can_buy(id) or phase == "wait": return "Лавка закрыта"
	var f: Dictionary = S.f[id]; if not k in f.paid: return "Вернуть можно только то, что куплено в этом раунде"
	var c: int = f.paid[k][0]
	match k:
		"vest", "helm":
			if f.vest < 100.0: return "Броня уже побита"
			if k == "vest" and "helm" in f.paid: refund(id, "helm"); if not "vest" in f.paid: return ""
			f.vest = f.paid[k][1]; f.helm = f.paid[k][2]
		"kit": f.kit = false
		_:
			if k in Guns.NADES:
				if not k in f.nades: return "Уже потрачено"
				c = int(Guns.ALL[k].cost if k in Guns.ALL else Guns.GEAR[k].cost); f.nades.erase(k); f.paid[k][0] -= c
			else:
				var s := Guns.slot(k); var q: Dictionary = f.inv.get(s, {}); if q.get("k", "") != k or q.mag < int(Guns.ALL[k].mag) or q.res < int(Guns.ALL[k].res): return "Из него уже стреляли"
				f.inv.erase(s); if s == 2: f.inv[2] = {"k": "nut", "mag": Guns.ALL.nut.mag, "res": Guns.ALL.nut.res}
			if f.act in ["reload", "draw"]: f.act = ""
			if f.cur == k and not k in f.nades: _take(f, _best(f))
	if not k in Guns.NADES or f.paid[k][0] <= 0: f.paid.erase(k)
	pub.cash[id] += c; _vit(id); _hands(); _give(id); _all(&"_sold", [id, k, c]); _push(); return ""
@rpc("any_peer", "call_local", "reliable") func _sell(k: String) -> void: if multiplayer.is_server(): var e := refund(_by(), k); if e: _nope.rpc_id(_by(), e)
@rpc("authority", "call_local", "reliable") func _sold(id: int, k: String, c: int) -> void: ui.sold(id, k, c)
func toss(id: int, k: String, from: Vector3, v: Vector3) -> void:
	if not phase in ["live"] or not alive(id) or not k in S.f[id].nades: return
	var f: Dictionary = S.f[id]; if from.distance_to(body(id).position + Vector3(0, .8, 0)) > 1.6: return
	f.nades.erase(k); f.paid.erase(k); S.it += 1; S.stat.nade[k] = S.stat.nade.get(k, 0) + 1; _all(&"_fly", [S.it, k, id, from, v.limit_length(17.0)]); _give(id)
	_take(f, k if k in f.nades else _best(f)); _hands(); _give(id)
func popped(k: String, by: int, at: Vector3) -> void:   # граната сработала у хозяина
	if k == "frag":
		for o: int in pub.alive.duplicate():
			var p := body(o); if p == null or (o != by and not foes(by, o)): continue
			var c := p.position + Vector3(0, .5, 0); var l := c.distance_to(at); if l > 5.2 or not nades.sees(at + Vector3(0, .15, 0), c): continue
			var dm := 105.0 * pow(1.0 - l / 5.2, 1.15); var ap := 0.6 if S.f[o].vest > 0.0 else 1.0; _hurt(by, o, dm * ap, dm * 0.2, "frag", "b", c, (c - at).normalized())
	elif k == "flash":
		for o: int in pub.alive: if o < 0: brain.blind(o, at)
func burn(by: int, at: Vector3, r: float, d: float) -> void:   # огонь под лапами
	for o: int in pub.alive.duplicate():
		var p := body(o); if p == null or (o != by and not foes(by, o)) or absf(p.position.y - at.y) > 0.9 or Vector2(p.position.x - at.x, p.position.z - at.z).length() > r: continue
		var f: Dictionary = S.f[o]; f.burn += d; if f.burn >= 0.25: f.burn = 0.0; _hurt(by, o, 9.0, 0.0, "fire", "l", p.position + Vector3(0, .2, 0), Vector3.UP)
# ---------- просьбы игроков
@rpc("any_peer", "call_local", "reliable") func _came() -> void:
	if not multiplayer.is_server() or not on(): return
	var id := _by(); came[id] = true; pub.came = came.keys()
	if phase in ["buy", "live", "end"] and side(id) < 0 and id in Net.players:   # пришёл посреди матча: место в меньшей команде, до следующего раунда смотрит
		var t := 0 if crew(0).size() < crew(1).size() or (crew(0).size() == crew(1).size() and randf() < 0.5) else 1; var bots: Array = crew(t).filter(func(i: int) -> bool: return i < 0)
		if bots and pub.team.size() >= int(pub.opt.fill):
			if S.f.get(bots[0], {}).get("heart", false) and body(bots[0]): _loose_heart(bots[0], body(bots[0]).position)
			_drop_bot(bots[0])
		pub.team[id] = t; pub.names[id] = [Net.players[id].name, Net.players[id].kind]; pub.cash[id] = maxi(START, 2000 if int(pub.round) > 2 else START); pub.kd[id] = {"k": 0, "d": 0, "a": 0, "dmg": 0, "mvp": 0}; S.f[id] = _fresh(id); S.f[id].hp = 0.0
		_to(id, &"_nope", ["Раунд уже идёт. Вы вступите в бой со следующего"]); _wipe()
	_push()
@rpc("any_peer", "call_local", "reliable") func _team(t: int) -> void:   # заявки идут по одной, поэтому двое разом равновесие не сломают
	if not multiplayer.is_server() or not t in [0, 1]: return
	var id := _by(); if side(id) >= 0 and phase != "wait": _nope.rpc_id(id, "Сторону меняют между матчами"); return
	if side(id) == t: return
	if not fits(id, t): _nope.rpc_id(id, "Там уже перевес, идите к соседям"); return
	pub.team[id] = t; if phase != "wait": pub.names[id] = [Net.players[id].name, Net.players[id].kind]; pub.cash[id] = START; pub.kd[id] = {"k": 0, "d": 0, "a": 0, "dmg": 0, "mvp": 0}; S.f[id] = _fresh(id); S.f[id].hp = 0.0
	_push()
@rpc("any_peer", "call_local", "unreliable_ordered", 2) func _shot(k: String, from: Vector3, yaw: float, pitch: float, idx: float, sp: float, n: int, zoom: int) -> void: if multiplayer.is_server() and k in Guns.ALL: shoot(_by(), k, from, yaw, pitch, idx, sp, n, zoom)
@rpc("any_peer", "call_local", "reliable") func _stab(heavy: bool, yaw: float) -> void: if multiplayer.is_server(): stab(_by(), heavy, yaw)
@rpc("any_peer", "call_local", "reliable") func _re() -> void: if multiplayer.is_server(): reload(_by())
@rpc("any_peer", "call_local", "reliable") func _sw(k: String) -> void: if multiplayer.is_server() and k in Guns.ALL: swap(_by(), k)
@rpc("any_peer", "call_local", "reliable") func _buy(k: String) -> void: if multiplayer.is_server(): var e := buy(_by(), k); if e: _nope.rpc_id(_by(), e)
@rpc("any_peer", "call_local", "reliable") func _toss(k: String, from: Vector3, v: Vector3) -> void: if multiplayer.is_server(): toss(_by(), k, from, v)
@rpc("any_peer", "call_local", "reliable") func _work(v: bool) -> void: if multiplayer.is_server(): work(_by(), v)
func work(id: int, v: bool) -> void:   # держит «действие»: завести или остановить Сердце
	if not id in S.get("f", {}): return
	var f: Dictionary = S.f[id]
	f.want = v; if v: _begin(f)
	else: _halt(id)
func _begin(f: Dictionary) -> void:
	var id: int = f.id
	if f.act in ["", "draw", "reload"]:
		if _can_plant(id): f.act = "plant"; f.at = PLANT; _all(&"_anim", [id, "plant", PLANT])
		elif _can_defuse(id) and not S.f.values().any(func(q: Dictionary) -> bool: return q.act == "defuse"): f.act = "defuse"; f.at = DEFUSE * (0.5 if f.kit else 1.0); _all(&"_anim", [id, "defuse", float(f.at)])
@rpc("any_peer", "call_local", "reliable") func _drop() -> void:
	var id := _by(); if not multiplayer.is_server() or not alive(id) or not id in S.f: return
	var f: Dictionary = S.f[id]; var p := body(id); var v := Basis(Vector3.UP, p.yaw) * Vector3(0, 1.5, -4.0); f.pick = 1.0
	if f.cur == "heart": S.f[id].heart = false; pub.bomb = {"st": "ground", "by": id, "p": nades.settle(p.position + Vector3(0, .6, 0), v), "t": 0.0, "site": ""}; _all(&"_event", ["heart_down", id, pub.bomb.p])
	elif Guns.is_gun(f.cur): var s := Guns.slot(f.cur); _lay_item(f.cur, f.inv[s], p.position, v); f.paid.erase(f.cur); f.inv.erase(s)
	else: return
	_take(f, _best(f)); _hands(); _give(id); _push()
@rpc("any_peer", "call_local", "reliable") func _grab(k: int) -> void: var id := _by(); if multiplayer.is_server() and alive(id) and k in pub.get("item", {}) and pub.item[k].k != "kit" and body(id).position.distance_to(pub.item[k].p) < 1.8: S.f[id].pick = 1.2; _pick(id, k)
@rpc("any_peer", "call_local", "reliable") func _again() -> void: if multiplayer.is_server() and _by() == 1 and phase == "over": opening()
@rpc("authority", "call_remote", "unreliable") func _ping(t: int) -> void: _pong.rpc_id(1, t)
@rpc("any_peer", "call_remote", "unreliable") func _pong(t: int) -> void: if S: S.lag[_by()] = lerpf(S.lag.get(_by(), 0.06), (Time.get_ticks_msec() - t) / 1000.0, 0.4)
# ---------- у каждого
@rpc("authority", "call_local", "reliable") func _got(ph: String, p: Dictionary) -> void:
	phase = ph; pub = p.duplicate(true) if not multiplayer.is_server() else p; left = p.get("t", 0.0); if not here(): ui.refresh(); return
	var sig := ph + str(pub.get("round", 0)); var fresh := sig != _was; _was = sig
	if map().map != pub.get("map", "range"):
		_was = ""
		if _going: return
		await _travel(pub.map); if here() and map().map == pub.get("map", ""): _got(phase, pub)
		return
	if fresh: _enter(ph)
	var sp := hash([pub.get("round", 0), pub.get("where")])   # с номером раунда: места могли выпасть те же самые. И в бою: кто долго грузил карту, пропустил закупку
	if ph in ["buy", "live"] and sp != _spot: _spot = sp; _place()
	_people(); ui.refresh()
var _going := false
var _spot := 0
func _travel(m: String) -> void:   # вся компания переезжает на карту
	if _going: return
	_going = true; play._flash.color.a = 1.0; await get_tree().process_frame; await get_tree().process_frame; if not here(): _going = false; return
	map().build(m); play.hall.we.environment = map().env; fx.clear(); await get_tree().physics_frame; await get_tree().physics_frame; _going = false
	if multiplayer.is_server() and phase == "buy": for s in 2: var l := crew(s); for i in l.size(): pub.where[l[i]] = map().spot(s, i)
	if multiplayer.is_server() and phase == "buy": left = FREEZE; _push()
	create_tween().tween_property(play._flash, "color:a", 0.0, 0.7)
func _enter(ph: String) -> void:
	match ph:
		"wait": folk = {}; for id: int in play.players: folk[id] = play.players[id]
		"buy", "over": pass
	if ph == "buy": me_.fresh(); fx.round_()
	fx.phase_(ph); ui.phase_(ph)
	for id: int in rigs: if ph in ["buy", "wait"] and rigs[id].move == "die": rigs[id].move = ""
	if ph == "wait": _settle()
var _set := {}
func _place() -> void:
	for id: int in pub.get("where", {}): var p := body(id); if p: p.place(pub.where[id][0], pub.where[id][1]); p.home = pub.where[id][0]; p.pitch = 0.0
func _settle() -> void: for id: int in folk: var p := body(id); if p and p.mine: p.place(Vector3(randf_range(-3, 3), 0.1, randf_range(1.5, 4.0)), 0.0)
func _people() -> void:   # тела, форма и оружие всем, кому положено
	for id: int in folk.keys(): if not is_instance_valid(folk[id]): folk.erase(id); rigs.erase(id); _set.erase(id)
	for id: int in play.players: if not id in folk: folk[id] = play.players[id]
	for id: int in folk.keys(): if id < 0 and not id in pub.get("bots", []): folk[id].queue_free(); folk.erase(id); rigs.erase(id); _set.erase(id)
	for id: int in pub.get("bots", []):
		if id in folk: continue
		var b := Player.make(id, pub.names[id][1], pub.names[id][0]); b.puppet = true; b.name = "Tbot%d" % -id; var w: Array = pub.get("where", {}).get(id, [Vector3(0, -40, 0), 0.0]); b.position = w[0]; b.rotation.y = w[1]; play.add_child(b); b.indoors = false; b.low = -90.0; b.home = w[0]; b.floor_kind = map().sole; folk[id] = b
	for id: int in folk:
		var p := body(id); if p == null: continue
		var s := side(id); var sig := "%d %d" % [s, posmod(id, 3)] if s >= 0 else ""
		p.visible = s >= 0 or phase in ["wait", "over"]; p.floor_kind = map().sole
		if _set.get(id, "-") != sig:
			_set[id] = sig; if id in rigs: rigs[id].remove(p.body); rigs.erase(id)
			if s >= 0: FightRig.soft(p.body); var r := GunRig.new(); r.outfit(p.body, s, posmod(id, 3)); rigs[id] = r
		var r := rig(id); if r == null: continue
		var k: String = pub.get("hands", {}).get(id, "nut") if phase != "wait" else (me_.cur() if id == Net.me() else "nut")
		if id != Net.me() or phase == "wait": r.hold(p.body, k)
		if phase in ["buy", "live", "end"] and s >= 0 and not alive(id) and r.move != "die": r.act("die", 0.01); r.t = 9.0; r.dur = 99.0
@rpc("authority", "call_local", "reliable") func _inv(q: Dictionary) -> void: my = q.duplicate(true); me_.got()
@rpc("authority", "call_local", "reliable") func _hp(id: int, v: Array) -> void: hp[id] = v
@rpc("authority", "call_local", "reliable") func _nope(t: String) -> void: ui.say(t, Color("ff9a80"), 1.6); Snd.play("no", -12.0, 1.4)
@rpc("authority", "call_local", "reliable") func _cash(n: int, why: String) -> void: ui.cash(n, why)
@rpc("authority", "call_local", "reliable") func _hold(id: int, k: String) -> void:
	if "hands" in pub: pub.hands[id] = k
	var r := rig(id); var p := body(id); if r == null or p == null or not here(): return
	if id == Net.me(): me_.held(k); return
	r.hold(p.body, k); fx.draw_(p, k)
@rpc("authority", "call_local", "reliable") func _anim(id: int, m: String, sec: float) -> void:
	var r := rig(id); if r == null or not here(): return
	if m == "":
		if r.move in ["plant", "defuse"]: r.move = ""; r.dur = 1.0
	elif not (id == Net.me() and m in ["reload", "knife", "stab"] and not me_.shells()): r.act(m, sec)
	fx.anim(id, m, sec)
@rpc("authority", "call_local", "unreliable") func _bang(id: int, k: String, from: Vector3, yaw: float, pitch: float, idx: float, sp: float, n: int) -> void: if here() and body(id): fx.shot(id, k, from, Guns.dirs(k, yaw, pitch, idx, sp, id, n))
@rpc("authority", "call_local", "reliable") func _hit(a: int, b: int, dm: int, z: String, at: Vector3, dir: Vector3, k: String) -> void: if here(): fx.hit(a, b, dm, z, at, dir, k); ui.hit(a, b, dm, z, at, k)
@rpc("authority", "call_local", "reliable") func _dead(id: int, by: int, k: String, z: String, wall: bool, help: int) -> void:
	if not here(): return
	if "alive" in pub: pub.alive.erase(id)
	var r := rig(id); var p := body(id); if r and p: var dir: Vector3 = Vector3.BACK if body(by) == null or by == id else (p.position - body(by).position); dir.y = 0.0; dir = Basis(Vector3.UP, p.body.rotation.y).inverse() * dir.normalized(); r.act("die", 99.0, dir); r.dead_piece(); fx.died(id, by, k, z)
	ui.feed(id, by, k, z, wall, help); if id == Net.me(): me_.died(by)
@rpc("authority", "call_local", "reliable") func _event(e: String, id: int, at: Vector3) -> void: if here(): fx.event(e, id, at); ui.event(e, id)
@rpc("authority", "call_local", "reliable") func _item(n: int, q: Dictionary, from: Vector3, v := Vector3.ZERO) -> void: if "item" in pub: pub.item[n] = q; if here(): fx.item(n, q, from, v)
@rpc("authority", "call_local", "reliable") func _noitem(n: int, id: int) -> void: if "item" in pub: pub.item.erase(n); if here(): fx.noitem(n, id)
@rpc("authority", "call_local", "reliable") func _bought(id: int, k: String) -> void: if here(): ui.bought(id, k); if body(id): Snd.at("t_buy", body(id), -8.0, randf_range(0.95, 1.05))
@rpc("authority", "call_local", "reliable") func _fly(n: int, k: String, by: int, from: Vector3, v: Vector3) -> void: if here(): nades.throw_(n, k, by, from, v); if by != Net.me() and rig(by): rig(by).act("throw", 0.45)
@rpc("authority", "call_local", "reliable") func _pop(n: int, k: String, by: int, at: Vector3) -> void: if here(): nades.pop(n, k, by, at)
func arrived() -> void:
	Snd.open_air = true; _spot = 0; folk = {}; _set = {}; _was = ""; for id: int in play.players: folk[id] = play.players[id]
	_came.rpc_id(1); if on(): _got(phase, pub)
	ui.refresh()
func leave() -> void:
	Snd.open_air = false
	fx.clear(); nades.wipe(); me_.quit(); for id: int in rigs.keys(): var p := body(id); if p: rigs[id].remove(p.body)
	for id: int in folk.keys():
		if not is_instance_valid(folk[id]): continue
		if id < 0: folk[id].queue_free()
		else: _plain(folk[id])
	rigs = {}; folk = {}; _set = {}; _was = ""; my = {}; hp = {}
func _plain(p: Player) -> void: p.visible = true; p.strafe = false; p.lens = 0.0; p.lock_first = false; p.lock_third = false; p.eye = 0.86; p.rate = 1.0; p.push = Vector3.ZERO; p.hop = true; p.frozen = false; p.sneak = false; p.low_walk = false; p.leap = 6.0; p.punch = Vector2.ZERO; p.pace = Vector2(Player.WALK, Player.RUN); p.wish = Vector2.ZERO; p.pose = ""; p.quiet = 0.0; p.far_step = 0.0; p.tread = 0.0; p.collision_layer = 2
func _process(d: float) -> void:
	if not here(): return
	if not multiplayer.is_server(): left = maxf(0.0, left - d); if planted(): pub.bomb.t = maxf(0.0, float(pub.bomb.t) - d)
	for id: int in folk.keys():
		var p := body(id); var r := rig(id); if p == null: continue
		if not p.mine: p.tag(phase == "wait" or (side(id) == side(Net.me()) and (alive(id) or phase == "over")), Outfit.COL[side(id)].lightened(0.5) if side(id) >= 0 else Color.WHITE)
		if r == null: continue
		r.pitch = p.pitch; r.vel = Basis(Vector3.UP, p.body.rotation.y).inverse() * p.velocity; r.fp = p.mine and p.body.first_person and not me_.watching(); r.shown = not (p.mine and p.body.first_person) or r.fp; r.walk = p.low_walk
		if p.puppet: p.strafe = true; p.hop = false
		if not p.mine: p.far_step = 34.0; p.tread = 8.0
		if r.fp and not is_instance_valid(r.eyes): r.eyes = GunHands.new(p.body, r); p.cam.add_child(r.eyes)
