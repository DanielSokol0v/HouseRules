extends Node
# снимки приёмов: -- fight_look ПАПКА оружие приём шагов [поворот камеры]
func run() -> void:
	var a := OS.get_cmdline_user_args(); var root := get_tree().root; root.size = Vector2i(480, 420); Gfx.start(); var w := Node3D.new(); root.add_child(w); var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color("6a6078"); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color("b0a8d0"); e.environment.ambient_light_energy = 0.8; e.environment.tonemap_mode = Environment.TONE_MAPPER_AGX; w.add_child(e)
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-0.8, 0.6, 0); l.light_energy = 1.8; l.shadow_enabled = true; w.add_child(l); var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(20, 20); fl.mesh = pm; var fm := StandardMaterial3D.new(); fm.albedo_color = Color("a08a68"); fl.material_override = fm; w.add_child(fl)
	var c := Camera3D.new(); c.fov = 26; w.add_child(c); var yaw := float(a[5]) if a.size() > 5 else 0.7; var out: Array[Image] = []
	for m: String in a[3].split(","):
		var z := Animal.make(["tiger", "rabbit", "pig", "ox"][Moves.SETS.find(a[2]) % 4]); w.add_child(z); var r := FightRig.new(); r.dress(z, a[2], Moves.SETS.find(a[2]) % 3); var n := int(a[4])
		c.position = Vector3(sin(yaw + PI) * 3.1, 1.25, cos(yaw + PI) * 3.1); c.look_at(Vector3(0, 0.55, 0)); z.set_process(false); for i in 30: z._process(0.016)
		if m == "guard": pass
		elif m == "block": r.block = true
		elif m == "aim": r.aim = true
		elif m == "walk": r.vel = Vector3(2.5, 0, 0)
		elif m == "run": r.vel = Vector3(0, 0, -5)
		else: r.play(m, 0.0, Vector3(0, 0, -1))
		var q := r.spec(); var ln: float = minf(q.get("d", 0.8), 1.5)
		for i in n:
			var st := int(ln / n / 0.008)
			for j in st: z._process(0.008)
			await get_tree().process_frame; await get_tree().process_frame; await RenderingServer.frame_post_draw; out.append(root.get_texture().get_image())
		z.queue_free()
	var n2 := int(a[4]); var im := Image.create(480 * n2, 420 * (out.size() / n2), false, Image.FORMAT_RGB8)
	for i in out.size(): out[i].convert(Image.FORMAT_RGB8); im.blit_rect(out[i], Rect2i(0, 0, 480, 420), Vector2i(i % n2 * 480, i / n2 * 420))
	im.save_jpg(a[1], 0.9)
