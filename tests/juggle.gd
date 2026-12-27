extends Node
# жонглёр: -- juggle ПАПКА поза
func run() -> void:
	var root := get_tree().root; var a := OS.get_cmdline_user_args(); Gfx.start(); root.size = Vector2i(480, 440); var w := Node3D.new(); root.add_child(w); var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color("2a2440"); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color("a8a0c8"); w.add_child(e)
	var c := Camera3D.new(); c.fov = 34; w.add_child(c); c.current = true; var g := Clown.new(); w.add_child(g); g.look_at_pos = Vector3(0, 0.8, -5); c.position = Vector3(0.3, 0.75, -2.7); c.look_at(Vector3(0, 0.62, 0))
	for q in 30: await get_tree().process_frame
	for pz: String in ["juggle", "six7"]:
		g.pose = pz; g.set_process(false)
		for q in 60: g._process(1.0 / 60.0); await get_tree().process_frame
		for k in 8:
			g.set_process(false)
			for q in 5: g._process(1.0 / 60.0)
			await get_tree().process_frame; await get_tree().process_frame; root.get_texture().get_image().save_jpg("%s/%s_%02d.jpg" % [a[1], pz, k], 0.93)
