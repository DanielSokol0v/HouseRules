extends SceneTree
# -- ПАПКА имя настроение x y z tx ty tz ... : виды холла
func _init() -> void: run.call_deferred()
func run() -> void:
	var a := OS.get_cmdline_user_args(); root.size = Vector2i(1280, 720); var h := Hall.new(); root.add_child(h); h.mood(float(a[2])); var c := Camera3D.new(); c.fov = 60; h.add_child(c); c.current = true; var i := 3; var n := 0
	while i + 6 <= a.size():
		c.position = Vector3(float(a[i]), float(a[i + 1]), float(a[i + 2])); c.look_at(Vector3(float(a[i + 3]), float(a[i + 4]), float(a[i + 5])))
		for q in (60 if n == 0 else 15): await process_frame
		root.get_texture().get_image().save_png("%s/%s%d.png" % [a[0], a[1], n]); n += 1; i += 6
	quit()
