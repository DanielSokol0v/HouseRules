extends Node
# весь арсенал одним листом: go.gd -- gun_look OUT.jpg [поворот] [имя,имя] [колонок]
func run() -> void:
	var a := OS.get_cmdline_user_args(); var out: String = a[1]; var yaw := float(a[2]) if a.size() > 2 else 0.0; var l: Array = Array(a[3].split(",")) if a.size() > 3 and a[3] != "" else Guns.ALL.keys(); var n := int(a[4]) if a.size() > 4 else 4
	var root := Node3D.new(); add_child(root); var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color("5a6270"); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color("b0b4c8"); e.environment.ambient_light_energy = 0.7; e.environment.tonemap_mode = Environment.TONE_MAPPER_AGX; e.environment.ssao_enabled = true; root.add_child(e); Kit.surround(Color("8090b0"), Color("c0a890"), Vector3(0.4, 0.8, 0.5))
	for q: Array in [[Vector3(-0.8, 0.7, 0), Color("ffe8c8"), 2.2], [Vector3(-0.3, -2.2, 0), Color("90a0ff"), 1.0]]: var s := DirectionalLight3D.new(); s.rotation = q[0]; s.light_color = q[1]; s.light_energy = q[2]; root.add_child(s)
	var rows := ceili(l.size() / float(n)); var w := 0.74; var h := 0.36
	for i in l.size():
		var g := Guns.model(l[i]); root.add_child(g); g.rotation = Vector3(0, -PI / 2 + yaw, 0); var big: bool = Guns.is_gun(l[i]) and Guns.slot(l[i]) == 1; g.scale = Vector3.ONE * (1.0 if big else 1.9); g.position = Vector3((i % n - (n - 1) * 0.5) * w - (0.13 if big else 0.08), ((rows - 1) * 0.5 - i / n) * h - 0.04, 0)
	var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.keep_aspect = Camera3D.KEEP_WIDTH; c.size = n * w; c.position = Vector3(0, 0, 3); root.add_child(c); c.current = true
	get_window().size = Vector2i(1800, int(1800.0 * rows * h / (n * w))); for i in 20: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_jpg(out, 0.92); get_tree().quit()
