class_name ManorPlace extends Place
# «Проклятое поместье»: четыре уровня, двери, зеркала, свечи, окна с грозой. Свет запечён в двух настроениях: 0 дом жив, 1 дом проклят
var leaves := {}             # id -> {p, yaw, node, open, lock, zone, hid}
var hides: Array = []
var spots: Array = []
var nav: Floors
var mirrors: Array[Mirror] = []
const ALTAR := 0.91
var out := 0.0               # сколько ещё свечи не горят
var gloom := 1.0             # к какому настроению идёт дом
var _env0: Color
var _candles: Array[OmniLight3D] = []
var _storm := 9.0
var _fl := 0.0
var _pl: Node3D
static func create() -> ManorPlace: var p := ManorPlace.new(); p.id = "manor"; return p
static func v3(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
func _ready() -> void:
	info = JSON.parse_string(FileAccess.get_file_as_string("res://art/manor.json")); add_child(Kit.model("manor_room", true, true, "manor"))
	for f in ResourceLoader.list_directory("res://art"): if f.begins_with("manor_props") and f.ends_with(".res"): add_child(Kit.model(f.get_basename(), false, true, "manor"))
	var b := StaticBody3D.new(); var cs := CollisionShape3D.new(); cs.shape = load("res://art/manor_col.res"); b.add_child(cs); add_child(b); Kit.surround(Color("38406a"), Color("181428"), Vector3(-0.4, 0.4, 0.8))
	for d: Dictionary in info.leaves:
		var h := Node3D.new(); h.transform = Transform3D(Basis(Vector3.UP, d.yaw), v3(d.p)) * Transform3D(Basis(), Vector3(-0.71, 0, 0)); add_child(h); var m := Kit.model("manor_lf_" + d.id, false, true, "manor"); m.transform = h.transform.affine_inverse(); h.add_child(m)
		var ab := AnimatableBody3D.new(); ab.sync_to_physics = false; var c := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = Vector3(1.42, 2.3, 0.12); c.shape = x; c.position = Vector3(0.71, 1.15, 0); ab.add_child(c); h.add_child(ab); leaves[d.id] = {"p": v3(d.p), "yaw": float(d.yaw), "node": h, "cs": c, "open": false, "zone": d.zone, "hid": d.hid, "sg": float(d.get("sg", 1)), "tw": null}
	for h: Dictionary in info.hides: hides.append({"p": v3(h.p), "yaw": float(h.yaw), "kind": h.kind})
	for s: Dictionary in info.spots: spots.append({"p": v3(s.p), "k": s.k, "zone": s.zone})
	for q: Dictionary in info.mirrors: var m := Mirror.new(); m.size = Vector2(q.w, q.h); m.position = v3(q.p) + Basis(Vector3.UP, q.yaw) * Vector3(0, 0, 0.082); m.rotation.y = q.yaw; add_child(m); mirrors.append(m)
	nav = Floors.read("res://art/manor_nav.dat"); info.rooms = info.rooms; _air(); reset()
func _air() -> void:
	env.background_mode = Environment.BG_COLOR; env.background_color = Color("030409"); env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = 1.35; env.glow_enabled = true; env.glow_intensity = 0.7; env.glow_bloom = 0.05; env.glow_hdr_threshold = 1.0
	env.ssao_enabled = Gfx.high; env.ssao_radius = 0.6; env.ssao_intensity = 1.8; env.fog_enabled = true; env.fog_sky_affect = 0.0; env.adjustment_enabled = true; env.adjustment_saturation = 1.08; env.adjustment_contrast = 1.06; Gfx.air(env, 0.020)
	if Gfx.high: env.volumetric_fog_length = 26.0
	_key = DirectionalLight3D.new(); _key.rotation = Vector3(-0.85, 0.5, 0); _key.light_cull_mask = 2; _key.light_specular = 0.3; add_child(_key); _back = DirectionalLight3D.new(); _back.rotation = Vector3(-0.35, PI - 0.6, 0); _back.light_cull_mask = 6; add_child(_back)
	for f: Array in info.fires: var l := OmniLight3D.new(); l.light_color = Color("ff8a3a"); l.omni_range = 6.0; l.light_cull_mask = 2; l.position = v3(f); l.set_meta("e", 1.7); add_child(l); _candles.append(l); Snd.at("fire", l, -5.0, 0.85, true).max_distance = 11.0
	for f: Array in info.lamps: if f[3] > 15.0 and f[3] < 60.0: var h := Gfx.haze(v3(f), Color("ffb060"), 0.7, 2.2); h.distance_fade_enabled = true; h.distance_fade_begin = 14.0; h.distance_fade_length = 4.0; _haze.append(h); add_child(h)
	for w: Array in info.windows:   # лунный свет столбом из окна
		var l := SpotLight3D.new(); l.position = v3(w) - Basis(Vector3.UP, w[3]) * Vector3(0, -0.5, 0.75); l.rotation = Vector3(-0.42, w[3] + PI, 0); l.light_color = Color("8aa4ff"); l.light_energy = 1.3; l.spot_range = 7.0; l.spot_angle = 24.0; l.light_volumetric_fog_energy = 2.6; l.light_cull_mask = 2; l.shadow_enabled = false; l.distance_fade_enabled = true; l.distance_fade_begin = 16.0; l.distance_fade_length = 4.0; add_child(l); _moonbeams.append(l)
	var dust := Gfx.sparks(420, 14.0, Vector3(14.5, 1.3, 9.5), Vector3(1, 0.1, 0.4), 0.05, 0.016, Color(0.9, 0.85, 0.75, 0.45)); dust.name = "Dust"; add_child(dust); Snd.bed("wind", -23.0, self); Snd.bed("rain", -25.0, self)
var _moonbeams: Array[SpotLight3D] = []
func reset() -> void:   # дом как в начале ночи
	for k: String in leaves: swing(k, false, true)
	for k: String in leaves: nav.block(leaves[k].p, 0.62, leaves[k].zone != "" and k != "nurs2")
func swing(k: String, v: bool, now := false) -> void:   # открыть или закрыть дверь
	var q: Dictionary = leaves[k]; if q.open == v and not now: return
	q.open = v; if q.tw: q.tw.kill()
	(q.cs as CollisionShape3D).set_deferred("disabled", v); var h: Node3D = q.node; var a: float = q.yaw + (1.62 * q.get("sg", 1.0) if v else 0.0); if now: h.rotation.y = a; return
	Snd.at("creak" if v else "slam", h, -3.0 if v else -7.0, randf_range(0.8, 1.1) if v else 1.4).max_distance = 22.0; var t := h.create_tween(); q.tw = t; t.tween_property(h, "rotation:y", a, 0.55 if v else 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT if v else Tween.EASE_IN)
func slam(k: String) -> void:
	var q: Dictionary = leaves[k]; Snd.at("slam", q.node, 3.0, randf_range(0.8, 1.0)).max_distance = 45.0; var t: Tween = q.node.create_tween(); if q.tw: q.tw.kill()
	q.tw = t; q.open = false; q.cs.set_deferred("disabled", false); t.tween_property(q.node, "rotation:y", q.yaw, 0.12).set_ease(Tween.EASE_IN)
func rattle(k: String) -> void:   # кто-то дёргает дверь
	var q: Dictionary = leaves[k]; var h: Node3D = q.node; Snd.at("knock", h, 0.0, 0.9); if q.open: return
	var t := h.create_tween(); for i in 7: t.tween_property(h, "rotation:y", q.yaw + (0.035 if i % 2 == 0 else 0.0), 0.05)
func free_lock(k: String) -> void: nav.block(leaves[k].p, 0.62, false)
func station(k: String) -> Dictionary: return info.stations[k]
func at(k: String) -> Vector3: return v3(info.stations[k].pos)
func room_at(p: Vector3) -> String:
	for r: Array in info.rooms: if p.x >= r[1] and p.x <= r[2] and p.z >= r[3] and p.z <= r[4] and p.y > r[5] - 0.6 and p.y < r[5] + 2.9: return r[0]
	return "Лестница"
func flash() -> void: _fl = 1.0; get_tree().create_timer(randf_range(0.4, 1.8)).timeout.connect(func() -> void: Snd.play("thunder", -9.0, randf_range(0.8, 1.1)))
func _apply() -> void:
	RenderingServer.global_shader_parameter_set("mood", _mood); var pw := 1.0
	if out > 0.0: pw = 0.02 if out > 0.8 else lerpf(1.0, 0.02, out / 0.8)
	if _flick > 0.0: pw = 0.15 + 0.85 * absf(sin(_t * 31.0) * sin(_t * 17.0))
	RenderingServer.global_shader_parameter_set("power", pw); RenderingServer.global_shader_parameter_set("flash", _fl * (0.6 + 0.4 * sin(_t * 60.0))); var k := lerpf(1.0, 0.20, _mood) * pw
	_key.light_color = Color("ffd9ac").lerp(Color("8ca8ff"), _mood); _key.light_energy = 0.75 * k + _fl * 0.8; _back.light_color = Color("ff9a5a").lerp(Color("6a8cff"), _mood); _back.light_energy = 0.6 * k + 0.05
	env.ambient_light_color = Color("5a5068") * (0.3 + 0.7 * k) + Color("20284a") * 0.5 * _mood; env.fog_light_color = Color("3a2c40").lerp(Color("070a16"), _mood); env.fog_density = lerpf(0.004, 0.030, _mood)
func _process(d: float) -> void:
	_t += d; _mood = move_toward(_mood, gloom, d * 1.1); _flick = maxf(0.0, _flick - d); out = maxf(0.0, out - d); _fl = maxf(0.0, _fl - d * 2.4); _storm -= d
	if _storm < 0.0: _storm = randf_range(14.0, 38.0); flash()
	_apply(); for l in _candles: l.light_energy = l.get_meta("e") * (1.0 + 0.24 * sin(_t * 11.0) * sin(_t * 4.3))
	var c := get_viewport().get_camera_3d()
	if c:
		get_node("Dust").position = Vector3(0, c.global_position.y - 0.2, 0) - global_position; var b: Mirror = null; var bl := 8.0
		for m in mirrors: m.live = false; var l := m.global_position.distance_to(c.global_position); var n := m.global_basis.z; if l < bl and absf(m.global_position.y - c.global_position.y) < 2.0 and n.dot(c.global_position - m.global_position) > 0.05 and (m.global_position - c.global_position).dot(-c.global_basis.z) > -0.3: bl = l; b = m
		if b: b.live = true
		for m in mirrors: m.follow(c)
