extends Node
# «Безумное казино» само собой: --door=casino --xtry=tables|town|events|look --xopt=ФАЙЛ
var g: Casino
var p: Player
var b: WildBody
var bad := 0
var _im: Array = []
func w(t: float) -> void: await get_tree().create_timer(t).timeout
func ok(n: String, v: bool, s := "") -> void: bad += int(not v); print("ПРОВЕРКА ", "да  " if v else "НЕТ ", n, "  ", s)
func go(k: String, o: String) -> void:
	await w(1.0); p = g.play.me(); b = g.bodies[Net.me()]; g.ui.panel = false; g.ui.refresh(true)
	if k == "net": await net(); return
	g.S.next = g.clock + 999.0
	if k == "tables": await tables(o)
	elif k == "town": await town()
	elif k == "events": await events()
	elif k == "look": await look(o)
	elif k == "seat": await seat_(o)
	elif k == "ui": await ui_(o)
	print("ПРОВЕРКА ИТОГ ошибок ", bad); get_tree().quit()
func put(o: Vector3, y := 0.0) -> void: b.fresh(); p.place(o, y); p.velocity = Vector3.ZERO
func use(k: String) -> Vector3:
	for q: Array in g.deck().info.use: if q[0] == k: return WildPlace.v(q, 1)
	return Vector3.ZERO
func sit(i: int, j: int) -> void:
	var v := g.deck().views[i]; put((v.global_transform * v.seat(j)).origin * Vector3(1, 0, 1) + Vector3(0, 0.1, 0)); await w(0.3); g.do("sit", [i, j]); await w(0.4)
func tables(o: String) -> void:
	g.pub.chips[1] = 100000; g.pub.vip[1] = true
	var a := o.split("/") if "/" in o else PackedStringArray(["0", "1"])
	for i in g.deck().views.size():
		if i % int(a[1]) != int(a[0]): continue
		var v := g.deck().views[i]; await sit(i, 0); ok("сел за %d %s" % [i, v.k], 1 in g.seat and p.pin.is_valid(), str(p.position)); var n0 := g.chips(1)
		match v.k:
			"roul": for q: String in ["n17", "red", "d2"]: g.do("tab", ["bet", q, 100])
			"craps": g.do("tab", ["bet", "pass", 100])
			"jack": g.do("tab", ["bet", 100])
			"slot": g.do("tab", ["spin", 100])
		await w(0.4); if v.k != "poker": ok("деньги ушли", g.chips(1) < n0, "%d -> %d %s" % [n0, g.chips(1), v.st.get("bets", "")])
		if v.k in ["roul", "craps", "jack"]: g.do("tab", ["go"])
		if v.k == "jack": await w(4.0); g.do("tab", ["stand"])
		if v.k == "poker":
			for t in 60: await w(0.5); if v.st.get("turn", 0) == 1: g.do("tab", ["call"])
			if v.st.get("ph", "") == "done": break
		await w(3.5 if v.k == "slot" else 9.0); ok("итог %s" % v.k, v.st.ph in ["done", "bet", "idle", "show", "wait", "bonus", "run"], "%s фишек %d" % [v.st.ph, g.chips(1)]); g.do("rise"); await w(0.4); ok("встал", not 1 in g.seat and p.pin.is_null(), str(p.position))
		if v.k == "slot" and i < g.deck().views.size() - 3 and v.skin == g.deck().views[mini(i + 1, g.deck().views.size() - 1)].skin: pass
func town() -> void:
	g.pub.chips[1] = 5000; var n := 0; for q: Array in g.deck().info.use: put(WildPlace.v(q, 1) + Vector3(0, 0.1, 1.1 if q[0] in ["bar", "tray"] else 0.0)); await w(0.35); var h: Array = g.me_.near(); n += int(not h.is_empty()); print("МЕСТО ", q[0], " ", h.slice(0, 1), " ", p.position)
	ok("подсказки у мест", n >= g.deck().info.use.size() - 1, "%d из %d" % [n, g.deck().info.use.size()])
	put(use("cash")); await w(0.3); g.do("loan"); await w(0.4); ok("заём", g.debt(1) == 330 and g.chips(1) == 5300, "%d/%d" % [g.chips(1), g.debt(1)]); g.do("repay", [330]); await w(0.4); ok("вернул", g.debt(1) == 0 and g.chips(1) == 4970)
	put(use("shop")); await w(0.3); g.do("hat", [2]); await w(0.4); ok("корона", g.pub.hat.get(1, 0) == 2 and p.has_meta("hat"), str(g.chips(1))); g.do("vip"); await w(0.3); ok("на пропуск не хватило", not 1 in g.pub.vip); g.pub.chips[1] = 5000; g.do("vip"); await w(0.3); ok("пропуск", 1 in g.pub.vip)
	put(use("bar")); await w(0.3); for i in 5: g.do("drink", [i]); await w(0.4); ok("напиток %d" % i, g.pub.buzz[1][0] == i, str(g.pub.buzz))
	put(use("tray")); await w(0.3); g.do("tray"); await w(0.6); ok("поднос в руках", 1 in g.pub.job and b.item() != null and b.item().k == "tray", str(g.pub.job)); var c0 := g.chips(1)
	for j in 3: if 1 in g.pub.job: put(g.deck().guest(g.pub.job[1][0], g.clock)[0] + Vector3(0.6, 0.1, 0.6)); await w(0.7)
	ok("разнёс", g.chips(1) > c0 and not 1 in g.pub.job, "+%d" % (g.chips(1) - c0))
	await w(1.0); g.S.lostt = 0.0; await w(0.6); ok("часы потеряны", not g.pub.lost.is_empty(), str(g.pub.lost)); if g.pub.lost: put(g.items[g.pub.lost.i].position + Vector3(0.4, 0.1, 0)); await w(0.5); g._put(1, {"t": "i", "id": g.pub.lost.i, "mode": "hold"}); c0 = g.chips(1); put(g.deck().guest(g.pub.lost.g, g.clock)[0] + Vector3(0.6, 0.1, 0.6)); await w(0.6); ok("часы вернул", g.chips(1) >= c0 + 120)
	put(use("dance")); await w(0.3); g.do("dance"); await w(0.4); ok("танец начат", not g.pub.dance.is_empty()); var q: Dictionary = g.pub.dance
	if q:
		for i in q.seq.size():
			while g.clock < float(q.t0) + i * Casino.BEAT: await get_tree().process_frame
			g.do("step", [i, q.seq[i], g.clock])
	await w(1.5); ok("танец оплачен", g.pub.dance.is_empty() and q.who[1] >= 18, str(q.who))
	put(use("bell")); await w(0.3); c0 = g.chips(1); g.do("bell"); await w(0.4); ok("рында", g.chips(1) == c0 + 150)
	put(Vector3(40, 0.3, 0)); g.S.wave = 0.0; await w(2.2); ok("волна двигает", absf(p.position.z) > 0.3 or p.position.y < -0.5, str(p.position)); await w(6.0); ok("упавший вернулся", p.position.y > -1.0 and p.visible, str(p.position))
	g.set_opt("len", 1); g.do("evening"); await w(0.5); ok("вечер", g.chips(1) == 500 and g.pub.until > 0.0); g.do("total"); await w(1.0); ok("итоги", g.phase == "over" and g.pub.res.l.size() == 1); g.again(); await w(1.0); ok("заново", g.phase == "wait" and g.chips(1) == 500, "%s %d" % [g.phase, g.chips(1)])
func events() -> void:
	for k: String in Casino.EV:
		put(Vector3(0, 0.1, 3)); g.call_ev(k); await w(1.0); ok("событие " + k, g.ev() == k); var c0 := g.chips(1)
		match k:
			"roll": var z := p.position; await w(8.0); ok("качнуло", p.position.distance_to(z) > 0.3, str(p.position))
			"dark": put(WildPlace.v(g.pub.ev.glow[0]) + Vector3(0, 0.1, 0)); await w(0.6); ok("нашёл фишку", g.chips(1) == c0 + 25); ok("темно", g.deck()._drk > 0.9)
			"mask": g.pub.chips[1] = 1000; put(WildPlace.v(g.pub.ev.at) + Vector3(0.8, 0.1, 0)); await w(0.4); ok("подсказка", not g.me_.near().is_empty() and g.me_.near()[0] == "mask"); g.do("deal"); await w(0.4); ok("сделка " + g.pub.ev.deal, 1 in g.pub.ev.done, str(g.chips(1)))
			"storm": g.take(1, 250); await w(0.4); ok("банк", g.pub.ev.got >= 250); c0 = g.chips(1); g.pub.ev.t1 = g.clock; await w(0.5); ok("банк взят", g.chips(1) == c0 + 250)
			"thief": var e: Array = g.deck().guest(-1, g.clock + 0.4); put(e[0] + Vector3(0, 0.1, 0)); await w(0.3); g._strike(1, p, "punch", Vector3.FORWARD); await w(0.3); ok("вор пойман", g.pub.ev.get("by", 0) == 1 or g.ev() == "", str(g.chips(1) - c0))
		g.pub.ev = {"k": k, "t0": 0.0, "t1": 0.0, "got": 0, "goal": 1 << 30, "by": 1}; await w(1.0)
func snap(cam: Camera3D, o: Vector3, t: Vector3) -> void: cam.global_position = o; cam.look_at(t); cam.current = true; await shot(8)
func shot(n := 4) -> void:
	for i in n: await get_tree().process_frame
	await RenderingServer.frame_post_draw; var i := get_viewport().get_texture().get_image(); i.convert(Image.FORMAT_RGB8); if OS.get_environment("FULL"): i.save_jpg("%s_%02d.jpg" % [OS.get_environment("FULL"), _im.size()], 0.92)
	i.resize(960, 540); _im.append(i)
func save(o: String) -> void:
	var W := Image.create(960 * 2, 540 * ceili(_im.size() / 2.0), false, Image.FORMAT_RGB8); for i in _im.size(): W.blit_rect(_im[i], Rect2i(0, 0, 960, 540), Vector2i(i % 2 * 960, i / 2 * 540))
	W.save_jpg(o, 0.85)
func seat_(o: String) -> void:   # глазами игрока за каждым столом
	g.pub.chips[1] = 5000; g.pub.vip[1] = true
	for i: int in Array(o.get_slice(",", 1).split("+")).map(func(z: String) -> int: return int(z)):
		var v := g.deck().views[i]; await sit(i, 1 if v.k != "slot" else 0)
		match v.k:
			"roul": for q: String in ["n17", "red", "n8", "d2", "n32"]: g.do("tab", ["bet", q, 100])
			"craps": for q: String in ["pass", "field", "p6"]: g.do("tab", ["bet", q, 100])
			"jack": g.do("tab", ["bet", 100])
		await w(1.2); if v.k in ["roul", "craps"]: await shot()
		if v.k in ["roul", "craps", "jack"]: g.do("tab", ["go"])
		if v.k == "slot": g.do("tab", ["spin", 100])
		await w({"roul": 6.0, "craps": 3.2, "jack": 3.0, "poker": 7.0, "slot": 3.2}[v.k]); await shot(); g.do("rise"); await w(0.4)
	save(o.get_slice(",", 0))
func look(o: String) -> void:
	put(Vector3(0, 0.1, 4.5)); await w(2.5); await shot(); var c := Camera3D.new(); c.fov = 65; c.far = 500; add_child(c); g.play.hud.visible = false
	for q: Array in [[0, 2.6, 8, 0, 1.2, -3], [-4, 1.8, 3.4, -7.5, 0.8, 0], [1.6, 1.9, 3.0, 0, 0.8, 0], [0, 2.2, 3.4, 5.6, 1.5, 6.2], [17, 2.4, -2, 17, 1.0, 8], [-14, 2.2, 7.4, -20, 1, 2], [-14.4, 2.3, -0.6, -19, 1.0, -8], [31, 2.6, 9, 22, 2.6, -2]]: await snap(c, Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], q[5]))
	g.call_ev("dark"); await w(1.5); await snap(c, Vector3(0, 2.6, 8), Vector3(0, 1, -3)); g.pub.ev = {}; await w(2.0); save(o)
func net() -> void:   # все машины сразу: общая рулетка, покер, автомат, напитки; потом сверка кошельков
	var me := Net.me(); var host := multiplayer.is_server(); var j: int = 0 if host else int(Net.players[me].name.right(1)) - 1
	if host: g.S.next = g.clock + 999.0
	await w(2.0); await sit(0, j); ok("%d за рулеткой" % j, me in g.seat); for q: String in ["n%d" % (j * 5), "red" if j % 2 else "black", "d1"]: g.do("tab", ["bet", q, 25])
	await w(1.0); ok("%d ставка ушла" % j, g.chips(me) == 425, str(g.chips(me))); g.do("tab", ["bet", "n1", -500]); g.do("tab", ["bet", "zzz", 25]); g.do("tab", ["bet", "n1", 999999]); await w(0.6); ok("%d жульничество не прошло" % j, g.chips(me) == 425)
	await w(3.0 * j); g.do("tab", ["go"]); await w(20.0 - 3.0 * j); print("РУЛЕТКА %d видит %s %d" % [j, g.deck().views[0].st.hist, g.chips(me)]); g.do("rise"); await w(1.0); await sit(4, j); ok("%d за покером" % j, me in g.seat)
	for t in 44: await w(0.5); if g.deck().views[4].st.get("turn", 0) == me: g.do("tab", ["call"])
	var v := g.deck().views[4]; print("ПОКЕР %d своих карт %d, чужие видны %s" % [j, v.mine.size(), str(v.st.has("hole"))]); g.do("rise"); await w(1.5)
	var l := []; for id: int in g.pub.chips: l.append("%s:%d" % [g.who(id), g.chips(id)])
	l.sort(); print("КОШЕЛЬКИ %d %s куш %d" % [j, l, g.pub.jack]); print("ПРОВЕРКА ИТОГ ошибок ", bad)
func ui_(o: String) -> void:   # доска, касса, лавка, бар, танец, незнакомец, итоги
	g.pub.chips[1] = 2400; g.ui.panel = true; g.ui.refresh(true); await w(0.4); await shot(); g.ui.panel = false
	for q: Array in [["cash", "cash"], ["shop", "shop"], ["bar", "bar"]]: put(use(q[0]) + Vector3(0, 0.1, 1.0)); await w(0.5); g.ui.open(q[1]); await w(0.4); await shot(); g.ui.menu = ""; g.ui.refresh(true)
	put(use("dance")); await w(0.3); g.do("dance"); await w(6.5); await shot(); g.call_ev("mask"); put(WildPlace.v(g.pub.ev.at) + Vector3(0.9, 0.1, 0.9)); await w(0.6); g.ui.open("deal"); await w(0.3); await shot(); g.ui.menu = ""; g.do("total"); await w(1.2); await shot(); save(o)
