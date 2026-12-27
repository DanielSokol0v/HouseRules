extends Node
# рот клоуна крупно: -- mouth ПАПКА ; громкость по столбцам, губы по строкам, спереди и сбоку
func run() -> void:
	var root := get_tree().root; var dir: String = OS.get_cmdline_user_args()[1]; Gfx.start(); root.size = Vector2i(480, 360); var w := Node3D.new(); root.add_child(w); var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color("2a2440"); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color("a8a0c8"); w.add_child(e)
	var c := Camera3D.new(); c.fov = 24; w.add_child(c); c.current = true; var g := Clown.new(); w.add_child(g); g.look_at_pos = Vector3(0, 0.8, -5); var p := 0
	for q in 60: await get_tree().process_frame
	for side in 2: for vw: float in [0.0, 0.9, -1.0]: for t: float in [0.0, 0.18, 0.4, 0.7, 1.0]:
		c.position = Vector3([0.0, 0.85][side], 0.80 + g._off.y, [-1.15, -0.72][side]); c.look_at(Vector3(0, 0.80 + g._off.y, -0.12)); g.pose = "talk"; g._gt = 9.0
		for q in 34: g.talk = t; g.vow = vw; await get_tree().process_frame
		root.get_texture().get_image().save_jpg("%s/m_%02d.jpg" % [dir, p], 0.93); p += 1
