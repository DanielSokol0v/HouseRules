extends Node
# «Новогодний переполох» сам собой: --door=winter --xtry=games|look|net --xopt=забава+забава|all,карта|all,команды,куклы,секунд
var g: Winter
var p: Player
var b: WildBody
var bad := 0
func w(t: float) -> void: await get_tree().create_timer(t).timeout
func ok(n: String, v: bool, s := "") -> void: bad += int(not v); print("ПРОВЕРКА ", "да  " if v else "НЕТ ", n, "  ", s)
func go(k: String, o: String) -> void:
	await w(1.0); p = g.play.me(); b = g.bodies[Net.me()]
	if k == "games": await games(o)
	elif k == "fun": await fun()
	elif k == "keys": await keys()
	elif k == "look": await look(o)
	elif k == "pics": await pics()
	elif k == "sled": g.set_opt("mode", Winter.GAMES.find("sled")); g.set_opt("map", int(o)); await w(0.5); g.start(); return
	print("ПРОВЕРКА ИТОГ ошибок ", bad); get_tree().quit()
func put(o: Vector3, y := 0.0) -> void: b.fresh(); b.inv = 0.0; p.place(o, y); p.velocity = Vector3.ZERO
func fun() -> void:   # площадь: все забавы, снежки, лепка, стенка
	g.ui.panel = false; g.ui.refresh(true); var l: Array = g.map().info.use; var me: WinterMe = g.me_
	for i in l.size():
		var o := WildPlace.v(l[i], 1); put(o + Vector3(0, 0.1, 0.4)); await w(0.5); ok("место " + l[i][0], me.spot() >= 0, str(p.position)); me._do(b, i); await w(3.6 if l[i][0] in ["slide", "angel"] else 1.0)
		if l[i][0] == "slide": ok("съехал", p.position.y < 0.6 and p.position.z > o.z + 10.0, str(p.position))
		if l[i][0] == "snowman": ok("слепил", int(g.pub.men.get(i, 0)) == 1)
	put(Vector3(12, 0.2, 14)); await w(0.4); g.S.snow[1] = 2; g.ask(1, "mold", Vector3.ZERO); await w(0.2); ok("лепка", int(g.bag.n) >= 5, str(g.bag)); g.ask(1, "wall", Vector3.ZERO); await w(0.3); ok("стенка", g.land().walls.size() == 1, str(g.land().walls.keys()))
	var n0: int = g.S.sn; g.ask(1, "ball", Vector3(0, 0.1, -1)); await w(0.2); ok("снежок летит или попал", int(g.S.sn) > int(n0)); await w(0.5)
	for i in 4: g.ask(1, "ball", Vector3(0, 0.02, -1)); await w(0.7)
	ok("стенка бита", g.land().walls.is_empty() or g.land().walls.values()[0].hp < 4, str(g.land().walls)); put(Vector3(22, 0.2, 12)); await w(0.3); ok("каток скользит", g.slip(p.position)); ok("музыка катка", g.tune() == "m_x_rink")
func games(o: String) -> void:
	var a := o.split(","); var ms: Array = Array(a[0].split("+")) if a[0] != "all" else ["snow", "fire", "gift", "tree", "peak"]; var lim := float(a[4]) if a.size() > 4 else 30.0
	for m: String in ms: for j in Winter.WHERE[m].size():
		if a[1] != "all" and Winter.WHERE[m][j] != a[1]: continue
		g.set_opt("mode", Winter.GAMES.find(m)); g.set_opt("map", j); g.set_opt("side", int(a[2])); g.set_opt("bots", int(a[3])); await w(0.5); g.start(); await w(1.5); p.bot = true; b = g.bodies[Net.me()]; var br := WinterBrain.new(); br.g = g; br.b = b; add_child(br); var t := 0.0; var fr := Engine.get_process_frames(); var worst := 0.0; var fly := 0
		var walls := g.land().walls.size()
		while t < lim and g.phase in ["count", "go", "round"]: await w(0.5); t += 0.5; worst = maxf(worst, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0); fly = maxi(fly, g.shots.all.size()); if fmod(t, 6.0) < 0.1: print("ГДЕ ", m, " ", t, " ", g.folk.keys().map(func(z: int) -> String: return "%d/%d:%.0f,%.0f" % [z, g.side(z), g.body(z).position.x, g.body(z).position.z] if g.body(z) else ""))
		var ko := 0; var hits := 0; var coin := 0; for id: int in g.S.f: ko += int(g.S.f[id].fall); hits += int(g.S.f[id].hit); coin += int(g.S.f[id].coin)
		if g.phase != "over": g.rules._end()
		await w(1.0); ok("%s %s" % [m, g.pub.map], hits > 2 and (m in ["gift", "tree"] and coin > 0 or m not in ["gift", "tree"] and ko > 0), "%.0f с, выстрелов %d, попаданий %d, выбыло %d, ценностей %d, счёт %s %s, стенок %d из %d, в воздухе до %d, кадров/с %.0f, физика до %.1f мс" % [t, int(g.S.sn), hits, ko, coin, g.pub.score.values(), g.pub.ts, g.land().walls.size(), walls, fly, (Engine.get_process_frames() - fr) / maxf(1.0, t), worst])
		br.queue_free(); await w(0.6); g.again(); await w(1.2); ok("вернулись в деревню", g.phase == "wait" and g.map().map == "village")
var _im: Array = []
func snap(cam: Camera3D, o: Vector3, t: Vector3) -> void:
	cam.global_position = o; cam.look_at(t); cam.current = true; for i in 8: await get_tree().process_frame
	await RenderingServer.frame_post_draw; var i := get_viewport().get_texture().get_image(); i.convert(Image.FORMAT_RGB8); if OS.get_environment("FULL"): i.save_jpg("%s_%02d.jpg" % [OS.get_environment("FULL"), _im.size()], 0.92)
	i.resize(960, 540); _im.append(i)
func look(o: String) -> void:   # виды: места и бой. --xopt=ФАЙЛ
	var c := Camera3D.new(); c.fov = 70; c.far = 500; add_child(c); g.play.hud.visible = false; g.ui.panel = false
	for q: Array in [["village", [[0, 3, 22, 0, 4, 0], [22, 2.4, 24, 20, 1, 8], [-20, 3, 6, 4, 3, -8], [-14, 4, -6, -27, 2, -20]]], ["fort", [[0, 5, 17, 0, 1, 0], [-15, 3.4, 0, 8, 0.5, 0]]], ["pier", [[0, 6, 18, 0, 0, -4]]], ["roofs", [[0, 8, 19, 0, 0, 0]]], ["peak", [[9, 6, 13, 0, 1.5, 0], [0, 4.6, 6, 0, 0, -8]]]]:
		if g.map().map != q[0]: g.pub.map = q[0]; g._push(); await w(1.2)
		for v: Array in q[1]: await snap(c, Vector3(v[0], v[1], v[2]), Vector3(v[3], v[4], v[5]))
	var W := Image.create(960 * 2, 540 * ceili(_im.size() / 2.0), false, Image.FORMAT_RGB8); for i in _im.size(): W.blit_rect(_im[i], Rect2i(0, 0, 960, 540), Vector2i(i % 2 * 960, i / 2 * 540))
	W.save_jpg(o, 0.85)

func pics() -> void:   # картинки мест для доски забав: art/wild/pic_*.jpg
	var c := Camera3D.new(); c.fov = 60; c.far = 500; add_child(c); g.play.hud.visible = false; g.ui.panel = false; g.play.clown.visible = false
	for q: Array in [["village", [-15, 5, 17, 0, 4.5, 0]], ["fort", [0, 6, 17, 0, 0.5, 0]], ["pier", [0, 7, 17, 0, -1, 0]], ["roofs", [0, 9, 18, 0, -1, 0]], ["peak", [8, 6, 12, 0, 1, 0]]]:
		if g.map().map != q[0]: g.pub.map = q[0]; g._push(); await w(1.2)
		var v: Array = q[1]; await snap(c, Vector3(v[0], v[1], v[2]), Vector3(v[3], v[4], v[5])); var i: Image = _im[-1]; i.resize(480, 270, Image.INTERPOLATE_LANCZOS); i.save_jpg("res://art/wild/pic_%s.jpg" % q[0], 0.88)
func press(a: String, on := true) -> void: var e := InputEventAction.new(); e.action = a; e.pressed = on; Input.parse_input_event(e)
func keys() -> void:   # клавиши и мышь доходят до зверя, как у живого игрока
	get_parent()._live = true; p.bot = false; g.ui.panel = false; g.ui.refresh(true); await w(1.0); var me: WinterMe = g.me_; var l: Array = g.map().info.use
	put(Vector3(12, 0.2, 14)); await w(0.5); press("sab"); await w(0.1); ok("толчок", b.act == "shove", b.act); press("sab", false); await w(1.0)
	g.make("gift", p.position + Basis(Vector3.UP, p.yaw) * Vector3(0, 0.5, -0.9)); await w(0.6); press("block"); await w(0.5); ok("взял предмет", not b.holds().is_empty(), str(b.holds())); press("block", false); await w(0.3)
	if not b.holds().is_empty(): press("drop"); await w(0.5); ok("бросил", b.holds().is_empty()); press("drop", false)
	press("hit"); await w(0.9); press("hit", false); var n: int = g.S.sn; await w(0.3); ok("снежок", n > 0 or int(g.S.sn) > 0); var i := -1; for k in l.size(): if l[k][0] == "snowman": i = k
	put(WildPlace.v(l[i], 1) + Vector3(0, 0.1, 0.4)); await w(0.5); press("use"); await w(0.6); ok("действие: снеговик", int(g.pub.men.get(i, 0)) > 0, "%d место %d" % [i, me.spot()]); press("use", false)
