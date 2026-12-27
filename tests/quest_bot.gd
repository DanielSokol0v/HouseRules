extends Node
# играет в «Приключение» сам: --door=quest --qc=mage --qs=сюжет --qd=сложность --seed=5 --qskip (без вступления) --only=fight|walk|talk --sp=ускорение
var p: PlayHall
var a: Node
var t := 0.0
var th := 0.0
var goal := -1
var ph := ""
var n := 0
var seen := {}
var log_ := {}
var ft := 0.0
var last := ""
var dbg := 0.0
var stay := 0.0
func _process(dt: float) -> void:
	if not is_instance_valid(p): return
	var d := p.quest; if d == null or not d.here(): return
	if a.arg("sp") != "": Engine.time_scale = float(a.arg("sp"))
	t += dt; th -= dt; var me := d.me(); var m := p.me(); m.bot = true
	if d.phase != ph: ph = d.phase; th = 1.5; print("КВЕСТ ", a.arg("name"), " ", snappedf(t, 0.1), " ", ph, " ", d.pub.get("story", ""), " ", d.pub.get("seed", ""), " ", d.pub.get("result", ""))
	if not d.talk.is_empty() or d.fighting(): stay += dt
	dbg -= dt; if a.has("dbg") and dbg < 0.0: dbg = 20.0; print("СТОИТ? ", a.arg("name"), " ", snappedf(t, 1), " fps ", Engine.get_frames_per_second(), " бой ", d.pub.get("fray", {}).get("turn", "-"), " кто ", d.pub.get("fray", {}).get("who", []), " did ", d.pub.get("fray", {}).get("did", []), " враги ", d.pub.get("fray", {}).get("foes", []).map(func(q: Dictionary) -> int: return q.hp), " hp ", d.crew().map(func(i: int) -> int: return d.hero(i).hp), " разговор ", d.talk.get("n", "-"), " бросок ", d.roll.get("by", 0), " голос ", d.pub.get("vote", {}).get("t", "-"), " done ", d.pub.get("done", []).size(), " поз ", d.pos(me).round(), " жизни ", d.pub.get("lives", 0))
	if th > 0.0: return
	th = float(a.arg("pace", "0.5"))
	match d.phase:
		"wait":
			if d.pub.pick.get(me, "") == "" and a.arg("qc") != "": d.choose(a.arg("qc")); return
			if a.has("host") and d.ready_all() and t > float(a.arg("wt", "3")): d.sd = int(a.arg("seed", "0")); d.opt = {"story": int(a.arg("qs", "0")), "diff": int(a.arg("qd", "1"))}; d.start()
		"tale": if a.has("qskip"): d.skip()
		"over" when a.has("tour"): _tour(d, me)
		"over": if a.has("host") and not seen.has("bye"): seen.bye = 1; print("КОНЕЦ ", d.pub.result, " время ", snappedf(t, 1), " ", d.crew().map(func(i: int) -> String: return "%s %d" % [d.hero(i).cls, d.hero(i).lvl])); get_tree().create_timer(float(a.arg("end", "4"))).timeout.connect(get_tree().quit)
		"play": _go(d, me, m)
var _tr := 0
func _tour(d: Quest, me: int) -> void:   # показать все экраны по очереди
	_tr += 1; th = 1.3; var u := d.ui; var H := d.hero(me); print("ЭКРАН ", _tr)
	match _tr:
		1: H.bag = ["potion", "bomb", "tome", "lute" if "lute" in Tale.ITEMS else "tea", "kit"]; H.w = "needle"; H.a = "quilt"; H.c = "paw"; d.pub.gold = 85; d.pub.keys = [Tale.STORIES[d.pub.story].keys.values()[0]]; d.pub.sides = {"honey": 1}; d.pub.done = [0, 1, 2]; d._push(); u.toggle()
		2, 3, 4, 5: u.book = ["bag", "quest", "map", "log"][_tr - 2]; u.refresh(true)
		6: u.toggle(); d.pub.shop = d._stock(); u.shop = true; u.refresh(true)
		7: u.shop = false; u.refresh(true); u.card(0, me)
		8: p.me().yaw += 1.0
		9: pass
		10: u.card(6, me); u.item("elixir", me, false); u.item(Tale.STORIES[d.pub.story].keys.values()[0], me, true)
		11, 12: pass
		13: d.pub.vote = {"by": me, "t": "Спустить собак на короля", "w": "нужны все", "yes": [], "no": [], "q": 0, "aid": false, "i": 0, "left": 9.0}; u.refresh(true)
		15: d.pub.vote = {}; d.stage.giant(6.0); d.play.speak("q_bad1", "talk", 1.0); u.refresh(true)
		19: d.pub.result = {"end": "moth_peace", "time": 1650, "stat": {me: {"dmg": 312, "heal": 40, "crit": 3, "fail": 5, "kill": 9, "down": 1}}, "sides": 2, "marks": 1, "keys": 3}; H.sec[2] = true; d.phase = "over"; d._push()
		25: get_tree().quit()
func _go(d: Quest, me: int, m: Player) -> void:
	if a.has("tour"): _tour(d, me); return
	if a.has("cost"):   # что ест процессор: выключаем по одному и меряем
		if _tr == 0: _tr = 1; _cost(d)
		return
	if d.pub.get("vote", {}): if not me in d.pub.vote.yes and not me in d.pub.vote.no: d.vote(true)
	if d.roll.get("by", 0) == me:
		if float(d.roll.get("t", 0.0)) > float(a.arg("think", "1.0")):
			if d.roll.get("luck", 0) > 0 and d.roll.get("g", "") in ["no", "fumble"]: d.again()
		else: d.accept()
	elif d.fighting() and d.in_fray(me): _fight(d, me)
	elif d.fighting(): d.fray.join()
	elif d.ui.shop: _buy(d, me)
	elif d.talk: _talk(d)
	else: _walk(d, me, m)
func _buy(d: Quest, me: int) -> void:
	var L: Array = d.pub.get("shop", []); for i in L.size(): if d.pub.gold >= d.price(L[i]) and d.hero(me).bag.size() < Quest.BAG and L[i] in ["potion", "elixir", "bomb"]: d.buy(i); print("КУПИЛ ", L[i]); return
	d.ui.shop = false; d.shut()
func _talk(d: Quest) -> void:
	var L: Array = d.talk.o.filter(func(o: Dictionary) -> bool: return o.no == "" and not o.bye); if float(d.stage._spin) - ft < float(a.arg("read", "0.8")): return
	ft = d.stage._spin; var k := "%s_%s" % [d.talk.n, d.talk.i]; log_[k] = log_.get(k, 0) + 1
	if L.is_empty() or log_[k] > 5: d.shut(); return
	var o: Dictionary = L[0] if a.has("first_") else L.pick_random(); d.pick(o.q)
func _fight(d: Quest, me: int) -> void:
	if d.pub.fray.turn == "end" or not d.fray.my_turn(): return
	var h := d.hero(me); var S := d.fray.skills(me).filter(func(k: String) -> bool: return d.fray.cool(me, k) == 0); var W := d.fray.ours(); var F := d.fray.alive(); if F.is_empty(): return
	F.sort_custom(func(x: int, y: int) -> bool: return d.pub.fray.foes[x].hp < d.pub.fray.foes[y].hp); var foe: int = -1 - F[0]; W.sort_custom(func(x: int, y: int) -> bool: return float(d.hero(x).hp) / d.most(x) < float(d.hero(y).hp) / d.most(y)); var down: Array = d.pub.fray.who.filter(func(i: int) -> bool: return d.hero(i).get("down", false))
	for i in h.bag.size():
		var T: Dictionary = Tale.ITEMS[h.bag[i]]
		if T.has("heal") and h.hp * 5 < d.most(me) * 2: d.fray.ask("item", str(i), me); return
		if T.has("raise") and down: d.fray.ask("item", str(i), down[0]); return
		if T.has("blast") and F.size() > 1: d.fray.ask("item", str(i), 0); return
	for k: String in S:
		var to: String = Tale.SKILLS[k].to; if to == "down" and down: d.fray.ask("sk", k, down[0]); return
		if to == "ally" and float(d.hero(W[0]).hp) / d.most(W[0]) < 0.6: d.fray.ask("sk", k, W[0]); return
		if to in ["foe", "foes"] or (to in ["allies", "self"] and randf() < 0.4): d.fray.ask("sk", k, foe); return
	if d.pub.fray.env > 0 and F.size() > 1 and randf() < 0.5: d.fray.ask("env", "", 0); return
	d.fray.ask("hit", "", foe)
func _walk(d: Quest, me: int, m: Player) -> void:
	var l := d.land(); if d.ui.book != "": return
	if a.arg("aim") == "walk": return
	var H := d.hero(me); if H.hp * 2 < d.most(me): for i in H.bag.size(): if Tale.ITEMS[H.bag[i]].has("heal"): d.bag("use", i); return
	if not a.has("host") and a.arg("solo_") == "":   # остальные держатся хозяина
		var q := d.pos(1) + Vector3(randf_range(-2, 2), 0.2, randf_range(-2, 2)); if d.pos(me).distance_to(d.pos(1)) > 5.0: m.place(q, randf() * TAU)
		return
	var want := {}
	var order := func(s: Dictionary) -> int:
		if s.id in d.pub.done: return 99
		var v: int = seen.get(s.id, 0); if v > int(a.arg("visits", "3")): return 98
		if a.arg("aim") == "fight": return v if s.sc == "foe" else 50
		if a.arg("aim") == "boss": return v if s.sc == "boss" else 50
		if a.arg("aim") == "wild": return 97 if s.tile == 0 or s.sc == "foe" else 1 + v * 20 + (s.id * 7) % 13
		if s.sc == "foe": return 40 + v
		if s.sc.begins_with("k_"): return 1 + v if H.lvl >= int(a.arg("lv", "2")) or v > 0 else 30 + v
		if s.sc == "boss": return 60
		if s.sc in ["gate", "out", "lever", "secret", "clue"]: return 97
		return 10 + v + int(s.tile != 0) * 5
	var b := 97
	for s: Dictionary in l.spots:
		var o: int = order.call(s); if s.sc == "boss" and not (l.plan.deeps[s.deep_n].main): continue
		if o < b: b = o; want = s
	if want.is_empty(): for s: Dictionary in l.spots: if s.sc == "boss" and not s.id in d.pub.done: want = s
	if want.is_empty(): print("НЕКУДА ИДТИ"); get_tree().quit(); return
	seen[want.id] = seen.get(want.id, 0) + 1; if want.sc == "foe": m.place(want.p + Vector3(0, 0.3, 0.5), 0.0); return
	m.place(want.p + Vector3(-sin(want.yaw), 0.15, -cos(want.yaw)) * minf(1.6, float(want.r) - 0.3), want.yaw + PI); await get_tree().create_timer(0.12).timeout; d.use()

func _cost(d: Quest) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0; var l := d.land(); var pups: Array = l.find_children("*", "Puppet", true, false)
	var ps: Array = l.find_children("*", "GPUParticles3D", true, false); print("кукол ", pups.size(), " частиц ", ps.size(), " узлов ", get_tree().get_node_count(), " ламп ", l.find_children("*", "Light3D", true, false).size())
	for q: Array in [["всё", func(_v: bool) -> void: pass], ["без экрана", func(v: bool) -> void: d.ui.visible = v; d.ui.set_process(v)], ["без рисования экрана", func(v: bool) -> void: d.ui._hud.visible = v], ["без кукол", func(v: bool) -> void: for o: Node in pups: if is_instance_valid(o): o.set_process(v)], ["без мира", func(v: bool) -> void: l.set_process(v)],
		["без постановки", func(v: bool) -> void: d.stage.set_process(v)], ["без игрока", func(v: bool) -> void: p.me().process_mode = Node.PROCESS_MODE_INHERIT if v else Node.PROCESS_MODE_DISABLED], ["без ведущих", func(v: bool) -> void: p.clown.set_process(v); if d.stage.cl: d.stage.cl.set_process(v)], ["без частиц", func(v: bool) -> void: for o: Node3D in ps: if is_instance_valid(o): o.visible = v], ["без мира на экране", func(v: bool) -> void: l.visible = v]]:
		q[1].call(false); await get_tree().create_timer(0.4).timeout; var n := 0; var t0 := Time.get_ticks_usec(); var ph := 0.0
		while Time.get_ticks_usec() - t0 < 1500000: await get_tree().process_frame; n += 1; ph += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
		print("ЦЕНА %s: кадр %.2f мс" % [q[0], 1500.0 / n]); q[1].call(true)
	get_tree().quit()
