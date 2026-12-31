extends SceneTree
# столы без сцены: тысячи раздач, деньги не должны ни пропадать, ни появляться. -s tests/casino_sim.gd
class Bank:
	var c := {}; var put := 0; var got := 0; var pot := 1000; var priv := {}
	func chips(id: int) -> int: return c.get(id, 0)
	func take(id: int, n: int) -> bool:
		if n <= 0 or chips(id) < n: return false
		c[id] -= n; put += n; return true
	func give(id: int, _s: int, b: int, _t: CasinoTable, _x := true) -> int: c[id] = chips(id) + b; got += b; return b
	func sync(t: CasinoTable) -> void: if t.k == "jack" and t.st.ph in ["open", "play"] and t.st.dl[1] != -1 or t.k == "poker" and t.st.has("hole"): print("НЕТ закрытая карта видна")
	func tell(id: int, _t: CasinoTable, h: Array) -> void: priv[id] = h
	func feed_jack(n: int) -> void: pot += n
	func jackpot(id: int) -> int: var n := pot; pot = 1000; c[id] += n; got += n; return n
func _init() -> void:
	var bad := 0
	for k: String in ["roul", "craps", "jack", "poker", "slot"]:
		var b := Bank.new(); var t := CasinoTable.make(b, 0, {"k": k, "skin": "sea"}); var ids := [1, 2, 3] if k != "slot" else [1]; for id: int in ids: b.c[id] = 100000; t.sit(id, id - 1)
		var all := func() -> int:
			var s := 0; for id: int in b.c: s += b.c[id]
			if k in ["roul", "craps"]: for m: Dictionary in t.st.bets.values(): for id: int in m: s += m[id]
			return s
		var rounds := 0; var was := ""; var low := 0; var t0 := Time.get_ticks_msec(); var sum0 := 0; var steps := 0
		while Time.get_ticks_msec() - t0 < 6000 and rounds < 4000:
			steps += 1; if steps > 400000: break
			for id: int in ids:
				if b.chips(id) < 2000 and (k != "poker" or t.st.ph == "wait"): b.c[id] += 50000
				match k:
					"roul", "craps": if t.st.ph == "bet" and randf() < 0.5: t.act(id, "bet", [(Luck.roul_keys() if k == "roul" else Luck.CRAPS).pick_random(), CasinoTable.CHIP.pick_random()]); if randf() < 0.1: t.act(id, "clear", [])
					"jack":
						if t.st.ph == "bet": t.act(id, "bet", [25]); t.act(id, "go", [])
						elif t.st.turn == id: t.act(id, "hit" if Luck.jack(t.st.hands[id])[0] < 16 else "double" if randf() < 0.05 else "stand", [])
					"slot": t.act(id, "spin", [25]); t.act(id, "pick", [randi() % 3])
					"poker": if t.st.turn == id: t.act(id, ["fold", "call", "call", "call", "raise"].pick_random(), [randi() % 400])
				if b.chips(id) < 0: low += 1
			if k == "poker":   # внутри раздачи сумма постоянна: кошельки, банк, люди
				var s := 0; for id: int in b.c: s += b.c[id]
				for id: int in t.st.purse: s += t.st.purse[id]
				if t.st.ph in ["bet", "run"]: for id: int in t.st.put: s += t.st.put[id]
				if t.st.ph == "bet" and was != "bet": sum0 = s
				elif t.st.ph in ["bet", "run", "done"] and was in ["bet", "run"] and s != sum0 and b.c.values().all(func(x: int) -> bool: return x >= 2000 and x < 49000 or x > 52000): bad += 1; if bad < 4: print("НЕТ покер: было ", sum0, " стало ", s, " ", t.st)
			if t.st.ph != was: was = t.st.ph; if was in ["done", "show"]: rounds += 1
			t.tick(5.0)
		var rtp := float(b.got) / maxi(1, b.put); var good: bool = rounds > 60 and low == 0 and rtp > (0.4 if k == "poker" else 0.75) and rtp < 1.2; bad += int(not good)
		print("да  " if good else "НЕТ ", k, " раундов ", rounds, ", отдача %.3f" % rtp, ", минусов ", low, " за ", Time.get_ticks_msec() - t0, " мс"); 
	print("ИТОГ ошибок ", bad); quit(bad)
