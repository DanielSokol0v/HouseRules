extends Node
# жители рядком: go.gd -- folks OUT.jpg поворот вид,вид…
func run() -> void:
	var a := OS.get_cmdline_user_args(); var L := a[3].split(","); get_window().size = Vector2i(L.size() * 260, 620); var e := WorldEnvironment.new(); e.environment = Environment.new(); var v := e.environment
	v.background_mode = Environment.BG_COLOR; v.background_color = Color("55506a"); v.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; v.ambient_light_color = Color("9a94c0"); v.ambient_light_energy = 0.8; v.tonemap_mode = Environment.TONE_MAPPER_AGX; v.tonemap_exposure = 1.3; v.glow_enabled = true; add_child(e)
	Kit.surround(Color("8a86c8"), Color("3a3050"), Vector3(0.4, 0.6, -0.6).normalized()); var s := DirectionalLight3D.new(); s.rotation = Vector3(-0.8, PI - 0.7, 0); s.light_energy = 2.0; s.light_color = Color("ffe8c8"); s.shadow_enabled = true; add_child(s)
	var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = 1.65; c.position = Vector3(0, 0.8, -8); add_child(c); c.look_at(Vector3(0, 0.62, 0)); c.make_current()
	for i in L.size(): var f := Folk.new(); f.kind = L[i]; f.position.x = ((L.size() - 1) / 2.0 - i) * 0.69; f.rotation.y = float(a[2]); add_child(f)
	for i in 30: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(a[1], 0.92)
