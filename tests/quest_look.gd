extends Node
# куклы и вещи на картинке: -- quest_look OUT.jpg поворот [поза время] имя…  имя куклы или c_модели с @
func run() -> void:
	var a := OS.get_cmdline_user_args(); var root := get_tree().root; root.size = Vector2i(1920, 1080); Gfx.start(); var w := Node3D.new(); root.add_child(w); var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color("5a5470"); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color("8a86a8"); e.environment.ambient_light_energy = 0.7; e.environment.tonemap_mode = Environment.TONE_MAPPER_AGX; e.environment.tonemap_exposure = 1.3; w.add_child(e)
	Kit.surround(Color("7a78c0"), Color("e0905a"), Vector3(0.5, 0.6, -0.5).normalized()); var l := DirectionalLight3D.new(); l.rotation = Vector3(-0.8, PI + 0.6, 0); l.light_color = Color("ffe0b8"); l.light_energy = 1.7; l.shadow_enabled = true; w.add_child(l); var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(60, 60); fl.mesh = pm; var fm := StandardMaterial3D.new(); fm.albedo_color = Color("6a6078"); fl.material_override = fm; w.add_child(fl)
	var L := a.slice(5); var n := L.size(); var c := Camera3D.new(); w.add_child(c); var x := 0.0; var big := 0.5 if L[0].begins_with("@i_") else 0.6; var it: Array = []
	for s: String in L:
		var o: Node3D
		if s[0] == "@": o = Kit.kart("c_" + s.substr(1)); var b := (o as MeshInstance3D).mesh.get_aabb(); w.add_child(o); var lift := -b.position.y if s.begins_with("@i_") else 0.0; o.position.y = lift; it.append([o, maxf(b.size.x, b.size.z) * 1.05, b.end.y + lift])
		else: o = Puppet.make(s); w.add_child(o); it.append([o, 1.15 * (2.3 if Puppet.parts_of(s).get("big", false) else 1.0), Puppet.parts_of(s).tall]); if a[3] != "-": (o as Puppet).play(a[3]); (o as Puppet).at = float(a[4])
		big = maxf(big, it[-1][2])
	var W := 0.0; for q: Array in it: W += q[1]
	x = W / 2; for q: Array in it: x -= q[1] / 2; q[0].position.x = x; x -= q[1] / 2; q[0].rotation.y = float(a[2])
	c.fov = 26; var ds := maxf(W / 2.0 / tan(deg_to_rad(13)) / 1.72, big * 1.35 / 2.0 / tan(deg_to_rad(13))); c.position = Vector3(0, big * 0.5 + ds * 0.18, -ds); c.look_at(Vector3(0, big * 0.45, 0))
	for i in 30: await get_tree().process_frame
	if a[3] != "-": for q: Array in it: if q[0] is Puppet: q[0].play(a[3]); q[0].at = float(a[4]); q[0].set_process(false); q[0].set_process(true)
	for i in 2: await get_tree().process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg(a[1], 0.9)
