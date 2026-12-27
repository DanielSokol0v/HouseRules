extends Node
# значки лавки «Тактики» -> art/tact/ic_*.png. godot --path . -s tests/go.gd -- tact_icons
func run() -> void:
	for k: String in Guns.ALL.keys() + ["vest", "helm", "kit"]:
		var gun := Guns.is_gun(k); var sz := Vector2i(312, 102) if gun else Vector2i(200, 120); var v := SubViewport.new(); v.size = sz * 3; v.transparent_bg = true; v.own_world_3d = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(v)
		var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(0, 0, 0, 0); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color("d8d4e8"); e.environment.ambient_light_energy = 1.3; v.add_child(e)
		for q: Array in [[Vector3(-0.8, 0.7, 0), Color("fff0d8"), 2.6], [Vector3(-0.3, -2.4, 0), Color("a0b0ff"), 1.4]]: var s := DirectionalLight3D.new(); s.rotation = q[0]; s.light_color = q[1]; s.light_energy = q[2]; v.add_child(s)
		var h := Node3D.new(); v.add_child(h); var m: Node3D = Kit.kart("c_t_chest3") if k == "vest" else Kit.kart("c_qhat_paladin") if k == "helm" else Kit.kart("c_keys") if k == "kit" else Guns.model(k); h.add_child(m)
		h.rotation = Vector3(0, PI / 2, 0) if gun or k == "knife" else Vector3(1.35 if k == "kit" else 0.15, PI - 0.5 if k != "kit" else 0.6, 0); await get_tree().process_frame
		var b := AABB(); var one := true; for g: Node in h.find_children("*", "VisualInstance3D", true, false) + ([m] if m is VisualInstance3D else []): var a: AABB = (g as Node3D).global_transform * (g as VisualInstance3D).get_aabb(); b = a if one else b.merge(a); one = false
		var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = maxf(b.size.y, b.size.x * sz.y / float(sz.x)) * 1.06; var o := b.get_center(); c.position = Vector3(o.x, o.y, 6); v.add_child(c); c.current = true; for i in 5: await get_tree().process_frame
		var im := v.get_texture().get_image(); im.resize(sz.x, sz.y, Image.INTERPOLATE_LANCZOS); im.save_png("res://art/tact/ic_%s.png" % k); v.queue_free()
	get_tree().quit()
