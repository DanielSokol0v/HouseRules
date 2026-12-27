extends Node
# бойцы «Тактики» рядком: go.gd -- tact_look OUT.jpg [спиной 0/1] [движение:сек] [ствол,ствол…] [глазами]
func run() -> void:
	var a := OS.get_cmdline_user_args(); var back := a.size() > 2 and a[2] == "1"; var mv: PackedStringArray = (a[3] if a.size() > 3 else ":0").split(":"); var guns: Array = Array(a[4].split(",")) if a.size() > 4 and a[4] != "" else ["thunder", "wasp", "verdict", "guard", "grump", "sledge"]; var fp := a.size() > 5
	var root := Node3D.new(); add_child(root); var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color("5a5668"); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color("a8a4c0"); e.environment.ambient_light_energy = 0.7; e.environment.tonemap_mode = Environment.TONE_MAPPER_AGX; e.environment.ssao_enabled = true; root.add_child(e); Kit.surround(Color("8090b0"), Color("c0a890"), Vector3(0.4, 0.8, 0.5))
	var s := DirectionalLight3D.new(); s.rotation = Vector3(-0.8, PI - 0.6, 0); s.light_energy = 2.0; s.light_color = Color("ffe8c8"); s.shadow_enabled = true; root.add_child(s); var K := ["fox", "ox", "tiger", "cat", "pig", "dog"]; var rs: Array[GunRig] = []; var an: Array[Animal] = []
	for i in 6:
		var b := Animal.make(K[i] if K[i] in Animal.KINDS else Animal.KINDS[i]); root.add_child(b); b.position = Vector3((i % 3 - 1) * 1.1, 0, -4.0 * int(i / 3)) if not fp else Vector3(i * 6.0, 0, 0); b.rotation.y = -1.2 if back else 0.35; FightRig.soft(b); var r := GunRig.new(); r.outfit(b, i / 3, i % 3); r.hold(b, guns[i % guns.size()]); r.on = true; rs.append(r); an.append(b)
	if fp:
		var W := 640; var H := 360; get_window().size = Vector2i(W * 3, H * 2)
		for i in 6:
			var vc := SubViewportContainer.new(); vc.position = Vector2(i % 3 * W, i / 3 * H); add_child(vc); var vp := SubViewport.new(); vp.size = Vector2i(W, H); vp.world_3d = get_viewport().world_3d; vc.add_child(vp); var c := Camera3D.new(); c.fov = 82; c.position = Vector3(i * 6.0, 0.84, 0); c.rotation.y = 0.35; c.near = 0.03; vp.add_child(c); c.current = true
			var r := rs[i]; r.fp = true; r.shown = true; an[i].first_person = true; r.eyes = GunHands.new(an[i], r); c.add_child(r.eyes); an[i].rotation.y = 0.35; if mv[0] == "aim": r.aim = true
	else:
		get_window().size = Vector2i(1500, 1400); var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = 2.9; c.position = Vector3(0, 3.2, -12); root.add_child(c); c.look_at(Vector3(0, 1.3, 0)); c.current = true
		for i in 6: if i >= 3: an[i].position = Vector3((i % 3 - 1) * 1.1, 1.45, 0)
	for i in 100: await get_tree().process_frame
	if mv[0] != "" and mv[0] != "aim": for r in rs: r.act(mv[0], 1.6)
	var t0 := Time.get_ticks_msec(); while Time.get_ticks_msec() - t0 < float(mv[1]) * 1000.0: await get_tree().process_frame
	for i in 3: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_jpg(a[1], 0.9); get_tree().quit()
