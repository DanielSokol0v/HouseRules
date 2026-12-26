extends SceneTree
# -- ФАЙЛ.png настроение x y z  tx ty tz [fov]
func _init() -> void: run.call_deferred()
func run() -> void:
	var a := OS.get_cmdline_user_args(); root.size = Vector2i(1280, 720); var w := Hall.new(); root.add_child(w); RenderingServer.global_shader_parameter_set("mood", float(a[1])); var c := Camera3D.new(); w.add_child(c); c.current = true; var i := 2; var n := 0
	while i + 5 < a.size() + 0 and i + 6 <= a.size():
		c.position = Vector3(float(a[i]), float(a[i + 1]), float(a[i + 2])); c.look_at(Vector3(float(a[i + 3]), float(a[i + 4]), float(a[i + 5]))); c.fov = 70
		for q in (40 if n == 0 else 12): await process_frame
		root.get_texture().get_image().save_png("%s_%d.png" % [a[0], n]); n += 1; i += 6
	print("готово ", Performance.get_monitor(Performance.TIME_FPS)); quit()
