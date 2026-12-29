class_name MessUI extends Control
# экран «КУЧИ МАЛЫ»: гора сбоку с метками, что в лапах, подсказки по делу, шкаф с деталями, итоги
const RED := Color("ff7a6a")
const BONE := Color("f2e6cf")
var g: Mess
var store := false
var panel := true
var gale := Vector3.ZERO
var _hud: Control
var _big: Control
var _dark: ColorRect
var _sig := ""
var _word: Array = ["", 0.0, Color.WHITE]
var _head: Array = ["", "", 0.0, Color.WHITE]
static var _ics := {}
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE; _hud = _layer(); _hud.draw.connect(_paint); _dark = ColorRect.new(); _dark.color = Color(0, 0, 0, 0); _dark.set_anchors_preset(Control.PRESET_FULL_RECT); _dark.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_dark); _big = _layer(); visible = false
func _layer() -> Control: var c := Control.new(); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(c); return c
func busy() -> bool: return g.here() and ((panel and g.phase == "wait") or store or g.phase == "over")
func say(t: String, c := UI.GOLD, sec := 1.6) -> void: _word = [t, sec, c]
func head(t: String, sub: String, c: Color, sec := 3.6) -> void: _head = [t, sub, sec, c]
func blink() -> void: _dark.color.a = 1.0; create_tween().tween_property(_dark, "color:a", 0.0, 0.7)
func phase_(ph: String) -> void: store = false; panel = ph == "wait"; refresh(true)
static func icon(k: String) -> Texture2D:
	if not k in _ics: var f := "res://art/mess/ic_%s.png" % k; _ics[k] = load(f) if ResourceLoader.exists(f) else null
	return _ics[k]
func _input(e: InputEvent) -> void:
	if not visible or e.is_echo(): return
	if store and (e.is_action_pressed("use") or (e is InputEventKey and e.pressed and e.physical_keycode == KEY_ESCAPE)): store = false; refresh(true); get_viewport().set_input_as_handled()
	elif g.phase == "wait" and e.is_action_pressed("drop"): panel = not panel; refresh(true); get_viewport().set_input_as_handled()
func refresh(force := false) -> void:
	visible = g.here(); if not visible: return
	var sig := g.phase + str(store, panel) + (str(g.pub.get("came"), g.pub.get("opt"), Net.players.size()) if g.phase == "wait" else ""); if sig == _sig and not force: return
	_sig = sig; for c in _big.get_children(): _big.remove_child(c); c.queue_free()
	if g.phase == "wait" and panel: _wait()
	elif g.phase == "over": _over()
	elif store: _shop()
func _card(w: float, c: Color) -> VBoxContainer: var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", UI.box(Color(0.075, 0.050, 0.070, 0.95), 18, 3, c, 20)); p.custom_minimum_size.x = w; UI.pin(p, "c"); _big.add_child(p); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); p.add_child(v); return v
func _line(v: Node, t: String, z := 17, c := Color.WHITE, w := 600) -> Label: var l := UI.label(t, z, c, w); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(l); return l
func _row(v: Node, sep := 10) -> HBoxContainer: var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation", sep); v.add_child(h); return h
func _wait() -> void:
	var v := _card(820, Color("c8743a")); _line(v, "КУЧА МАЛА", 36, UI.GOLD, 900); _line(v, "Заберитесь на гору и позвоните в колокол. Дорога обвалилась, так что мосты, лестницы и машины придётся собирать из хлама. Клей у вас бесконечный, терпение нет.", 16, Color("e0ccb0"))
	var k := [["%s" % Settings.key("hit"), "взять, поднять друга"], [Settings.key("block"), "приклеить ношу"], [Settings.key("shop") + " " + Settings.key("duck"), "повернуть ношу"], ["колесо", "ближе и дальше"], [Settings.key("drop"), "швырнуть"], [Settings.key("report"), "отлепить; держать: к привалу"], [Settings.key("sab"), "верёвка: кольцо, деталь, друг"], [Settings.key("use"), "шкаф с деталями, мотор, ворот"]]
	var gr := GridContainer.new(); gr.columns = 4; gr.add_theme_constant_override("h_separation", 14); gr.add_theme_constant_override("v_separation", 8); v.add_child(gr); for q: Array in k: var a := UI.label(q[0], 16, UI.GOLD, 800); a.custom_minimum_size.x = 96; a.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; gr.add_child(a); var b := UI.label(q[1], 16, Color.WHITE, 550); b.custom_minimum_size.x = 268; gr.add_child(b)
	for o: Array in Mess.OPTS:
		var h := _row(v); var l := UI.label(o[1], 17, Color("e8d8c0"), 650); l.custom_minimum_size.x = 210; h.add_child(l); var i: int = o[2].find(g.pub.get("opt", {}).get(o[0], 0)); var t: String = g.map().info.zones[i] if o[0] == "zone" else ["упал: начинай сначала", "упал: назад к привалу"][1 - i] if o[0] == "save" else ["тихая гора", "как обычно"][i]
		if Net.is_host(): for s: int in [-1, 1]: var b := UI.button("<" if s < 0 else ">", func() -> void: g.set_opt(o[0], o[2][posmod(i + s, o[2].size())]), Color("6a4060"), 18); b.custom_minimum_size.x = 44; h.add_child(b)
		var n := UI.label(t, 18, UI.GOLD, 700); n.custom_minimum_size.x = 260; n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; h.add_child(n); if Net.is_host(): h.move_child(n, 2)
	var c := _row(v); if Net.is_host(): var b := UI.button("В путь!" if g.ready_all() else "Ждём остальных", func() -> void: g.start(), Color("3a8a5a")); b.disabled = not g.ready_all(); c.add_child(b)
	else: _line(v, "Поход начнёт хозяин комнаты", 17, Color("c8b8a0"))
	_line(v, "%s  спрятать окно и размяться" % Settings.key("drop"), 14, Color("a89888"))
func _shop() -> void:
	var v := _card(900, Color("c8743a")); _line(v, "ШКАФ С ДЕТАЛЯМИ", 28, UI.GOLD, 900); var n := 0; for b: MessBody in g.kin.values(): if is_instance_valid(b): n += b.parts.size()
	var tip := UI.label("Деталей на горе: %d" % n, 16, Color("d8c8b0"), 600); tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var gr := GridContainer.new(); gr.columns = 6; gr.add_theme_constant_override("h_separation", 8); gr.add_theme_constant_override("v_separation", 8); v.add_child(gr); v.add_child(tip)
	for k: String in MessParts.SHOP:
		var a: Dictionary = MessParts.ALL[k]; var b := Button.new(); b.custom_minimum_size = Vector2(138, 112); b.focus_mode = Control.FOCUS_NONE; for s: String in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(s, UI.box(Color(0.20, 0.13, 0.17) if s == "normal" else Color(0.34, 0.20, 0.24), 12, 2, Color("7a5048") if s == "normal" else UI.GOLD, 6))
		var x := VBoxContainer.new(); x.set_anchors_preset(Control.PRESET_FULL_RECT); x.mouse_filter = Control.MOUSE_FILTER_IGNORE; x.alignment = BoxContainer.ALIGNMENT_CENTER; b.add_child(x); var t := TextureRect.new(); t.texture = icon(k); t.custom_minimum_size = Vector2(120, 68); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; t.mouse_filter = Control.MOUSE_FILTER_IGNORE; x.add_child(t); var l := UI.label(a.n, 15, Color.WHITE, 650); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.mouse_filter = Control.MOUSE_FILTER_IGNORE; x.add_child(l)
		b.mouse_entered.connect(func() -> void: tip.text = "%s, %d кг: %s" % [a.n, int(a.m), a.d]); b.pressed.connect(func() -> void: g._want.rpc_id(1, k); store = false; refresh(true)); gr.add_child(b)
	_line(v, "%s  закрыть" % Settings.key("use"), 14, Color("a89888"))
static func clock_(t: float) -> String: return "%d:%02d" % [int(t) / 60, int(t) % 60]
func _over() -> void:
	var r: Dictionary = g.pub.get("res", {}); if r.is_empty(): return
	var v := _card(820, UI.GOLD); _line(v, "ВЕРШИНА!", 40, UI.GOLD, 900); _line(v, "В колокол позвонил игрок %s" % g.who(r.by), 18, BONE); var h := _row(v, 26)
	for q: Array in [["время", clock_(r.t)], ["деталей взято", str(r.used)], ["сломано", str(r.broke)], ["склеек", str(r.glue)], ["падений", str(r.fall)], ["уточек", "%d из %d" % [r.ducks, g.map().ducks.size()]]]: var x := VBoxContainer.new(); h.add_child(x); _line(x, q[1], 30, Color.WHITE, 850); _line(x, q[0], 14, Color("c8b49a"))
	if int(r.from) > 0: _line(v, "Начали с зоны «%s»" % g.map().info.zones[int(g.pub.opt.zone)], 15, Color("c8b49a"))
	var best := func(k: String, m: int) -> int:
		var b := 0
		for id: int in r.f: if b == 0 or m * r.f[id][k] > m * r.f[b][k]: b = id
		return b
	var titles := {}; if r.f.size() > 0: for q: Array in [["glue", 1, "главный по жвачке"], ["use", 1, "завхоз"], ["fall", 1, "лучший летун"], ["fall", -1, "кошачьи лапы"]]: var id: int = best.call(q[0], q[1]); if not id in titles: titles[id] = q[2]
	var gr := GridContainer.new(); gr.columns = 2; gr.add_theme_constant_override("h_separation", 26); gr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; v.add_child(gr)
	for id: int in r.f: var x := HBoxContainer.new(); x.custom_minimum_size.x = 350; x.add_theme_constant_override("separation", 8); x.add_child(DecoyUI.Face.make(Net.players[id].kind if id in Net.players else "rat", 38)); x.add_child(UI.label("%s   падений %d, склеек %d%s" % [g.who(id), r.f[id].fall, r.f[id].glue, ". " + String(titles[id]) if id in titles else ""], 15, UI.GOLD if id == Net.me() else Color.WHITE, 650)); gr.add_child(x)
	var c := _row(v); if Net.is_host(): c.add_child(UI.button("В особняк", func() -> void: g.play.move_all("hall"), Color("3a8a5a")))
	else: _line(v, "Скоро вернёмся в особняк", 15, Color("a89888"))
func _process(d: float) -> void:
	if not visible: return
	_word[1] = maxf(0.0, _word[1] - d); _head[2] = maxf(0.0, _head[2] - d); if store and (g.play.me() == null or not g.map().disps.any(func(o: Node3D) -> bool: return o.position.distance_to(g.play.me().position) < 3.6)): store = false; refresh(true)
	if g.here() and not g.play.stopped() and g.play.me() and not g.play.me().bot: var b := busy(); var want := Input.MOUSE_MODE_VISIBLE if b else Input.MOUSE_MODE_CAPTURED; if Input.mouse_mode != want and DisplayServer.window_is_focused(): Input.mouse_mode = want
	_hud.queue_redraw()
func _txt(p: Vector2, t: String, z: int, c: Color, al := 0, w := 750) -> void: var f := UI.bold(w); var s := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x; p.x -= s / 2 if al == 1 else s if al == 2 else 0.0; _hud.draw_string_outline(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, z, 6, Color(0.05, 0.02, 0.04, 0.8 * c.a)); _hud.draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, z, c)
func _paint() -> void:
	if not g.here() or g.phase == "over": return
	var Z := _hud.size; var c := Z / 2; var m := g.me_; var a: Dictionary = m.aim; var q := g.play.me(); if q == null: return
	var hot: bool = a.get("t", "") != "" or a.get("ring", -1) >= 0
	if not busy(): _hud.draw_circle(c, 4.0, Color(0, 0, 0, 0.5)); _hud.draw_circle(c, 2.6, UI.GOLD if hot else Color(1, 1, 1, 0.8)); if a.get("ring", -1) >= 0: _hud.draw_arc(c, 13.0, 0, TAU, 28, UI.GOLD, 2.0, true)
	_mountain(Z)
	if g.phase == "wait": _txt(Vector2(c.x, 46), "Разминка. %s: окно похода" % Settings.key("drop"), 20, UI.GOLD, 1)
	else: _txt(Vector2(26, 44), g.map().info.zones[maxi(g._zone, 0)], 22, UI.GOLD); _txt(Vector2(26, 70), "%s    уточек %d из %d" % [clock_(maxf(0.0, g.clock - float(g.pub.get("t0", 0.0)))), g.pub.get("ducks", []).size(), g.map().ducks.size()], 16, BONE)
	var l: Array = []; var K := func(k: String) -> String: return Settings.key(k)
	if m.held:
		var b: MessBody = g.kin.get(m.held); if is_instance_valid(b): var kg := int(b.mass); _txt(Vector2(c.x, Z.y - 96), "%s, %d кг%s" % [MessParts.ALL[b.parts[b.parts.keys()[0]].k].n if b.parts.size() == 1 else "Куча из %d деталей" % b.parts.size(), kg, "" if kg < 75 else ": тяжело, зовите друзей" if kg < 170 else ": одному не сдвинуть"], 18, Color.WHITE if kg < 75 else RED, 1)
		l = ["%s отпустить" % K.call("hit"), "%s приклеить" % K.call("block"), "%s %s повернуть" % [K.call("shop"), K.call("duck")], "колесо ближе, дальше", "%s швырнуть" % K.call("drop")]
	elif m._toting(): l = ["%s поставить" % K.call("hit"), "%s бросить" % K.call("drop")]
	else:
		match a.get("t", ""):
			"part":
				l.append("%s взять: %s" % [K.call("hit"), MessParts.ALL.get(a.k, {"n": ""}).n]); if a.k in MessParts.WORK: l.append("%s %s" % [K.call("use"), {"engine": "мотор", "fan": "вентилятор", "rocket": "поджечь", "bomb": "поджечь", "cannon": "залезть и выстрелить"}[a.k]])
				var b: MessBody = g.kin.get(a.b); if is_instance_valid(b) and (b.links or b.axle): l.append("%s отлепить" % K.call("report"))
			"player": l.append("%s поднять: %s" % [K.call("hit"), g.who(a.id)])
			"disp": l.append("%s шкаф с деталями" % K.call("use"))
			"bell": l.append("%s позвонить в колокол" % K.call("use"))
			"crank": l.append("%s держать: крутить ворот" % K.call("use"))
		if a.get("ring", -1) >= 0 or a.get("t", "") in ["part", "player"]: l.append("%s верёвка" % K.call("sab"))
		if m.my_rope() >= 0: l.append("%s отцепиться" % K.call("sab") if l.is_empty() else "колесо: длина верёвки")
	if l and not busy(): _txt(Vector2(c.x, Z.y - 66), "     ".join(l), 17, Color(1, 1, 1, 0.92), 1, 650)
	if m._rhold > 0.4: _hud.draw_arc(c, 24.0, -PI / 2, -PI / 2 + TAU * clampf((m._rhold - 0.4) / 0.7, 0, 1), 30, UI.GOLD, 5.0, true); _txt(c + Vector2(0, 52), "к привалу", 16, UI.GOLD, 1)
	if _word[1] > 0.0: _txt(Vector2(c.x, Z.y * 0.68), _word[0], 21, Color(_word[2], minf(1.0, _word[1] * 3.0)), 1)
	if _head[2] > 0.0: var al := minf(1.0, minf(_head[2] * 2.0, (3.6 - _head[2]) * 4.0 + 0.2)); _txt(Vector2(c.x, Z.y * 0.24), _head[0], 46, Color(_head[3], al), 1, 900); _txt(Vector2(c.x, Z.y * 0.24 + 34), _head[1], 19, Color(1, 1, 1, al), 1)
func _mountain(Z: Vector2) -> void:   # гора сбоку: кто на какой высоте
	var x := Z.x - 44.0; var y1 := Z.y * 0.80; var y0 := Z.y * 0.20; var top := g.map().bell_at().y; var Y := func(h: float) -> float: return lerpf(y1, y0, clampf(h / top, -0.03, 1.0))
	var cols := [Color("d8a060"), Color("9098b0"), Color("80c858"), Color("c8e4ff"), Color("b090d8")]; var led: Array = g.map().info.ledge; var h0 := 0.0
	for z in 5:
		var h1 := top; for l: Array in led: if int(l[2]) == z + 1: h1 = l[4]; break
		_hud.draw_rect(Rect2(x - 5, Y.call(h1), 10, Y.call(h0) - Y.call(h1)), cols[z]); h0 = h1
	_hud.draw_rect(Rect2(x - 7, y0 - 2, 14, y1 - y0 + 4), Color(0.08, 0.05, 0.07, 0.9), false, 3.0); _hud.draw_circle(Vector2(x, y0 - 14), 8.0, UI.GOLD); for q: Array in g.map().info.camps: _hud.draw_line(Vector2(x - 9, Y.call(q[1])), Vector2(x + 9, Y.call(q[1])), Color(1, 1, 1, 0.75), 2.0)
	for id: int in g.folk: var p := g.body(id); if p: var yy: float = Y.call(p.position.y); var me := id == Net.me(); _hud.draw_circle(Vector2(x - 24, yy), 9.0 if me else 7.0, Color(Animal.TINT[p.kind])); _hud.draw_arc(Vector2(x - 24, yy), 9.5 if me else 7.5, 0, TAU, 20, UI.GOLD if me else Color(0, 0, 0, 0.7), 2.0, true); if not me: _txt(Vector2(x - 38, yy + 5), g.who(id), 13, Color(1, 1, 1, 0.8), 2)
	var my: float = Y.call(q_y()); _txt(Vector2(x - 40, my + 6), "%d м" % int(maxf(0, q_y())), 16, UI.GOLD, 2)
func q_y() -> float: return g.play.me().position.y if g.play.me() else 0.0
