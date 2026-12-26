extends SceneTree
# показ всех зверей: -- ФАЙЛ.png настроение [скорость] [угол]
func _init() -> void: run.call_deferred()
func run() -> void:
	var a := OS.get_cmdline_user_args(); root.size = Vector2i(1800, 1000); root.content_scale_size = Vector2i(1800, 1000); var w := Node3D.new(); root.add_child(w)
	var env := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("2a3350"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("8890c0"); e.ambient_light_energy = 0.7; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.environment = e; w.add_child(env)
	var s := DirectionalLight3D.new(); s.rotation = Vector3(-0.8, 2.6, 0); s.light_energy = 1.5; s.light_color = Color("ffe2b8"); s.shadow_enabled = true; w.add_child(s)
	var fl := MeshInstance3D.new(); fl.mesh = PlaneMesh.new(); fl.mesh.size = Vector2(20, 20); var fm := StandardMaterial3D.new(); fm.albedo_color = Color("5a5f80"); fl.material_override = fm; w.add_child(fl)
	for i in 12:
		var n := Animal.make(Animal.KINDS[i]); w.add_child(n); n.position = Vector3((i % 6 - 2.5) * 0.98, 0, 1.6 * (i / 6) - 0.4); n.position.y = 0.0 if i > 5 else 0.0; n.rotation.y = float(a[3]) if a.size() > 3 else 0.0; n.mood = a[1]; n.speed = float(a[2]) if a.size() > 2 else 0.0
		if i > 5: n.position.z = -1.5; n.position.x *= 1.0
		else: n.position.z = 0.6; n.position.y = 1.35
	var c := Camera3D.new(); c.fov = 40; w.add_child(c); c.position = Vector3(0, 1.5, -6.6); c.look_at(Vector3(0, 1.18, 0)); c.current = true
	for i in 45: await process_frame
	root.get_texture().get_image().save_png(a[0]); print("готово"); quit()
