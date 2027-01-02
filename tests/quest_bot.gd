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
var _sync := ""
var _ft := 0.0
func _process(dt: float) -> void:
	if not is_instance_valid(p): return
	var d := p.quest; if d == null or not d.here(): return
	if a.arg("sp") != "": Engine.time_scale = float(a.arg("sp"))
	t += dt; th -= dt; var me := d.me(); var m := p.me(); m.bot = true
	if d.phase != ph: ph = d.phase; th = 1.5; print("КВЕСТ ", a.arg("name"), " ", snappedf(t, 0.1), " ", ph, " ", d.pub.get("story", ""), " ", d.pub.get("seed", ""), " ", d.pub.get("result", ""))
	if not d.talk.is_empty() or d.fighting(): stay += dt
	var k := "%s %s" % [ph, "крутит" if d.stage.tt >= 0.0 else "здоровается %d" % d.pub.get("show", 0) if ph == "wait" else ""]
	if k != _sync: _sync = k; print("СИНХР ", snappedf(Time.get_unix_time_from_system() - 1798000000.0, 0.01), " ", k)
	_ft -= dt; if d.fighting() and _ft < 0.0: _ft = 4.0; print("БОЙ ", d.pub.fray.n, " я в бою ", d.in_fray(me), " врагов видно ", d.stage.fight.get("foes", []).filter(func(o: Node3D) -> bool: return o.visible).size(), "/", d.pub.fray.foes.size(), " где ", range(d.pub.fray.foes.size()).map(func(i: int) -> Vector3: return d.stage.at(-1 - i).round()))
	dbg -= dt; if a.has("dbg") and dbg < 0.0: dbg = 20.0; print("СТОИТ? ", a.arg("name"), " ", snappedf(t, 1), " fps ", Engine.get_frames_per_second(), " бой ", d.pub.get("fray", {}).get("turn", "-"), " кто ", d.pub.get("fray", {}).get("who", []), " did ", d.pub.get("fray", {}).get("did", []), " враги ", d.pub.get("fray", {}).get("foes", []).map(func(q: Dictionary) -> int: return q.hp), " hp ", d.crew().map(func(i: int) -> int: return d.hero(i).hp), " разговор ", d.talk.get("n", "-"), " бросок ", d.roll.get("by", 0), " голос ", d.pub.get("vote", {}).get("t", "-"), " done ", d.pub.get("done", []).size(), " поз ", d.pos(me).round(), " жизни ", d.pub.get("lives", 0))
	if a.arg("spy") != "" and d.phase == "play" and d.land().life: _spy(d, me, m, dt); return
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
	elif a.has("camdbg") and d.fighting():
		var A: Transform3D = d.pub.fray.at; for k in 12:
			var y := k * TAU / 12; m.place(A.origin + Vector3(sin(y), 0.1, cos(y)) * 7.6, y + PI); for i in 25: await get_tree().physics_frame
			var c0 := m.global_position + Vector3(0, 1.1, 0); var r := m.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(c0, m.cam.global_position, 1)); print("КАМ ", k, " герой ", (m.position - A.origin).snapped(Vector3.ONE * 0.01), " рука ", snappedf(m._arm.get_hit_length(), 0.01), " камера ", (m.cam.global_position - A.origin).snapped(Vector3.ONE * 0.01), " луч ", r.get("position", Vector3.ZERO) - A.origin if r else "свободно", " плечо ", m._sd)
		get_tree().quit()
	elif d.fighting() and d.in_fray(me): _fight(d, me)
	elif d.fighting(): d.fray.join()
	elif d.ui.shop: _buy(d, me)
	elif d.talk: _talk(d)
	elif a.has("bossnow") and a.has("host") and not seen.has("boss"):   # сразу к хозяину подземелья или к Хохотуну
		seen.boss = 1; for id: int in d.crew(): d.hero(id).lvl = int(a.arg("lv", "3")); d.hero(id).hp = d.most(id)
		if a.arg("bossnow") == "clown": d.fray.clown()
		else: for s: Dictionary in d.land().spots: if s.sc == "boss" and d.land().plan.deeps[s.deep_n].main: d._all(&"_port", [{me: [s.p + Vector3(0, 0.3, 4), 0.0]}, false]); d.fray.boss(me, s.id); return
	else: _walk(d, me, m)
func _buy(d: Quest, me: int) -> void:
	var L: Array = d.pub.get("shop", []); for i in L.size(): if d.pub.gold >= d.price(L[i]) and d.hero(me).bag.size() < Quest.BAG and L[i] in ["potion", "elixir", "bomb"]: d.buy(i); print("КУПИЛ ", L[i]); return
	d.ui.shop = false; d.shut()
func _talk(d: Quest) -> void:
	var L: Array = d.talk.o.filter(func(o: Dictionary) -> bool: return o.no == "" and not o.bye); if float(d.stage._spin) - ft < float(a.arg("read", "0.8")): return
	ft = d.stage._spin; var k := "%s_%s" % [d.talk.n, d.talk.i]; log_[k] = log_.get(k, 0) + 1
	if L.is_empty() or log_[k] > 5: d.shut(); return
	var o: Dictionary = L[0] if a.has("first_") else L.pick_random(); d.pick(o.q)
var wait_ := 0.0
func _fight(d: Quest, me: int) -> void:
	var ks := "%d/%d/%d" % [d.pub.fray.n, d.pub.fray.rd, d.pub.fray.side]; if ks != last: last = ks; print("РАУНД ", ks, " жизнь ", d.hero(me).hp, "/", d.most(me), " враги ", d.pub.fray.foes.map(func(q: Dictionary) -> String: return "%s %d/%d" % [q.k, q.hp, q.max]))
	th = 0.12; var m := d.play.me(); var hd := d.hand; m.wish = Vector2.ZERO; if not hd.on(): return
	var F := d.fray.alive(); if F.is_empty(): return
	F.sort_custom(func(x: int, y: int) -> bool: return d.fray.gap(me, -1 - x) < d.fray.gap(me, -1 - y)); hd.lock = -1 - F[0]; hd.foe = hd.lock; var v := d.stage.at(hd.foe) - m.position; m.yaw = atan2(-v.x, -v.z); m.pitch = -0.12
	var far: bool = d.hero(me).cls in Fray.FAR; var g := d.fray.gap(me, hd.foe); var sd := sin(t * 0.7 + me % 5) * 0.5; m.wish = Vector2(sd, -1.0) if g > (8.0 if far else 1.6) else Vector2(sd, 0.8 if far and g < 4.0 else 0.0); m.dash_run = g > 6.0; var h := d.hero(me); var low := float(h.hp) / d.most(me)
	if d.fray.side() < 0: m.wish = Vector2.ZERO; if d.fray.pay(me, "dodge") and randf() < 0.1: hd.dodge()
	if d.fray.side() < 0: return
	if hd._from_t != hd._sig: hd._from_t = hd._sig; wait_ = 0.0
	wait_ += 0.12; if not hd._sig.is_empty() and wait_ > 6.0 and d.fray.can(me): d.fray.ask("end"); return   # дальше не дойти
	if d.ui._cast: if d.hero(me).luck > 0 and randf() < 0.05: d.fray.ask("luck")
	if d.ui._cast: return
	if d.fray.ap(me)[0] <= 0 and d.fray.ap(me)[1] > 0 and not hd.no("def"): d.fray.ask("def"); return
	if low < 0.4 and hd.bag_of(0)[0] >= 0 and d.fray.pay(me, "item"): hd.item(0); return
	var fl := hd.fallen(); if fl != 0: var w := d.pos(fl) - m.position; m.yaw = atan2(-w.x, -w.z); m.wish = Vector2(0, -1) if w.length() > 1.6 else Vector2.ZERO; hd.help(); if w.length() > 1.6: return
	if hd.bag_of(1)[0] >= 0 and F.size() > 1 and d.fray.pay(me, "item") and randf() < 0.05: hd.item(1); return
	var S := d.fray.skills(me); for i in S.size():
		if d.fray.cool(me, S[i]) > 0.0 or not d.fray.pay(me, "sk", S[i]): continue
		var to: String = Tale.SKILLS[S[i]].to; if to == "down" and fl == 0: continue
		if to == "ally" and not d.fray.ours().any(func(x: int) -> bool: return float(d.hero(x).hp) / d.most(x) < 0.6): continue
		if to in ["foe", "foes"] and hd.far(S[i]) or (S[i] == "whirl" and g > 2.5): continue
		hd.skill(i); return
	if d.pub.fray.env > 0 and F.size() > 1 and randf() < 0.05: d.fray.ask("env"); return
	if randf() < 0.02: d.fray.ask("def"); return
	if not hd.far(): hd.hit()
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

var _sc: Camera3D
var _sn := -1
var _st := 0.0
func _spy(d: Quest, me: int, m: Player, dt: float) -> void:   # --spy=folk|spots|deep: камера обходит жителей или все места подряд, --each=сек
	_st -= dt; var l := d.land(); var L: Array = []; if _sc == null: _sc = Camera3D.new(); _sc.fov = 55; add_child(_sc); d.ui.visible = false
	match a.arg("spy"):
		"folk": for f: Dictionary in l.life.folk: L.append(f.p)
		"names": for s: Dictionary in l.spots: if s.get("folk", "") != "": L.append(s.pup)
		"spots": for s: Dictionary in l.spots: if s.tile >= 0 and s.has("node"): L.append(s.node)
		"deep": for s: Dictionary in l.spots: if s.tile < 0 and s.has("node"): L.append(s.node)
	if _st < 0.0:
		_st = float(a.arg("each", "2")); _sn = (_sn + 1) % L.size(); var q: Vector3 = L[_sn].global_position
		if a.arg("spy") == "folk":
			var A: Array = l.life.folk.filter(func(f: Dictionary) -> bool: return not f.kid); if _sn == 0: A[0].do = "sweep"; A[0].t = 99.0
			if _sn == 1: for i in 2: var f: Dictionary = A[1 + i]; f.b = l.benches[0]; f.bx = -0.38 + 0.76 * i; f.do = "sit"; f.bk = i; f.p.position = l.on_land(f.b * Vector3(f.bx, 0, -0.9)); f.to = f.p.position
		else: m.place(q + Vector3(0, 0.3, 0) + L[_sn].global_basis * Vector3(1.9, 0, -5.2), 0.0)
		for s: Dictionary in l.spots: if s.get("node") == L[_sn]: print("МЕСТО ", _sn, " ", s.sc, " ", d.land().plan.tiles[s.tile] if s.tile >= 0 else "подземелье")
	var o: Node3D = L[_sn]; var k: float = float(a.arg("far", "2.6")); var p0 := o.global_position + Vector3(0, 0.75, 0); var w := o.global_basis.orthonormalized() * Vector3(sin(0.6), 0.28, -cos(0.6)) * k; _sc.global_position = p0 + w; _sc.look_at(p0); _sc.make_current()
