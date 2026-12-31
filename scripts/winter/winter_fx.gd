class_name WinterFx
# видно и слышно в «Новогоднем переполохе»
const COL := [Color(3.0, 0.7, 0.6), Color(0.6, 2.4, 1.2), Color(0.7, 1.3, 3.2), Color(3.0, 2.2, 0.6), Color(2.4, 0.8, 2.8), Color(1.8, 2.6, 3.0)]
static func pop(g: Winter, k: String, p: Vector3) -> void:
	if k in ["snow", "hard", "icy", "huge"]:
		var b: int = {"snow": 0, "icy": 0, "hard": 1, "huge": 2}[k]; WildFx.puff(g, p, 12 + b * 14, Color(0.95, 0.98, 1.08), 0.09 + b * 0.04, 3.0 + b * 1.6, "dot"); WildFx.puff(g, p, 3 + b * 4, Color(0.9, 0.95, 1.05, 0.55), 0.45 + b * 0.5, 1.2 + b); WildFx.at(g, "n_splat", p, -3.0 + b * 2.0, randf_range(1.05, 1.2) - b * 0.2); if b == 2: WildFx.shake(g, p, 9.0, 0.5)
		return
	var big := k == "rk4"; var c: Color = Shots.TINT[k]; WildFx.puff(g, p, 70 if big else 34, c, 0.17 if big else 0.13, 9.0 if big else 6.0, "star"); WildFx.puff(g, p, 22, COL.pick_random(), 0.10, 5.0, "star"); WildFx.puff(g, p, 8, Color(0.5, 0.45, 0.5, 0.45), 1.1, 2.0)
	WildFx.at(g, "n_boom" if big or k == "pet" else "n_pop", p, 3.0 if big else 0.0, randf_range(0.92, 1.08)); WildFx.shake(g, p, 12.0 if big else 6.0, 0.8 if big else 0.35); light(g, p, c, 9.0 if big else 5.5)
static func light(g: Winter, p: Vector3, c: Color, r: float) -> void: var f := Node3D.new(); g.map().add_child(f); f.position = p; Gfx.flash(f, Color(c.r, c.g, c.b) / maxf(c.r, maxf(c.g, c.b)), 5.0, r, 0.45, 0.0); f.create_tween().tween_callback(f.queue_free).set_delay(1.0)
static func sky(g: Winter, p: Vector3, n: int, rate := 0.4) -> void:   # праздничный салют: только для красоты
	for i in n:
		if not g.here(): return
		var c: Color = COL.pick_random(); var o := p + Vector3(randf_range(-9, 9), randf_range(15, 24), randf_range(-9, 9)); WildFx.at(g, "n_rise", p + Vector3(0, 2, 0), -6.0, randf_range(0.9, 1.15)); await g.get_tree().create_timer(0.7).timeout; if not g.here(): return
		for q: Array in [[80, c, 12.0, 0.34], [40, COL.pick_random(), 7.0, 0.26]]: var b := Gfx.burst(Gfx.bits(q[0], 1.9, Vector3.ONE * 0.2, Vector3.UP, q[2], Vector2.ONE * q[3], q[1], "star", Vector3(0, -3.2, 0), 180.0)); b.position = o; g.map().add_child(b); b.create_tween().tween_callback(b.queue_free).set_delay(3.0)
		light(g, o - Vector3(0, 6, 0), c, 30.0); WildFx.at(g, "n_sky", o - Vector3(0, 10, 0), 4.0, randf_range(0.9, 1.1)); await g.get_tree().create_timer(rate).timeout
static var _angel: ImageTexture
static func angel(g: Winter, p: Vector3, yaw: float) -> void:   # отпечаток ангела
	if _angel == null:
		var im := Image.create(128, 128, false, Image.FORMAT_RGBA8); for y in 128: for x in 128:
			var u := (x - 64) / 64.0; var v := (y - 64) / 64.0; var r := Vector2(u, v + 0.12).length(); var a := atan2(absf(u), v + 0.12); var wing := r < 0.78 and a > 1.0 and a < 2.5; var skirt := v > 0.0 and v < 0.85 and absf(u) < 0.12 + v * 0.55; var body := Vector2(u, v + 0.62).length() < 0.2 or (absf(u) < 0.2 and absf(v) < 0.5); im.set_pixel(x, y, Color(0.42, 0.55, 0.85, 0.55 if wing or skirt or body else 0.0))
		_angel = ImageTexture.create_from_image(im)
	var d := Decal.new(); d.texture_albedo = _angel; d.size = Vector3(1.9, 1.0, 1.9); d.position = p + Vector3(0, 0.1, 0); d.rotation.y = yaw; d.cull_mask = 16; g.map().add_child(d); var t := d.create_tween(); t.tween_interval(70.0); t.tween_property(d, "albedo_mix", 0.0, 8.0); t.tween_callback(d.queue_free)
static func frost(g: Winter, id: int, p: Vector3, fire: bool) -> void:   # выбыл: на снежной войне остаётся снеговик, на огненной облако искр
	if fire: WildFx.puff(g, p + Vector3(0, 0.6, 0), 60, COL.pick_random(), 0.16, 7.0, "star"); WildFx.puff(g, p, 12, Color(0.4, 0.38, 0.4, 0.6), 1.4, 2.0); WildFx.at(g, "n_boom", p, -2.0, 1.2); return
	var o := Kit.kart("c_v_sman3"); o.layers = 2; o.position = p; o.scale = Vector3.ONE * 0.85; var q := g.body(id); if q: o.rotation.y = q.body.rotation.y
	g.map().add_child(o); WildFx.at(g, "n_freeze", p, 0.0); WildFx.puff(g, p + Vector3(0, 0.6, 0), 20, Color(0.95, 1.0, 1.1, 0.6), 0.8, 2.0); o.create_tween().tween_callback(func() -> void: WildFx.puff(g, p + Vector3(0, 0.7, 0), 34, Color(0.95, 0.98, 1.08), 0.13, 4.5, "dot"); WildFx.at(g, "w_snow", p, 0.0, 0.8); o.queue_free()).set_delay(2.7)
static func fountain(o: Node3D) -> void:
	Snd.at("n_fount", o, 0.0)
	for q: Array in [[90, COL.pick_random(), 6.5], [50, Color(3, 2.2, 0.8), 5.0]]: var s := Gfx.bits(q[0], 1.0, Vector3.ONE * 0.05, Vector3.UP, q[2], Vector2(0.12, 0.12), q[1], "star", Vector3(0, -7, 0), 24.0); s.position.y = 0.5; o.add_child(s)
