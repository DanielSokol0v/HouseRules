extends Node
# --auto [--host|--join] --n=2 --skip --shots=ПАПКА --port= --tag= --door=race --no=1 --every=1.0 --sec=40 --voice
var a: PackedStringArray
var last := ""
var t := 0.0
var th := 0.0
var fps: Array[float] = []
var asked := false
var log_in := {}
func arg(k: String, d := "") -> String:
	for x in a:
		if x.begins_with("--" + k + "="): return x.substr(k.length() + 3)
	return d
func has(k: String) -> bool: return "--" + k in a or arg(k) != ""
func _ready() -> void:
	a = OS.get_cmdline_user_args(); for i in int(arg("shift", "0")): add_child(Node3D.new())   # у гостей другие служебные имена, как на разных компьютерах
	Net.my_name = arg("name", "Бот"); Net.solo = has("solo"); Madness.skip = float(arg("mad", "0"))
	Voice.heard.connect(func(id: int, lv: float, m: int) -> void:
		if id != Net.me() and lv > 0.0: log_in["%d/%d" % [id, m]] = log_in.get("%d/%d" % [id, m], 0) + 1)
	if has("backs"): add_child(load("res://tests/backs.gd").new())
	if has("cap"): var cp := Node.new(); cp.set_script(load("res://tests/cap.gd")); cp.dir = arg("cap"); add_child(cp)
	if has("prof"): var pf := Node.new(); pf.set_script(load("res://tests/prof.gd")); add_child(pf)
	if has("camtry"): var cy := Node.new(); cy.set_script(load("res://tests/cam_try.gd")); cy.a = self; add_child(cy)
	if has("bombtry"): var bt := Node.new(); bt.set_script(load("res://tests/bomb_try.gd")); bt.a = self; add_child(bt)
	await get_tree().create_timer(0.5).timeout
	if has("p93"): var pp := Node.new(); pp.set_script(load("res://tests/p93.gd")); pp.a = self; add_child(pp); pp.run()
	if has("trk"): var pt := Node.new(); pt.set_script(load("res://tests/trk.gd")); add_child(pt); pt.run(); return
	if has("fuzz"): var pf := Node.new(); pf.set_script(load("res://tests/fuzz.gd")); pf.a = self; add_child(pf); pf.run()
	if has("host"): Net.host(int(arg("port", "27016")))
	elif has("join"):
		await get_tree().create_timer(float(arg("wait", "1.5"))).timeout
		Net.join("127.0.0.1", int(arg("port", "27016")))
	if has("host"):
		while Net.players.size() < int(arg("n", "1")): await get_tree().process_frame
		await get_tree().create_timer(1.0).timeout; shot("room"); print("ROOM ", snappedf(t, 0.1), " ", Net.players.values().map(func(p: Dictionary) -> String: return p.kind)); await get_tree().create_timer(0.2).timeout; Net.start()
	if has("skip"):
		while get_parent().intro == null and get_parent().play == null: await get_tree().process_frame
		await get_tree().create_timer(0.7).timeout
		if get_parent().intro: get_parent()._skip.rpc()
	if has("rip"): await _rip()
	if has("dtest"): await _dtest()
var _hold_ := false
func _dtest() -> void:   # дверь твёрдая? не прижимает ли к ней? не входим ли в стены?
	while get_parent().play == null: await get_tree().process_frame
	_hold_ = true; await get_tree().create_timer(2.5).timeout; var p: PlayHall = get_parent().play; var m := p.me(); m.bot = true
	for d: Dictionary in p.doors():
		if d.pos[1] > 1.0: continue
		var b := Basis(Vector3.UP, d.yaw); var at := Vector3(d.pos[0], d.pos[1], d.pos[2]); m.place(at + b * Vector3(0.1, 0.05, 1.2), d.yaw); m.yaw = d.yaw; m.wish = Vector2(0, -1); await get_tree().create_timer(0.9).timeout; var z := (b.inverse() * (m.global_position - at)).z; print("ДВЕРЬ ", d.id, " упёрся в ", snappedf(z, 0.01), " м от створки ", "ПЛОХО" if z < 0.2 else "")
	var mn := 9.0; var sp := m.get_world_3d().direct_space_state; var hit := 0
	for i in 40:   # бежим куда попало и меряем до ближайшей стены
		m.yaw = i * 2.4; m.wish = Vector2(0.4, -1); await get_tree().create_timer(0.18).timeout
		for k in 16: var q := PhysicsRayQueryParameters3D.create(m.global_position + Vector3(0, 0.8, 0), m.global_position + Vector3(cos(k * TAU / 16), 0.8 / 1.0 * 0.0, sin(k * TAU / 16)) + Vector3(0, 0.8, 0), 1); var r := sp.intersect_ray(q); if r: mn = minf(mn, (r.position as Vector3).distance_to(q.from)); hit += 1
	print("СТЕНЫ ближе всего ", snappedf(mn, 0.01), " замеров ", hit)
	var d: Dictionary; for q: Dictionary in p.doors(): if q.id == "horror": d = q
	var b := Basis(Vector3.UP, d.yaw); var at := Vector3(d.pos[0], d.pos[1], d.pos[2]); m.place(at + b * Vector3(0.1, 0.05, 0.6), d.yaw); m.yaw = d.yaw; m.wish = Vector2(0, -1); p.ask("horror"); var t0 := 0.0; var s := ""; var lz := 0.0
	while p.place == null and t0 < 20.0:
		await get_tree().create_timer(0.25).timeout; t0 += 0.25; var z := (b.inverse() * (m.global_position - at)).z; if absf(z - lz) > 0.15: s += "%.2f:%.2f%s " % [t0, z, "*" if m.grabbed else ""]; lz = z
	print("У ДВЕРИ ", s); get_tree().quit()
func _rip() -> void:   # изгнание крупным планом: --rip=зверь
	while get_parent().play == null: await get_tree().process_frame
	await get_tree().create_timer(2.0).timeout; var p: PlayHall = get_parent().play; var n := Animal.make(arg("rip", "tiger")); n.position = Vector3(0, 0, 4.0); n.rotation.y = PI; p.add_child(n); n.mood = "startle"; n.mesh.layers = 2; var c := Camera3D.new(); c.fov = 55; p.add_child(c); c.position = Vector3(0.7, 2.25, 7.3); c.look_at(Vector3(0, 0.95, 4.0)); c.current = true; p.hud.visible = false
	var r := Rip.start(p, n); await get_tree().create_timer(1.0).timeout; var go := [true]; (func() -> void: await r.play_all(); go[0] = false).call(); var i := 0; var t0 := Time.get_ticks_msec(); var mx := 0
	while go[0]:
		if i % 14 == 0: get_viewport().get_texture().get_image().save_jpg("%s/rip_%03d.jpg" % [arg("shots"), i / 14], 0.9)
		i += 1; var q := Time.get_ticks_msec(); await get_tree().process_frame; mx = maxi(mx, Time.get_ticks_msec() - q)
	print("RIP мс ", Time.get_ticks_msec() - t0, " худший кадр ", mx); get_tree().quit()
func shot(n: String) -> void:
	if arg("shots") != "": get_viewport().get_texture().get_image().save_png("%s/%s%s.png" % [arg("shots"), arg("tag"), n])
var _ns := 0.0
var _rt := 0.0
var _rs := 0.0
func _racing(p: PlayHall, d: float) -> void:   # гонка: выбрать, поехать, снимать, писать итоги
	var r := p.race; if not r.here() or r.place == null: return
	_rt += d; r._bot = not has("still"); _rs += d
	if has("laps") and r.place.track: r.place.track.laps = int(arg("laps"))
	if r.phase == "garage" and _rt > float(arg("gar", "3")):
		_rt = -1e3
		if has("host"): var o := arg("ropt", "0,0,1,8").split(","); r.opt = {"cup": int(o[0]), "map": int(o[1]) if not Parts.sled else r.opt.map, "class": int(o[2]), "all": int(o[3])}; r.begin()
	if arg("shots") != "" and _rs > float(arg("every", "2")): _rs = 0.0; _k += 1; get_viewport().get_texture().get_image().save_jpg("%s/%s%03d_%s.jpg" % [arg("shots"), arg("tag"), _k, r.phase], 0.85)
	if has("dbg") and Engine.get_process_frames() % 60 == 0: print("DBG %s %.1f ref %s vis %s cam %s line %s" % [r.phase, r.clock, r.ref.position, r.ref.is_visible_in_tree(), r.cam.position, r._line.get("len", 0)], " ", ["%.1f gas %.1f prog %.0f stun %.1f b %.1f" % [r.my.speed, r.my.gas, r.my.prog, r.my.stun, r.my.boost]] if r.my else "", r.karts.values().map(func(k: Kart) -> String: return "%d:%.0f" % [k.rank, k.prog]))
	if r.phase == "run" and arg("give") != "" and r.my and r.my.slots.is_empty() and Engine.get_process_frames() % 90 == 0: var g := arg("give").split(","); var it := g[(_k + Engine.get_process_frames() / 90) % g.size()]; r.my.slots = [[it, RaceItems.DB[it][2]]]; r.my.rollt = 0.0
	if r.phase != log_in.get("ph", ""): log_in.ph = r.phase; print("RACE ", arg("name"), " ", snappedf(t, 0.1), " ", r.phase, " ", r.pub.get("map", ""), " карт ", r.karts.size(), " узлов ", get_tree().get_node_count(), " ", (r.pub.res.map(func(q: Array) -> String: return "%s %.1f +%d" % [q[1], q[3], q[4]]) if r.phase == "end" else ""))
var _k := 0
var _qb := false
var _mus := ""
func _process(d: float) -> void:
	t += d; var i: Intro = get_parent().intro; var p: PlayHall = get_parent().play
	if t > float(arg("sec", "60")): _bye(); return
	if Snd._name != _mus: _mus = Snd._name; print("МУЗЫКА %.0f %s" % [t, _mus])
	if p: _racing(p, d); _slash(p, d); _haunt(p, d); _tact(p, d); _mess(p, d); _wild(p, d); _winter(p); _casino(p); _quiz(p); _duel(p, d)
	if p and has("qtry"): _quit(p, d)
	if p and arg("fin") != "" and t > float(arg("fin")) and has("host") and p.race.phase == "run" and not log_in.has("fin"): log_in.fin = 1; p.race._finish()
	if p and has("go") and has("host") and t > 14.0 and not log_in.has("go"): log_in.go = 1; (p.wild if p.wild.on() else p.mess).start()
	if p and has("who") and p.me() and fmod(t, 4.0) < d:   # кто что видит: для проверки входа посреди игры
		var q: Node = null; for z: Node in [p.race, p.slash, p.haunt, p.duel, p.decoy, p.wild, p.mess]: if z.on(): q = z
		if q: var pb: Dictionary = q.pub; print("КТО ", arg("name"), " %.0f " % t, q.name, " ", q.phase, " cast ", pb.get("cast", pb.get("grid", [])).size(), " fit ", pb.get("fit", []), " st ", pb.get("st", {}), " я ", Net.me(), " вид ", p.me().visible, " где ", p.me().position.snapped(Vector3.ONE * 0.1), " камера ", get_viewport().get_camera_3d().get_parent().name, " карты ", p.race.karts.values().map(func(k: Kart) -> Array: return [k.key, k.mine, k.auto, roundi(k.prog), k.slots]) if q == p.race else "", " folk ", q.folk.size() if "folk" in q else -1)
	if p and arg("cut") != "" and t > float(arg("cut")) and not log_in.has("cut"): log_in.cut = 1; print("ОБРЫВ"); multiplayer.multiplayer_peer.close()
	if p and p.quest and p.quest.here() and not _qb: _qb = true; var qb := Node.new(); qb.set_script(load("res://tests/quest_bot.gd")); qb.p = p; qb.a = self; add_child(qb)
	if i and i.part != last and arg("shots") != "" and not has("skip"):
		last = i.part
		for k in 3: await get_tree().create_timer(1.1).timeout; shot("i_%s_%d" % [last, k])
	if i and fmod(t, 3.0) < d: print("INTRO ", snappedf(t, 0.1), " ", i.part, " ", i.skip, " ", get_parent()._skips)
	if p == null or p.me() == null: return
	th += d; fps.append(d); var m := p.me(); m.bot = not _live or has("film")
	if _live: pass
	elif p.slash.here() or p.haunt.here() or p.duel.here() or p.quest.here(): pass
	elif p.place and p.place.id == "theatre": m.wish = Vector2.ZERO
	elif p.place and p.place.id in ["mess", "wild"]:
		if p.place.id == "mess" and arg("mtry") == "": m.wish = Vector2.ZERO
	elif _hold_ or has("walk"): pass
	elif fmod(th, 1.7) < d: m.wish = Vector2(randf_range(-0.4, 0.4), -1.0) if randf() < 0.8 else Vector2.ZERO; m.yaw += randf_range(-1.4, 1.4)
	if th > 1.5 and th - d <= 1.5: m.emote(Player.EMOTES[Net.me() % 5])
	m.first = has("first") or (p.place != null and not p.place.id in ["wild", "mess"]); m.lit = m.lit if _live else has("torch")
	if has("voice"):
		var x := PackedVector2Array(); x.resize(int(48000 * d)); var man := int(th / 2.0) % 3; var am: float = [0.012, 0.10, 0.55][man]; var on := fmod(th, 2.0) < 1.5
		for q in x.size(): var v := ((randf() * 2.0 - 1.0) * am if man == 0 else sin((th + q / 48000.0) * 1300.0) * am * (0.7 + 0.3 * sin(th * 20.0))) if on else randf() * 0.001; x[q] = Vector2(v, v)
		if not Voice.on: Voice.on = true
		Voice.feed(x, 48000.0)
	if has("host") and arg("door") != "" and not asked and Net.all_here() and th > float(arg("ask", "4")):
		asked = true; if arg("door") in ["camp", "manor", "arena", "quest", "tact", "mess", "wild"]: p.move_all(arg("door"))
		else: p.ask(arg("below", "decoy") if arg("door") == "horror" else arg("door"))
	if p.vote and not Net.me() in p.vote.votes and p.vote.left < 19.0 - fmod(Net.me(), 7) * 0.3: p.cast(arg("no") == "")
	if has("toy") and not has("host") and p.place == null and fmod(th, 1.0) < d: p.lobby._act.rpc("bone", 1)
	if has("walk"): _walk(p, d)
	if arg("back") != "" and p.place and not _home:
		_bback += d
		if p.place.id == "manor" and _bback > 6.0 and _bback - d <= 6.0:
			for k in 7: var a := k * TAU / 7.0; var o := p.place.global_position + Vector3(0, 1.5, 5.0); var h := p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + Vector3(sin(a), 0, cos(a)) * 12.0, 1)); if h: p.haunt.omens._words(h.position - p.place.global_position + h.normal * 0.02, atan2(h.normal.x, h.normal.z), k)
		if _bback > float(arg("back")): _home = true; p.move_all("hall")
	if arg("hop") != "": _hop(p, d)
	elif p.place: _mode(p, d)
	_ns -= d
	if arg("shots") != "" and _ns < 0.0: _ns = float(arg("every", "1.0")); shot("h_%02d" % _k); _k += 1
var _dt := 0.0
var _cel := 0.0
var _goal := {}
var _last_ph := ""
var _last_sab := ""
var _round := 0
var _tour := -1
func _mode(p: PlayHall, d: float) -> void:   # бот играет в «Подмену» честными просьбами к хозяину
	var c := p.decoy; var me := p.me(); var id := Net.me()
	if arg("hop") != "": _hop(p, d); return
	if has("film") and has("host"):
		if not _live and not p.busy: _live = true; var f := Node.new(); f.set_script(load("res://tests/film.gd")); f.p = p; f.dir = arg("film"); add_child(f); f.run()
		return
	if p.place.id != "theatre": return
	if has("gpu"): _gpu(p)
	if c.phase != _last_ph: _last_ph = c.phase; print("DEC ", arg("tag"), arg("name"), " t=", snappedf(t, 0.1), " ", c.phase, " живых ", c.pub.get("alive", []).size(), " сделано ", c.pub.get("done"), "/", c.pub.get("total"), " я подменыш ", c.evil, " ", c.pub.get("result", {}).get("why", ""), c.pub.get("verdict", {}) if c.phase == "verdict" else ""); _dt = 0.0
	_dt += d; var sb: String = c.pub.get("sab", "")
	if sb != _last_sab: print("DEC ", arg("name"), " t=", snappedf(t, 0.1), " саботаж ", sb if sb else "снят"); _last_sab = sb
	if has("film"): return
	if has("keys") and has("host") and c.phase == "play" and not _live: _keys(p, c); return
	if _live: return
	if has("tour") and c.phase == "play": _show(p, c); return
	match c.phase:
		"over":
			if has("host") and _dt > 4.0:
				_dt = -30.0
				_round += 1
				if _round == 1: c.opening_again()
			elif _round == 2: p.move_all("hall")
		"wait":
			if has("host") and c.ready_all() and _dt > 3.0: for q: Array in [["tasks", int(arg("tasks", "4"))], ["talk", 0], ["vote", 20], ["cool", 15]]: c.set_opt(q[0], q[1])
			if has("host") and c.ready_all() and _dt > 3.0: _dt = -5.0; c.start()
		"play":
			if _dt < 1.5: return
			_dt = randf_range(-0.6, 0.0) if arg("slow") == "" else -float(arg("slow"))
			if has("mob") and has("host") and c.me_alive() and c.bell_cool <= 0.0 and not c.pub.bodies: _to(p, c.spot("bell"), "bell"); await get_tree().create_timer(0.6).timeout; c._bell.rpc_id(1); return
			if has("mob") and c.evil: return
			if c.evil and c.me_alive():
				if c.sab_cool <= 0.0 and c.pub.sab == "": c.sabotage(arg("sab", Decoy.SABS.keys().pick_random())); return
				if c.cool <= 0.0 and arg("peace") == "":
					var v: Array = c.pub.alive.filter(func(i: int) -> bool: return not i in c.mates and i in p.players)
					if v: var x: int = v.pick_random(); me.place(p.players[x].position + Vector3(0.7, 0, 0), PI / 2); await get_tree().create_timer(0.5).timeout; c._hit.rpc_id(1, x)
				return
			if c.me_alive() and c.pub.bodies and randf() < 0.4: var b: int = c.pub.bodies.keys()[0]; me.place(c.pub.bodies[b][0] + Vector3(0, 0, 1.0), 0.0); await get_tree().create_timer(0.5).timeout; c._report.rpc_id(1, b); return
			if c.me_alive() and c.pub.sab and arg("nofix") == "": for k: String in Decoy.SABS[c.pub.sab][2]: if not k in c.pub.get("turned", []) and randf() < 0.6: _to(p, c.spot(k), k); c._open.rpc_id(1, k); await get_tree().create_timer(1.1).timeout; c._fix.rpc_id(1, k); return
			for q: Dictionary in c.tasks:
				if q.done: continue
				if q.k == "posters": var x: int = q.set[0]; me.place(c.at(p.place.info.posters[x]) - Vector3(0, 1.45, 0) + Vector3(sin(p.place.info.posters[x][3]), 0, cos(p.place.info.posters[x][3])) * 1.0, p.place.info.posters[x][3]); await get_tree().create_timer(0.6).timeout; c._done.rpc_id(1, "posters", x)
				elif q.k == "prop": _to(p, c.spot("stage" if q.n else "prop"), "stage" if q.n else "prop"); await get_tree().create_timer(0.6).timeout; c._done.rpc_id(1, "prop")
				else:
					_to(p, c.spot(q.k), q.k); await get_tree().create_timer(0.4).timeout; c._use = {"do": "task", "k": q.k, "text": ""}; if c.phase == "play": c.act(); await get_tree().create_timer(1.2).timeout; if c.game: c.finish(q.k)
				break
		"meet": if c.me_alive() and _dt > 3.0 + fmod(id, 5) * 0.4: _dt = -20.0; var a: Array = c.pub.alive.filter(func(i: int) -> bool: return i != id); c._vote.rpc_id(1, (a.max() if has("mob") else a.pick_random()) if a and (has("mob") or randf() < 0.8) else 0)
func _show(p: PlayHall, c: Decoy) -> void:   # по очереди всё, что бывает на экране
	var k := int(_dt / 2.2); var me := p.me()
	if k == _tour or not has("host"): return
	_tour = k; c.shut(); c.ui.map = false; c.ui.menu = false; c.evil = false; me.lit = false
	match k:
		0: me.place(Place3(0, 0.05, 8), 0.0)
		1: c.ui.map = true
		2: c.evil = true; c.ui.menu = true; c.cool = 0; c.sab_cool = 0; me.place(Place3(-10, 0.05, 0), 0.0)
		3: c.pub.sab = "dark"; c._push(); me.lit = true; me.place(Place3(-14, 0.05, 11), 0.6)
		4: c.pub.sab = "crit"; c._push(50.0); me.place(Place3(16, 0.05, -4), 0.7)
		5: c.pub.sab = "doors"; c._push(12.0); me.place(Place3(-10, 0.05, 4), 0.75)
		6: c.pub.sab = "stage"; c._push(); me.place(Place3(-3, 0.65, -2), 1.1)
		7: c.pub.sab = ""; c.pub.carry = [c.pub.cast[1]]; c.pub.bodies = {c.pub.cast[2]: [Place3(1, 0.65, -5), 0.4, p.players[c.pub.cast[2]].kind]}; c.pub.alive.erase(c.pub.cast[2]); c._push(); me.place(Place3(0, 0.65, -2.2), 0.0)
		8: c.pub.bodies = {1: [Place3(1, 0.65, -5), 0.4, me.kind]}; c.pub.alive.erase(1); c._push()
		9: me.place(Place3(0, 0.65, -2.2), 0.0)
		10: me.place(Place3(-15, 0.05, -7), 1.2)
		11: me.place(Place3(-15, 0.05, 1), 1.2)
		12: me.place(Place3(16, 0.05, 9), -1.2)
		13: me.place(Place3(16, 0.05, 3), -1.2)
var _gt := -1.0
var _gs: Array[float] = []
func _gpu(p: PlayHall) -> void:   # сколько видеокарта тратит на кадр в разных местах театра
	var v := get_viewport().get_viewport_rid()
	if _gt < 0.0: RenderingServer.viewport_set_measure_render_time(v, true); DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); _gt = 0.0
	var k := int(_gt / 2.0); _gt += get_process_delta_time(); var q: Array = [[0, 14, 0.0], [0, 6, 0.0], [-10, 12, 0.0], [-14, 11, 0.6], [16, -4, 0.7], [0, -11, 3.1]][k % 6]; p.me().place(Place3(q[0], 0.7 if q[1] < -0.0 and q[0] == 0 else 0.05, q[1]), q[2]); p.me().lit = true; p.place.dark = float(k / 6 % 2)
	if fmod(_gt, 2.0) > 0.6: _gs.append(RenderingServer.viewport_get_measured_render_time_gpu(v))
	if int(_gt / 2.0) != k: _gs.sort(); print("DEC GPU место ", k % 6, " темно ", k / 6 % 2, " ", snappedf(_gs[_gs.size() / 2], 0.01), " мс"); _gs.clear()
var _live := false
func _tap(code: int) -> void:   # настоящее нажатие: клавиша или (меньше нуля) кнопка мыши
	for d in [true, false]:
		var e: InputEvent
		if code < 0: e = InputEventMouseButton.new(); e.button_index = -code; e.position = get_viewport().get_visible_rect().size / 2
		else: e = InputEventKey.new(); e.physical_keycode = code; e.keycode = code
		e.pressed = d; Input.parse_input_event(e); await get_tree().process_frame; await get_tree().process_frame
func _is(n: String, v: bool) -> void: print("DEC КЛАВИШИ ", n, ": ", "да" if v else "НЕТ")
func _keys(p: PlayHall, c: Decoy) -> void:
	_live = true; var me := p.me(); var o: int = c.pub.cast.filter(func(i: int) -> bool: return i != 1)[0]
	for i: int in c.S.roles: c.S.roles[i] = i == 1
	c.evil = true; c.mates = [1]; c.cool = 0.0; c.sab_cool = 0.0; c.S.sabcd = 0.0; c.S.cd[1] = 0.0; await get_tree().create_timer(0.5).timeout
	await _tap(KEY_TAB); await get_tree().create_timer(0.2).timeout; _is("план открылся", c.ui._view.visible); await _tap(KEY_TAB)
	await _tap(KEY_Q); _is("список саботажей", c.ui.menu); await _tap(KEY_1); await get_tree().create_timer(0.3).timeout; _is("свет погас", c.pub.sab == "dark")
	me.place(c.spot("fuses") + Vector3(0, 0.1, 0), 0.0); await get_tree().create_timer(0.3).timeout; await _tap(KEY_E); _is("открылся ремонт", c.game != null); await _tap(KEY_ESCAPE); _is("Esc закрыл", c.game == null and not p.stopped())
	await _tap(KEY_E); await get_tree().create_timer(1.2).timeout; if c.game: c.game._win()
	await get_tree().create_timer(1.2).timeout; _is("свет починен", c.pub.sab == "")
	me.place(p.players[o].position + Vector3(0, 0, 1.2), 0.0); await get_tree().create_timer(0.4).timeout; _is("вижу жертву", c.victim() == o); c.S.cd[1] = 0.0; c.cool = 0.0; await _tap(-1); await get_tree().create_timer(0.4).timeout; _is("нападение", not o in c.pub.alive and o in c.pub.bodies)
	await _tap(KEY_R); await get_tree().create_timer(0.5).timeout; _is("собрание", c.phase == "meet"); await get_tree().create_timer(1.0).timeout
	for b in c.ui.find_children("*", "Button", true, false):
		if b.text != "Воздержаться": continue
		for d in [true, false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = d; e.position = b.get_global_rect().get_center(); e.global_position = e.position; get_viewport().push_input(e); await get_tree().process_frame
	await get_tree().create_timer(0.5).timeout; _is("голос мышью", 1 in c.pub.voted or c.phase == "verdict")
	await get_tree().create_timer(19.0).timeout; me.place(c.spot("bell") + Vector3(0, 0.1, 0), PI); await get_tree().create_timer(6.0).timeout; if c.phase == "play": await _tap(KEY_E); await get_tree().create_timer(0.5).timeout; _is("звонок", c.phase == "meet")
	else: print("DEC КЛАВИШИ звонок не проверен, фаза ", c.phase)
func Place3(x: float, y: float, z: float) -> Vector3: return Vector3(400 + x, y, z)
func _to(p: PlayHall, at: Vector3, k: String) -> void:
	var y: float = p.place.info.stations[k].yaw if k in p.place.info.stations else 0.0; p.me().place(at + Vector3(randf_range(-0.2, 0.2), 0.05, 0), y + PI if absf(at.x - 400.0) > 12.0 else y)
func _bye() -> void:
	set_process(false); fps.sort(); var p: PlayHall = get_parent().play; var n := fps.size()
	print("BYE ", arg("tag"), " игроков ", Net.players.size(), " зверей разных ", _uniq(), " кадр ср ", snappedf(1000.0 * fps.reduce(func(x: float, y: float) -> float: return x + y, 0.0) / maxi(n, 1), 0.01), " мс, худшие 1% ", snappedf(1000.0 * fps[int(n * 0.99)], 0.1) if n else 0, " | все в холле ", Net.all_here(), " | сообщение ", get_parent()._msg.text, " | busy ", p.busy if p else "-", " | слышал ", log_in)
	if p: print("POS ", arg("tag"), " ", p.players.keys().map(func(k: int) -> String: var q: Vector3 = p.players[k].position; return "%d:%.1f,%.1f,%.1f" % [k % 1000, q.x, q.y, q.z]))
	get_tree().quit()
func _uniq() -> int:
	var s := {}
	for p: Dictionary in Net.players.values(): s[p.kind] = 1
	return s.size()

var _st := {}
var _ec: Camera3D
var _sw := 0.0
var _sm := 0
var _hk := {}
func _haunt(p: PlayHall, d: float) -> void:   # «Поместье»: --door=manor --hopt=сложность,добить,минут --speed=4 --seed=1
	var c := p.haunt; if not c.here() or p.busy: return
	if c.phase != _st.get("ph", ""):
		_st.ph = c.phase; _sw = 0.0; var r: Dictionary = c.pub.get("result", {}); print("HA ", arg("name"), " ", snappedf(t, 0.1), " ", c.phase, " ", {"win": r.win, "out": r.out, "all": r.all, "docs": r.docs, "time": r.time} if r else "")
		if c.phase == "over" and has("host"): print("HA явления ", c.omens.count, " он ", c.mind.log_, " охот ", c.mind.hunts, " застреваний ", c.brain.stucks, " худший кадр мс ", _worst)
	_sw += d
	if has("host") and not has("trig") and c.phase == "wait" and c.ready_all() and _sw > 1.0 and _sm < int(arg("matches", "1")):
		_sm += 1; t = float(arg("sec", "60")) - float(arg("len", "960")); var o := arg("hopt", "1,4,30").split(","); c.opt = {"diff": int(o[0]), "fill": int(o[1]), "time": int(o[2])}; c.sd = int(arg("seed", "0")); c.brain.ease = float(arg("ease", "0.1")); c.start(); Engine.time_scale = float(arg("speed", "1")); Engine.physics_ticks_per_second = int(60 * maxf(1.0, Engine.time_scale / 2.0)); Engine.max_physics_steps_per_frame = 16
	if has("host") and c.phase == "over" and _sw > 6.0:
		if _sm < int(arg("matches", "1")): c.opening()
		else: _bye(); return
	if not has("host") and c.phase == "intro" and Engine.time_scale == 1.0 and arg("speed") != "": t = float(arg("sec", "60")) - float(arg("len", "960")); Engine.time_scale = float(arg("speed"))
	if c.phase != "play": return
	if _sw > 2.0: _worst = maxi(_worst, int(d * 1000.0 / Engine.time_scale))
	if d > 0.05 and has("gms"): print("HA рывок ", int(d * 1000), " мс на ", snappedf(c.S.get("tm", 0.0), 0.1), " он ", c.mst, " дело ", c.job)
	if has("gms"):
		var v := get_viewport().get_viewport_rid(); if not _hk.has("gm"): _hk.gm = {}; RenderingServer.viewport_set_measure_render_time(v, true)
		var r := c.manor().room_at(p.me().position); var q: Array = _hk.gm.get_or_add(r, [0.0, 0.0, 0.0, 0, 0]); var gp := RenderingServer.viewport_get_measured_render_time_gpu(v); q[0] += gp; q[1] = maxf(q[1], gp); q[2] += RenderingServer.viewport_get_measured_render_time_cpu(v) + RenderingServer.get_frame_setup_time_cpu(); q[3] += 1; q[4] = maxi(q[4], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		if t > float(arg("sec", "60")) - 1.0 and not _hk.has("gd"): _hk.gd = true; for k: String in _hk.gm: print("HA кадр %s: видеокарта %.1f мс, худший %.1f, процессор %.1f, вызовов до %d" % [k, _hk.gm[k][0] / _hk.gm[k][3], _hk.gm[k][1], _hk.gm[k][2] / _hk.gm[k][3], _hk.gm[k][4]])
	if arg("eye") != "":
		var tg: Node3D = c.mob if arg("eye") == "mob" else c.folk.get(int(arg("eye")))
		if tg and is_instance_valid(tg) and tg.position.y > -10.0:
			if _ec == null: _ec = Camera3D.new(); _ec.fov = 70; p.add_child(_ec)
			_ec.current = true; var y := tg.rotation.y if arg("eye") == "mob" else (tg as Player).body.rotation.y; var a := tg.position + Vector3(0, 1.4, 0); var w := tg.position + Basis(Vector3.UP, y + float(arg("side", "2.6"))) * Vector3(0, 1.9, -3.0); var h := p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, w, 1)); if h: w = h.position.lerp(a, 0.15)
			_ec.position = _ec.position.lerp(w, 1.0 - exp(-8.0 * d)); if _ec.position.distance_to(a) > 0.3: _ec.look_at(a)
	if not has("host"): return
	if has("hdemo"): _hdemo(p, c)
	var tm := "HA   %d:%02d " % [int(c.S.tm) / 60, int(c.S.tm) % 60]
	for id: int in c.pub.st: if c.pub.st[id][0] != _hk.get(id, -1): _hk[id] = c.pub.st[id][0]; if c.S.tm > 0.5: print(tm, c.who(id)[0], " ", Life.NAMES[_hk[id]])
	for k: String in ["keys", "free", "fuses", "power", "solved", "put", "stage", "toy"]: if str(c.pub[k]) != _hk.get(k, ""): _hk[k] = str(c.pub[k]); print(tm, k, " ", _hk[k])
	if has("dbg") and fmod(c.S.tm, 60.0) < d and has("where"): print(tm, "ОСТАЛОСЬ ", c.lore.relics, " вещи ", c.pub.items.keys().map(func(i: int) -> String: return "%d %s%s %s%s" % [i, c.pub.items[i][0], c.pub.items[i][3] if c.pub.items[i][0] == "hnote" else "", c.manor().room_at(c.pub.items[i][1]), "*" if i in c.brain.seen else ""]), " подсказки ", c.brain._docs(), " инв ", c.pub.inv)
	if has("dbg") and fmod(c.S.tm, 20.0) < d: print(tm, "страх ", int(c.S.fear), " он ", c.mind.st, " ", c.manor().room_at(c.mind.p), " цель ", c.mind.tgt, " записок ", c.pub.docs.size(), " круг ", snappedf(c.pub.hold, 0.01), " | ", c.brain.B.keys().map(func(i: int) -> String: return "%s:%s/%s %s" % [c.who(i)[0], c.brain.B[i].plan, c.brain.B[i].on, c.manor().room_at(c.pos(i)) + (" [%.1f %.1f %.1f] к [%.1f %.1f %.1f] путь %d/%d застр %d" % [c.pos(i).x, c.pos(i).y, c.pos(i).z, c.brain.B[i].goal.x, c.brain.B[i].goal.y, c.brain.B[i].goal.z, c.brain.B[i].i, c.brain.B[i].path.size(), c.brain.B[i].jam] if has("where") else "")]))
var _worst := 0
var _dm := -1
func _hdemo(p: PlayHall, c: Haunting) -> void:   # --hdemo: каждые 6 с одна сцена
	var k := int(c.S.tm / 6.0) + int(arg("from", "0")); if k == _dm: return
	_dm = k; c.brain.rest = true; var me := p.me(); var m := c.manor(); me.lit = true; var put := func(x: float, y: float, z: float, yw: float, pi_ := 0.0) -> void: me.place(Vector3(x, y, z), yw); me.yaw = yw; me.pitch = pi_
	if k < 14 or k > 15: c.mind.on = false; c._all(&"_mon", [Vector3(0, -30, 0), 0.0, "gone", "stand", 0.0, 0.0, 0.0, 0])
	var j := 0
	for id: int in c.pub.bots: j += 1; if k == 0 or k >= 10: c.folk[id].place(Vector3(-9 + j * 1.0, -3.4, -2.4) if k >= 10 else Vector3(-1.5 + j, 0.05, 1.0 + j * 0.3), 0.0)
	match k:
		0: put.call(0.0, 0.05, 8.0, 0.0); c._all(&"_mon", [Vector3(0.5, 0, 3.0), PI, "watch", "stand", 1.0, 0.0, 0.0, 1]); 
		1: put.call(-7.0, 0.05, 6.0, 1.2); c._all(&"_mon", [Vector3(-10.0, 0, 5.0), -1.9, "hunt", "hunt", 1.0, 1.0, 0.0, 1])
		2: put.call(0.0, 0.05, 6.0, 0.0); var w := c.omens._where("words", 1); print("слова ", w); if w: c.omens._fire("words", w, 1)
		3: var r: Node3D = m.mirrors[0]; var q := r.global_position + r.global_basis.z * 2.0; put.call(q.x, floorf(q.y / 3.8 + 0.1) * 3.8 + 0.05, q.z, atan2(r.global_basis.z.x, r.global_basis.z.z)); var w := c.omens._where("mirror", 1); print("зеркало ", w); if w: c.omens._fire("mirror", w, 1)
		4: var f: Vector3 = ManorPlace.v3(m.info.falls[0]); put.call(f.x * 0.75, floorf(f.y / 3.8 + 0.01) * 3.8 + 0.05, f.z * 0.7, atan2(-f.x * 0.25, -f.z * 0.3)); c.omens.show("fall", f, 1.0, 0)
		5: put.call(-9.6, 3.85, -6.6, 0.0); c.omens.show("ball", Vector3(-9.6, 3.85, -8.0), PI, 0)
		6: put.call(0, 0.05, 6.0, 0.6); c.ui.boo()
		21: put.call(0, 0.05, 6.0, 0.6); c.omens.arm("behind"); me.yaw = 3.2
		22: put.call(-7.0, 0.05, 6.0, 1.2); c.omens.arm("blackout")
		7: c.pub.docs = range(c.lore.docs.size() - 1); c.pub.keys = ["master", "attic"]; c._push(); c.ui._pg = c.brain._docs().find("sym"); c.ui.open_book()
		8: c.ui.shut(); put.call(9.5, 0.05, 6.4, 0.0); c.open_riddle("dinner")
		9: c.close_riddle(); put.call(-9.0, -3.35, -0.6, 0.0); c.pub.free.append("crypt"); c.pub.put = c.lore.relics.duplicate(); c.pub.stage = "ritual"; c._push()
		10: c.pub.fl = [true, true, false, true, true, true]; c.pub.sym = 5; c.pub.stage = "hold"; c.pub.hold = 0.4; c._push()
		11: put.call(-6.5, -3.35, -2.0, 0.75); c._all(&"_fx", ["puff", 0, 1])
		12: c.pub.toy = true; c.pub.stage = "free"; c._push(); put.call(-9.0, -3.35, -1.0, 0.0, 0.1); c._all(&"_mon", [Vector3(-9, -3.4, -2.6), PI, "peace", "wave", 1.0, 0.0, 0.0, 1])
		13: c.omens.show("free", Vector3(-9, -3.4, -2.6), 0.0, 0)
		16: put.call(-9.0, -3.35, -4.5 + 2.2, 2.6); c.pub.free.append("crypt"); c.pub.stage = "ritual"; c._push()
		17: c.wish(1, "hide", 0); var hh: Dictionary = m.hides[0]; me.place(hh.p + Vector3(0, 0.1, 0) + Basis(Vector3.UP, hh.yaw) * Vector3(0, 0, 1.2), 0.0)
		18: c.wish(1, "hide", 0)
		19: put.call(-8.6, 0.05, -2.2, 0.35); c._all(&"_mon", [Vector3(-10.1, 0, -6.0), 2.75, "hunt", "hunt", 1.0, 0.7, 0.0, 1])
		20: put.call(-6.6, -3.35, -1.6, 0.7, 0.05); c.pub.free.append("crypt"); c.pub.put = c.lore.relics.duplicate(); c.pub.fl = [true, true, true, true, true, true]; c.pub.stage = "hold"; c.pub.hold = 0.6; c._push(); c._all(&"_mon", [Vector3(-13.0, -3.4, -6.2), -1.2, "watch", "stand", 1.0, 0.0, 0.0, 1])
		14: put.call(0.0, 0.05, 5.0, PI)
		15:
			for q: int in c.S.life: c._out(q, Life.OUT if q >= 0 else Life.DEAD)
			c._check()
func _slash(p: PlayHall, d: float) -> void:   # «Маньяк»: матч сам собой. --door=camp --sopt=кто,добить,минут --killer --speed=4
	var c := p.slash; if not c.here() or p.busy: return
	if c.phase != _st.get("ph", ""): _st.ph = c.phase; print("SL ", arg("name"), " ", snappedf(t, 0.1), " ", c.phase, " маньяк ", c.killer(), " ", c.pub.get("result", {})); _sw = 0.0
	_sw += d
	if has("book") and c.phase == "wait":   # галерея и настройка матча
		if _sw > 1.0 and not _st.has("bk"):
			_st.bk = 1; _live = true; c.set_opt("pick", 3); await get_tree().create_timer(0.5).timeout; shot("bk_0"); await get_tree().create_timer(0.6).timeout; await _tap(KEY_TAB); _ok("галерея", c.ui.book)
			for i in 5: c.ui._pg = i; c.ui.refresh(); await get_tree().create_timer(1.2).timeout; shot("bk_%d" % (i + 1)); await get_tree().create_timer(0.3).timeout
			_bye()
		return
	if has("host") and not has("trig") and c.phase == "wait" and c.ready_all() and _sw > 1.0 and _sm < int(arg("matches", "1")): _sm += 1; t = float(arg("sec", "60")) - float(arg("len", "960")); var o := arg("sopt", "0,6,12").split(","); c.opt = {"pick": int(o[0]), "fill": int(o[1]), "time": int(o[2]), "kind": int(arg("kind", "0"))}; c.force = int(has("killer")); c.start(); Engine.time_scale = float(arg("speed", "1")); Engine.physics_ticks_per_second = int(60 * maxf(1.0, Engine.time_scale / 2.0)); Engine.max_physics_steps_per_frame = 16
	if has("host") and c.phase == "over" and _sw > 6.0:
		if _sm < int(arg("matches", "1")): c.opening()
		else: _bye(); return
	if has("kdbg") and c.phase == "play": _dbgk(c, d)
	if not has("host") and c.phase == "intro" and Engine.time_scale == 1.0 and arg("speed") != "": t = float(arg("sec", "60")) - float(arg("len", "960")); Engine.time_scale = float(arg("speed"))
	if not "st" in c.pub: return
	if has("skeys") and c.phase == "play" and not _live: _skeys(p, c)
	if has("map") and c.phase == "play": c.ui.map = fposmod(t, 60.0) < 8.0
	if arg("eye") != "" and c.phase == "play":   # камера со стороны: --eye=номер (0 маньяк)
		var id_ := c.killer() if arg("eye") == "0" else int(arg("eye")); var o: Player = c.folk.get(id_)
		if o and is_instance_valid(o):
			if _ec == null: _ec = Camera3D.new(); _ec.fov = 60; p.add_child(_ec)
			_ec.current = true; var w := o.position + Basis(Vector3.UP, o.body.rotation.y + float(arg("side", "2.6"))) * Vector3(0, 1.7, -3.6); _ec.position = _ec.position.lerp(w, 1.0 - exp(-6.0 * d)); if _ec.position.distance_to(o.position) > 0.5: _ec.look_at(o.position + Vector3(0, 0.95, 0))
	for id: int in c.pub.st: if c.pub.st[id][0] != _st.get(id, -1): _st[id] = c.pub.st[id][0]; if has("host") and c.phase == "play": print("SL   %d:%02d %s %s" % [int(c.left) / 60, int(c.left) % 60, c.who(id)[0], Life.NAMES[_st[id]]])
	for k: String in ["got", "eng", "gate", "oars", "car", "boat"]: if str(c.pub[k]) != _st.get(k, ""): _st[k] = str(c.pub[k]); if has("host"): print("SL   %d:%02d " % [int(c.left) / 60, int(c.left) % 60], k, " ", _st[k])
	if has("host") and c.phase == "over" and _sw < d * 1.5: print("SL застреваний ", c.brain.stucks, " ", c.pub.kind, " способности ", c.S.pw.used, " счёт ", c.pub.result.score[c.killer()])
var _dbg := 0.0
func _dbgk(c: Slasher, d: float) -> void:   # --kdbg: где маньяк и куда идёт
	_dbg -= d; if _dbg > 0.0 or c.brain.nav == null: return
	_dbg = 4.0; var k := c.killer(); if not k in c.folk: return
	var o: Player = c.folk[k]; var b: Dictionary = c.brain.B.get(k, {}); print("SL K %.1f,%.1f v %.1f открыто %s цель %s путь %d/%d stun %.1f ждёт %.1f застр %d" % [o.position.x, o.position.z, o.velocity.length(), c.brain.nav.open(o.position), b.get("goal"), b.get("i", 0), b.get("path", []).size(), o.stun, b.get("wait", 0.0), c.brain.stucks])

func _ok(n: String, v: bool) -> void: print("SL КЛАВИШИ ", n, ": ", "да" if v else "НЕТ")
func _hold(sec: float) -> void:   # держать E
	var e := InputEventKey.new(); e.physical_keycode = KEY_E; e.keycode = KEY_E; e.pressed = true; Input.parse_input_event(e); await get_tree().create_timer(sec).timeout
	var u := InputEventKey.new(); u.physical_keycode = KEY_E; u.keycode = KEY_E; u.pressed = false; Input.parse_input_event(u); await get_tree().create_timer(0.35).timeout
func _by(p: PlayHall, v: Vector3, off := Vector3(0, 0.1, 0.6)) -> void: p.me().place(v + off, 0.0); await get_tree().create_timer(0.35).timeout
func _rmb(v: bool) -> void: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_RIGHT; e.pressed = v; e.position = get_viewport().get_visible_rect().size / 2; Input.parse_input_event(e); await get_tree().create_timer(0.12).timeout
func _skill(p: PlayHall, c: Slasher, v0: int, at: Vector3) -> void:   # обе способности настоящими клавишами
	var m := p.me(); var w := c.pw; var v: int = c.runners()[1]; var h: Player = c.folk[v]; w.cq = 0.0; w.cw = 0.0; c.S.pw.q = 0.0; c.S.pw.w = 0.0; m.place(at + Vector3(0, 0.1, 0), 0.0); m.pitch = 0.0; await get_tree().create_timer(1.2).timeout; var kd: String = c.pub.kind
	match kd:
		"hunter":
			c.S.pw.trail = {v: [[at + Vector3(2, 0, -5), c.S.tm - 3.0], [at + Vector3(3, 0, -7), c.S.tm - 1.0]]}
			await _tap(KEY_Q); await get_tree().create_timer(1.0).timeout; _ok("капкан стоит", c.pub.traps.size() == 1); await get_tree().create_timer(1.3).timeout; shot("p_trap"); var q: Vector3 = c.pub.traps.values()[0][0] if c.pub.traps else at; m.place(at + Vector3(1.5, 0.1, 2.0), 0.4); h.place(q + Vector3(0, 0.1, 0), 0.0); await get_tree().create_timer(0.8).timeout; _ok("попался", v in c.pub.snared); shot("p_snap"); await _rmb(true); await _rmb(false); await get_tree().create_timer(0.9).timeout; _ok("следы видно", w.trail.size() >= 2); shot("p_smell"); await get_tree().create_timer(8.5).timeout; _ok("выбрался", not v in c.pub.snared and c.pub.traps.is_empty())
		"wraith":
			await _tap(KEY_Q); await get_tree().create_timer(1.0).timeout; _ok("исчез", c.pub.veil); shot("p_veil"); h.place(at + Vector3(0, 0.1, -1.3), 0.0); await _tap(-1); await get_tree().create_timer(0.8).timeout; _ok("невидимый не бьёт", c.st(v) == Life.OK); await get_tree().create_timer(6.0).timeout; _ok("проявился", not c.pub.veil); h.place(Vector3(20, 1, 40), 0.0); await _rmb(true); await _rmb(false); await get_tree().create_timer(1.0).timeout; _ok("силуэт", is_instance_valid(w._ghost)); shot("p_ghost"); await get_tree().create_timer(8.0).timeout; _ok("силуэт растаял", not is_instance_valid(w._ghost))
		"brute":
			h.place(at + Vector3(0, 0.1, -1.6), 0.0); await _tap(KEY_Q); await get_tree().create_timer(0.7).timeout; shot("p_wind"); await get_tree().create_timer(0.6).timeout; _ok("удар ранил", c.st(v) == Life.HURT); shot("p_slam"); await get_tree().create_timer(1.5).timeout; h.place(Vector3(20, 1, 40), 0.0); await _rmb(true); await _rmb(false); await get_tree().create_timer(1.3).timeout; _ok("завал", c.pub.wall.size() == 2); shot("p_wall"); var z := m.position; m.yaw = 0.0; Input.action_press("fwd"); await get_tree().create_timer(1.6).timeout; Input.action_release("fwd"); _ok("сквозь завал не пройти %.1f" % m.position.distance_to(z), m.position.distance_to(z) < 1.8); await get_tree().create_timer(11.0).timeout; _ok("завал рассыпался", c.pub.wall.is_empty())
		"ranger":
			h.place(at + Vector3(0, 0.1, -9), 0.0); await get_tree().create_timer(0.4).timeout; var aim := func() -> void: var g := h.position + Vector3(0, 0.6, 0) - m.cam.global_position; m.yaw = atan2(-g.x, -g.z); m.pitch = atan2(g.y, Vector2(g.x, g.z).length())
			aim.call(); await get_tree().create_timer(0.2).timeout; aim.call(); await _tap(KEY_Q); await get_tree().create_timer(0.6).timeout; _ok("метка", c.pub.mark == v); aim.call(); await _rmb(true); await get_tree().create_timer(1.8).timeout; aim.call(); await get_tree().create_timer(0.1).timeout; shot("p_aim"); await _tap(-1); await get_tree().create_timer(0.5).timeout; await _rmb(false); _ok("болт попал", c.st(v) == Life.HURT and c.pub.bolts == 2); shot("p_shot"); await get_tree().create_timer(1.2).timeout; shot("p_load")
func _skeys(p: PlayHall, c: Slasher) -> void:   # человек с клавиатурой: все действия по очереди
	_live = true; var m := p.me(); m.bot = false; var L := c.camp(); var k := c.killer(); var me := Net.me()
	for id: int in c.folk: if id < 0: c.folk[id].sim = false; c.folk[id].place(Vector3(-20 + id, 1, 44), 0.0)
	c.brain.B.clear(); c.brain.set_process(false)
	if c.bad():
		var v: int = c.runners()[0]; var at := Vector3(-3, L.high(-3, 6), 6)
		for n in 2:
			c.folk[v].place(at + Vector3(0, 0.1, -1.3), 0.0); m.place(at + Vector3(0, 0.1, 0), 0.0); await get_tree().create_timer(2.4).timeout; await _tap(-1); await get_tree().create_timer(0.7).timeout
			_ok("удар %d" % (n + 1), c.st(v) == [Life.HURT, Life.DOWN][n])
		await get_tree().create_timer(1.8).timeout; await _hold(1.6); _ok("поднял", c.st(v) == Life.CARRY); shot("k_carry")
		var cg: Dictionary = L.cages[0]; await _by(p, cg.p + Basis(Vector3.UP, cg.yaw) * Vector3(0, 0, 1.9), Vector3(0, 0.1, 0)); await _hold(1.5); _ok("запер", c.st(v) == Life.CAGE)
		if c.pub.kind != "butcher": await _skill(p, c, v, at); t = 1e6; return
		m.place(at, 0.0); await get_tree().create_timer(0.3).timeout; var z := m.position; await _tap(KEY_Q); await get_tree().create_timer(1.4).timeout; _ok("рывок %.1f м" % m.position.distance_to(z), m.position.distance_to(z) > 5.0)
		t = 1e6; return
	var q := {}; for i: int in c.pub.items: q[c.pub.items[i][0]] = c.pub.items[i][1]
	for part: String in ["keys", "wheel", "battery", "canister"]:
		for z in int(c.pub.need[part]):
			for i: int in c.pub.items: if c.pub.items[i][0] == part: await _by(p, c.pub.items[i][1], Vector3(0, 0.05, 0.3)); break
			await _tap(KEY_E); await get_tree().create_timer(0.7).timeout; _ok("взял " + part, c.pub.inv.get(me, ["", ""])[0] == part)
			await _by(p, L.car.position, Vector3(2.4, 0.3, 0)); await _hold(7.0); _ok("поставил " + part, c.pub.got[part] == z + 1)
	for i in L.hides.size():
		if i % 5: continue
		await _by(p, L.hides[i].p + Basis(Vector3.UP, L.hides[i].yaw) * Vector3(0, 0, 0.9), Vector3(0, 0.1, 0)); await _tap(KEY_E); await get_tree().create_timer(0.9).timeout; _ok("спрятался %d %s" % [i, L.hides[i].kind], me in c.pub.hid); shot("k_hide%d" % i); await _tap(KEY_E); await get_tree().create_timer(0.7).timeout; _ok("вылез", not me in c.pub.hid)
	await _by(p, L.pals[0].p); await _tap(KEY_E); await get_tree().create_timer(0.6).timeout; _ok("заслон упал", c.pub.pals.get(0, 0) == 1); var pz := m.position; await _tap(KEY_E); await get_tree().create_timer(1.0).timeout; _ok("перепрыгнул %.1f" % m.position.distance_to(pz), m.position.distance_to(pz) > 0.8)
	await _by(p, L.vaults[0].p + Basis(Vector3.UP, L.vaults[0].yaw) * Vector3(0, 0, 0.8), Vector3(0, 0.1, 0)); pz = m.position; await _tap(KEY_E); await get_tree().create_timer(1.2).timeout; _ok("в окно %.1f" % m.position.distance_to(pz), m.position.distance_to(pz) > 0.9)
	await _by(p, L.leaves[0].p, Vector3(0, 0.1, 0.9)); var was: int = c.pub.doors.get(0, 0); await _tap(KEY_E); await get_tree().create_timer(0.5).timeout; _ok("дверь", c.pub.doors.get(0, 0) != was)
	await _by(p, L.car.position, Vector3(2.4, 0.3, 0)); shot("k_car"); await _hold(33.0); _ok("мотор", c.pub.eng >= 1.0); await _by(p, L.lever.global_position, Vector3(0, 0.1, 0.8)); await _hold(10.0); _ok("ворота", c.pub.gate >= 1.0); shot("k_gate")
	await _by(p, L.car.position, Vector3(2.4, 0.3, 0)); await _hold(2.5); _ok("сел", me in c.pub.car); shot("k_ride"); await get_tree().create_timer(20.0 if c.phase == "play" else 0.1).timeout; shot("k_over"); _ok("уехал", c.st(me) == Life.OUT); t = 1e6

var _db := {}
func _duel(p: PlayHall, d: float) -> void:   # «Дуэль»: --door=arena --dopt=режим,счёт,добить --play (за меня бьётся бот) --eye
	var c := p.duel; if not c.here() or p.busy or has("bout"): return
	if c.phase != _st.get("ph", "") or c.pub.get("bout", 0) != _st.get("bt", 0): _st.ph = c.phase; _st.bt = c.pub.get("bout", 0); _sw = 0.0; print("DU ", arg("name"), " ", snappedf(t, 0.1), " ", c.phase, " бой ", _st.bt, " ", c.pub.get("fit", []).map(func(i: int) -> String: return "%s/%s" % [c.who(i)[0], c.pub.kit.get(i, ["?"])[0]]), " счёт ", c.pub.get("score", {}).values(), c.pub.get("ts", []), " ", c.pub.get("res", {}), " tm ", snappedf(c.tm, 0.1)); if c.phase == "over": print("DU итог ", c.pub.final, "\nDU удары ", c.log_)
	_sw += d
	if has("dbg") and c.phase == "end" and int(_sw * 10) % 5 == 0: for i: int in c.pub.fit: var r := c.rig(i); var b := c.body(i).body; print("DU тело ", c.who(i)[0], " ", r.move, " ", snappedf(r.t, 0.01), " ", b.mood, " ", b.force, " air ", b.in_air, " on ", r.on, " мертв ", c.dead(i), " stop ", r.stop, " x ", snappedf(b.model.rotation.x if "model" in b else 0.0, 0.01))
	if arg("kit") != "" and c.phase == "wait" and not _st.has("kit"): _st.kit = 1; var k := arg("kit").split(","); c.choose([k[0], int(k[1]), k[2]])
	if has("host") and not has("trig") and c.phase == "wait" and c.ready_all() and _sw > float(arg("warm", "1")) and _sm < int(arg("matches", "1")): _sm += 1; t = float(arg("sec", "60")) - float(arg("len", "960")); var o := arg("dopt", "0,3,4").split(","); c.opt = {"map": int(o[3]) if o.size() > 3 else 0, "mode": int(o[0]), "goal": int(o[1]), "fill": int(o[2])}; c.start(); Engine.time_scale = float(arg("speed", "1")); Engine.physics_ticks_per_second = int(60 * maxf(1.0, Engine.time_scale / 2.0)); Engine.max_physics_steps_per_frame = 16
	if not has("host") and c.phase == "pick" and Engine.time_scale == 1.0 and arg("speed") != "": t = float(arg("sec", "60")) - float(arg("len", "960")); Engine.time_scale = float(arg("speed"))
	if has("host") and c.phase == "over" and _sw > 4.0:
		if _sm < int(arg("matches", "1")): c.opening()
		else: _bye(); return
	if has("trig") and c.phase == "wait" and _sw > 3.0: p.me().bot = false; c.ui.panel = false; var ev := InputEventAction.new(); ev.action = "hit"; ev.pressed = fmod(_sw, 4.0) < 2.0; if ev.pressed != _st.get("tg", false): _st.tg = ev.pressed; Input.parse_input_event(ev)
	if has("play") and c.phase == "fight" and c.live(Net.me()): _spar(p, c, d)
	else: p.me().wish = Vector2.ZERO
	if has("eye") and c.phase in ["pick", "fight", "end"]:
		var l: Array = c.pub.fit.filter(func(i: int) -> bool: return c.body(i) != null).slice(0, 2); if l.size() < 2: return
		if _ec == null: _ec = Camera3D.new(); _ec.fov = float(arg("fov", "50")); p.add_child(_ec)
		var a := c.body(l[0]).position; var b := c.body(l[1]).position; var m := (a + b) / 2; var g := (b - a); g.y = 0; var n := g.normalized().cross(Vector3.UP); if n.dot(_ec.position - m) < 0: n = -n
		_ec.current = true; _ec.position = _ec.position.lerp(m + n * maxf(2.7, g.length() * 0.85) + Vector3(0, 1.25, 0), 1.0 - exp(-4.0 * d)); _ec.look_at(m + Vector3(0, 0.5, 0))
func _spar(p: PlayHall, c: Duel, d: float) -> void:   # проверка своей стороны: те же вызовы, что от мыши и клавиш
	var m := p.me(); var r := c.rig(m.id); if c.tgt == 0: c.tgt = c._pick_t(0)
	var o := c.body(c.tgt); if o == null or r == null: m.wish = Vector2.ZERO; return
	var g := o.position - m.position; g.y = 0; var l := g.length(); m.yaw = lerp_angle(m.yaw, atan2(-g.x, -g.z), 1.0 - exp(-9.0 * d)); m.wish = Vector2(0.5 * sin(t), -1.0 if l > Moves.reach(r.w) else 0.0)
	if fmod(t, 3.0) < d: print("СИЛЫ ", arg("name"), " ", c.vit.get(m.id, []), " патроны ", c.ammo, "/", c.mag(), " ", r.w, " приём ", r.move, " у хозяина ", c.S.get("f", {}).values().map(func(f: Dictionary) -> Array: return [int(f.st), f.ammo, f.m]))
	m.pitch = atan2(-0.16, maxf(0.6, l)); _db.w = _db.get("w", 0.0) - d; if _db.w > 0.0: return
	_db.w = randf_range(0.3, 0.9); var q := randf(); c._up[m.id] = c.has_gun(m.id) or q > 0.75; if c._up[m.id] != _db.get("g", false): _db.g = c._up[m.id]; c._hold.rpc_id(1, _db.g)
	if c.has_gun(m.id) and l > 1.6: r.aim = true; m.pitch = atan2(-0.16, l); m.cam.look_at(o.position + Vector3(0, 0.55, 0)); (c._fire() if r.w != "bow" or r.draw > 0.9 or c.ammo <= 0 else null); _db.w = 0.0 if r.w in ["rifle", "bow"] else 0.4; return
	if l < Moves.reach(r.w) + 0.3: c._want("h" if q < 0.15 else "trick" if q < 0.25 else "kick" if q < 0.35 else "l"); if q < 0.15: get_tree().create_timer(0.5).timeout.connect(func() -> void: c._heavy = false; r.charge = false; c._let.rpc_id(1))
	elif q < 0.2: c._want("roll", Vector3(1, 0, -1).normalized())

var _hp := -1
var _hpt := 6.0
func _hop(p: PlayHall, d: float) -> void:   # по кругу между местами: --hop=arena,hall,quest,hall --stay=8, печатает память
	if has("bout") and p.duel.here() and not p.busy: _bout(p, d); return
	_hpt -= d; if _hpt > 0.0 or p.busy or not Net.all_here(): return
	var L := arg("hop").split(","); _hpt = float(arg("stay", "8")); _hp += 1
	print("ХОП %d из %s: память %d МБ, видео %d МБ, узлов %d, сирот %d, объектов %d, ресурсов %d" % [_hp, p.place.id if p.place else "hall", OS.get_static_memory_usage() >> 20, int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)) >> 20, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)])
	if has("who") and p.place == null: _who(p)
	p.move_all(L[_hp % L.size()])
var _seen := {}
func _who(p: PlayHall) -> void:   # --who: кто держит память в холле, что нового с прошлого раза
	var cnt := {}; var st: Array = [get_tree().root]
	while st:
		var n: Node = st.pop_back(); st.append_array(n.get_children()); var a := n; while a.get_parent() and a.get_parent() != p and a.get_parent() != get_tree().root and a.get_parent() != p.hud: a = a.get_parent()
		var k := "%s/%s" % [a.name, n.get_class()]; cnt[k] = cnt.get(k, 0) + 1
	var l := []; for k: String in cnt: if cnt[k] != _seen.get(k, 0): l.append([cnt[k] - _seen.get(k, 0), k])
	l.sort_custom(func(x: Array, y: Array) -> bool: return absi(x[0]) > absi(y[0])); _seen = cnt; print("КТО ", l.slice(0, 14))
	var now := {}
	for dir: String in ["res://art", "res://art/tex", "res://shaders", "res://art/wild", "res://art/tact", "res://art/mess"]:
		for f: String in ResourceLoader.list_directory(dir):
			var q := dir + "/" + f
			if ResourceLoader.has_cached(q): now[q] = 1
	var add := []
	for q: String in now: if not q in _tx0: add.append(q.trim_prefix("res://art/"))
	if _tx0.is_empty(): print("В КЭШЕ сразу ", now.size()); _tx0 = now
	else: print("ОСТАЛОСЬ ", add.size(), ": ", " ".join(add))
	var ks := []
	for k: Variant in Kit._m: if not k in _km: ks.append("%s:%d" % [k, (Kit._m[k] as RefCounted).get_reference_count()])
	print("КРАСКИ ", Kit._m.size(), " новые ", ks); if _km.is_empty(): _km = Kit._m.keys()
	print("ВИДЕО текстуры %d буферы %d" % [int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)) >> 20, int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED)) >> 20])
var _tx0 := {}
var _km := []
var _bt := 0.0
func _bout(p: PlayHall, d: float) -> void:   # бой целиком и настоящий щелчок по кнопке «В холл»
	var c := p.duel; _bt += d
	if c.phase == "wait" and c.ready_all() and _bt > 2.0: _bt = 0.0; c.opt = {"mode": randi() % 2, "goal": 1, "fill": 4}; c.start(); Engine.time_scale = float(arg("speed", "3"))
	if c.phase == "fight" and c.live(Net.me()): _spar(p, c, d)
	if c.phase != "over": _st.ov = 0.0; return
	_st.ov = _st.get("ov", 0.0) + d; if _st.ov < 5.0: return
	Engine.time_scale = 1.0; _st.ov = -99.0; _bt = 0.0; _hpt = float(arg("stay", "8")); print("ХОП бой кончился, жму кнопку")
	for b: Button in c.ui.find_children("*", "Button", true, false): if b.text == "В холл" and b.is_visible_in_tree(): for q in 2: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = q == 0; e.position = b.get_global_transform_with_canvas() * (b.size / 2.0); e.global_position = e.position; get_viewport().push_input(e, true)
var _wp := 0
var _bback := 0.0
var _home := false
var _wt := 0.0
func _walk(p: PlayHall, d: float) -> void:   # --walk: ногами по дому, у вещей нажать «Действие», в конце --below=дверь
	var m := p.me(); if p.place or p.busy or not p.vote.is_empty(): m.wish = Vector2.ZERO; return
	var c := Hall.CELLAR; var W: Array = [[Vector3(3.6, 0, 4.0), true], [Vector3(-3.0, 0, 11.0), true], [Vector3(-5.5, 0, -1.0), false], [Vector3(-6.5, 0, -17.0), false], [Vector3(-6.5, -5, -27.5), false], [c + Vector3(0, 0, 3.0), false], [c + Vector3(3.6, 0, -8.6), true], [c + Vector3(-1.0, 0, -4.0), false]]
	if has("up"): W.append_array([[c + Vector3(0, 0, 3.0), false], [Vector3(-6.5, 0, -18.0), false], [Vector3(0, 0, 0), false]])
	var door := arg("below"); if door != "": for q: Dictionary in p.doors(): if q.id == door: W.append([Vector3(q.pos[0], q.pos[1], q.pos[2]) + Basis(Vector3.UP, q.yaw) * Vector3(0, 0, 1.6), true])
	if _wp >= W.size(): m.wish = Vector2.ZERO; return
	var g: Vector3 = W[_wp][0] - m.position; _wt += d; m.yaw = lerp_angle(m.yaw, atan2(-g.x, -g.z), 1.0 - exp(-6.0 * d)); m.wish = Vector2(0, -1)
	if Vector2(g.x, g.z).length() < 0.5 or _wt > 14.0:
		print("ШАГ %d за %.1f с, стою %s, цель %s%s" % [_wp, _wt, m.position.snapped(Vector3.ONE * 0.1), W[_wp][0], "  НЕ ДОШЁЛ" if _wt > 14.0 else ""]); _wp += 1; _wt = 0.0
		if W[_wp - 1][1]: var e := InputEventAction.new(); m.wish = Vector2.ZERO; await get_tree().create_timer(0.3).timeout; print("  подсказка: ", p._hint.text); p.lobby.use(); if door != "" and _wp == W.size(): p.ask(door)
func _tact(p: PlayHall, d: float) -> void:   # «Тактика»: --door=tact --topt=карта,побед,добить,боты [--tplay за меня играет бот] [--teye]
	var c := p.tact; if not c.here() or p.busy: return
	_sw += d
	if c.phase + str(c.pub.get("round", 0)) != _st.get("ph", ""): if c.phase == "live" and c.pub.get("where", {}).has(Net.me()): print("МЕСТО ", arg("name"), " раунд ", c.pub.round, " от своей точки ", snappedf(p.me().position.distance_to(c.pub.where[Net.me()][0]), 0.1), " лавка ", c.can_buy(Net.me()))
	if c.phase + str(c.pub.get("round", 0)) != _st.get("ph", ""): _st.ph = c.phase + str(c.pub.get("round", 0)); _sw = 0.0; print("ТА ", arg("name"), " ", snappedf(t, 0.1), " ", c.phase, " раунд ", c.pub.get("round", 0), " ", c.pub.get("map"), " живых ", c.pub.get("alive", []).size(), " ", c.pub.get("score", ""), " деньги ", c.pub.get("cash", {}).values(), " ", c.pub.get("hands", {}).values())
	if c.phase == "wait" and c.side(Net.me()) < 0 and _sw > 0.6: _sw = 0.0; c._team.rpc_id(1, int(arg("side", str(Net.me() % 2))) if c.fits(Net.me(), int(arg("side", str(Net.me() % 2)))) else 0 if c.fits(Net.me(), 0) else 1)
	if has("tshop") and c.phase == "buy" and _sw > 1.0 and not c.ui.store and not _st.has("sh"): _st.sh = 1; c.ui.shop()
	if has("range") and c.phase == "wait" and _sw > 3.0 and not _st.has("tir"): _st.tir = 1; c.ui.shop()
	if has("range") and _sw > 9.0 and _st.has("tir") and _st.tir == 1: _st.tir = 2
	if has("range") and _sw > 11.0 and int(_sw * 3.0) != _st.get("f", 0): _st.f = int(_sw * 3.0); p.me().yaw = [0.02, 0.4, -0.3, 1.4, 3.1][int(_sw / 4.0) % 5]; p.me().pitch = -0.06; if int(_sw / 4.0) % 5 < 3: c.me_.press(); c.me_.release()
	if has("host") and c.phase == "wait" and c.ready_all() and _sw > float(arg("warm", "2")) and not _st.has("go"):
		_st.go = 1; var o := arg("topt", "0,5,6,1").split(","); c.opt = {"map": int(o[0]), "goal": int(o[1]), "fill": int(o[2]), "skill": int(o[3])}; c.pub.opt = c.opt; c.start(); Engine.time_scale = float(arg("speed", "1"))
	if has("tdbg") and c.phase == "live" and fmod(_sw, 10.0) < d: var hb := int(c.bomb().get("by", 0)); print("ТБ %d %s сбор %.0f/%.0f точка %s | " % [int(_sw), c.bomb().st, c.brain.plan.get("t", 0), c.brain.plan.get("go", 0), c.brain.plan.get("site", "")], " ".join(c.pub.alive.map(func(i: int) -> String: var b: Dictionary = c.brain.B.get(i, {}); return "%s%d%s %s→%s ж%.1f п%d %s" % ["*" if i == hb else "", i, "гд"[c.side(i)], c.map().region(c.body(i).position), b.get("to", Vector3.ZERO).snapped(Vector3.ONE), b.get("jams", 0), b.path.size() if b else 0, c.S.f[i].cur])))
	if has("host") and c.phase == "over" and _sw > 4.0: _bye(); return
	if not has("host") and has("tgun"):   # гость: покупает, идёт к врагу и стреляет, раз в 5 с сверка
		var me := p.me(); if c.phase == "buy" and _sw > 1.0 and not _st.has("b" + str(c.pub.round)): _st["b" + str(c.pub.round)] = 1; c._buy.rpc_id(1, "guard" if c.pub.cash.get(Net.me(), 0) >= 3000 else "spit")
		if c.phase == "live" and c.alive(Net.me()):
			var best: Player = null; for o: int in c.pub.alive: if c.foes(Net.me(), o) and c.body(o): var q := c.body(o); var h := p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(me.position + Vector3(0, .84, 0), q.position + Vector3(0, .6, 0), 1)); if h.is_empty() and (best == null or q.position.distance_to(me.position) < best.position.distance_to(me.position)): best = q
			if best: var v := best.position + Vector3(0, .6, 0) - me.position - Vector3(0, .84, 0); me.yaw = atan2(-v.x, -v.z); me.pitch = atan2(v.y, Vector2(v.x, v.z).length()); if fmod(_sw, 0.4) < d: c.me_.press(); c.me_.release()
			elif c.me_.act == "" and c.me_.gun() and c.me_.gun().mag < 5: c.me_.reload()
		if fmod(_sw, 5.0) < d: print("ГОСТЬ ", c.phase, " ", c.pub.score, " жив ", c.alive(Net.me()), " тел ", c.pub.alive.filter(func(i: int) -> bool: return c.body(i) != null).size(), "/", c.pub.alive.size(), " ствол ", c.me_.cur(), " ", c.me_.gun(), " хп ", c.hp.get(Net.me()))
	if has("tplay") and has("host"):   # за хозяина думает тот же бот
		var id := Net.me(); if c.phase in ["buy", "live"] and not id in c.brain.B and c.brain.B.size() > 0: c.brain.B[id] = c.brain._new(); c.brain.plan = {}
	if has("teye") and c.phase in ["buy", "live", "end"]:
		var l: Array = c.pub.alive.filter(func(i: int) -> bool: return c.body(i) != null); if l.is_empty(): return
		if _ec == null: _ec = Camera3D.new(); _ec.fov = 70; p.add_child(_ec)
		if not _st.get("who", 0) in l or fmod(t, 7.0) < d: _st.who = l.pick_random()
		var o := c.body(_st.who); var at := o.position + Vector3(0, 0.75, 0); var w := at + Basis(Vector3.UP, o.yaw) * Vector3(0.55, 0.45, 1.7); var h := p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at, w, 1)); if h: w = (h.position as Vector3).lerp(at, 0.1)
		_ec.current = true; _ec.position = _ec.position.lerp(w, 1.0 - exp(-10.0 * d)); _ec.look_at(at + Basis(Vector3.UP, o.yaw) * Vector3(0, -0.1, -2.0))

var _mt: Node
func _mess(p: PlayHall, _d: float) -> void:   # «Куча мала»: --door=mess --mtry=physics|tour
	if p.mess.here() and not p.busy and has("wsee"): _msee(p)
	if _mt or not p.mess.here() or p.busy or arg("mtry") == "" or not multiplayer.is_server(): return
	if not p.mess.ready_all(): return
	_mt = load("res://tests/mess_try.gd").new(); add_child(_mt); _mt.g = p.mess; _mt.go(arg("mtry"))

func _wild(p: PlayHall, _d: float) -> void:   # «Дикая потасовка»: --door=wild --wtry=moves|games|look
	if p.wild.here() and not p.busy and has("wsee"): _wsee(p.wild)
	if _mt or not p.wild.here() or p.busy or arg("wtry") == "" or not multiplayer.is_server(): return
	if not p.wild.ready_all(): return
	_mt = load("res://tests/wild_try.gd").new(); add_child(_mt); _mt.g = p.wild; _mt.go(arg("wtry"), arg("wopt"))

func _winter(p: PlayHall) -> void:   # «Новогодний переполох»: --door=winter --xtry=games|fun|look
	if p.winter.here() and not p.busy and has("wsee"): _wsee(p.winter)
	if _mt or not p.winter.here() or p.busy or arg("xtry") == "" or not multiplayer.is_server() or not p.winter.ready_all(): return
	_mt = load("res://tests/winter_try.gd").new(); add_child(_mt); _mt.g = p.winter; _mt.go(arg("xtry"), arg("xopt"))

var _wb: WildBrain
var _wtk := 0
func _wsee(g: Wild) -> void:   # обе стороны печатают, что видят: сверка сети
	var b: WildBody = g.bodies.get(Net.me()); if b == null: return
	if not multiplayer.is_server():
		b.p.bot = true; if not is_instance_valid(_wb): _wb = WildBrain.new(); _wb.g = g; _wb.b = b; add_child(_wb)
	if int(g.clock) / 4 == _wtk: return
	_wtk = int(g.clock) / 4; var l := []; for id: int in g.folk: if g.body(id): var o := g.body(id).position; l.append("%d:%.1f,%.1f,%.1f" % [signi(id) if id > 1 else id, o.x, o.y, o.z])
	var t := []; for i: int in g.items: var o: Vector3 = g.items[i].global_position; t.append("%s:%.1f,%.1f,%.1f" % [g.items[i].k, o.x, o.y, o.z])
	print("СЕТЬ ", _wtk * 4, " ", g.phase, " ", g.mode(), " ", g.pub.get("map"), " ts", g.pub.get("ts"), " живы", g.pub.get("alive", []).size(), " | ", " ".join(l), " | ", " ".join(t), " | руки ", g.holds.values().filter(func(h: Dictionary) -> bool: return not h.is_empty()).size())

func _msee(h: PlayHall) -> void:   # «Куча мала» с двух сторон
	var g := h.mess; var k := int(Time.get_unix_time_from_system()) / 4
	if k == _wtk: return
	_wtk = k; var l := []; for id: int in h.players: var o: Vector3 = h.players[id].position; l.append("%d:%.1f,%.1f,%.1f" % [1 if id == 1 else 2, o.x, o.y, o.z])
	var t := []; for i: int in g.kin: if is_instance_valid(g.kin[i]): var o: Vector3 = g.kin[i].global_position; t.append("%d:%.1f,%.1f,%.1f" % [i, o.x, o.y, o.z])
	print("СЕТЬ ", k, " ", g.phase, " | ", " ".join(l), " | ", t.size(), " ", " ".join(t.slice(0, 12)))

var _qs := 0
var _qt := 0.0
func _quit(p: PlayHall, d: float) -> void:   # --qtry: свободный курсор, голосование за выход, возврат в холл
	if p.busy or p.me() == null: return
	_qt += d
	if _qs == 0 and p.place and _qt > 6.0:
		_qs = 1; _qt = 0.0; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if multiplayer.is_server():
			p.menu.emit(); print("ВЫХОД меню ", p.get_parent()._pause.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)); p.menu.emit()
			if has("qnat"): p.me().bot = false; p.tact.phase = "over"; p.tact.left = 1.5; p.tact._push(1.5)
			else: p.quit_mode()
	elif _qs == 1 and _qt > 3.0:
		_qs = 2; print("ВЫХОД голосование ", p.vote, " панель ", p._panel.visible, " место ", p.place.id if p.place else "hall"); var e := InputEventKey.new(); e.physical_keycode = KEY_Y; e.pressed = true
		if not multiplayer.is_server(): Input.parse_input_event(e)
	elif _qs == 2 and p.place == null:
		_qs = 3; _qt = 0.0
	elif _qs == 3 and _qt > 1.0:
		_qs = 4; _q0 = p.me().position; p.me().wish = Vector2(0, -1); p.me().bot = true
	elif _qs == 4:
		p.me().wish = Vector2(0, -1)
		if _qt > 2.2: _qs = 5; print("ВЫХОД в холле: курсор ", Input.mouse_mode, ", встал ", _q0.snappedf(0.1), ", прошёл ", snappedf(_q0.distance_to(p.me().position), 0.1), ", камера ", p.me().cam.current, ", виден ", p.me().visible, ", высота глаз ", p.me().eye, " темп ", p.me().pace); if multiplayer.is_server(): p.ask("king" if arg("door") == "wild" else "wild")
	elif _qs == 5 and not multiplayer.is_server() and p.vote: _qs = 6; p.cast(true)
	elif _qs in [5, 6] and p.place: _qs = 7; _qt = 0.0; print("ВЫХОД снова в режиме ", p.place.id)
	elif _qs == 7 and _qt > 4.0: get_tree().quit()
var _q0 := Vector3.ZERO

func _quiz(p: PlayHall) -> void:   # «Шоу Хохотуна»: --door=quiz --xtry=show|net --xopt=ДЛИНА,УСКОРЕНИЕ[,снимки.jpg]
	if _mt or not p.quiz.here() or p.busy or arg("xtry") == "" or not p.quiz.on() or not Net.me() in p.quiz.bodies: return
	_mt = load("res://tests/quiz_try.gd").new(); add_child(_mt); _mt.g = p.quiz; _mt.go(arg("xtry"), arg("xopt"))
func _casino(p: PlayHall) -> void:   # «Безумное казино»: --door=casino --xtry=tables|town|look
	if p.casino.here() and not p.busy and has("wsee"): _wsee(p.casino)
	if _mt or not p.casino.here() or p.busy or arg("xtry") == "" or not (multiplayer.is_server() and p.casino.ready_all() or arg("xtry") == "net") or not Net.me() in p.casino.bodies: return
	_mt = load("res://tests/casino_try.gd").new(); add_child(_mt); _mt.g = p.casino; _mt.go(arg("xtry"), arg("xopt"))
