extends SceneTree
# картинки для колеса эмоций: art/emotes/*.png
func _init() -> void: run.call_deferred()
func run() -> void:
	DirAccess.make_dir_recursive_absolute("res://art/emotes"); var vp := SubViewport.new(); vp.size = Vector2i(256, 256); vp.transparent_bg = true; vp.own_world_3d = true; vp.msaa_3d = Viewport.MSAA_4X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(vp)
	var we := WorldEnvironment.new(); var e := Environment.new(); we.environment = e; vp.add_child(we); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("b0a8d0"); e.ambient_light_energy = 0.7
	var l := DirectionalLight3D.new(); vp.add_child(l); l.rotation = Vector3(-0.7, PI + 0.6, 0); l.light_color = Color("ffe8c8"); l.light_energy = 1.3
	var c := Camera3D.new(); vp.add_child(c); c.fov = 30; c.position = Vector3(0, 0.75, -2.75); c.look_at(Vector3(0, 0.66, 0)); c.current = true
	var k := ["dog", "rabbit", "tiger", "goat", "monkey", "rat"]; var i := 0
	for m: String in ["wave", "dance", "cheer", "cower", "point", "sit"]:
		var a := Animal.make(k[i]); vp.add_child(a); a.mood = m; a.rotation.y = 0.25 if m != "point" else 1.0; i += 1
		if m == "sit": a.position.y = 0.2
		for q in 50: await process_frame
		if a._blob: a._blob.visible = false
		vp.get_texture().get_image().save_png("res://art/emotes/%s.png" % m); a.free()
	quit()
