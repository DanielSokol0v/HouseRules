class_name PlayHall extends Node3D
# Холл в игре: игроки, призрак, двери, голосование, призрачные руки, комната за дверью
const DESC := {"hide": "Один водит, остальные прячутся.", "king": "Залезь на вершину и никого не пускай.", "shoot": "Все против всех, кто последний, тот и мыл посуду.", "race": "Трасса, заносы и подлые сюрпризы.", "logic": "Думать придётся. Даже тебе.", "last": "Остров сжимается, выживет один.", "wild": "Добывай, строй, переживи ночь.", "horror": "Там темно. И кто-то дышит.", "secret": "Даже призрак не помнит, что там."}
const GAMES := {}           # дверь -> сцена игры; пока пусто, за дверью призрак извиняется
var hall: Hall
var players := {}
var clown: Clown
var vote := {}              # door, by, votes {id: bool}, left
var busy := false
var skip_votes := {}
var hud: CanvasLayer
var _hint: Label
var _panel: PanelContainer
var _left: Label
var _rows: Array[HFlowContainer] = []
var _btn: Array[Label] = []
var _sub: Label
var _flash: ColorRect
var _line := []
var _clown_t := 0.0
var _hands := {}
var _chat := 25.0
var _said := 0
var _talks := 0
var _caught := {}
var _door: Dictionary
var _void: Node3D
var _mic: Label
var _keys: Label
var wheel: Wheel
var seer: Visions
var _btxt := ["Идём!", "Не хочу"]
var _portal: MeshInstance3D
signal menu
func me() -> Player:
	return players.get(Net.me())
func _ready() -> void:
	add_child(hall)
	hall.mood(0.6)
	clown = Clown.new()
	add_child(clown)
	clown.scale = Vector3.ONE * 1.8
	clown.position = Vector3(0, 3.2, -1)
	clown.rotation.y = PI
	_ui()
	seer = Visions.new(); seer.play = self; add_child(seer); seer.clear([Vector3(-8.5, 4.2, -8.0), Vector3(8.5, 4.2, -8.0), Vector3(-8.5, 4.2, 3.0), Vector3(8.5, 4.2, 3.0), Vector3(0, 4.2, -12.6), Vector3(-9.0, 0, -9.8), Vector3(9.0, 0, -9.8), Vector3(5.0, 4.2, -12.4)])
	Net.changed.connect(_sync); Net.arrive()
	_sync()
	Snd.music("m_hall", -13.0)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	create_tween().tween_property(_flash, "color:a", 0.0, 0.8)
func _sync() -> void:
	var ids: Array = Net.players.keys(); ids.sort()
	for id: int in players.keys():
		if not id in ids:
			players[id].queue_free()
			players.erase(id)
			Voice.out.erase(id)
			vote.get("votes", {}).erase(id)
			_caught.erase(id)
			if id in _hands: _hands[id].queue_free(); _hands.erase(id)
	for i in ids.size():
		if ids[i] in players: continue
		var d: Dictionary = Net.players[ids[i]]
		var p := Player.make(ids[i], d.kind, d.name)
		p.position = Intro.spot(i, ids.size()) + Vector3(0, 0.05, 0)
		add_child(p)
		players[ids[i]] = p
		if p.mine: p.cam.current = true
	if vote: _show_vote()
func _ui() -> void:
	hud = CanvasLayer.new(); add_child(hud); var r := Control.new(); r.set_anchors_preset(Control.PRESET_FULL_RECT); r.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud.add_child(r)
	_hint = UI.label("", 22)
	_hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_hint.offset_top = -190
	_hint.offset_bottom = -150
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	r.add_child(_hint)
	_sub = UI.label("", 24, Color("a8ffc4"), 650)
	_sub.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_sub.offset_top = -120
	_sub.offset_bottom = -70
	_sub.offset_left = 160
	_sub.offset_right = -160
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.add_child(_sub)
	var k := UI.label("", 15, Color(1, 1, 1, 0.65), 500); _keys = k
	k.position = Vector2(20, 14)
	r.add_child(k)
	_mic = UI.label("", 17)
	_mic.position = Vector2(20, 38)
	r.add_child(_mic)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UI.box(Color(0.09, 0.06, 0.2, 0.92), 20, 3, Color("6a4fd0"), 18))
	_panel.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_panel.offset_left = -362
	_panel.offset_right = -22
	_panel.offset_top = -170
	_panel.offset_bottom = 130
	_panel.visible = false
	r.add_child(_panel)
	var v := VBoxContainer.new()
	v.name = "V"
	v.add_theme_constant_override("separation", 8)
	_panel.add_child(v)
	var t := UI.label("", 25, UI.GOLD, 850)
	t.name = "T"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	var de := UI.label("", 16, Color("d8d0ff"), 500)
	de.name = "D"
	de.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	de.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(de)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); v.add_child(h)
	for q in 2:
		var c := VBoxContainer.new()
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.alignment = BoxContainer.ALIGNMENT_END
		h.add_child(c)
		var f := HFlowContainer.new()
		f.alignment = FlowContainer.ALIGNMENT_CENTER
		f.custom_minimum_size = Vector2(140, 92)
		f.add_theme_constant_override("h_separation", 0)
		f.add_theme_constant_override("v_separation", 0)
		c.add_child(f)
		_rows.append(f)
		var b := UI.label(_btxt[q], 20, Color.WHITE, 800)
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_stylebox_override("normal", UI.box([Color("2c9a58"), Color("b8323f")][q], 13, 0, Color.WHITE, 11))
		c.add_child(b)
		_btn.append(b)
	_left = UI.label("", 15, Color(1, 1, 1, 0.75), 600); _left.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(_left)
	wheel = Wheel.new(); r.add_child(wheel)
	_flash = ColorRect.new(); _flash.color = Color.BLACK; _flash.set_anchors_preset(Control.PRESET_FULL_RECT); _flash.mouse_filter = Control.MOUSE_FILTER_IGNORE; r.add_child(_flash)
func blink() -> void:   # свет моргнул
	hall.fx.strike(0.9)
func near_door() -> Dictionary:
	if me() == null: return {}
	for d: Dictionary in hall.info.doors:
		var p := Vector3(d.pos[0], d.pos[1], d.pos[2])
		if me().position.distance_to(p) < 2.3: return d
	return {}
func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventKey or e is InputEventMouseButton) or not e.pressed or e.is_echo(): return
	if e is InputEventKey and e.physical_keycode == KEY_ESCAPE: menu.emit(); return
	if e.is_action("use") and vote.is_empty() and not busy:
		var d := near_door()
		if d: ask(d.id)
		elif me() and me().position.z > 11.8 and absf(me().position.x) < 2.2: speak("exit", "laugh", 0.0)
	elif e.is_action("yes"): cast(true)
	elif e.is_action("no"): cast(false)
	elif e.is_action("mic"): Voice.on = not Voice.on
func ask(door: String) -> void:
	_ask.rpc_id(1, door)
func cast(v: bool) -> void:
	if vote and not Net.me() in vote.votes: _cast.rpc_id(1, v)
@rpc("any_peer", "call_local", "reliable") func _ask(door: String) -> void:
	if not multiplayer.is_server() or vote or busy or not door in DESC or not Net.all_here(): return
	var by := multiplayer.get_remote_sender_id()
	if by == 0: by = 1
	if not by in Net.players: return
	_state.rpc({"door": door, "by": by, "votes": {by: true}, "left": 20.0}); _check()
@rpc("any_peer", "call_local", "reliable") func _cast(v: bool) -> void:
	if not multiplayer.is_server() or vote.is_empty(): return
	var by := multiplayer.get_remote_sender_id()
	if by == 0: by = 1
	if not by in Net.players or by in vote.votes: return
	var s := vote.duplicate(true); s.votes[by] = v; _state.rpc(s); _check()
func _check() -> void:   # только сервер: решает большинство
	if vote.is_empty(): return
	var y := 0; var n := 0; var all := Net.players.size()
	for v: bool in vote.votes.values():
		if v: y += 1
		else: n += 1
	if y * 2 > all: _end.rpc(true)
	elif n * 2 >= all or y + n >= all or vote.left <= 0.0: _end.rpc(y > n)
@rpc("authority", "call_local", "reliable") func _state(s: Dictionary) -> void:
	var fresh := vote.is_empty()
	var old: int = 0 if fresh else vote.votes.size()
	vote = s
	if fresh: Snd.play("ask", -4.0)
	elif s.votes.size() > old: Snd.play("yes" if s.votes.values()[-1] else "no", -6.0)
	_show_vote()
func _show_vote() -> void:
	var d: String = vote.door
	var v := _panel.get_node("V")
	v.get_node("T").text = hall.NAMES[d]
	v.get_node("D").text = "%s зовёт. %s" % [Net.players.get(vote.by, {"name": "Кто-то"}).name, DESC[d]]
	_panel.visible = true
	for id: int in vote.votes:
		var row := _rows[0 if vote.votes[id] else 1]; var had := false
		for c in row.get_children():
			if c.who == str(id): had = true
		if not had: row.add_child(UI.Soul.new(vote.votes[id], str(id)))
	var done: bool = Net.me() in vote.votes
	for q in 2: _btn[q].text = Settings.key(["yes", "no"][q]) + "  " + _btxt[q]
	for b in _btn: b.modulate.a = 0.45 if done else 1.0
@rpc("authority", "call_local", "reliable") func _end(yes: bool) -> void:
	var d: String = vote.get("door", ""); vote = {}; await get_tree().create_timer(0.9).timeout; _panel.visible = false
	for r in _rows:
		for c in r.get_children(): c.queue_free()
	if yes and d != "": _take(d)
	else: speak("nogo", "laugh", 0.0)
func speak(n: String, pose: String, evil: float) -> void:
	var l: Dictionary = Snd.lines[n]
	_line = [l, 0.0]; _talks += 1; var my := _talks
	clown.pose = pose
	clown.target_evil = evil
	_sub.add_theme_color_override("font_color", Color("ff8a80") if evil > 0.5 else Color("a8ffc4"))
	_sub.text = String(l.text)
	Snd.play("v_" + n, 1.0)
	await get_tree().create_timer(float(l.len) + 0.5).timeout
	if my != _talks: return   # уже говорит другое
	_sub.text = ""
	clown.pose = "float"
	clown.target_evil = 0.0
@rpc("authority", "call_local", "reliable") func _idle(n: String) -> void:
	if _line.is_empty() and not busy: speak(n, "talk", 1.0 if n == "i5" else 0.0)
func _take(d: String) -> void:   # дверь открывается, руки вылетают за каждым
	busy = true
	_caught = {}
	for q: Dictionary in hall.info.doors: if q.id == d: _door = q
	speak("go", "scare" if d == "horror" else "point_l", 1.0 if d == "horror" else 0.0); await get_tree().create_timer(1.6).timeout
	var b := Basis(Vector3.UP, _door.yaw)
	var p := Vector3(_door.pos[0], _door.pos[1], _door.pos[2])
	var k: float = _door.big
	_portal = MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(1.34, 2.3) * k
	_portal.mesh = qm
	var pm := ShaderMaterial.new()
	pm.shader = load("res://shaders/portal.gdshader")
	pm.set_shader_parameter("color", Color("4dff8f").lerp(Color(_door.color), 0.35))
	_portal.material_override = pm
	_portal.position = p + b * Vector3(0, 1.15 * k, 0.03)
	_portal.rotation.y = _door.yaw
	add_child(_portal)
	var sw := Gfx.sparks(70, 1.4, Vector3(0.55, 1.0, 0.05) * k, Vector3(0, 0.3, 1), 1.6, 0.06, Color(0.35, 1.0, 0.62) * 2.0, Vector3(0, 0.6, 0)); sw.preprocess = 0.0; _portal.add_child(sw); hall.fx.strike(0.05)
	var pl := OmniLight3D.new()
	pl.light_color = Color("5dff95")
	pl.light_energy = 3.0
	pl.omni_range = 8.0
	pl.position.z = 1.0
	_portal.add_child(pl)
	Snd.at("creak", _portal, 2.0, 1.4)
	Snd.at("hands", _portal, 2.0, 1.0, true)
	create_tween().tween_property(hall.game_doors[d], "rotation:y", _door.yaw - 1.75, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(0.7).timeout; var i := 0
	for id: int in players:
		var h := GhostHand.new()
		h.position = p + b * Vector3((i % 3 - 1) * 0.25, 0.7 + 0.35 * (i % 4), 0.05)
		h.rotation.y = _door.yaw + PI
		add_child(h)
		_hands[id] = h
		i += 1
	Snd.play("ghost", -3.0); var t := 0.0
	while _hands.size() > 0:
		await get_tree().physics_frame; var dt := get_physics_process_delta_time(); t += dt; var gate := p + b * Vector3(0, 0.3, 0.3)
		for id: int in _hands.keys():
			var h: GhostHand = _hands[id]; var pl2: Player = players.get(id)
			if pl2 == null: h.queue_free(); _hands.erase(id); continue
			if not id in _caught:
				var l := h.fly(pl2.global_position + Vector3(0, 0.55, 0), dt)
				if pl2.mine and l < 0.45: _catch.rpc(id)
				elif multiplayer.is_server() and t > 14.0: _catch.rpc(id)
			else:
				h.closed = true
				h.speed += 9.0 * dt
				var g := gate - pl2.global_position
				var l := g.length()
				pl2.global_position += g / maxf(l, 0.001) * minf(l, h.speed * 0.8 * dt) + Vector3(0, 0.012 * sin(t * 20.0), 0)
				h.global_position = pl2.global_position + Vector3(0, 0.62, 0)
				h.aim(-g / maxf(l, 0.001))
				if l < 0.7: pl2.visible = false; h.queue_free(); _hands.erase(id); Snd.at("grab", _portal, 0.0, 0.7)
	create_tween().tween_property(hall.game_doors[d], "rotation:y", _door.yaw, 0.14); await get_tree().create_timer(0.14).timeout; Snd.play("slam", 2.0); _portal.queue_free(); await _go(d)
@rpc("any_peer", "call_local", "reliable") func _catch(id: int) -> void:
	var s := multiplayer.get_remote_sender_id()
	if s != id and s != 1: return
	if id in _caught or not id in players: return
	_caught[id] = true; players[id].grabbed = true; players[id].drag = Basis(Vector3.UP, _door.yaw) * Vector3(0, 0, 1); players[id].first = false; Snd.at("grab", players[id], 2.0); Snd.at("gasp", players[id], 0.0, randf_range(0.9, 1.4))
func _go(d: String) -> void:
	var t := create_tween(); t.tween_property(_flash, "color:a", 1.0, 0.25); await t.finished
	if d in GAMES: get_tree().change_scene_to_file(GAMES[d]); return
	_void = Node3D.new()
	add_child(_void)
	hall.visible = false
	clown.reparent(_void)
	var disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 5.0
	cm.bottom_radius = 4.2
	cm.height = 0.5
	disc.mesh = cm
	disc.position = Vector3(0, 39.75, 0)
	disc.material_override = Kit.mat("floorwood", false, false)
	_void.add_child(disc)
	var ol := OmniLight3D.new()
	ol.position = Vector3(1.5, 44, 3)
	ol.omni_range = 16
	ol.light_energy = 5.0
	ol.light_color = Color(_door.color).lightened(0.4)
	_void.add_child(ol)
	var sg := Label3D.new()
	sg.text = hall.NAMES[d] + "\nскоро открытие"
	sg.font = UI.bold(850)
	sg.font_size = 90
	sg.pixel_size = 0.0065
	sg.outline_size = 24
	sg.modulate = UI.GOLD
	sg.position = Vector3(0, 45.0, -3.2)
	_void.add_child(sg)
	var c := Camera3D.new()
	c.position = Vector3(1.6, 41.7, 6.6)
	c.fov = 55
	_void.add_child(c)
	c.look_at(Vector3(0, 41.75, -0.6))
	c.current = true
	var ids := players.keys()
	ids.sort()
	for i in ids.size():
		var a := Animal.make(players[ids[i]].kind)
		_void.add_child(a)
		a.position = Vector3(0, 40, 0) + Vector3(sin(i * TAU / 12.0 - 0.9), 0, 0) * 2.6 + Vector3(0, 0, 1.0 + 0.9 * (i % 3))
		a.rotation.y = -0.9 if a.position.x < 0 else 0.9
		a.mood = "startle" if d == "horror" else "idle"
	clown.position = Vector3(0, 41.0, -1.6)
	clown.rotation.y = PI
	clown.look_at_pos = Vector3(0, 41, 6)
	var t2 := create_tween()
	t2.tween_property(_flash, "color:a", 0.0, 0.4)
	await speak("soon_horror" if d == "horror" else "soon", "scare" if d == "horror" else "talk", 1.0 if d == "horror" else 0.0)
	Snd.play("whoosh")
	var t3 := create_tween()
	t3.tween_property(_flash, "color:a", 1.0, 0.25)
	await t3.finished
	clown.reparent(self)
	_void.queue_free()
	hall.visible = true
	var b := Basis(Vector3.UP, _door.yaw)
	var i := 0
	for id: int in ids:
		if id in players:
			var pl: Player = players[id]
			pl.place(Vector3(_door.pos[0], _door.pos[1] + 0.1, _door.pos[2]) + b * Vector3((i % 4 - 1.5) * 0.75, 0, 1.3 + (i / 4) * 0.75), _door.yaw + PI)
			pl.grabbed = false
			pl.visible = true
			i += 1
	if me(): me().cam.current = true
	create_tween().tween_property(_flash, "color:a", 0.0, 0.4); busy = false
func _process(d: float) -> void:
	_clown_t += d
	if vote:
		vote.left -= d
		_left.text = "Осталось %d с. Решает большинство." % maxi(0, ceili(vote.left))
		if multiplayer.is_server() and vote.left <= 0.0: _check()
	if _void == null or not is_instance_valid(_void):
		var u := _clown_t * 0.16
		clown.position = clown.position.lerp(Vector3(sin(u) * 4.6, 2.9 + sin(u * 2.3) * 0.5, 1.0 + cos(u * 1.3) * 5.0), 1.0 - exp(-1.2 * d))
		if me():
			clown.look_at_pos = me().position + Vector3(0, 1, 0)
			var g := me().position - clown.position
			clown.rotation.y = lerp_angle(clown.rotation.y, atan2(-g.x, -g.z), 1.0 - exp(-2.0 * d))
	if multiplayer.is_server() and vote.is_empty() and not busy and _line.is_empty():   # хозяин дома сам вставляет словечко
		_chat -= d
		if _chat < 0.0: _chat = randf_range(45.0, 80.0); var q: String = ["i1", "i2", "i3", "i4", "i5"][(randi() % 4 + _said + 1) % 5]; _said = int(q[1]) - 1; _idle.rpc(q)
	if _line.size():
		_line[1] += d; clown.voice(_line[0], _line[1])
		if _line[1] > float(_line[0].len) + 0.5: _line = []
	elif clown.pose == "float" and fmod(_clown_t, 22.0) > 16.0: clown.pose = "juggle"
	elif clown.pose == "juggle" and fmod(_clown_t, 22.0) < 16.0: clown.pose = "float"
	var nd := near_door() if vote.is_empty() and not busy else {}
	_hint.text = Settings.key("use") + "  открыть дверь «%s»" % hall.NAMES[nd.id].capitalize() if nd else Settings.key("use") + "  выйти из дома" if me() and not busy and me().position.z > 11.8 and absf(me().position.x) < 2.2 else ""
	_keys.text = "%s вид    %s фонарик    %s эмоции    %s микрофон    Esc меню" % [Settings.key("view"), Settings.key("torch"), Settings.key("wheel"), Settings.key("mic")]
	_mic.text = "Микрофон выключен (%s)" % Settings.key("mic") if not Voice.on else "Зажмите %s, чтобы говорить" % Settings.key("talk") if Settings.v.ptt and not Voice.pressed() else "Микрофон включён" + ("" if Voice.level < 0.05 else ": " + ["шёпот", "говорите", "КРИК"][Voice.manner])
	var m := me()
	if m and not m.bot:
		var can: bool = not m.frozen and not m.grabbed and not busy and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		if can and Input.is_action_just_pressed("wheel"): wheel.kind = m.kind; wheel.open(); m.wheel = wheel
		elif wheel.visible and (not can or not Input.is_action_pressed("wheel")):
			var q := wheel.shut(); m.wheel = null
			if q != "" and can: m.emote(q)
	_mic.modulate = Color(1, 1, 1, 0.6) if not Voice.on else Color("8dffb0")
