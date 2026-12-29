extends Node
# проверки патча 0.9.3: --p93=имя [--out=файл.jpg]
var a: Node
var p: PlayHall
var im: Image
var n := 0
const W := 640
const H := 360
func snap(cols := 3, rows := 4) -> void:
	if im == null: im = Image.create(W * cols, H * rows, false, Image.FORMAT_RGB8)
	await RenderingServer.frame_post_draw; var q := get_viewport().get_texture().get_image(); q.convert(Image.FORMAT_RGB8); q.resize(W, H, Image.INTERPOLATE_BILINEAR); im.blit_rect(q, Rect2i(0, 0, W, H), Vector2i(n % cols * W, n / cols % rows * H)); n += 1
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func save() -> void: im.save_jpg(a.arg("out"), 0.85); print("СНИМОК ", a.arg("out"))
func run() -> void:
	while a.get_parent().play == null: await get_tree().process_frame
	p = a.get_parent().play; await wait(2.0); await call(a.arg("p93")); print("П93 КОНЕЦ"); a._bye()
func guns() -> void:
	p.move_all("tact"); await wait(4.0); var g := p.tact; g._team.rpc_id(1, 0); await wait(0.3); g.opt = {"map": int(a.arg("map", "0")), "goal": 5, "fill": 2, "skill": 0}; g.pub.opt = g.opt; g.start(); await wait(4.5); g.brain.stop()
	while g.phase == "buy": g.left = minf(g.left, 0.2); await wait(0.1)
	g.S.open = 999.0; g.left = 999.0; p.me().bot = true; var me := p.me()
	for k: String in a.arg("list", "nut,sledge,wasp,organ,thunder,guard,needle,grump,verdict,grinder,knife,frag").split(","):
		var f: Dictionary = g.S.f[1]; g.left = 999.0
		if k in Guns.NADES: f.nades = [k]
		elif k != "knife": f.inv[Guns.slot(k)] = {"k": k, "mag": Guns.ALL[k].mag, "res": Guns.ALL[k].res}
		g._give(1); g._take(f, k); await wait(1.6); me.pitch = 0.0
		if a.has("aim"): g.me_.alt(); await wait(0.7)
		if a.has("shot"): g.me_.fire(); await wait(0.03)
		await snap(); g.me_.zoom = 0
	save()
func dup() -> void:
	p.move_all("tact"); await wait(4.0); var g := p.tact; g._team.rpc_id(1, 0); await wait(0.3); g.opt = {"map": 0, "goal": 5, "fill": 2, "skill": 0}; g.pub.opt = g.opt; g.start(); await wait(5.0); g.brain.stop()
	var f: Dictionary = g.S.f[1]; f.inv[1] = {"k": "thunder", "mag": 30, "res": 90}; g._give(1); g._take(f, "thunder"); await wait(1.5)
	var c := get_viewport().get_camera_3d()
	for n in get_tree().root.find_children("*", "MeshInstance3D", true, false):
		if n.is_visible_in_tree() and n.mesh and "g_" in n.mesh.resource_path: var o: Vector3 = c.global_transform.affine_inverse() * n.global_position; print("КОПИЯ ", n.mesh.resource_path, " ", o.snapped(Vector3.ONE * 0.01), " тень ", n.cast_shadow, " слои ", n.layers, " ", n.get_path())
func shop() -> void:   # лавка: разделы, цифры, метки точек
	p.move_all("tact"); await wait(4.0); var g := p.tact; await snap(2, 3); g._team.rpc_id(1, 0); await wait(0.3); g.opt = {"map": 0, "goal": 5, "fill": 2, "skill": 0}; g.pub.opt = g.opt; g.start(); await wait(4.5); g.brain.stop(); g.pub.cash[1] = 9000; g._push(12.0)
	g.ui.shop(); await wait(0.4); await snap(2, 3); g.ui._cat = 2; g.ui.refresh(true); await wait(0.3); await snap(2, 3)
	for n in [KEY_1]: var e := InputEventKey.new(); e.physical_keycode = n; e.pressed = true; print("КЛАВИША ", g.ui.keys(e))
	await wait(0.4); print("П93 куплено ", g.my.inv.get(1, {})); await snap(2, 3); g.ui.shop(); await wait(0.5); await snap(2, 3)
	while g.phase == "buy": g.left = 0.1; await wait(0.1)
	g.me_.fire(); await wait(1.0); await snap(2, 3); save()
func holes() -> void:   # что пробивается: лучи по картам
	p.move_all("tact"); await wait(4.0)
	for m: String in TactPlace.MAPS:
		var t0 := Time.get_ticks_msec(); p.tact.map().build(m); var ms := Time.get_ticks_msec() - t0; await get_tree().physics_frame; await get_tree().physics_frame
		var sp := p.get_world_3d().direct_space_state; var r := RandomNumberGenerator.new(); r.seed = 5; var b: Array = p.tact.map().info.box; var st := {}; var us := 0; var leak := 0
		for i in 3000:
			var nv: Array = p.tact.map().info.nav.pick_random(); var from := Vector3(nv[0], nv[1] + 0.84, nv[2]); var a := r.randf() * TAU; var d := Vector3(cos(a), r.randf_range(-0.1, 0.1), sin(a)).normalized(); var t1 := Time.get_ticks_usec(); var q := Guns.ray(sp, "thunder", from, d); us += Time.get_ticks_usec() - t1
			var kk := "" ; for w: Array in q[1]: kk += w[2] + ("'" if w[3] else "")
			st[kk] = st.get(kk, 0) + 1; var box := sp.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + d * 90, 1)); if box and q[0][-1][1].distance_to(from) > from.distance_to(box.position) + 4.0 and kk.count("'") == 0: leak += 1
		var ks: Array = st.keys(); ks.sort_custom(func(x: String, y: String) -> bool: return st[x] > st[y]); print("П93 ", m, " сборка ", ms, " мс, луч ", us / 3000, " мкс, дальше коробок без пробития ", leak, " | ", ks.slice(0, 9).map(func(k: String) -> String: return k + ":" + str(st[k])))
