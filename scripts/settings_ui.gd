class_name SettingsUI extends Control
# окно настроек: вкладки звук, графика, микрофон, управление
var _tab := 0
var _body: VBoxContainer
var _tabs: Array[Button] = []
var _wait := ""            # какой клавише ждём замену
var _bar: ProgressBar
var _mark: Label
signal closed
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); var bg := ColorRect.new(); bg.color = Color(0.01, 0.0, 0.05, 0.72); bg.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(bg)
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", UI.box(Color(0.09, 0.06, 0.2, 0.97), 22, 3, Color("6a4fd0"), 24)); p.custom_minimum_size = Vector2(780, 600); UI.pin(p, "c"); add_child(p)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 14); p.add_child(v); var top := HBoxContainer.new(); v.add_child(top); var t := UI.label("Настройки", 32, UI.GOLD, 850); t.size_flags_horizontal = Control.SIZE_EXPAND_FILL; top.add_child(t); top.add_child(UI.button("Готово", close, Color("2c9a58"), 19))
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); v.add_child(h)
	for i in 4: var b := UI.button(["Звук", "Графика", "Микрофон", "Управление"][i], _show.bind(i), Color("3a3070"), 19); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(b); _tabs.append(b)
	var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; sc.custom_minimum_size.y = 430; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(sc); _body = VBoxContainer.new(); _body.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _body.add_theme_constant_override("separation", 12); sc.add_child(_body); _show(0)
func close() -> void:
	Voice.testing = false; Voice.echo = false; closed.emit(); queue_free()
func _exit_tree() -> void:
	Voice.testing = false; Voice.echo = false
func _show(i: int) -> void:
	_tab = i; _wait = ""; _bar = null; Voice.testing = i == 2
	if i != 2: Voice.echo = false
	for q in 4: _tabs[q].modulate = Color(1.35, 1.25, 0.9) if q == i else Color(0.75, 0.75, 0.85)
	for c in _body.get_children(): _body.remove_child(c); c.queue_free()
	match i:
		0: _slide("Общая громкость", "master"); _slide("Музыка", "music"); _slide("Звуки", "fx"); _slide("Голоса друзей", "voice")
		1: _check("Красивая графика", "high", "Мех, туман, частицы. Выключите, если игра тормозит."); _slide("Чёткость картинки", "scale", 0.5, 1.0); _check("Подстраивать чёткость под видеокарту", "auto", "Если карта не успевает, мир рисуется чуть мельче, зато плавно."); _check("На весь экран", "full"); _check("Вертикальная синхронизация", "vsync", "Убирает разрывы картинки."); _check("Показывать кадры в секунду", "fps")
		2: _mic()
		3:
			_slide("Чувствительность мыши", "sens", 0.2, 3.0); _check("Перевернуть мышь по вертикали", "invert"); var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 24); g.add_theme_constant_override("v_separation", 8); _body.add_child(g)
			for a: Array in Settings.ACTS:
				var h := HBoxContainer.new(); h.custom_minimum_size.x = 345; var l := UI.label(a[1], 17); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(l); var b := UI.button(Settings.key(a[0]), func() -> void: pass, Color("3a6fb0"), 16); b.custom_minimum_size.x = 104; b.name = a[0]; b.pressed.connect(func() -> void: _wait = a[0]; b.text = "Нажмите..."); h.add_child(b); g.add_child(h)
			_body.add_child(UI.button("Вернуть как было", func() -> void: Settings.reset_keys(); _show(3), Color("6a3050"), 16))
func _row(t: String) -> HBoxContainer:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 16); var l := UI.label(t, 19); l.custom_minimum_size.x = 330; h.add_child(l); _body.add_child(h); return h
func _slide(t: String, k: String, a := 0.0, b := 1.0) -> void:
	var h := _row(t); var s := HSlider.new(); s.min_value = a; s.max_value = b; s.step = 0.01; s.value = Settings.v[k]; s.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.size_flags_vertical = Control.SIZE_SHRINK_CENTER; s.custom_minimum_size = Vector2(240, 26); s.focus_mode = Control.FOCUS_NONE
	s.add_theme_stylebox_override("slider", UI.box(Color("241a4a"), 7, 0, Color.WHITE, 6)); s.add_theme_stylebox_override("grabber_area", UI.box(Color("8a6cff"), 7, 0, Color.WHITE, 6)); s.add_theme_stylebox_override("grabber_area_highlight", UI.box(UI.GOLD, 7, 0, Color.WHITE, 6))
	var n := UI.label("%d%%" % roundi(s.value * 100), 18, UI.GOLD); n.custom_minimum_size.x = 64; s.value_changed.connect(func(x: float) -> void: n.text = "%d%%" % roundi(x * 100); Settings.put(k, x)); h.add_child(s); h.add_child(n)
	if k in ["master", "fx"]: s.drag_ended.connect(func(_c: bool) -> void: Snd.play("yes", -8.0))
func _check(t: String, k: String, tip := "", done := Callable()) -> void:
	var h := _row(t); var b := UI.button("", func() -> void: pass, Color("4a4460"), 17); b.custom_minimum_size.x = 96
	var paint := func() -> void: b.text = "Да" if Settings.v[k] else "Нет"; b.self_modulate = Color(0.75, 1.5, 0.9) if Settings.v[k] else Color.WHITE
	paint.call(); b.pressed.connect(func() -> void: Settings.put(k, not Settings.v[k]); paint.call(); if done.is_valid(): done.call()); h.add_child(b)
	if tip: var l := UI.label(tip, 14, Color(1, 1, 1, 0.6), 500); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(l)
func _mic() -> void:
	_check("Микрофон в игре", "mic", "Друзья слышат вас, только когда включено.", func() -> void: Voice.on = Settings.v.mic)
	var h := _row("Какой микрофон"); var o := OptionButton.new(); o.add_theme_font_override("font", UI.bold(600)); o.size_flags_horizontal = Control.SIZE_EXPAND_FILL; o.clip_text = true; o.focus_mode = Control.FOCUS_NONE
	for s in ["normal", "hover", "pressed"]: o.add_theme_stylebox_override(s, UI.box(Color("241a4a"), 12, 2, Color("6a4fd0"), 10))
	for d in AudioServer.get_input_device_list(): o.add_item("Как в Windows" if d == "Default" else d); o.set_item_metadata(o.item_count - 1, d); if d == AudioServer.input_device: o.select(o.item_count - 1)
	o.item_selected.connect(func(i: int) -> void: Settings.put("device", o.get_item_metadata(i)); Voice.restart()); h.add_child(o); _slide("Усиление", "gain", 0.2, 3.0)
	_check("Говорить по кнопке", "ptt", "Вас слышно, пока зажата клавиша %s." % Settings.key("talk"))
	var t := _row("Проверка: скажите что-нибудь"); _bar = ProgressBar.new(); _bar.max_value = 1.0; _bar.show_percentage = false; _bar.custom_minimum_size = Vector2(240, 26); _bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _bar.add_theme_stylebox_override("background", UI.box(Color("120c24"), 9, 2, Color("6a4fd0"), 0)); _bar.add_theme_stylebox_override("fill", UI.box(Color("4dff8f"), 9, 0, Color.WHITE, 0)); t.add_child(_bar)
	_mark = UI.label("Тишина", 22, Color(1, 1, 1, 0.6), 750); _mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _body.add_child(_mark)
	var e := UI.button("Послушать себя", func() -> void: pass, Color("3a6fb0"), 18); e.pressed.connect(func() -> void: Voice.echo = not Voice.echo; e.text = "Хватит слушать" if Voice.echo else "Послушать себя"); _body.add_child(e); _body.add_child(UI.label("Лучше в наушниках, иначе будет свистеть.", 14, Color(1, 1, 1, 0.55), 500))
func _process(_d: float) -> void:
	if _bar == null: return
	_bar.value = Voice.meter; var on := Voice.meter > 0.02; (_bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = Color("ff5a5a") if Voice.meter > 0.92 else Color("4dff8f")
	_mark.text = "Микрофон молчит: проверьте, не выключен ли он и разрешён ли в Windows" if Voice.dead > 2.5 else ("Слышу: " + ["шёпот", "речь", "крик!"][Voice.manner]) if Voice.level > 0.05 else "Микрофон работает, говорите" if on or Voice.dead < 2.5 else "Тишина"
	_mark.modulate = Color("ff9a9a") if Voice.dead > 2.5 else Color("8dffb0") if Voice.level > 0.05 else Color(1, 1, 1, 0.8)
func _input(e: InputEvent) -> void:
	if _wait == "":
		if e is InputEventKey and e.pressed and e.physical_keycode == KEY_ESCAPE: get_viewport().set_input_as_handled(); close()
		return
	var code := 0
	if e is InputEventKey and e.pressed: code = e.physical_keycode if e.physical_keycode else e.keycode
	elif e is InputEventMouseButton and e.pressed and e.button_index not in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: code = -e.button_index
	if code == 0: return
	get_viewport().set_input_as_handled()
	if code != KEY_ESCAPE: Settings.rebind(_wait, code)
	_show(3)
