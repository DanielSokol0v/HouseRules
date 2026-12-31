extends Node
# проверки патча 0.9.3: --p93=имя [--out=файл.jpg]
var a: Node
var p: PlayHall
var im: Image
var n := 0
const W := 640
const H := 360
func snap(cols := 3, rows := 4) -> void:
	if im == null: im = Image.create(W * cols, H * rows, false, Image.FORMAT_RGB8)
	await RenderingServer.frame_post_draw; var q := get_viewport().get_texture().get_image(); q.convert(Image.FORMAT_RGB8); q.resize(W, H, Image.INTERPOLATE_BILINEAR); im.blit_rect(q, Rect2i(0, 0, W, H), Vector2i(n % cols * W, n / cols % rows * H)); n += 1
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func save() -> void: im.save_jpg(a.arg("out"), 0.85); print("СНИМОК ", a.arg("out"))
func run() -> void:
	while a.get_parent().play == null: await get_tree().process_frame
	p = a.get_parent().play; await wait(2.0); await call(a.arg("p93")); print("П93 КОНЕЦ"); a._bye()
func guns() -> void:
	p.move_all("tact"); await wait(4.0); var g := p.tact; g._team.rpc_id(1, 0); await wait(0.3); g.opt = {"map": int(a.arg("map", "0")), "goal": 5, "fill": 2, "skill": 0}; g.pub.opt = g.opt; g.start(); await wait(4.5); g.brain.stop()
	while g.phase == "buy": g.left = minf(g.left, 0.2); await wait(0.1)
	g.S.open = 999.0; g.left = 999.0; p.me().bot = true; var me := p.me()
	for k: String in a.arg("list", "nut,sledge,wasp,organ,thunder,guard,needle,grump,verdict,grinder,knife,frag").split(","):
		var f: Dictionary = g.S.f[1]; g.left = 999.0
		if k in Guns.NADES: f.nades = [k]
		elif k != "knife": f.inv[Guns.slot(k)] = {"k": k, "mag": Guns.ALL[k].mag, "res": Guns.ALL[k].res}
		g._give(1); g._take(f, k); await wait(1.6); me.pitch = 0.0
		if a.has("aim"): g.me_.alt(); await wait(0.7)
		if a.has("shot"): g.me_.fire(); await wait(0.03)
		await snap(); g.me_.zoom = 0
	save()
func dup() -> void:
	p.move_all("tact"); await wait(4.0); var g := p.tact; g._team.rpc_id(1, 0); await wait(0.3); g.opt = {"map": 0, "goal": 5, "fill": 2, "skill": 0}; g.pub.opt = g.opt; g.start(); await wait(5.0); g.brain.stop()
	var f: Dictionary = g.S.f[1]; f.inv[1] = {"k": "thunder", "mag": 30, "res": 90}; g._give(1); g._take(f, "thunder"); await wait(1.5)
	var c := get_viewport().get_camera_3d()
	for n in get_tree().root.find_children("*", "MeshInstance3D", true, false):
		if n.is_visible_in_tree() and n.mesh and "g_" in n.mesh.resource_path: var o: Vector3 = c.global_transform.affine_inverse() * n.global_position; print("КОПИЯ ", n.mesh.resource_path, " ", o.snapped(Vector3.ONE * 0.01), " тень ", n.cast_shadow, " слои ", n.layers, " ", n.get_path())
func shop() -> void:   # лавка: разделы, цифры, метки точек
	p.move_all("tact"); await wait(4.0); var g := p.tact; await snap(2, 3); g._team.rpc_id(1, 0); await wait(0.3); g.opt = {"map": 0, "goal": 5, "fill": 2, "skill": 0}; g.pub.opt = g.opt; g.start(); await wait(4.5); g.brain.stop(); g.pub.cash[1] = 9000; g._push(12.0)
	g.ui.shop(); await wait(0.4); await snap(2, 3); g.ui._cat = 2; g.ui.refresh(true); await wait(0.3); await snap(2, 3)
	for n in [KEY_1]: var e := InputEventKey.new(); e.physical_keycode = n; e.pressed = true; print("КЛАВИША ", g.ui.keys(e))
	await wait(0.4); print("П93 куплено ", g.my.inv.get(1, {})); await snap(2, 3); g.ui.shop(); await wait(0.5); await snap(2, 3)
	while g.phase == "buy": g.left = 0.1; await wait(0.1)
	g.me_.fire(); await wait(1.0); await snap(2, 3); save()
func holes() -> void:   # что пробивается: лучи по картам
	p.move_all("tact"); await wait(4.0)
	for m: String in TactPlace.MAPS:
		var t0 := Time.get_ticks_msec(); p.tact.map().build(m); var ms := Time.get_ticks_msec() - t0; await get_tree().physics_frame; await get_tree().physics_frame
		var sp := p.get_world_3d().direct_space_state; var r := RandomNumberGenerator.new(); r.seed = 5; var b: Array = p.tact.map().info.box; var st := {}; var us := 0; var leak := 0
		for i in 3000:
			var nv: Array = p.tact.map().info.nav.pick_random(); var from := Vector3(nv[0], nv[1] + 0.84, nv[2]); var a := r.randf() * TAU; var d := Vector3(cos(a), r.randf_range(-0.1, 0.1), sin(a)).normalized(); var t1 := Time.get_ticks_usec(); var q := Guns.ray(sp, "thunder", from, d); us += Time.get_ticks_usec() - t1
			var kk := "" ; for w: Array in q[1]: kk += w[2] + ("'" if w[3] else "")
			st[kk] = st.get(kk, 0) + 1; var box := sp.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + d * 90, 1)); if box and q[0][-1][1].distance_to(from) > from.distance_to(box.position) + 4.0 and kk.count("'") == 0: leak += 1
		var ks: Array = st.keys(); ks.sort_custom(func(x: String, y: String) -> bool: return st[x] > st[y]); print("П93 ", m, " сборка ", ms, " мс, луч ", us / 3000, " мкс, дальше коробок без пробития ", leak, " | ", ks.slice(0, 9).map(func(k: String) -> String: return k + ":" + str(st[k])))
func refund() -> void:   # купить и вернуть
	p.move_all("tact"); await wait(4.0); var g := p.tact; g._team.rpc_id(1, 1); await wait(0.3); g.opt = {"map": 0, "goal": 5, "fill": 2, "skill": 0}; g.pub.opt = g.opt; g.start(); await wait(1.5); g.brain.stop(); g.pub.cash[1] = 9000; g._push(14.0); var S := func() -> String: return "%d %s %s броня %s" % [g.pub.cash[1], g.S.f[1].inv.values().map(func(q: Dictionary) -> String: return q.k), g.S.f[1].nades, [g.S.f[1].vest, g.S.f[1].helm, g.S.f[1].kit]]
	for k: String in ["guard", "baron", "vest", "helm", "kit", "flash", "flash", "frag"]: print("П93 купил ", k, " ", g.buy(1, k), " | ", S.call())
	g.ui.shop(); await wait(0.4); await snap(1, 3)
	for k: String in ["guard", "baron", "vest", "kit", "flash", "flash", "frag", "guard"]: print("П93 вернул ", k, " ", g.refund(1, k), " | ", S.call())
	g.ui.trade("thunder"); await wait(0.3); print("П93 ", S.call()); g.ui.trade("thunder"); await wait(0.3); print("П93 ", S.call()); await snap(1, 3)
	g.ui.trade("thunder"); await wait(0.3); g.S.f[1].inv[1].mag -= 1; print("П93 стрелял ", g.refund(1, "thunder")); save()
func stove() -> void:   # печь в подвале с разных сторон
	await wait(1.0); var c: Vector3 = p.hall.cellar.position; p.me().place(c + Vector3(-1.0, 0.1, 3.6), PI / 2); await wait(2.0)
	for q: Array in [[Vector3(-1.0, 1.5, 3.6), Vector3(-5.4, 0.8, 3.6)], [Vector3(-2.5, 1.7, 6.0), Vector3(-5.2, 0.6, 3.6)], [Vector3(3.5, 2.2, 0.0), Vector3(-5, 0.6, 3.6)], [Vector3(-4.4, 1.0, 1.0), Vector3(-4.6, 0.6, 4.6)], [Vector3(2, 2.0, 7), Vector3(-3, 0.0, 2)], [Vector3(-5, 2.2, 7), Vector3(-3, 0, 1)]]:
		var k := Camera3D.new(); p.add_child(k); k.fov = 70; k.global_position = c + q[0]; k.look_at(c + q[1]); k.current = true; await wait(0.8); await snap(2, 3); k.queue_free()
	save()
func loose() -> void:   # «Я застрял» и прятки сквозь стену
	p.move_all("manor"); await wait(5.0); var h := p.haunt; var s := p.hall.find_children("*", "AudioStreamPlayer3D", true, false); print("П93 звуков холла ", s.size(), " молчат ", s.filter(func(q: AudioStreamPlayer3D) -> bool: return q.stream_paused).size())
	h.opt = {"diff": 0, "fill": 1, "time": 30}; h.start(); await wait(1.0); h.left = 0.0; await wait(1.0); var me := p.me(); me.bot = true
	me.place(Vector3(9.3, 3.85, -0.8), -PI / 2); await wait(0.5); print("П93 у унитаза: ", h._use, " комната ", h.manor().room_at(me.position))
	me.place(Vector3(10.9, 3.85, -1.0), PI / 2); await wait(0.5); print("П93 у шкафа: ", h._use, " комната ", h.manor().room_at(me.position))
	me.place(Vector3(0, 0.1, 5), 0.0); await wait(1.0); me.place(Vector3(0, 0.1, 0), 0.0); await wait(1.0); print("П93 след ", p._trail.size()); print("П93 раз: ", p.unstick(), " ", me.position); await wait(8.5); print("П93 два: ", p.unstick(), " ", me.position)
func ramps() -> void:   # все трамплины одной картинкой
	p.move_all("race"); await wait(5.0); var c := Camera3D.new(); p.add_child(c); im = Image.create(320 * 5, 180 * 5, false, Image.FORMAT_RGB8); var k := 0
	for m: String in RacePlace.MAPS:
		p.race.place.load_map(m); await wait(0.6)
		for r: Array in p.race.place.track.info.ramps:
			var o := p.race.place.track.spot(0, float(r[0]) - 3.0); c.current = true; c.global_position = o.p + o.r * float(r[1]) - o.t * 9.0 - o.r * 4.5 + Vector3(0, 4.0, 0); c.look_at(o.p + o.r * float(r[1]) + Vector3(0, 0.6, 0)); await wait(0.25); c.current = true
			await RenderingServer.frame_post_draw; var q := get_viewport().get_texture().get_image(); q.convert(Image.FORMAT_RGB8); q.resize(320, 180, Image.INTERPOLATE_BILINEAR); im.blit_rect(q, Rect2i(0, 0, 320, 180), Vector2i(k % 5 * 320, k / 5 * 180)); k += 1
	save()
func mad() -> void:   # «Безумие» во время заезда
	p.move_all("race"); await wait(5.0); var r := p.race; r.opt = {"cup": 0, "map": 5, "class": 1, "all": 6}; r.set_opt("map", 5); Madness.skip = 45.0; r.begin(); while r.phase != "run": await wait(0.2)
	for i in 9: await wait(3.4); await snap(3, 3); await big(str(i))
	save()
func big(n_: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(a.arg("out").get_basename() + "_" + n_ + ".png")
func post() -> void:   # картинки к новости: таблица связи, меню
	while Net.players.size() < 3: await wait(0.3)
	await wait(6.0); a.get_parent()._menu_in(); await wait(0.4); a.get_parent()._menu_in(); Input.action_press("map"); await wait(2.5); await big("tab"); Input.action_release("map")
	p.move_all("tact"); await wait(6.0); var g := p.tact; g._team.rpc_id(1, 0); await wait(0.5); g.opt = {"map": 0, "goal": 5, "fill": 6, "skill": 0}; g.pub.opt = g.opt; g.start(); await wait(6.0); g.brain.stop(); g.pub.cash[1] = 9000; g._push(); g.ui.shop(); await wait(0.4)
	for q in [KEY_1, KEY_1]: var e := InputEventKey.new(); e.physical_keycode = q; e.pressed = true; g.ui.keys(e); await wait(0.6)
	g.ui._cat = 0; g.ui.refresh(true); await wait(0.5); await big("shop"); g.ui.shop(); await wait(0.6); a.get_parent()._menu_in(); await wait(0.5); await big("esc")
func ramp1() -> void:   # трамплин крупно с трёх сторон
	p.move_all("race"); await wait(5.0); var c := Camera3D.new(); p.add_child(c); p.race.ui.visible = false
	for m: String in ["grave", "mad"]:
		p.race.place.load_map(m); await wait(0.6); var r: Array = p.race.place.track.info.ramps[0]; var o := p.race.place.track.spot(0, float(r[0]) - 2.0); var q := o.p + o.r * float(r[1])
		for v: Vector3 in [Vector3(-3.5, 2.2, -6.5), Vector3(-6.0, 1.6, 0.5), Vector3(-3.0, 1.8, 6.5)]: c.global_position = q + o.r * v.x + Vector3(0, v.y, 0) + o.t * v.z; c.look_at(q + Vector3(0, 0.4, 0)); c.current = true; await wait(0.4); c.current = true; await snap(3, 2)
	save()
func hair2() -> void:   # волосы крупно
	await wait(1.0); var h := Horror.new(); p.add_child(h); h.global_position = p.me().global_position + Vector3(0, 1.0, 0); var o := h.global_position + Vector3(0, 0.75, 0); var k := Camera3D.new(); p.add_child(k); k.fov = 42; p.me().visible = false
	for an in [0.0, 1.3, PI]: await wait(1.2); k.global_position = o + Vector3(sin(an) * 1.5, 0.15, -cos(an) * 1.5); k.look_at(o); k.current = true; await wait(0.4); k.current = true; await snap(3, 1)
	save()
func nosave() -> void:   # «Куча мала»: --sv=1 с привалами, 0 без
	p.move_all("mess"); await wait(5.0); var g := p.mess; var sv: int = int(a.arg("sv")); g.set_opt("events", 0); g.set_opt("save", sv); await wait(0.3); g.start(); await wait(2.0); var m := p.me()
	m.place(g.camp_at(3).origin + Vector3(0.5, 0.4, 0.5), 0.0); await wait(4.0); print("П93 привалы ", sv, " отмечен ", g.pub.camp[1]); print("П93 1) ", p.unstick()); await wait(9.0); print("П93 2) ", p.unstick()); await wait(1.0)
	if m.position.distance_to(g.camp_at(0).origin) > 8.0 and sv == 0 or sv == 1: await wait(8.5); print("П93 3) ", p.unstick()); await wait(1.0)
	print("П93 до привала 0: ", snappedf(m.position.distance_to(g.camp_at(0).origin), 0.1), " до привала 3: ", snappedf(m.position.distance_to(g.camp_at(3).origin), 0.1)); await snap(1, 1); save()
func kart() -> void:   # «Я застрял» в заезде
	p.move_all("race"); await wait(5.0); var r := p.race; r.set_opt("map", 0); r.begin(); while r.phase != "run": await wait(0.2)
	await wait(6.0); var k: Kart = r.my; var a0 := k.position; var pr := k.prog; print("П93 до ", snappedf(pr, 1.0), " ответ «", p.unstick(), "» рука ", snappedf(k.lost, 0.1)); await wait(3.5); print("П93 после ", snappedf(k.prog, 1.0), " сдвиг ", snappedf(k.position.distance_to(a0), 0.1), " на дороге ", k.grounded, " поперёк ", snappedf(k.at.x, 0.1), " из ", snappedf(k.at.hw, 0.1), " едет ", snappedf(k.speed, 0.1)); await snap(1, 1); save()
func hair() -> void:   # клоун: добрый и злой облик, спереди, сбоку и сзади
	await wait(1.0); var c := Clown.new(); p.add_child(c); var o := p.me().global_position + Vector3(0, 0.2, -1.5); c.global_position = o; var l := OmniLight3D.new(); p.add_child(l); l.global_position = o + Vector3(1.2, 1.8, -1.6); l.light_energy = 2.0; l.omni_range = 6.0; var k := Camera3D.new(); p.add_child(k); k.fov = 40
	for ev in 2:
		c.target_evil = float(ev); await wait(3.0)
		for an in [0.0, 1.2, PI]: k.global_position = o + Vector3(sin(an) * 2.4, 1.3, -cos(an) * 2.4); k.look_at(o + Vector3(0, 0.95, 0)); k.current = true; await wait(0.6); k.current = true; await snap(3, 2)
	save()

func voices() -> void:   # каждая реплика есть и её длина совпадает с записью
	var bad := 0; var n := 0
	for k: String in Snd.lines:
		var l: Dictionary = Snd.lines[k]; var st: AudioStream = Snd.get_s("v_" + k); n += 1; var tail: float = st.get_length() - float(l.len) if st else -9.0
		if st == null or tail < 0.0 or tail > 3.0 or l.env.size() != l.shape.size() or absf(l.env.size() * float(l.step) - float(l.len)) > 0.2: bad += 1; print("П93 плохо ", k, " запись ", st.get_length() if st else 0.0, " ждём ", l.len, " рот ", l.env.size() * float(l.step))
	print("П93 реплик ", n, " плохих ", bad, " h_go ", Snd.lines.h_go1.len, " ", Snd.lines.h_go2.len, " go ", Snd.lines.go.len); await wait(1.0); im = Image.create(4, 4, false, Image.FORMAT_RGB8); save()
class Ear extends "res://scripts/voice.gd":
	var got := PackedFloat32Array()
	func _frame(b: PackedFloat32Array) -> void: got.append_array(b)
func mic() -> void:   # чистота звука: тон с устройства 44,1 и 48 кГц после фильтра и сжатия, потом живое устройство (только числа)
	for rate: float in [44100.0, 48000.0]:
		for hz: float in [300.0, 1000.0, 3000.0, 11000.0]:
			var e := Ear.new(); var t := 0; var out_: PackedFloat32Array
			while t < rate * 1.2:
				var x := PackedVector2Array(); x.resize(randi_range(300, 900))
				for i in x.size(): var s := 0.3 * sin(TAU * hz * t / rate); x[i] = Vector2(s, s); t += 1
				e.feed(x, rate)
			out_ = e.got; var st := [0, 0]; var y := PackedFloat32Array(); var d0 := e.got.size() / 640
			for f in d0: for v in e.decode(e.encode(out_.slice(f * 640, f * 640 + 640), st)): y.append(v.x)
			var res := []
			for z: PackedFloat32Array in [out_, y]:   # вычесть лучший синус, остаток и есть грязь
				var sa := 0.0; var ca := 0.0; var pw := 0.0; var n := 0
				for i in range(1600, 16000): var w := TAU * hz * i / 16000.0; sa += z[i] * sin(w); ca += z[i] * cos(w); pw += z[i] * z[i]; n += 1
				var amp := 2.0 * sqrt(sa * sa + ca * ca) / n; res.append("сила %.3f чистота %.0f дБ" % [amp, 10.0 * log(amp * amp / 2.0 / maxf(pw / n - amp * amp / 2.0, 1e-12)) / log(10.0)])
			print("П93 ", int(rate), " Гц тон ", int(hz), " отсчётов/с ", int(e.got.size() / 1.2), " до сжатия ", res[0], " после ", res[1]); e.free()
	AudioServer.set_bus_mute(0, true); Voice.testing = true; Voice.echo = true; await wait(1.5)
	for dev: String in AudioServer.get_input_device_list():
		AudioServer.input_device = dev; Voice.restart(); await wait(2.0); var s0: int = Voice._me.get_skips(); var low := 99999; var n0 := 0; var t1 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t1 < 5000: await get_tree().process_frame; low = mini(low, Voice._room_ - Voice._me.get_frames_available()); n0 += 1
		print("П93 устройство ", dev, " частота ", AudioServer.get_input_mix_rate(), " обрывов ", Voice._me.get_skips() - s0, " наименьший запас ", low, " тишина ", snappedf(Voice.dead, 0.1), " уровень ", snappedf(Voice.meter, 0.01))
	Voice.echo = false; Voice.testing = false; im = Image.create(4, 4, false, Image.FORMAT_RGB8); save()
class Fake extends Object:
	func getNumLobbyMembers(_l: int) -> int: return 1
	func getLobbyMemberByIndex(_l: int, _i: int) -> int: return 3
	func getFriendCount(_f: int) -> int: return 9
	func getFriendByIndex(i: int, _f: int) -> int: return i
	func getFriendPersonaState(i: int) -> int: return [1, 0, 3, 1, 1, 1, 4, 1, 1][i]
	func getFriendPersonaName(i: int) -> String: return ["Петушок", "Спит", "Кролик с очень длинным именем для проверки", "Уже тут", "Бык", "Тигр", "Мышь", "Дракон", "Коза"][i]
	func getFriendGamePlayed(i: int) -> Dictionary: return {"id": 480} if i in [4, 7] else {}
	func inviteUserToLobby(_l: int, i: int) -> bool: return i != 7
func pals() -> void:
	var m: Node = get_tree().root.get_node("Main")
	if Net.steam_ok:   # настоящий Steam: только числа, приглашение самому себе
		print("П93 друзей в сети ", Net.pals().size(), " оверлей ", Net.steam.call("isOverlayEnabled")); Net.steam.call("createLobby", 0, 2); await wait(6.0); print("П93 комната ", Net.lobby != 0, " позвать себя ", Net.call_pal(int(Net.steam.call("getSteamID"))), " друзей ", Net.pals().size()); get_tree().quit(); return
	var f := Fake.new(); Net.steam = f; Net.steam_ok = true; Net.lobby = 5; Net.playing = false; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; m._pals(); await wait(0.5); await snap(2, 1)
	var hit := 0
	for b: Button in m._mates.find_children("*", "Button", true, false): if b.text == "Позвать" and hit < 2: b.pressed.emit(); hit += 1
	await wait(0.4); await snap(2, 1); print("П93 список ", Net.pals().map(func(q: Dictionary) -> String: return q.name)); Net.lobby = 0; await wait(4.3); print("П93 закрылся сам ", m._mates == null); Net.steam_ok = false; Net.playing = true; save()
func girls() -> void:   # девушки-призраки со всех сторон
	await wait(1.0); p.hud.visible = false; var o := p.me().global_position; p.me().visible = false; var k := Camera3D.new(); p.add_child(k); k.fov = 32; var l := OmniLight3D.new(); p.add_child(l); l.omni_range = 7.0; l.light_energy = 2.2; var w: String = a.arg("w"); var g := GhostGirl.born(w); p.add_child(g); g.global_position = o
	for v: Array in [[0.0, 0.95, 4.0], [0.9, 0.95, 4.0], [PI, 0.95, 4.0], [0.0, 1.58, 0.95], [0.7, 1.58, 0.95], [-1.4, 1.3, 1.9]]:
		k.global_position = o + Vector3(sin(v[0]) * v[2], v[1] + 0.05, -cos(v[0]) * v[2]); l.global_position = o + Vector3(sin(v[0] + 0.6) * 2.4, 2.3, -cos(v[0] + 0.6) * 2.4); k.look_at(o + Vector3(0, v[1], 0)); k.current = true; await wait(0.5); k.current = true; await snap(3, 3)
	g.raise = 1.0; k.global_position = o + Vector3(0.7, 1.6, -4.8); k.look_at(o + Vector3(-0.1, 1.5, 0)); await wait(1.0); k.current = true; await snap(3, 3); await big("girl_%s_flag" % w); g.raise = 0.0; await wait(1.0)
	k.global_position = o + Vector3(0.12, 1.68, -0.80); k.look_at(o + Vector3(0, 1.65, 0)); await wait(0.3); k.current = true; await big("girl_%s_face" % w)
	k.global_position = o + Vector3(1.1, 1.35, -3.1); k.look_at(o + Vector3(0.0, 1.0, 0)); await wait(0.3); k.current = true; await big("girl_%s_body" % w); save()
func gstart() -> void:   # старт с девушками: --rm номер трассы, --full весь заезд
	p.move_all("race"); await wait(5.0); var r := p.race; var m := int(a.arg("rm", "0")); r.opt = {"cup": 0, "map": m, "class": 1, "all": 6}; r.set_opt("map", m); r._bot = true; r.begin()
	while r.girls == null: await wait(0.1)
	var last := {"at": 99.0}; var t := Timer.new(); add_child(t); t.wait_time = 0.02; t.start(); t.timeout.connect(func() -> void:
		if r.girls == null: return
		if r.girls._at < last.at: print("П93 девушка ", r.phase, " ", snappedf(r.clock, 0.1), " место ", r.my.rank if r.my else 0, " длина ", r.girls._len, " Хохотун ", not r._line.is_empty())
		last.at = r.girls._at)
	while r.phase != "intro" or r.left > 1.0: await get_tree().process_frame
	await snap(3, 3)
	for l in [3.2, 2.2, 1.0]:
		while r.phase == "intro" or (r.phase == "count" and r.left > l): await get_tree().process_frame
		await snap(3, 3)
		if l == 2.2: await big("count")
	while r.phase != "run": await get_tree().process_frame
	for l in [0.15, 0.4, 0.9]:
		while r.clock < l: await get_tree().process_frame
		await snap(3, 3)
	if a.arg("full") != "":
		while r.my and not r.my.done and r.phase == "run" and r.my.prog < r.place.track.length * r.place.track.laps - 28.0: await wait(0.05)
		await snap(3, 3); await big("fin"); await wait(6.0); await snap(3, 3); print("П93 место ", r.my.rank, " фаза ", r.phase)
	save()
func spawns() -> void:   # каждый раунд все стоят на своих местах и могут закупаться, на всех картах; --late=1 гость грузил карту дольше закупки
	p.move_all("tact"); await wait(4.0); var g := p.tact; var bad := 0; var all := 0
	for i in 5:
		if i: g.opening(); await wait(0.6)
		g._team.rpc_id(1, 0); await wait(0.3); g.opt = {"map": i, "goal": 13, "fill": int(a.arg("fill", "2")), "skill": 0}; g.pub.opt = g.opt; g.start(); while g._going or g.map().map != TactPlace.MAPS[i]: await wait(0.1)
		await wait(0.6); g.brain.stop()
		for r in 4:
			print("П93 ", TactPlace.MAPS[i], " раунд ", g.pub.round, " ", g.phase, " ", snappedf(g.left, 0.1), " в игре ", g.pub.team.size(), " счёт ", g.pub.score)
			for id: int in g.pub.team:
				var b := g.body(id); all += 1
				if not g.can_buy(id) or not b.is_on_floor() and b.mine: bad += 1; print("П93 ЧУЖОЕ МЕСТО ", TactPlace.MAPS[i], " раунд ", g.pub.round, " ", id, " ", b.position)
				b.place(Vector3(0, 0.5, 0), 0.0)   # ушли на середину
			if a.has("late"): g._spot = 0; g.left = 0.05; await wait(0.3); print("П93  фаза ", g.phase); for id: int in g.pub.team: if g.body(id).position.distance_to(g.pub.where[id][0]) > 3.0: bad += 1; print("П93 ОПОЗДАВШИЙ НЕ НА МЕСТЕ ", id, " ", g.body(id).position, " надо ", g.pub.where[id][0], " ", g._spot)
			g.phase = "end"; g.left = 0.05; await wait(0.7)
	print("П93 места: проверено ", all, " плохих ", bad)
func blast() -> void:   # взрыв Сердца: кто погиб, у того пусто; кто выжил, при своём. Запускать с --topt=карта,13,8,0
	p.move_all("tact"); await wait(4.0); var g := p.tact; while g.phase != "buy": await wait(0.1)
	g.brain.stop(); g.left = 0.05; await wait(0.5); var ids: Array = g.pub.team.keys(); var at: Vector3 = g.pub.where[ids[0]][0]; g.pub.bomb = {"st": "planted", "by": 1, "p": at, "t": 0.3, "site": "A"}
	for id: int in ids: g.S.f[id].inv[1] = {"k": "thunder", "mag": 30, "res": 90}
	while g.phase == "live": await wait(0.05)
	await wait(1.5); var dead := {}; for id: int in ids: dead[id] = not g.alive(id)
	while g.phase == "end": await wait(0.1)
	await wait(0.4); for id: int in ids: print("П93 взрыв ", "погиб " if dead[id] else "выжил ", "ВЕРНО" if (1 in g.S.f[id].inv) != dead[id] else "ОШИБКА")
func folk() -> void:   # жильцы холла вблизи
	await wait(1.0); p.hud.visible = false; p.me().visible = false; var k := Camera3D.new(); p.add_child(k); k.fov = 32; var lb: Lobby = p.find_children("*", "Lobby", true, false)[0]; var l := OmniLight3D.new(); p.add_child(l); l.omni_range = 6.0; l.light_energy = 1.2
	for q: Array in [["maid", 0.35, 0.6, 2.2], ["maid", -0.2, 0.9, 1.2], ["maid", PI, 0.6, 2.2], ["pian", 1.6, 0.6, 1.6], ["pian", -0.9, 0.8, 1.3], ["porter", 0.2, 0.8, 2.0]]:
		var f: Folk = lb.folk[q[0]]; k.current = true
		for i in 12: var o := f.global_position; var a_: float = f.global_rotation.y + q[1]; var h := Vector3(-sin(a_), 0, -cos(a_)); k.global_position = o + h * q[3] + Vector3(0, q[2] + 0.1, 0); k.look_at(o + Vector3(0, q[2], 0)); l.global_position = o + h * 2.0 + Vector3(0.6, 2.2, 0); await wait(0.05)
		await snap(3, 3)
	var ct: Node3D = lb._cat[0]; k.global_position = ct.global_position + Vector3(1.2, 0.5, -0.5); k.look_at(ct.global_position + Vector3(0, 0.12, 0)); l.global_position = k.global_position + Vector3(0, 0.8, 0); await wait(0.3); await snap(3, 3); save()
func ride() -> void:   # заезд глазами игрока: --rm трасса, --hit=1 меня бьют на 6-й секунде
	p.move_all("race"); await wait(4.0); var r := p.race; var m := int(a.arg("rm", "0")); r.opt = {"cup": 0, "map": m, "class": int(a.arg("cl", "1")), "all": 12}; r.set_opt("map", m); r._bot = true; r.begin()
	while r.phase != "run": await wait(0.05)
	print("П93 круг ", r.place.track.length, " м"); await wait(5.0); await snap(3, 3); await wait(3.0); await snap(3, 3)
	r.my.wisps = 8; r.my.safe = 0.0; var ok := r.strike(r.my, "spin"); print("П93 удар ", ok, " огоньков ", r.my.wisps, " на дороге ", r.place.loose.size()); await wait(0.25); await snap(3, 3); await wait(0.3); await snap(3, 3); await wait(0.8); await snap(3, 3); await wait(1.0); print("П93 осталось на дороге ", r.place.loose.size()); await snap(3, 3)
	for i in 3: await wait(4.0); await snap(3, 3); print("П93 скорость ", snappedf(r.my.speed, 0.1), " место ", r.my.rank, " пройдено ", int(r.my.prog), " за ", snappedf(r.clock, 0.1))
	save()
func spill() -> void:   # сеть: у гостя выбивает огоньки, их видят оба, поднятый пропадает у обоих; двойной ящик; столкновение предметов
	var r := p.race; var host := multiplayer.is_server(); var who := "ХОЗЯИН" if host else "ГОСТЬ"
	if host: await wait(8.0); p.move_all("race"); await wait(5.0); r.opt = {"cup": 0, "map": 0, "class": 1, "all": 2}; r.set_opt("map", 0); r.begin()
	while r.phase != "run": await wait(0.05)
	await wait(2.0); var k: Kart = r.my; var end := func(t: String) -> void: print("П93 ", who, " ", t, " на дороге ", r.place.loose.map(func(l: Array) -> String: return l[0]), " мои огоньки ", r.my.wisps)
	if not host: k.wisps = 8; k.safe = 0.0; r.strike(k, "spin")
	await wait(1.0); end.call("после удара")
	if host: await wait(1.0); var l: Array = r.place.loose[0]; k.put(l[2] - Vector3(0, 0.7, 0), k.yaw); await wait(0.6)
	else: await wait(1.6)
	end.call("хозяин подобрал"); var i := 0
	while not r.place.boxes[i][5]: i += 1
	k.slots = []; r._open.rpc_id(1, k.key, i); await wait(1.0); print("П93 ", who, " двойной ящик ", k.slots); k.slots = []
	if host: r._all(&"_spawn", [901, "slime", k.key, [0, 300.0, 2.0, true, 0, 0.0]]); await wait(1.0); r._all(&"_spawn", [902, "skull", k.key, [0, 270.0, 0.0, false, 0, 0.0]]); await wait(0.2)
	else: await wait(1.2)
	print("П93 ", who, " предметы до ", r.items.live.keys())
	for z in 12: await wait(0.06); if 902 in r.items.live and 901 in r.items.live: print("П93 ", who, " ", r.items.live[902].s, " ", r.items.live[902].x, " до слизи ", r.items.live[901].node.position.distance_to(r.items.live[902].node.position))
	await wait(0.8); print("П93 ", who, " предметы после ", r.items.live.keys()); print("П93 КОНЕЦ")
