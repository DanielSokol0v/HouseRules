class_name CasinoTable extends RefCounted
# один стол у хозяина комнаты: принимает ставки, крутит, раздаёт и платит. Наружу уходит только st, закрытое лежит в hid
const SEATS := {"roul": 6, "craps": 6, "jack": 5, "poker": 6, "slot": 1}
const CHIP := [5, 25, 100, 500]
const GUEST := ["Барон Кефир", "Мадам Клякса", "Граф Пельмень", "Тётя Рюмка", "Сэр Скрепка", "Дон Бублик", "Леди Моль", "Маэстро Хрящ"]
const FEW := {"roul": 2000, "craps": 2000, "jack": 1000, "slot": 500}   # больше за раз не принимают; за дорогими столами вдесятеро
var g: Object                # Casino: take(id, n), give(id, stake, back, стол), sync(стол), tell(id, стол, карты)
var i := 0
var k := "roul"
var skin := ""               # вид автомата
var vip := false
var seats: Array = []
var st := {}
var hid := {}
static func make(g_: Object, i_: int, q: Dictionary) -> CasinoTable:
	var t := CasinoTable.new(); t.g = g_; t.i = i_; t.k = q.k; t.vip = q.get("vip", false); t.skin = q.get("skin", ""); t.seats.resize(SEATS[t.k]); t.seats.fill(0); t.fresh(); return t
static func cells(k_: String) -> Dictionary:   # ставка -> где она на сукне, доли ширины и высоты
	var r := {}
	if k_ == "roul":
		var f := func(n: String, x: float, y: float, w: float, h: float) -> void: r[n] = Rect2(x / 14.0, y / 5.0, w / 14.0, h / 5.0)
		f.call("n0", 0, 0, 1, 3); for n in range(1, 37): f.call("n%d" % n, 1 + (n - 1) / 3, 2 - (n - 1) % 3, 1, 1)
		for j in 3: f.call("c%d" % (j + 1), 13, 2 - j, 1, 1); f.call("d%d" % (j + 1), 1 + j * 4, 3, 4, 1)
		for j in 6: f.call(["low", "even", "red", "black", "odd", "high"][j], 1 + j * 2, 4, 2, 1)
	elif k_ == "craps":
		for j in 6: r[["p4", "p5", "p6", "p8", "p9", "p10"][j]] = Rect2(j / 6.0, 0, 1 / 6.0, 0.3)
		r.field = Rect2(0, 0.3, 7 / 12.0, 0.2); r.seven = Rect2(7 / 12.0, 0.3, 2.5 / 12.0, 0.2); r.craps = Rect2(9.5 / 12.0, 0.3, 2.5 / 12.0, 0.2); r.dont = Rect2(0, 0.5, 1, 0.25); r["pass"] = Rect2(0, 0.75, 1, 0.25)
	return r
func few() -> int: return FEW.get(k, 1000) * (10 if vip else 1)
func least() -> int: return 100 if vip else 5
func sync() -> void: g.sync(self)
func men() -> Array: return seats.filter(func(q: int) -> bool: return q > 0)
func fresh() -> void:
	hid = {"deck": [], "ready": {}}
	match k:
		"roul": st = {"ph": "bet", "left": -1.0, "bets": {}, "hist": st.get("hist", []), "win": {}}
		"craps": st = {"ph": "bet", "left": -1.0, "bets": {}, "point": 0, "dice": [3, 4], "who": 0, "win": {}, "n": 0}
		"jack": st = {"ph": "bet", "left": -1.0, "bets": {}, "hands": {}, "dl": [], "turn": 0, "win": {}}
		"poker": st = {"ph": "wait", "left": 4.0, "com": [], "put": {}, "now": {}, "out": [], "all": [], "turn": 0, "bb": 100 if vip else 20, "need": 0, "btn": 0, "ord": [], "show": {}, "win": {}, "purse": {}, "names": {}}
		"slot": st = {"ph": "idle", "left": 0.0, "at": [0, 5, 9], "bet": 0, "win": 0, "what": "", "n": 0}
func sit(id: int, s: int) -> bool:
	if s < 0 or s >= seats.size() or id in seats or (seats[s] != 0 and not (seats[s] < 0 and st.ph == "wait")): return false
	seats[s] = id; sync(); return true
func rise(id: int, lost := false) -> void:   # встал из-за стола; lost: ушёл из игры совсем
	var s := seats.find(id); if s < 0: return
	seats[s] = 0
	match k:
		"poker":
			if st.ph == "bet" and id in st.ord and not id in st.out:
				st.out.append(id); if st.turn == id: _next()
			elif _alive().size() < 2: _finish()
		"jack":
			if st.turn == id: _turn()
			elif st.ph == "bet" and not lost and id in st.bets: g.give(id, 0, st.bets[id], self); st.bets.erase(id)
		"craps": if st.who == id: st.who = men()[0] if men() else 0
		"slot": if st.ph == "bonus": _chest(randi() % 3)
	if lost: for b: Dictionary in (st.bets.values() if k in ["roul", "craps"] else []): b.erase(id)
	hid.ready.erase(id); if k == "poker" and men().is_empty() and st.ph == "wait": seats.fill(0)
	sync()
func refund() -> void:   # вечер кончился: ставки возвращаются, все встают
	if k in ["roul", "craps"]: for b: Dictionary in st.bets.values(): for id: int in b: g.give(id, 0, b[id], self)
	if k == "jack" and st.ph != "done": for id: int in st.bets: g.give(id, 0, st.bets[id], self)
	if k == "poker" and st.ph in ["bet", "run"]: for id: int in st.put: if id > 0: g.give(id, 0, st.put[id], self)
	seats.fill(0); fresh(); sync()
func act(id: int, w: String, a: Array) -> void:
	if not id in seats: return
	match k:
		"roul", "craps": _felt(id, w, a)
		"jack": _jack(id, w, a)
		"poker": _poker(id, w, a)
		"slot": _slot(id, w, a)
func _num(a: Array, j := 0) -> int: return int(a[j]) if a.size() > j and typeof(a[j]) in [TYPE_INT, TYPE_FLOAT] else 0
# ---------- рулетка и кости: фишки на клетках
func mine(id: int) -> int:
	var s := 0; for b: Dictionary in st.bets.values(): s += int(b.get(id, 0))
	return s
func _felt(id: int, w: String, a: Array) -> void:
	if st.ph != "bet": return
	match w:
		"bet":
			if a.size() < 2 or typeof(a[0]) != TYPE_STRING: return
			var c: String = a[0]; var n := _num(a, 1); if not n in CHIP or n < least() or not c in (Luck.roul_keys() if k == "roul" else Luck.CRAPS) or mine(id) + n > few(): return
			if k == "craps" and st.point and c in ["pass", "dont"]: return
			if not g.take(id, n): return
			if not c in st.bets: st.bets[c] = {}
			st.bets[c][id] = int(st.bets[c].get(id, 0)) + n; hid.ready.erase(id)
			if k == "craps" and not st.who: st.who = id
			if st.left < 0.0: st.left = 24.0
			sync()
		"clear":
			for c: String in st.bets.keys():
				if not id in st.bets[c] or k == "craps" and st.point and c in ["pass", "dont"]: continue
				g.give(id, 0, st.bets[c][id], self); st.bets[c].erase(id); if st.bets[c].is_empty(): st.bets.erase(c)
			if st.bets.is_empty(): st.left = -1.0
			sync()
		"go":   # все поставили: не ждём; кости бросает тот, чья очередь
			hid.ready[id] = true; if k == "craps" and id == st.who and st.bets or men().all(func(q: int) -> bool: return q in hid.ready or mine(q) == 0) and st.bets: st.left = 0.0
func _settle(f: Callable) -> void:   # f(клетка) -> сколько ставок вернуть, -1 оставить
	st.win = {}; var put := {}
	for c: String in st.bets.keys():
		var m: float = f.call(c); if m < 0.0: continue
		for id: int in st.bets[c]: st.win[id] = int(st.win.get(id, 0)) + int(floor(st.bets[c][id] * m)); put[id] = int(put.get(id, 0)) + st.bets[c][id]
		st.bets.erase(c)
	for id: int in st.win: st.win[id] = g.give(id, put[id], st.win[id], self)
# ---------- очко
func _card() -> int:
	if hid.deck.size() < 20: hid.deck = Luck.shoe(6)
	return hid.deck.pop_back()
func _jack(id: int, w: String, a: Array) -> void:
	if st.ph == "bet":
		if w == "bet": var n := _num(a); if n in CHIP and n >= least() and int(st.bets.get(id, 0)) + n <= few() and g.take(id, n): st.bets[id] = int(st.bets.get(id, 0)) + n; hid.ready.erase(id); if st.left < 0.0: st.left = 18.0
		if w == "clear" and id in st.bets: g.give(id, 0, st.bets[id], self); st.bets.erase(id); if st.bets.is_empty(): st.left = -1.0
		if w == "go" and id in st.bets: hid.ready[id] = true; if men().all(func(q: int) -> bool: return q in hid.ready or not q in st.bets): st.left = 0.0
		sync(); return
	if st.ph != "play" or st.turn != id: return
	var h: Array = st.hands[id]
	match w:
		"hit": h.append(_card()); st.left = 20.0; if Luck.jack(h)[0] >= 21: _turn(); return
		"stand": _turn(); return
		"double": if h.size() == 2 and g.take(id, st.bets[id]): st.bets[id] *= 2; h.append(_card()); sync(); _turn(); return
	sync()
func _turn() -> void:   # чей теперь ход; никого: дилер
	var l: Array = st.hands.keys(); var j := l.find(st.turn) + 1 if st.turn else 0
	while j < l.size() and Luck.jack(st.hands[l[j]])[0] >= 21: j += 1
	st.turn = l[j] if j < l.size() else 0; st.left = 20.0 if st.turn else 1.1
	if not st.turn: st.ph = "deal"; st.dl[1] = hid.hole
	sync()
func _jack_tick() -> void:
	match st.ph:
		"bet":
			st.ph = "play"; st.hands = {}; st.win = {}; st.turn = 0; var s := []; for q: int in seats: if q in st.bets: s.append(q)
			for q: int in st.bets.keys(): if not q in s: st.bets.erase(q)
			if s.is_empty(): fresh(); sync(); return
			for q: int in s: st.hands[q] = [_card(), _card()]
			st.dl = [_card(), -1]; hid.hole = _card(); st.left = 1.6; st.ph = "open"; sync()
		"open":
			st.ph = "play"; if Luck.natural([st.dl[0], hid.hole]): st.turn = st.hands.keys()[-1]
			_turn()
		"play": _turn()   # долго думал
		"deal":
			var need: bool = st.hands.values().any(func(h: Array) -> bool: return Luck.jack(h)[0] <= 21 and not Luck.natural(h))
			if need and Luck.jack(st.dl)[0] < 17: st.dl.append(_card()); st.left = 0.9; sync(); return
			for q: int in st.hands: st.win[q] = g.give(q, st.bets[q], int(floor(st.bets[q] * Luck.bj_pay(st.hands[q], st.dl))), self)
			st.ph = "done"; st.left = 5.0; sync()
		"done": fresh(); sync()
# ---------- автомат
func _slot(id: int, w: String, a: Array) -> void:
	if w == "spin" and st.ph == "idle":
		var n := _num(a); if not n in [5, 25, 100, 500] or n > few() or n < least() or not g.take(id, n): return
		var at := Luck.spin(skin); var r := Luck.slot(skin, at); st = {"ph": "spin", "left": 2.7, "at": at, "bet": n, "win": 0, "what": r[1], "n": st.n + 1}; hid.r = r; hid.id = id; g.feed_jack(maxi(1, n * 3 / 100)); sync()
	elif w == "pick" and st.ph == "bonus": _chest(_num(a))
func _chest(j: int) -> void:
	if j < 0 or j > 2: return
	st.pick = j; st.chest = hid.chest; st.win = g.give(hid.id, st.bet, st.bet * int(hid.chest[j]), self); st.ph = "show"; st.left = 3.0; sync()
func _slot_tick() -> void:
	match st.ph:
		"spin":
			if st.what == "bonus": hid.chest = Luck.CHESTS.duplicate(); hid.chest.shuffle(); st.ph = "bonus"; st.left = 12.0
			elif st.what == "jack": st.win = g.jackpot(hid.id); st.ph = "show"; st.left = 6.0
			else: st.win = g.give(hid.id, st.bet, st.bet * int(hid.r[0]), self); st.ph = "show"; st.left = 1.0 if st.win == 0 else 1.8
		"bonus": _chest(randi() % 3); return
		"show": st.ph = "idle"
	sync()
# ---------- покер
func purse(id: int) -> int: return g.chips(id) if id > 0 else int(st.purse.get(id, 0))
func _bet(id: int, n: int) -> int:   # сколько правда поставил
	n = mini(n, purse(id)); if n <= 0: return 0
	if id > 0: if not g.take(id, n): return 0
	if id < 0: st.purse[id] -= n
	st.put[id] = int(st.put.get(id, 0)) + n; st.now[id] = int(st.now.get(id, 0)) + n; if purse(id) <= 0: st.all.append(id)
	return n
func _alive() -> Array: return st.ord.filter(func(q: int) -> bool: return not q in st.out)
func _deal() -> void:
	for j in seats.size(): if seats[j] < 0: seats[j] = 0
	var h := men().filter(func(q: int) -> bool: return g.chips(q) >= st.bb); if h.is_empty(): st.left = 3.0; sync(); return
	var pu: Dictionary = st.purse; var nm: Dictionary = st.names; var b := 0
	for j in seats.size(): if seats[j] == 0 and h.size() + b < 4: b += 1; seats[j] = -b; if int(pu.get(-b, 0)) < st.bb * 10: pu[-b] = st.bb * randi_range(40, 80); nm[-b] = GUEST.pick_random()
	var bt: int = st.btn; fresh(); st.purse = pu; st.names = nm; hid.hole = {}; hid.acted = {}; hid.deck = Luck.shoe()
	for j in range(1, seats.size() + 1): var s := (bt + j) % seats.size(); if seats[s] < 0 or seats[s] in h: bt = s; break
	st.btn = bt; for j in range(1, seats.size() + 1): var q: int = seats[(bt + j) % seats.size()]; if q < 0 or q in h: st.ord.append(q)
	for q: int in st.ord: hid.hole[q] = [hid.deck.pop_back(), hid.deck.pop_back()]; if q > 0: g.tell(q, self, hid.hole[q])
	st.ph = "bet"; _bet(st.ord[0], st.bb / 2); _bet(st.ord[1], st.bb); st.need = st.bb; st.raise = st.bb; st.turn = st.ord[1]; _next()
func _poker(id: int, w: String, a: Array) -> void:
	if st.ph != "bet" or st.turn != id: return
	var call_: int = st.need - int(st.now.get(id, 0))
	match w:
		"fold": st.out.append(id)
		"call": _bet(id, call_)
		"raise":
			var up := maxi(_num(a), st.raise); var was: int = st.need; _bet(id, call_ + up); st.need = maxi(st.need, int(st.now.get(id, 0))); if st.need - was >= st.raise: st.raise = st.need - was
			if st.need > was: hid.acted = {}
		_: return
	hid.acted[id] = true; st.last = [id, w]; _next()
func _next() -> void:
	var l := _alive(); if l.size() < 2: _finish(); return
	var can := l.filter(func(q: int) -> bool: return not q in st.all); var j: int = st.ord.find(st.turn)
	for e in range(1, st.ord.size() + 1):
		var q: int = st.ord[(j + e) % st.ord.size()]; if not q in can or q in hid.acted and int(st.now.get(q, 0)) >= st.need: continue
		if can.size() == 1 and int(st.now.get(q, 0)) >= st.need: continue
		st.turn = q; st.left = 25.0 if q > 0 else randf_range(1.0, 2.6); sync(); return
	_street(can.size() < 2)
func _street(run: bool) -> void:   # следующая улица; run: ставить больше некому, досдаём
	if st.com.size() >= 5: _finish(); return
	for e in (3 if st.com.is_empty() else 1): st.com.append(hid.deck.pop_back())
	st.now = {}; st.need = 0; st.raise = st.bb; hid.acted = {}; st.turn = st.ord[-1]
	if run: st.ph = "run"; st.left = 1.3; st.turn = 0; for q in _alive(): st.show[q] = hid.hole[q]
	if run: sync()
	else: _next()
func _finish() -> void:
	var l := _alive(); var pw := {}; st.win = {}
	if l.size() > 1: for q: int in l: pw[q] = Luck.best(hid.hole[q] + st.com); st.show[q] = hid.hole[q]
	else: for q: int in l: pw[q] = 1
	var w := Luck.share(st.put, st.out, pw)
	for q: int in w: st.win[q] = w[q]; if q > 0: g.give(q, st.put[q], w[q], self, false)
	for q: int in w: if q < 0: st.purse[q] += w[q]
	st.names_ = {}; if l.size() > 1: for q: int in l: st.names_[q] = Luck.hand_name(pw[q])
	st.ph = "done"; st.turn = 0; st.left = 6.0; sync()
func _think(id: int) -> void:   # кукла за столом: считает шансы на глаз, иногда блефует
	var call_: int = st.need - int(st.now.get(id, 0)); var pot := 0; for q: int in st.put: pot += st.put[q]
	var o := Luck.odds(hid.hole[id], st.com, _alive().size() - 1) + randf_range(-0.07, 0.07); var price := float(call_) / maxf(1.0, pot + call_); var fair := 1.0 / _alive().size()
	if o > fair * 1.55 and randf() < 0.6 or call_ == 0 and randf() < 0.07: _poker(id, "raise", [clampi(int(pot * randf_range(0.3, 0.7)) / st.bb * st.bb, st.bb, purse(id) + 1)])
	elif call_ == 0 or o > price * 1.05: _poker(id, "call", [])
	else: _poker(id, "fold", [])
func _poker_tick() -> void:
	match st.ph:
		"wait":
			if men(): _deal()
			else: st.left = 2.0
		"bet":
			if st.turn < 0: _think(st.turn)
			else: _poker(st.turn, "call" if int(st.now.get(st.turn, 0)) >= st.need else "fold", [])
		"run": _street(true)
		"done": st.ph = "wait"; st.left = 1.5; st.com = []; st.put = {}; st.now = {}; st.show = {}; st.win = {}; st.ord = []; st.out = []; st.all = []; sync()
# ---------- время
func tick(d: float) -> void:
	if st.left < 0.0 or st.ph == "idle": return
	st.left -= d; if st.left > 0.0: return
	st.left = 0.0
	match k:
		"roul":
			match st.ph:
				"bet": st.n = randi() % 37; st.ph = "spin"; st.left = 8.5; st.win = {}; hid.ready = {}
				"spin": _settle(func(c: String) -> float: return Luck.roul(c, st.n)); st.hist.push_front(st.n); st.hist = st.hist.slice(0, 12); st.ph = "done"; st.left = 4.5
				"done": st.ph = "bet"; st.left = -1.0; st.bets = {}
			sync()
		"craps":
			match st.ph:
				"bet": st.dice = [randi_range(1, 6), randi_range(1, 6)]; st.n += 1; st.ph = "roll"; st.left = 2.6; st.win = {}; hid.ready = {}
				"roll":
					var s: int = st.dice[0] + st.dice[1]; var p: int = st.point; _settle(func(c: String) -> float: return Luck.craps(c, s, p))
					if p == 0 and s in [4, 5, 6, 8, 9, 10]: st.point = s
					elif p and s in [p, 7]:
						st.point = 0; if s == 7 and men(): st.who = men()[(men().find(st.who) + 1) % men().size()]   # кости переходят дальше
					st.ph = "done"; st.left = 3.0
				"done": st.ph = "bet"; st.left = 20.0 if st.bets else -1.0
			sync()
		"jack": _jack_tick()
		"slot": _slot_tick()
		"poker": _poker_tick()
