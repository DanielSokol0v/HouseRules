extends SceneTree
# решает каждую мини-игру настоящей мышью: godot -s tests/tasks.gd [-- папка для снимков]
var mid := ""; var ok := 0; var bad := []
func _initialize() -> void: run.call_deferred()
func ev(p: Vector2, down := -1) -> void:
	var g: Control = root.get_child(-1); var e: InputEventMouse
	if down < 0: e = InputEventMouseMotion.new()
	else: e = InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down == 1
	if down != 0: e.button_mask = MOUSE_BUTTON_MASK_LEFT
	e.position = p * g.k() + g._o(); e.global_position = e.position; root.push_input(e); await process_frame
func click(p: Vector2) -> void: await ev(p, 1); await ev(p, 0)
func drag(a: Vector2, b: Vector2) -> void:
	await ev(a, 1)
	for i in 4: await ev(a.lerp(b, (i + 1) / 4.0))
	if mid != "" and a.distance_to(b) > 60.0: await ev(a.lerp(b, 0.55) + Vector2(0, 30)); await create_timer(0.35).timeout; root.get_texture().get_image().save_png(mid); mid = ""; await ev(b)
	await process_frame; await ev(b, 0)
func run() -> void:
	root.size = Vector2i(1280, 720); var T: GDScript = load("res://scripts/tasks.gd"); var dir := OS.get_cmdline_user_args()
	for r in 2:
		for k: String in T.INFO:
			if k in ["prop", "posters"]: continue
			var g: Control = T.make(k); root.add_child(g); var won := [false]; g.finished.connect(func() -> void: won[0] = true)
			for i in 8: await process_frame
			if dir and r == 0: root.get_texture().get_image().save_png("%s/%s.png" % [dir[0], k])
			var st := Time.get_ticks_msec()
			if dir and r == 0 and k not in ["makeup", "fuses", "noise"]: mid = "%s/%s_mid.png" % [dir[0], k]
			match k:
				"wires", "gears", "mirror", "dress", "decor": for p: Dictionary in g.pcs.duplicate(): await drag(p.home, p.to)
				"keys": await drag(g.pcs[(g.v[0] + 1) % 5].home, Vector2(380, 190)); await drag(g.pcs[g.v[0]].home, Vector2(380, 190))
				"lights": for i in 4: await drag(Vector2(170 + i * 140, 372), Vector2(170 + i * 140, 385 - g.aim[i] * 250))
				"sound": for i in 2: await drag(Vector2(200 + g.v[i] * 420, 365 + i * 60), Vector2(200 + g.aim[i] * 420, 365 + i * 60))
				"makeup": for i in 3: while g.v[i] != g.aim[i]: await click(Vector2(700, 170 + i * 95))
				"fuses": for i in 10: if g.v[i] != g.aim[i]: await click(Vector2(150 + i % 5 * 115, 245 + i / 5 * 140))
				"board": for q in 5: await click(Vector2(150 + g.aim.find(q) * 115, 200))
				"boxes": await click(Vector2(155 + g.aim[1] % 4 * 150, 230 + g.aim[1] / 4 * 160))
				"gen":
					while not g.won and Time.get_ticks_msec() - st < 9000:
						if absf(g._needle()) < 0.12: await click(Vector2(380, 300)); await create_timer(0.3).timeout
						await process_frame
				"noise":
					while g._seq < 0: await process_frame
					for i: int in g.aim: await click(g._pad(i))
				"curtain", "valve":
					await ev(Vector2(495, 290), 1); var a := 0.0
					while not g.won and a < 60.0: a += 0.25; await ev(Vector2(380, 290) + Vector2.from_angle(a) * 115)
			if dir and r == 0: await create_timer(0.55).timeout; root.get_texture().get_image().save_png("%s/%s_end.png" % [dir[0], k])
			for i in 90: if not won[0]: await create_timer(0.02).timeout
			if won[0]: ok += 1
			else: bad.append(k)
			print("ЗАДАНИЯ ", k, " ", won[0], " ", Time.get_ticks_msec() / 1000.0, " ", g.v); g.queue_free(); await process_frame
	print("ЗАДАНИЯ решено ", ok, ", не вышло ", bad); quit()
