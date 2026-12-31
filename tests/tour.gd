extends Node
# обход карты шутера: go.gd -- tour OUT.jpg карта номер_листа. 12 видов на листе, точки равномерно по карте
func run() -> void:
	var a := OS.get_cmdline_user_args(); get_window().size = Vector2i(800, 450); var p := TactPlace.create(a[2]); add_child(p); var we := WorldEnvironment.new(); we.environment = p.env; add_child(we); var c := Camera3D.new(); c.fov = 75; add_child(c); c.make_current(); var g := p.graph(); var pts: Array = []; var sp := get_viewport().world_3d.direct_space_state
	for i in g.get_point_ids(): var q := g.get_point_position(i); if pts.all(func(w: Vector3) -> bool: return w.distance_to(q) > 7.0): pts.append(q)
	for i in 8: await get_tree().physics_frame
	var o := Image.create(2400, 1800, false, Image.FORMAT_RGB8); var k := int(a[3]) * 12; print("ТОЧЕК ", pts.size())
	for i in 12:
		if k + i >= pts.size(): break
		var e: Vector3 = pts[k + i] + Vector3(0, 1.6, 0); var best := 0.0; var dir := Vector3.FORWARD
		for z in 16:   # смотрим туда, где дальше видно, но не до конца улицы
			var d := Vector3.FORWARD.rotated(Vector3.UP, z * TAU / 16); var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(e, e + d * 14.0)); var l: float = 14.0 if h.is_empty() else e.distance_to(h.position); l = 6.0 if h.is_empty() else l
			if l > best: best = l; dir = d
		c.position = e; c.look_at(e + dir + Vector3(0, 0.04, 0)); for z in 6: await get_tree().process_frame
		await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); o.blit_rect(im, Rect2i(0, 0, 800, 450), Vector2i(i % 3 * 800, i / 3 * 450)); print("  ", i, " ", e.snappedf(0.1), " ", dir.snappedf(0.01))
	o.save_jpg(a[1], 0.88)
