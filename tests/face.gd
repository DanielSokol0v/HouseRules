extends SceneTree
# мимика клоуна крупно: -- ПАПКА ; каждая форма рта спереди и сбоку, самое широкое открытие при наклоне головы вниз
func _init() -> void: run.call_deferred()
func run() -> void:
	var dir: String = OS.get_cmdline_user_args()[0]; root.size = Vector2i(1280, 720); var h := Hall.new(); root.add_child(h); h.mood(0.3); var c := Camera3D.new(); c.fov = 34; h.add_child(c); c.current = true
	var g := Clown.new(); h.add_child(g); g.scale = Vector3.ONE * 2.0; g.position = Vector3(0, 0.9, 6); g.look_at_pos = Vector3(0, 1.8, 12); var p := 0
	for v: Array in [["float", 0.0, 0.0, PI], ["talk", 0.35, 0.9, PI], ["talk", 0.8, -1.0, PI], ["talk", 1.0, 0.0, PI], ["talk", 1.0, 0.0, PI + 1.3], ["laugh", 1.0, 0.0, PI + 0.6]]:
		g.pose = v[0]; g.rotation.y = v[3]; c.position = Vector3(0, 2.75, 8.6); c.look_at(Vector3(0, 2.62, 6))
		for q in 40: g.talk = v[1]; g.vow = v[2]; await process_frame
		root.get_texture().get_image().save_png("%s/f%d.png" % [dir, p]); p += 1
	quit()
