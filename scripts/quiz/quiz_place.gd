class_name QuizPlace extends WildPlace
# телестудия: большой экран, трибуны с именами, предметы на сцене, лучи, зрители-призраки, бегущие лампы. Всё показанное берётся из текущего шага шоу
var screen: QuizScreen
var view: SubViewport
var panel: MeshInstance3D
var voice: Array = []        # [строка из lines.json, сколько прошло]: рот ведущего
var neon: CasinoNeon
var _pods: Array = []        # на трибуну: {name, ans, lamp, u}
var _things: Array[Node3D] = []
var _tags: Array = []
var _sig := ""
var _beams: Array[MeshInstance3D] = []
var _bm: Array[ShaderMaterial] = []
var _crowd: Array[ShaderMaterial] = []
var _joy := 0.0
var _hold := 0.0
var _fl := 0.0
var _spot: MeshInstance3D
var _spotl: OmniLight3D
var _dk := 0.0
var _q: Quiz
static func create(m := "studio") -> QuizPlace: var p := QuizPlace.new(); p.id = "quiz"; p.map = m; return p
static func thing(m: String, z: float, still := false) -> Node3D:   # предмет любого размера, вписанный в куб z; низ в нуле (still: середина в нуле)
	var n := Node3D.new(); var o := Kit.kart(m); if still: o.layers = 1
	n.add_child(o); var b := o.get_aabb(); var k := z / maxf(b.size.x, maxf(b.size.y, b.size.z)); o.scale = Vector3.ONE * k; o.position = -b.get_center() * k + (Vector3.ZERO if still else Vector3(0, b.size.y * k / 2.0, 0)); return n
func build(m: String) -> void:
	super(m); view = SubViewport.new(); view.size = Vector2i(1280, 720); view.disable_3d = true; view.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(view); screen = QuizScreen.new(); view.add_child(screen)
	var s: Array = info.screen; panel = MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(s[3], s[4]); panel.mesh = q; panel.position = v(s); var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.albedo_texture = view.get_texture(); mt.albedo_color = Color(1.15, 1.15, 1.15); panel.material_override = mt; panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(panel)
	_pods = []; for a: Array in info.pod:
		var n := Node3D.new(); n.transform = pod_x(_pods.size()); add_child(n); var l := _label(n, Vector3(0, 0.50, -0.40), 34, 0.0048); var t := _label(n, Vector3(0, 0.28, -0.40), 26, 0.0046); l.rotation.y = PI; t.rotation.y = PI; var e := OmniLight3D.new(); e.position = Vector3(0, 1.0, -0.5); e.omni_range = 1.8; e.light_energy = 0.0; n.add_child(e); _pods.append({"name": l, "ans": t, "lamp": e, "u": 0.0, "c": Color.WHITE})
	var sh: Shader = load("res://shaders/cone.gdshader"); _beams = []; _bm = []; _crowd = []
	for i in info.beam.size():
		var a: Array = info.beam[i]; if i % 2 and not Gfx.high: continue
		var c: Color = [Color("ffd9a0"), Color("c79aff"), Color("8ad0ff"), Color("ff9ac0")][i % 4]; var o := _cone(sh, 0.16, 1.25, v(a).distance_to(v(a, 3)), c, 0.045); o.position = v(a); o.set_meta("to", v(a, 3)); o.set_meta("i", i); _beams.append(o)
	_spot = _cone(sh, 0.2, 1.0, 6.2, Color("fff0b0"), 0.55); _spot.visible = false; _spotl = OmniLight3D.new(); _spotl.light_color = Color("ffe9a0"); _spotl.light_energy = 3.0; _spotl.omni_range = 3.0; _spotl.visible = false; add_child(_spotl)
	_people(); neon = CasinoNeon.new(); neon.set_meta("quiz", true); add_child(neon)
	neon.text("ПРАВДА", Vector3(-14.10, 3.4, -1.6), PI / 2, 0.95, Color("5dff8a")); neon.text("ЛОЖЬ", Vector3(14.10, 3.4, -1.6), -PI / 2, 0.95, Color("ff5a50")); neon.text("ТИШИНА, ИДЁТ ШОУ", Vector3(0, 5.6, 11.32), PI, 0.85, Color("ffb040"))
	if _bits: _bits.queue_free(); _bits = null
func _cone(sh: Shader, a: float, b: float, l: float, c: Color, gain: float) -> MeshInstance3D:   # вершина в нуле, вниз по -Y
	var o := MeshInstance3D.new(); var m := CylinderMesh.new(); m.top_radius = a; m.bottom_radius = b; m.height = l; m.cap_top = false; m.cap_bottom = false; m.radial_segments = 28; m.rings = 1; var am := ArrayMesh.new(); var ar := m.get_mesh_arrays(); var P: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]; for i in P.size(): P[i].y -= l / 2.0
	ar[Mesh.ARRAY_VERTEX] = P; am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); o.mesh = am; var mt := ShaderMaterial.new(); mt.shader = sh; mt.set_shader_parameter("col", c); mt.set_shader_parameter("gain", gain); o.material_override = mt; o.set_meta("g", gain); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o); _bm.append(mt); return o
func _people() -> void:   # зрители: призраки в креслах, несколько мест пустует
	var r := RandomNumberGenerator.new(); r.seed = 12; var at: Array = info.crowd.filter(func(_a: Array) -> bool: return r.randf() < (0.86 if Gfx.high else 0.5)); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; var mesh: Mesh = (load("res://art/c_aghost.res") as Mesh).duplicate()
	for s in mesh.get_surface_count(): var m := ShaderMaterial.new(); m.shader = load("res://shaders/crowd.gdshader"); m.set_shader_parameter("eyes", 1.0 if mesh.surface_get_name(s).contains("dark") else 0.0); mesh.surface_set_material(s, m); _crowd.append(m)
	var k := 0.85 / mesh.get_aabb().size.y; mm.mesh = mesh; mm.instance_count = at.size(); for i in at.size(): mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, r.randf_range(-0.2, 0.2)).scaled(Vector3.ONE * k * r.randf_range(0.9, 1.1)), v(at[i]))); mm.set_instance_custom_data(i, Color(r.randf(), r.randf(), r.randf(), 0))
	var o := MultiMeshInstance3D.new(); o.multimesh = mm; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o)
func _label(on: Node3D, p: Vector3, z: int, px: float) -> Label3D: var l := Label3D.new(); l.font = UI.bold(850); l.font_size = z; l.outline_size = 10; l.pixel_size = px; l.position = p; l.width = 190; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.text = ""; on.add_child(l); return l
func pod_x(i: int) -> Transform3D: var a: Array = info.pod[i]; return Transform3D(Basis(Vector3.UP, a[3]), v(a))
func stand(i: int) -> Transform3D: return pod_x(i) * Transform3D(Basis(), Vector3(0, 0.15, 0.60))
func slot(i: int) -> Vector3: return v(info.slot[i])
func line_at(i: int) -> Vector3: return v(info.stage) + Vector3((i - 2) * 1.22, 0, 1.0 - 0.22 * absf(i - 2) ** 2.0 * 0.5)
func roar(k := 1.0, keep := 2.0) -> void: _joy = maxf(_joy, k); _hold = keep
func flash(t: float) -> void: _fl = maxf(_fl, t); neon.win = maxf(neon.win, t)
func press(i: int) -> void: if i >= 0 and i < _pods.size(): _pods[i].u = 1.0; _pods[i].c = Color("ffd23a")
func paid(q: Quiz) -> void:   # трибуны загораются зелёным и красным, над ними всплывают очки
	var r: Dictionary = q.step().get("res", {})
	for id: int in r:
		var i := q.pod(id); if i < 0: continue
		_pods[i].u = 2.2; _pods[i].c = Color("5dff8a") if r[id][0] == 1 else Color("ff5040"); if int(r[id][2]) == 0: continue
		var l := Label3D.new(); l.font = UI.bold(900); l.font_size = 64; l.outline_size = 16; l.pixel_size = 0.006; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.text = "%+d" % int(r[id][2]); l.modulate = UI.GOLD if r[id][2] > 0 else Color("ff8a7a"); l.position = pod_x(i) * Vector3(0, 1.75, 0.3); add_child(l)
		var t := l.create_tween(); t.tween_property(l, "position:y", l.position.y + 0.9, 1.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC); t.parallel().tween_property(l, "modulate:a", 0.0, 0.6).set_delay(1.2); t.tween_callback(l.queue_free)
func confetti() -> void:
	for i in 4: var p := Gfx.bits(90, 4.5, Vector3(3.0, 0.2, 2.0), Vector3(0, -1, 0), 1.4, Vector2(0.09, 0.05), [Color("ffd23a"), Color("ff5a7a"), Color("5ab0ff"), Color("7dff8a")][i], "dot", Vector3.ZERO, 4.0); p.position = Vector3(-7.0 + i * 4.7, 6.8, 1.5); add_child(p); get_tree().create_timer(14.0).timeout.connect(p.queue_free)
# ---------- шаг шоу -> сцена
func _clear() -> void:
	for o in _things: o.queue_free()
	_things = []; _tags = []
func _post(p: Vector3, h: float) -> Node3D: var n := Node3D.new(); n.position = p; add_child(n); _things.append(n); var o := Kit.kart("c_z_stool"); var b := o.get_aabb(); o.scale = Vector3(0.62 / b.size.x, h / b.size.y, 0.62 / b.size.z); o.position.y = -b.position.y * o.scale.y; n.add_child(o); return n
func sync(q: Quiz) -> void:
	_q = q; screen.apply(q); var s := q.step(); var k: String = s.get("k", "") if q.phase == "show" else ""; var done: Array = q.pub.get("done", [])
	for i in _pods.size():
		var id := 0; for z: int in q.pub.get("pod", {}): if q.pub.pod[z] == i: id = z
		var P: Dictionary = _pods[i]; P.name.text = "%s\n%d" % [q.who(id), q.pts(id)] if id else ""; var res: Dictionary = s.get("res", {}); P.ans.text = String(res[id][1]) if k == "show" and id in res else "ответ принят" if id and id in done else ""; P.ans.modulate = Color("8affb0") if k != "show" or not id in res or res[id][0] == 1 else Color("ff9a8a")
	var items: Array = s.get("items", []) if k in ["look", "odd", "hide", "seq", "parade"] else []; if k == "show" and _sig.begins_with("odd"): return   # после ответа видно, что изменилось
	var sig := k + str(items) + String(s.get("prop", "")); if sig == _sig: return
	_sig = sig; _clear()
	if k in ["look", "odd"]:
		for i in items.size(): var n := _post(slot(i), 0.14); if items[i] != "": var o := thing(items[i], 0.92); o.position.y = 0.14; o.rotation.y = 0.35 * sin(i * 2.3); n.add_child(o)
	elif k == "seq":
		for i in items.size():
			var n := _post(line_at(i), 0.55); if items[i][0] != "": var o := thing(items[i][0], 0.95); o.position.y = 0.55; n.add_child(o)
			else: var b := MeshInstance3D.new(); var m := BoxMesh.new(); m.size = Vector3(1.12, 0.52, 0.09); b.mesh = m; b.material_override = Kit.kart_mat("wood"); b.position = Vector3(0, 0.84, 0); b.rotation.x = -0.12; n.add_child(b); var t := _label(b, Vector3(0, 0, 0.056), 34, 0.0050); t.width = 215; t.text = items[i][1]
			var h := _label(n, Vector3(0, 1.72, 0), 60, 0.006); h.billboard = BaseMaterial3D.BILLBOARD_ENABLED; h.modulate = UI.GOLD; _tags.append(h)
	elif k == "parade": _post(v(info.stage), 0.55)
	if s.get("prop", "") == "box": var n := _post(v(info.stage), 0.55); var o := thing("c_rsafe", 1.5); o.position.y = 0.55; n.add_child(o); var t := _label(n, Vector3(0, 2.5, 0), 120, 0.007); t.text = "?"; t.modulate = UI.GOLD; t.billboard = BaseMaterial3D.BILLBOARD_ENABLED
func ray_item(o: Vector3, d: Vector3) -> int:   # на какой предмет сцены показывает мышь
	var s := _q.step(); var k: String = s.get("k", ""); var best := 0.62; var r := -1
	for i in (12 if k == "odd" else 5 if k == "seq" else 0):
		var c := (slot(i) if k == "odd" else line_at(i)) + Vector3(0, 0.55 if k == "odd" else 0.85, 0); var t := (c - o).dot(d); var e := (o + d * t).distance_to(c); if e < best: best = e; r = i
	return r
func ray_screen(o: Vector3, d: Vector3) -> int:
	if absf(d.z) < 0.001: return -1
	var t := (panel.position.z - o.z) / d.z; var p := o + d * t - panel.position; var q: Vector2 = panel.mesh.size; return screen.hit(Vector2(p.x / q.x + 0.5, 0.5 - p.y / q.y)) if t > 0.0 else -1
var _pt := 0
func turn(c: float, d: float) -> void:
	super(c, d); screen.tick(d); neon.step(c, d, _dk); _hold -= d; if _hold < 0.0: _joy = move_toward(_joy, 0.12, d * 0.7)
	for m in _crowd: m.set_shader_parameter("cheer", _joy)
	_fl = maxf(0.0, _fl - d); var s := _q.step() if _q and _q.phase == "show" else {}; var k: String = s.get("k", ""); _dk = move_toward(_dk, 1.0 if s.get("dark", false) else 0.0, d * 4.0); RenderingServer.global_shader_parameter_set("power", 1.0 - 0.9 * _dk); env.ambient_light_energy = float(info.air.amb[1]) * (1.0 - 0.7 * _dk)
	for P: Dictionary in _pods: P.u = maxf(0.0, P.u - d); P.lamp.light_color = P.c; P.lamp.light_energy = minf(P.u, 1.0) * 4.0; P.lamp.visible = P.u > 0.0
	for i in _beams.size():
		var o := _beams[i]; var j: int = o.get_meta("i"); var to: Vector3 = o.get_meta("to"); var sw := 1.0 + 2.2 * float(_fl > 0.0 or k in ["award", "info", "meet"]); to += Vector3(sin(c * 0.5 * sw + j * 1.7) * 2.6, 0, cos(c * 0.4 * sw + j) * 1.8); if k in ["meet", "award"] and _q.pod(int(s.id)) >= 0 and j % 3 == 0: to = pod_x(_q.pod(int(s.id))) * Vector3(0, 0.6, 0.6)
		var dir := (to - o.position).normalized(); o.basis = Basis(Quaternion(Vector3.DOWN, dir)); _bm[i].set_shader_parameter("gain", float(o.get_meta("g")) * (1.0 - _dk) * (1.0 + 0.8 * minf(_fl, 1.0)))
	_spot.visible = k == "spot"; _spotl.visible = _spot.visible; if _spot.visible: _spot.position = Vector3(s.at[0], 6.2, s.at[1]); _spotl.position = Vector3(s.at[0], 0.7, s.at[1])
	if k == "parade" and _things:   # предметы показывают по одному
		var i := clampi(int((c - float(s.t0) - 0.3) / 1.45), 0, 4); if i != _pt or _things[0].get_child_count() < 2:
			_pt = i; if _things[0].get_child_count() > 1: _things[0].get_child(1).free()
			var o := thing(s.items[i][0], 1.35); o.position.y = 0.55; _things[0].add_child(o); Snd.play("qz_pick", -8.0, 0.9 + i * 0.06)
		if _things[0].get_child_count() > 1: _things[0].get_child(1).rotation.y = c * 1.2
	for i in _tags.size(): var z: int = _q.mine.get("pick", []).find(i); _tags[i].text = str(z + 1) if z >= 0 else ""
	if k in ["odd"]: for i in _things.size(): _things[i].scale = Vector3.ONE * (1.0 + (0.12 + 0.03 * sin(c * 8.0) if i in _q.mine.get("pick", []) else 0.0))
	if _q and is_instance_valid(_q.host_clown): _host(c, d, s, k)
func _host(c: float, d: float, s: Dictionary, k: String) -> void:   # ведущий ходит по студии, смотрит на того, о ком речь, и говорит ртом
	var h := _q.host_clown; var to := Vector3(-5.95, 0.6, -8.6); var face := Vector3(0, 1.2, 5.0)
	if k in ["info", "award"]: to = Vector3(0, 0.75, -3.4)
	elif k == "table": to = Vector3(5.95, 0.6, -8.6)
	elif k == "meet": to = pod_x(maxi(0, _q.pod(int(s.id)))) * Vector3(2.0, 0.55, -1.0); face = pod_x(maxi(0, _q.pod(int(s.id)))) * Vector3(0, 1.0, 0.6)
	elif k == "hide": to = v(info.stage) + Vector3(sin(c * 5.0) * 2.4, 0.5, cos(c * 6.0) * 1.4)
	elif k in ["ring"]: face = pod_x(maxi(0, _q.pod(int(s.who)))).origin
	elif k == "dance": to = Vector3(-3.4, 0.75, -3.0)
	elif _q.phase == "over": to = Vector3(0, 0.75, -3.4)
	h.position = h.position.lerp(to + Vector3(0, sin(c * 1.4) * 0.08, 0), 1.0 - exp(-2.6 * d)); var f := face - h.position; h.rotation.y = lerp_angle(h.rotation.y, atan2(-f.x, -f.z), 1.0 - exp(-5.0 * d)); h.show = 1.0; h.look_at_pos = face
	var talk := false; if voice: voice[1] += d; h.voice(voice[0], voice[1]); talk = voice[1] < float(voice[0].len); if not talk: voice = []; h.talk = 0.0
	var mood := "float"
	if k == "show": var r: Array = s.res.values().map(func(q: Array) -> int: return q[0]); mood = "laugh" if not 1 in r else "juggle" if not 0 in r and not -1 in r else "talk"
	elif k == "award": mood = "bow" if fmod(c, 6.0) < 2.0 else "juggle"
	elif k == "table": mood = "point_r"
	elif k in ["info", "meet"]: mood = "talk"
	elif k in ["look", "parade", "odd", "seq"]: mood = "point_l" if fmod(c, 7.0) < 3.0 else "float"
	elif k == "dance": var i := int((c - float(s.t0) - 0.4) / 0.75); mood = ["scare", "point_r", "bow", "point_l"][int(s.keys[i])] if i >= 0 and i < s.keys.size() and fmod(c - float(s.t0) - 0.4, 0.75) < 0.6 else "float"
	elif s and float(s.t1) - c < 5.0 and k in ["type", "pic", "ring"]: mood = "scare"
	elif k in ["type", "pic", "stake"] and fmod(c, 16.0) > 12.0: mood = "six7"
	h.pose = "talk" if talk and mood in ["float", "talk"] else mood
