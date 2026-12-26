class_name Warm
# чтобы не дёргалось: модели читаются с диска заранее, в фоне, а редкие вещи один раз рисуются крошечными, пока экран чёрный
static var _keep := {}      # что уже прочитано
static var _ask: Array[String] = []
static func load_all() -> void:
	if _ask or DisplayServer.get_name() == "headless": return
	for f in ResourceLoader.list_directory("res://art"):
		var n := f.get_basename(); if not f.ends_with(".res"): continue
		if n.begins_with("trk_"): continue   # трассы читаются на своём экране загрузки
		_ask.append("res://art/" + f)
	_pump.call_deferred()
static func _pump() -> void:   # по четыре файла за раз
	var tr: SceneTree = Engine.get_main_loop(); var i := 0; var run: Array[String] = []
	while i < _ask.size() or run:
		while run.size() < 4 and i < _ask.size():
			if not ResourceLoader.has_cached(_ask[i]) and ResourceLoader.load_threaded_request(_ask[i]) == OK: run.append(_ask[i])
			i += 1
		for p: String in run.duplicate():
			var s := ResourceLoader.load_threaded_get_status(p)
			if s == ResourceLoader.THREAD_LOAD_LOADED: _keep[p] = ResourceLoader.load_threaded_get(p); run.erase(p)
			elif s != ResourceLoader.THREAD_LOAD_IN_PROGRESS: run.erase(p)
		await tr.process_frame
static var _done := {}
static func show(host: Node3D, what: String) -> void:   # what: hall, theatre
	if what in _done or DisplayServer.get_name() == "headless": return
	_done[what] = true; var cam := host.get_viewport().get_camera_3d(); if cam == null: return
	var box := Node3D.new(); cam.add_child(box); box.position = Vector3(0, 0, -0.6); box.scale = Vector3.ONE * 0.004; var tr := host.get_tree()
	if what == "hall":
		var h := GhostHand.new(); box.add_child(h); h.position.x = 1.0; var h2 := GhostHand.new(); box.add_child(h2); h2.closed = true
		var q := MeshInstance3D.new(); q.mesh = QuadMesh.new(); q.material_override = Gfx.mat("portal"); box.add_child(q)
		var sp := Gfx.sparks(8, 0.5, Vector3.ONE, Vector3.UP, 1.0, 0.1, Color.GREEN); box.add_child(sp); box.add_child(Horror.new()); var t := Torch.new(); t.mine = true; t.lit = true; box.add_child(t); var b := Animal.make("dog"); b.mood = "startle"; box.add_child(b)
	elif what == "theatre":
		var b := Animal.make("tiger"); box.add_child(b); b.fluff = false; b.mesh.material_override = GhostHand.skin(); Rip.start(box, b)
		for k: String in ["wires", "lights", "mirror", "decor"]:
			var u := TaskUI.make(k); u.quiet = true; u.visible = false; var l := CanvasLayer.new(); l.visible = false; l.add_child(u); box.add_child(l)
			await tr.process_frame; await tr.process_frame; if is_instance_valid(l): l.queue_free()
	for i in 4: await tr.process_frame
	if not is_instance_valid(box): return
	for b in box.get_children():
		if b is Animal: b.mesh.material_override = null   # иначе движок ругается при удалении
	await tr.process_frame; if is_instance_valid(box): box.queue_free()
