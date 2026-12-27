extends Node
# виды мира: -- quest_land ПАПКА зерно сюжет вид…  вид: x,y,z,ax,ay,az[,погода] или номер плитки
func run() -> void:
	var a := OS.get_cmdline_user_args(); var root := get_tree().root; root.size = Vector2i(1920, 1080); Gfx.start(); var w := Node3D.new(); root.add_child(w); var p := QuestPlace.create(); var we := WorldEnvironment.new(); w.add_child(p); we.environment = p.env; w.add_child(we); var t0 := Time.get_ticks_msec(); p.build(int(a[2]), a[3]); print("SCRIPT-сборка мс ", Time.get_ticks_msec() - t0, " ", p.plan.tiles, " мест ", p.spots.size()); var c := Camera3D.new(); c.fov = 72; w.add_child(c); c.current = true; var i := 0
	var cl := Clown.new(); w.add_child(cl); cl.scale = Vector3.ONE * 95.0; cl.position = Vector3(0, -45, -190); cl.visible = OS.has_environment("CLOWN"); cl.rotation.y = PI
	for s: String in a.slice(4):
		var q := s.split(","); p.mood = "day"
		if q.size() == 1:
			if s == "deep": var D: Dictionary = p.plan.deeps[0]; c.look_at_from_position(D.start + Vector3(-5, 2.4, -5), D.start + Vector3(2, 0.8, 2))
			elif s.begins_with("r"): var D: Dictionary = p.plan.deeps.filter(func(x: Dictionary) -> bool: return x.main)[0]; var k: Vector2i = D.kind.keys()[int(s.substr(1))]; var o: Vector3 = D.at + Vector3(k.x, 0, k.y) * 16.0; print(D.kind[k]); c.look_at_from_position(o + Vector3(-5.0, 2.6, -5.0), o + Vector3(1.5, 0.7, 1.5))
			else: var h := p.on_land(Atlas.hub(int(s))); c.look_at_from_position(h + Vector3(3, 2.6, 13), h + Vector3(-1, 1.6, 0))
		else: c.look_at_from_position(Vector3(float(q[0]), float(q[1]), float(q[2])), Vector3(float(q[3]), float(q[4]), float(q[5]))); if q.size() > 6: p.mood = q[6]
		if p.realm: p.realm._air.clear(); p._mix = [float(p.mood == "night"), float(p.mood == "storm")]
		for f in (90 if p.mood != "day" else 40): await get_tree().process_frame
		await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%d.jpg" % [a[1], i], 0.9); print("SCRIPT ", i, " кадр мс ", snappedf(1000.0 / maxf(1.0, Engine.get_frames_per_second()), 0.1), " вызовов ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)); i += 1
