extends SceneTree
# проверка математики казино: -s tests/luck.gd
var bad := 0
func ok(n: String, v: bool, s := "") -> void: bad += int(not v); print("да  " if v else "НЕТ ", n, " ", s)
func c(t: String) -> Array: return Array(t.split(" ")).map(func(x: String) -> int: return "23456789TJQKA".find(x[0]) + 13 * "shdc".find(x[1]))
func _init() -> void:
	var L := Luck
	for k: String in L.roul_keys():
		var s := 0; for n in 37: s += L.roul(k, n)
		if s != 36: ok("рулетка " + k, false, str(s))
	ok("рулетка: каждая ставка возвращает 36 из 37", true); var wh := L.WHEEL.duplicate(); wh.sort(); ok("колесо", wh == range(37))
	ok("очко", L.jack(c("As Kd"))[0] == 21 and L.jack(c("As Ad 9c"))[0] == 21 and L.jack(c("As 9d 5c"))[0] == 15 and L.jack(c("Ks Qd 5c"))[0] == 25 and L.jack(c("As 6d"))[1] and not L.jack(c("As 6d Kd"))[1])
	ok("расчёт очка", L.bj_pay(c("As Kd"), c("9s Kd")) == 2.5 and L.bj_pay(c("As Kd"), c("Ah Kh")) == 1.0 and L.bj_pay(c("7s 7d 7c"), c("Ah Kh")) == 0.0 and L.bj_pay(c("Ks 8d"), c("Kh 8h")) == 1.0 and L.bj_pay(c("Ks 8d 9d"), c("Kh 8h 9c")) == 0.0 and L.bj_pay(c("2s 3d"), c("Kh 8h 9c")) == 2.0)
	var t := ["2s 5h 9d Jc Kd", "2s 2h 9d Jc Kd", "2s 2h 9d 9c Kd", "2s 2h 2d 9c Kd", "As 2h 3d 4c 5d", "2s 3h 4d 5c 6d", "2s 5s 9s Js Ks", "2s 2h 2d 9c 9d", "2s 2h 2d 2c 9d", "As 2s 3s 4s 5s", "9s Ts Js Qs Ks"]; var v := t.map(func(q: String) -> int: return L.five(c(q)))
	ok("порядок комбинаций", range(10).all(func(i: int) -> bool: return v[i] < v[i + 1]), str(v.map(func(x: int) -> String: return L.hand_name(x))))
	ok("кикер", L.five(c("2s 2h 9d Jc Ad")) > v[1] and L.five(c("As Ah 9d Jc Kd")) > L.five(c("Ks Kh 9d Jc Ad"))); ok("семь карт", L.best(c("As Ks 2d Qs Js 2h Ts")) == L.five(c("As Ks Qs Js Ts")))
	var same := true; for t_ in 4000:   # быстрый счёт семи карт против честного перебора пятёрок
		var h: Array = L.shoe().slice(0, 7); var m := 0
		for a in 7: for b in a: var q := h.duplicate(); q.remove_at(a); q.remove_at(b); m = maxi(m, L.five(q))
		if m != L.best(h): same = false; print(h, " ", m, " ", L.best(h)); break
	ok("семь карт: 4000 случайных рук", same)
	ok("банки", L.pots({1: 50, 2: 100, 3: 100, 4: 20}, [4]) == [[170, [1, 2, 3]], [100, [2, 3]]], str(L.pots({1: 50, 2: 100, 3: 100, 4: 20}, [4])))
	var w := L.share({1: 50, 2: 100, 3: 100, 4: 20}, [4], {1: 9, 2: 5, 3: 5}); ok("делёж", w == {1: 170, 2: 50, 3: 50}, str(w)); w = L.share({1: 101, 2: 101, 3: 1}, [3], {1: 5, 2: 5}); ok("нечётная фишка", w[1] + w[2] == 203, str(w))
	w = L.share({1: 300, 2: 100}, [], {1: 1, 2: 9}); ok("лишнее вернулось", w == {2: 200, 1: 200}, str(w))
	for k: String in L.CRAPS:   # кости: точная отдача перебором точки и серии
		var e := 0.0; var pr := {}; for a in range(1, 7): for b in range(1, 7): pr[a + b] = pr.get(a + b, 0.0) + 1.0 / 36
		if k in ["pass", "dont"]:
			for s: int in pr: var x: float = L.craps(k, s, 0); if x >= 0: e += pr[s] * x
			else: var win: float = maxf(0, L.craps(k, s, s)); var los: float = maxf(0, L.craps(k, 7, s)); e += pr[s] * (pr[s] * win + pr[7] * los) / (pr[s] + pr[7])
		elif k[0] == "p": var n := k.substr(1).to_int(); e = pr[n] * L.craps(k, n, 5) / (pr[n] + pr[7])
		else: for s: int in pr: e += pr[s] * L.craps(k, s, 0)
		ok("кости " + k, e > 0.82 and e < 1.0, "%.3f" % e)
	for k: String in L.SLOT:
		var e := 0.0; var h := 0; var sp := 0; for a in 16: for b in 16: for d in 16: var r: Array = L.slot(k, [a, b, d]); e += r[0]; e += 22.67 if r[1] == "bonus" else 100.0 if r[1] == "jack" else 0.0; h += int(r[0] > 0 or r[1] != ""); sp += int(r[1] != "")
		ok("автомат " + k, e / 4096 > 0.85 and e / 4096 < 0.97, "отдача вместе с особым %.3f, выигрыш в %.0f%% вращений, особое 1 из %.0f" % [e / 4096, h / 40.96, 4096.0 / maxf(1, sp)])
	print("ИТОГ ошибок ", bad); quit(bad)
