class_name Luck
# чистая математика казино, без сцены и сети: рулетка, карты, покер, кости, автоматы. Проверка: tests/luck.gd
# ---------- рулетка: европейская, один ноль
const WHEEL := [0, 32, 15, 19, 4, 21, 2, 25, 17, 34, 6, 27, 13, 36, 11, 30, 8, 23, 10, 5, 24, 16, 33, 1, 20, 14, 31, 9, 22, 18, 29, 7, 28, 12, 35, 3, 26]
const RED := [1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36]
static func roul_keys() -> Array: return range(37).map(func(i: int) -> String: return "n%d" % i) + ["red", "black", "odd", "even", "low", "high", "d1", "d2", "d3", "c1", "c2", "c3"]
static func roul(k: String, n: int) -> int:   # во сколько раз вернётся ставка, вместе с ней самой
	if k.begins_with("n"): return 36 if k.substr(1).to_int() == n else 0
	if n == 0: return 0
	match k:
		"red": return 2 if n in RED else 0
		"black": return 0 if n in RED else 2
		"odd": return 2 if n % 2 else 0
		"even": return 0 if n % 2 else 2
		"low": return 2 if n < 19 else 0
		"high": return 2 if n > 18 else 0
		"d1", "d2", "d3": return 3 if (n - 1) / 12 + 1 == k.substr(1).to_int() else 0
		"c1", "c2", "c3": return 3 if (n - 1) % 3 + 1 == k.substr(1).to_int() else 0
	return 0
# ---------- карты: 0..51, достоинство c % 13 (0 двойка .. 12 туз), масть c / 13
static func shoe(n := 1) -> Array:
	var a := []; for i in n: a += range(52)
	a.shuffle(); return a
static func jack(h: Array) -> Array:   # [очки, мягкая ли рука]
	var s := 0; var a := 0
	for c: int in h: var r := c % 13; s += 11 if r == 12 else 10 if r >= 8 else r + 2; a += int(r == 12)
	while s > 21 and a > 0: s -= 10; a -= 1
	return [s, a > 0]
static func natural(h: Array) -> bool: return h.size() == 2 and jack(h)[0] == 21
static func bj_pay(h: Array, dealer: Array) -> float:   # сколько ставок вернуть
	var a: int = jack(h)[0]; var b: int = jack(dealer)[0]; if a > 21: return 0.0
	if natural(h): return 1.0 if natural(dealer) else 2.5
	if natural(dealer): return 0.0
	return 2.0 if b > 21 or a > b else 1.0 if a == b else 0.0
const RANK := ["старшая карта", "пара", "две пары", "тройка", "стрит", "флеш", "фулл-хаус", "каре", "стрит-флеш"]
static func five(h: Array) -> int:   # сила пяти карт одним числом
	var r := h.map(func(c: int) -> int: return c % 13); var n := {}; for x: int in r: n[x] = n.get(x, 0) + 1
	var k: Array = n.keys(); k.sort_custom(func(a: int, b: int) -> bool: return n[a] > n[b] if n[a] != n[b] else a > b)
	var fl := h.all(func(c: int) -> bool: return c / 13 == h[0] / 13); var st: bool = k.size() == 5 and k[0] - k[4] == 4; if k == [12, 3, 2, 1, 0]: st = true; k = [3, 2, 1, 0, -1]
	var t: int = 8 if fl and st else 7 if n[k[0]] == 4 else 6 if n[k[0]] == 3 and k.size() == 2 else 5 if fl else 4 if st else 3 if n[k[0]] == 3 else 2 if k.size() == 3 else 1 if k.size() == 4 else 0
	var v := t; for i in 5: v = v * 14 + (int(k[i]) + 1 if i < k.size() else 0)
	return v
static func best(h: Array) -> int:   # лучшие пять из семи: по мастям и достоинствам, без перебора пятёрок
	if h.size() < 5: return 0
	var n := PackedInt32Array(); n.resize(13); var by := [[], [], [], []]
	for c: int in h: n[c % 13] += 1; by[c / 13].append(c % 13)
	var fl := []; for l: Array in by: if l.size() > 4: fl = l; fl.sort(); fl.reverse()
	if fl: var s := _run(func(r: int) -> bool: return r in fl); if s > -1: return _pack(8, [s])
	var four := -1; var three := []; var two := []; var one := []
	for r in range(12, -1, -1):
		match n[r]:
			4: four = maxi(four, r)
			3: three.append(r)
			2: two.append(r)
			1: one.append(r)
	var rest := func(no: Array, k: int) -> Array: return range(12, -1, -1).filter(func(r: int) -> bool: return n[r] > 0 and not r in no).slice(0, k)
	if four > -1: return _pack(7, [four] + rest.call([four], 1))
	if three and (three.size() > 1 or two): return _pack(6, [three[0], maxi(three[1] if three.size() > 1 else -1, two[0] if two else -1)])
	if fl: return _pack(5, fl.slice(0, 5))
	var st := _run(func(r: int) -> bool: return n[r] > 0); if st > -1: return _pack(4, [st])
	if three: return _pack(3, [three[0]] + rest.call([three[0]], 2))
	if two.size() > 1: return _pack(2, [two[0], two[1]] + rest.call([two[0], two[1]], 1))
	if two: return _pack(1, [two[0]] + rest.call([two[0]], 3))
	return _pack(0, one.slice(0, 5))
static func _run(has: Callable) -> int:   # старшая карта стрита или -1
	for r in range(12, 3, -1): if range(5).all(func(i: int) -> bool: return has.call(r - i)): return r
	return 3 if [12, 0, 1, 2, 3].all(has) else -1
static func _pack(t: int, k: Array) -> int:
	if t in [4, 8]: k = range(5).map(func(i: int) -> int: return k[0] - i)
	var v := t; for i in 5: v = v * 14 + (int(k[i]) + 1 if i < k.size() else 0)
	return v
static func hand_name(v: int) -> String: return RANK[v / 537824]
static func pots(put: Dictionary, out: Array) -> Array:   # [[банк, кто претендует]…]: общий и побочные
	var r := []; var left := put.duplicate()
	while true:
		var live := left.keys().filter(func(i: int) -> bool: return left[i] > 0 and not i in out); if live.is_empty(): break
		var m: int = left[live[0]]; for i: int in live: m = mini(m, left[i])
		var s := 0; for i: int in left: var q := mini(m, left[i]); s += q; left[i] -= q
		if r and r[-1][1] == live: r[-1][0] += s
		else: r.append([s, live])
	var rest := 0; for i: int in left: rest += left[i]
	if r: r[-1][0] += rest
	return r
static func share(put: Dictionary, out: Array, power: Dictionary) -> Dictionary:   # кому сколько из банков
	var w := {}
	for p: Array in pots(put, out):
		var m := -1; for i: int in p[1]: m = maxi(m, power[i])
		var l: Array = p[1].filter(func(i: int) -> bool: return power[i] == m); for j in l.size(): w[l[j]] = w.get(l[j], 0) + p[0] / l.size() + int(j < p[0] % l.size())
	return w
static func odds(h: Array, com: Array, foes: int, n := 60) -> float:   # на глаз куклы: доля побед в случайных раздачах
	var deck := range(52).filter(func(c: int) -> bool: return not c in h and not c in com); var win := 0.0
	for t in n:
		deck.shuffle(); var b := com + deck.slice(0, 5 - com.size()); var o := 5 - com.size(); var me := best(h + b); var ok := true
		for f in foes: if best(deck.slice(o + f * 2, o + f * 2 + 2) + b) > me: ok = false; break
		win += float(ok)
	return win / n
# ---------- кости
const CRAPS := ["pass", "dont", "field", "seven", "craps", "p4", "p5", "p6", "p8", "p9", "p10"]
const PLACE := {4: 2.8, 5: 2.4, 6: 2.1667, 8: 2.1667, 9: 2.4, 10: 2.8}
static func craps(k: String, s: int, point: int) -> float:   # -1: ставка остаётся; иначе сколько ставок вернуть
	match k:
		"pass":
			if point == 0: return 2.0 if s in [7, 11] else 0.0 if s in [2, 3, 12] else -1.0
			return 2.0 if s == point else 0.0 if s == 7 else -1.0
		"dont":
			if point == 0: return 0.0 if s in [7, 11] else 2.0 if s in [2, 3] else 1.0 if s == 12 else -1.0
			return 0.0 if s == point else 2.0 if s == 7 else -1.0
		"field": return 3.0 if s in [2, 12] else 2.0 if s in [3, 4, 9, 10, 11] else 0.0
		"seven": return 5.0 if s == 7 else 0.0
		"craps": return 8.0 if s in [2, 3, 12] else 0.0
	var n := k.substr(1).to_int(); if point == 0: return -1.0   # пока точки нет, числа ждут
	return PLACE[n] if s == n else 0.0 if s == 7 else -1.0
# ---------- автоматы: три барабана, у каждого вида своя лента и своя таблица
const SLOT := {
	"fruit": {"name": "ФРУКТОВЫЙ БРИЗ", "sym": ["cherry", "lemon", "plum", "bell", "seven"], "reel": [0, 1, 2, 0, 1, 3, 0, 2, 1, 0, 4, 2, 1, 0, 3, 2], "pay": [5, 7, 9, 30, 150], "two": [2, 0, 0, 0, 0]},
	"sea": {"name": "СУНДУК КАПИТАНА", "sym": ["shell", "fish", "anchor", "pearl", "chest"], "reel": [0, 1, 2, 0, 1, 3, 0, 4, 1, 0, 2, 4, 1, 0, 3, 2], "pay": [5, 8, 14, 40, 0], "two": [2, 0, 0, 0, 0], "bonus": 4},
	"ghost": {"name": "УХМЫЛКА ХОХОТУНА", "sym": ["candle", "bat", "skull", "moon", "clown"], "reel": [0, 1, 2, 0, 1, 3, 0, 1, 2, 0, 1, 3, 0, 2, 1, 4], "pay": [4, 6, 18, 40, 0], "two": [1, 1, 0, 0, 0], "jack": 4}}
const CHESTS := [10, 18, 40]    # что лежит в сундуках бонусной игры, в ставках
static func spin(_k: String) -> Array: return [randi() % 16, randi() % 16, randi() % 16]
static func slot(k: String, at: Array) -> Array:   # [во сколько раз, "", "bonus" или "jack"]
	var q: Dictionary = SLOT[k]; var s := range(3).map(func(i: int) -> int: return q.reel[at[i]]); var n := {}; for x: int in s: n[x] = n.get(x, 0) + 1
	if n.size() == 1: return [q.pay[s[0]], "bonus" if s[0] == q.get("bonus", -1) else "jack" if s[0] == q.get("jack", -1) else ""]
	for x: int in n: if n[x] == 2 and q.two[x]: return [q.two[x], ""]
	return [0, ""]
