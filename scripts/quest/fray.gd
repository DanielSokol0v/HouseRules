class_name Fray extends Node
# бой «Приключения»: считает хозяин, у остальных только показ. Все наши ходят одновременно, потом враги по очереди. Герой обозначен своим номером, враг числом -1-i
const TURN := 30.0
const ENV := {"forest": "Сук над головами давно трещал", "swamp": "Кочка лопнула и окатила всех киселём", "grave": "Старый памятник качнулся и упал", "castle": "Люстра сорвалась с крюка", "cave": "С потолка посыпались камни", "shroom": "Гриб чихнул спорами", "field": "Копна поехала с холма", "snow": "Сошла маленькая, но злая лавина", "crypt": "Крышка гроба упала плашмя", "village": "Бочка покатилась под ноги"}
var d: Quest
var clock := 0.0             # сколько осталось на ход, для экрана
var _q: Array = []           # чья очередь у врагов
var _w := 0.0
var _next := ""
func F() -> Dictionary: return d.pub.get("fray", {})
func st(who: int) -> Dictionary: return F().foes[-1 - who].st if who < 0 else F().st.get(who, {})
func foe(who: int) -> Dictionary: return F().foes[-1 - who]
func alive() -> Array: return range(F().foes.size()).filter(func(i: int) -> bool: return F().foes[i].hp > 0)
func ours() -> Array: return F().who.filter(func(i: int) -> bool: return i in d.pub.hero and not d.hero(i).down)
func did(id: int) -> bool: return id in F().get("did", [])
func my_turn() -> bool: var f := F(); return f.size() > 0 and f.turn == "us" and d.in_fray(d.me()) and not d.hero(d.me()).down and not did(d.me())
func skills(id: int) -> Array: var h := d.hero(id); return (Tale.CLASSES[h.cls].sk as Array).slice(0, mini(3, h.lvl)) if h else []
func cool(id: int, k: String) -> int: return int(F().get("cd", {}).get(id, {}).get(k, 0))
func place() -> String:
	var p: Vector3 = F().at.origin; if p.y < -100.0: for D: Dictionary in d.land().plan.deeps: if absf(p.x - D.at.x) < 128.0: return D.th
	var k := Atlas.tile(p); return d.land().plan.tiles[k] if k >= 0 else "forest"
func _fire(e: Dictionary) -> void:
	for id: int in Net.here.keys(): if id in Net.players: _fx.rpc_id(id, e)
@rpc("authority", "call_local", "reliable") func _fx(e: Dictionary) -> void:
	if not d.here(): return
	d.stage.blow(e); if e.get("log", "") != "": d.ui.log_(e.log, Color("ffb8a0") if e.get("by", 1) < 0 else Color("e8e0ff"))
static func dice(a: Array) -> int:
	var s := 0; for i in int(a[0]): s += 1 + randi() % int(a[1])
	return s
func _name(w: int) -> String: return Tale.FOES[foe(w).k].n if w < 0 else String(d.who(w)[0])
# ---------- начало ----------
func begin(id: int, list: Array, spot: int, after: String, hard: int, boss := false) -> void:
	if d.fighting() or d.phase != "play" or not id in d.pub.hero: return
	var l := d.land(); var p: Vector3 = d.pos(id); var who := [id]
	for o: int in d.crew(): if o != id and not o in d.S.pend and (boss or d.pos(o).distance_to(p) < 16.0): who.append(o)
	var at := Transform3D(Basis(), p); if l: at = l.arena(l.spots[spot].p if spot >= 0 else p)
	var n := who.size(); var lv := 0.0; for o: int in who: lv += d.hero(o).lvl - 1.0
	lv /= n; var df := int(d.pub.opt.diff); var foes: Array = []; var crowd := 0 if n == 1 else roundi(0.4 * (n - 1) + 0.6 * lv)   # толпе героев достаётся крепче
	if boss:
		var k: float = (0.18 + 0.36 * n) * [0.78, 1.0, 1.2][df] * (1.0 + 0.05 * lv); if list[0] != "clown": k *= 1.0 - 0.14 * d.pub.keys.size() - (0.14 if d.flag("weak") else 0.0)
		foes.append(_foe(list[0], k, df - 1, df - 1 + crowd))
	else:
		var want := list.size() * (0.14 + 0.35 * n) * (1.0 + 0.15 * hard); var c := clampi(roundi(want), 1, 7); var k: float = clampf(want / c, 0.62, 2.6) * [0.75, 1.0, 1.2][df] * (1.0 + 0.10 * lv)
		for i in c: foes.append(_foe(list[i % list.size()], k, df - 1 + int(lv / 2.0) + hard, df - 1 + crowd))
	var S := {}; var C := {}; for o: int in who: S[o] = {}; C[o] = {}; d.S.talk.erase(o); d._to(o, &"_scene", [{}])
	d.pub.fray = {"who": who, "foes": foes, "at": at, "n": 1, "turn": "intro", "did": [], "st": S, "cd": C, "after": after, "spot": spot, "boss": boss, "by": id, "env": 1 + n / 4, "half": false, "left": TURN}
	_w = 3.4 if boss else 2.6; _next = "us"; d._say("q_boss" if boss and list[0] != "clown" else ["q_f1", "q_f2", "q_f3"].pick_random(), 0.0 if boss else 25.0); d._push()
func _foe(k: String, hk: float, atk: int, dm: int) -> Dictionary: var t: Dictionary = Tale.FOES[k]; var h := maxi(4, roundi(t.hp * hk)); return {"k": k, "hp": h, "max": h, "atk": t.atk + atk, "ac": t.ac, "dm": dm, "st": {}, "last": 0}
func boss(id: int, i: int) -> void: begin(id, [Tale.STORIES[d.pub.story].boss], i, "end %s_kill" % d.pub.story, 0, true)
func clown() -> void: begin(d.crew()[0], ["clown"], -1, "clown_win", 0, true)
func join() -> void: _join.rpc_id(1)
@rpc("any_peer", "call_local", "reliable") func _join() -> void:
	var id := d._by(); if multiplayer.is_server() and d.fighting() and F().turn in ["us", "them"]: enter(id)
func enter(id: int) -> void:
	if not id in d.pub.hero or d.in_fray(id) or id in d.S.pend: return
	F().who.append(id); F().st[id] = {}; F().cd[id] = {}; F().did.erase(id); d.S.talk.erase(id); d._to(id, &"_scene", [{}]); d._push()
func drop(id: int) -> void:   # вышел из игры или убежал
	F().who.erase(id); F().did.erase(id); F().st.erase(id); F().cd.erase(id)
func _process(dt: float) -> void:
	if d.fighting():
		var f := F(); if f.turn == "us": if _cn != f.n: _cn = f.n; clock = TURN
	else: _cn = 0
	clock -= dt
var _cn := 0
# ---------- ход времени ----------
func serve(dt: float) -> void:
	var f := F(); if f.who.is_empty(): _end("flee"); return
	if f.turn == "us":
		if ours().is_empty(): _go("lost", 2.4); return
		f.left -= dt; if f.left <= 0.0: for id: int in ours(): if not id in f.did: act(id, "def", "", 0)
		if f.turn == "us" and ours().all(func(i: int) -> bool: return i in f.did): _go("them", 1.0)
		return
	_w -= dt; if _w > 0.0: return
	match _next:
		"us": _ours()
		"them":
			f.turn = "them"
			if _q.is_empty() and not f.get("queued", false):
				f.queued = true
				for i: int in alive(): for x in (1 + mini(4, (f.who.size() - 1) / 2) if Tale.FOES[f.foes[i].k].get("boss", false) else 1): _q.append(i)
				d._push()
			while _q and f.foes[_q[0]].hp <= 0: _q.pop_front()
			if _q.is_empty(): f.queued = false; f.n += 1; _go("us", 0.35); return
			_foe_turn(_q.pop_front()); if f == F() and _next == "them": _w = 1.15
		"win", "lost", "flee": _end(_next)
func _go(n: String, sec: float) -> void:
	_next = n; _w = sec; if n in ["win", "lost", "flee"]: F().turn = "end"; _q.clear(); d._push()
	elif F().turn == "us": F().turn = "wait"; d._push()
func _ours() -> void:
	var f := F(); f.turn = "us"; f.left = TURN; f.did = []
	for id: int in f.who:
		for k: String in f.cd.get(id, {}).keys(): f.cd[id][k] -= 1; if f.cd[id][k] <= 0: f.cd[id].erase(k)
		var s: Dictionary = f.st.get(id, {}); var stuck: bool = s.get("stun", 0) > 0
		for k: String in ["guard", "taunt", "smoke", "stun", "blind", "cover"]: _tick(s, k)
		if stuck and not d.hero(id).down: f.did.append(id)
	d._push()
func _tick(s: Dictionary, k: String) -> void: if k in s: s[k] -= 1; if s[k] <= 0: s.erase(k)
func _late(id: int) -> void: for k: String in ["bless", "march", "oath"]: _tick(st(id), k)   # усиления тратятся на свой ход
# ---------- ход героя ----------
func ask(what: String, arg := "", to := 0) -> void: _act.rpc_id(1, what, arg, to)
@rpc("any_peer", "call_local", "reliable") func _act(what: String, arg: String, to: int) -> void: if multiplayer.is_server() and d.fighting(): act(d._by(), what, arg, to)
func act(id: int, what: String, arg: String, to: int) -> bool:
	var f := F(); if f.turn != "us" or not id in f.who or id in f.did or d.hero(id).down: return false
	var L := alive(); if L.is_empty(): return false
	if to < 0 and (-1 - to >= f.foes.size() or foe(to).hp <= 0): to = -1 - L[0]
	var h := d.hero(id); var e := {"by": id, "act": "hit", "hits": [], "sk": ""}; var my := st(id); var w: String = d.who(id)[0]
	match what:
		"hit":
			if to >= 0: to = -1 - L[0]
			_blow(e, id, to); e.log = _tell(e, "%s бьёт" % w)
		"def": my.guard = 1; e.act = "guard"; e.log = w + " закрывается"
		"aid":
			if to <= 0 or to == id or not to in ours(): return false
			st(to).aid = 1; st(to).cover = 1; e.act = "cast"; e.hits.append([to, 0, "aid"]); d._count(id, "help", 1); e.log = "%s прикрывает и подбадривает: %s" % [w, _name(to)]
		"env":
			if f.env <= 0: return false
			f.env -= 1; var n := d.d20(id); var b := maxi(d.stat(id, "int"), d.stat(id, "str")); e.act = "env"; e.n = n; e.b = b
			if n + b >= 11:
				var dm: int = dice([2, 6]) + 2 + d.hero(id).lvl; for i: int in L: _wound(e, -1 - i, dm, "crit" if n == 20 else "hit", id)
				e.log = "%s! %d урона всем врагам" % [ENV.get(place(), ENV.forest), dm]
			else: var x := dice([1, 4]); _harm(e, id, x); e.log = "%s пытается обрушить всё на врагов. Обрушилось на %s" % [w, "себя"]
		"run":
			var n := d.d20(id); var b := d.stat(id, "dex"); e.act = "run"; e.n = n; e.b = b; var ok := n + b >= (13 if f.boss else 9)
			if ok:
				e.gone = true; e.log = w + " уносит ноги"; _fire(e); var p := _away(id); drop(id); d._all(&"_port", [{id: [p, 0.0]}, false]); if f.spot >= 0: d.S.again[f.spot] = d.S.tm + 25.0
				d._push(); if f.who.is_empty(): _go("flee", 0.6)
				elif ours().is_empty(): _go("lost", 2.0)
				return true
			e.log = w + " пытается сбежать, но спотыкается"
		"item":
			var i := arg.to_int(); if i < 0 or i >= h.bag.size(): return false
			var k: String = h.bag[i]; var t: Dictionary = Tale.ITEMS[k]; if t.k != "u" or t.has("aid"): return false
			e.act = "item"; e.item = k
			if t.has("heal"):
				var o := to if to in f.who and not d.hero(to).down else id; _mend(e, id, o, t.heal); e.log = "%s: %s. %s" % [w, t.n, "+%d здоровья" % t.heal]
			elif t.has("raise"):
				if not (to in f.who and d.hero(to).down): return false
				_rise(e, to, t.raise); e.log = "%s пришивает на место: %s" % [w, _name(to)]
			elif t.has("blast"):
				var dm := dice(t.blast); for x: int in L: _wound(e, -1 - x, dm, "hit", id)
				e.log = "%s взрывает хлопушку: %d урона всем" % [w, dm]
			elif t.has("sleep"):
				for x: int in L: _doze(e, -1 - x)
				e.log = w + " разворачивает свиток тишины"
			h.bag.remove_at(i)
		"sk":
			if not arg in skills(id) or cool(id, arg) > 0: return false
			if not _skill(e, id, arg, to, L): return false
			f.cd[id][arg] = Tale.SKILLS[arg].cd + 1; e.sk = arg
			if not e.has("log"): e.log = _tell(e, "%s: «%s»" % [w, Tale.SKILLS[arg].n])
		_: return false
	f.did.append(id); if what in ["hit", "sk"]: my.erase("aid"); _late(id)
	_fire(e); _check(); d._push(); return true
func _tell(e: Dictionary, s: String) -> String:
	var L: Array = []; for q: Array in e.hits:
		if q[2] in ["miss"]: L.append("мимо")
		elif q[2] in ["hit", "crit"]:
			L.append(("%s −%d" % [_name(q[0]), q[1]]) + (", критический удар!" if q[2] == "crit" else ""))
		elif q[2] == "heal": L.append("%s +%d" % [_name(q[0]), q[1]])
	return s + (" (%d%+d)" % [e.n, e.b] if e.has("n") else "") + (": " + ", ".join(L) if L else "")
func _away(id: int) -> Vector3:
	var p: Vector3 = F().at.origin; var l := d.land(); if l == null: return p
	if p.y < -100.0: for D: Dictionary in l.plan.deeps: if absf(p.x - D.at.x) < 128.0: return D.start + Vector3(-2.9, 0.1, -3.2)
	var k := Atlas.tile(p); var a := randf() * TAU; return Vector3(sin(a) * 4.0, 0.2, cos(a) * 4.0) if k <= 0 else l.on_land(p.lerp(Vector3.ZERO, clampf(17.0 / maxf(p.length(), 20.0), 0.0, 0.8))) + Vector3(randf_range(-1, 1), 0.3, randf_range(-1, 1))
func _blow(e: Dictionary, id: int, to: int, o := {}) -> bool:
	var f := foe(to); var s := st(id); var n := d.d20(id); var b: int = d.aim(id) + int(o.get("atk", 0)) + (3 if s.has("bless") else 0) + (2 if s.has("oath") else 0) + (4 if s.has("aid") else 0) - (4 if s.has("blind") else 0)
	var ac: int = f.ac - (4 if f.st.has("soft") else 0) + (4 if f.st.has("guard") else 0) - (4 if f.st.has("stun") or f.st.has("sleep") else 0); if not e.has("n"): e.n = n; e.b = b; e.ac = ac
	var crit := n == 20 or (n == 19 and d.stat(id, "luk") >= 3); if n == 1 or (not crit and n + b < ac): e.hits.append([to, 0, "miss"]); if n == 1: d.S.stat[id].fail += 1
	if n == 1 or (not crit and n + b < ac): return false
	var dm: float = (dice(o.get("dice", Tale.CLASSES[d.hero(id).cls].d)) + int(o.get("add", d.power(id))) + (3 if s.has("march") else 0)) * float(o.get("mul", 1.0)) + int(o.get("plus", 0)); if crit: dm *= 2.0; d._count(id, "crit", 1); d.S.stat[id].crit += 1; d._say(["q_crit1", "q_crit2"].pick_random(), 45.0)
	_wound(e, to, maxi(1, roundi(dm)), "crit" if crit else "hit", id); return true
func _wound(e: Dictionary, to: int, n: int, kind: String, by: int) -> void:
	var f := foe(to); if f.hp <= 0: return
	n = mini(n, f.hp); f.hp -= n; f.st.erase("sleep"); e.hits.append([to, n, kind]); if by in d.S.stat: d.S.stat[by].dmg += n
	if f.hp <= 0: e.get_or_add("dead", []).append(to); if by in d.S.stat: d.S.stat[by].kill += 1; d._count(by, "kill", 1)
func _mend(e: Dictionary, id: int, to: int, n: int) -> void: var was: int = d.hero(to).hp; d.hero(to).hp = mini(d.most(to), was + n); n = d.hero(to).hp - was; e.hits.append([to, n, "heal"]); d.S.stat[id].heal += n; if to != id: d._count(id, "heal", n)
func _rise(e: Dictionary, to: int, n: int) -> void: var h := d.hero(to); h.down = false; h.hp = clampi(n, 1, d.most(to)); e.hits.append([to, h.hp, "rise"]); if not to in F().did: F().did.append(to)
func _doze(e: Dictionary, to: int) -> void:
	var b: bool = Tale.FOES[foe(to).k].get("boss", false); if randf() < (0.3 if b else 0.75): foe(to).st.sleep = 1; e.hits.append([to, 0, "sleep"])
	else: e.hits.append([to, 0, "miss"])
func _halt(e: Dictionary, to: int) -> void: if foe(to).hp > 0 and (not Tale.FOES[foe(to).k].get("boss", false) or randf() < 0.45): foe(to).st.stun = 1; e.hits.append([to, 0, "stun"])
func _skill(e: Dictionary, id: int, k: String, to: int, L: Array) -> bool:
	var a: String = Tale.SKILLS[k].to; var int_ := d.stat(id, "int"); var cha := d.stat(id, "cha"); var W := ours(); e.act = "cast"
	if a == "foe" and to >= 0: to = -1 - L[0]
	if a == "ally" and not to in W: to = id
	if a == "down" and not (to in F().who and d.hero(to).down): return false
	match k:
		"smash": e.act = "hit"; _blow(e, id, to, {"atk": -3, "mul": 2.0})
		"taunt": st(id).taunt = 1; e.log = "%s: «Эй, вы! Да, вы, лохматые!»" % d.who(id)[0]
		"whirl": e.act = "spin"; for i: int in L: _blow(e, id, -1 - i, {"mul": 0.8})
		"spark": if _blow(e, id, to, {"atk": 2, "dice": [2, 6], "add": int_}): foe(to).st.burn = 2
		"frost": if _blow(e, id, to, {"atk": 2, "dice": [1, 6], "add": int_}): _halt(e, to)
		"storm": for i: int in L: _wound(e, -1 - i, dice([2, 6]) + (3 if st(id).has("march") else 0), "hit", id)
		"aim": e.act = "hit"; _blow(e, id, to, {"atk": 5, "dice": [2, 8]})
		"rain": e.act = "hit"; for i: int in L: _blow(e, id, -1 - i, {"atk": 1, "dice": [1, 6], "add": 2})
		"snare": _halt(e, to); if e.hits.is_empty(): e.hits.append([to, 0, "miss"])
		"back": e.act = "hit"; var free: bool = foe(to).last != id or foe(to).st.has("sleep") or foe(to).st.has("stun"); _blow(e, id, to, {"atk": 2 if free else 0, "mul": 2.6 if free else 1.0})
		"smoke":
			for o: int in W: st(o).smoke = 1
			e.log = d.who(id)[0] + " пускает дым. Никого не видно, даже своих"
		"steal": e.act = "hit"; if _blow(e, id, to): var g := randi_range(5, 12); d.pub.gold += g; e.gold = g
		"smite": e.act = "hit"; var bad: bool = Tale.FOES[foe(to).k].get("bad", false); _blow(e, id, to, {"plus": dice([2, 6]) * (3 if bad else 1)})
		"ward": st(to).ward = 8; e.hits.append([to, 8, "ward"])
		"oath": for o: int in W: st(o).oath = 2; _mend(e, id, o, 4)
		"mend": _mend(e, id, to, dice([2, 6]) + int_)
		"bless": for o: int in W: st(o).bless = 2; e.hits.append([o, 0, "bless"])
		"raise": _rise(e, to, d.most(to) / 2)
		"mock": e.act = "song"; _wound(e, to, dice([2, 4]) + cha, "hit", id); if foe(to).hp > 0: foe(to).st.weak = 2
		"march": e.act = "song"; for o: int in W: st(o).march = 2; e.hits.append([o, 0, "march"])
		"lull": e.act = "song"; for i: int in L: _doze(e, -1 - i)
		"fire": e.act = "throw"; for i: int in L: _wound(e, -1 - i, dice([1, 8]), "hit", id); if foe(-1 - i).hp > 0: foe(-1 - i).st.burn = 2
		"brew":
			if randf() < 0.12: d.hero(to).buff[["big", "small"].pick_random()] = 60.0; _mend(e, id, to, 3); e.log = "Зелье на глаз удалось, но не так, как хотели"
			else: _mend(e, id, to, dice([1, 10]) + int_)
		"acid": e.act = "throw"; if _blow(e, id, to, {"atk": 3, "dice": [2, 6], "add": 0}): foe(to).st.soft = 3
	return true
# ---------- ход врага ----------
func _harm(e: Dictionary, id: int, n: int, crit := false) -> void:
	var h := d.hero(id); var s := st(id); if h.down: return
	if s.has("guard"): n = (n + 1) / 2
	if s.get("ward", 0) > 0: var a := mini(s.ward, n); s.ward -= a; n -= a; if s.ward <= 0: s.erase("ward")
	if n <= 0: e.hits.append([id, 0, "ward"]); return
	h.hp = maxi(0, h.hp - n); e.hits.append([id, n, "crit" if crit else "hit"]); d._count(id, "hurt", n)
	if h.hp <= 0: h.down = true; e.get_or_add("dead", []).append(id); d.S.stat[id].down += 1; F().st[id] = {}; d._say("q_down", 30.0)
func _claw(e: Dictionary, i: int, id: int, dd: Array, atk := 0) -> bool:
	var f: Dictionary = F().foes[i]; var s := st(id); var n := 1 + randi() % 20; var ac := d.armor(id) + (3 if s.has("guard") else 0) + (4 if s.has("taunt") else 0) + (5 if s.has("smoke") else 0) + (2 if s.has("cover") else 0)
	if n == 1 or (n != 20 and n + f.atk + atk < ac): e.hits.append([id, 0, "miss"]); return false
	_harm(e, id, maxi(1, (dice(dd) + f.dm + (2 if f.st.has("mad") else 0) - (3 if f.st.has("weak") else 0)) * (2 if n == 20 else 1)), n == 20); return true
func _prey(i: int) -> int:
	var W := ours(); var T := W.filter(func(o: int) -> bool: return st(o).has("taunt")); if T: return T.pick_random()
	if randf() < [0.0, 0.25, 0.5][int(d.pub.opt.diff)]: W.sort_custom(func(a: int, b: int) -> bool: return d.hero(a).hp < d.hero(b).hp); return W[0]
	return W.pick_random()
func _foe_turn(i: int) -> void:
	var f: Dictionary = F().foes[i]; var me := -1 - i; var W := ours(); if W.is_empty(): _check(); return
	var e := {"by": me, "act": "hit", "hits": [], "sk": ""}; var T: Dictionary = Tale.FOES[f.k]; var w: String = T.n; _tick(f.st, "guard")
	if f.st.has("burn"): _tick(f.st, "burn"); var b := {"by": me, "act": "", "hits": [], "sk": "burn", "log": w + " горит"}; _wound(b, me, dice([1, 4]) + 1, "burn", 0); _fire(b); if f.hp <= 0: _check(); d._push(); return
	if f.st.has("stun") or f.st.has("sleep"): e.act = "skip"; e.log = w + (" спит" if f.st.has("sleep") else " не может пошевелиться"); _tick(f.st, "stun"); _tick(f.st, "sleep"); _fire(e); d._push(); return
	if T.get("boss", false) and not F().half and f.hp * 2 <= f.max:
		F().half = true; var c := mini(4, 1 + F().who.size() / 3); for x in c: F().foes.append(_foe(T.add, 0.7, 0, -1))
		e.act = "call"; e.log = w + " зовёт подмогу"; d._say("q_half", 0.0); _fire(e); d._push(); return
	var t := _prey(i); f.last = t
	if randf() < float(T.ch):
		e.sk = T.sp; e.act = "cast"; e.log = "%s %s" % [w, Tale.SPECIAL[T.sp]]
		match T.sp:
			"dust", "goo": st(t).blind = 2; _claw(e, i, t, [1, 4], 2)
			"spore": for o: int in W: _harm(e, o, dice([1, 4]))
			"web", "vines": if _claw(e, i, t, [1, 4], 2) and not d.hero(t).down: st(t).stun = 1; e.hits.append([t, 0, "stun"])
			"snip": _claw(e, i, t, T.d, 1); var g := mini(6, d.pub.gold); d.pub.gold -= g; e.log += (" и срезает %d монет" % g) if g else ""
			"howl": for x: int in alive(): F().foes[x].st.mad = 2
			"guard": f.st.guard = 2
			"pins": for o: int in W: _claw(e, i, o, [1, 4], 1)
			"fear":
				if dice([1, 20]) + d.stat(t, "cha") < 12: st(t).stun = 1; e.hits.append([t, 0, "stun"]); e.log += ". %s прячется за собственную лапу" % _name(t)
				else: e.log += ". Никто не испугался"; e.hits.append([t, 0, "miss"])
			"choke": _claw(e, i, t, [1, 10], 1)
			"gulp": _claw(e, i, t, [2, 8], -1)
			"storm": for o: int in W: _claw(e, i, o, [1, 8], 1)
			"cutall": for o: int in W: _claw(e, i, o, [2, 4], 1)
			"flame": for o: int in W: _harm(e, o, dice([1, 8]) + 1)
			"cheat":
				for o: int in W: st(o).blind = 2
				_claw(e, i, t, [1, 8], 4); e.log = "Хохотун жульничает: ваши кубики стали хуже"
	else: _claw(e, i, t, T.d); e.log = _tell(e, w + " бьёт")
	for k: String in ["mad", "weak", "soft"]: _tick(f.st, k)
	_fire(e); _check(); d._push()
func _check() -> void:
	if F().turn == "end": return
	if alive().is_empty(): _go("win", 2.2)
	elif ours().is_empty(): _go("lost", 2.6)
# ---------- конец ----------
func _end(how: String) -> void:
	var f := F(); d.pub.fray = {}; _q.clear(); _next = ""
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
