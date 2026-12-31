extends Node
# виды арены: go.gd -- wild_view OUT.jpg карта "x,y,z,tx,ty,tz;…"
func run() -> void:
	var a := OS.get_cmdline_user_args(); var L: Array = Array(a[3].split(";")).map(func(s: String) -> Array: return Array(s.split(",")).map(func(v: String) -> float: return float(v)))
	var W := 960; var H := 540; get_window().size = Vector2i(W, H); var maps := a[2].split(","); var o := Image.create(W * 2, H * ceili(maps.size() * L.size() / 2.0), false, Image.FORMAT_RGB8); var n := 0; RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	for m in maps:
		var p: WildPlace = CasinoPlace.create(m) if m == "liner" else QuizPlace.create(m) if m == "studio" else WildPlace.create(m); add_child(p); var w := WorldEnvironment.new(); w.environment = p.env; add_child(w); var c := Camera3D.new(); c.fov = 70; c.far = 600; add_child(c); c.current = true
		for q: Array in L:
			c.position = Vector3(q[0], q[1], q[2]); c.look_at(Vector3(q[3], q[4], q[5]))
			for k in 60: await get_tree().process_frame; p.turn(k * 0.05 + 2.0, 0.05)
			var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.resize(W, H); o.blit_rect(im, Rect2i(0, 0, W, H), Vector2i(n % 2 * W, n / 2 * H)); n += 1; print("вид ", m, " мс ", snappedf(RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()), 0.01), " вызовов ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		p.queue_free(); w.queue_free(); c.queue_free(); await get_tree().process_frame
	o.save_jpg(a[1], 0.88); get_tree().quit()
