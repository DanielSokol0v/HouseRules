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
var _opts: SettingsUI
var _mates: PanelContainer
var _fps: Label
var _tab: Pings
func _ready() -> void:
	Gfx.start(); Warm.load_all(); if DisplayServer.get_name() != "headless" and not "--prof" in OS.get_cmdline_user_args(): add_child(AutoRes.new())
	_fps = UI.label("", 16, Color("8dffb0")); UI.pin(_fps, "br", Vector2(12, 6)); var fl := CanvasLayer.new(); fl.layer = 20; add_child(fl); fl.add_child(_fps)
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
	Net.steam_up.connect(func() -> void:
		if Net.online() or play or intro: return
		if _opts and is_instance_valid(_opts): _opts.closed.connect(menu)
		else: menu()
		say("Steam подключился, можно играть через интернет."))
	Net.changed.connect(_room); Net.failed.connect(func(w: String) -> void: menu(); say(w)); Net.ended.connect(func(w: String) -> void: menu(); say(w)); Net.begin.connect(_begin); Net.trying.connect(say); Net.changed.connect(_skip_sum)
	_tab = Pings.new(); _layer.add_child(_tab)
	if Warm.need(): await Warm.first(self)
	menu()
	if ResourceLoader.exists("res://tests/auto.gd") and "--auto" in OS.get_cmdline_user_args(): var a := Node.new(); a.set_script(load("res://tests/auto.gd")); a.name = "Auto"; add_child(a)
func say(t: String) -> void:
	_msg.text = t
	await get_tree().create_timer(6.0).timeout
	if _msg.text == t: _msg.text = ""
func _clear() -> void:
	for n in [_opts, _mates, ui, intro, play, _stage, _pause, _skip_l]:
		if n and is_instance_valid(n): n.queue_free()
	_opts = null; _mates = null; ui = null; intro = null; play = null; _stage = null; _pause = null; _skip_l = null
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
	b.position = Vector3(8.6, 0, 13.5)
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
	UI.pin(v, "l", Vector2(70, 0))
	v.custom_minimum_size.x = 400
	v.add_theme_constant_override("separation", 7)
	ui.add_child(v)
	v.add_child(UI.label("HOUSE", 74, UI.GOLD, 900))
	var t2 := UI.label("RULES", 74, Color("a8ffc4"), 900)
	v.add_child(t2)
	var sp := Control.new()
	sp.custom_minimum_size.y = 2
	v.add_child(sp)
	v.add_child(UI.label("Ваше имя", 15, Color(1, 1, 1, 0.75), 600)); var nm := LineEdit.new(); nm.text = Net.my_name; nm.placeholder_text = "Ваше имя"; nm.max_length = 16; _field(nm); nm.text_changed.connect(func(q: String) -> void: Net.my_name = q; Settings.v.name = q.strip_edges(); Settings.store()); v.add_child(nm)
	v.add_child(UI.label("Название комнаты: латиница и цифры", 15, Color(1, 1, 1, 0.75), 600)); var rm := LineEdit.new(); rm.text = Settings.v.room if Settings.v.room != "" else Net.fresh(); rm.placeholder_text = "Например, GHOST13"; rm.max_length = 21; _field(rm); rm.add_theme_font_size_override("font_size", 26); v.add_child(rm)
	rm.text_changed.connect(func(q: String) -> void:
		if q.count(".") == 0: var at := rm.caret_column; rm.text = Net.clean(q); rm.caret_column = mini(at, rm.text.length())
		Settings.v.room = rm.text)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); v.add_child(h)
	var mk := UI.button("Создать", func() -> void: Settings.store(); say("Создаю комнату %s..." % Net.clean(rm.text)); Net.create(rm.text), Color("2c9a58")); mk.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(mk)
	var en := UI.button("Войти к другу", func() -> void: Settings.store(); say("Ищу комнату %s..." % rm.text); Net.enter(rm.text)); en.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(en); rm.text_submitted.connect(func(_q: String) -> void: en.pressed.emit())
	if Net.steam_ok:
		var how := UI.label("Hamachi, Radmin: впишите название или адрес хозяина. Porthole: хозяин открывает порт UDP 27016, гости жмут кнопку ниже", 15, Color("d8d0ff"), 550); how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; how.custom_minimum_size.x = 400
		var ph := UI.button("Войти через Porthole", func() -> void: say("Подключаюсь через Porthole..."); Net.join("127.0.0.1"), Color("2c7a8a"), 16)
		var via := UI.button("", func() -> void: pass, Color("3a4a80"), 16); var paint := func() -> void: via.text = "Связь: локальная сеть, Hamachi, Porthole" if Settings.v.lan else "Связь: Steam, через интернет"; how.visible = Settings.v.lan; ph.visible = Settings.v.lan
		paint.call(); via.pressed.connect(func() -> void: Settings.put("lan", not Settings.v.lan); paint.call()); v.add_child(via); v.add_child(how); v.add_child(ph)
	else: var no := UI.label("Рядом с игрой не хватает её файлов, поэтому Steam недоступен. Не копируйте HouseRules.exe отдельно: держите папку целиком, а на рабочий стол вынесите ярлык." if Net.steam_why == "files" else "Steam пока не отвечает. Откройте его и войдите в аккаунт: игра подключится сама. Без него можно играть только в домашней сети.", 14, Color("ffc9a0"), 550); UI.wrap(no); v.add_child(no)
	var h2 := HBoxContainer.new(); h2.add_theme_constant_override("separation", 10); v.add_child(h2)
	for b: Button in [UI.button("Настройки", _settings, Color("3a4a80"), 19), UI.button("Выход", func() -> void: get_tree().quit(), Color("6a3050"), 19)]: b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h2.add_child(b)
func _pals() -> void:   # свой список вместо окна Steam: оно не открывается, если игра запущена не из библиотеки
	if _mates and is_instance_valid(_mates): _mates.queue_free(); _mates = null; return
	_mates = PanelContainer.new(); _mates.add_theme_stylebox_override("panel", UI.box(Color(0.07, 0.05, 0.16, 0.96), 20, 2, UI.GOLD, 18)); _layer.add_child(_mates); _mates.custom_minimum_size = Vector2(500, 0); UI.pin(_mates, "c")
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); _mates.add_child(v); v.add_child(UI.label("Позвать друзей", 30, UI.GOLD, 850))
	var tip := UI.label("Другу придёт приглашение в чат Steam. Пусть сначала откроет House Rules, потом нажмёт «Присоединиться». Или пусть введёт название комнаты: " + Net.room, 15, Color("d8d0ff"), 550); tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; tip.custom_minimum_size.x = 460; v.add_child(tip)
	var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(460, 300); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(sc); var l := VBoxContainer.new(); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.add_theme_constant_override("separation", 6); sc.add_child(l)
	v.add_child(UI.button("Закрыть", _pals, Color("6a3050"), 17)); var sent := {}
	var fill := func() -> void:
		for c in l.get_children(): c.queue_free()
		var all := Net.pals()
		if all.is_empty(): l.add_child(UI.label("Сейчас никого из друзей нет в сети Steam", 17, Color(1, 1, 1, 0.7), 550))
		for f: Dictionary in all:
			var h := HBoxContainer.new(); l.add_child(h); var t := UI.label(f.name + ("  •  игра открыта" if f.game else "  •  отошёл" if f.away else ""), 18, Color("a8ffc4") if f.game else Color.WHITE, 650); t.size_flags_horizontal = Control.SIZE_EXPAND_FILL; t.clip_text = true; h.add_child(t)
			var fresh_: bool = Time.get_ticks_msec() - int(sent.get(f.id, -99999)) > 15000; var b := UI.button("Позвать" if fresh_ else "Отправлено", func() -> void: pass, Color("2c9a58"), 16); b.disabled = not fresh_; h.add_child(b)
			b.pressed.connect(func() -> void:
				if Net.call_pal(f.id): sent[f.id] = Time.get_ticks_msec(); b.text = "Отправлено"; b.disabled = true
				else: b.text = "Не вышло")
	fill.call(); var tm := Timer.new(); tm.wait_time = 4.0; tm.autostart = true; _mates.add_child(tm); tm.timeout.connect(func() -> void:
		if Net.lobby == 0 or Net.playing: _mates.queue_free(); _mates = null
		else: fill.call())
func _settings() -> void:
	if _opts and is_instance_valid(_opts): return
	_opts = SettingsUI.new(); _layer.add_child(_opts)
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
	UI.pin(v, "l", Vector2(50, 0))
	v.custom_minimum_size.x = 330
	v.add_theme_constant_override("separation", 10)
	ui.add_child(v)
	v.add_child(UI.label("Название комнаты", 16, Color(1, 1, 1, 0.75), 600)); v.add_child(UI.label(Net.room, 46, Color("a8ffc4"), 900)); v.add_child(UI.label("Скажите его друзьям" + (": они входят через Steam" if Net.lobby else ", которые с вами в одной сети"), 15, Color("d8d0ff"), 550))
	if Net.is_host() and not Net.lobby:
		var ad := Net.my_address(); if ad: var cp := UI.button("Скопировать адрес для друзей", func() -> void: DisplayServer.clipboard_set(ad[1]), Color("2c9a58"), 17); cp.pressed.connect(func() -> void: cp.text = "Скопировано: " + String(ad[1])); v.add_child(cp); v.add_child(UI.label("Сеть: %s. Для Porthole порт UDP %d" % [ad[0], Net.PORT], 15, Color("d8d0ff"), 550))
	v.add_child(UI.label("Компания: %d из %d" % [n, Net.MAX], 34, UI.GOLD, 850)); var ids: Array = Net.players.keys(); ids.sort()
	if Net.lobby: v.add_child(UI.button("Позвать друзей", _pals, Color("2c9a58")))
	var mic := UI.button("Микрофон: включён" if Voice.on else "Микрофон: выключен", func() -> void: Voice.on = not Voice.on; _room(), Color("3a6fb0") if Voice.on else Color("4a4460")); v.add_child(mic)
	if Net.is_host(): var b := UI.button("Поехали!" if n > 1 else "Попробовать одному", Net.start, Color("e0772a"), 26); b.disabled = not Net.can_start(); v.add_child(b)
	else: v.add_child(UI.label("Ждём, когда хозяин нажмёт «Поехали!»", 18, Color("d8d0ff"), 550))
	v.add_child(UI.button("Настройки", _settings, Color("3a4a80"), 17))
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
	UI.pin(_skip_l, "tr", Vector2(24, 18))
	_layer.add_child(_skip_l)
func _hall() -> void:
	if intro:
		if intro.out.get_parent() == null: intro.out.queue_free()
		intro.queue_free(); intro = null
	if _skip_l: _skip_l.queue_free(); _skip_l = null
	play = PlayHall.new(); play.name = "Play"; play.hall = hall; add_child(play); play.menu.connect(_menu_in)
func _menu_in() -> void:
	if _opts and is_instance_valid(_opts): return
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
	UI.pin(v, "c")
	v.custom_minimum_size.x = 320
	v.add_theme_constant_override("separation", 12)
	_pause.add_child(v)
	var pt := UI.label("Пауза", 40, UI.GOLD, 850); pt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(pt)
	v.add_child(UI.button("Продолжить", _menu_in, Color("2c9a58")))
	if play and play.place and not play.busy and play.vote.is_empty():
		var out := func() -> void:
			_menu_in(); play.quit_mode()
		var free := func() -> void:
			_menu_in(); var t := play.unstick()
			if t != "": say(t)
		v.add_child(UI.button("Я застрял", free, Color("3a4a80")))
		v.add_child(UI.button("Закончить режим", out, Color("8a5a20")))
	elif play and play.place == null and not play.busy:
		var mid := func() -> void:
			_menu_in(); play.to_center()
		v.add_child(UI.button("В центр холла", mid, Color("8a5a20")))
	if Net.lobby: v.add_child(UI.button("Позвать друзей", Net.invite))
	v.add_child(UI.button("Настройки", _settings, Color("3a4a80")))
	v.add_child(UI.button("Покинуть дом", menu, Color("6a3050")))
func _input(e: InputEvent) -> void:
	if intro and e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_SPACE: _skip.rpc_id(1); get_viewport().set_input_as_handled(); return
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_F11: Settings.put("full", not Settings.v.full); get_viewport().set_input_as_handled()
@rpc("any_peer", "call_local", "reliable") func _skip() -> void:   # считает только хозяин: большинство за пропуск, и он пропускает у всех сразу
	if not multiplayer.is_server(): return
	var id := multiplayer.get_remote_sender_id()
	if id == 0: id = Net.me()
	_skips[id] = true; _skip_sum()
func _skip_sum() -> void:
	if not Net.is_host() or not Net.playing or _skips.is_empty(): return
	for id: int in _skips.keys(): if not id in Net.players: _skips.erase(id)
	var need := Net.players.size() / 2 + 1; _skipped.rpc(_skips.size(), need)
@rpc("authority", "call_local", "reliable") func _skipped(n: int, need: int) -> void:
	if _skip_l: _skip_l.text = "Пропустить: %d из %d" % [n, need]
	if intro and n >= need: intro.skip = true
func _process(d: float) -> void:
	_fps.visible = Settings.v.fps
	if Settings.v.fps: _fps.text = "%d к/с" % Engine.get_frames_per_second()
	_t += d
	if _stage and _cam:
		var f := Vector3(sin(_t * 0.12) * 1.6 + (-0.4 if _in_room else 0.0), 1.7 if _in_room else 2.6 + sin(_t * 0.2) * 0.4, 18.6 if _in_room else 29.0)
		_cam.position = f
		_cam.look_at(Vector3(-1.2 if _in_room else -5.0, 1.35 if _in_room else 5.2, 10.0 if _in_room else 0.0))
