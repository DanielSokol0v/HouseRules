class_name Casino extends Wild
# режим «БЕЗУМНОЕ КАЗИНО»: лайнер в шторм, по нему ходят все вместе. Деньги, ставки, исходы и события решает хозяин; тела, удары и предметы те же, что в «Потасовке»
const START := 500
const LOAN := 300
const OWE := 330             # сколько вернуть за один заём
const TOPDEBT := 1650
const PASS := 2000
const LENS := [0, 10, 20, 30]
const HATS := [["цилиндр", 200], ["корона", 3000], ["капитанская фуражка", 500], ["шляпка с пером", 350], ["счастливый котелок", 800]]
const DRINKS := [["Морская пена", 15, "ноги сами бегут"], ["Лунный пунш", 25, "прыгаете как по луне"], ["Гром и молния", 30, "бьёте вдвое сильнее"], ["Чай гадалки", 40, "следующий проигрыш вернёт половину"], ["Кофе капитана", 10, "голова снова ясная"]]
const EV := {"roll": [27.0, "КОРАБЛЬ КРЕНИТСЯ!", "Держитесь подальше от борта"], "dark": [24.0, "СВЕТ ПОГАС", "В темноте светятся рассыпанные фишки. Кто нашёл, тот и хозяин"], "happy": [60.0, "СЧАСТЛИВЫЙ ЧАС", "Выигрыши в полтора раза больше, напитки за полцены"], "mask": [75.0, "НА БОРТУ НЕЗНАКОМЕЦ", "Он в маске и что-то предлагает. Найдите его"], "storm": [50.0, "ШТОРМОВОЙ БАНК", "Ставьте все вместе: наполните банк, и каждому по 250"], "thief": [38.0, "ДЕРЖИ ВОРА!", "Он бегает с мешком. Догоните и стукните"]}
const DEALS := {"coin": ["Монетка", "Дай сотню. Выпадет орёл, верну двести пятьдесят. Выпадет решка, просто улыбнусь"], "loan": ["Быстрые деньги", "Бери пятьсот прямо сейчас. Через две минуты заберу шестьсот. Не будет денег, запишу на тебя долг в тысячу"], "box": ["Чёрный ящик", "Полторы сотни, и он твой. Внутри может быть что угодно. Даже рыба"]}
var tabs: Array[CasinoTable] = []   # только у хозяина
var seat := {}               # номер -> [стол, место]
var fund := {}               # кто вышел и вернулся, получает своё
var crew: CasinoCrew
var _old := {}
func _ready() -> void:
	name = "Casino"; pid = "casino"; process_physics_priority = -10; words = {"again": "Ещё один вечер", "soon": "Скоро начнётся новый вечер"}; opt = {"mode": 0, "map": 0, "mod": 0, "bots": 0, "len": 0}
	rules = WildRules.new(); rules.g = self; me_ = CasinoMe.new(); me_.g = self; add_child(me_); ui = CasinoUI.new(); ui.g = self; play.hud.add_child(ui)
func deck() -> CasinoPlace: return play.place as CasinoPlace
func mode() -> String: return "last"
func mod() -> String: return ""
func teams() -> bool: return false
func needs_foe() -> bool: return false
func mname() -> String: return "БЕЗУМНОЕ КАЗИНО"
func mnote() -> String: return "Лайнер «Большой куш»"
func pname() -> String: return "лайнер"
func arms() -> Array: return ["chair", "fish", "beach", "candela"]
func buzz(id: int, k: int) -> bool: var b: Array = pub.get("buzz", {}).get(id, [-1, 0.0, 0]); return b[0] == k and float(b[1]) > clock
func gravity() -> float: return 0.42 if buzz(Net.me(), 1) else 1.0
func quick() -> float: return 1.28 if buzz(Net.me(), 0) else 1.0
func idle_text() -> String: return ""
func chips(id: int) -> int: return int(pub.get("chips", {}).get(id, 0))
func debt(id: int) -> int: return int(pub.get("debt", {}).get(id, 0))
func net(id: int) -> int: return chips(id) - debt(id)
func ev() -> String: var e: Dictionary = pub.get("ev", {}); return e.k if e and clock < float(e.t1) else ""
func seated(id: int) -> bool: return id in seat
func view(id: int) -> CasinoView: return deck().views[seat[id][0]] if id in seat and here() else null
# ---------- хозяин: вечер
func opening() -> void:
	super(); fund = {}; pub.merge({"map": "liner", "chips": {}, "debt": {}, "vip": {}, "hat": {}, "have": {}, "buzz": {}, "jack": 2000, "ev": {}, "lost": {}, "job": {}, "dance": {}, "until": 0.0}, true); _host(); _push()
func _host() -> void:
	S.merge({"next": clock + 70.0, "bag": [], "tea": {}, "lostt": clock + 20.0, "bell": {}, "dcool": 0.0, "wave": clock + 4.0, "owed": {}, "dirty": false, "bt": 0.0, "stat": {}}, true); tabs = []; for i in deck().info.tab.size(): tabs.append(CasinoTable.make(self, i, deck().info.tab[i]))
func close() -> void: tabs = []; fund = {}; super()
func _open(id: int) -> void:   # кошелёк новичку; вернувшемуся его прежний
	if id in pub.chips: return
	var f: Dictionary = fund.get(who(id), {}); pub.chips[id] = f.get("chips", START); pub.debt[id] = f.get("debt", 0); pub.have[id] = f.get("have", []); pub.hat[id] = f.get("hat", 0); if f.get("vip", false): pub.vip[id] = true
	S.stat[id] = {"best": 0, "win": 0, "lose": 0, "job": 0}
func joined(id: int) -> void: _open(id); _push(); for t in tabs: _to(id, &"_tab", [t.i, t.seats, t.st])
func gone(id: int) -> void:
	if on() and pub.has("chips") and id in pub.chips and multiplayer.is_server():
		for t in tabs: t.rise(id, true)
		var n: String = _old.get(id, ""); if n != "": fund[n] = {"chips": pub.chips[id], "debt": pub.debt[id], "vip": id in pub.vip, "have": pub.have.get(id, []), "hat": pub.hat.get(id, 0)}
		for k: String in ["chips", "debt", "vip", "hat", "have", "buzz", "job"]: pub[k].erase(id)
	super(id)
func set_opt(k: String, v: int) -> void: if multiplayer.is_server() and phase == "wait": opt[k] = v; pub.opt = opt; _push()
func evening() -> void:   # новый вечер: у всех по пятьсот, часы пошли
	if not multiplayer.is_server() or phase != "wait": return
	_clear(); for id: int in pub.chips.keys(): pub.chips.erase(id); _open(id)
	pub.until = clock + LENS[int(opt.len)] * 60.0 if int(opt.len) else 0.0; _push(); event("z_begin")
func _clear() -> void:
	fund = {}; for t in tabs: t.refund()
	_wipe_items(); for k: String in ["chips", "debt"]: for id: int in pub[k]: pub[k][id] = 0
	for k: String in ["vip", "hat", "have", "buzz", "job", "ev", "lost", "dance"]: pub[k] = {}
	pub.jack = 2000; pub.until = 0.0; _host(); for t in tabs: sync(t)
func total() -> void:   # итоги: сколько у кого осталось за вычетом долга
	if not multiplayer.is_server() or phase != "wait": return
	for t in tabs: t.refund()
	var l := []; for id: int in pub.chips: l.append({"id": id, "n": who(id), "kind": kind(id), "chips": chips(id), "debt": debt(id), "net": net(id), "s": S.stat.get(id, {})})
	l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.net > b.net); pub.alive = pub.chips.keys(); pub.res = {"l": l, "win": [l[0].id] if l else [], "f": {}}; pub.ev = {}; phase = "over"; S.left = 60.0; _push(); event("over", l[0].id if l else 0)
func again() -> void:
	if multiplayer.is_server() and phase == "over": phase = "wait"; pub.erase("res"); var ids: Array = pub.chips.keys(); _clear(); pub.chips = {}; for id: int in ids: _open(id)
	if multiplayer.is_server(): _push(); _all(&"_wake", [])
# ---------- хозяин: деньги. Всё проходит через эти четыре функции
func take(id: int, n: int) -> bool:
	if n <= 0 or chips(id) < n: return false
	pub.chips[id] -= n; S.dirty = true; if ev() == "storm": pub.ev.got = int(pub.ev.got) + n
	return true
func give(id: int, stake: int, back: int, t: CasinoTable, boost := true) -> int:
	if not id in pub.chips: return 0
	if boost and stake > 0 and back > stake and ev() == "happy": back += (back - stake) / 2
	if stake > 0 and back < stake and S.tea.get(id, false): back += (stake - back) / 2; S.tea.erase(id); _to(id, &"_tell", ["Чай гадалки вернул половину", 0])
	pub.chips[id] += maxi(0, back); S.dirty = true; if stake <= 0: return back
	var w := back - stake; var s: Dictionary = S.stat.get(id, {}); if s: s.best = maxi(s.best, w); s.win += maxi(0, w); s.lose += maxi(0, -w)
	if w != 0: event("z_win" if w > 0 else "z_lose", id, Vector3(w, t.i if t else -1, stake))
	return back
func pay(id: int, n: int, why: String) -> void: if id in pub.chips: pub.chips[id] += n; S.dirty = true; S.stat[id].job += n; _to(id, &"_tell", [why, n])
func jackpot(id: int) -> int:
	var n: int = pub.jack; pub.jack = 2000; if id in pub.chips: pub.chips[id] += n; S.dirty = true; S.stat[id].best = maxi(S.stat[id].best, n); event("z_jack", id, Vector3(n, seat.get(id, [0])[0], 0))
	return n
func feed_jack(n: int) -> void: pub.jack += n; S.dirty = true
func sync(t: CasinoTable) -> void: _all(&"_tab", [t.i, t.seats, t.st])
func tell(id: int, t: CasinoTable, h: Array) -> void: _to(id, &"_cards", [t.i, h])
# ---------- хозяин: просьбы
func do(w: String, a := []) -> void: _do.rpc_id(1, w, a)
func near(id: int, k: String, r := 3.0) -> bool: var p := body(id); return p != null and deck().info.use.any(func(q: Array) -> bool: return q[0] == k and WildPlace.v(q, 1).distance_to(p.position) < r)
@rpc("any_peer", "call_local", "reliable") func _do(w: String, a: Array) -> void:
	var id := _by(); if not multiplayer.is_server() or not here() or phase != "wait" or not id in pub.get("chips", {}) or a.size() > 4 or body(id) == null: return
	var n: int = int(a[0]) if a and typeof(a[0]) in [TYPE_INT, TYPE_FLOAT] else 0; var p := body(id)
	match w:
		"sit":
			if a.size() < 2 or n < 0 or n >= tabs.size() or typeof(a[1]) != TYPE_INT or seated(id): return
			if tabs[n].vip and not id in pub.vip: _to(id, &"_tell", ["Этот стол для своих. Пропуск продаёт горничная в лавке", 0]); return
			if deck().views[n].position.distance_to(p.position) < 3.6 and holds.get(id, {}).is_empty(): tabs[n].sit(id, a[1])
		"rise": for t in tabs: t.rise(id)
		"tab": if id in seat and a and typeof(a[0]) == TYPE_STRING: tabs[seat[id][0]].act(id, a[0], a.slice(1))
		"loan": if near(id, "cash") and debt(id) + OWE <= TOPDEBT: pub.chips[id] += LOAN; pub.debt[id] += OWE; S.dirty = true; event("z_cash", id, p.position)
		"repay": if near(id, "cash"): n = mini(mini(n, debt(id)), chips(id)); if n > 0: pub.chips[id] -= n; pub.debt[id] -= n; S.dirty = true; event("z_cash", id, p.position)
		"vip": if near(id, "shop") and not id in pub.vip and take(id, PASS): pub.vip[id] = true; _push(); event("z_vip", id, p.position)
		"hat":
			if not near(id, "shop") or n < 0 or n > HATS.size(): return
			if n > 0 and not n in pub.have.get(id, []): if not take(id, HATS[n - 1][1]): return
			if n > 0 and not n in pub.have.get(id, []): pub.have[id] = pub.have.get(id, []) + [n]; event("z_cash", id, p.position)
			pub.hat[id] = 0 if pub.hat.get(id, 0) == n else n; _push()
		"drink":
			if not near(id, "bar", 4.6) or n < 0 or n >= DRINKS.size(): return
			var c: int = DRINKS[n][1] / (2 if ev() == "happy" else 1); if not take(id, c): return
			var was: Array = pub.buzz.get(id, [-1, 0.0, 0]); var k: int = was[2] if float(was[1]) > clock - 60.0 else 0; pub.buzz[id] = [n, clock + 75.0, 0 if n == 4 else k + int(n < 3)]; if n == 3: S.tea[id] = true
			_push(); event("z_drink", id, p.position)
		"tray": if near(id, "tray") and not id in pub.job and holds.get(id, {}).is_empty() and not holder_of(id): var o := make("tray", p.position + Vector3(0, 0.8, 0)); _put(id, {"t": "i", "id": o.iid, "mode": "hold"}); pub.job[id] = [randi() % guests(), 3]; _push()
		"dance":
			var q: Dictionary = pub.dance; if not near(id, "dance", 3.6) or seated(id): return
			if q.is_empty() and S.dcool < clock: pub.dance = {"t0": clock + 5.0, "seq": range(20).map(func(_i: int) -> int: return randi() % 4), "who": {id: 0}, "hit": {}}; _push(); event("z_dance", id)
			elif q and clock < q.t0 and not id in q.who: q.who[id] = 0; _push()
		"step":   # шаг засчитан, если вовремя и в ту сторону
			var q: Dictionary = pub.dance; if a.size() < 3 or q.is_empty() or not id in q.who or n < 0 or n >= q.seq.size() or typeof(a[2]) != TYPE_FLOAT: return
			if absf(float(a[2]) - float(q.t0) - n * BEAT) < 0.24 and absf(clock - float(a[2])) < 0.6 and a[1] == q.seq[n] and not [id, n] in q.hit: q.hit[[id, n]] = true; q.who[id] += 1
		"bell": if near(id, "bell", 2.0) and float(S.bell.get(id, -99.0)) < clock - 75.0: S.bell[id] = clock; var big := ev() == "roll"; pay(id, 300 if big else 150, "Рында звонила в самую качку!" if big else "Рында спасена, капитан платит"); event("z_bell", id, p.position)
		"deal": _deal(id, p)
		"evening": if id == 1: evening()
		"total": if id == 1: total()
const BEAT := 0.55
func guests() -> int: return deck().info.path.size()
func _deal(id: int, p: Player) -> void:
	var e: Dictionary = pub.ev; if ev() != "mask" or id in e.done or WildPlace.v(e.at).distance_to(p.position) > 3.0: return
	match String(e.deal):
		"coin":
			if not take(id, 100): return
			var ok := randf() < 0.5; if ok: pub.chips[id] += 250
			_to(id, &"_tell", ["Орёл! Незнакомец морщится" if ok else "Решка. Незнакомец улыбается", 150 if ok else -100])
		"loan": pub.chips[id] += 500; S.owed[id] = clock + 120.0; _to(id, &"_tell", ["Две минуты пошли. Верните шестьсот", 500])
		"box":
			if not take(id, 150): return
			var r := randf(); var h := randi_range(1, HATS.size())
			if r < 0.30: _to(id, &"_tell", ["В ящике дохлая рыба. Зато какая", -150]); make("fish", p.position + Vector3(0, 1.2, 0), Vector3.UP * 3.0)
			elif r < 0.60: pub.chips[id] += 300; _to(id, &"_tell", ["В ящике фишки!", 150])
			elif r < 0.85:
				if not h in pub.have.get(id, []): pub.have[id] = pub.have.get(id, []) + [h]
				pub.hat[id] = h; _to(id, &"_tell", ["В ящике %s. Как раз по размеру" % HATS[h - 1][0], 0])
			elif r < 0.95: pub.vip[id] = true; _to(id, &"_tell", ["Пропуск к столам для своих!", 0])
			else: pub.chips[id] += 1000; _to(id, &"_tell", ["Ящик набит фишками!", 850])
	e.done.append(id); S.dirty = true; _push(); event("z_deal", id, p.position)
# ---------- хозяин: удары и предметы
func knock(z: int, v: Vector3, b: float, kd: String, by: int) -> void:
	if z in seat: if by == 0: return
	if by and buzz(by, 2): v *= 1.5; b *= 2.0
	super(z, v, b, kd, by)
func _strike(id: int, p: Player, w: String, v: Vector3) -> void:
	super(id, p, w, v); if ev() != "thief" or pub.ev.get("by", 0): return
	var e: Vector3 = deck().guest(-1, clock)[0] - p.position; if (e * Vector3(1, 0, 1)).length() < 2.0 and absf(e.y) < 1.5: pub.ev.by = id; pub.ev.t1 = clock + 0.1; pay(id, 150, "Вор пойман! Награда"); event("z_caught", id, p.position + e)
func _jobs(d: float) -> void:
	for id: int in pub.job.keys():
		var h: Dictionary = holds.get(id, {}); var j: Array = pub.job[id]; var p := body(id)
		if h.get("t", "") != "i" or not h.id in items or items[h.id].k != "tray":
			pub.job.erase(id); _push(); if j[1] > 0: _to(id, &"_tell", ["Поднос потерян, заказ пропал", 0])
			continue
		if p and deck().guest(j[0], clock)[0].distance_to(p.position) < 2.0:
			j[1] -= 1; pay(id, randi_range(35, 60), "Чаевые"); event("z_served", id, deck().guest(j[0], clock)[0]); if j[1] <= 0: pub.job.erase(id); kill(items[h.id]); _to(id, &"_tell", ["Поднос пуст. Можно взять следующий", 0])
			else: j[0] = (j[0] + randi_range(1, guests() - 1)) % guests()
			_push()
	for o: WildItem in items.values(): if o.k == "tray" and not item_holder(o.iid) and o.ttl <= 0.0: o.ttl = 9.0
	var l: Dictionary = pub.lost
	if l.is_empty():
		if S.lostt < clock: var n: int = randi() % deck().info.lost.size(); var o := make("watch", WildPlace.v(deck().info.lost[n]) + Vector3(0, 0.3, 0)); pub.lost = {"i": o.iid, "g": randi() % guests(), "at": n}; _push(); event("z_lost", l.get("g", 0))
	elif not l.i in items: pub.lost = {}; S.lostt = clock + 30.0; _push()
	else: var h := item_holder(l.i); if h and body(h) and deck().guest(l.g, clock)[0].distance_to(body(h).position) < 2.0: pay(h, 120, "Часы вернулись к хозяйке"); kill(items[l.i]); event("z_served", h, deck().guest(l.g, clock)[0])
	for id: int in S.owed.keys():
		if float(S.owed[id]) > clock: continue
		S.owed.erase(id); if not id in pub.chips: continue
		if chips(id) >= 600: pub.chips[id] -= 600; _to(id, &"_tell", ["Незнакомец забрал свои шестьсот", -600])
		else: pub.debt[id] += 1000; _to(id, &"_tell", ["Денег нет. Незнакомец записал долг в тысячу", 0])
		S.dirty = true
	if pub.dance and clock > float(pub.dance.t0) + pub.dance.seq.size() * BEAT + 0.6:
		var w: Dictionary = pub.dance.who; var top := 0; for id: int in w: if int(w[id]) > (int(w[top]) if top else -1): top = id
		for id: int in w: if id in pub.chips: pay(id, int(w[id]) * 4 + (50 if id == top and w.size() > 1 else 0), "Танец: %d из %d%s" % [w[id], pub.dance.seq.size(), ", лучший на площадке!" if id == top and w.size() > 1 else ""])
		S.dcool = clock + 25.0; pub.dance = {}; _push(); event("z_danced", top)
	S.wave -= d
	if S.wave < 0.0:   # волны бьют по брусу над водой
		S.wave = randf_range(2.6, 4.2); var sd := -1.0 if randf() < 0.5 else 1.0; event("z_wave", int(sd), Vector3(40, 0, 0)); await get_tree().create_timer(0.8).timeout; if not here() or S.is_empty(): return
		for id: int in folk: var p := body(id); if p and p.position.x > 36.4 and absf(p.position.z) < 1.0 and p.is_on_floor() and randf() < 0.7: knock(id, Vector3(randf_range(-0.6, 0.6), 1.2, sd * randf_range(2.0, 3.0)), 12.0, "world", 0)
# ---------- хозяин: события
func call_ev(k: String) -> void:
	var e := {"k": k, "t0": clock, "t1": clock + float(EV[k][0])}
	match k:
		"mask": var P: Array = deck().info.path.pick_random(); e.at = P.pick_random(); e.deal = DEALS.keys().pick_random(); e.done = []
		"storm": e.got = 0; e.goal = 250 * maxi(1, pub.chips.size())
		"dark": e.glow = []; for P: Array in deck().info.path.slice(0, 4): for q: Array in P: if e.glow.size() < 14 and randf() < 0.75: e.glow.append([q[0] + randf_range(-0.5, 0.5), 0.05, q[2] + randf_range(-0.5, 0.5)])
		"roll": S.lurch = clock + 3.0
	pub.ev = e; _push(); event("z_ev")
func _events(_d: float) -> void:
	var e: Dictionary = pub.ev
	if e.is_empty():
		if clock < S.next: return
		if S.bag.is_empty(): S.bag = EV.keys(); S.bag.shuffle()
		call_ev(S.bag.pop_back()); return
	if clock >= float(e.t1):
		if e.k == "storm":
			if e.got >= e.goal: for id: int in pub.chips: pay(id, 250, "Штормовой банк взят вместе!")
			else: _all(&"_tell", ["Банк не наполнился. Море забрало своё", 0])
		if e.k == "thief" and not e.get("by", 0): var n: int = pub.jack / 3; pub.jack -= n; S.dirty = true; _all(&"_tell", ["Вор ушёл и унёс из большого куша %d" % n, 0])
		pub.ev = {}; S.next = clock + randf_range(75.0, 130.0); _push(); event("z_evend"); return
	match String(e.k):
		"roll":
			if clock > S.lurch and clock < float(e.t1) - 2.0:
				S.lurch = clock + 2.9; var v := Vector3(randf_range(-1.2, 1.2), 0, signf(deck().roll.x) if absf(deck().roll.x) > 0.004 else 1.0).normalized(); event("z_lurch", 0, v)
				for id: int in folk:
					var p := body(id); if p == null or id in seat: continue
					var run := Vector2(p.velocity.x, p.velocity.z).length() > 4.2; knock(id, v * (4.6 if run else 2.8) + Vector3.UP * (2.2 if run else 0.6), 55.0 if run else 16.0, "world", 0); if run and id in pub.job: let(id)
				for o: WildItem in items.values(): if not item_holder(o.iid): o.sleeping = false; o.linear_velocity += v * 4.0 + Vector3.UP
		"dark":
			for id: int in folk:
				var p := body(id); if p == null or not id in pub.chips: continue
				for j in e.glow.size(): var q: Array = e.glow[j]; if q and WildPlace.v(q).distance_to(p.position) < 0.85: e.glow[j] = []; pay(id, 25, "Нашлась фишка"); _push(); event("z_found", id, p.position)
func _physics_process(d: float) -> void:
	super(d); if not here(): return
	var k := ev(); deck().gale = float(k == "roll"); deck().out_ = float(k == "dark")
	if not multiplayer.is_server() or S.is_empty() or not S.has("next"): return
	for id: int in Net.players: _old[id] = Net.players[id].name
	if phase == "wait":
		for t in tabs: t.tick(d)
		_events(d); _jobs(d); if float(pub.until) > 0.0 and clock >= float(pub.until): total()
	S.bt -= d; if S.dirty and S.bt <= 0.0: S.dirty = false; S.bt = 0.15; _all(&"_bank", [pub.chips, pub.debt, pub.jack, pub.ev.get("got", 0)])
func _feed(d: float) -> void: if ev() != "roll": super(d)
# ---------- у всех
@rpc("authority", "call_local", "reliable") func _bank(c: Dictionary, b: Dictionary, j: int, got: int) -> void: pub.chips = c; pub.debt = b; pub.jack = j; if pub.get("ev", {}): pub.ev.got = got
@rpc("authority", "call_local", "reliable") func _tab(i: int, s: Array, t: Dictionary) -> void:
	if not here() or i >= deck().views.size(): return
	var v := deck().views[i]; if multiplayer.is_server(): s = s.duplicate(); t = t.duplicate(true)
	v.apply(s, t); for id: int in seat.keys(): if seat[id][0] == i and not id in s: seat.erase(id); _up(id)
	for j in s.size(): var id: int = s[j]; if id > 0 and not id in seat: seat[id] = [i, j]; _down(id, v, j)
	ui.refresh()
func _down(id: int, v: CasinoView, j: int) -> void:
	var p := body(id); if p == null: return
	p.pose = "sit" if v.k in ["jack", "poker", "slot"] else ""; if id == Net.me(): var x := v.global_transform * v.seat(j); p.pin = func() -> Transform3D: return x
func _up(id: int) -> void: var p := body(id); if p: p.pose = ""; if id == Net.me(): p.pin = Callable(); p.velocity = Vector3.ZERO; p.position += p.body.global_basis.z.normalized() * 0.45 if p.position.y > 0.2 else Vector3.ZERO; p.position.y = maxf(0.1, p.position.y - 0.3)
@rpc("authority", "call_local", "reliable") func _cards(i: int, h: Array) -> void: if here() and i < deck().views.size(): deck().views[i].mine = h
@rpc("authority", "call_local", "reliable") func _tell(t: String, n: int) -> void: if here(): (ui as CasinoUI).tell(t, n)
func arrived() -> void: seat = {}; super(); crew = CasinoCrew.new(); crew.g = self; deck().add_child(crew)
func leave() -> void:
	for id: int in folk: if is_instance_valid(folk[id]): crew_hat(id, 0)
	if play.me(): play.me().body.visible = true
	seat = {}; crew = null; RenderingServer.global_shader_parameter_set("flash", 0.0); RenderingServer.global_shader_parameter_set("power", 1.0); super()
func _clown() -> void: host_clown = Clown.new(); map().add_child(host_clown); host_clown.scale = Vector3.ONE * 1.25; host_clown.set_meta("y", 1.1); host_clown.position = Vector3(17, 1.1, 8.0)
func crew_hat(id: int, n: int) -> void:   # шляпа из лавки на голове зверя
	var q := body(id); if q == null or q.get_meta("hatn", 0) == n: return
	q.set_meta("hatn", n); var o: Node = q.get_meta("hat", null) if q.has_meta("hat") else null; if is_instance_valid(o): o.queue_free()
	if n <= 0: return
	var b := BoneAttachment3D.new(); q.body.skel.add_child(b); b.bone_idx = Animal.HEAD; var m := Kit.kart("c_z_h%d" % n); m.layers = 2; b.add_child(m); m.transform = Transform3D(Basis(Vector3.RIGHT, -0.08).scaled(Vector3.ONE * 1.35), Vector3(0, 0.33, 0)); q.set_meta("hat", b)
func _got(ph: String, p: Dictionary, c: float) -> void: super(ph, p, c); if here() and p.has("hat"): for id: int in folk: crew_hat(id, int(p.hat.get(id, 0)))
func _enter(ph: String) -> void:
	ui.phase_(ph); map().wipe(); if ph == "wait": say("z_intro")
	elif ph == "over": _tune = "-"; _music("m_wwin")
func fx(e: String, id: int, p: Vector3) -> void:
	var u := ui as CasinoUI; var me := id == Net.me()
	match e:
		"z_win", "z_lose":
			var w := int(p.x); var v := deck().views[int(p.y)] if p.y >= 0 and p.y < deck().views.size() else null; if me: u.won(w)
			if v: var big := w >= 1000 or w >= 10 * int(p.z) and w >= 200; Snd.at(("z_big" if big else "z_win1") if w > 0 else "z_lose1", v, 0.0 if me else -8.0); if w > 0: v.cheer(Color(3, 2.2, 0.7)); if big: deck().neon.win = 4.0; crew.joy(v.global_position); u.feed_text("%s выигрывает %d" % [who(id), w], UI.GOLD); say("z_bigwin")
			if me and chips(id) < 5: say("z_broke")
		"z_jack": deck().neon.win = 12.0; u.head("БОЛЬШОЙ КУШ!", "%s забирает %d" % [who(id), int(p.x)], UI.GOLD, 6.0); crew.joy(Vector3.ZERO, 60.0); Snd.play("z_jackpot", 0.0); say("z_jack"); for v in deck().views: v.cheer(Color(3, 2.4, 0.6))
		"z_ev": var k := String(pub.ev.k); u.head(EV[k][1], EV[k][2], UI.GOLD, 5.0); say("z_ev_" + k); Snd.play({"roll": "z_horn", "dark": "z_off", "happy": "z_happy", "mask": "z_mask", "storm": "z_horn", "thief": "z_whist"}[k], -4.0); if k == "dark": crew.fear()
		"z_evend": if deck()._drk > 0.5: Snd.play("z_on", -4.0)
		"z_begin": u.head("ВЕЧЕР НАЧАЛСЯ", "По %d фишек каждому. Удачи!" % START, UI.GOLD, 4.0); say("z_begin"); Snd.play("z_happy", -4.0)
		"z_lurch": Snd.play("z_creak", -3.0, randf_range(0.85, 1.1)); if play.me(): play.me().shake(0.45)
		"z_wave": Snd.at("z_splash", deck().views[0] if false else map().tide, -4.0); for i in 3: WildFx.puff(self, Vector3(38.0 + i * 2.2, -0.6, id * 1.3), 26, Color(0.8, 0.9, 1.0, 0.8), 0.16, 6.5, "dot")
		"z_cash", "z_vip": WildFx.at(self, "z_cash", p, -2.0); if e == "z_vip": u.feed_text("%s теперь среди своих" % who(id), UI.GOLD)
		"z_drink": WildFx.at(self, "z_glass", p, -2.0); WildFx.puff(self, p + Vector3(0, 0.9, 0), 14, Color(1.6, 1.2, 0.5), 0.05, 1.4, "dot"); crew.pour()
		"z_bell": WildFx.at(self, "z_bell", p, 4.0); u.feed_text("%s звонит в рынду" % who(id), UI.GOLD)
		"z_caught": WildFx.puff(self, p + Vector3(0, 0.7, 0), 50, Color(3, 2.2, 0.6), 0.1, 5.0, "star"); WildFx.at(self, "z_big", p); u.head("ВОР ПОЙМАН", who(id), UI.GOLD, 3.0); say("z_caught")
		"z_served", "z_found": WildFx.at(self, "z_coin", p, -2.0); WildFx.puff(self, p + Vector3(0, 0.8, 0), 16, Color(3, 2.2, 0.6), 0.07, 2.4, "star"); if e == "z_served": crew.thank(p)
		"z_deal": WildFx.at(self, "z_mask", p, -4.0)
		"z_danced": if id: u.feed_text("Танец окончен. Лучше всех %s" % who(id), UI.GOLD); crew.joy(WildPlace.v(deck().info.floor))
		"z_dance", "z_lost": if e == "z_lost": u.feed_text("Гостья потеряла часы: они %s. Награда 120" % CasinoUI.LOST[int(pub.lost.get("at", 0))], WildUI.BONE)
		_: super(e, id, p)
func _process(d: float) -> void:
	super(d); if not here(): return
	var p := play.me(); if p == null: return
	deck().neon.want = int(pub.get("jack", 2000)); var r := CasinoPlace.room(p.position); if phase == "wait": _music("m_z_deck" if r == "deck" else "m_z_dark" if ev() == "dark" else "m_z_bar" if r == "bar" else "m_z_vip" if r == "vip" else "m_z_hall")
