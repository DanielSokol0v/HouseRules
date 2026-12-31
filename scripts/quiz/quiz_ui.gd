class_name QuizUI extends WildUI
# то, чего нет в самой студии: строка для ответа, ставка, кнопка, тайная карточка, счёт, доска запуска и итоги
var _bar_: Control
var _edit: LineEdit
var _bet := 100
var _betl: Label
var _bad := 0.0
var _draft := ""
func q() -> Quiz: return g as Quiz
func m() -> QuizMe: return g.me_ as QuizMe
func busy() -> bool: return g.here() and (panel and g.phase == "wait" or g.phase == "over" or q().seated(Net.me()))
func over() -> bool: var h := get_viewport().gui_get_hovered_control(); return h != null and h.mouse_filter == Control.MOUSE_FILTER_STOP
func nope() -> void: _bad = 0.8; q().mine.erase("sent"); Snd.play("qz_wrong", -9.0, 1.2); refresh(true)
func _ready() -> void: super(); _bar_ = _layer()
func refresh(force := false) -> void:
	super(force); if not visible: return
	if g.phase != "show": _clear(); return
	var s := q().step(); var sig := str(s.get("n", 0), Net.me() in g.pub.get("done", []), q().mine.get("sent", false), q().mine.get("card", []), q().seated(Net.me()), m().can()); if sig == _hsig and not force: return
	_hsig = sig; _clear(); var k: String = s.get("k", "")
	if q().mine.get("card", []): _card_()
	if not q().seated(Net.me()): return
	if k in ["type", "pic", "ring"] and m().can(): _typing(s)
	elif k == "stake" and m().can(): _stake(s)
	elif k in ["buzz", "react"] and m().can(): var v := _low(); v.add_child(UI.button("  КНОПКА  (пробел)  ", m().press, Color("c0303a"), 26))
	elif k in ["board", "pick"] and m().can(): _line(_low(), "Нажмите мышью прямо на большом экране", 18, BONE, 700)
	elif k in ["odd", "seq"] and m().can(): _line(_low(), s.text.trim_suffix(".") + ("" if s.text.ends_with("?") else ".") + " Повторное нажатие снимает выбор", 18, BONE, 700)
	elif k == "keys" and m().can(): _line(_low(), "Стрелки или WASD, в том же порядке", 18, BONE, 700)
	elif Net.me() in g.pub.get("done", []): _line(_low(), "Ответ принят, ждём остальных", 18, Color("8affb0"), 700)
	elif s.get("want", []) and k != "show": _line(_low(), "Сейчас отвечают другие. Цифры 1–8: эмоции", 17, Color("c8b8d8"), 650)
	elif k == "show": _line(_low(), "Цифры 1–8: помахать, похлопать, посмеяться, порадоваться, станцевать, всплакнуть, рассердиться, задуматься", 14, Color("c8b8d8"), 600)
var _hsig := ""
func _clear() -> void:
	if is_instance_valid(_edit): _draft = _edit.text
	_edit = null; _betl = null
	for c in _bar_.get_children(): _bar_.remove_child(c); c.queue_free()
func _low() -> VBoxContainer: var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", UI.box(Color(0.06, 0.035, 0.10, 0.92), 16, 2, Color("8a5ad8"), 12)); UI.pin(p, "b", Vector2(0, 24)); _bar_.add_child(p); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 6); p.add_child(v); return v
func _typing(s: Dictionary) -> void:
	var v := _low()
	var h := _row(v); _edit = LineEdit.new(); _edit.placeholder_text = "Ваш ответ"; _edit.max_length = int(s.get("max", 40)); _edit.custom_minimum_size = Vector2(500, 46); _edit.add_theme_font_size_override("font_size", 24); _edit.add_theme_stylebox_override("normal", UI.box(Color("1c1230"), 10, 2, Color("ff5a4a") if _bad > 0.0 else UI.GOLD, 8)); _edit.add_theme_stylebox_override("focus", UI.box(Color(0, 0, 0, 0), 10, 0, UI.GOLD, 8))
	if int(q().mine.get("dn", -1)) == int(s.n): _edit.text = _draft if s.k != "pic" else ""
	q().mine.dn = int(s.n); h.add_child(_edit); _edit.text_submitted.connect(func(_t: String) -> void: _go()); h.add_child(UI.button("Ответить", _go, Color("3a8a5a"), 20)); _edit.grab_focus.call_deferred()
func _go() -> void:
	if not is_instance_valid(_edit) or _edit.text.strip_edges() == "" or not m().can(): return
	var t := _edit.text.strip_edges(); m().send(t)
func _stake(s: Dictionary) -> void:
	var hi := int(s.hi.get(Net.me(), 300)); _bet = clampi(100, 0, hi); var v := _low(); _line(v, "%s  Можно поставить до %d" % [s.text, hi], 17, BONE, 650); _betl = _line(v, str(_bet), 34, UI.GOLD, 900)
	var h := HSlider.new(); h.min_value = 0; h.max_value = hi; h.step = 10; h.value = _bet; h.custom_minimum_size = Vector2(520, 26); h.focus_mode = Control.FOCUS_NONE; h.value_changed.connect(func(x: float) -> void: _bet = int(x); _betl.text = str(_bet)); v.add_child(h)
	var r := _row(v, 12); for a: Array in [["Четверть", hi / 4], ["Половина", hi / 2], ["Всё", hi]]: r.add_child(UI.button(a[0], func() -> void: h.value = a[1], Color("5a4078"), 17))
	r.add_child(UI.button("Ставлю", func() -> void: m().send(_bet), Color("3a8a5a"), 20))
func _card_() -> void:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", UI.box(Color("f0e2c0"), 12, 3, Color("a0302a"), 14)); UI.pin(p, "r", Vector2(24, 0)); p.mouse_filter = MOUSE_FILTER_IGNORE; _bar_.add_child(p); var v := VBoxContainer.new(); v.custom_minimum_size.x = 270; p.add_child(v)
	_line(v, "ТОЛЬКО ДЛЯ ВАС", 14, Color("a0302a"), 850); _line(v, q().mine.card[0], 20, Color("2a1810"), 800); _line(v, q().mine.card[1], 14, Color("5a4030"), 650)
func _wait() -> void:
	var o: Dictionary = g.pub.get("opt", g.opt); var v := _card(1000, Color("8a5ad8")); _line(v, "ШОУ ХОХОТУНА", 34, UI.GOLD, 900); _line(v, "Викторина, где знания помогают, но не всегда. Ответы пишутся словами, опечатки прощаются", 16, BONE); var gr := GridContainer.new(); gr.columns = 2; gr.add_theme_constant_override("h_separation", 26); gr.add_theme_constant_override("v_separation", 3); gr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; v.add_child(gr)
	for k: String in Quiz.ROUNDS: if k != "final": var h := HBoxContainer.new(); gr.add_child(h); var a := UI.label(Quiz.ROUNDS[k][0].substr(0, 1) + String(Quiz.ROUNDS[k][0]).substr(1).to_lower(), 15, UI.GOLD, 750); a.custom_minimum_size.x = 180; h.add_child(a); h.add_child(_small(Quiz.ROUNDS[k][1]))
	_line(v, "Между раундами: чёрный ящик, двойная ставка, тайный предатель, последний шанс и другие сюрпризы", 14, Color("c8b0e8")); _line(v, "Длина шоу", 16, Color("e8d8c0"), 650); var r := _row(v)
	for i in Quiz.LENS.size(): _tile(r, "%s: раундов %d" % [Quiz.LENS[i][0], int(Quiz.LENS[i][1]) + 1], 200, 40, int(o.get("len", 1)) == i, func() -> void: g.set_opt("len", i))
	var c := _row(v, 14)
	if Net.is_host(): var b := UI.button("В эфир!" if g.ready_all() else "Ждём остальных", func() -> void: g.start(), Color("3a8a5a")); b.disabled = not g.ready_all(); c.add_child(b); c.add_child(UI.button("В особняк", func() -> void: g.play.move_all("hall"), Color("5a4058")))
	else: _line(v, "Шоу начнёт хозяин комнаты", 16, Color("c8b8a0"))
	_line(v, "%s: спрятать доску и побродить по студии. Блеф появляется, когда игроков трое и больше" % Settings.key("map"), 14, Color("a89888"))
func _small(t: String) -> Label: var l := UI.label(t, 13, Color("d8c8b0"), 550); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 300; return l
func _over() -> void:
	var r: Dictionary = g.pub.get("res", {}); if r.is_empty(): return
	var v := _card(760, UI.GOLD); _line(v, "ПОБЕЖДАЕТ %s" % String(r.l[0].n).to_upper(), 34, UI.GOLD, 900); var gr := GridContainer.new(); gr.columns = 6; gr.add_theme_constant_override("h_separation", 20); gr.add_theme_constant_override("v_separation", 3); gr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; v.add_child(gr)
	for t: String in ["", "", "очки", "верно", "мимо", "звание"]: gr.add_child(UI.label(t, 13, Color("a89888"), 600))
	for a: Dictionary in r.l:
		gr.add_child(DecoyUI.Face.make(a.kind, 34 if r.l.size() < 9 else 26)); for t: Array in [[a.n, UI.GOLD], [str(a.p), Color.WHITE], [str(a.s.right), Color("8affb0")], [str(a.s.wrong), Color("ff9a8a")], [a.t, BONE]]: gr.add_child(UI.label(t[0], 17, t[1], 700))
	var c := _row(v, 14); if Net.is_host(): c.add_child(UI.button(g.words.again, func() -> void: g.again(), Color("3a8a5a"))); c.add_child(UI.button("В особняк", func() -> void: g.play.move_all("hall"), Color("5a4058")))
	else: _line(v, g.words.soon, 15, Color("a89888"))
func _process(d: float) -> void: super(d); _bad = maxf(0.0, _bad - d); if is_instance_valid(_edit) and _bad <= 0.0 and _bad + d > 0.0: _edit.add_theme_stylebox_override("normal", UI.box(Color("1c1230"), 10, 2, UI.GOLD, 8))
func _score(_z: Vector2, _c: Vector2) -> void: pass
func _paint() -> void:   # поверх кадра: часы ответа и нажатые стрелки
	var W := _hud.size; var s := q().step(); var k: String = s.get("k", "")
	if g.phase == "show" and s:
		var left := float(s.t1) - g.clock
		if k in ["type", "pic", "ring", "buzz", "stake", "board", "odd", "seq", "keys", "pick", "truth", "spot", "find"]: _txt(Vector2(W.x / 2, 54), str(maxi(0, ceili(left))), 40, UI.GOLD if left > 5.0 else Color("ff5a4a"), 1, 900)
		if s.get("free", false) and k != "show": _hud.draw_style_box(UI.box(Color(0.06, 0.035, 0.10, 0.85), 14, 2, Color("8a5ad8"), 8), Rect2(W.x / 2 - 420, 68, 840, 62)); _txt(Vector2(W.x / 2, 92), s.get("q", s.title), 20, Color.WHITE, 1); if s.has("text"): _txt(Vector2(W.x / 2, 118), s.text, 15, BONE, 1, 600)
		if k == "keys": var a: Array = q().mine.get("pick", []); for i in int(s.len): var o := Vector2(W.x / 2 + (i - (int(s.len) - 1) / 2.0) * 62.0, W.y - 120); _hud.draw_circle(o, 26, Color(0, 0, 0, 0.6)); if i < a.size(): QuizScreen.arrow(_hud, o, 18.0, a[i])
	super()
