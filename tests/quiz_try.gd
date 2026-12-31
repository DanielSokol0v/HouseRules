extends Node
# «Шоу Хохотуна» играет само: отвечает на каждый шаг, чаще верно. На хозяине и у гостей одинаково
var g: Quiz
var bank: QuizBank
var seen := {}
var kinds := {}
var _n := -1
var _im: Array = []
var _shots := ""
var ready_ := false
var cards := 0
var _once := {}
func w(t: float) -> void: await get_tree().create_timer(t).timeout
func go(_k: String, o: String) -> void:
	await w(1.5); bank = QuizBank.load_(); var a := o.split(","); Engine.time_scale = float(a[1]) if a.size() > 1 else 1.0; Engine.max_physics_steps_per_frame = 60; _shots = a[2] if a.size() > 2 else ""
	if multiplayer.is_server():
		while not g.ready_all(): await w(0.2)
		if _shots: await shot("доска")
		g.set_opt("len", int(a[0])); g.start(); print("ПРОВЕРКА шоу началось ", g.phase, " план игроков ", g.men().size())
	ready_ = true; _tick()
func key(q: String) -> Array:   # верные ответы к вопросу, каким бы он ни был написан
	for t: String in bank.themes: for x: Array in bank.themes[t]: if x[1] == q or x[1].reverse() == q: return x[2]
	return []
func _process(_d: float) -> void:
	if not ready_: return
	if g.phase == "over" and not seen.has("over"):
		seen.over = true; var l := []; for x: Dictionary in g.pub.res.l: l.append("%s:%d(%s)" % [x.n, x.p, x.t])
		print("ПРОВЕРКА ИТОГ шоу прошло, шаги ", kinds, " карточек ", cards); print("СЧЁТ ", l); if _shots: _end()
		return
	var s := g.step(); if g.phase != "show" or s.is_empty(): return
	if g.mine.get("card", []) and _once.get("card", "") != g.mine.card[0]: _once.card = g.mine.card[0]; cards += 1
	if int(s.n) != _n: _n = int(s.n); kinds[s.k] = kinds.get(s.k, 0) + 1; _act(s.duplicate(true))
	if s.get("free", false) and s.k in ["spot", "find", "truth"]: _walk(s)
func _end() -> void: await w(0.6); await shot("итоги"); save()
func _act(s: Dictionary) -> void:
	var n := int(s.n); if _shots and kinds[s.k] == 1: await w(1.8); await shot(s.k)
	else: await w(randf_range(0.6, 3.0))
	if int(g.step().get("n", -1)) != n or not g.me_.can(): return
	var m := g.me_ as QuizMe
	match String(s.k):
		"type", "ring": var a := key(s.q); m.send(a[0] if a and randf() < 0.7 else ["понедельник", "потому что лень", "сорок два кота"].pick_random())
		"pic":
			m.send("чепуха"); await w(1.0); if int(g.step().get("n", -1)) != n or not m.can(): print("ПРОВЕРКА НЕТ после промаха нельзя ответить снова"); return
			for p: Array in bank.pics: if p[0] == s.m: m.send(p[1][0])
		"board":
			var c := randi() % 25; while c in s.used: c = randi() % 25
			m.send(c)
		"pick":
			var c: int = randi() % s.rows.size(); if c == int(s.own.get(Net.me(), -1)): c = (c + 1) % s.rows.size()
			m.send(c)
		"stake": m.send(clampi(100, 0, int(s.hi[Net.me()])))
		"buzz", "react": if s.k == "buzz" or s.on: m.press()
		"odd": m.send([0, 1, 2])
		"seq": m.send([0, 1, 2, 3, 4])
		"keys":
			var a := []; for i in int(s.len): a.append(randi() % 4)
			m.send(a)
func _walk(s: Dictionary) -> void:   # встаёт куда надо
	if _once.get("w", -1) == int(s.n) or g.clock < float(s.t0) + 1.5: return
	_once.w = int(s.n); var p := g.play.me(); var h := multiplayer.is_server()
	if s.k == "spot" and (int(s.n) % 2 == 0) == h: p.position = Vector3(s.at[0], 0.3, s.at[1])
	elif s.k == "truth": p.position = Vector3(-11.6 if h else 11.6, 0.3, -1.6)
	elif s.k == "find" and h:
		for i: int in g.items: if g.FIND.get(g.items[i].k, "!").to_upper() in String(s.title): g.holds[Net.me()] = {"t": "i", "id": i, "mode": ""}; p.position = Vector3(0, 0.6, -3.6); return
func shot(n: String) -> void:
	await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); if OS.get_environment("FULL"): im.save_jpg("%s_%s.jpg" % [OS.get_environment("FULL"), n], 0.92)
	im.resize(800, 450); _im.append(im); print("СНИМОК ", _im.size(), " ", n); save()
func save() -> void:
	var o := Image.create(1600, 450 * ceili(_im.size() / 2.0), false, Image.FORMAT_RGB8); for i in _im.size(): o.blit_rect(_im[i], Rect2i(0, 0, 800, 450), Vector2i(i % 2 * 800, i / 2 * 450))
	o.save_jpg(_shots, 0.85); print("СНИМКИ готовы")
func _tick() -> void:
	while is_inside_tree():
		var a := g.clock; var t := Time.get_ticks_msec(); await get_tree().create_timer(5.0, true, false, true).timeout; print("ТЕМП ", snappedf((g.clock - a) / (Time.get_ticks_msec() - t) * 1000.0, 0.1), " кадров ", Engine.get_frames_per_second(), " шаг ", g.step().get("k", ""), " с начала ", Time.get_ticks_msec() / 1000)
