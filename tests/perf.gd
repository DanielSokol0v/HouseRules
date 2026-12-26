extends SceneTree
# скорость: холл с 12 зверями и клоуном, 1920x1080, без ограничения кадров
func _init() -> void: run.call_deferred()
func run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); root.size = Vector2i(1920, 1080); RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	for part in 2:
		var w: Node3D = Hall.new() if part == 0 else Outside.new(); root.add_child(w)
		if part == 0: w.mood(0.6); var g := Clown.new(); w.add_child(g); g.scale = Vector3.ONE * 1.8; g.position = Vector3(0, 2, 0)
		else: w.lit(1.0); w.add_child(Kit.model("bus", false, false))
		for i in 12: var a := Animal.make(Animal.KINDS[i]); w.add_child(a); a.position = Vector3(i % 4 - 1.5, 0, 5 + i / 4 + part * 6); a.mood = "dance"; a.mesh.layers = 2 if part == 0 else 1
		var c := Camera3D.new(); w.add_child(c); c.position = Vector3(1, 2.2, 11.5 + part * 8); c.look_at(Vector3(0, 1.8, 0)); c.current = true
		for i in 60: await process_frame
		var gp := 0.0; var cp := 0.0; var t := Time.get_ticks_usec()
		for i in 400: await process_frame; gp += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()); cp += RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid())
		print("SPEED ", ["холл", "улица"][part], " кадр ", snappedf((Time.get_ticks_usec() - t) / 400000.0, 0.01), " мс, видеокарта ", snappedf(gp / 400, 0.01), ", процессор ", snappedf(cp / 400, 0.01), " вызовов ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " память ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576, " МБ"); w.queue_free(); await process_frame
	quit()
