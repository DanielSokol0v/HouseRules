extends SceneTree
# -- ФАЙЛ сцена(outside|clown) дальше камеры по 6 чисел
func _init() -> void: run.call_deferred()
func run() -> void:
	var a := OS.get_cmdline_user_args(); root.size = Vector2i(1280, 720); var w: Node3D; var c := Camera3D.new(); c.fov = 60
	if a[1] == "outside": var o := Outside.new(); w = o; root.add_child(w); o.lit(0.8); var b := Kit.model("bus", false, false); b.position = Vector3(3, 0, 17); b.rotation.y = 0.4; w.add_child(b); var b2 := Kit.model("bus", false, false); b2.position = Vector3(Outside.road_x(90), 0, 90); w.add_child(b2)
	else:
		var h := Hall.new(); w = h; root.add_child(w); h.mood(1.0)
		for i in 3: var g := Clown.new(); w.add_child(g); g.scale = Vector3.ONE * 2.0; g.position = Vector3((i - 1) * 2.6, 0.7, 1.0); g.rotation.y = PI; g.pose = ["talk", "scare", "juggle"][i]; g.target_evil = [0.0, 1.0, 0.0][i]; g.look_at_pos = Vector3(0, 1, 8)
		for i in 5: var n := Animal.make(Animal.KINDS[i * 2]); w.add_child(n); n.position = Vector3((i - 2) * 0.9, 0, 4.2); n.mood = "cower"; n.rotation.y = 0.0; n.mesh.layers = 2
	w.add_child(c); c.current = true; var i := 2; var n := 0
	while i + 6 <= a.size():
		c.position = Vector3(float(a[i]), float(a[i + 1]), float(a[i + 2])); c.look_at(Vector3(float(a[i + 3]), float(a[i + 4]), float(a[i + 5])))
		for q in (50 if n == 0 else 12): await process_frame
		root.get_texture().get_image().save_png("%s_%d.png" % [a[0], n]); n += 1; i += 6
	quit()
