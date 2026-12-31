extends Node
# вид трассы сбоку и сверху: go.gd -- tun OUT.jpg карта s0,s1,… [вбок] [вверх]
func run() -> void:
	var a := OS.get_cmdline_user_args(); Gfx.high = true; get_window().size = Vector2i(800, 450); var p := RacePlace.create(); add_child(p); p.load_map(a[2]); var we := WorldEnvironment.new(); we.environment = p.env; add_child(we); var c := Camera3D.new(); c.fov = 70; c.far = 700; add_child(c); c.make_current(); var l := a[3].split(","); var o := Image.create(2400, 450 * ceili(l.size() / 3.0), false, Image.FORMAT_RGB8); var side := float(a[4]) if a.size() > 4 else 20.0; var up := float(a[5]) if a.size() > 5 else 10.0
	for i in l.size():
		var q := p.track.spot(0, float(l[i])); c.position = q.p + q.r * side + Vector3(0, up, 0) - q.t * (8.0 if absf(side) > 1.0 else 0.0); c.look_at(q.p + (q.t * 12.0 if absf(side) <= 1.0 else Vector3.UP * 2.0)); for k in 12: await get_tree().process_frame
		await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); o.blit_rect(im, Rect2i(0, 0, 800, 450), Vector2i(i % 3 * 800, i / 3 * 450))
	o.save_jpg(a[1], 0.88)
