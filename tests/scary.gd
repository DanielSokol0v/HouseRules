extends SceneTree
# -- ПАПКА : страшный облик крупно
func _init() -> void: run.call_deferred()
func run() -> void:
	var dir: String = OS.get_cmdline_user_args()[0]; root.size = Vector2i(1280, 720); var h := Hall.new(); root.add_child(h); h.mood(0.9, 0.3); var c := Camera3D.new(); c.fov = 45; h.add_child(c); c.current = true
	var g := Horror.new(); h.add_child(g); g.scale = Vector3.ONE * 2.0; g.position = Vector3(0, 0.6, 6); var k := 0
	for v: Array in [[PI, 0.2, 0.0, Vector3(0, 2.0, 10.2), 1.9], [PI + 0.7, 0.9, 0.0, Vector3(0, 2.0, 10.2), 1.9], [PI, 1.0, 1.0, Vector3(0, 2.2, 9.6), 2.2], [PI, 0.5, 0.0, Vector3(0.25, 2.55, 7.75), 2.5], [PI + 0.8, 1.0, 1.0, Vector3(0, 2.3, 8.4), 2.4], [0.5, 0.0, 0.0, Vector3(0, 2.0, 10.2), 1.8]]:
		g.rotation.y = v[0]; g.talk = v[1]; g.rage = v[2]; c.position = v[3]; c.look_at(Vector3(0, v[4], 6))
		for q in 50: await process_frame
		root.get_texture().get_image().save_png("%s/e%d.png" % [dir, k]); k += 1
	quit()
