extends Node
# все шесть наборов на одной картинке: -- arsenal OUT.jpg
func run() -> void:
	var a := OS.get_cmdline_user_args(); var root := get_tree().root; root.size = Vector2i(1920, 1080); Gfx.start(); var w := Node3D.new(); root.add_child(w); var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color("5a4a5c"); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color("d8d0e8"); e.environment.ambient_light_energy = 0.9; e.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC; w.add_child(e)
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-0.7, 0.5, 0); l.light_energy = 1.7; l.shadow_enabled = true; w.add_child(l); var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(40, 40); fl.mesh = pm; var fm := StandardMaterial3D.new(); fm.albedo_color = Color("6a5a48"); fl.material_override = fm; w.add_child(fl)
	var c := Camera3D.new(); c.fov = 24; w.add_child(c); c.position = Vector3(0, 1.3, -8.4); c.look_at(Vector3(0, 0.62, 0)); var kinds := ["tiger", "rabbit", "ox", "pig", "dog", "dragon"]
	var FROM := int(a[4]) if a.size() > 4 else 0
	for i in 6:
		if FROM + i >= Moves.SETS.size(): break
		var z := Animal.make(kinds[i]); w.add_child(z); z.position = Vector3(2.5 - i, 0, 0.0) * 1.02; z.rotation.y = 0.45 if a.size() < 3 else float(a[2]); var r := FightRig.new(); r.dress(z, Moves.SETS[FROM + i], i % 3); r.block = Moves.SETS[FROM + i] in ["great", "spear"]; r.aim = Moves.SETS[FROM + i] in Moves.GUN
		if a.size() > 3 and a[3] != "-": r.lose(z, ["r", "l", "p", "q", "t", "e"][i], false); if i % 2: r.lose(z, "l", false)
		var t := Label3D.new(); t.text = Moves.NAMES[Moves.SETS[FROM + i]]; t.font = UI.bold(850); t.font_size = 46; t.pixel_size = 0.0022; t.outline_size = 16; t.position = z.position + Vector3(0, 1.36, 0); t.rotation.y = PI; w.add_child(t)
	for i in 40: await get_tree().process_frame
	if a.size() > 3 and a[3] != "-": for z in w.get_children(): if z is Animal: for q in 5: z.rig.wound(z, z.global_position + Vector3(randf_range(-0.12, 0.12), randf_range(0.4, 1.0), 0), Vector3(randf_range(-0.3, 0.3), 0, 1), q > 2)
	for i in 5: await get_tree().process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg(a[1], 0.92)
