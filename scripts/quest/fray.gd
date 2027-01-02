class_name Fray extends Node
# бой «Приключения» по раундам: герои ходят вместе (движение, действие, бонусное, реакция), потом враги по одному. Решает d20: сначала он падает у всех на глазах, потом удар. Считает хозяин, у остальных только показ. Герой обозначен своим номером, враг числом -1-i. Врагами думает fray_mind.gd, мои лапы и прицел в fray_hand.gd
const ENV := {"forest": "Сук над головами давно трещал", "swamp": "Кочка лопнула и окатила всех киселём", "grave": "Старый памятник качнулся и упал", "castle": "Люстра сорвалась с крюка", "cave": "С потолка посыпались камни", "shroom": "Гриб чихнул спорами", "field": "Копна поехала с холма", "snow": "Сошла маленькая, но злая лавина", "crypt": "Крышка гроба упала плашмя", "village": "Бочка покатилась под ноги"}
const LAST := {"guard": 1, "taunt": 1, "smoke": 1, "stun": 1, "sleep": 2, "blind": 1, "cover": 1, "bless": 3, "march": 3, "oath": 3, "aid": 2, "burn": 3, "weak": 2, "soft": 2, "mad": 2, "dodge": 1}   # сколько раундов держится
const ATK := {"smash": -3, "spark": 2, "frost": 2, "aim": 5, "rain": 1, "acid": 3}   # поправка приёма к попаданию
const SURE := ["storm", "lull", "mock", "fire"]   # не промахиваются: кубик решает, насколько сильно вышло
const TURN := 45.0           # сколько думают герои, когда их несколько
const FAR := ["mage", "archer", "cleric", "bard", "alchemist"]
const NEAR_SK := ["smash", "back", "steal", "smite"]
const TOUGH := 0.95
var d: Quest
var mind: FrayMind
var net: Array = []          # где враги: [место, поворот], приходит по сети
var dirty := false
var _w := 0.0
var _next := ""
var _st := 0.0
var _mt := 0.0
var _out := {}               # кто сколько стоит за краем поля
var _n := 0                  # номер боя: по нему гости понимают, что начался новый
var _r: Array = []           # что показали кубики урона: [граней, выпало]
func fresh() -> void: if not multiplayer.is_server(): net = []
func F() -> Dictionary: return d.pub.get("fray", {})
func st(who: int) -> Dictionary: return F().foes[-1 - who].st if who < 0 else F().st.get(who, {})
func foe(who: int) -> Dictionary: return F().foes[-1 - who]
func alive() -> Array: return range(F().foes.size()).filter(func(i: int) -> bool: return F().foes[i].hp > 0)
func ours() -> Array: return F().who.filter(func(i: int) -> bool: return i in d.pub.hero and not d.hero(i).down)
func live() -> bool: return F().get("turn", "") == "live"
func _acts() -> int: return 2 if F().who.size() == 1 else 1   # один в поле: два действия за ход
func side() -> int: return int(F().get("side", 1))   # 1 ходят герои, -1 враги
func ap(id: int) -> Array: return F().get("ap", {}).get(id, [0, 0, 0, true, false])   # действие, бонусное, реакция, ход закончен, добавка за двадцатку уже была
func can(id: int) -> bool: return live() and side() == 1 and d.in_fray(id) and not d.hero(id).down and not st(id).has("stun") and not ap(id)[3]
func cost(what: String, arg := "") -> int: return 2 if what == "dodge" or (what == "def" and side() < 0) else 1 if what in ["def", "aid", "item"] or (what == "sk" and Tale.SKILLS.get(arg, {}).get("to", "") in ["self", "ally", "allies"]) else 0
func pay(id: int, what: String, arg := "") -> bool: return live() and d.in_fray(id) and not d.hero(id).down and not st(id).has("stun") and int(ap(id)[cost(what, arg)]) > 0 and (side() < 0 if cost(what, arg) == 2 else can(id))
func ac_of(to: int) -> int: var f := foe(to); return f.ac - (4 if f.st.has("soft") else 0) + (4 if f.st.has("guard") else 0) - (4 if f.st.has("stun") or f.st.has("sleep") else 0)
func bonus(id: int, k := "") -> int: var s := st(id); return d.aim(id) + int(ATK.get(k, 0)) + (3 if s.has("bless") else 0) + (2 if s.has("oath") else 0) + (4 if s.has("aid") else 0)
func behind(id: int, to: int) -> bool:
	var i := -1 - to; if i >= net.size(): return false
	var v: Vector3 = d.pos(id) - (net[i][0] as Vector3); return absf(angle_difference(atan2(-v.x, -v.z), net[i][1])) > 1.9
func edge_(id: int, to: int, k := "") -> Array:   # [преимущество 1, помеха -1 или 0, почему]: два кубика, берётся лучший или худший
	var up := []; var dn := []; var f := foe(to); var near_: bool = k in NEAR_SK or (k == "" and not d.hero(id).cls in FAR)
	if f.st.has("stun") or f.st.has("sleep"): up.append("враг не двигается")
	if behind(id, to): up.append("со спины")
	if d.pos(id).y - spot_of(to).y > 0.7: up.append("сверху")
	if st(id).has("blind"): dn.append("вы ослеплены")
	if not near_ and near(d.pos(id), 1.7).size() > 0: dn.append("враг вплотную")
	var v := signi(up.size() - dn.size()); return [v, ", ".join(up if v > 0 else dn if v < 0 else [])]
func chance(id: int, to: int, k := "") -> int: var p := clampf((21.0 - (ac_of(to) - bonus(id, k))) / 20.0, 0.05, 0.95); var e: int = edge_(id, to, k)[0]; return roundi(100.0 * (1.0 - (1.0 - p) * (1.0 - p) if e > 0 else p * p if e < 0 else p))
func skills(id: int) -> Array: var h := d.hero(id); return (Tale.CLASSES[h.cls].sk as Array).slice(0, mini(3, h.lvl)) if h else []
func cool(id: int, k: String) -> float: return float(F().get("cd", {}).get(id, {}).get(k, 0.0))
static func fat(k: String) -> float: return (1.0 if Tale.FOES[k].get("boss", false) else 0.35) * float(Tale.FOES[k].s)   # на сколько враг ближе своей середины
func spot_of(w: int) -> Vector3: return d.pos(w) if w > 0 else (mind.B[-1 - w].p as Vector3) if mind and -1 - w < mind.B.size() else (net[-1 - w][0] as Vector3) if -1 - w < net.size() else Vector3(F().foes[-1 - w].p)
func gap(a: int, b: int) -> float: var v := spot_of(a) - spot_of(b); v.y *= 0.4; return v.length() - (fat(foe(b).k) if b < 0 else 0.0)
func reach(id: int, k := "") -> float: return 13.0 if (k != "" and not k in NEAR_SK) or (k == "" and d.hero(id).cls in FAR) else 4.4   # ближний бой: удар с подскоком
func see(a: int, b: int) -> bool:
	var u := Vector3(0, 0.8, 0); var q := PhysicsRayQueryParameters3D.create(spot_of(a) + u, spot_of(b) + u, 1); return d.land().get_world_3d().direct_space_state.intersect_ray(q).is_empty()
func place() -> String:
	var p: Vector3 = F().at.origin; if p.y < -100.0: for D: Dictionary in d.land().plan.deeps: if absf(p.x - D.at.x) < 128.0: return D.th
	var k := Atlas.tile(p); return d.land().plan.tiles[k] if k >= 0 else "forest"
# ---------- сеть ----------
func _fire(e: Dictionary) -> void:
	dirty = true; for id: int in Net.here.keys(): if id in Net.players: _fx.rpc_id(id, e)
@rpc("authority", "call_local", "reliable") func _fx(e: Dictionary) -> void:
	if not d.here(): return
	d.stage.blow(e); if e.get("log", "") != "": d.ui.log_(e.log, Color("ffb8a0") if e.get("by", 1) < 0 else Color("e8e0ff"))
@rpc("authority", "call_remote", "reliable") func _state_(f: Dictionary, H: Dictionary, gold: int) -> void:   # здоровье, метки и перерывы, пять раз в секунду и только если что-то изменилось
	if not d.fighting(): return
	d.pub.fray.merge(f, true); d.pub.gold = gold; for id: int in H: if id in d.pub.hero: var h := d.hero(id); h.hp = H[id][0]; h.down = H[id][1]; h.bag = H[id][2]; h.luck = H[id][3]
	if d.here(): d.stage._fight_on()
@rpc("authority", "call_remote", "unreliable_ordered") func _move(a: PackedFloat32Array) -> void:
	if not d.fighting() or a.size() / 4 < F().foes.size(): return   # хвост прошлого боя
	net.resize(a.size() / 4); for i in net.size(): net[i] = [Vector3(a[i * 4], a[i * 4 + 1], a[i * 4 + 2]), a[i * 4 + 3]]
func _share(dt: float) -> void:
	_mt -= dt; _st -= dt; net.resize(mind.B.size()); for i in net.size(): net[i] = [mind.B[i].p, mind.B[i].yaw]
	var L: Array = Net.here.keys().filter(func(i: int) -> bool: return i != 1 and i in Net.players)
	if _mt <= 0.0 and L:
		_mt = 0.075; var a := PackedFloat32Array(); for q: Array in net: a.append_array([q[0].x, q[0].y, q[0].z, q[1]])
		for id: int in L: _move.rpc_id(id, a)
	if _st <= 0.0 and dirty:
		_st = 0.2; dirty = false; d.stage._fight_on(); if L.is_empty(): return
		var H := {}; for id: int in F().who: if id in d.pub.hero: var h := d.hero(id); H[id] = [h.hp, h.down, h.bag, h.luck]
		var f := F(); var o := {"foes": f.foes, "st": f.st, "cd": f.cd, "turn": f.turn, "env": f.env, "side": f.side, "rd": f.rd, "tl": f.tl, "ap": f.ap}; for id: int in L: _state_.rpc_id(id, o, H, d.pub.gold)
# ---------- кубики ----------
func dice(a: Array) -> int:
	var s := 0; for i in int(a[0]): var n := 1 + randi() % int(a[1]); _r.append([int(a[1]), n]); s += n
	return s
func _cube(e: Dictionary, id: int, k: String) -> float:   # лечение и усиления тоже решает d20: насколько хорошо вышло
	var n := d.d20(id); var b := d.stat(id, k); e.n = n; e.b = b; e.q = "crit" if n == 20 else "fumble" if n == 1 else "ok" if n + b >= 15 else ""; if n == 20: d._count(id, "crit", 1); d.S.stat[id].crit += 1
	return 2.0 if n == 20 else 0.5 if n == 1 else 1.35 if n + b >= 15 else 1.0
func put(s: Dictionary, k: String, m := 1.0) -> void: s[k] = maxi(int(s.get(k, 0)), maxi(1, roundi(LAST[k] * m))); dirty = true
func _name(w: int) -> String: return Tale.FOES[foe(w).k].n if w < 0 else String(d.who(w)[0])
# ---------- начало ----------
func begin(id: int, list: Array, spot: int, after: String, hard: int, boss := false) -> void:
	if d.fighting() or d.phase != "play" or not id in d.pub.hero: return
	var l := d.land(); var p: Vector3 = d.pos(id); var who := [id]
	for o: int in d.crew(): if o != id and not o in d.S.pend and (boss or d.pos(o).distance_to(p) < 10.0): who.append(o)
	var at := Transform3D(Basis(), p); var deep := p.y < -100.0
	if boss and l:
		at = l.arena(l.spots[spot].p if spot >= 0 else p)
	elif l: var c: Vector3 = l.spots[spot].p if spot >= 0 else p + Basis(Vector3.UP, d.play.players[id].yaw) * Vector3(0, 0, -3.5); var v := p - c; at = Transform3D(Basis(Vector3.UP, atan2(v.x, v.z) if Vector2(v.x, v.z).length() > 0.3 else 0.0), c if deep else l.on_land(c))
	var n := who.size(); var lv := 0.0; for o: int in who: lv += d.hero(o).lvl - 1.0
	lv /= n; var df := int(d.pub.opt.diff); var foes: Array = []; var crowd := 0 if n == 1 else roundi(0.4 * (n - 1) + 0.6 * lv)   # толпе героев достаётся крепче
	if boss:
		var k: float = TOUGH * 1.6 * (0.18 + 0.36 * n) * [0.80, 1.25, 1.55][df] * (1.0 + 0.05 * lv); if list[0] != "clown": k *= 1.0 - 0.14 * d.pub.keys.size() - (0.14 if d.flag("weak") else 0.0)
		foes.append(_foe(list[0], k, [-1, 1, 3][df], [-1, 1, 2][df] + crowd))
	else:
		var want := list.size() * (0.30 + 0.35 * n) * (1.0 + 0.15 * hard); var c := clampi(roundi(want), 1, 9); var k: float = TOUGH * clampf(want / c, 0.62, 2.2) * [0.78, 1.25, 1.55][df] * (1.0 + 0.10 * lv)
		for i in c: foes.append(_foe(list[i % list.size()], k, [-1, 1, 3][df] + int(lv / 2.0) + hard, [-1, 1, 2][df] + crowd))
	var S := {}; var C := {}; for o: int in who: S[o] = {}; C[o] = {}; d.S.talk.erase(o); d._to(o, &"_scene", [{}])
	mind = FrayMind.new(); mind.g = self; _out = {}; net = []; var R := 7.2 if deep else 11.0
	_n += 1; d.pub.fray = {"n": _n, "who": who, "foes": foes, "at": at, "turn": "intro", "st": S, "cd": C, "after": after, "spot": spot, "boss": boss, "by": id, "env": 1 + n / 4, "half": false, "R": R, "side": 1, "rd": 0, "tl": 0.0, "ap": {}}; _q = []
	for i in foes.size(): var q: Vector3 = mind.room(at * (Vector3(0, 0, -2.6) if boss else Vector3((i % 3 - (mini(3, foes.size()) - 1) / 2.0) * 1.9, 0, -1.2 - 1.8 * (i / 3)))); foes[i].p = q; mind.born(q, at.basis.get_euler().y + PI)
	if boss:
		var w := {}; for i in n: if d.pos(who[i]).distance_to(at.origin) > R - 1.0: w[who[i]] = [at * Vector3((i % 6 - (mini(6, n) - 1) / 2.0) * 1.3, 0.2, 3.6 + 1.1 * (i / 6)), at.basis.get_euler().y]
		if w: d._all(&"_port", [w, true])
	_w = 3.4 if boss else 1.3; d._say("q_boss" if boss and list[0] != "clown" else ["q_f1", "q_f2", "q_f3"].pick_random(), 0.0 if boss else 25.0); d._push()
func _foe(k: String, hk: float, atk: int, dm: int) -> Dictionary: var t: Dictionary = Tale.FOES[k]; var h := maxi(6, roundi(t.hp * hk)); return {"k": k, "hp": h, "max": h, "atk": t.atk + atk, "ac": t.ac, "dm": dm, "st": {}, "p": Vector3.ZERO}
func boss(id: int, i: int) -> void: begin(id, [Tale.STORIES[d.pub.story].boss], i, "end %s_kill" % d.pub.story, 0, true)
func clown() -> void: begin(d.crew()[0], ["clown"], -1, "clown_win", 0, true)
func join() -> void: _join.rpc_id(1)
@rpc("any_peer", "call_local", "reliable") func _join() -> void:
	var id := d._by(); if multiplayer.is_server() and d.fighting() and F().turn != "end": enter(id)
	if d.in_fray(id) and d.pos(id).distance_to(F().at.origin) > float(F().R): d._all(&"_port", [{id: [mind.room(F().at * Vector3(randf_range(-2, 2), 0.2, float(F().R) * 0.55)), F().at.basis.get_euler().y]}, true])
func enter(id: int) -> void:
	if not id in d.pub.hero or d.in_fray(id) or id in d.S.pend: return
	F().who.append(id); F().st[id] = {}; F().cd[id] = {}; F().ap[id] = [_acts(), 1, 1, false, false] if side() > 0 else [0, 0, 1, true, false]; d.S.talk.erase(id); d._to(id, &"_scene", [{}]); d._push()
func drop(id: int) -> void: F().who.erase(id); F().st.erase(id); F().cd.erase(id); F().ap.erase(id); _out.erase(id)   # вышел из игры или убежал
# ---------- ход времени ----------
func _process(dt: float) -> void:   # у гостей часы хода идут сами, хозяин поправляет
	if d.fighting() and live() and not multiplayer.is_server(): F().tl -= dt
var _q: Array = []           # брошенные кубики: [когда ляжет, кто, что, чем, в кого, сколько выпало]
var _done := 0.0
func _wane(L: Array, K: Array) -> void:
	for s: Dictionary in L:
		for k: String in K:
			if k in s: s[k] -= 1; if s[k] <= 0: s.erase(k)
func _turn(sd: int) -> void:
	var f := F(); f.side = sd; f.tl = TURN if sd > 0 and f.who.size() > 1 else 999.0; _q = []; _done = 0.0; var H: Array = f.st.values(); var E: Array = f.foes.map(func(q: Dictionary) -> Dictionary: return q.st)
	if sd > 0:
		_wane(H, ["guard", "taunt", "smoke", "cover", "dodge", "bless", "march", "oath"]) if f.rd > 0 else null; _wane(E, ["stun", "sleep", "weak", "soft", "mad"]) if f.rd > 0 else null; f.rd += 1
		for id: int in f.who:
			f.ap[id] = [_acts(), 1, 1, false, false]; for k: String in f.cd[id].keys(): f.cd[id][k] -= 1; if f.cd[id][k] <= 0: f.cd[id].erase(k)
	else:
		_wane(H, ["stun", "blind", "aid"]); _wane(E, ["guard"]); for id: int in f.ap: f.ap[id][3] = true
		_burn(); mind.start()
	dirty = true; d._push()
func serve(dt: float) -> void:
	var f := F(); if f.who.is_empty(): _end("flee"); return
	match f.turn:
		"intro":
			_w -= dt; if _w <= 0.0:
				var a := 0; for id: int in f.who: a = maxi(a, d.stat(id, "dex"))
				var x := 1 + randi() % 20; var y := 1 + randi() % 20; var we: bool = f.boss or x + a >= y + 2; f.turn = "live"; f.rd = 0 if we else 1; _turn(1 if we else -1)
				_fire({"by": f.who[0], "act": "", "hits": [], "sk": "", "log": "Инициатива: %d против %d. %s" % [x + a, y + 2, "Вы ходите первыми" if we else "Враги ходят первыми"] if not f.boss else "Хозяин подземелья уступает вам первый ход. Зря"})
		"live":
			if ours().is_empty(): _go("lost", 2.4); return
			_edge(dt); if f != F() or not live(): return
			for q: Array in _q.duplicate():
				q[0] -= dt; if q[0] <= 0.0: _q.erase(q); act(q[1], q[2], q[3], q[4], q[5]); if f != F() or not live(): return
			if f.side > 0:
				f.tl -= dt; var idle := ours().all(func(id: int) -> bool: var p := ap(id); return p[3] or st(id).has("stun") or p[0] + p[1] <= 0); _done = _done + dt if idle and _q.is_empty() else 0.0
				if _done > 1.0 or (f.tl <= 0.0 and _q.is_empty()): _turn(-1)
			elif mind.turn(dt) and f == F() and live(): _turn(1)
		"end": _w -= dt; if _w <= 0.0: _end(_next); return
	if f == F() and d.fighting(): _share(dt)
func _go(n: String, sec: float) -> void: _next = n; _w = sec; F().turn = "end"; d._push()
func _burn() -> void:
	for i: int in alive():
		var q: Dictionary = F().foes[i]; if not q.st.has("burn"): continue
		q.st.burn -= 1; if q.st.burn <= 0: q.st.erase("burn")
		_r = []; var b := {"by": -1 - i, "act": "", "hits": [], "sk": "burn"}; _wound(b, -1 - i, dice([1, 4]) + 1, "burn", 0); _fire(b)
	_check()
func _edge(dt: float) -> void:   # подошёл к полю: в бою. Ушёл за край: бросок ловкости
	var f := F(); var c: Vector3 = f.at.origin
	for id: int in d.crew():
		var p := d.pos(id); var g := Vector2(p.x - c.x, p.z - c.z).length(); if absf(p.y - c.y) > 9.0: g += 50.0
		if not id in f.who:
			if g < float(f.R) + 0.5 and not id in d.S.pend: enter(id)
		elif g > float(f.R) + 3.0 and not d.hero(id).down and not f.boss:
			_out[id] = float(_out.get(id, 0.0)) + dt; if _out[id] > 0.7: _run(id); if f != F() or f.who.is_empty() or not live(): return
		else: _out.erase(id)
func _run(id: int) -> void:
	var n := d.d20(id); var b := d.stat(id, "dex"); var w: String = d.who(id)[0]; var e := {"by": id, "act": "run", "hits": [], "sk": "", "n": n, "b": b, "ac": 9}; _r = []
	if n + b < 9: _harm(e, id, dice([1, 6])); e.log = w + " убегает, но получает на прощание"
	else: e.log = w + " уносит ноги"
	_fire(e); if d.hero(id).down: d.hero(id).down = false; d.hero(id).hp = 1
	drop(id); if F().spot >= 0: d.S.again[F().spot] = d.S.tm + 25.0
	d._push(); if F().who.is_empty(): _go("flee", 0.4)
	elif ours().is_empty(): _go("lost", 2.0)
# ---------- действия героя ----------
func ask(what: String, arg := "", to := 0) -> void: _act.rpc_id(1, what, arg, to)
@rpc("any_peer", "call_local", "reliable") func _act(what: String, arg: String, to: int) -> void: if multiplayer.is_server() and d.fighting(): act(d._by(), what, arg, to)
func act(id: int, what: String, arg: String, to: int, die := 0) -> bool:   # die: кубик уже брошен и показан, осталось ударить
	var f := F()
	if what == "end":
		if can(id) and not _q.any(func(q: Array) -> bool: return q[1] == id): f.ap[id][3] = true; dirty = true
		return true
	if what == "luck":   # переброс за удачу, пока кубик не лёг
		for q: Array in _q: if q[1] == id and d.hero(id).luck > 0: d.hero(id).luck -= 1; _roll(q, true); return true
		return false
	var c := cost(what, arg); if die == 0 and (not pay(id, what, arg) or _q.any(func(q: Array) -> bool: return q[1] == id)): return false
	var L := alive(); if L.is_empty(): return false
	var key := arg if what == "sk" else what; if die == 0 and cool(id, key) > 0.0: return false
	if to < 0 and (-1 - to >= f.foes.size() or foe(to).hp <= 0): if die: f.ap[id][c] += 1; dirty = true   # цель уже добили: действие возвращается
	if to < 0 and (-1 - to >= f.foes.size() or foe(to).hp <= 0): return false
	var h := d.hero(id); var e := {"by": id, "act": "hit", "hits": [], "sk": ""}; var my := st(id); var w: String = d.who(id)[0]; _r = []
	if what in ["hit", "sk"] and (what == "hit" or Tale.SKILLS.get(arg, {}).get("to", "") == "foe" or arg in ["storm", "rain", "lull", "fire"]):
		if to >= 0 or (die == 0 and (gap(id, to) > reach(id, arg) + 0.5 or not see(id, to))): return false
	if die == 0 and what == "lift" and (not (to in f.who and d.hero(to).down) or gap(id, to) > 2.6): return false
	if die == 0 and what == "env" and f.env <= 0: return false
	if die == 0 and what == "sk" and Tale.SKILLS.get(arg, {}).get("to", "") == "down" and not (to in f.who and d.hero(to).down): return false
	if die == 0 and what in ["hit", "sk", "env", "lift"]:   # сначала кубик на глазах у всех, потом удар
		if what == "sk" and not arg in skills(id): return false
		f.ap[id][c] -= 1; dirty = true; var q := [0.0, id, what, arg, to, 0]; _q.append(q); _roll(q); return true
	if die: d.force.push_front(die); e.shown = true
	match what:
		"hit": _blow(e, id, to); e.log = _tell(e, "%s бьёт" % w)
		"dodge": put(my, "dodge"); e.act = "dodge"
		"def":
			var m := _cube(e, id, "con"); put(my, "guard", m); e.act = "guard"; e.log = "%s закрывается (%d%+d)" % [w, e.n, e.b]; if e.n == 20: for i: int in near(d.pos(id), 2.6): _halt(e, -1 - i)
		"aid":
			if to <= 0 or to == id or not to in ours(): return false
			var m := _cube(e, id, "cha"); put(st(to), "aid", m); put(st(to), "cover", m); e.act = "cast"; e.hits.append([to, 0, "aid"]); d._count(id, "help", 1); e.log = "%s прикрывает и подбадривает: %s" % [w, _name(to)]
		"lift":
			if not (to in f.who and d.hero(to).down) or gap(id, to) > 2.6: return false
			var n := d.d20(id); var b := maxi(d.stat(id, "con"), d.stat(id, "int")); e.n = n; e.b = b; e.ac = 9; e.act = "cast"
			if n + b >= 9:
				_rise(e, to, d.most(to) / (2 if n == 20 else 4)); e.log = "%s ставит на ноги: %s" % [w, _name(to)]
			else: e.hits.append([to, 0, "miss"]); e.log = "%s тянет за лапу, но та выскальзывает" % w
		"env":
			if f.env <= 0: return false
			f.env -= 1; var n := d.d20(id); var b := maxi(d.stat(id, "int"), d.stat(id, "str")); e.act = "env"; e.n = n; e.b = b; e.ac = 11
			if n + b >= 11:
				var dm: int = dice([2, 6]) + 3 + 2 * h.lvl; for i: int in L: _wound(e, -1 - i, dm, "crit" if n == 20 else "hit", id)
				e.log = "%s! %d урона всем врагам" % [ENV.get(place(), ENV.forest), dm]
			else: var x := dice([1, 4]); _harm(e, id, x); e.log = "%s пытается обрушить всё на врагов. Обрушилось на себя" % w
		"item":
			var i := arg.to_int(); if i < 0 or i >= h.bag.size(): return false
			var k: String = h.bag[i]; var t: Dictionary = Tale.ITEMS[k]; if t.k != "u" or t.has("aid"): return false
			e.act = "item"; e.item = k
			if t.has("heal"):
				var o := to if to in f.who and not d.hero(to).down else id; var m := _cube(e, id, "luk"); _mend(e, id, o, roundi(t.heal * m)); e.log = "%s: %s%s" % [w, t.n, {"crit": ". До последней капли!", "fumble": ". Половину пролил"}.get(e.q, "")]
			elif t.has("raise"):
				if not (to in f.who and d.hero(to).down): return false
				_rise(e, to, roundi(t.raise * _cube(e, id, "int"))); e.log = "%s пришивает на место: %s" % [w, _name(to)]
			elif t.has("blast"):
				var m := _cube(e, id, "luk"); var dm := roundi(dice(t.blast) * m); for x: int in L: if d.pos(id).distance_to(spot_of(-1 - x)) < 12.0: _wound(e, -1 - x, dm, "crit" if m == 2.0 else "hit", id)
				e.log = "%s взрывает хлопушку: %d урона" % [w, dm]
			elif t.has("sleep"):
				_cube(e, id, "int"); for x: int in L: _doze(e, -1 - x)
				e.log = w + " разворачивает свиток тишины"
			h.bag.remove_at(i)
		"sk":
			if not arg in skills(id) or not _skill(e, id, arg, to): return false
			e.sk = arg; if not e.has("log"): e.log = _tell(e, "%s: «%s»" % [w, Tale.SKILLS[arg].n])
		_: return false
	if die == 0: f.ap[id][c] -= 1
	if what == "sk": f.cd[id][key] = int(Tale.SKILLS[arg].cd) + 1
	dirty = true
	if what in ["hit", "sk"]: my.erase("aid")
	if to != 0: e.to = to
	_fire(e); _check(); return true
func _roll(q: Array, again := false) -> void:
	var id: int = q[1]; var k: String = q[3]; var to: int = q[4]; var aimed: bool = to < 0 and not k in SURE; var e := edge_(id, to, k) if aimed else [0, ""]; var a := d.d20(id); var b := d.d20(id) if e[0] != 0 else 0
	var n := maxi(a, b) if e[0] > 0 else mini(a, b) if e[0] < 0 else a; var bn := bonus(id, k) if aimed else maxi(d.stat(id, "con"), d.stat(id, "int")) if q[2] == "lift" else maxi(d.stat(id, "int"), d.stat(id, "str")) if q[2] == "env" else 0; var need := ac_of(to) if aimed else 9 if q[2] == "lift" else 11 if q[2] == "env" else 0
	var bad: bool = n == 1 or (need > 0 and n < 20 and n + bn < need); q[5] = n; q[0] = 2.6 if bad and d.hero(id).luck > 0 else 1.35
	_fire({"by": id, "act": "roll", "hits": [], "sk": k, "n": n, "b": bn, "ac": need, "two": [a, b] if e[0] != 0 else [], "adv": e[0], "why": e[1], "to": to, "again": again, "sec": q[0]})
func near(p: Vector3, r: float) -> Array: return alive().filter(func(i: int) -> bool: var v := spot_of(-1 - i) - p; v.y *= 0.4; return v.length() - fat(F().foes[i].k) < r)
func _tell(e: Dictionary, s: String) -> String:
	var L: Array = []; for q: Array in e.hits:
		if q[2] in ["miss"]: L.append("мимо")
		elif q[2] in ["hit", "crit"]:
			L.append(("%s −%d" % [_name(q[0]), q[1]]) + (", критический удар!" if q[2] == "crit" else ""))
		elif q[2] == "heal": L.append("%s +%d" % [_name(q[0]), q[1]])
	return s + (" (%d%+d)" % [e.n, e.b] if e.has("n") else "") + (": " + ", ".join(L) if L else "") + {"strong": ". Сильный удар!", "fumble": ". Единица! Враг бьёт в ответ"}.get(e.get("q", ""), "") + (" Ещё одно действие!" if e.has("more") else "")
func _blow(e: Dictionary, id: int, to: int, o := {}) -> bool:
	_r = []; var s := st(id); var n := d.d20(id); var b := bonus(id) + int(o.get("atk", 0)); var ac := ac_of(to); if not e.has("n"): e.n = n; e.b = b; e.ac = ac
	var crit := n == 20 or (n == 19 and d.stat(id, "luk") >= 3); if n == 1 or (not crit and n + b < ac):
		e.hits.append([to, 0, "miss"]); if n == 1:   # единица: враг бьёт в ответ, бонусное действие потеряно
			d.S.stat[id].fail += 1; F().ap[id][1] = 0; e.q = "fumble"; if gap(id, to) < 3.0 and not foe(to).st.has("stun") and not foe(to).st.has("sleep"): _claw(e, -1 - to, id, Tale.FOES[foe(to).k].d)
		return false
	var dm: float = (dice(o.get("dice", Tale.CLASSES[d.hero(id).cls].d)) + int(o.get("add", d.power(id))) + (3 if s.has("march") else 0)) * float(o.get("mul", 1.0)) + int(o.get("plus", 0)); if not crit and n + b >= ac + 5: dm += dice([1, int(Tale.CLASSES[d.hero(id).cls].d[1])]); e.q = "strong"
	if crit and not ap(id)[4]: F().ap[id][0] += 1; F().ap[id][4] = true; e.more = true   # двадцатка дарит ещё одно действие
	if crit: dm *= 2.0; d._count(id, "crit", 1); d.S.stat[id].crit += 1; d._say(["q_crit1", "q_crit2"].pick_random(), 45.0)
	_wound(e, to, maxi(1, roundi(dm)), "crit" if crit else "hit", id); return true
func _wound(e: Dictionary, to: int, n: int, kind: String, by: int) -> void:
	var f := foe(to); if f.hp <= 0: return
	var full := n; n = mini(n, f.hp); f.hp -= n; f.st.erase("sleep"); e.hits.append([to, full, kind, _r.duplicate()]); dirty = true; if by in d.S.stat: d.S.stat[by].dmg += n
	if f.hp <= 0: e.get_or_add("dead", []).append(to); if by in d.S.stat: d.S.stat[by].kill += 1; d._count(by, "kill", 1)
func _mend(e: Dictionary, id: int, to: int, n: int) -> void: var was: int = d.hero(to).hp; d.hero(to).hp = mini(d.most(to), was + n); n = d.hero(to).hp - was; e.hits.append([to, n, "heal", _r.duplicate()]); dirty = true; d.S.stat[id].heal += n; if to != id: d._count(id, "heal", n)
func _rise(e: Dictionary, to: int, n: int) -> void: var h := d.hero(to); h.down = false; h.hp = clampi(n, 1, d.most(to)); e.hits.append([to, h.hp, "rise"]); F().st[to] = {"cover": 1}; F().ap[to] = [_acts(), 1, 1, false, false] if side() > 0 else [0, 0, 1, true, false]; dirty = true
func _doze(e: Dictionary, to: int) -> void:
	var b: bool = Tale.FOES[foe(to).k].get("boss", false); if randf() < (0.3 if b else 0.75): put(foe(to).st, "sleep"); e.hits.append([to, 0, "sleep"])
	else: e.hits.append([to, 0, "miss"])
func _halt(e: Dictionary, to: int) -> void: if foe(to).hp > 0 and (not Tale.FOES[foe(to).k].get("boss", false) or randf() < 0.45): put(foe(to).st, "stun"); e.hits.append([to, 0, "stun"])
func _skill(e: Dictionary, id: int, k: String, to: int) -> bool:
	var a: String = Tale.SKILLS[k].to; var int_ := d.stat(id, "int"); var cha := d.stat(id, "cha"); var W := ours(); e.act = "cast"
	if a == "ally" and not to in W: to = id
	if a == "down" and not (to in F().who and d.hero(to).down): return false
	var hit := near(spot_of(to), 4.2) if to < 0 else []   # приёмы по площади бьют вокруг цели
	match k:
		"smash": e.act = "hit"; _blow(e, id, to, {"atk": -3, "mul": 2.0})
		"taunt": put(st(id), "taunt", _cube(e, id, "cha")); e.log = "%s: «Эй, вы! Да, вы, лохматые!»" % d.who(id)[0]
		"whirl": e.act = "spin"; for i: int in near(d.pos(id), 3.2): _blow(e, id, -1 - i, {"mul": 0.9})
		"spark": if _blow(e, id, to, {"atk": 2, "dice": [2, 6], "add": int_}): put(foe(to).st, "burn")
		"frost": if _blow(e, id, to, {"atk": 2, "dice": [1, 6], "add": int_}): _halt(e, to)
		"storm": var m := _cube(e, id, "int"); for i: int in hit: _r = []; _wound(e, -1 - i, roundi(dice([2, 6]) * m) + (3 if st(id).has("march") else 0), "crit" if m == 2.0 else "hit", id)
		"aim": e.act = "hit"; _blow(e, id, to, {"atk": 5, "dice": [2, 8]})
		"rain": e.act = "hit"; for i: int in hit: _blow(e, id, -1 - i, {"atk": 1, "dice": [1, 6], "add": 2})
		"snare": var n := d.d20(id); e.n = n; e.b = d.aim(id); e.ac = foe(to).ac - 4; if n + e.b >= e.ac: _halt(e, to)
		"back": e.act = "hit"; var free: bool = behind(id, to) or mind.back(-1 - to, id); _blow(e, id, to, { "mul": 2.6 if free else 1.2})
		"smoke":
			var m := _cube(e, id, "dex"); for o: int in W: put(st(o), "smoke", m)
			e.log = d.who(id)[0] + " пускает дым. Никого не видно, даже своих"
		"steal": e.act = "hit"; if _blow(e, id, to): var g := randi_range(5, 12); d.pub.gold += g; e.gold = g
		"smite": e.act = "hit"; var bad: bool = Tale.FOES[foe(to).k].get("bad", false); _blow(e, id, to, {"dice": [3, 6], "mul": 2.0 if bad else 1.0})
		"ward": var m := _cube(e, id, "cha"); st(to).ward = roundi(10 * m); e.hits.append([to, 10, "ward"])
		"oath": var m := _cube(e, id, "cha"); for o: int in W: _r = []; put(st(o), "oath", m); _mend(e, id, o, roundi((2 + dice([1, 4])) * m))
		"mend": var m := _cube(e, id, "int"); _mend(e, id, to, roundi((dice([2, 6]) + int_) * m))
		"bless": var m := _cube(e, id, "int"); for o: int in W: put(st(o), "bless", m); e.hits.append([o, 0, "bless"])
		"raise": var m := _cube(e, id, "int"); _rise(e, to, roundi(d.most(to) * minf(1.0, 0.5 * m)))
		"mock": e.act = "song"; var m := _cube(e, id, "cha"); _wound(e, to, roundi((dice([2, 4]) + cha) * m), "crit" if m == 2.0 else "hit", id); if foe(to).hp > 0: put(foe(to).st, "weak", m)
		"march": e.act = "song"; var m := _cube(e, id, "cha"); for o: int in W: put(st(o), "march", m); e.hits.append([o, 0, "march"])
		"lull": e.act = "song"; _cube(e, id, "cha"); for i: int in hit: _doze(e, -1 - i)
		"fire": e.act = "throw"; var m := _cube(e, id, "int"); for i: int in hit: _r = []; _wound(e, -1 - i, roundi((dice([1, 8]) + 2) * m), "crit" if m == 2.0 else "hit", id); if foe(-1 - i).hp > 0: put(foe(-1 - i).st, "burn")
		"brew":
			var m := _cube(e, id, "int"); _mend(e, id, to, roundi((dice([1, 10]) + int_) * m)); if e.n == 1: d.hero(to).buff[["big", "small"].pick_random()] = 60.0; e.log = "Зелье на глаз удалось, но не так, как хотели"; d._push()
		"acid": e.act = "throw"; if _blow(e, id, to, {"atk": 3, "dice": [2, 6], "add": 0}): put(foe(to).st, "soft")
	return true
# ---------- раны героев ----------
func _harm(e: Dictionary, id: int, n: int, crit := false) -> void:
	var h := d.hero(id); var s := st(id); if h.down: return
	if s.has("guard"): n = (n + 1) / 2
	if s.get("ward", 0) > 0: var a := mini(s.ward, n); s.ward -= a; n -= a; if s.ward <= 0: s.erase("ward")
	dirty = true; if n <= 0: e.hits.append([id, 0, "ward"]); return
	h.hp = maxi(0, h.hp - n); e.hits.append([id, n, "crit" if crit else "hit", _r.duplicate()]); d._count(id, "hurt", n)
	if h.hp <= 0: h.down = true; e.get_or_add("dead", []).append(id); d.S.stat[id].down += 1; F().st[id] = {}; d._say("q_down", 30.0)
func _claw(e: Dictionary, i: int, id: int, dd: Array, atk := 0) -> bool:
	_r = []; var f: Dictionary = F().foes[i]; var s := st(id); var n := 1 + randi() % 20; var two: bool = s.has("dodge") or f.st.has("weak"); if two: n = mini(n, 1 + randi() % 20)
	var ac := d.armor(id) + (3 if s.has("guard") else 0) + (4 if s.has("taunt") else 0) + (5 if s.has("smoke") else 0) + (2 if s.has("cover") else 0); if not e.has("n"): e.n = n; e.b = f.atk + atk; e.ac = ac
	if n == 1 or (n != 20 and n + f.atk + atk < ac): e.hits.append([id, 0, "dodge" if s.has("dodge") else "block" if s.has("guard") else "miss"]); return false
	_harm(e, id, maxi(1, (dice(dd) + f.dm + (2 if f.st.has("mad") else 0) - (3 if f.st.has("weak") else 0)) * (2 if n == 20 else 1)), n == 20); return true
func _check() -> void:
	if F().turn == "end": return
	if alive().is_empty(): _go("win", 1.8)
	elif ours().is_empty(): _go("lost", 2.6)
# ---------- конец ----------
func _end(how: String) -> void:
	var f := F(); d.pub.fray = {}; mind = null; net = []; _next = ""
	for id: int in f.who: var h := d.hero(id); if h and h.down: h.down = false; h.hp = maxi(1, d.most(id) / 3)
	if how == "win":
		var xp := 0; var g := 0; for q: Dictionary in f.foes: xp += int(Tale.FOES[q.k].xp); g += int(Tale.FOES[q.k].g)
		xp = mini(xp, 26 + int(d.pub.keys.size()) * 6) if not f.boss else xp; g = mini(g, 24); d._xp(xp); d.pub.gold += g; d._all(&"_note", ["Победа! +%d опыта, +%d монет" % [xp, g]]); if randf() < 0.5 and not f.boss: d.loot(f.who.pick_random(), 0 if randf() < 0.6 else 1)
		if f.after == "clown_win": d._over("clown"); return
		if not f.boss: d._say(["q_w1", "q_w2"].pick_random(), 40.0)
		d.apply(f.by if f.by in d.pub.hero else d.crew()[0], f.after, f.spot); d._push(); return
	if f.spot >= 0: d.S.again[f.spot] = d.S.tm + 25.0
	if how == "flee": d._push(); return
	if f.foes[0].k == "clown": d._over(d.S.get("fin", "lost")); return
	d.pub.lives -= 1; if d.pub.lives <= 0: d._over("lost"); return
	var w := {}; var i := 0; for id: int in f.who: if id in d.pub.hero: d.hero(id).hp = maxi(d.hero(id).hp, d.most(id) * 2 / 3); var a: float = i * TAU / f.who.size(); w[id] = [Vector3(sin(a) * 4.0, 0.2, cos(a) * 4.0), a]; i += 1
	d._say("q_wipe", 0.0); d._all(&"_port", [w, true]); d._all(&"_note", ["Вас заштопали в деревне. Ниток осталось на %d" % d.pub.lives]); d._push()
