extends SceneTree
# -- ПАПКА : Мясник и позы зверей крупно
func _init() -> void: run.call_deferred()
func run() -> void:
	var out := OS.get_cmdline_user_args()[0]; root.size = Vector2i(620, 760); load("res://scripts/gfx.gd").start(); var w := Node3D.new(); root.add_child(w); var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color("39405e"); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color("8a90b8"); e.environment.ambient_light_energy = 0.7; e.environment.tonemap_mode = Environment.TONE_MAPPER_AGX; e.environment.ssao_enabled = true; w.add_child(e)
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-0.8, 2.6, 0); l.light_energy = 1.8; l.shadow_enabled = true; w.add_child(l); var c := Camera3D.new(); c.fov = 32; w.add_child(c); var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(60, 60); fl.mesh = pm; var fm := StandardMaterial3D.new(); fm.albedo_color = Color("4a5648"); fl.material_override = fm; w.add_child(fl)
	var i := 0
	for q: Array in [["стоит", 0.0, 0.5, 0.0], ["стоит", 0.0, 2.6, 0.0], ["идёт", 3.2, 1.5, 0.35], ["бежит", 5.0, 1.2, 0.2], ["бежит", 5.0, 0.6, 0.35], ["замах", 0.0, 0.8, 0.22], ["удар", 0.0, 0.8, 0.40], ["несёт", 4.4, 0.6, 0.3], ["lift", 0.0, 1.2, 0.5], ["smash", 0.0, 0.9, 0.25], ["stun", 0.0, 0.5, 0.6], ["dash", 8.0, 1.2, 0.3], ["лицо", 0.0, 0.35, 0.0]]:
		var b: Butcher = load("res://scripts/slasher/butcher.gd").new(); w.add_child(b); b.speed = q[1]; b.carry = q[0] == "несёт"; b.rage = 0.6; var a := float(q[2]); c.position = Vector3(sin(a) * 4.4, 1.5, -cos(a) * 4.4); c.look_at(Vector3(0, 0.98, 0)); if q[0] == "лицо": c.position = Vector3(0.45, 1.66, -1.45); c.look_at(Vector3(0, 1.52, 0))
		b._process(0.3); for f in 20: b._process(0.05)
		if q[0] in ["замах", "удар"]: b.chop(0.26)
		elif not q[0] in ["стоит", "идёт", "бежит", "несёт", "лицо"]: b.act(q[0], 1.2)
		var t := 0.0; while t < q[3]: b._process(0.016); t += 0.016
		b.set_process(false); if b.carry: var v: Node3D = load("res://scripts/animal.gd").make("pig"); w.add_child(v); v.position = Vector3(-0.42, 1.18, 0.10); v.rotation.y = PI / 2 + 0.3; v.force = "slung"; v.name = "V"
		for f in 12: await process_frame
		root.get_texture().get_image().save_jpg("%s/b_%02d.jpg" % [out, i], 0.93); i += 1; w.remove_child(b); b.queue_free(); if w.has_node("V"): w.get_node("V").free()
	quit()
