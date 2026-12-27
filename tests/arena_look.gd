extends Node
# виды карты с разных точек и проверка дорог ботов: go.gd -- arena_look ПАПКА карта
func run() -> void:
	var a := OS.get_cmdline_user_args(); var root := get_tree().root; root.size = Vector2i(1280, 720); Gfx.start(); var m := int(a[2]); var p := ArenaPlace.create(); p.map = m; root.add_child(p); var e := WorldEnvironment.new(); e.environment = p.env; root.add_child(e)
	var c := Camera3D.new(); c.fov = 75; root.add_child(c); c.current = true; for i in 30: await get_tree().process_frame
	var V: Array = [[Vector3(13, 9.5, 13), Vector3(0, 0, 0)], [Vector3(0, 1.6, 9), Vector3(0, 2.0, -10)], [Vector3(-12.6, 2.6, 6), Vector3(4, 0.6, -6)], [Vector3(-9, 1.0, -12), Vector3(8, 1.2, -4)], [Vector3(12.2, 3.9, -3), Vector3(-8, 1, 6)], [Vector3(3, 1.5, 3), Vector3(-9, 2.5, 9)], [Vector3(12, 1.2, 13.4), Vector3(12.4, 3.0, 0)], [Vector3(-14, 6.5, 0), Vector3(6, 0, 0)], [Vector3(5, 1.2, -9.0), Vector3(13, 1.8, 4)]]
	p.clock = 6.2
	for i in V.size():
		c.look_at_from_position(V[i][0], V[i][1]); for q in 25: await get_tree().process_frame
		await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/a%d.png" % [a[1], i])
	await get_tree().physics_frame; var t0 := Time.get_ticks_msec(); p.near(Vector3.ZERO); print("сетка мс ", Time.get_ticks_msec() - t0, " многоугольников ", p._nreg.navigation_mesh.get_polygon_count()); await get_tree().physics_frame; await get_tree().physics_frame
	var S := ArenaMaps.spots(m); var bad := 0
	for i in S.size():
		for j in S.size():
			var w := p.path(S[i], S[j]); if w.is_empty() or w[-1].distance_to(S[j]) > 0.8: bad += 1; print("НЕТ ДОРОГИ ", S[i], " -> ", S[j], " конец ", w[-1] if w else null)
	print("дорог нет: ", bad, "; прямая ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " треуг., вызовов ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
