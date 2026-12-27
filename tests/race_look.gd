extends Node
# снимки трассы глазами гонщика: -- race_look ПАПКА карта сколько [от до] [высота]
func run() -> void:
	var a := OS.get_cmdline_user_args(); Gfx.high = true; var p := RacePlace.create(); add_child(p); p.load_map(a[2]); var we := WorldEnvironment.new(); we.environment = p.env; if we.get_parent() == null: add_child(we)
	var c := Camera3D.new(); c.fov = 74; c.far = 700; c.cull_mask = 0xFFFFF; add_child(c); c.make_current(); var n := int(a[3]); var L := p.track.length; var s0 := float(a[4]) * L if a.size() > 5 else 0.0; var s1 := float(a[5]) * L if a.size() > 5 else L; var hh := float(a[6]) if a.size() > 6 else 2.3
	DirAccess.make_dir_recursive_absolute(a[1]); for i in 12: await get_tree().process_frame
	for i in n:
		var s := lerpf(s0, s1, i / float(n)); var o := p.track.spot(0, s); var q := p.track.spot(0, s + 9.0); c.position = o.p + o.u * hh; c.look_at(q.p + Vector3(0, 1.0 if hh < 4.0 else 0.0, 0)); p.dust_at(c.position)
		for k in 5: await get_tree().process_frame
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/h_%02d.png" % [a[1], i])
	if a[2] == "kitchen" and a.size() > 7 and a[7] == "giant":   # великан в разные мгновения удара
		p.clock = 0.0; p.giant.eyes_to = Vector3(60, 27, -50)
		for k in 6:
			for j in 45: await get_tree().process_frame
			c.position = [Vector3(96, 40, -50), Vector3(60, 34, -40), Vector3(30, 29, -62)][k % 3]; c.look_at(Vector3(60, 52, -100) if k % 3 < 2 else Vector3(60, 30, -75)); for j in 3: await get_tree().process_frame
			await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/z_%02d.png" % [a[1], k])
