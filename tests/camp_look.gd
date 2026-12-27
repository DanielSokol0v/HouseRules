extends SceneTree
# снимки лагеря: -- ПАПКА [x,y,z,tx,ty,tz ...]
func _init() -> void: run.call_deferred()
func run() -> void:
	var a := OS.get_cmdline_user_args(); root.size = Vector2i(1280, 720); load("res://scripts/gfx.gd").start(); var t0 := Time.get_ticks_msec(); var p = load("res://scripts/slasher/camp.gd").create(); root.add_child(p); print("СБОРКА мс ", Time.get_ticks_msec() - t0); var we := WorldEnvironment.new(); we.environment = p.env; root.add_child(we); var c := Camera3D.new(); c.fov = 75; c.far = 260; root.add_child(c); c.current = true
	var i := 0
	for q in a.slice(1):
		var v := q.split_floats(","); c.position = Vector3(v[0], v[1], v[2]); c.look_at(Vector3(v[3], v[4], v[5])); for f in 14: await process_frame
		var tm := 0.0; for f in 20: var t1 := Time.get_ticks_usec(); await process_frame; tm += Time.get_ticks_usec() - t1
		print(i, " кадр мс ", snappedf(tm / 20000.0, 0.1), " треуг ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " вызовов ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)); root.get_texture().get_image().save_jpg("%s/v%02d.jpg" % [a[0], i], 0.93); i += 1
	quit()
