extends Node
# меню -> комната ожидания -> заставка -> холл
var out: Outside
var hall: Hall
var intro: Intro
var play: PlayHall
var ui: Control
var _layer := CanvasLayer.new()
var _cam: Camera3D
var _t := 0.0
var _stage: Node3D
var _msg: Label
var _skips := {}
var _skip_l: Label
var _pause: Control
var _in_room := false
func _ready() -> void:
	Gfx.start()
	RenderingServer.set_default_clear_color(Color("04040c"))
	_layer.layer = 10
	add_child(_layer)
	_msg = UI.label("", 20, Color("ffb0a8"))
	_msg.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_msg.offset_top = -56
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_layer.add_child(_msg)
	Voice.heard.connect(func(i: int, lv: float, mn: int) -> void:
		if _stage and _in_room:
			var a: Animal = _stage.get_node_or_null("A%d" % i)
			if a: a.talk = lv; a.manner = mn)
	Net.changed.connect(_room); Net.failed.connect(func(w: String) -> void: menu(); say(w)); Net.ended.connect(func(w: String) -> void: menu(); say(w)); Net.begin.connect(_begin); menu()
	if FileAccess.file_exists("res://tests/auto.gd") and "--auto" in OS.get_cmdline_user_args(): var a := Node.new(); a.set_script(load("res://tests/auto.gd")); a.name = "Auto"; add_child(a)
func say(t: String) -> void:
	_msg.text = t
	await get_tree().create_timer(6.0).timeout
	if _msg.text == t: _msg.text = ""
func _clear() -> void:
	for n in [ui, intro, play, _stage, _pause, _skip_l]:
		if n and is_instance_valid(n): n.queue_free()
	ui = null; intro = null; play = null; _stage = null; _pause = null; _skip_l = null
func _yard() -> void:
	_stage = Node3D.new()
	add_child(_stage)
	out = Outside.new()
	_stage.add_child(out)
	out.lit(0.75)
	_cam = Camera3D.new()
	_cam.fov = 52
	_stage.add_child(_cam)
	_cam.current = true
	var b := Kit.model("bus", false, false)
	b.position = Vector3(6.4, 0, 17.5)
	b.rotation.y = 0.55
	_stage.add_child(b)
	var sp := SpotLight3D.new()
	sp.position = Vector3(-3, 6, 21)
	_stage.add_child(sp)
	sp.look_at(Vector3(0, 0.5, 13))
	sp.light_color = Color("ffd9a0")
	sp.light_energy = 6.0
	sp.spot_range = 20
	sp.spot_angle = 34
func menu() -> void:
	Net.stop()
	_in_room = false
	_clear()
	_yard()
	Snd.music("m_arrive", -12.0)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	ui = Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(ui)
	var v := VBoxContainer.new()
	v.position = Vector2(70, 90)
	v.custom_minimum_size.x = 400
	v.add_theme_constant_override("separation", 12)
	ui.add_child(v)
	v.add_child(UI.label("HOUSE", 74, UI.GOLD, 900))
	var t2 := UI.label("RULES", 74, Color("a8ffc4"), 900)
	v.add_child(t2)
	var sp := Control.new()
	sp.custom_minimum_size.y = 14
	v.add_child(sp)
	var nm := LineEdit.new(); nm.text = Net.my_name; nm.placeholder_text = "Ваше имя"; nm.max_length = 16; _field(nm); nm.text_changed.connect(func(s: String) -> void: Net.my_name = s); v.add_child(nm)
	if Net.steam_ok: v.add_child(UI.button("Играть с друзьями в Steam", func() -> void: say("Создаю комнату..."); Net.host_steam(), Color("2c9a58")))
	v.add_child(UI.button("Создать комнату по сети", func() -> void: Net.host()))
	var h := HBoxContainer.new()
	v.add_child(h)
	var ip := LineEdit.new()
	ip.placeholder_text = "Адрес друга"
	ip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_field(ip)
	h.add_child(ip)
	h.add_child(UI.button("Войти", func() -> void: if Net.join(ip.text.strip_edges() if ip.text.strip_edges() != "" else "127.0.0.1"): say("Подключаюсь...")))
	v.add_child(_gfx())
	v.add_child(UI.button("Выход", func() -> void: get_tree().quit(), Color("6a3050")))
func _gfx() -> Button:   # переключатель графики для слабых компьютеров
	var b := UI.button("", func() -> void: pass, Color("3a4a80"), 17); var t := func() -> void: b.text = "Графика: красиво" if Gfx.high else "Графика: быстро"
	t.call(); b.pressed.connect(func() -> void: Gfx.toggle(); t.call()); return b
func _field(e: LineEdit) -> void:
	e.add_theme_font_override("font", UI.bold(600))
	e.add_theme_font_size_override("font_size", 20)
	for s in ["normal", "focus"]: e.add_theme_stylebox_override(s, UI.box(Color(0.08, 0.06, 0.18, 0.88), 14, 2, Color("6a4fd0") if s == "normal" else UI.GOLD, 12))
func _room() -> void:   # список игроков поменялся
	if Net.playing or not Net.online(): return
	if not _in_room: _in_room = true; _clear(); _yard(); Snd.music("m_arrive", -12.0); _msg.text = ""
	if ui: ui.queue_free()
	ui = Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(ui)
	var n := Net.players.size()
	var v := VBoxContainer.new()
	v.position = Vector2(50, 40)
	v.custom_minimum_size.x = 330
	v.add_theme_constant_override("separation", 10)
	ui.add_child(v)
	v.add_child(UI.label("Компания: %d из %d" % [n, Net.MAX], 34, UI.GOLD, 850)); var ids: Array = Net.players.keys(); ids.sort()
	if Net.lobby: v.add_child(UI.button("Позвать друзей", Net.invite, Color("2c9a58")))
	elif Net.is_host(): v.add_child(UI.label("Адрес для друзей:\n" + "\n".join(Net.addresses()), 17, Color("d8d0ff"), 500))
	var mic := UI.button("Микрофон: включён" if Voice.on else "Микрофон: выключен", func() -> void: Voice.on = not Voice.on; _room(), Color("3a6fb0") if Voice.on else Color("4a4460")); v.add_child(mic)
	if Net.is_host(): var b := UI.button("Поехали!" if n >= Net.MIN or Net.solo else "Нужен ещё хотя бы один", Net.start, Color("e0772a"), 26); b.disabled = not Net.can_start(); v.add_child(b)
	else: v.add_child(UI.label("Ждём, когда хозяин нажмёт «Поехали!»", 18, Color("d8d0ff"), 550))
	v.add_child(UI.button("Выйти", menu, Color("6a3050"), 17))
	for c in _stage.get_children():
		if c is Animal: c.queue_free()
	for i in ids.size():
		var p: Dictionary = Net.players[ids[i]]
		var a := Animal.make(p.kind)
		var row := i / 6
		_stage.add_child(a)
		a.mesh.layers = 8
		a.mesh.layers = 8
		a.position = Vector3((i % 6 - (mini(6, n - row * 6) - 1) * 0.5) * 1.05 + 1.0, 0.02, 13.6 - row * 1.3)
		a.rotation.y = PI
		a.mood = "wave" if ids[i] == Net.me() else "idle"
		a.name = "A%d" % ids[i]
		var l := Label3D.new()
		l.text = p.name
		l.font = UI.bold(700)
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.position.y = 1.5
		l.pixel_size = 0.004
		l.font_size = 40
		l.outline_size = 12
		l.modulate = Color(Animal.TINT[p.kind]).lightened(0.35)
		a.add_child(l)
func _begin() -> void:
	_clear()
	_in_room = false
	_skips = {}
	hall = Hall.new()
	if Net.late: _hall(); return
	intro = Intro.new()
	intro.out = Outside.new()
	intro.hall = hall
	var ids: Array = Net.players.keys()
	ids.sort()
	for id: int in ids: intro.kinds.append(Net.players[id].kind); intro.names.append(Net.players[id].name)
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--only="): intro.only = x.get_slice("=", 1); intro.skip = true
	intro.ids = ids
	add_child(intro)
	intro.done.connect(_hall)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_skip_l = UI.label("Пробел: пропустить", 16, Color(1, 1, 1, 0.6), 500)
	_skip_l.position = Vector2(1060, 20)
	_layer.add_child(_skip_l)
func _hall() -> void:
	if intro:
		if intro.out.get_parent() == null: intro.out.queue_free()
		intro.queue_free(); intro = null
	if _skip_l: _skip_l.queue_free(); _skip_l = null
	play = PlayHall.new(); play.name = "Play"; play.hall = hall; add_child(play); play.menu.connect(_menu_in)
func _menu_in() -> void:
	if _pause: _pause.queue_free(); _pause = null; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED; return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_pause = Control.new()
	_pause.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(_pause)
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0.05, 0.6)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause.add_child(bg)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.position = Vector2(480, 230)
	v.custom_minimum_size.x = 320
	v.add_theme_constant_override("separation", 12)
	_pause.add_child(v)
	v.add_child(UI.label("Пауза", 40, UI.GOLD, 850))
	v.add_child(UI.button("Продолжить", _menu_in, Color("2c9a58")))
	if Net.lobby: v.add_child(UI.button("Позвать друзей", Net.invite))
	v.add_child(_gfx())
	v.add_child(UI.button("Покинуть дом", menu, Color("6a3050")))
func _unhandled_input(e: InputEvent) -> void:
	if intro and e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_SPACE: _skip.rpc()
@rpc("any_peer", "call_local", "reliable") func _skip() -> void:   # пропуск, только если согласны все
	var id := multiplayer.get_remote_sender_id()
	if id == 0: id = Net.me()
	_skips[id] = true
	if _skip_l: _skip_l.text = "Пропустить: %d из %d" % [_skips.size(), Net.players.size()]
	if intro and _skips.size() >= Net.players.size(): intro.skip = true
func _process(d: float) -> void:
	_t += d
	if _stage and _cam:
		var f := Vector3(sin(_t * 0.12) * 1.6 + (1.0 if _in_room else 0.0), 1.7 if _in_room else 2.6 + sin(_t * 0.2) * 0.4, 18.6 if _in_room else 29.0)
		_cam.position = f
		_cam.look_at(Vector3(0.2 if _in_room else -5.0, 1.35 if _in_room else 5.2, 10.0 if _in_room else 0.0))
