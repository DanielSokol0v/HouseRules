class_name PlayHall extends Node3D
# Холл в игре: игроки, призрак, двери, голосование, призрачные руки, комната за дверью
const DESC := {"quiz": "Телешоу Хохотуна: вопросы, блеф, беготня и кнопка. Умным скидок нет.", "casino": "Лайнер в шторм, рулетка, покер и долги. Капитан обещал, что не утонем.", "hide": "Один водит, остальные прячутся.", "king": "Колизей, клинки и трибуны, полные призраков. Помидоры прилагаются.", "shoot": "Две команды, пять карт и артефакт, который лучше не ронять.", "race": "Гробы на колёсах, заносы и рояль на голову.", "logic": "Гора, хлам и жвачка. Мост сам себя не построит.", "last": "Остров сжимается, выживет один.", "winter": "Снежки, ракеты, сани и ёлка, которую наряжают с боем. Вся деревня ваша.", "wild": "Звери дерутся лапами, стульями и сельдью. Шесть игр, пять арен, ни одной отговорки.", "secret": "Хохотун рассказывает сказку. Вы в ней фигурки, решает кубик.", "decoy": "Театр, задания и кто-то чужой в вашей компании.", "b2": "Лагерь, сломанная машина и маньяк с тесаком. Кто-то из вас.", "b3": "Старый дом, прятки и дворецкий, который всё ещё считает."}
const BELOW := {"decoy": "ПОДМЕНА", "b2": "МАНЬЯК", "b3": "ПРОКЛЯТОЕ ПОМЕСТЬЕ"}
const TRIP := {"decoy": "theatre", "race": "race", "b2": "camp", "b3": "manor", "king": "arena", "secret": "quest", "shoot": "tact", "logic": "mess", "wild": "wild", "winter": "winter", "casino": "casino", "quiz": "quiz"}   # куда ведёт дверь
const AT := {"theatre": Vector3(400, 0, 0), "race": Vector3(0, 0, 0), "camp": Vector3(0, 0, 0), "manor": Vector3(0, 0, 0), "arena": Vector3(0, 0, 0), "quest": Vector3(0, 0, 0), "tact": Vector3(0, 0, 0), "mess": Vector3(0, 0, 0), "wild": Vector3(0, 0, 0), "winter": Vector3(0, 0, 0), "casino": Vector3(0, 0, 0), "quiz": Vector3(0, 0, 0)}
var place: Place             # где мы, если не в холле
var decoy: Decoy
var race: Race
var slash: Slasher
var haunt: Haunting
var duel: Duel
var quest: Quest
var tact: Tact
var mess: Mess
var winter: Winter
var casino: Casino
var quiz: Quiz
var wild: Wild
var hall: Hall
var players := {}
var clown: Clown
var vote := {}              # door, by, votes {id: bool}, left
var _eve := 0                  # который вечер в холле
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
var _vox: AudioStreamPlayer
var _clown_t := 0.0
var _hands := {}
var _chat := 25.0
var _said := 0
var _talks := 0
var _six := -1
var _caught := {}
var _door: Dictionary
var _void: Node3D
var _mic: Label
var _keys: Label
var wheel: Wheel
var seer: Visions
var lobby: Lobby
var _btxt := ["Идём!", "Не хочу"]
var _portal: MeshInstance3D
signal menu
func me() -> Player:
	return players.get(Net.me())
func _ready() -> void:
	hall.name = "Hall"; add_child(hall)   # имя одинаковое у всех, иначе команды гостей в холле теряются
	hall.mood(0.6)
	clown = Clown.new()
	add_child(clown)
	clown.scale = Vector3.ONE * 1.8
	clown.position = Vector3(0, 3.2, -1)
	clown.rotation.y = PI
	_ui(); decoy = Decoy.new(); decoy.play = self; add_child(decoy); hud.move_child(decoy.ui, 0); race = Race.new(); race.play = self; add_child(race); slash = Slasher.new(); slash.play = self; add_child(slash); hud.move_child(slash.ui, 0); haunt = Haunting.new(); haunt.play = self; add_child(haunt); hud.move_child(haunt.ui, 0); duel = Duel.new(); duel.play = self; add_child(duel); hud.move_child(duel.ui, 0); quest = Quest.new(); quest.play = self; add_child(quest); hud.move_child(quest.ui, 0); tact = Tact.new(); tact.play = self; add_child(tact); hud.move_child(tact.ui, 0); mess = Mess.new(); mess.play = self; add_child(mess); hud.move_child(mess.ui, 0); wild = Wild.new(); wild.play = self; add_child(wild); hud.move_child(wild.ui, 0); winter = Winter.new(); winter.play = self; add_child(winter); hud.move_child(winter.ui, 0); casino = Casino.new(); casino.play = self; add_child(casino); hud.move_child(casino.ui, 0); quiz = Quiz.new(); quiz.play = self; add_child(quiz); hud.move_child(quiz.ui, 0)
	lobby = Lobby.new(); lobby.name = "Lobby"; lobby.play = self; hall.add_child(lobby)
	seer = Visions.new(); seer.play = self; add_child(seer); seer.clear(HALL_SPOTS.duplicate())
	Net.changed.connect(_sync); Net.arrived.connect(func(id: int) -> void: if multiplayer.is_server() and place and id != 1: _where.rpc_id(id, place.id)); Net.arrive()
	_sync()
	Snd.music("m_hall", -13.0)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await Warm.show(self, "hall"); create_tween().tween_property(_flash, "color:a", 0.0, 0.8)
func _sync() -> void:
	var ids: Array = Net.players.keys(); ids.sort()
	for id: int in players.keys():
		if not id in ids:
			players[id].queue_free()
			players.erase(id)
			Voice.out.erase(id)
			vote.get("votes", {}).erase(id)
			_caught.erase(id)
			if multiplayer.is_server(): decoy.gone(id); race.gone(id); slash.gone(id); haunt.gone(id); duel.gone(id); quest.gone(id); tact.gone(id); mess.gone(id); wild.gone(id); winter.gone(id); casino.gone(id); quiz.gone(id)
			if id in _hands: _hands[id].queue_free(); _hands.erase(id)
	for i in ids.size():
		if ids[i] in players: continue
		var d: Dictionary = Net.players[ids[i]]
		var p := Player.make(ids[i], d.kind, d.name)
		p.position = Intro.spot(i, ids.size()) + Vector3(0, 0.05, 0) if place == null else _start(i, ids.size())[0]
		add_child(p); _fit(p)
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
	UI.wrap(_sub)
	r.add_child(_sub)
	var k := UI.label("", 15, Color(1, 1, 1, 0.65), 500); _keys = k
	UI.pin(k, "bl", Vector2(20, 12))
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
	UI.wrap(t)
	v.add_child(t)
	var de := UI.label("", 16, Color("d8d0ff"), 500)
	de.name = "D"
	UI.wrap(de)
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
	if place: place.flicker(0.5)
	elif hall.deep > 0.5: hall.cellar.flicker(0.7)
	else: hall.fx.strike(0.9)
func title(d: String) -> String: return "ВЕРНУТЬСЯ В ХОЛЛ?" if d == "hall" else hall.NAMES[d] if d in hall.NAMES else BELOW.get(d, "? ? ?")
func doors() -> Array: return place.info.doors if place else hall.all_doors()
func hinge(d: String) -> Node3D: return place.game_doors[d] if place else hall.game_doors[d]
func stopped() -> bool: var m := get_parent(); return m._pause != null or (m._opts != null and is_instance_valid(m._opts))
func near_door() -> Dictionary:
	if me() == null: return {}
	for d: Dictionary in doors():
		var p := Vector3(d.pos[0], d.pos[1], d.pos[2])
		if me().position.distance_to(p) < 2.3: return d
	return {}
func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventKey or e is InputEventMouseButton) or not e.pressed or e.is_echo(): return
	if e is InputEventKey and e.physical_keycode == KEY_ESCAPE: menu.emit(); return
	if e.is_action("use") and vote.is_empty() and not busy:
		var d := near_door()
		if d and d.get("shut", false): Snd.play("knock", -4.0)
		elif d: ask(d.id)
		elif place == null and me() and me().position.z > 11.8 and absf(me().position.x) < 2.2: speak("exit", "laugh", 0.0)
		elif place == null: lobby.use()
	elif e.is_action("yes"): cast(true)
	elif e.is_action("no"): cast(false)
	elif e.is_action("mic"): Voice.on = not Voice.on
func _input(e: InputEvent) -> void:   # голос за возврат в холл важнее клавиш самого режима
	if vote.get("door", "") != "hall" or not (e is InputEventKey) or not e.pressed or e.is_echo() or not (e.is_action("yes") or e.is_action("no")): return
	cast(e.is_action("yes")); get_viewport().set_input_as_handled()
func quit_mode() -> void: _ask_out.rpc_id(1)
var _trail: Array[Vector3] = []   # где игрок недавно стоял на ногах
var _tr_t := 0.0
var _freed := Vector3.INF
var _free_t := -99.0
func _steps(d: float) -> void:
	_tr_t -= d; var m := me(); if _tr_t > 0.0 or m == null or place == null or not m.is_on_floor() or m.pin.is_valid() or m.frozen or not m.visible: return
	_tr_t = 0.4; if _trail.is_empty() or _trail[-1].distance_to(m.position) > 1.5: _trail.append(m.position)
	if _trail.size() > 24: _trail.pop_front()
func unstick() -> String:   # «Я застрял»: сначала туда, где недавно ходили, повторно в начало или на привал
	var m := me(); var now := Time.get_ticks_msec() / 1000.0
	if m == null or place == null or busy: return ""
	if place.id == "race": return race.unstick()
	if not m.visible or m.grabbed or m.pin.is_valid() and not place.id in ["mess", "wild", "winter", "casino", "quiz"]: return "Сейчас нельзя"
	if now - _free_t < 8.0: return "Подождите несколько секунд"
	var again := m.position.distance_to(_freed) < 6.0 and now - _free_t < 90.0; _free_t = now; var to := Vector3.INF
	if not again: for i in range(_trail.size() - 1, -1, -1): if _trail[i].distance_to(m.position) > 4.0: to = _trail[i]; break
	if to == Vector3.INF:
		if place.id == "mess": mess.me_.home(); _trail.clear(); _freed = Vector3.INF; return "Вы у своего привала"
		if place.id in ["camp", "manor", "arena", "tact", "quest"] and m.home != Vector3(0, 0.5, 10): to = m.home
		else: var ids := players.keys(); ids.sort(); to = _start(ids.find(m.id), ids.size())[0]
		_trail.clear(); _freed = Vector3.INF
	else: _freed = to
	m.pin = Callable(); m.stun = 0.0; m.place(to + Vector3(0, 0.1, 0), m.yaw); return "Если снова застряли, нажмите ещё раз: вернём в начало" if _freed != Vector3.INF else "Вы в начале"
func to_center() -> void:   # застряли в холле: вернуться на начальное место
	var m := me(); if m == null or place or busy or m.grabbed: return
	var ids := players.keys(); ids.sort(); m.frozen = false; m.pin = Callable(); m.place(Intro.spot(ids.find(m.id), ids.size()) + Vector3(0, 0.05, 0), 0.0); m.cam.current = true
@rpc("any_peer", "call_local", "reliable") func _ask_out() -> void:   # кто угодно предлагает закончить режим раньше срока
	if not multiplayer.is_server() or vote or busy or place == null: return
	var by := multiplayer.get_remote_sender_id()
	if by == 0: by = 1
	if not by in Net.players: return
	_state.rpc({"door": "hall", "by": by, "votes": {by: true}, "left": 30.0}); _check()
func ask(door: String) -> void:
	_ask.rpc_id(1, door)
func cast(v: bool) -> void:
	if vote and not Net.me() in vote.votes: _cast.rpc_id(1, v)
@rpc("any_peer", "call_local", "reliable") func _ask(door: String) -> void:
	if not multiplayer.is_server() or vote or busy or not door in DESC or not Net.all_here() or not doors().any(func(q: Dictionary) -> bool: return q.id == door and not q.get("shut", false)): return
	var by := multiplayer.get_remote_sender_id()
	if by == 0: by = 1
	if not by in Net.players or not Net.players.keys().all(func(q: int) -> bool: return _landed.get(q, "hall") == (place.id if place else "hall")): return   # кто-то ещё в пути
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
	elif n * 2 >= all or y + n >= all or vote.left <= 0.0: _end.rpc(y > n and vote.door != "hall")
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
	v.get_node("T").text = title(d)
	v.get_node("D").text = ("%s предлагает закончить режим сейчас." if d == "hall" else "%s зовёт. " + String(DESC.get(d, ""))) % Net.players.get(vote.by, {"name": "Кто-то"}).name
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
	if d == "hall":
		if yes: _from = ""   # по голосованию все встают в середине холла, а не у двери
		if yes and multiplayer.is_server() and place and not busy: move_all("hall")
	elif yes and d != "": _take(d)
	else: speak("nogo", "laugh", 0.0)
func speak(n: String, pose: String, evil: float) -> void:
	var l: Dictionary = Snd.lines[n]
	_line = [l, 0.0]; _talks += 1; var my := _talks
	clown.pose = pose
	clown.target_evil = evil
	_sub.add_theme_color_override("font_color", Color("ff8a80") if evil > 0.5 else Color("a8ffc4"))
	_sub.text = String(l.text)
	if is_instance_valid(_vox) and _vox.playing: _vox.stop()
	_vox = Snd.play("v_" + n, 1.0)
	await get_tree().create_timer(float(l.len) + 0.5).timeout
	if my != _talks: return   # уже говорит другое
	_sub.text = ""
	clown.pose = "float"
	clown.target_evil = 0.0
@rpc("authority", "call_local", "reliable") func _idle(n: String) -> void:
	if _line.is_empty() and not busy: speak(n, "six7" if n == "i6" else "talk", 1.0 if n == "i5" else 0.0)
func _take(d: String) -> void:   # дверь открывается, руки вылетают за каждым
	busy = true
	_caught = {}
	for q: Dictionary in doors(): if q.id == d: _door = q
	speak("go", "point_l", 0.0); await get_tree().create_timer(1.6).timeout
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
	var sw := Gfx.sparks(70, 1.4, Vector3(0.55, 1.0, 0.05) * k, Vector3(0, 0.3, 1), 1.6, 0.06, Color(0.35, 1.0, 0.62) * 2.0, Vector3(0, 0.6, 0)); sw.preprocess = 0.0; _portal.add_child(sw); blink()
	var pl := OmniLight3D.new()
	pl.light_color = Color("5dff95")
	pl.light_energy = 3.0
	pl.omni_range = 8.0
	pl.position.z = 1.0
	_portal.add_child(pl)
	Snd.at("creak", _portal, 2.0, 1.4)
	Snd.at("hands", _portal, 2.0, 1.0, true)
	_wind(1.0); Place.leaf(hinge(d), false)   # порыв ветра отодвигает всех от двери, и створке, и рукам хватает места
	create_tween().tween_property(hinge(d), "rotation:y", _door.yaw - 1.75, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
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
		await get_tree().physics_frame; var dt := get_physics_process_delta_time(); t += dt; var gate := p + b * Vector3(0, 0.3, 0.3); _wind(1.0 if t < 14.0 else 0.0)
		for id: int in _hands.keys():
			var h: GhostHand = _hands[id]; var pl2: Player = players.get(id)
			if pl2 == null: h.queue_free(); _hands.erase(id); continue
			if not id in _caught:
				var aim := pl2.global_position + Vector3(0, 0.55, 0); var via := _way(h.global_position, aim); var l := h.fly(via, dt); if via != aim: l = 9.0
				if pl2.mine and l < 0.45: _catch.rpc(id)
				elif multiplayer.is_server() and t > 14.0: _catch.rpc(id)
			else:
				h.closed = true
				h.speed += 9.0 * dt
				var g := _way(pl2.global_position, gate) - pl2.global_position; var l := g.length(); var near := pl2.global_position.distance_to(gate)
				pl2.global_position += g / maxf(l, 0.001) * minf(l, h.speed * 0.8 * dt) + Vector3(0, 0.012 * sin(t * 20.0), 0)
				h.global_position = pl2.global_position + Vector3(0, 0.62, 0)
				h.aim(-g / maxf(l, 0.001))
				if near < 0.7: pl2.visible = false; h.queue_free(); _hands.erase(id); Snd.at("grab", _portal, 0.0, 0.7)
	_wind(0.0); create_tween().tween_property(hinge(d), "rotation:y", _door.yaw, 0.14); await get_tree().create_timer(0.14).timeout; Snd.play("slam", 2.0); Place.leaf(hinge(d), true); _portal.queue_free(); await _go(d)
func _way(a: Vector3, b: Vector3) -> Vector3:   # между этажами руки летят по лестнице, а не сквозь пол
	if place: return b
	var st := absf(a.x + 6.5) < 1.6 and a.z < -18.8 and a.z > -28.5; var up := b.y > -3.0
	if st and not (absf(b.x + 6.5) < 1.6 and b.z < -18.8 and b.z > -28.5): return Vector3(-6.5, 1.0, -18.4) if up else Vector3(-6.5, -5.0, -29.1)
	if (a.y > -3.0) == up: return b
	return Vector3(-6.5, -4.6, -28.1) if up else Vector3(-6.5, 1.0, -19.1)
func _sole(q: Vector3) -> String:   # холл и подвал под ним
	if q.y < -0.15: return "step"
	if q.y > 3.0 and (absf(absf(q.x) - 8.5) < 0.8 or q.z < -11.0): return "soft"
	if q.y > 0.12: return "soft" if absf(q.x) < 1.35 else "wood"
	return "soft" if absf(q.x) < 1.35 else "step"
func _below() -> void:   # этаж решает, что играет и где Хохотун
	var b := hall.deep > (0.25 if _low else 0.75); if b == _low: return
	_low = b; Snd.music("m_hall_dark" if b else "m_hall2" if _eve % 2 else "m_hall", -16.0 if b else -13.0, 2.5); var c := Hall.CELLAR; clown.position = c + Vector3(0, 2.6, -8.0) if b else Vector3(0, 3.2, -1)
	if b and not _been: _been = true; speak("b1", "talk", 1.0)
var _low := false
func _wind(k: float) -> void:   # не подпускает к открытой двери тех, кого ещё не схватили
	var m := me(); if m == null: return
	m.gust = Vector3.ZERO; if k <= 0.0 or m.id in _caught: return
	var q := Basis(Vector3.UP, _door.yaw).inverse() * (m.global_position - Vector3(_door.pos[0], _door.pos[1], _door.pos[2])); var far := 2.4 * float(_door.get("big", 1.0))
	if q.z < far and q.z > -1.0 and absf(q.x) < 1.9 and absf(q.y) < 1.5: m.gust = Basis(Vector3.UP, _door.yaw) * Vector3(0, 0, 1) * 7.0 * clampf((far - q.z) / 0.8, 0.15, 1.0)
@rpc("any_peer", "call_local", "reliable") func _catch(id: int) -> void:
	var s := multiplayer.get_remote_sender_id()
	if s != id and s != 1: return
	if id in _caught or not id in players: return
	_caught[id] = true; players[id].grabbed = true; players[id].drag = Basis(Vector3.UP, _door.yaw) * Vector3(0, 0, 1); players[id].first = false; Snd.at("grab", players[id], 2.0); Snd.at("gasp", players[id], 0.0, randf_range(0.9, 1.4))
func _start(i: int, n: int) -> Array:   # где встать после перехода: место и куда смотреть
	if place and place.id == "race": return [Vector3(i * 1.5, -300, 0), 0.0]
	if place and place.id == "camp": var a := i * TAU / n; return [Vector3(sin(a) * 3.6, 0.1, cos(a) * 3.6), a]
	if place and place.id == "arena": var a := i * TAU / n; return [Vector3(sin(a) * 5.6, 0.1, cos(a) * 5.6), a]
	if place and place.id == "quest": var a := (i + 0.5) * TAU / n; return [QuestPlace.STUDY + Vector3(sin(a) * 3.2, 0.1, cos(a) * 3.2), a]
	if place and place.id == "tact": return [Vector3((i % 6 - 2.5) * 0.9, 0.1, 2.0 + (i / 6) * 1.2), 0.0]
	if place and place.id == "mess": var c: Array = place.info.camps[0]; var bs := Basis(Vector3.UP, c[3]); return [Vector3(c[0], c[1], c[2]) + bs * Vector3((i % 4 - 1.5) * 0.9, 0.3, 1.0 + (i / 4) * 0.9), c[3] + PI / 2]
	if place and place.id in ["wild", "winter", "casino", "quiz"]: return [(place as WildPlace).spot(i) + Vector3(0, 0.2, 0), i * TAU / n]
	if place and place.id == "manor": return [Vector3((i % 4 - 1.5) * 1.1, 0.1, 7.6 - (i / 4) * 1.1), 0.0]
	if place and place.id == "theatre": var a := i * TAU / n; return [AT.theatre + Vector3(sin(a) * 2.5, 0.05, 20 + cos(a) * 2.5), a]
	var q: Dictionary
	for d: Dictionary in doors(): if d.id == _from: q = d
	if q.is_empty(): return [Intro.spot(i, n) + Vector3(0, 0.05, 0), 0.0]
	return [Vector3(q.pos[0], q.pos[1] + 0.1, q.pos[2]) + Basis(Vector3.UP, q.yaw) * Vector3((i % 4 - 1.5) * 0.75, 0, 1.3 + (i / 4) * 0.75), q.yaw + PI]
func _fit(p: Player) -> void:   # игрок под новое место
	p.grabbed = false; p.visible = place == null or place.id != "race"; p.process_mode = PROCESS_MODE_DISABLED if place and place.id == "race" else PROCESS_MODE_INHERIT; p.indoors = place == null; p.lock_first = place != null and place.id == "theatre"; p.low = -14.0 if place == null else -8.0; p.box = AABB(Vector3(-11.5, 0, -19), Vector3(23, 9, 32.5)) if place == null else AABB(Vector3(-55, -6, -46), Vector3(110, 30, 110)) if place.id == "camp" else AABB(Vector3(-15, -3.4, -10), Vector3(30, 14, 20)) if place.id == "manor" else AABB(Vector3(-17, 0, -17), Vector3(34, 12, 34)) if place.id == "arena" else AABB(place.position + Vector3(-19, 0, -15), Vector3(38, 8, 38)); p.home = _start(0, 1)[0] if place else Vector3(0, 0.5, 10); p.tag(true)
	p.floor_kind = _sole if place == null else slash._sole if place.id == "camp" else haunt._sole if place.id == "manor" else duel._sole if place.id == "arena" else (place as TactPlace).sole if place.id == "tact" else (place as MessPlace).sole if place.id == "mess" else (place as WildPlace).sole if place.id in ["wild", "winter", "casino", "quiz"] else (func(q: Vector3) -> String: q -= AT.theatre; return "wood" if q.y > 0.3 or absf(q.x) > 8.0 or q.z < -12.0 else "soft")
func land(n: String) -> void:   # вся компания оказывается в другом месте; экран в это время чёрный
	busy = true; _flash.color = Color(0, 0, 0, 1); await get_tree().process_frame; await get_tree().process_frame   # сначала чернота, потом разборка
	if place and place.id == "theatre": decoy.leave()
	if place and place.id == "race": race.leave()
	if place and place.id == "camp": slash.leave()
	if place and place.id == "manor": haunt.leave()
	if place and place.id == "arena": duel.leave()
	if place and place.id == "quest": quest.leave()
	if place and place.id == "tact": tact.leave()
	if place and place.id == "mess": mess.leave()
	if place and place.id == "wild": wild.leave()
	if place and place.id == "winter": winter.leave()
	if place and place.id == "casino": casino.leave()
	if place and place.id == "quiz": quiz.leave()
	if vote.get("door", "") == "hall": vote = {}; _panel.visible = false
	if place: remove_child(place); place.queue_free(); place = null; await get_tree().process_frame; await get_tree().process_frame
	Warm.leave(n)
	var up := n == "hall"; hall.visible = up; hall.fx.hush(not up); _trail.clear(); hall.process_mode = Node.PROCESS_MODE_INHERIT if up else Node.PROCESS_MODE_DISABLED; clown.visible = up
	if up: _low = false; hall.we.environment = hall.env; hall.mood(0.6); hall.fx.set_process(true)
	else: place = RacePlace.create() if n == "race" else CampPlace.create() if n == "camp" else ManorPlace.create() if n == "manor" else ArenaPlace.create() if n == "arena" else QuestPlace.create() if n == "quest" else TactPlace.create() if n == "tact" else MessPlace.create() if n == "mess" else WildPlace.create() if n == "wild" else WinterPlace.create() if n == "winter" else CasinoPlace.create() if n == "casino" else QuizPlace.create() if n == "quiz" else Place.make(n); place.position = AT[n]; add_child(place); hall.we.environment = place.env
	var ids := players.keys(); ids.sort()
	for i in ids.size(): var p: Player = players[ids[i]]; var s := _start(i, ids.size()); p.place(s[0], s[1]); _fit(p); if not up and p.mine: p.first = true
	var sp: Array[Vector3] = []
	if up: sp = HALL_SPOTS.duplicate()
	elif not n in ["camp", "manor", "arena", "quest", "tact", "mess", "wild", "winter", "casino", "quiz"]: for v: Array in ([[-18, 0, -14], [18, 0, -14], [-10, 0, -10.5], [10, 0, -10.5], [-10, 0, 15], [10, 0, 15], [0, 0.6, -11], [-7, 0, 14.8], [7, 0, 14.8], [-14, 0, 5], [14, 0, 14.5]]): sp.append(Vector3(v[0], v[1], v[2]) + AT[n])
	seer.clear(sp, Vector2(45.0, 100.0) if up else Vector2(25.0, 60.0)); _eve += int(up); Snd.music(("m_hall2" if _eve % 2 else "m_hall") if up else "m_garage" if n == "race" else "m_hall_dark", -13.0 if up or n == "race" else -17.0); busy = false
	if n == "theatre":
		if multiplayer.is_server(): decoy.opening()
		decoy.arrived()
	elif n == "race":
		if multiplayer.is_server(): race.opening()
		race.arrived()
	elif n == "camp":
		if multiplayer.is_server(): slash.opening()
		slash.arrived()
	elif n == "manor":
		if multiplayer.is_server(): haunt.opening()
		haunt.arrived()
	elif n == "arena":
		if multiplayer.is_server(): duel.opening()
		duel.arrived()
	elif n == "quest":
		if multiplayer.is_server(): quest.opening()
		quest.arrived()
	elif n == "tact":
		if multiplayer.is_server(): tact.opening()
		tact.arrived()
	elif n == "mess":
		if multiplayer.is_server(): mess.opening()
		mess.arrived()
	elif n == "wild":
		if multiplayer.is_server(): wild.opening()
		wild.arrived()
	elif n == "winter":
		if multiplayer.is_server(): winter.opening()
		winter.arrived()
	elif n == "casino":
		if multiplayer.is_server(): casino.opening()
		casino.arrived()
	elif n == "quiz":
		if multiplayer.is_server(): quiz.opening()
		quiz.arrived()
	_down.rpc_id(1, n); if _due != "" and _due != n: var x := _due; _due = ""; land(x); return
	_due = ""
	if me(): me().frozen = n == "race"; if n != "race": me().cam.current = true
	if up and not stopped(): Input.mouse_mode = Input.MOUSE_MODE_CAPTURED   # после итогов режима курсор оставался свободным, и ходить было нельзя
	if multiplayer.is_server(): for id: int in Net.here: if id != 1 and id in Net.players: _where.rpc_id(id, n)
	if n in ["theatre", "camp", "manor", "arena", "quest", "tact", "mess", "wild", "winter", "casino", "quiz"]: await Warm.show(self, n)
	await get_tree().create_timer(0.35).timeout; create_tween().tween_property(_flash, "color:a", 0.0, 0.6)
var _been := false
var _from := ""              # из какой двери вернулись: у неё и появимся
var _landed := {}           # у хозяина: кто уже где
var _due := ""
@rpc("any_peer", "call_local", "reliable") func _down(n: String) -> void:
	var s := multiplayer.get_remote_sender_id(); _landed[s if s else 1] = n
const HALL_SPOTS: Array[Vector3] = [Vector3(-9.5, 4.2, -12.0), Vector3(9.5, 4.2, -12.0), Vector3(-9.5, 4.2, 3.0), Vector3(9.5, 4.2, 3.0), Vector3(0, 4.2, -18.1), Vector3(-10.5, 0, -10.3), Vector3(10.5, 0, -10.3), Vector3(5.0, 4.2, -17.9)]
func move_all(n: String) -> void:   # хозяин переводит всех сразу
	if multiplayer.is_server(): decoy.close(); race.close(); slash.close(); haunt.close(); duel.close(); quest.close(); tact.close(); mess.close(); wild.close(); winter.close(); casino.close(); quiz.close(); land(n)
@rpc("authority", "call_remote", "reliable") func _where(n: String) -> void:   # кто отстал или пришёл позже, догоняет
	if busy: _due = n; return
	if n == (place.id if place else "hall"): return
	_flash.color.a = 1.0; land(n)
func _go(d: String) -> void:
	var t := create_tween(); t.tween_property(_flash, "color:a", 1.0, 0.25); await t.finished
	_from = d; if d in TRIP: await land(TRIP[d]); return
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
	sg.text = title(d) + "\nскоро открытие"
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
	_clown_t += d; _steps(d)
	if vote:
		vote.left -= d
		_left.text = "Осталось %d с. Решает большинство." % maxi(0, ceili(vote.left))
		if multiplayer.is_server() and vote.left <= 0.0: _check()
	if _void == null or not is_instance_valid(_void):
		var u := _clown_t * 0.16
		if place == null: _below(); if me(): me().box = AABB(Hall.CELLAR + Vector3(-6, 0, -10.5), Vector3(12, 4, 18)) if me().position.y < -3.0 else AABB(Vector3(-11.5, 0, -19), Vector3(23, 9, 32.5))
		var ct := Vector3(sin(u) * 4.6, 2.9 + sin(u * 2.3) * 0.5, 1.0 + cos(u * 1.3) * 5.0) if place or not _low else Hall.CELLAR + Vector3(sin(u) * 2.6, 2.05 + sin(u * 2.3) * 0.25, -3.0 + cos(u * 1.3) * 4.6)
		clown.position = clown.position.lerp(ct, 1.0 - exp(-1.2 * d)); if _low and place == null and _line.is_empty(): clown.target_evil = 1.0
		if me():
			clown.look_at_pos = me().position + Vector3(0, 1, 0)
			var g := me().position - clown.position
			clown.rotation.y = lerp_angle(clown.rotation.y, atan2(-g.x, -g.z), 1.0 - exp(-2.0 * d))
	if multiplayer.is_server() and vote.is_empty() and not busy and place == null and _line.is_empty():   # хозяин дома сам вставляет словечко
		_chat -= d
		if _chat < 0.0: _chat = randf_range(45.0, 80.0); var q: String = ["i1", "i2", "i3", "i4", "i5"][(randi() % 4 + _said + 1) % 5]; _said = int(q[1]) - 1; _idle.rpc(q)
	if _line.size():
		_line[1] += d; clown.voice(_line[0], _line[1])
		if _line[1] > float(_line[0].len) + 0.5: _line = []
	elif clown.pose == "float" and fmod(_clown_t, 22.0) > 14.0 and not _low:
		clown.pose = "six7" if int(_clown_t / 22.0) % 3 == 1 else "juggle"; if clown.pose == "six7" and int(_clown_t / 22.0) % 6 == 1 and _six != int(_clown_t / 22.0) and multiplayer.is_server() and doors().size(): _six = int(_clown_t / 22.0); _idle.rpc("i6")
	elif clown.pose in ["juggle", "six7"] and (fmod(_clown_t, 22.0) < 14.0 or _low): clown.pose = "float"
	var nd := near_door() if vote.is_empty() and not busy else {}
	if nd.is_empty() and place == null and vote.is_empty() and not busy and lobby.hint() != "": _hint.text = lobby.hint()
	else: _hint.text = Settings.key("use") + "  открыть дверь «%s»" % title(nd.id).capitalize() if nd and not nd.get("shut", false) else "Заколочено. Кто-то дышит с той стороны" if nd else decoy.hint() if decoy.on() else slash.hint() if slash.on() else haunt.hint() if haunt.on() else quest.hint() if quest.here() else "" if tact.here() or mess.here() or wild.here() or winter.here() or casino.here() or quiz.here() else Settings.key("use") + "  выйти из дома" if place == null and me() and not busy and me().position.z > 11.8 and absf(me().position.x) < 2.2 else ""
	_keys.visible = not race.here() and not tact.here() and not mess.here() and not wild.here() and not winter.here() and not casino.here() and not quiz.here() and not (quest.here() and (quest.phase == "tale" or quest.ui.busy() or quest.in_fray(Net.me()))); _keys.text = ("" if duel.here() else "%s вид    %s фонарик    " % [Settings.key("view"), Settings.key("torch")]) + "%s эмоции    %s микрофон    Esc меню" % [Settings.key("wheel"), Settings.key("mic")]
	if quest.here(): if quest.phase == "play" and _sub.text != "" and _line and _line[0] == Snd.lines.get(Tale.STORIES.get(quest.pub.get("story", ""), {"voice": ""}).voice): _line = []; _sub.text = ""; if is_instance_valid(_vox): _vox.stop()
	if quest.here():
		var q: bool = quest.phase in ["play", "over"] or (quest.phase == "wait" and quest.ui.panel); _sub.anchor_top = 0.0 if q else 1.0; _sub.anchor_bottom = _sub.anchor_top; _sub.grow_vertical = Control.GROW_DIRECTION_END if q else Control.GROW_DIRECTION_BEGIN; _sub.offset_bottom = (150.0 if quest.in_fray(Net.me()) else 88.0 if quest.phase == "play" else 8.0) if q else -_sub.get_parent_area_size().y * 0.095; _sub.offset_top = _sub.offset_bottom
	elif quiz.here(): _sub.offset_top = -210; _sub.offset_bottom = -160   # выше поля для ответа
	elif _sub.anchor_top != 1.0 or _sub.offset_bottom != -70.0: _sub.anchor_top = 1.0; _sub.anchor_bottom = 1.0; _sub.grow_vertical = Control.GROW_DIRECTION_END; _sub.offset_top = -120; _sub.offset_bottom = -70
	_mic.text = "Микрофон выключен (%s)" % Settings.key("mic") if not Voice.on else "Зажмите %s, чтобы говорить" % Settings.key("talk") if Settings.v.ptt and not Voice.pressed() else "Микрофон включён" + ("" if Voice.level < 0.05 else ": " + ["шёпот", "говорите", "КРИК"][Voice.manner])
	var m := me()
	if m and not m.bot:
		var can: bool = not m.frozen and not m.grabbed and not busy and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		if can and Input.is_action_just_pressed("wheel"): wheel.kind = m.kind; wheel.open(); m.wheel = wheel
		elif wheel.visible and (not can or not Input.is_action_pressed("wheel")):
			var q := wheel.shut(); m.wheel = null
			if q != "" and can: m.emote(q)
	_mic.modulate = Color(1, 1, 1, 0.6) if not Voice.on else Color("8dffb0")
