extends Node
# -- ПАПКА кто,кто : маньяки в позах, каждый одним листом 5 на 2; vm: от первого лица
func run() -> void:
	var a_ := OS.get_cmdline_user_args().slice(1); var out := a_[0]; var root := get_tree().root; root.size = Vector2i(400, 500); load("res://scripts/gfx.gd").start(); var w := Node3D.new(); root.add_child(w); var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color("39405e"); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color("8a90b8"); e.environment.ambient_light_energy = 0.7; e.environment.tonemap_mode = Environment.TONE_MAPPER_AGX; e.environment.ssao_enabled = true; w.add_child(e)
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-0.8, 2.6, 0); l.light_energy = 1.8; l.shadow_enabled = true; w.add_child(l); var c := Camera3D.new(); c.fov = 34; w.add_child(c); var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(60, 60); fl.mesh = pm; var fm := StandardMaterial3D.new(); fm.albedo_color = Color("4a5648"); fl.material_override = fm; w.add_child(fl)
	var P := {"hunter": ["trap", "sniff"], "wraith": ["vanish", "phantom"], "brute": ["slam", "wall"], "ranger": ["mark", "load"], "butcher": ["rampage", "smash"]}; var B: GDScript = load("res://scripts/slasher/butcher.gd")
	for who: String in a_[1].split(","):
		var sheet := Image.create(2000, 1000, false, Image.FORMAT_RGB8); var i := 0; var vm := a_.size() > 2
		var L: Array = [["стоит", 0.0, 0.45, 0.0], ["стоит", 0.0, 2.7, 0.0], ["лицо", 0.0, 0.4, 0.0], ["идёт", 2.6, 1.3, 0.3], ["бежит", 5.0, 0.7, 0.25], ["замах", 0.0, 0.7, 0.22], ["удар", 0.0, 0.7, 0.40], [P[who][0], 0.0, 0.7, 0.75], [P[who][1], 0.0, 0.7, 0.55], ["aim" if who == "ranger" else "lift", 0.0, 1.0, 0.6]]
		for q: Array in L:
			var b: Node3D = B.born(who); w.add_child(b); b.speed = q[1]; b.rage = 0.4; var a := float(q[2]); c.position = Vector3(sin(a) * 4.9, 1.6, -cos(a) * 4.9); c.look_at(Vector3(0, 1.12, 0))
			if q[0] == "лицо": var hh: float = b.head_height() + 0.05; c.position = Vector3(0.55, hh + 0.05, -1.5); c.look_at(Vector3(0, hh, -0.05))
			if vm: c.position = Vector3(0, 1.6, 0); c.rotation = Vector3.ZERO; b.view(c); b.first_person = true
			if q[0] == "aim": b.aim = 1.0
			b._process(0.3); for f in 20: b._process(0.05)
			if q[0] in ["замах", "удар"]: b.chop(0.26)
			elif not q[0] in ["стоит", "идёт", "бежит", "лицо", "aim"]: b.act(q[0], 1.0)
			var t := 0.0; while t < q[3]: b._process(0.016); t += 0.016
			b.set_process(false); for f in 8: await get_tree().process_frame
			var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.resize(400, 500); sheet.blit_rect(im, Rect2i(0, 0, 400, 500), Vector2i((i % 5) * 400, (i / 5) * 500)); i += 1; w.remove_child(b); b.queue_free()
		sheet.save_jpg("%s/f_%s%s.jpg" % [out, who, "_vm" if vm else ""], 0.9)
