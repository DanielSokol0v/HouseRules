extends Node
# модели рядком: -- kit_look OUT.jpg колонок поворот имя,имя…   (наклон камеры сверху)
func run() -> void:
	var a := OS.get_cmdline_user_args(); var L := a[4].split(","); var n := int(a[2]); var rows := ceili(L.size() / float(n)); get_window().size = Vector2i(n * 420, rows * 420); var e := WorldEnvironment.new(); e.environment = Environment.new(); var v := e.environment
	v.background_mode = Environment.BG_COLOR; v.background_color = Color("55506a"); v.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; v.ambient_light_color = Color("9a94c0"); v.ambient_light_energy = 0.8; v.tonemap_mode = Environment.TONE_MAPPER_AGX; v.tonemap_exposure = 1.3; v.ssao_enabled = true; v.glow_enabled = true; add_child(e); get_viewport().mesh_lod_threshold = 0.0
	Kit.surround(Color("8a86c8"), Color("3a3050"), Vector3(0.4, 0.6, -0.6).normalized()); var s := DirectionalLight3D.new(); s.rotation = Vector3(-0.8, PI - 0.7, 0); s.light_energy = 2.0; s.light_color = Color("ffe8c8"); s.shadow_enabled = true; add_child(s)
	var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = rows * 1.25; c.position = Vector3(0, 6.0, -20) ; add_child(c); c.look_at(Vector3.ZERO); c.make_current()
	for i in L.size():
		var m := Kit.kart(L[i]); var b := m.mesh.get_aabb(); var h := Node3D.new(); add_child(h); h.rotation.y = float(a[3]) + (PI if L[i].begins_with("p_") or L[i].begins_with("h_") else 0.0); h.scale = Vector3.ONE / b.size.length() * 1.55; h.position = Vector3(((n - 1) / 2.0 - i % n) * 1.25, 0, 0) + c.basis.y * ((rows - 1) / 2.0 - i / n) * 1.25; h.add_child(m); m.position = -b.get_center()
	for i in 30: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(a[1], 0.92)
