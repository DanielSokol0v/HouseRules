extends SceneTree
# значки предметов гонки и снимки трасс для меню -> art/icons. godot --path . -s tools/icons.gd
func _init() -> void: run.call_deferred()
func run() -> void:
	DirAccess.make_dir_recursive_absolute("res://art/icons"); load("res://scripts/gfx.gd").start(); await process_frame; load("res://scripts/gfx.gd").film.set_shader_parameter("off", 1.0); var K := load("res://scripts/kit.gd"); var IT = load("res://scripts/race/items.gd"); var v := SubViewport.new(); v.size = Vector2i(192, 192); v.transparent_bg = true; v.own_world_3d = true; v.msaa_3d = Viewport.MSAA_4X; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(v)
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color("b0b0d8"); e.environment.ambient_light_energy = 0.9; v.add_child(e); var l := DirectionalLight3D.new(); l.rotation = Vector3(-0.7, 0.5, 0); l.light_energy = 1.5; v.add_child(l); var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = 1.27; c.position = Vector3(0, 0, 6); v.add_child(c)
	for n: String in IT.DB:
		var m: Node3D; if n == "hand": m = MeshInstance3D.new(); m.mesh = load("res://art/hand_open.res"); m.material_override = K.mat("jgreen", false, false)
		elif n == "wisp": m = MeshInstance3D.new(); m.mesh = load("res://scripts/race/race_place.gd").wisp()
		else: m = K.model("it_" + n, false, false)
		var b: AABB = m.mesh.get_aabb(); var h := Node3D.new(); h.rotation = Vector3(-0.28, PI - 0.45, 0) if n != "hand" else Vector3(-PI / 2 + 0.3, 0, 0); h.scale = Vector3.ONE / maxf(b.size.x, maxf(b.size.y, b.size.z * 0.85)); if n == "skull3": h.scale *= 0.72
		if n == "bat":
			for s in [-1, 1]: var w: Node3D = K.model("it_batw", false, false); w.scale = Vector3(s, 1, 1) * 0.72; w.position = Vector3(s * 0.12, 0.02, 0.02); m.add_child(w)
			h.scale *= 0.58; var gl := OmniLight3D.new(); gl.name = "gl"; gl.position = Vector3(0, 0.6, 2.0); gl.light_energy = 3.0; gl.omni_range = 6.0; v.add_child(gl); get_root().set_meta("gl", gl)
		if n == "slime": h.rotation.x = -0.6
		v.add_child(h); h.add_child(m); m.position = -b.get_center(); for f in 4: await process_frame
		v.get_texture().get_image().save_png("res://art/icons/it_%s.png" % n); h.queue_free(); if root.has_meta("gl"): root.get_meta("gl").queue_free(); root.remove_meta("gl")
	var RP = load("res://scripts/race/race_place.gd"); var P = RP.create(); root.add_child(P); var we := WorldEnvironment.new(); we.environment = P.env; root.add_child(we); var cam := Camera3D.new(); cam.fov = 75; cam.far = 700; root.add_child(cam); cam.current = true; root.size = Vector2i(960, 540)
	for m: String in RP.MAPS + RP.SLED:
		P.load_map(m); var s: float = P.track.length * {"grave": 0.93, "swamp": 0.955, "kitchen": 0.985, "carnival": 0.285, "moon": 0.10, "mad": 0.1, "frost": 0.86, "yule": 0.06, "glacier": 0.16}[m]; var o = P.track.spot(0, s); cam.position = o.p + o.u * 5.0; cam.look_at(P.track.spot(0, s + 26.0).p + Vector3(0, 2, 0)); for f in 12: await process_frame
		var im := root.get_texture().get_image(); im.resize(384, 216, Image.INTERPOLATE_LANCZOS); im.save_png("res://art/icons/map_%s.png" % m)
	quit()
