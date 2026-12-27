extends Node
# проверка «Дикой потасовки» изнутри игры: --wtry=moves (приёмы), games (все игры куклами; --wopt=игра,арена,причуда,куклы,секунд)
var g: Wild
var p: Player
var b: WildBody
func w(t: float) -> void: await get_tree().create_timer(t).timeout
func ok(n: String, v: bool, s := "") -> void: print("ПРОВЕРКА ", "ДА  " if v else "НЕТ ", n, " ", s)
func go(kind: String, opt: String) -> void:
	p = g.play.me(); p.bot = true; b = g.bodies[Net.me()]; await w(4.0); g.ui.panel = false; g.ui.refresh(true); await w(1.0); await call(kind, opt)
	print("ПРОВЕРКА КОНЕЦ"); get_tree().quit()
func face(v: Vector3) -> void: var e := v - p.position; p.yaw = atan2(-e.x, -e.z); p.pitch = 0.0; p.body.rotation.y = p.yaw
func clear() -> void: g._wipe_items(); g.S.spawn = 999.0
func doll() -> int:   # неподвижная кукла для битья
	g.pub.names = {-1: ["Кукла", "pig"]}; g.pub.bots = [-1]; g._push(); await w(0.3); g.brains[-1].set_physics_process(false); return -1
func put(id: int, o: Vector3, yaw := 0.0) -> void: g.bodies[id].fresh(); g.bodies[id].inv = 0.0; g.body(id).wish = Vector2.ZERO; g.body(id).place(o, yaw)
func moves(_o: String) -> void:
	if _o != "": g.set_opt("map", WildPlace.MAPS.find(_o)); await w(1.5)
	var m := g.map(); clear(); var z: int = await doll(); var q := g.body(z); var zb: WildBody = g.bodies[z]; var O := Vector3(0, 30.1, 0); var st := StaticBody3D.new(); var sh := CollisionShape3D.new(); sh.shape = BoxShape3D.new(); sh.shape.size = Vector3(16, 1, 10); st.add_child(sh); st.position = Vector3(0, 29.5, 0); m.add_child(st)
	put(1, O); put(z, O + Vector3(1.0, 0, 0)); await w(0.4); ok("стоим на полу", p.is_on_floor() and q.is_on_floor(), str(p.position)); face(q.position)
	b.punch(); await w(0.3); ok("удар лапой", zb.bal < 90.0 and q.position.x > O.x + 1.1, "равновесие %.0f, сдвиг %.2f" % [zb.bal, q.position.x - O.x - 1.0])
	await w(0.6); put(z, O + Vector3(1.0, 0, 0)); await w(0.2); face(q.position); b.shove(); await w(0.6); ok("толчок", q.position.x > O.x + 1.6, "%.2f м" % (q.position.x - O.x - 1.0))
	put(1, O - Vector3(3.5, 0, 0)); put(z, O + Vector3(0.8, 0, 0)); await w(0.3); face(q.position); p.dash_run = true; p.wish = Vector2(0, -1); await w(0.55); b.punch(); p.wish = Vector2.ZERO; await w(0.8); ok("ногами с разбега", zb.fly or zb.down > 0.0 or zb.bal < 70.0, "равн %.0f, место %s, я %s" % [zb.bal, q.position, p.position]); await w(2.6)
	put(1, O); put(z, O + Vector3(1.0, 0, 0)); await w(0.3); face(q.position); b.take(true); await w(0.4); ok("захват", b.holds().get("t", "") == "p" and zb.by == 1, "%.2f м" % p.position.distance_to(q.position)); b.lift(); await w(0.4); ok("поднял", q.position.y > O.y + 0.8, str(q.position)); b.throw(); await w(0.35); ok("бросок зверя", zb.fly, str(q.position)); await w(1.0); ok("лежит", zb.down > 0.0 or zb.fly); await w(2.2); ok("встал", zb.down <= 0.0 and not zb.fly, "%.0f" % zb.bal)
	put(1, O); put(z, O + Vector3(1.0, 0, 0)); await w(0.3); face(q.position); b.take(true); await w(0.3); for i in 9: zb.jump(); await w(0.08)
	ok("вырвался", zb.by == 0 and b.holds().is_empty()); b.take(false)
	for k: String in ["pillow", "mallet", "pipe", "crate", "rock", "snowb", "chair"]:
		clear(); put(1, O + Vector3(-1.4, 0, 0)); put(z, O + Vector3(2.2, 0, 0)); await w(0.3); var it := g.make(k, O + Vector3(-0.5, 0.6, 0)); await w(0.6); face(it.global_position); b.take(true); await w(0.35); var got := b.item() != null; var hy := it.global_position - p.position if is_instance_valid(it) else Vector3.ZERO
		face(q.position); p.pitch = 0.05; b.cd = 0.0; b.throw(); var mx := 0.0; for i in 50: await get_tree().physics_frame; mx = maxf(mx, q.velocity.length()); if k == "pipe" and i % 5 == 0 and is_instance_valid(it): print("ПРОВЕРКА путь %02d " % i, (it.global_position - O).snappedf(0.01), it.linear_velocity.snappedf(0.1))
		ok("бросок: " + k, got and mx > 1.4, "в лапах %s, толкнуло %.1f м/с, равновесие %.0f" % [hy.snappedf(0.01), mx, zb.bal]); await w(0.4)
	clear(); put(1, O); put(z, O + Vector3(1.3, 0, 0)); var ml := g.make("mallet", O + Vector3(0.1, 0.5, 0.5)); await w(0.5); face(ml.global_position); b.take(true); await w(0.3); face(q.position); b.cd = 0.0; b.punch(); await w(0.9); ok("молотом", zb.bal < 45.0 or zb.fly or zb.down > 0.0, "%.0f" % zb.bal)
	clear(); await w(2.0); put(1, O + Vector3(-3, 0, 0)); put(z, O + Vector3(2.0, 0, 0)); var bm := g.make("bomb", O + Vector3(1.0, 0.3, 0)); bm.fuse = 0.5; await w(0.75); ok("бомба", zb.fly or zb.down > 0.0, str(q.position)); await w(3.0)
	g.pub.bots = []; g._push(); put(1, O); await w(0.2)
	# край: шагнуть вниз и зацепиться
	var hang := false; var mant := false; put(1, Vector3(8.6, 29.4, 0)); p.yaw = PI / 2; p.velocity = Vector3.ZERO; p.wish = Vector2(0, -1); for i in 90: await get_tree().physics_frame; hang = hang or b.act in ["hang", "mantle"]; mant = mant or b.act == "mantle"; if p.position.y < 29.6 and not mant: p.wish = Vector2(0, -1)
	p.wish = Vector2.ZERO; ok("зацепился за край", hang, "%s" % p.position); ok("влез обратно", mant and p.position.y > 29.8, str(p.position))
	put(1, O + Vector3(-3.6, 0, 0)); await w(0.2); p.yaw = 0.0; p.dash_run = true; p.wish = Vector2(0, -1); await w(0.6); var x0 := p.position; b.duck = true; await w(0.12); var sl := b.act == "slide"; await w(0.8); b.duck = false; p.wish = Vector2.ZERO; ok("подкат", sl, "%.1f м" % p.position.distance_to(x0))
	put(1, Vector3(0, -3, 0)); p.position = Vector3(7.0, -4.0, 9.0); await w(1.5); ok("упал и вернулся", p.position.y > -1.0, str(p.position))
func games(o: String) -> void:
	var a := o.split(","); var ms := a[0].split("+") if a[0] != "all" else PackedStringArray(Wild.MODES); var mp := a[1].split("+") if a[1] != "all" else PackedStringArray(WildPlace.MAPS); var lim := float(a[4]) if a.size() > 4 else 60.0
	for m in ms: for k in mp:
		g.set_opt("mode", Wild.MODES.find(m)); g.set_opt("map", WildPlace.MAPS.find(k)); g.set_opt("mod", int(a[2]) if a[2] != "r" else randi() % Wild.MODS.size()); g.set_opt("bots", int(a[3])); await w(1.2); g.start(); await w(0.5); p.bot = true; g.ui.panel = false
		var br := WildBrain.new(); br.g = g; br.b = b; add_child(br); var t := 0.0; var outs := 0; var fr := Engine.get_process_frames(); var worst := 0.0
		while t < lim and g.phase in ["count", "go", "round"]:
			await w(1.0); t += 1.0; worst = maxf(worst, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
			if int(t) % 5 == 0: print("КАМ ", p.away, " ", p.cam.global_position.snappedf(0.1), p.cam.global_basis.z.snappedf(0.1), p.cam.current, " ", get_viewport().get_camera_3d() == p.cam, " ", p._dist, " ", p._reach(), " ", p._arm.get_hit_length(), " ", p.body.first_person, " ", p.body.mesh.visible, p.position)
		for id: int in g.S.f: outs += int(g.S.f[id].fall)
		var hits := 0; for id: int in g.S.f: hits += int(g.S.f[id].hit)
		if g.phase != "over": g.rules._end()
		await w(3.0)
		ok("%s %s" % [m, k], outs > 0 or hits > 3, "%.0f с, %s, вылетов %d, ударов %d, счёт %s %s, предметов %d, кадров/с %.0f, физика до %.1f мс" % [t, g.phase, outs, hits, g.pub.score.values(), g.pub.ts, g.items.size(), (Engine.get_process_frames() - fr) / maxf(1.0, t), worst])
		br.queue_free(); if g.phase != "over": g.rules._end()
		await w(2.2); g.again(); await w(0.6)
func edge() -> Vector3:   # пол, который кончается в сторону -X... ищем справа от точки обрыв
	var sp := p.get_world_3d().direct_space_state; var dn := func(o: Vector3) -> bool: return not sp.intersect_ray(PhysicsRayQueryParameters3D.create(o + Vector3(0, 0.5, 0), o - Vector3(0, 3.0, 0), 1)).is_empty()
	for z in range(-10, 11): for x in range(-24, 24): var o := Vector3(x * 0.5, 0.1, z + 0.4); if dn.call(o) and dn.call(o - Vector3(0.6, 0, 0)) and not dn.call(o + Vector3(0.9, 0, 0)) and not dn.call(o + Vector3(1.8, 0, 0)) and not dn.call(o + Vector3(2.7, 0, 0)) and not dn.call(o + Vector3(3.6, 0, 0)) and absf(sp.intersect_ray(PhysicsRayQueryParameters3D.create(o + Vector3(0, 0.5, 0), o - Vector3(0, 3.0, 0), 1)).position.y) < 0.1: print("ПРОВЕРКА край ", o); return o
	return Vector3(0, 0.1, 0)
var _im: Array = []
var _cm: Camera3D
func snap(n: String, d := Vector3(0.6, 0.55, 2.6)) -> void:
	var c := (p.position + g.body(-1).position) * 0.5 if p.position.distance_to(g.body(-1).position) < 3.0 else p.position; _cm.global_position = c + d + Vector3(0, 0.7, 0); _cm.look_at(c + Vector3(0, 0.65, 0)); await RenderingServer.frame_post_draw
	var i := get_viewport().get_texture().get_image(); i.convert(Image.FORMAT_RGB8); i = i.get_region(Rect2i(320, 60, 640, 600)); i.resize(320, 300); _im.append(i); print("ПРОВЕРКА кадр %02d " % _im.size(), n)
func look(_o: String) -> void:
	g.set_opt("map", WildPlace.MAPS.find("manor")); await w(1.5); clear(); var z: int = await doll(); var q := g.body(z); var zb: WildBody = g.bodies[z]; var O := Vector3(0, 30.1, 0); var st := StaticBody3D.new(); var sh := CollisionShape3D.new(); sh.shape = BoxShape3D.new(); sh.shape.size = Vector3(16, 1, 10); st.add_child(sh); st.position = Vector3(0, 29.5, 0); g.map().add_child(st); var mi := MeshInstance3D.new(); mi.mesh = BoxMesh.new(); mi.mesh.size = Vector3(16, 1, 10); st.add_child(mi); _cm = Camera3D.new(); _cm.fov = 50; add_child(_cm); _cm.current = true; g.play.hud.visible = false
	var ready_ := func(dx: float) -> void: put(1, O); put(z, O + Vector3(dx, 0, 0)); await w(0.35); face(q.position); q.yaw = PI / 2; await w(0.25)
	await ready_.call(1.0); b.punch(); await w(0.10); await snap("удар"); await w(0.15); await snap("жертва"); await w(0.5); await ready_.call(1.0); b.shove(); await w(0.12); await snap("толчок")
	await ready_.call(1.0); b.take(true); await w(0.4); await snap("держит"); b.lift(); await w(0.5); await snap("поднял"); b.throw(); await w(0.12); await snap("бросил"); await w(0.35); await snap("летит", Vector3(0.6, 0.9, 5.0)); await w(1.0); _cm.position = q.position + Vector3(0, 1.4, 2.4); put(1, q.position + Vector3(-1.5, 0.1, 0)); await w(0.1); await snap("лежит"); await w(1.3); await snap("встаёт")
	for k: String in ["pillow", "bat", "mallet", "fish", "pipe", "candela", "chair", "crate", "barrel", "rock", "bomb", "idol"]:
		clear(); await ready_.call(4.0); var it := g.make(k, O + Vector3(0.9, 0.6, 0)); await w(0.4); face(it.global_position); b.take(true); await w(0.4); p.yaw = -PI / 2; await w(0.2); await snap(k); print("ПРОВЕРКА лапа ", WildPose.paw(p, true).snappedf(0.01), WildPose.paw(p, false).snappedf(0.01))
		if k in ["mallet", "pillow", "fish"]: b.cd = 0.0; b.punch(); await w(0.16); await snap(k + " удар")
		b.take(false)
	clear(); put(1, O); p.yaw = -PI / 2; await w(0.3); p.dash_run = true; p.wish = Vector2(0, -1); await w(0.45); b.punch(); await w(0.14); await snap("ногами"); p.wish = Vector2.ZERO; await w(2.0); put(1, O - Vector3(3, 0, 0)); p.yaw = -PI / 2; await w(0.3); p.wish = Vector2(0, -1); await w(0.6); b.duck = true; await w(0.2); await snap("подкат"); b.duck = false; p.wish = Vector2.ZERO
	put(1, O); await w(0.4); b.say("win", 3.0); await w(0.6); await snap("победа"); b.say("lose", 3.0); await w(0.6); await snap("поражение"); b.say("wob", 2.0); await w(0.4); await snap("шатается")
	var n := _im.size(); var W := Image.create(320 * 7, 300 * ceili(n / 7.0), false, Image.FORMAT_RGB8); for i in n: W.blit_rect(_im[i], Rect2i(0, 0, 320, 300), Vector2i(i % 7 * 320, i / 7 * 300))
	W.save_jpg("F:/FunHouse_tmp/fpa.jpg", 0.85)
