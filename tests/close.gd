extends SceneTree
# крупные планы: -- ПАПКА ; каждый зверь спереди и сбоку, клоун с разных сторон, рука призрака
func _init() -> void: run.call_deferred()
func run() -> void:
	var dir: String = OS.get_cmdline_user_args()[0]; root.size = Vector2i(1280, 720); var h := Hall.new(); root.add_child(h); h.mood(0.6); var c := Camera3D.new(); c.fov = 38; h.add_child(c); c.current = true
	var as_: Array[Animal] = []
	for i in 12: var a := Animal.make(Animal.KINDS[i]); h.add_child(a); a.position = Vector3(40, 0, 0); a.mesh.layers = 2; as_.append(a)
	for i in (0 if "hand" in OS.get_cmdline_user_args() or "clown" in OS.get_cmdline_user_args() else 4):
		for k in 3: var a := as_[i * 3 + k]; a.position = Vector3((k - 1) * 1.15, 0, 6); a.rotation.y = PI + [0.5, 0.0, -0.5][k]
		c.position = Vector3(0, 0.85, 8.35); c.look_at(Vector3(0, 0.62, 6))
		for q in 40: await process_frame
		root.get_texture().get_image().save_png("%s/z%d.png" % [dir, i])
		for k in 3: as_[i * 3 + k].position.x = 40
	if "zoo" in OS.get_cmdline_user_args(): quit(); return
	var g := Clown.new(); h.add_child(g); g.scale = Vector3.ONE * 2.0; g.position = Vector3(0, 0.9, 6); g.look_at_pos = Vector3(0, 1.5, 12)
	var p := 0
	for v: Array in [] if "hand" in OS.get_cmdline_user_args() else [["talk", 0.0, PI], ["laugh", 0.0, PI + 0.9], ["scare", 1.0, PI], ["scare", 1.0, PI + 1.2], ["point_l", 0.0, PI], ["juggle", 0.0, PI - 0.6], ["bow", 0.0, PI], ["float", 0.0, 0.4]]:
		g.pose = v[0]; g.target_evil = v[1]; g.rotation.y = v[2]; g.talk = 0.8 if p < 4 else 0.0; c.position = Vector3(0, 2.3, 9.9); c.look_at(Vector3(0, 2.3, 6))
		for q in 45: await process_frame
		root.get_texture().get_image().save_png("%s/zc%d.png" % [dir, p]); p += 1
	g.position.x = 40; var hd := GhostHand.new(); hd.position = Vector3(-3, 1.2, 4); h.add_child(hd); c.position = Vector3(0, 2.0, 11); c.look_at(Vector3(-0.5, 1.0, 5.5))
	for q in 60: hd.fly(Vector3(1.5 + sin(q * 0.1), 0.9 + 0.5 * sin(q * 0.13), 6.5), 0.016); await process_frame
	root.get_texture().get_image().save_png("%s/zh0.png" % dir); hd.closed = true
	for q in 6: await process_frame
	root.get_texture().get_image().save_png("%s/zh1.png" % dir); quit()
