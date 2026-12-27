class_name HauntUI extends Control
# экран поместья: настройка матча, цели, состояние, записная книжка с планом дома, итоги
const STATE := {Life.OK: ["цел", "8dffb0"], Life.HURT: ["ранен", "ffc060"], Life.DOWN: ["лежит", "ff7a5a"], Life.DEAD: ["остался в доме", "8a8a9a"], Life.OUT: ["вышел", "ffe08a"]}
const DO := {"raise": "Поднимаем", "heal": "Перевязываем", "valve": "Крутим вентиль", "sym": "Зажигаем знак", "take": "Берём"}
const INK := Color("2e2026")
var d: Haunting
var panel := true
var book := false
var _hud: Control
var _big: Control
var _red: ColorRect
var _goals: VBoxContainer
var _act: VBoxContainer
var _team: HBoxContainer
var _bar: Control
var _note: Label
var _pin: Control
var _bk: Control
var _pg := 0
var _boo: SubViewportContainer
var _clock: Label
var _sig := ""
var _tsig := ""
var _nt := 0.0
var _life := 0.0
var _lseq := ""
class Plan extends Control:   # план этажа, на котором стоишь
	var d: Haunting
	func _process(_d: float) -> void: if is_visible_in_tree(): queue_redraw()
	func _draw() -> void:
		var m := d.manor(); var me := d.play.me(); if m == null or me == null: return
		var k := size.x / 31.0; var o := size / 2 + Vector2(0, 12); var y := me.position.y; var fl := -3.4 if y < -1.6 else 0.0 if y < 2.4 else 3.8 if y < 6.0 else 7.2; var f := UI.bold(700); var nm: String = {-3.4: "Подвал", 0.0: "Первый этаж", 3.8: "Второй этаж", 7.2: "Чердак"}[fl]; draw_string(f, Vector2(0, 14), nm, HORIZONTAL_ALIGNMENT_CENTER, size.x, 17, HauntUI.INK)
		var been: Dictionary = d.ui.been
		for r: Array in m.info.rooms:
			if absf(r[5] - fl) > 0.1 or (r[0] == "Тайная комната" and not "secret" in d.pub.free): continue
			var q := Rect2(o + Vector2(r[1], r[3]) * k, Vector2(r[2] - r[1], r[4] - r[3]) * k); draw_rect(q, Color("b8925a", 0.55 if r[0] in been else 0.18)); draw_rect(q, Color("5a3a28"), false, 2.0); var w := f.get_string_size(r[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x; draw_string(f, q.get_center() + Vector2(-minf(w, q.size.x) / 2, 4), r[0], HORIZONTAL_ALIGNMENT_LEFT, q.size.x, 11, Color("4a3028"))
		for n: String in m.leaves:
			var lf: Dictionary = m.leaves[n]; if absf(lf.p.y - fl) > 0.1 or (lf.hid != "" and d.locked(n)): continue
			var x := Vector2(cos(lf.yaw), -sin(lf.yaw)) * 0.75 * k; var c := o + Vector2(lf.p.x, lf.p.z) * k; draw_line(c - x, c + x, Color("b02828") if d.locked(n) else Color("e8d0a0"), 5.0)
		var p := o + Vector2(me.position.x, me.position.z) * k; var v := Vector2(-sin(me.yaw), -cos(me.yaw)); draw_colored_polygon(PackedVector2Array([p + v * 9, p + v.rotated(2.4) * 7, p + v.rotated(-2.4) * 7]), Color("c02020"))
class Signs extends Control:   # порядок знаков картинками
	var l: Array
	func _draw() -> void:
		for i in l.size():
			for p in Lore.glyph(l[i]): draw_colored_polygon(Transform2D(0.0, Vector2(19, 19), 0.0, Vector2(28 + i * 56, 26)) * PackedVector2Array(p), HauntUI.INK)
var been := {}
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE; _pin = _layer(); _pin.draw.connect(_pins); _hud = _layer(); _big = _layer(); _bk = _layer(); _red = ColorRect.new(); _red.color = Color(0.6, 0, 0, 0); _red.set_anchors_preset(Control.PRESET_FULL_RECT); _red.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_red)
	_goals = VBoxContainer.new(); _goals.position = Vector2(26, 74); _goals.add_theme_constant_override("separation", 3); _goals.mouse_filter = Control.MOUSE_FILTER_IGNORE; _hud.add_child(_goals); _goals.draw.connect(func() -> void: _goals.draw_style_box(UI.box(Color(0.05, 0.03, 0.1, 0.55), 12, 0, Color.WHITE, 0), Rect2(Vector2(-12, -8), _goals.size + Vector2(26, 18))))
	_act = VBoxContainer.new(); UI.pin(_act, "br", Vector2(24, 40)); _act.alignment = BoxContainer.ALIGNMENT_END; _hud.add_child(_act); _team = HBoxContainer.new(); UI.pin(_team, "t", Vector2(0, 14)); _team.add_theme_constant_override("separation", 6); _hud.add_child(_team)
	_bar = Control.new(); UI.pin(_bar, "b", Vector2(0, 118)); _bar.custom_minimum_size = Vector2(340, 46); _bar.mouse_filter = Control.MOUSE_FILTER_IGNORE; _bar.draw.connect(_job); _hud.add_child(_bar)
	_note = UI.label("", 24, UI.GOLD, 850); UI.pin(_note, "t", Vector2(0, 118)); _note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _hud.add_child(_note); visible = false
func _layer() -> Control: var c := Control.new(); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(c); return c
func busy() -> bool: return (d.phase == "wait" and panel and Net.is_host()) or d.phase == "over" or book
func flash() -> void: _red.color.a = 0.65; create_tween().tween_property(_red, "color:a", 0.0, 1.3)
func say(t: String, c := UI.GOLD, sec := 3.2) -> void: _note.text = t; _note.modulate = c; _nt = sec
func boo() -> void:   # лицо Наблюдателя на долю секунды
	if _boo and is_instance_valid(_boo): return
	var f := SubViewportContainer.new(); f.stretch = true; f.set_anchors_preset(Control.PRESET_FULL_RECT); f.mouse_filter = Control.MOUSE_FILTER_IGNORE; var v := SubViewport.new(); v.own_world_3d = true; v.transparent_bg = true; v.msaa_3d = Viewport.MSAA_2X; f.add_child(v); var bk := ColorRect.new(); bk.color = Color(0.02, 0, 0.01, 0.82); bk.set_anchors_preset(Control.PRESET_FULL_RECT); bk.mouse_filter = Control.MOUSE_FILTER_IGNORE; bk.show_behind_parent = true; f.add_child(bk); add_child(f); _boo = f; var s := Stalker.new(); s.solo = true; s.rage = 1.0; s.rotation.y = PI; s.position = Vector3(0, -2.25, -0.9); v.add_child(s); s.go("grab"); var c := Camera3D.new(); c.fov = 58; v.add_child(c); var l := OmniLight3D.new(); l.position = Vector3(0.3, -0.6, 0.0); l.light_color = Color("ff7a50"); l.light_energy = 1.5; v.add_child(l); var k := OmniLight3D.new(); k.position = Vector3(-0.5, 0.7, 0.0); k.light_color = Color("8fb0ff"); k.light_energy = 0.8; v.add_child(k)
	Snd.play("h_scream", 3.0); var t := create_tween().set_parallel(); t.tween_property(s, "position:z", -0.31, 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO); t.tween_property(f, "modulate:a", 0.0, 0.25).set_delay(0.55); t.chain().tween_callback(f.queue_free)
func felt(s: int, was: int) -> void:
	if was < 0 or s == was: return
	match s:
		Life.HURT: say("Он вас задел. Аптечка вылечит. Прячьтесь!" if was == Life.OK else "Вас подняли", Color("ffc060"), 4.0)
		Life.OK: say("Вы здоровы", Color("8dffb0"))
		Life.DOWN: say("Вы упали. Ползите к своим, вас могут поднять", Color("ff7a5a"), 5.0)
		Life.OUT: say("Вы выбрались!", UI.GOLD, 5.0)
		Life.DEAD: say("Дом оставил вас себе", Color("b0b0c0"), 5.0)
func _clean(c: Node) -> void: for q in c.get_children(): c.remove_child(q); q.queue_free()
func refresh() -> void:
	visible = d.here(); if not visible: return
	var ph := d.phase; _hud.visible = ph == "play"; _pin.visible = ph == "play"; if ph != "play" and book: shut()
	if ph == "intro": been = {}
	var sig := ph + str(panel) + (str(d.pub.get("opt")) + str(d.pub.get("came")) + str(Net.players.size()) if ph == "wait" else str(d.pub.get("round", 0))); _roster()
	if sig == _sig: return
	_sig = sig; _clean(_big); _clock = null
	match ph:
		"wait": _wait()
		"intro": _intro()
		"over": _over()
func _card(w: float, c := Color("4a4a7a")) -> VBoxContainer:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", UI.box(Color(0.045, 0.04, 0.09, 0.95), 22, 3, c, 24)); p.custom_minimum_size.x = w; UI.pin(p, "c"); _big.add_child(p); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); p.add_child(v); return v
func _line(v: Node, t: String, z := 18, c := Color.WHITE, w := 600) -> Label:
	var l := UI.label(t, z, c, w); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(l); return l
func _dim(a := 0.55, to: Control = null) -> void: var b := ColorRect.new(); b.color = Color(0.01, 0, 0.03, a); b.set_anchors_preset(Control.PRESET_FULL_RECT); b.mouse_filter = Control.MOUSE_FILTER_IGNORE; (to if to else _big).add_child(b)
func _opt(k: String, x: int) -> String: return Haunting.DIFF[x].name if k == "diff" else ("без ботов" if x == 0 else str(x)) if k == "fill" else "без рассвета" if x == 0 else str(x)
func _wait() -> void:
	if not Net.is_host() or not panel:
		var h := VBoxContainer.new(); UI.pin(h, "t", Vector2(0, 22)); _big.add_child(h); _line(h, "Осмотритесь, пока горит свет. %s" % ("Хозяин готовит матч" if not Net.is_host() else "%s в холле: настроить матч" % Settings.key("use")), 20, UI.GOLD, 650); return
	var v := _card(800); _line(v, "Проклятое поместье", 34, Color("9ab0ff"), 900); _line(v, "Семья сыграла в прятки, и дворецкий до сих пор водит. Найдите дары, отоприте склеп, проведите обряд и уйдите раньше, чем он досчитает до ста.", 16, Color("d8d0ff"), 550); var o: Dictionary = d.pub.opt
	for a: Array in Haunting.OPTS:
		var r := HBoxContainer.new(); v.add_child(r); var l := UI.label(a[1], 18); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; r.add_child(l); var i: int = maxi(0, a[2].find(o[a[0]])); var n: int = a[2].size(); var x: int = o[a[0]]
		r.add_child(UI.button("‹", func() -> void: d.set_opt(a[0], a[2][posmod(i - 1, n)]), Color("3a3070"), 16)); var t := UI.label(_opt(a[0], x), 18, UI.GOLD, 750); t.custom_minimum_size.x = 170; t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; r.add_child(t); r.add_child(UI.button("›", func() -> void: d.set_opt(a[0], a[2][posmod(i + 1, n)]), Color("3a3070"), 16))
	var hm := Net.players.size(); _line(v, "Игроков: %d, ботов: %d. Все вместе против дома." % [hm, maxi(0, d.total() - hm)], 16, Color("a8ffc4")); var e := HBoxContainer.new(); e.add_theme_constant_override("separation", 10); v.add_child(e)
	var s := UI.button("Закрыть дверь" if d.ready_all() else "Ждём остальных", d.start, Color("3f4fb8"), 24); s.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.disabled = not d.ready_all(); e.add_child(s); e.add_child(UI.button("Осмотреться", func() -> void: panel = false; refresh(), Color("3a4a80"), 18)); e.add_child(UI.button("В холл", func() -> void: d.play.move_all("hall"), Color("4a4460"), 18))
func _intro() -> void:
	var h := VBoxContainer.new(); UI.pin(h, "b", Vector2(0, 150)); h.custom_minimum_size.x = 900; _big.add_child(h); _line(h, "Найдите дары: %d. Каждый спрятан за загадкой, подсказки в записках." % d.lore.relics.size(), 22, UI.GOLD, 750); _line(h, "%s записная книжка      %s красться      %s прятаться, брать, открывать      %s применить вещь" % [Settings.key("map"), Settings.key("duck"), Settings.key("use"), Settings.key("hit")], 16, Color(1, 1, 1, 0.8)); _clock = _line(h, "", 16, Color(1, 1, 1, 0.6))
func _over() -> void:
	_dim(0.55); var r: Dictionary = d.pub.result; var T: Array = {"lost": ["Дом победил", "Никто не вышел. Счёт продолжается.", "ff6a50"], "part": ["Вышли не все", "Дворецкий изгнан, но дом забрал своё.", "ffc060"], "full": ["Все спаслись", "Обряд удался. Тайну Тима вы так и не узнали.", "8dffb0"], "secret": ["Игра окончена", "Игнат нашёл последнего ребёнка. Дом свободен.", "ffe8a0"]}[r.win]
	var v := _card(860, Color(T[2])); _line(v, T[0], 40, Color(T[2]), 900); _line(v, T[1], 18); var g := GridContainer.new(); g.columns = 4; g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 8); v.add_child(g)
	for id: int in d.crew():
		if not id in r.score: continue
		var w := d.who(id); var s := d.st(id); var q: Dictionary = r.score[id]; var b := PanelContainer.new(); b.add_theme_stylebox_override("panel", UI.box(Color("1c2c2a") if s == Life.OUT else Color("201c2a"), 12, 2, Color(STATE[s][1]).darkened(0.3), 6)); b.custom_minimum_size.x = 197; g.add_child(b); var h := HBoxContainer.new(); b.add_child(h); h.add_child(DecoyUI.Face.make(w[1], 62, s != Life.OUT)); var t := VBoxContainer.new(); t.add_theme_constant_override("separation", 0); h.add_child(t); var nm := UI.label(w[0], 16, Color.WHITE, 750); nm.clip_text = true; nm.custom_minimum_size.x = 110; t.add_child(nm); t.add_child(UI.label(STATE[s][0], 13, Color(STATE[s][1]))); t.add_child(UI.label("загадки %d, записки %d" % [q.solve, q.docs], 12, Color(1, 1, 1, 0.65))); t.add_child(UI.label("помощь %d" % q.save, 12, Color(1, 1, 1, 0.65)))
	_line(v, "Записок найдено %d из %d. Ночь длилась %d:%02d" % [r.docs, r.of, r.time / 60, r.time % 60], 16, Color("d8d0ff")); var e := HBoxContainer.new(); e.add_theme_constant_override("separation", 10); v.add_child(e)
	if Net.is_host():
		for q: Array in [["Ещё раз", d.start, Color("3f4fb8")], ["Настройки", func() -> void: panel = true; d.opening(), Color("3a4a80")], ["В холл", func() -> void: d.play.move_all("hall"), Color("4a4460")]]: var b := UI.button(q[0], q[1], q[2], 21); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; e.add_child(b)
	else: _line(v, "Хозяин решает, играть ли ещё.", 16, Color(1, 1, 1, 0.7))
# ---------- записная книжка ----------
func page(i: int, mine: bool) -> void:   # нашли записку: нашедшему показать сразу, остальным сообщить
	if mine and d.riddle == null and d.mst != "hunt" and not d.play.me().bot: _pg = d.pub.docs.find(i) if i in d.pub.docs else d.pub.docs.size(); open_book()
	else: say("Новая запись в книжке: %s" % d.lore.docs[i][0])
func open_book() -> void: book = true; _draw_book.call_deferred()
func shut() -> void:
	if book: d.omens.sprung("page")
	book = false; _clean(_bk)
func _draw_book() -> void:
	_clean(_bk); if not book: return
	_dim(0.5, _bk); var L: Array = d.pub.docs; _pg = clampi(_pg, 0, maxi(0, L.size() - 1)); var p := PanelContainer.new(); var bx := UI.box(Color("d8c49a"), 10, 6, Color("5a3a2a"), 22); p.add_theme_stylebox_override("panel", bx); UI.pin(p, "c"); _bk.add_child(p); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 26); p.add_child(h)
	var a := VBoxContainer.new(); a.custom_minimum_size = Vector2(430, 440); a.add_theme_constant_override("separation", 8); h.add_child(a); var ink := func(to: Node, t: String, z: int, w := 600, c := INK) -> Label: var l := UI.label(t, z, c, w); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.add_theme_constant_override("outline_size", 0); l.add_theme_constant_override("shadow_offset_x", 0); l.add_theme_constant_override("shadow_offset_y", 0); l.add_theme_color_override("font_shadow_color", Color.TRANSPARENT); to.add_child(l); return l
	if L.is_empty(): ink.call(a, "Записная книжка", 24, 850); ink.call(a, "Пока пусто. Записки лежат по всему дому, их видно по золотым искрам.", 17)
	else:
		var q: Array = d.lore.docs[L[_pg]]; ink.call(a, q[0], 24, 850); ink.call(a, q[1], 18, 550); if q.size() > 2 and q[2] == "sym": var s := Signs.new(); s.l = d.lore.sym; s.custom_minimum_size = Vector2(340, 56); a.add_child(s)
		var sp := Control.new(); sp.size_flags_vertical = Control.SIZE_EXPAND_FILL; a.add_child(sp); var r := HBoxContainer.new(); a.add_child(r); r.add_child(UI.button("‹", func() -> void: _pg = posmod(_pg - 1, L.size()); _draw_book(), Color("7a4a34"), 18)); var c: Label = ink.call(r, "%d из %d" % [_pg + 1, L.size()], 16); c.custom_minimum_size.x = 110; c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; r.add_child(UI.button("›", func() -> void: _pg = posmod(_pg + 1, L.size()); _draw_book(), Color("7a4a34"), 18))
	var b := VBoxContainer.new(); b.custom_minimum_size.x = 400; h.add_child(b); var m := Plan.new(); m.d = d; m.custom_minimum_size = Vector2(400, 312); b.add_child(m); var ks: Array = d.pub.keys.map(func(z: String) -> String: return Lore.KEYS[z][1]); ink.call(b, "Ключи: %s" % (", ".join(ks) if ks else "пока нет"), 15); ink.call(b, "Дары: %s" % ", ".join(d.lore.relics.map(func(n: String) -> String: return ("✓ " if n in d.pub.put else "") + Lore.small(n))), 15); ink.call(b, "%s или %s закрыть" % [Settings.key("map"), Settings.key("use")], 13, 500, Color("6a4a3a"))
# ---------- поверх игры ----------
func _roster() -> void:
	if d.phase != "play": return
	var s := str(d.pub.round) + str(d.pub.st.values().map(func(q: Array) -> int: return q[0])); if s == _tsig: return
	_tsig = s; var ids := d.crew()
	if _team.get_child_count() != ids.size() or _team.get_meta("r", 0) != d.pub.round:
		_clean(_team); _team.set_meta("r", d.pub.round); var z := 58 if ids.size() < 8 else 46
		for id: int in ids: var b := PanelContainer.new(); b.mouse_filter = Control.MOUSE_FILTER_IGNORE; var q := VBoxContainer.new(); q.add_theme_constant_override("separation", 0); b.add_child(q); q.add_child(DecoyUI.Face.make(d.who(id)[1], z)); var l := UI.label("", 12, Color.WHITE, 700); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; q.add_child(l); _team.add_child(b)
	for i in ids.size(): var s_: Array = STATE[d.st(ids[i])]; var b: PanelContainer = _team.get_child(i); var c := Color(s_[1]); b.add_theme_stylebox_override("panel", UI.box(Color(0.05, 0.03, 0.1, 0.65), 10, 3 if ids[i] == Net.me() else 2, c, 4)); b.get_child(0).get_child(1).text = s_[0] if d.st(ids[i]) != Life.DEAD else "выбыл"; b.get_child(0).get_child(1).modulate = c; b.modulate.a = 0.55 if d.st(ids[i]) in [Life.DEAD, Life.OUT] else 1.0
func _job() -> void:
	var u := -1.0; var t := ""; var c := UI.GOLD
	if d.job and d.job.do != "take": u = clampf(d.job.t / d.job.need, 0.0, 1.0); t = DO.get(d.job.do, "")
	elif d.stage() == "hold": u = d.pub.hold; t = "Обряд: %d%%. Свечей горит %d из 6" % [int(u * 100.0), d.flames()]; c = Color("ff9a50")
	elif d.mine() == Life.DOWN: u = clampf(_life / d.D().bleed, 0, 1); t = "Силы уходят: %d с" % ceili(_life); c = Color("ff5a5a")
	if u < 0.0: return
	_bar.draw_style_box(UI.box(Color(0.05, 0.03, 0.1, 0.8), 10, 2, Color(1, 1, 1, 0.25), 0), Rect2(0, 24, 340, 20)); if u > 0.02: _bar.draw_style_box(UI.box(c, 7, 0, Color.WHITE, 0), Rect2(4, 28, 332.0 * u, 12))
	var f := UI.bold(750); var x := 170 - f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x / 2; _bar.draw_string_outline(f, Vector2(x, 16), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 6, Color(0, 0, 0, 0.7)); _bar.draw_string(f, Vector2(x, 16), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
func _pins() -> void:
	var cam := get_viewport().get_camera_3d(); if cam == null or d.play.me() == null or d.manor() == null or book: return
	var f := UI.bold(800); var z := _pin.size / get_viewport().get_visible_rect().size; var put := func(p: Vector3, t: String, col: Color) -> void:
		var bk := cam.is_position_behind(p); var s := cam.unproject_position(p) * z; var r := Rect2(Vector2(40, 60), _pin.size - Vector2(80, 150)); if bk: s = _pin.size - s; s.y = r.end.y
		s = s.clamp(r.position, r.end); var x := "%s %d м" % [t, cam.global_position.distance_to(p)]; var w := f.get_string_size(x, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x; _pin.draw_colored_polygon(PackedVector2Array([s + Vector2(0, -8), s + Vector2(7, 0), s + Vector2(0, 8), s + Vector2(-7, 0)]), col); _pin.draw_string_outline(f, s + Vector2(-w / 2, 24), x, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 5, Color(0, 0, 0, 0.7)); _pin.draw_string(f, s + Vector2(-w / 2, 24), x, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, col)
	for id: int in d.crew(): if id != Net.me() and id in d.folk and d.st(id) == Life.DOWN: put.call(d.pos(id) + Vector3(0, 1.0, 0), d.who(id)[0], Color("ff7a5a"))
	if d.able(Net.me()):
		if d.stage() in ["run", "free"]: put.call(Vector3(0, 1.4, 9.6), "выход", Color("9fd8ff"))
		elif d.pub.inv.get(Net.me(), ["", ""])[0] != "" and "crypt" in d.pub.free: put.call(d.manor().at("altar") + Vector3(0, 1.3, -1.3), "алтарь", UI.GOLD)
		if d.stage() == "hold": for i in 6: if not d.pub.fl[i]: put.call(d.manor().at("sym%d" % i) + Vector3(0, 1.3, 0), "погасла", Color("ffb060"))
func _process(dt: float) -> void:
	if not visible or not d.on(): return
	if d.phase == "intro" and _clock: _clock.text = "%d" % ceili(d.left)
	if d.phase != "play" or d.play.me() == null: return
	_nt = maxf(0.0, _nt - dt); _note.visible = _nt > 0.0 and not book; _pin.queue_redraw(); _bar.queue_redraw(); var p := d.pub; var l: Array = p.st.get(Net.me(), []); var sq := str(l); if sq != _lseq: _lseq = sq; _life = l[2] if l else 0.0
	_life = maxf(0.0, _life - dt); if d.manor(): been[d.manor().room_at(d.play.me().position)] = true
	var W := Color(1, 1, 1, 0.92); var G := Color(0.5, 1, 0.65, 0.65); var s := d.stage(); var t: Array = []; if d.secs_left(): t.append(["%s %d:%02d" % ["До рассвета" if s in ["find", "ritual", "hold"] else "Осталось", int(d.left) / 60, int(d.left) % 60], Color("ff7a5a") if d.left < 60.0 else UI.GOLD])
	t.append([Haunting.SAY[s], Color("ffb0a0") if s == "run" else W])
	if s == "find":
		for n: String in d.lore.relics:
			var by := 0; for id: int in p.inv: if p.inv[id][0] == n: by = id
			t.append([("✓ " if n in p.put else "• ") + Lore.RELICS[n] + ("" if by == 0 else ": у вас" if by == Net.me() else ": несёт %s" % d.who(by)[0]), G if n in p.put else UI.GOLD if by else W])
		t.append([("✓ " if "crypt" in p.free else "• ") + "Открыть склеп", G if "crypt" in p.free else W]); if not p.power: t.append(["• Починить свет: предохранителей %d из 3" % p.fuses, W])
	elif s == "ritual": t.append(["• Знаки: %d из 6" % p.sym, W]); if not "sym" in p.docs.map(func(i: int) -> String: return d.lore.docs[i][2] if d.lore.docs[i].size() > 2 else ""): t.append(["Порядок записан в «Обряде»", Color("ffb0a0")])
	t.append(["%s  записи и план" % Settings.key("map"), Color(1, 1, 1, 0.5)]); _fill(_goals, t, 16); _goals.queue_redraw(); var a: Array = []
	if d.able(Net.me()):
		var v: Array = p.inv.get(Net.me(), ["", ""]); if v[0] != "": a.append(["Несёте: %s   (%s бросить)" % [d.label(v[0]), Settings.key("drop")], UI.GOLD])
		if v[1] != "": a.append([Haunting.TOOLS[v[1]] + ("   (%s применить)" % Settings.key("hit") if v[1] != "hward" else "") + ": " + Haunting.TIP[v[1]], Color("9ad0ff")])
		a.append(["Фонарик %d%%" % int(d.charge * 100.0), Color("ff7a5a") if d.charge < 0.15 else Color(1, 1, 1, 0.6)]); if Net.me() in p.hid: a.append(["Вас не видно", Color("8dffb0")])
	_fill(_act, a, 18)
func _fill(c: VBoxContainer, t: Array, z: int) -> void:
	while c.get_child_count() > t.size(): var q := c.get_child(-1); c.remove_child(q); q.queue_free()
	for i in t.size():
		if i >= c.get_child_count(): c.add_child(UI.label("", z, Color.WHITE, 650))
		var l: Label = c.get_child(i); if l.text != t[i][0]: l.text = t[i][0]
		l.modulate = t[i][1]
