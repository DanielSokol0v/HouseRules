class_name Warm
# чтобы не дёргалось: модели читаются с диска заранее, в фоне, а редкие вещи один раз рисуются крошечными, пока экран чёрный
static var _keep := {}      # что уже прочитано
static var _ask: Array[String] = []
static var _here := "hall"
static var _shaders := []   # шейдеры живут всегда: иначе видеокарта собирала бы их заново после каждого возвращения
static func home(n: String) -> String:   # чьё это: в памяти держим общее и то место, где сейчас игроки
	if n.begins_with("trk_") or n.begins_with("tm_") or n.begins_with("mm_") or (n.begins_with("w") and n.length() > 4 and n.get_slice("_", 0).trim_prefix("w") in WildPlace.MAPS + WinterPlace.SPOTS + ["liner", "studio"]): return "-"   # трассы читаются на своём экране загрузки
	for q: Array in [["race", ["it_", "ka_", "kb_", "kg_", "kw_", "p_"]], ["theatre", ["g_", "theatre_", "lm_theatre"]], ["manor", ["manor_", "lm_manor", "stalker"]], ["quest", ["c_q", "i_"]], ["tact", ["c_g_", "c_t_"]], ["mess", ["c_m_"]], ["wild", ["c_v_"]], ["casino", ["c_z_"]], ["arena", ["c_d", "c_a"]], ["camp", ["butcher"]]]: for p: String in q[1]: if n.begins_with(p) and not n in ["c_dock", "c_door", "c_doorbits", "c_deadlog"]: return q[0]
	if n.trim_suffix("_fur") in ["beaver", "bog", "drag", "dummy", "hedge", "mole", "moth", "owl", "pin", "queen", "sheet", "shroom", "slime", "sock", "spool", "tailor", "toad", "wolf"]: return "quest"
	if n.begins_with("c_h") and n != "c_hood": return "manor"
	if n.begins_with("c_l") and not n in ["c_lamppost", "c_lever", "c_leverarm", "c_locker", "c_lodge"]: return "hall"
	return "camp" if n.begins_with("c_") else ""
static func _ours(f: String, n: String) -> bool: var h := home(f); return h in ["", n] or (h == "wild" and n in ["winter", "casino", "quiz"])   # зима держит предметы «Потасовки»
static func load_all() -> void:
	if DisplayServer.get_name() == "headless": return
	for f in ResourceLoader.list_directory("res://shaders"): if f.ends_with(".gdshader"): _shaders.append(load("res://shaders/" + f))
	_want("hall")
static func _want(n: String) -> void:   # дочитать в фоне общее и своё
	_ask.clear(); for f in ResourceLoader.list_directory("res://art"): if f.ends_with(".res") and _ours(f.get_basename(), n) and not "res://art/" + f in _keep: _ask.append("res://art/" + f)
	if not _busy: _pump()
static func leave(n: String) -> void:   # пришли в новое место: всё, что было нужно только старому, из памяти вон
	_here = n; if DisplayServer.get_name() == "headless": return
	for p: String in _keep.keys(): if not _ours(p.get_file().get_basename(), n): _keep.erase(p)
	_sweep(); Snd.forget(); _want(n); var tr: SceneTree = Engine.get_main_loop()
	for t: float in [0.6, 3.0]: tr.create_timer(t).timeout.connect(_sweep)   # старое место исчезает не сразу и до того держит свои краски
static func _sweep() -> void:   # сам подсчёт тоже держит вещь, поэтому сравниваем с заведомо ничьей
	var probe := {0: RefCounted.new()}; var idle := _refs(probe, 0)
	for d: Dictionary in [Kit._m, RacePlace._mats, TactPlace._gm]:
		for k: Variant in d.keys(): if _refs(d, k) <= idle: d.erase(k)
static func _refs(d: Dictionary, k: Variant) -> int: return (d[k] as RefCounted).get_reference_count()
static var _busy := false
static func _pump() -> void:   # по четыре файла за раз
	_busy = true; var tr: SceneTree = Engine.get_main_loop(); await tr.process_frame; var run: Array[String] = []
	while _ask or run:
		while run.size() < 4 and _ask:
			var q: String = _ask.pop_front(); if ResourceLoader.has_cached(q): _keep[q] = load(q)
			elif ResourceLoader.load_threaded_request(q) == OK: run.append(q)
		for p: String in run.duplicate():
			var s := ResourceLoader.load_threaded_get_status(p)
			if s == ResourceLoader.THREAD_LOAD_LOADED:
				var r := ResourceLoader.load_threaded_get(p); run.erase(p); if _ours(p.get_file().get_basename(), _here): _keep[p] = r
			elif s != ResourceLoader.THREAD_LOAD_IN_PROGRESS: run.erase(p)
		await tr.process_frame
	_busy = false
static func _grow(p: Place) -> void: if p is QuestPlace: (p as QuestPlace).build(3, "tailor")
static var _done := {}
static func show(host: Node3D, what: String) -> void:   # what: hall, theatre
	if (what == "hall" and what in _done) or DisplayServer.get_name() == "headless": return
	_done[what] = true; var cam := host.get_viewport().get_camera_3d(); if cam == null: return
	var box := Node3D.new(); cam.add_child(box); box.position = Vector3(0, 0, -0.6); box.scale = Vector3.ONE * 0.004; var tr := host.get_tree()
	if what == "hall":
		var h := GhostHand.new(); box.add_child(h); h.position.x = 1.0; var h2 := GhostHand.new(); box.add_child(h2); h2.closed = true
		var q := MeshInstance3D.new(); q.mesh = QuadMesh.new(); q.material_override = Gfx.mat("portal"); box.add_child(q)
		var sp := Gfx.sparks(8, 0.5, Vector3.ONE, Vector3.UP, 1.0, 0.1, Color.GREEN); box.add_child(sp); box.add_child(Horror.new()); var t := Torch.new(); t.mine = true; t.lit = true; box.add_child(t); var b := Animal.make("dog"); b.mood = "startle"; box.add_child(b)
	elif what == "theatre":
		var b := Animal.make("tiger"); box.add_child(b); b.fluff = false; b.mesh.material_override = GhostHand.skin(); var rp := Rip.start(box, b); for k: String in Rip.HOLE: rp._open_crack(k); rp._erupt(k)
		for k: String in Gfx.BITS: box.add_child(Gfx.bits(4, 0.5, Vector3.ONE, Vector3.UP, 1.0, Vector2.ONE, Color.WHITE, k))
		for k: String in ["wires", "lights", "mirror", "decor"]:
			var u := TaskUI.make(k); u.quiet = true; u.visible = false; var l := CanvasLayer.new(); l.visible = false; l.add_child(u); box.add_child(l)
			await tr.process_frame; await tr.process_frame; if is_instance_valid(l): l.queue_free()
	elif what == "camp":
		for k: String in Killers.ORDER: var b := Butcher.born(k); box.add_child(b); b.view(cam); b.first_person = true
		for n: String in ["c_beartrap", "c_rockwall", "c_bolt"]: box.add_child(Kit.kart(n))
		for q: String in Slasher.PARTS.keys() + Slasher.TOOLS.keys(): if ResourceLoader.exists("res://art/c_%s.res" % q): box.add_child(Kit.kart("c_" + q))
		for k: String in Gfx.BITS: box.add_child(Gfx.bits(4, 0.5, Vector3.ONE, Vector3.UP, 1.0, Vector2.ONE, Color.WHITE, k))
		Gfx.ring(box, 2.0, Color.WHITE, 2.0)
	elif what == "manor":
		var b := Stalker.new(); b.fade = 0.7; box.add_child(b)
		for q: String in Haunting.TOOLS.keys() + Lore.RELICS.keys() + ["hkey", "hfuse", "hnote", "hrattle", "hvase", "hball"]: box.add_child(Kit.kart("c_medkit" if q == "medkit" else "c_" + q))
		for k: String in Gfx.BITS: box.add_child(Gfx.bits(4, 0.5, Vector3.ONE, Vector3.UP, 1.0, Vector2.ONE, Color.WHITE, k))
		Gfx.ring(box, 2.0, Color.WHITE, 2.0); var lb := Label3D.new(); lb.text = "Я"; lb.font = UI.bold(900); box.add_child(lb)
	elif what == "arena":
		for i in Moves.SETS.size(): var b := Animal.make(Animal.KINDS[i]); box.add_child(b); var r := FightRig.new(); r.dress(b, Moves.SETS[i], i % 3, Color.RED); r.play("l1", 0.15); r.lose(b, "l", false); r.wound(b, b.global_position + Vector3(0, 0.8, 0), Vector3.BACK, i % 2 == 0)
		for k: String in Gfx.BITS: box.add_child(Gfx.bits(4, 0.5, Vector3.ONE, Vector3.UP, 1.0, Vector2.ONE, Color.WHITE, k))
		Gfx.ring(box, 2.0, Color.WHITE, 2.0); box.add_child(Kit.kart("c_dtomato")); var fr := MeshInstance3D.new(); fr.mesh = CylinderMesh.new(); fr.material_override = Gfx.mat("ringwall"); box.add_child(fr)
	elif what == "mess":
		for k: String in MessParts.ALL: box.add_child(MessParts.view(k))
	elif what in ["wild", "winter", "casino", "quiz"]:
		if what == "winter": for k: String in ["swall", "rk1", "rk2", "rk3", "rk4", "petard", "fount", "salvo", "trapw", "sman1", "sman2", "sman3", "wbox"]: box.add_child(Kit.kart("c_v_" + k))
		for k: String in WildItem.ALL: box.add_child(WildItem.look(k))
		for k: String in Gfx.BITS: box.add_child(Gfx.bits(4, 0.5, Vector3.ONE, Vector3.UP, 1.0, Vector2.ONE, Color.WHITE, k))
	elif what == "tact":
		for k: String in Guns.ALL: box.add_child(Guns.model(k))
		for i in 6: var b := Animal.make(Animal.KINDS[i]); box.add_child(b); var r := GunRig.new(); r.outfit(b, i % 2, i / 2)
		for k: String in Gfx.BITS: box.add_child(Gfx.bits(4, 0.5, Vector3.ONE, Vector3.UP, 1.0, Vector2.ONE, Color.WHITE, k))
		for k: String in ["t_flash", "t_hole", "t_smoke"]: var mq := MeshInstance3D.new(); mq.mesh = QuadMesh.new(); mq.material_override = Gfx.mat(k); box.add_child(mq)
	elif what == "quest":
		for k: String in Puppet.DOLLS: box.add_child(Puppet.make(k, 1.0))
		for k: String in Tale.ITEMS: box.add_child(Kit.kart(QuestUI.Pict.mesh_name(Tale.ITEMS[k].m)))
		var st := Stage.new(); for k: String in Tale.CLASSES: var b := Animal.make("goat"); box.add_child(b); Stage.outfit(st, b, k)
		st.queue_free()
		for k: String in Gfx.BITS: box.add_child(Gfx.bits(4, 0.5, Vector3.ONE, Vector3.UP, 1.0, Vector2.ONE, Color.WHITE, k))
		Gfx.ring(box, 2.0, Color.WHITE, 2.0); var lb := Label3D.new(); lb.text = "Я"; lb.font = UI.bold(900); box.add_child(lb); box.add_child(Die.make(1.0))
		var cq := MeshInstance3D.new(); cq.mesh = QuadMesh.new(); cq.material_override = Gfx.mat("quest_cloud"); box.add_child(cq)
	for i in 4: await tr.process_frame
	if not is_instance_valid(box): return
	for b in box.get_children():
		if b is Animal: b.mesh.material_override = null   # иначе движок ругается при удалении
	await tr.process_frame; if is_instance_valid(box): box.queue_free()
static func _id() -> String: return Net.VER + " " + RenderingServer.get_video_adapter_name() + " " + RenderingServer.get_video_adapter_api_version()
static func need() -> bool: return DisplayServer.get_name() != "headless" and (Settings.v.ready != _id() or "--warm" in OS.get_cmdline_user_args())
static func first(main: Node) -> void:   # первый запуск: видеокарта один раз готовит материалы всех комнат, чтобы потом игра не замирала
	var tr := main.get_tree(); var l := CanvasLayer.new(); l.layer = 90; main.add_child(l); var bg := ColorRect.new(); bg.color = Color("08060f"); bg.set_anchors_preset(Control.PRESET_FULL_RECT); l.add_child(bg)
	var big := UI.label("Дом просыпается", 44, UI.GOLD, 900); UI.pin(big, "c"); l.add_child(big); var t := UI.label("Это только при первом запуске. Дальше сразу в игру", 18, Color(1, 1, 1, 0.7), 500); UI.pin(t, "c"); t.offset_top += 56; t.offset_bottom += 56; l.add_child(t)
	var n := UI.label("0%", 26, Color("8dffb0"), 800); UI.pin(n, "c"); n.offset_top += 100; n.offset_bottom += 100; l.add_child(n)
	AudioServer.set_bus_mute(0, true); var steps := ["hall", "theatre", "camp", "manor", "arena", "forge", "cloister", "quest", "tact", "mess", "wild", "winter", "casino", "quiz", "grave", "swamp", "kitchen", "carnival", "moon", "mad", "out"]
	for i in steps.size():
		n.text = "%d%%" % (i * 100 / steps.size()); for q in 2: await tr.process_frame
		var s: String = steps[i]; var box := Node3D.new(); main.add_child(box); var cam := Camera3D.new(); cam.far = 700.0; cam.fov = 75.0; var we := WorldEnvironment.new(); cam.position = Vector3(0, 1.7, 6)
		if s == "hall": var h := Hall.new(); box.add_child(h); cam.position = Vector3(0, 2.2, 9)
		elif s == "out": var o := Outside.new(); box.add_child(o); cam.position = Vector3(0, 2.0, 24)
		elif s in ["theatre", "camp", "manor", "arena", "quest", "tact", "mess", "wild", "winter", "casino", "quiz"]: var p: Place = QuestPlace.create() if s == "quest" else ArenaPlace.create() if s == "arena" else TactPlace.create() if s == "tact" else MessPlace.create() if s == "mess" else WildPlace.create() if s == "wild" else WinterPlace.create() if s == "winter" else CasinoPlace.create() if s == "casino" else QuizPlace.create() if s == "quiz" else CampPlace.new() if s == "camp" else ManorPlace.create() if s == "manor" else Place.make(s); box.add_child(p); we.environment = p.env; cam.position = Vector3(0, 1.6, 5) if s != "quest" else Vector3(0, 9, 7); _grow(p)
		elif s in ["forge", "cloister"]: var p := ArenaPlace.create(); p.map = 1 if s == "forge" else 2; box.add_child(p); we.environment = p.env; cam.position = Vector3(0, 2.4, 8.5)
		else: var r := RacePlace.create(); box.add_child(r); r.load_map(s); we.environment = r.env; var a := r.track.spot(0, 2.0); cam.position = a.p + Vector3(0, 3, 0); cam.rotation.y = atan2(-a.t.x, -a.t.z)
		if we.environment: box.add_child(we)
		box.add_child(cam); cam.current = true; await tr.process_frame
		if s == "hall": await show(box, "hall")
		elif s == "theatre": await show(box, "theatre")
		elif s in ["camp", "manor", "arena", "quest", "tact", "mess", "wild", "winter", "casino", "quiz"]: await show(box, s)
		elif s == "grave" or s == "mad": await _race(cam)
		for q in 4: cam.rotation.y += PI / 2; for f in 2: await tr.process_frame
		box.queue_free(); await tr.process_frame
	n.text = "100%"; _done.clear(); Settings.put("ready", _id()); await tr.process_frame; AudioServer.set_bus_mute(0, false); Settings.apply(); l.queue_free()
static func _race(cam: Camera3D) -> void:   # все машины, предметы, вспышки и искажения гонки
	var tr := cam.get_tree(); var box := Node3D.new(); cam.add_child(box); box.position = Vector3(0, 0, -7); var l := CanvasLayer.new(); l.layer = 1; box.add_child(l)
	for k: String in ["mad", "speed"]: var c := ColorRect.new(); c.material = Gfx.mat(k); c.set_anchors_preset(Control.PRESET_FULL_RECT); l.add_child(c)
	for i in Parts.BODY.size():
		var a := KartLook.make(Animal.KINDS[i % Animal.KINDS.size()], [i, i % Parts.WHEEL.size(), i % Parts.WING.size()]); box.add_child(a); a.position = Vector3(i % 3 - 1, i / 3 - 1, 0) * 2.2; a.wing.visible = true; a.wing.scale = Vector3.ONE; a.skin(i % 4); for g in a.sparks + a.flames: g.emitting = true
	var j := 0
	for f in ResourceLoader.list_directory("res://art"):
		if f.begins_with("it_") and f.ends_with(".res"): var m := Kit.kart(f.get_basename()); box.add_child(m); m.position = Vector3(j % 6 - 2.5, j / 6 - 1, 2.0); j += 1
	for ad in [true, false]:
		var o := MeshInstance3D.new(); o.mesh = TorusMesh.new() if ad else CylinderMesh.new(); var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.albedo_color = Color(1, 0, 0, 0.3); o.material_override = mt; box.add_child(o)
		if ad: mt.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	for k: String in Gfx.BITS: box.add_child(Gfx.bits(4, 0.5, Vector3.ONE, Vector3.UP, 1.0, Vector2.ONE, Color.WHITE, k))
	Gfx.ring(box, 2.0, Color.WHITE, 2.0); var cr := KartLook.make("clown3", [0, 0, 0]); box.add_child(cr)
	var cl := Clown.new(); box.add_child(cl); cl.show = 1.0; cl.evil = 1.0; cl.target_evil = 1.0
	for i in 6: await tr.process_frame
	box.queue_free()
