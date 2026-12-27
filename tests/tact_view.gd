extends Node
# виды карт «ТАКТИКИ»: go.gd -- tact_view OUT.jpg карта [x,y,z,tx,ty,tz;…]
func run() -> void:
	var a := OS.get_cmdline_user_args(); var p := TactPlace.create(a[2]); add_child(p); var w := WorldEnvironment.new(); w.environment = p.env; add_child(w); var L: Array = p.info.looks
	if a.size() > 3: L = Array(a[3].split(";")).map(func(s: String) -> Array: return Array(s.split(",")).map(func(v: String) -> float: return float(v)))
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true); var n := L.size(); var W := 800; var H := 450; get_window().size = Vector2i(W, H); var c := Camera3D.new(); c.fov = 70; add_child(c); c.current = true; var o := Image.create(W * 2, H * int(ceil(n / 2.0)), false, Image.FORMAT_RGB8)
	for i in n:
		var q: Array = L[i]; c.position = Vector3(q[0], q[1], q[2]); c.look_at(Vector3(q[3], q[4], q[5])); for k in 25: await get_tree().process_frame
		var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.resize(W, H); o.blit_rect(im, Rect2i(0, 0, W, H), Vector2i(i % 2 * W, i / 2 * H)); print("вид ", i, " кадр мс ", snappedf(RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()), 0.01), " цп ", snappedf(RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid()), 0.01), " вызовов ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " треуг ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	o.save_jpg(a[1], 0.9); get_tree().quit()
