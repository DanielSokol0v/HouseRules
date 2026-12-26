extends SceneTree
# снимки зверей и клоуна для портретов в холле: art_src/tex/_p0..7.png, дальше их превращает в картины art_src/portraits.py
func _init() -> void: run.call_deferred()
func run() -> void:
	root.size = Vector2i(512, 512); var w := Node3D.new(); root.add_child(w); var we := WorldEnvironment.new(); var e := Environment.new(); we.environment = e; w.add_child(we); e.background_mode = Environment.BG_COLOR; e.background_color = Color("2a1a14"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("7a5a48"); e.ambient_light_energy = 0.5; e.tonemap_mode = Environment.TONE_MAPPER_AGX
	var l := SpotLight3D.new(); w.add_child(l); l.position = Vector3(-1.4, 2.0, -1.8); l.look_at(Vector3(0, 0.7, 0)); l.light_color = Color("ffd09a"); l.light_energy = 7.0; l.spot_range = 8; l.spot_angle = 40; l.shadow_enabled = true
	var c := Camera3D.new(); w.add_child(c); c.fov = 26; c.position = Vector3(0, 0.78, -2.15); c.look_at(Vector3(0, 0.74, 0)); c.current = true; var i := 0
	for k: String in ["clown", "rat", "tiger", "rabbit", "dragon", "goat", "pig", "rooster"]:
		var n: Node3D
		if k == "clown": n = Clown.new(); w.add_child(n); n.pose = "float"; n.look_at_pos = Vector3(0.4, 1.0, -3); c.position = Vector3(0, 0.96, -2.7); c.look_at(Vector3(0, 0.90, 0))
		else: n = Animal.make(k); w.add_child(n); c.position = Vector3(0, 0.80, -2.1); c.look_at(Vector3(0, 0.76, 0)); (n as Animal).look = Vector2([0.35, -0.3][i % 2], 0.0)
		n.rotation.y = [0.25, -0.35][i % 2]
		for q in 30: await process_frame
		root.get_texture().get_image().save_png("res://art_src/tex/_p%d.png" % i); i += 1; n.free()
	quit()
