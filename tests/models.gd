extends SceneTree
# -- ПАПКА имя[:высота глаз:поворот:масштаб отдаления] ...   каждая модель отдельной картинкой
func _init() -> void: run.call_deferred()
func run() -> void:
	var a := OS.get_cmdline_user_args(); root.size = Vector2i(800, 600); load("res://scripts/gfx.gd").start(); var w := Node3D.new(); root.add_child(w); var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color("2a2c44"); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color("9098c0"); e.environment.ambient_light_energy = 0.7; e.environment.tonemap_mode = Environment.TONE_MAPPER_AGX; e.environment.tonemap_exposure = 1.35; e.environment.glow_enabled = true; w.add_child(e)
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-0.8, 0.6, 0); l.light_energy = 1.7; l.shadow_enabled = true; w.add_child(l); var c := Camera3D.new(); c.fov = 40; w.add_child(c); var K := load("res://scripts/kit.gd")
	var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(60, 60); fl.mesh = pm; var fm := StandardMaterial3D.new(); fm.albedo_color = Color("4a5648"); fl.material_override = fm; w.add_child(fl)
	for q in a.slice(1):
		if not ResourceLoader.exists("res://art/%s.res" % q.get_slice(":", 0)): print("нет ", q); continue
		var z := q.split(":"); var o: MeshInstance3D = K.kart(z[0]); w.add_child(o); var b := o.mesh.get_aabb(); fl.position.y = minf(0.0, b.position.y) if b.position.y < -1.0 else 0.0; var r := b.size.length() * 0.5; var hi := float(z[1]) if z.size() > 1 else 0.35; var yaw := float(z[2]) if z.size() > 2 else 0.6; var k := float(z[3]) if z.size() > 3 else 1.0; c.position = b.get_center() + Vector3(sin(yaw) * cos(hi), sin(hi), cos(yaw) * cos(hi)) * r * 2.75 * k; c.look_at(b.get_center())
		for f in 5: await process_frame
		root.get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [a[0], z[0], z[2] if z.size() > 2 else "a"], 0.93); w.remove_child(o); o.queue_free()
	quit()
