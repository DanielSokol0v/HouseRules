extends Node
# лагерь 1920x1080, 12 персонажей: сколько тратит видеокарта и процессор в разных местах. -- [low]
func run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Gfx.high = not "low" in OS.get_cmdline_user_args(); Gfx.apply(); get_tree().root.size = Vector2i(1920, 1080); if not Gfx.high: get_tree().root.scaling_3d_scale = 0.75
	RenderingServer.viewport_set_measure_render_time(get_tree().root.get_viewport_rid(), true); var p := CampPlace.new(); get_tree().root.add_child(p); var we := WorldEnvironment.new(); we.environment = p.env; get_tree().root.add_child(we); var c := Camera3D.new(); c.fov = 75; get_tree().root.add_child(c); c.current = true
	for i in 12: var a: Animal = Butcher.new() if i == 0 else Animal.make(Animal.KINDS[i]); p.add_child(a); a.position = Vector3(i % 4 * 1.2 - 2, 0.0, 4 + i / 4 * 1.2); a.speed = 3.0
	for q: Array in [["костёр", 0, 1.3, 10, 0, 1, 0], ["ворота", 1, 1.3, 46, 0, 1, 0], ["лес", -34, 1.3, 30, 0, 1, 0], ["причал", 3, 1.3, -30, 0, 1, 10], ["озеро", 9, 1.3, -14, 3, 0.5, -50], ["корпус", -20, 1.4, 12, -20, 1, -4], ["сверху", 0, 14, 30, 0, 0, 0]]:
		c.position = Vector3(q[1], q[2] + p.high(q[1], q[3]), q[3]); c.look_at(Vector3(q[4], q[5], q[6])); for i in 30: await get_tree().process_frame
		var g: Array[float] = []; var cp := 0.0
		for i in 120: await get_tree().process_frame; g.append(RenderingServer.viewport_get_measured_render_time_gpu(get_tree().root.get_viewport_rid())); cp += RenderingServer.viewport_get_measured_render_time_cpu(get_tree().root.get_viewport_rid())
		g.sort(); print("SPEED %-8s видеокарта %.2f мс (худшее %.2f), подготовка %.2f, вызовов %d, треугольников %dк" % [q[0], g[60], g[115], cp / 120, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
