extends Node
func run() -> void:
	var a := OS.get_cmdline_user_args(); get_tree().root.size = Vector2i(1280, 800); Gfx.start(); var s := Lore.make(77, 12); for q: Array in s.docs: print("[", q[0], "] ", q[1].replace("\n", " "))
	print(s.relics, s.time, s.notes, s.books, s.dolls, s.seats, s.wave, s.code, s.sym); var c := Control.new(); c.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(c); var i := 0
	for k: String in ["clock", "piano", "shelf", "dolls", "dinner", "radio", "safe"]:
		var u := Riddle.ask(k, s); u.quiet = true; c.add_child(u)
		if k in ["dolls", "dinner"]: for j in 3: u.held = j; u.m = u.spot[j]; u._drop()
		if k == "radio": u.v = [s.wave + 0.3]
		if k == "piano": u._seq = 3; u._flash[2] = 9.0
		for f in 30: await get_tree().process_frame
		get_tree().root.get_texture().get_image().save_jpg("%s/r_%02d.jpg" % [a[1], i], 0.92); i += 1
		var won := [false]; u.finished.connect(func() -> void: won[0] = true)   # решаем по-настоящему
		match k:
			"clock": u.v = s.time.duplicate(); u.held = 1; u.m = Vector2(380, 268) + Vector2.from_angle(s.time[1] * TAU / 60.0 - PI / 2) * 150.0; await get_tree().process_frame; u._drop()
			"piano":
				u._seq = 0
				for q: int in s.notes: u.m = Vector2(Riddle.key_x(q), 300); u._press()
			"shelf": for j in 5: u.held = s.books[j]; u.m = Vector2(380 + (j - 2) * 120, 268); u._drop()
			"dolls": for j in 4: u.held = j; u.m = u.spot[s.dolls[j]]; u._drop()
			"dinner": for j in 4: u.held = j; u.m = u.spot[s.seats.find(u.pcs[j].id)]; u._drop()
			"radio": u.v = [s.wave]
			"safe": u.v = s.code.duplicate(); u.m = Vector2(380, 365); u._press()
		for f in 500: await get_tree().process_frame
		print(k, " решена: ", won[0]); u.queue_free()
	for q in 6:   # знаки
		var m := Lore.sign_mesh(q, 1.0); print("знак ", q, " вершин ", m.surface_get_array_len(0), " граней ", m.surface_get_array_index_len(0) / 3)
