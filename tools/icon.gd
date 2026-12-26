extends SceneTree
# снимок клоуна для значка: art_src/tex/_icon.png -> art/icon.png, icon.ico (art_src/icon.py)
func _init() -> void: run.call_deferred()
func run() -> void:
	root.size = Vector2i(720, 720); var w := Node3D.new(); root.add_child(w); var we := WorldEnvironment.new(); var e := Environment.new(); we.environment = e; w.add_child(we); e.background_mode = Environment.BG_COLOR; e.background_color = Color("2a1758"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("a090d0"); e.ambient_light_energy = 0.7; e.tonemap_mode = Environment.TONE_MAPPER_AGX
	for q: Array in [[Vector3(-1.6, 2.2, -2.4), "ffe0b0", 4.5], [Vector3(1.8, 1.4, 1.4), "50ff9a", 14.0]]: var l := SpotLight3D.new(); w.add_child(l); l.position = q[0]; l.look_at(Vector3(0, 1.0, 0)); l.light_color = Color(q[1]); l.light_energy = q[2]; l.spot_range = 8; l.spot_angle = 45
	var c := Clown.new(); w.add_child(c); c.pose = "laugh"; c.look_at_pos = Vector3(0.1, 1.0, -4); c.rotation.y = 0.2; var m := Camera3D.new(); w.add_child(m); m.fov = 24; m.position = Vector3(0, 1.12, -2.55); m.look_at(Vector3(0, 1.10, 0)); m.current = true
	for q in 45: await process_frame
	root.get_texture().get_image().save_png("res://art_src/tex/_icon.png"); quit()
