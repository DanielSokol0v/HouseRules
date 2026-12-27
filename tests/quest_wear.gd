extends Node
# одежда «Приключения» на всех зверях: -- quest_wear OUT.jpg поворот скорость ряды: зверь,зверь профессия,профессия [броня]
func run() -> void:
	var a := OS.get_cmdline_user_args(); var root := get_tree().root; root.size = Vector2i(1920, 1200); root.content_scale_size = Vector2i(1920, 1200); Gfx.start(); var w := Node3D.new(); root.add_child(w); var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color("5a5470"); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color("8a86a8"); e.environment.ambient_light_energy = 0.8; e.environment.tonemap_mode = Environment.TONE_MAPPER_AGX; e.environment.tonemap_exposure = 1.3; w.add_child(e)
	Kit.surround(Color("7a78c0"), Color("e0905a"), Vector3(0.5, 0.6, -0.5).normalized()); var l := DirectionalLight3D.new(); l.rotation = Vector3(-0.8, PI + 0.6, 0); l.light_color = Color("ffe0b8"); l.light_energy = 1.7; w.add_child(l)
	var K: PackedStringArray = a[4].split(","); var Q: PackedStringArray = a[5].split(","); if a[4] == "all": K = PackedStringArray(Animal.KINDS)
	if a[5] == "all": Q = PackedStringArray(Tale.CLASSES.keys())
	var st := Stage.new(); var all: Array = []
	for i in K.size(): for j in Q.size():
		var n := Animal.make(K[i]); w.add_child(n); n.position = Vector3(-(i - (K.size() - 1) / 2.0) * 0.95, -j * 1.42, 0); n.rotation.y = float(a[2]); n.speed = float(a[3]); all.append([n, Q[j]])
	for i in 3: await get_tree().process_frame
	for q: Array in all: Stage.wield(Stage.outfit(st, q[0], q[1], a[6].replace("-", "") if a.size() > 6 else ""), a.size() > 7)
	var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; root.mesh_lod_threshold = 0.0; w.add_child(c); c.size = maxf(Q.size() * 1.42, K.size() * 0.95 / 1.6) + 0.1; c.position = Vector3(0, -(Q.size() - 1) * 0.71 + 0.70, -8); c.look_at(c.position + Vector3(0, 0, 1)); c.current = true
	for i in 40: await get_tree().process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg(a[1], 0.92)
