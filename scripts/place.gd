class_name Place extends Node3D
# карта кроме холла: подвал или театр. Свет запечён в двух настроениях: 0 обычное, 1 авария
var id := ""
var sub := false            # подвал под холлом: общим светом и воздухом заведует холл
var pw := 1.0
var info: Dictionary
var env := Environment.new()
var game_doors := {}         # id -> петля
var gates: Array[Node3D] = []
var dark := 0.0              # куда стремится настроение
var _mood := 0.0
var _flick := 0.0
var _t := 0.0
var _spook := 6.0
var seen := 1.0              # насколько зритель здесь: 0 он в холле
var _haze: Array[OmniLight3D] = []
var _key: DirectionalLight3D
var _back: DirectionalLight3D
var _fire: OmniLight3D
static func make(n: String) -> Place:
	var p := Place.new(); p.id = n; return p
func _ready() -> void:
	info = JSON.parse_string(FileAccess.get_file_as_string("res://art/%s.json" % id)); add_child(Kit.model(id + "_room", true, true, id)); add_child(Kit.model(id + "_props", false, true, id))
	var b := StaticBody3D.new(); var cs := CollisionShape3D.new(); cs.shape = load("res://art/%s_col.res" % id); b.add_child(cs); add_child(b)
	for d: Dictionary in info.doors:
		d.pos = [d.pos[0] + position.x, d.pos[1] + position.y, d.pos[2] + position.z]   # дальше все считают в общих координатах
		if not ResourceLoader.exists("res://art/%s_dl_%s.res" % [id, d.id]): continue
		var h := Node3D.new(); var bs := Basis(Vector3.UP, d.yaw); h.transform = Transform3D(bs, Vector3(d.pos[0], d.pos[1], d.pos[2]) - position) * Transform3D(Basis(), Vector3(-0.675, 0, 0.05)); add_child(h)
		var m := Kit.model("%s_dl_%s" % [id, d.id], false, true, id); m.transform = h.transform.affine_inverse(); h.add_child(m); game_doors[d.id] = h; hard(h, 1.0)
	for g: Array in info.gates:
		var n := AnimatableBody3D.new(); n.sync_to_physics = false; n.position = Vector3(g[0], 2.5, g[1]); n.rotation.y = 0.0 if g[2] == 1.0 else PI / 2; n.add_child(Kit.model(id + "_gate", false, true, id)); var c := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = Vector3(1.7, 2.5, 0.2); c.shape = x; c.position.y = 1.25; c.disabled = true; n.add_child(c); n.collision_layer = 8; n.visible = false; add_child(n); gates.append(n)
	for s: Dictionary in info.signs:
		if s.get("blood", false): Blood.put(self, s.t, Transform3D(Basis(Vector3.UP, s.yaw), Vector3(s.pos[0], s.pos[1], s.pos[2])), Vector2(s.w, s.h * 0.98), 0.20, 0.10); continue
		var l := Label3D.new(); l.text = s.t; l.font = UI.bold(750); l.font_size = 64; l.pixel_size = minf(0.0036, (s.w - 0.12) / l.font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x); l.outline_size = 0; l.modulate = Color("3a2030"); l.position = Vector3(s.pos[0], s.pos[1], s.pos[2]) + Vector3(sin(s.yaw), 0, cos(s.yaw)) * 0.068; l.rotation.y = s.yaw; add_child(l)
	env.background_mode = Environment.BG_COLOR; env.background_color = Color("04040a"); env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = 1.2 if id == "cellar" else 1.45; env.glow_enabled = true; env.glow_intensity = 0.6; env.glow_bloom = 0.04; env.glow_hdr_threshold = 1.1
	env.ssao_enabled = Gfx.high; env.ssao_radius = 0.6; env.ssao_intensity = 1.7; env.fog_enabled = true; env.fog_sky_affect = 0.0; env.adjustment_enabled = true; env.adjustment_saturation = 1.12; env.adjustment_contrast = 1.05
	Gfx.air(env, 0.034 if id == "cellar" else 0.017)
	for q: Array in info.lamps:
		if q[1] < 5.0 and q[3] > 15.0: var h := Gfx.haze(Vector3(q[0], q[1], q[2]), Color("ffb060"), clampf(q[3] / 40.0, 0.5, 2.0), clampf(q[3] / 26.0, 1.4, 3.2)); _haze.append(h); add_child(h)
	_key = DirectionalLight3D.new(); _key.rotation = Vector3(-0.85, 0.5, 0); _key.light_cull_mask = 2; _key.light_specular = 0.4; add_child(_key); _back = DirectionalLight3D.new(); _back.rotation = Vector3(-0.35, PI - 0.6, 0); _back.light_cull_mask = 6; add_child(_back)
	for f: Array in info.get("fires", []): _fire = OmniLight3D.new(); _fire.light_color = Color("ff8a3a"); _fire.omni_range = 6.0; _fire.light_cull_mask = 2; _fire.position = Vector3(f[0], f[1], f[2]); add_child(_fire); Snd.at("fire", _fire, -5.0, 0.85, true).max_distance = 12.0
	for s: Array in info.get("spots", []):   # лучи софитов
		var a := Vector3(s[0], s[1], s[2]); var to := Vector3(s[3], s[4], s[5]); var dir := (to - a).normalized(); var ln := a.distance_to(to)
		for k in 2:
			var sd := (Vector3.RIGHT if k == 0 else Vector3.BACK); sd = (sd - dir * sd.dot(dir)).normalized(); var m := ImmediateMesh.new(); m.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
			for q: Array in [[-1, 0], [1, 0], [1, 1], [-1, 0], [1, 1], [-1, 1]]: m.surface_set_uv(Vector2(q[0] * 0.5 + 0.5, q[1])); m.surface_add_vertex(a + dir * ln * q[1] + sd * q[0] * lerpf(0.16, 1.1, q[1]))
			m.surface_end(); var o := MeshInstance3D.new(); o.mesh = m; o.material_override = Gfx.mat("shaft"); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o)
	var th := id == "theatre"; var dust := Gfx.sparks(380 if th else 160, 14.0, Vector3(18, 2.4, 18) if th else Vector3(6, 2, 9), Vector3(1, 0.2, 0.4), 0.08, 0.02, Color(1.0, 0.82, 0.55, 0.5)); dust.position = Vector3(0, 2.4, 4) if th else Vector3(0, 2, -1); add_child(dust)
	if not th:
		for i in (3 if Gfx.high else 1): var q := QuadMesh.new(); q.size = Vector2(13, 19); var o := MeshInstance3D.new(); o.mesh = q; o.material_override = Gfx.mat("mist", {"amount": 0.26}); o.position = Vector3(0, 0.12 + i * 0.16, -1.5); o.rotation.x = -PI / 2; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o)
	if not sub: Snd.bed("wind", -26.0 if th else -20.0, self)
	_apply()
static func hard(h: Node3D, k: float) -> void:   # створка твёрдая и ходит вместе с петлёй
	var b := AnimatableBody3D.new(); b.sync_to_physics = false; b.name = "Hard"; var c := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = Vector3(1.36, 2.3, 0.14) * Vector3(k, k, 1); c.shape = x; c.position = Vector3(0.675 * k, 1.15 * k, 0.0); b.add_child(c); h.add_child(b)
static func leaf(h: Node3D, on: bool) -> void: (h.get_node("Hard").get_child(0) as CollisionShape3D).set_deferred("disabled", not on)
func gate(i: int, shut: bool) -> void:   # решётка падает или уходит вверх
	var g := gates[i]; g.visible = true; (g.get_child(1) as CollisionShape3D).disabled = not shut; var t := create_tween(); t.tween_property(g, "position:y", 0.0 if shut else 2.5, 0.22 if shut else 0.9).set_trans(Tween.TRANS_BOUNCE if shut else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if shut: Snd.at("slam", g, 0.0, 1.2)
	else: t.tween_callback(func() -> void: g.visible = false)
func flicker(sec := 0.7) -> void: _flick = sec
func room_at(p: Vector3) -> String:
	p -= position
	for r: Array in info.get("rooms", []): if p.x >= r[1] and p.x <= r[2] and p.z >= r[3] and p.z <= r[4]: return r[0]
	return ""
func _apply() -> void:
	pw = 1.0
	if _flick > 0.0: pw = 0.25 + 0.75 * absf(sin(_t * 31.0) * sin(_t * 17.0))
	if not sub: RenderingServer.global_shader_parameter_set("mood", _mood); RenderingServer.global_shader_parameter_set("flash", 0.0); RenderingServer.global_shader_parameter_set("power", pw)
	var cel := id == "cellar"; var k := lerpf(1.0, 0.16, _mood) * pw * (0.62 if cel else 1.0)
	for h in _haze: h.light_energy = pw * (1.0 - _mood) + 0.02
	_key.light_color = Color("ffd9ac").lerp(Color("90b0ff"), _mood); _key.light_energy = 0.85 * k * seen; _back.light_color = Color("ff9a5a").lerp(Color("5affb0"), _mood); _back.light_energy = (0.7 * k + 0.05) * seen
	env.ambient_light_color = Color("5a5068") * (0.3 + 0.7 * k); env.fog_light_color = (Color("2a2030") if cel else Color("3a2c40")).lerp(Color("060a18"), _mood); env.fog_density = lerpf(0.012 if cel else 0.004, 0.05, _mood)
func _process(d: float) -> void:
	_t += d; _mood = move_toward(_mood, dark, d * 1.6); _flick = maxf(0.0, _flick - d); _apply()
	if _fire: _fire.light_energy = 1.7 + 0.4 * sin(_t * 11.0) * sin(_t * 4.3)
	_spook -= d
	if _spook < 0.0:
		_spook = randf_range(6.0, 15.0); var h := Node3D.new(); h.position = Vector3(randf_range(-6, 6), 2.0, randf_range(-10, 7)) if id == "cellar" else Vector3(randf_range(-18, 18), 2.0, randf_range(-14, 20)); add_child(h); Snd.at(["groan0", "groan1", "groan2", "whisper", "knock", "drip", "creak"][randi() % 7], h, randf_range(-6.0, -1.0), randf_range(0.75, 1.05)); get_tree().create_timer(8.0).timeout.connect(h.queue_free)
		if id == "cellar" and randf() < 0.45: flicker(randf_range(0.3, 0.9))
