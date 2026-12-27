extends Node
func run() -> void:
	var out := OS.get_cmdline_user_args()[1]; get_tree().root.size = Vector2i(560, 760); Gfx.start(); var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color("5a6488"); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color("8a94c0"); e.environment.ambient_light_energy = 0.7; e.environment.tonemap_mode = Environment.TONE_MAPPER_AGX; e.environment.tonemap_exposure = 1.3; add_child(e)
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-0.8, 2.6, 0); l.light_energy = 2.2; l.shadow_enabled = true; add_child(l); var c := Camera3D.new(); c.fov = 36; add_child(c); var i := 0
	for q: Array in [["stand", 0.0, 0.3, 0.0], ["stand", 0.0, 2.7, 0.0], ["лицо", 0.0, 0.25, 0.0], ["walk", 1.8, 1.4, 0.0], ["hunt", 5.0, 1.0, 0.0], ["hunt", 5.0, 0.3, 0.0], ["grab", 0.0, 0.7, 0.0], ["scream", 0.0, 0.2, 0.0], ["search", 0.0, 0.5, 0.0], ["stand", 1.2, 1.5, 1.0]]:
		var b := Stalker.new(); add_child(b); b.speed = q[1]; b.stoop = q[3]; b.go("stand" if q[0] == "лицо" else q[0]); b.rage = 1.0 if q[0] == "hunt" else 0.0; var a := float(q[2]); c.position = Vector3(sin(a) * 4.6, 1.6, -cos(a) * 4.6); c.look_at(Vector3(0, 1.22, 0))
		if q[0] == "лицо": c.position = Vector3(0.35, 2.25, -1.1); c.look_at(Vector3(0, 2.12, 0))
		for f in 40: await get_tree().process_frame
		get_tree().root.get_texture().get_image().save_jpg("%s/n_%02d.jpg" % [out, i], 0.93); i += 1; b.queue_free(); await get_tree().process_frame
