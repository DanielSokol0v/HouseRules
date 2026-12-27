class_name DecoyUI extends Control
# экран режима «Подмена»: роль, задания, собрание, итоги, карта, настройка спектакля
var d: Decoy
var panel := true            # хозяин настраивает спектакль
var menu := false            # список саботажей
var map := false
var _hud: Control
var _big: Control
var _red: ColorRect
var _list: VBoxContainer
var _top: Control
var _alert: Label
var _act: VBoxContainer
var _clock: Label
var _view: Control
var _sig := ""
class Face extends SubViewportContainer:   # живой портрет зверя
	var _v := SubViewport.new()
	static func make(k: String, z := 84, dead := false) -> Face:
		var f := Face.new(); f.custom_minimum_size = Vector2(z, z); f.stretch = true; f.mouse_filter = Control.MOUSE_FILTER_IGNORE; f._v.own_world_3d = true; f._v.transparent_bg = true; f._v.msaa_3d = Viewport.MSAA_4X; f._v.size = Vector2i(z, z); f.add_child(f._v)
		var a := Animal.make(k); a.solo = true; a.rotation.y = PI; f._v.add_child(a); var c := Camera3D.new(); c.fov = 26; c.position = Vector3(0, 0.92, 2.15); f._v.add_child(c); c.rotation.x = -0.05; var l := DirectionalLight3D.new(); l.rotation = Vector3(-0.6, 0.5, 0); l.light_energy = 1.3; f._v.add_child(l)
		var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(0, 0, 0, 0); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color("8a80a8"); f._v.add_child(e)
		if dead: a.mood = "dead"; f.modulate = Color(0.45, 0.5, 0.55, 0.7)
		return f
	var _n := 0
	func _process(_d: float) -> void:   # пока портрет не нарисован и видимый, обновлять; дальше картинка стоит и ничего не тратит
		if is_visible_in_tree(): _n += 1
		if _n > 25: _v.render_target_update_mode = SubViewport.UPDATE_DISABLED; set_process(false)
class MapView extends Control:
	var d: Decoy
	func _process(_d: float) -> void: queue_redraw()
	func _draw() -> void:
		var pl := d.play.place; var k := minf(size.x / 42.0, size.y / 44.0); var c := Vector2(size.x / 2, size.y / 2 - 4 * k); var f := UI.bold(700); draw_style_box(UI.box(Color(0.05, 0.03, 0.10, 0.94), 18, 3, Color("6a4a3a"), 0), Rect2(Vector2.ZERO, size))
		for r: Array in pl.info.rooms:
			var q := Rect2(c + Vector2(r[1], r[3]) * k, Vector2(r[2] - r[1], r[4] - r[3]) * k).grow(-2); draw_rect(q, Color("3a2c4a") if not "коридор" in r[0] and r[0] != "Закулисье" else Color("241c34")); draw_rect(q, Color("8a7050"), false, 2.0)
			var z := 15; var w := f.get_string_size(r[0], HORIZONTAL_ALIGNMENT_LEFT, -1, z).x
			if w < q.size.x: draw_string(f, q.get_center() + Vector2(-w / 2, 5), r[0], HORIZONTAL_ALIGNMENT_LEFT, -1, z, Color(1, 1, 1, 0.75))
			elif q.size.y > w: draw_set_transform(q.get_center() + Vector2(5, w / 2), -PI / 2); draw_string(f, Vector2.ZERO, r[0], HORIZONTAL_ALIGNMENT_LEFT, -1, z, Color(1, 1, 1, 0.55)); draw_set_transform(Vector2.ZERO)
		for n: String in d._marks: var p: Vector3 = d._marks[n].position - pl.position; draw_circle(c + Vector2(p.x, p.z) * k, 7, Color("ff5a5a") if n[0] == "!" else UI.GOLD)
		var m := d.play.me(); var o := m.position - pl.position; var at := c + Vector2(o.x, o.z) * k; var v := Vector2(-sin(m.yaw), -cos(m.yaw)); draw_colored_polygon(PackedVector2Array([at + v * 14, at + v.rotated(2.4) * 10, at + v.rotated(-2.4) * 10]), Color("8dffb0"))
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE; _hud = _layer(); _big = _layer(); _red = ColorRect.new(); _red.color = Color(0.5, 0, 0, 0); _red.set_anchors_preset(Control.PRESET_FULL_RECT); _red.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_red)
	_list = VBoxContainer.new(); _list.position = Vector2(20, 74); _list.add_theme_constant_override("separation", 4); _hud.add_child(_list); _list.draw.connect(func() -> void: _list.draw_style_box(UI.box(Color(0.05, 0.03, 0.1, 0.55), 12, 0, Color.WHITE, 0), Rect2(Vector2(-10, -6), _list.size + Vector2(22, 14))))
	_top = Control.new(); UI.pin(_top, "t", Vector2(0, 14)); _top.custom_minimum_size = Vector2(420, 40); _top.mouse_filter = Control.MOUSE_FILTER_IGNORE; _top.draw.connect(_bar); _hud.add_child(_top)
	_alert = UI.label("", 26, Color("ff7a70"), 850); UI.pin(_alert, "t", Vector2(0, 66)); _alert.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _hud.add_child(_alert)
	_act = VBoxContainer.new(); UI.pin(_act, "br", Vector2(24, 40)); _act.alignment = BoxContainer.ALIGNMENT_END; _act.add_theme_constant_override("separation", 8); _hud.add_child(_act)
	var v := MapView.new(); v.d = d; v.custom_minimum_size = Vector2(620, 640); UI.pin(v, "c"); v.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.visible = false; add_child(v); _view = v; visible = false
func _layer() -> Control: var c := Control.new(); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(c); return c
func busy() -> bool: return (d.phase == "wait" and panel and Net.is_host()) or d.phase in ["over", "meet"]
func flash() -> void: _red.color.a = 0.75; create_tween().tween_property(_red, "color:a", 0.0, 1.6)
func _bar() -> void:
	var p := d.pub; if not "total" in p: return
	var u: float = float(p.done) / maxf(1.0, p.total); _top.draw_style_box(UI.box(Color(0.05, 0.03, 0.1, 0.8), 12, 2, Color("8a7050"), 0), Rect2(0, 0, 420, 34)); if u > 0.0: _top.draw_style_box(UI.box(Color("c98a2a"), 9, 0, Color.WHITE, 0), Rect2(5, 5, maxf(18.0, 410.0 * u), 24))
	var s := "Подготовка спектакля: %d из %d" % [p.done, p.total]; var f := UI.bold(750); _top.draw_string(f, Vector2(210 - f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x / 2, 23), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
func _clean(c: Node) -> void: for q in c.get_children(): c.remove_child(q); q.queue_free()
func refresh() -> void:
	visible = d.on() and d.play.place != null and d.play.place.id == "theatre"
	if not visible: return
	var ph := d.phase; _hud.visible = ph == "play"; map = map and ph in ["play", "wait"]; _top.queue_redraw()
	if ph != "play": menu = false
	# большие окна перестраиваются только когда меняется их содержание
	var sig := ph + str(panel) + (str(d.pub.get("opt")) + str(d.pub.get("came")) + str(Net.players.size()) if ph == "wait" else str(d.pub.get("voted")) + str(d.pub.get("alive")) if ph in ["meet", "verdict"] else "")
	if sig == _sig: return
	_sig = sig; _clean(_big); _clock = null
	match ph:
		"wait": _wait()
		"intro": _intro()
		"meet": _meet()
		"verdict": _verdict()
		"over": _over()
func _card(w: float, c := Color("6a4a3a")) -> VBoxContainer:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", UI.box(Color(0.07, 0.04, 0.12, 0.95), 22, 3, c, 24)); p.custom_minimum_size.x = w; UI.pin(p, "c"); _big.add_child(p); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); p.add_child(v); return v
func _line(v: Node, t: String, z := 18, c := Color.WHITE, w := 600) -> Label:
	var l := UI.label(t, z, c, w); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(l); return l
func _dim(a := 0.55) -> void: var b := ColorRect.new(); b.color = Color(0.01, 0, 0.03, a); b.set_anchors_preset(Control.PRESET_FULL_RECT); b.mouse_filter = Control.MOUSE_FILTER_IGNORE; _big.add_child(b)
func _who(id: int) -> Array: return [Net.players[id].name, Net.players[id].kind] if id in Net.players else d.pub.get("names", {}).get(id, ["Кто-то", "rat"])
func _wait() -> void:
	if not Net.is_host() or not panel:
		var l := UI.label("Хозяин готовит спектакль. Осмотритесь в театре, %s откроет план." % Settings.key("map") if not Net.is_host() else "Подойдите к столу в фойе и нажмите %s, чтобы начать." % Settings.key("use"), 20, UI.GOLD, 650); UI.pin(l, "t", Vector2(0, 20)); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _big.add_child(l); return
	var v := _card(820); _line(v, "Подмена", 34, UI.GOLD, 900); _line(v, "Готовьте театр к представлению и ищите подменыша среди своих. Он похож на вас во всём, только не работает, а нападает и ломает.", 16, Color("d8d0ff"), 550); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); v.add_child(h)
	for i in Decoy.MAPS.size():
		var open: bool = i < d.pub.get("maps", 1); var b := PanelContainer.new(); b.add_theme_stylebox_override("panel", UI.box(Color("5a2030") if i == 0 else Color("1c1628"), 12, 2, UI.GOLD if i == 0 else Color("4a4060"), 10)); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(b); var q := VBoxContainer.new(); b.add_child(q)
		_line(q, Decoy.MAPS[i][1], 19, Color.WHITE if open else Color(1, 1, 1, 0.45), 800); _line(q, "выбран" if i == 0 else "открыт, ещё строится" if open else "сыграйте: " + Decoy.MAPS[i - 1][1], 12, Color(1, 1, 1, 0.6), 550)
	var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 26); g.add_theme_constant_override("v_separation", 6); v.add_child(g); var o: Dictionary = d.pub.opt
	for a: Array in Decoy.OPTS:
		var r := HBoxContainer.new(); r.custom_minimum_size.x = 370; g.add_child(r); var l := UI.label(a[1], 16); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; r.add_child(l); var i: int = maxi(0, a[2].find(o[a[0]])); var n: int = a[2].size(); var x: int = o[a[0]]
		r.add_child(UI.button("‹", func() -> void: d.set_opt(a[0], a[2][posmod(i - 1, n)]), Color("3a3070"), 15)); var t := UI.label("само" if a[0] == "decoys" and x == 0 else ["нет", "да"][x] if a[0] == "show" else str(x) + (" с" if a[0] in ["cool", "talk", "vote"] else ""), 17, UI.GOLD, 750); t.custom_minimum_size.x = 56; t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; r.add_child(t); r.add_child(UI.button("›", func() -> void: d.set_opt(a[0], a[2][posmod(i + 1, n)]), Color("3a3070"), 15))
	var n := Net.players.size(); var c: int = d.pub.came.size()
	_line(v, "Пришли %d из %d." % [c, n] + (" По-настоящему интересно от четырёх человек, сейчас это проба." if n < 4 else ""), 15, Color("ffc9a0") if n < 4 else Color("a8ffc4"), 600); var e := HBoxContainer.new(); e.add_theme_constant_override("separation", 10); v.add_child(e)
	var s := UI.button("Занавес!", d.start, Color("b8323f"), 24); s.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.disabled = not d.ready_all(); e.add_child(s); e.add_child(UI.button("Осмотреться", func() -> void: panel = false; refresh(), Color("3a4a80"), 18)); e.add_child(UI.button("В холл", func() -> void: d.play.move_all("hall"), Color("4a4460"), 18))
func _intro() -> void:
	_dim(0.82); var bad := d.evil; var seen: bool = Net.me() in d.pub.cast; var v := _card(620, Color("ff3a48") if bad else Color("4dff8f")); _line(v, "Вы опоздали к началу" if not seen else "Вы подменыш" if bad else "Вы из труппы", 46, Color("ff5a62") if bad else Color("8dffb0"), 900)
	var c := CenterContainer.new(); v.add_child(c); c.add_child(Face.make(_who(Net.me())[1], 170)); var m: Array = d.mates.filter(func(i: int) -> bool: return i != Net.me())
	_line(v, "Наблюдайте за спектаклем призраком." if not seen else "Нападайте, когда никто не видит, и ломайте театр. На собрании врите." if bad else "Делайте задания и следите за остальными. Подменышей: %d." % d.pub.evils if d.pub.evils else "Проба без подменышей: просто сделайте все задания.", 20)
	if bad and m: _line(v, "С вами заодно: " + ", ".join(m.map(func(i: int) -> String: return _who(i)[0])), 19, Color("ff9a9a"), 750)
func _meet() -> void:
	_dim(0.35); var p := d.pub; var v := _card(860, Color("b8323f")); var b: int = p.meet.body; _line(v, "Найдено тело: %s" % _who(b)[0] if b else "Экстренное собрание", 32, UI.GOLD, 900); _line(v, "Созывает %s" % _who(p.meet.by)[0], 16, Color(1, 1, 1, 0.7), 550); _clock = _line(v, "", 19, Color("ffc9a0"), 700)
	var g := GridContainer.new(); g.columns = 4; g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 8); v.add_child(g); var ok: bool = d.me_alive() and not Net.me() in p.voted
	for id: int in p.cast:
		var live: bool = id in p.alive; var w := _who(id); var x := UI.button("", func() -> void: _cast(id), Color("4a2a50") if live else Color("1a1624"), 16); x.custom_minimum_size = Vector2(197, 96); x.disabled = not ok or not live; g.add_child(x); var h := HBoxContainer.new(); h.set_anchors_preset(Control.PRESET_FULL_RECT); h.offset_left = 6; h.mouse_filter = Control.MOUSE_FILTER_IGNORE; x.add_child(h); h.add_child(Face.make(w[1], 84, not live)); var q := VBoxContainer.new(); q.alignment = BoxContainer.ALIGNMENT_CENTER; q.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.add_child(q)
		var nm := UI.label(w[0], 16, Color("ff8a90") if d.evil and id in d.mates else Color.WHITE if live else Color(1, 1, 1, 0.4), 750); nm.clip_text = true; nm.custom_minimum_size.x = 98; q.add_child(nm); q.add_child(UI.label("" if live and not id in p.voted else "голос отдан" if live else "вышел из игры" if not id in Net.players else "мёртв", 13, Color("8dffb0") if live else Color(1, 1, 1, 0.4), 600))
	if ok: v.add_child(UI.button("Воздержаться", func() -> void: _cast(0), Color("4a4460"), 18))
	else: _line(v, "Голос принят, ждём остальных." if d.me_alive() else "Мёртвые не голосуют. Живые вас не слышат.", 16, Color(1, 1, 1, 0.7))
func _cast(id: int) -> void:
	if d.left > d.pub.opt.vote: Snd.play("no", -8.0); return
	d._vote.rpc_id(1, id)
func _verdict() -> void:
	var r: Dictionary = d.pub.verdict; var v := _card(620, Color("b8323f")); v.get_parent().offset_top -= 262; v.get_parent().offset_bottom -= 262; _line(v, "Изгнан артист: %s" % _who(r.who)[0] if r.who else "Никто не изгнан", 32, UI.GOLD, 900)
	if r.evil >= 0: _line(v, "Это был подменыш!" if r.evil else "Это был свой.", 24, Color("ff7a80") if r.evil else Color("8dffb0"), 800)
	for t: int in r.tally: _line(v, "%s: %s" % [_who(t)[0] if t else "Воздержались", ", ".join(r.tally[t].map(func(i: int) -> String: return _who(i)[0]))], 16, Color(1, 1, 1, 0.8), 600)
func _over() -> void:
	_dim(0.5); var r: Dictionary = d.pub.result; var crew: bool = r.win == "crew"; var v := _card(820, Color("4dff8f") if crew else Color("ff3a48")); _line(v, "Победила труппа" if crew else "Победили подменыши", 40, Color("8dffb0") if crew else Color("ff5a62"), 900); _line(v, r.why, 18); var g := GridContainer.new(); g.columns = 4; g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 8); v.add_child(g)
	for id: int in r.roles:
		var w := _who(id); var b := PanelContainer.new(); b.add_theme_stylebox_override("panel", UI.box(Color("5a1824") if r.roles[id] else Color("1c2c2a"), 12, 2, Color("ff5a62") if r.roles[id] else Color("3a6a54"), 6)); b.custom_minimum_size.x = 188; g.add_child(b); var h := HBoxContainer.new(); b.add_child(h); h.add_child(Face.make(w[1], 70)); var q := VBoxContainer.new(); q.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_child(q); var n := UI.label(w[0], 16, Color.WHITE, 750); n.clip_text = true; n.custom_minimum_size.x = 96; q.add_child(n); q.add_child(UI.label("подменыш" if r.roles[id] else "заданий: %d" % r.done.get(id, 0), 13, Color(1, 1, 1, 0.7), 600))
	_line(v, "Изгнано: %d     Время: %d:%02d" % [r.exiled, r.time / 60, r.time % 60], 17, Color("d8d0ff")); var e := HBoxContainer.new(); e.add_theme_constant_override("separation", 10); v.add_child(e)
	if Net.is_host():
		for q: Array in [["Ещё раз", func() -> void: panel = true; d.opening_again(), Color("2c9a58")], ["В холл", func() -> void: d.play.move_all("hall"), Color("4a4460")]]: var b := UI.button(q[0], q[1], q[2], 21); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; e.add_child(b)
	else: _line(v, "Хозяин решает, играть ли ещё.", 16, Color(1, 1, 1, 0.7))
func _process(_d: float) -> void:
	if not visible or not d.on(): return
	_view.visible = map and d.phase in ["play", "wait"] and d.game == null; var p := d.pub
	if _clock: _clock.text = ("Обсуждение: %d с" % ceili(d.left - p.opt.vote)) if d.left > p.opt.vote else "Голосуйте: %d с" % ceili(d.left)
	if d.phase != "play": return
	var s: String = p.sab; _alert.text = Decoy.SABS[s][1] + (": %d с" % ceili(d.left) if Decoy.SABS[s][3] > 0.0 else "") if s else ""; _alert.modulate.a = 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.008)
	var t: Array = [["Вы призрак: доделывайте задания" if not d.evil else "Вы призрак", Color("8dffb0")] if not d.me_alive() else ["Вы подменыш. Для вида:", Color("ff7a80")] if d.evil else ["Ваши задания", UI.GOLD]]
	for q: Dictionary in d.tasks: t.append([("✓ " if q.done else "• ") + TaskUI.INFO[q.k][0] + (" %d/3" % q.n if q.k == "posters" else "") + ("" if q.done else "  (%s)" % d.room("stage" if q.k == "prop" and q.n else q.k)), Color(0.5, 1, 0.65, 0.6) if q.done else Color(1, 1, 1, 0.9)])
	t.append(["%s  план театра" % Settings.key("map"), Color(1, 1, 1, 0.5)]); _fill(_list, t, 16); var a: Array = []
	if d.evil and d.me_alive():
		if menu: for i in Decoy.SABS.size(): a.append(["%d  %s" % [i + 1, Decoy.SABS.values()[i][0]], Color("ffb0a8")])
		var v := d.victim(); a.append(["%s  саботаж%s" % [Settings.key("sab"), " через %d с" % ceili(d.sab_cool) if d.sab_cool > 0.0 else ""], Color(1, 1, 1, 0.5 if d.sab_cool > 0.0 or p.sab else 1.0)]); a.append(["%s  подменить%s" % [Settings.key("hit"), " через %d с" % ceili(d.cool) if d.cool > 0.0 else ": " + _who(v)[0] if v else ""], Color("ff5a62") if v and d.cool <= 0.0 else Color(1, 1, 1, 0.5)])
	_fill(_act, a, 21)
func _fill(c: VBoxContainer, t: Array, z: int) -> void:
	while c.get_child_count() > t.size(): var q := c.get_child(-1); c.remove_child(q); q.queue_free()
	for i in t.size():
		if i >= c.get_child_count(): c.add_child(UI.label("", z, Color.WHITE, 650))
		var l: Label = c.get_child(i); if l.text != t[i][0]: l.text = t[i][0]
		l.modulate = t[i][1]
