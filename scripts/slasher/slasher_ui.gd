class_name SlasherUI extends Control
# экран «Маньяка»: роль, цели, состояние, полоса дела, карта, итоги
const STATE := {Life.OK: ["цел", "8dffb0"], Life.HURT: ["ранен", "ffc060"], Life.DOWN: ["лежит", "ff7a5a"], Life.CARRY: ["несут!", "ff5a5a"], Life.CAGE: ["в клетке", "5affa0"], Life.DEAD: ["выбыл", "8a8a9a"], Life.OUT: ["сбежал", "ffe08a"]}
const DO := {"fit": "Ставим деталь", "crank": "Заводим мотор", "lever": "Открываем ворота", "oars": "Вставляем вёсла", "save": "Открываем клетку", "raise": "Поднимаем", "heal": "Перевязываем", "lift": "Поднимаем жертву", "cage": "Запираем", "smash": "Ломаем заслон", "kick": "Выбиваем дверь", "peek": "Смотрим внутрь", "ride": "Садимся", "row": "Садимся", "take": "Берём", "untrap": "Разжимаем капкан", "disarm": "Обезвреживаем"}
var d: Slasher
var panel := true
var book := false            # открыта галерея маньяков
var _pg := 0
var map := false
var _hud: Control
var _big: Control
var _red: ColorRect
var _goals: VBoxContainer
var _act: VBoxContainer
var _team: HBoxContainer
var _bar: Control
var _pin: Control
var _view: Control
var _clock: Label
var _note: Label
var _sig := ""
var _tsig := ""
var _waves: Array = []        # волны шума: [место, время]
var _mark := 0.0
var _nt := 0.0
class CampMap extends Control:
	var d: Slasher
	func _process(_d: float) -> void: if is_visible_in_tree(): queue_redraw()
	func _draw() -> void:
		var c := d.camp(); if c == null: return
		var k := size.x / 100.0; var o := Vector2(size.x / 2, 45.0 * k); var at := func(p: Vector3) -> Vector2: return o + Vector2(p.x, p.z) * k
		var f := UI.bold(700)
		draw_style_box(UI.box(Color("cdb488"), 14, 5, Color("6a4a2a"), 0), Rect2(Vector2.ZERO, size)); draw_rect(Rect2(8, 8, size.x - 16, at.call(Vector3(0, 0, -34)).y - 8), Color("7fa0a8"))
		for l: Array in CampPlace.PATHS: draw_polyline(PackedVector2Array(l.map(func(q: Array) -> Vector2: return at.call(Vector3(q[0], 0, q[1])))), Color("9a7a4a"), 5.0, true)
		for q: Array in c._homes: var s: Vector2 = CampPlace.SIZE[q[0]] * k; draw_set_transform(at.call(Vector3(q[1], 0, q[2])), -float(q[3])); draw_rect(Rect2(-s, s * 2), Color("7a4630")); draw_rect(Rect2(-s, s * 2), Color("4a2818"), false, 2.0); draw_set_transform(Vector2.ZERO)
		for q: Array in [["Корпус", -20, 18.6], ["Костёр", 0, -4.6], ["Причал", 3, -30.5], ["Ворота", 0, 48.5], ["Сарай", 36, -25.5], ["Лодочная", 13, -23.0], ["Сторожка", 15, 41.5], ["Палатки", -34, 28.0]]: var w := f.get_string_size(q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x; draw_string(f, at.call(Vector3(q[1], 0, q[2])) - Vector2(w / 2, 0), q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("3a2414"))
		draw_circle(at.call(Vector3.ZERO), 5, Color("e0702a")); draw_rect(Rect2(at.call(d.camp()._home0.origin) - Vector2(5, 9), Vector2(10, 18)), Color("1f7a78"))
		for i in c.cages.size(): var p: Vector2 = at.call(c.cages[i].p); draw_arc(p, 6, 0, TAU, 18, Color("1c8a52"), 3.0); if i in d.pub.get("cage", {}): draw_circle(p, 5, Color("e02a2a"))
		var m := d.play.me(); if m: var p: Vector2 = at.call(m.position); var v := Vector2(-sin(m.yaw), -cos(m.yaw)); draw_colored_polygon(PackedVector2Array([p + v * 13, p + v.rotated(2.4) * 9, p + v.rotated(-2.4) * 9]), Color("c02020"))
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE; _pin = _layer(); _pin.draw.connect(_pins); _hud = _layer(); _big = _layer(); _red = ColorRect.new(); _red.color = Color(0.6, 0, 0, 0); _red.set_anchors_preset(Control.PRESET_FULL_RECT); _red.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_red)
	_goals = VBoxContainer.new(); _goals.position = Vector2(26, 74); _goals.add_theme_constant_override("separation", 3); _goals.mouse_filter = Control.MOUSE_FILTER_IGNORE; _hud.add_child(_goals); _goals.draw.connect(func() -> void: _goals.draw_style_box(UI.box(Color(0.05, 0.03, 0.1, 0.55), 12, 0, Color.WHITE, 0), Rect2(Vector2(-12, -8), _goals.size + Vector2(26, 18))))
	_act = VBoxContainer.new(); UI.pin(_act, "br", Vector2(24, 40)); _act.alignment = BoxContainer.ALIGNMENT_END; _hud.add_child(_act); _team = HBoxContainer.new(); UI.pin(_team, "t", Vector2(0, 14)); _team.add_theme_constant_override("separation", 6); _hud.add_child(_team)
	_bar = Control.new(); UI.pin(_bar, "b", Vector2(0, 118)); _bar.custom_minimum_size = Vector2(340, 46); _bar.mouse_filter = Control.MOUSE_FILTER_IGNORE; _bar.draw.connect(_job); _hud.add_child(_bar)
	_note = UI.label("", 26, UI.GOLD, 850); UI.pin(_note, "t", Vector2(0, 118)); _note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _hud.add_child(_note)
	var v := CampMap.new(); v.d = d; v.custom_minimum_size = Vector2(590, 570); UI.pin(v, "c"); v.offset_top += 34; v.offset_bottom += 34; v.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.visible = false; add_child(v); _view = v; visible = false
func _layer() -> Control: var c := Control.new(); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(c); return c
func busy() -> bool: return (d.phase == "wait" and (book or panel and Net.is_host())) or d.phase == "over"
func flash() -> void: _red.color.a = 0.6; create_tween().tween_property(_red, "color:a", 0.0, 1.1)
func mark() -> void: _mark = 0.35
func wave(p: Vector3) -> void: _waves.append([p, 1.6]); Snd.play("knock", -16.0, 0.7)
func say(t: String, c := UI.GOLD, sec := 3.2) -> void: _note.text = t; _note.modulate = c; _nt = sec
func felt(s: int, was: int) -> void:   # что со мной стало
	if was < 0: return
	match s:
		Life.HURT:
			if was == Life.OK: say("Вы ранены. Аптечка или друг вылечат", Color("ffc060"))
			elif was == Life.CAGE: say("Вас выпустили, бегите!", Color("8dffb0"))
			elif was == Life.CARRY: say("Вырвались!", Color("8dffb0"))
		Life.OK: if was == Life.HURT: say("Вы здоровы", Color("8dffb0"))
		Life.DOWN: say("Вы упали. Ползите к своим, вас могут поднять", Color("ff7a5a"), 5.0)
		Life.CARRY: say("Вас несут к клетке", Color("ff5a5a"))
		Life.CAGE: say("Ждите друзей: клетку можно открыть снаружи", Color("5affa0"), 5.0)
		Life.OUT: say("Вы сбежали!", UI.GOLD, 5.0)
		Life.DEAD: say("Вас забрал Хохотун", Color("b0b0c0"), 5.0)
func _clean(c: Node) -> void: for q in c.get_children(): c.remove_child(q); q.queue_free()
func refresh() -> void:
	visible = d.here(); if not visible: return
	var ph := d.phase; _hud.visible = ph == "play"; _pin.visible = ph == "play"; if ph != "play": map = false
	var sig := ph + str(panel) + (str(book) + str(_pg) + str(d.pub.get("vote")) + str(d.pub.get("fav")) + str(d.pub.get("opt")) + str(d.pub.get("came")) + str(d.pub.get("want")) + str(Net.players.size()) if ph == "wait" else str(d.pub.get("round", 0))); _roster()
	if sig == _sig: return
	_sig = sig; _clean(_big); _clock = null; _waves.clear()
	match ph:
		"wait": _wait()
		"intro": _intro()
		"over": _over()
func _card(w: float, c := Color("6a4a3a")) -> VBoxContainer:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", UI.box(Color(0.06, 0.045, 0.09, 0.95), 22, 3, c, 24)); p.custom_minimum_size.x = w; UI.pin(p, "c"); _big.add_child(p); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); p.add_child(v); return v
func _line(v: Node, t: String, z := 18, c := Color.WHITE, w := 600) -> Label:
	var l := UI.label(t, z, c, w); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(l); return l
func _dim(a := 0.55) -> void: var b := ColorRect.new(); b.color = Color(0.01, 0, 0.03, a); b.set_anchors_preset(Control.PRESET_FULL_RECT); b.mouse_filter = Control.MOUSE_FILTER_IGNORE; _big.add_child(b)
func _opt(k: String, x: int) -> String: return {0: "случайно", 1: "кто вызвался", 3: "голосование"}.get(x, "") if k == "pick" else ("случайный" if x == 0 else "на выбор маньяка" if x == 6 else Killers.ALL[Killers.ORDER[x - 1]].name) if k == "kind" else str(x)
func _vote_row(v: Node) -> void:   # голосование: кого поставить маньяком
	var h := HFlowContainer.new(); h.alignment = FlowContainer.ALIGNMENT_CENTER; h.custom_minimum_size.x = 700; v.add_child(h); var vt: Dictionary = d.pub.get("vote", {})
	for id: int in Net.players: var n := vt.values().count(id); h.add_child(UI.button("%s%s" % [Net.players[id].name, "  " + str(n) if n else ""], func() -> void: d._vote.rpc_id(1, id), Color("7a2a24") if vt.get(Net.me(), 0) == id else Color("3a2a34"), 15))
func _book() -> void:   # галерея: кто такой, что умеет, чем силён и чем слаб
	_dim(0.6); var k: String = Killers.ORDER[_pg]; var q: Dictionary = Killers.ALL[k]; var c := Color(q.color); var v := _card(1010, c); _line(v, "%d из %d" % [_pg + 1, Killers.ORDER.size()], 14, Color(1, 1, 1, 0.5)); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 22); v.add_child(h); h.add_child(Portrait.make(Vector2(370, 440), k, true)); var t := VBoxContainer.new(); t.add_theme_constant_override("separation", 8); t.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(t)
	var row := func(s: String, z: int, col: Color, w: int) -> void: var l := UI.label(s, z, col, w); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 580; t.add_child(l)
	row.call(q.name, 38, c, 900); row.call(q.about, 17, Color("e4dcff"), 550)
	for a: Array in [["Всегда", q.pass], [Settings.key("sab"), q.q], [Settings.key("block"), q.w]]: row.call("%s   %s" % [a[0], a[1][0]], 19, UI.GOLD, 800); row.call(a[1][1], 16, Color(1, 1, 1, 0.88), 500)
	row.call("Силён: " + q.plus, 16, Color("9affb8"), 650); row.call("Слаб: " + q.minus, 16, Color("ffa08a"), 650)
	var e := HBoxContainer.new(); e.add_theme_constant_override("separation", 10); e.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(e); var mine_: bool = d.pub.get("fav", {}).get(Net.me(), "") == k
	e.add_child(UI.button("‹", func() -> void: _pg = posmod(_pg - 1, 5); refresh(), Color("3a3070"), 20)); e.add_child(UI.button("Хочу играть этим" if not mine_ else "Вы выбрали его", func() -> void: d._fav.rpc_id(1, "" if mine_ else k), Color("7a2a24") if mine_ else Color("3a2a34"), 18)); e.add_child(UI.button("Закрыть", func() -> void: book = false; refresh(), Color("4a4460"), 18)); e.add_child(UI.button("›", func() -> void: _pg = posmod(_pg + 1, 5); refresh(), Color("3a3070"), 20))
func _wait() -> void:
	if book: _book(); return
	var w: Array = d.pub.get("want", []); var me_in: bool = Net.me() in w
	if not Net.is_host() or not panel:
		var h := VBoxContainer.new(); UI.pin(h, "t", Vector2(0, 22)); _big.add_child(h); _line(h, "Погрейтесь у костра. %s" % ("Хозяин готовит матч" if not Net.is_host() else "%s у костра: настроить матч" % Settings.key("use")), 20, UI.GOLD, 650)
		_line(h, "%s  %s" % [Settings.key("hit"), "вы вызвались быть маньяком" if me_in else "вызваться быть маньяком"], 16, Color("ff8a70") if me_in else Color(1, 1, 1, 0.8), 600); _line(h, "%s  кто бродит по лагерю" % Settings.key("map"), 16, Color(1, 1, 1, 0.8), 600)
		return
	var v := _card(800); _line(v, "Маньяк", 34, Color("ff7a5a"), 900); _line(v, "Летний лагерь закрыт много лет, но кто-то до сих пор точит тесак. Почините машину, откройте ворота и сбегите. Или сделайте так, чтобы никто не ушёл.", 16, Color("d8d0ff"), 550); var o: Dictionary = d.pub.opt
	for a: Array in Slasher.OPTS:
		var r := HBoxContainer.new(); v.add_child(r); var l := UI.label(a[1], 18); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; r.add_child(l); var i: int = maxi(0, a[2].find(o[a[0]])); var n: int = a[2].size(); var x: int = o[a[0]]
		r.add_child(UI.button("‹", func() -> void: d.set_opt(a[0], a[2][posmod(i - 1, n)]), Color("3a3070"), 16)); var t := UI.label(_opt(a[0], x), 18, UI.GOLD, 750); t.custom_minimum_size.x = 170; t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; r.add_child(t); r.add_child(UI.button("›", func() -> void: d.set_opt(a[0], a[2][posmod(i + 1, n)]), Color("3a3070"), 16))
	var hm := Net.players.size(); _line(v, "Нужен хотя бы ещё один человек: ботов здесь нет." if hm < 2 else "Игроков: %d. Один маньяк против %d." % [hm, hm - 1], 16, Color("a8ffc4"))
	if w: _line(v, "Вызвались: " + ", ".join(w.map(func(i: int) -> String: return Net.players[i].name if i in Net.players else "?")), 15, Color("ff9a80"))
	if int(o.pick) == 3: _vote_row(v)
	v.add_child(UI.button("Кто бродит по лагерю: пять маньяков", func() -> void: book = true; refresh(), Color("3a2a50"), 17))
	v.add_child(UI.button("Вы вызвались быть маньяком" if me_in else "Вызваться быть маньяком", func() -> void: d._wants.rpc_id(1, not me_in), Color("7a2a24") if me_in else Color("3a2a34"), 17)); var e := HBoxContainer.new(); e.add_theme_constant_override("separation", 10); v.add_child(e)
	var s := UI.button("Погасить костёр" if d.enough() else "Ждём остальных", d.start, Color("b8421f"), 24); s.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.disabled = not d.enough(); e.add_child(s); e.add_child(UI.button("Осмотреться", func() -> void: panel = false; refresh(), Color("3a4a80"), 18)); e.add_child(UI.button("В холл", func() -> void: d.play.move_all("hall"), Color("4a4460"), 18))
class Portrait extends SubViewportContainer:   # маньяк в рамке
	var _a: Butcher
	var _turn := false
	func _process(dt: float) -> void: if _turn: _a.rotation.y += dt * 0.5
	static func make(z: Vector2, k := "butcher", full := false) -> Portrait:
		var f := Portrait.new(); f.custom_minimum_size = z; f.stretch = true; f.mouse_filter = Control.MOUSE_FILTER_IGNORE; var v := SubViewport.new(); v.own_world_3d = true; v.transparent_bg = true; v.msaa_3d = Viewport.MSAA_4X; v.size = Vector2i(z); f.add_child(v); var a := Butcher.born(k); a.solo = true; a.rotation.y = PI - 0.35; v.add_child(a); f._a = a; f._turn = full; var c := Camera3D.new(); c.fov = 30; c.position = Vector3(0, a.head_height() - 0.25, 2.9) if not full else Vector3(0, 1.12, 5.2); v.add_child(c)
		for q: Array in [[Vector3(-0.6, 0.7, 0), Color("ffd0a0"), 1.5], [Vector3(-0.3, 3.6, 0), Color("ff4a30"), 2.2]]: var l := DirectionalLight3D.new(); l.rotation = q[0]; l.light_color = q[1]; l.light_energy = q[2]; v.add_child(l)
		var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(0, 0, 0, 0); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color("6a6088"); v.add_child(e); return f
func _intro() -> void:
	_dim(0.80); var bad := d.bad(); var inn: bool = Net.me() in d.pub.cast; var v := _card(640, Color("ff4a30") if bad else Color("4dff8f")); var K: Dictionary = d.K(); _line(v, "Матч уже идёт" if not inn else "Вы маньяк" if bad else "Бегите", 46, Color("ff6a50") if bad else Color("8dffb0"), 900); var c := CenterContainer.new(); v.add_child(c)
	if bad: c.add_child(Portrait.make(Vector2(300, 260), d.pub.kind)); _line(v, K.name, 26, UI.GOLD, 850); _line(v, K.about, 17); _line(v, "%s удар      %s %s      %s %s      %s поднять, запереть, сломать" % [Settings.key("hit"), Settings.key("sab"), K.q[0].to_lower(), Settings.key("block"), K.w[0].to_lower(), Settings.key("use")], 16, Color("ffb0a0"), 650)
	else:
		c.add_child(DecoyUI.Face.make(d.who(Net.me())[1], 170)); var n: Dictionary = d.pub.need; _line(v, "По лагерю ходит %s. Найдите ключи, колесо, аккумулятор и канистр: %d. Почините машину, заведите мотор и откройте ворота. Есть и лодка, но без вёсел." % [K.name, n.canister], 17); _line(v, "%s красться      %s бежать      %s действие      %s карта" % [Settings.key("duck"), Settings.key("run"), Settings.key("use"), Settings.key("map")], 16, Color("b0ffd0"), 650)
	_clock = _line(v, "", 18, Color(1, 1, 1, 0.7))
func _over() -> void:
	_dim(0.5); var r: Dictionary = d.pub.result; var run: bool = r.win == "run"; var v := _card(860, Color("4dff8f") if run else Color("ff4a30")); _line(v, "Выжившие победили" if run else "%s победил" % d.K().name, 40, Color("8dffb0") if run else Color("ff6a50"), 900); _line(v, r.why, 18); var g := GridContainer.new(); g.columns = 4; g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 8); v.add_child(g)
	for id: int in [r.killer] + d.runners():
		if not id in r.score: continue
		var w := d.who(id); var k: bool = id == r.killer; var s := d.st(id); var q: Dictionary = r.score[id]; var b := PanelContainer.new(); b.add_theme_stylebox_override("panel", UI.box(Color("4a1a14") if k else Color("1c2c2a") if s == Life.OUT else Color("201c2a"), 12, 2, Color("ff6a50") if k else Color(STATE[s][1]).darkened(0.3), 6)); b.custom_minimum_size.x = 197; g.add_child(b); var h := HBoxContainer.new(); b.add_child(h); h.add_child(Portrait.make(Vector2(66, 70), d.pub.kind) if k else DecoyUI.Face.make(w[1], 66, s == Life.DEAD)); var t := VBoxContainer.new(); t.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_child(t)
		var nm := UI.label(w[0], 16, Color.WHITE, 750); nm.clip_text = true; nm.custom_minimum_size.x = 110; t.add_child(nm); t.add_child(UI.label("маньяк" if k else STATE[s][0], 13, Color("ff9a80") if k else Color(STATE[s][1]))); t.add_child(UI.label("удары %d, клетки %d" % [q.hits, q.cage] if k else "ремонт %d, помощь %d" % [q.fix, q.save + q.heal], 12, Color(1, 1, 1, 0.65)))
	_line(v, "Матч шёл %d:%02d" % [r.time / 60, r.time % 60], 16, Color("d8d0ff")); var e := HBoxContainer.new(); e.add_theme_constant_override("separation", 10); v.add_child(e)
	if Net.is_host():
		for q: Array in [["Ещё раз", d.start, Color("b8421f")], ["К костру", func() -> void: panel = true; d.opening(), Color("3a4a80")], ["В холл", func() -> void: d.play.move_all("hall"), Color("4a4460")]]: var b := UI.button(q[0], q[1], q[2], 21); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; e.add_child(b)
	else: _line(v, "Хозяин решает, играть ли ещё.", 16, Color(1, 1, 1, 0.7))
func _roster() -> void:   # лица команды сверху
	if d.phase != "play": return
	var s := str(d.pub.round) + str(d.pub.st.values().map(func(q: Array) -> int: return q[0])); if s == _tsig: return
	_tsig = s; var ids := d.runners()
	if _team.get_child_count() != ids.size() or _team.get_meta("r", 0) != d.pub.round:
		_clean(_team); _team.set_meta("r", d.pub.round); var z := 58 if ids.size() < 8 else 46
		for id: int in ids: var b := PanelContainer.new(); b.mouse_filter = Control.MOUSE_FILTER_IGNORE; var q := VBoxContainer.new(); q.add_theme_constant_override("separation", 0); b.add_child(q); q.add_child(DecoyUI.Face.make(d.who(id)[1], z)); var l := UI.label("", 12, Color.WHITE, 700); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; q.add_child(l); _team.add_child(b)
	for i in ids.size(): var s_: Array = STATE[d.st(ids[i])]; var b: PanelContainer = _team.get_child(i); var c := Color(s_[1]); b.add_theme_stylebox_override("panel", UI.box(Color(0.05, 0.03, 0.1, 0.65), 10, 3 if ids[i] == Net.me() else 2, c, 4)); b.get_child(0).get_child(1).text = s_[0]; b.get_child(0).get_child(1).modulate = c; b.modulate.a = 0.55 if d.st(ids[i]) in [Life.DEAD, Life.OUT] else 1.0
func _job() -> void:
	var u := -1.0; var t := ""; var c := UI.GOLD; var l: Array = d.pub.get("st", {}).get(Net.me(), [])
	if d.job: u = clampf(d.job.t / d.job.need, 0.0, 1.0); t = DO.get(d.job.do, "")
	elif not d.bad() and l:
		match l[0]:
			Life.CARRY: u = clampf(1.0 - _life / Killers.RUNNER.wiggle, 0, 1); t = "Вырываемся"; c = Color("ff7a5a")
			Life.CAGE: u = clampf(_life / d._cage_t(l[1]), 0, 1); t = "Осталось %d с" % ceili(_life); c = Color("5affa0")
			Life.DOWN: u = clampf(_life / Killers.RUNNER.bleed, 0, 1); t = "Силы уходят: %d с" % ceili(_life); c = Color("ff5a5a")
	if u < 0.0: return
	_bar.draw_style_box(UI.box(Color(0.05, 0.03, 0.1, 0.8), 10, 2, Color(1, 1, 1, 0.25), 0), Rect2(0, 24, 340, 20)); if u > 0.02: _bar.draw_style_box(UI.box(c, 7, 0, Color.WHITE, 0), Rect2(4, 28, 332.0 * u, 12))
	var f := UI.bold(750); _bar.draw_string_outline(f, Vector2(170 - f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x / 2, 16), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 6, Color(0, 0, 0, 0.7)); _bar.draw_string(f, Vector2(170 - f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x / 2, 16), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
var _life := 0.0
var _lseq := ""
func _pins() -> void:   # метки поверх мира
	var cam := get_viewport().get_camera_3d(); if cam == null or d.play.me() == null or d.camp() == null: return
	var c := d.camp(); var f := UI.bold(800); var z := _pin.size / get_viewport().get_visible_rect().size
	var put := func(p: Vector3, t: String, col: Color, edge := true) -> void:
		var bk := cam.is_position_behind(p); var s := cam.unproject_position(p) * z; var r := Rect2(Vector2(40, 60), _pin.size - Vector2(80, 150)); if bk: s = _pin.size - s; s.y = r.end.y
		if not r.has_point(s):
			if not edge: return
			s = s.clamp(r.position, r.end)
		var m := cam.global_position.distance_to(p); var x := "%s %d м" % [t, m]; var w := f.get_string_size(x, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x; _pin.draw_colored_polygon(PackedVector2Array([s + Vector2(0, -8), s + Vector2(7, 0), s + Vector2(0, 8), s + Vector2(-7, 0)]), col); _pin.draw_string_outline(f, s + Vector2(-w / 2, 24), x, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 5, Color(0, 0, 0, 0.7)); _pin.draw_string(f, s + Vector2(-w / 2, 24), x, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, col)
	if d.bad():
		for q: Array in _waves: var s := cam.unproject_position(q[0] + Vector3(0, 0.8, 0)) * z; if not cam.is_position_behind(q[0]): _pin.draw_arc(s, 14 + 50 * (1.6 - q[1]), 0, TAU, 32, Color(1, 0.45, 0.3, q[1] / 1.6), 4.0, true)
		if d.runners().any(func(i: int) -> bool: return d.st(i) == Life.CARRY):
			var b := -1; var bl := 1e9; for i in c.cages.size(): if not i in d.pub.cage: var l := Slasher.flat(d.play.me().position, c.cages[i].p); if l < bl: bl = l; b = i
			if b >= 0: put.call(c.cages[b].p + Vector3(0, 2.6, 0), "клетка", Color("5affa0"))
	else:
		for id: int in d.runners(): if id != Net.me() and id in d.folk: var s := d.st(id); if s in [Life.CAGE, Life.DOWN]: put.call(d.pos(id) + Vector3(0, 1.7, 0), d.who(id)[0], Color("5affa0") if s == Life.CAGE else Color("ff7a5a"))
		if d.able(Net.me()) and not d.pub.get("gone_car", false):
			var v: Array = d.pub.inv.get(Net.me(), ["", ""]); var part: bool = v[0] != "" and d.pub.got[v[0]] < d.pub.need[v[0]]; if part or _fit() and (d.pub.eng < 1.0 or d.pub.gate >= 1.0): put.call(c.car.position + Vector3(0, 2.3, 0), "машина", UI.GOLD)
			elif d.pub.eng >= 1.0 and d.pub.gate < 1.0: put.call(c.lever.position + Vector3(0, 1.8, 0), "рычаг ворот", UI.GOLD)
		if d._spy > 0.0 and d.killer() in d.folk: put.call(d.pos(d.killer()) + Vector3(0, 2.2, 0), "ОН", Color("ff4a30"))
		if v_oars() and not d.pub.oars: put.call(c.boat.position + Vector3(0, 1.3, 0), "лодка", Color("9ad0ff"))
	_foe(cam, z, put)
	if _mark > 0.0: var o := _pin.size / 2; for a in 4: var u := Vector2.from_angle(PI / 4 + a * PI / 2); _pin.draw_line(o + u * 10, o + u * 24, Color(1, 0.4, 0.3, _mark * 3.0), 4.0, true)
func _foe(cam: Camera3D, z: Vector2, put: Callable) -> void:   # что видит маньяк благодаря способностям
	if not d.bad():
		for id: int in d.pub.snared: if id != Net.me() and id in d.folk: put.call(d.pos(id) + Vector3(0, 1.6, 0), "капкан: " + d.who(id)[0], Color("ffb060"))
		return
	var w := d.pw; var o := _pin.size / 2
	for q: Array in w.trail:
		var p: Vector3 = q[0] + Vector3(0, 0.1, 0); if cam.is_position_behind(p): continue
		var s := cam.unproject_position(p) * z; var a := clampf(1.0 - q[1] / 15.0, 0.15, 1.0) * minf(1.0, (7.0 - q[2]) * 0.8); _pin.draw_circle(s, 5.0 + 5.0 * a, Color(0.75, 1.0, 0.35, a * 0.85)); _pin.draw_arc(s, 10.0 + 8.0 * fposmod(q[2] * 0.7, 1.0), 0, TAU, 20, Color(0.75, 1.0, 0.35, a * 0.5), 2.0, true)
	for i: int in d.pub.traps: if d.pub.traps[i][2] != 0: put.call(d.pub.traps[i][0] + Vector3(0, 0.8, 0), "попался", Color("b8ff5a"))
	if d.pub.mark and d.pub.mark in d.folk: put.call(d.pos(d.pub.mark) + Vector3(0, 1.6, 0), "метка", Color("ffd06a"))
	if d.pub.kind != "ranger": return
	if w.steady(): for id: int in d.runners(): if d.able(id) and not id in d.pub.hid and id in d.folk and d.pos(id).distance_to(cam.global_position) > 9.0 and not cam.is_position_behind(d.pos(id)) and not d.wall(d.play.me().position, d.pos(id)): var s := cam.unproject_position(d.pos(id) + Vector3(0, 0.55, 0)) * z; _pin.draw_arc(s, 17, 0, TAU, 28, Color(1.0, 0.82, 0.4, 0.75), 2.5, true)
	if w.aiming:
		var u := clampf(w.ready_ / Killers.AIM, 0.0, 1.0); var r := lerpf(46.0, 9.0 if w.steady() else 17.0, u); var c := Color(1.0, 0.85, 0.45, 0.5 + 0.5 * u); for a in 4: var g := Vector2.from_angle(a * PI / 2); _pin.draw_line(o + g * r, o + g * (r + 13), c, 3.0, true)
		_pin.draw_circle(o, 2.2, c); _pin.draw_arc(o, r + 22, -PI / 2, -PI / 2 + TAU * u, 40, Color(1, 0.85, 0.45, 0.35), 3.0, true)
func v_oars() -> bool: return d.pub.inv.get(Net.me(), ["", ""])[1] == "oars"
func _fit() -> bool: return d.pub.need.keys().all(func(q: String) -> bool: return d.pub.got[q] >= d.pub.need[q])
func _process(dt: float) -> void:
	if not visible or not d.on(): return
	if d.phase == "intro" and _clock: _clock.text = "Начинаем через %d" % ceili(d.left)
	if d.phase == "wait" and not (Net.is_host() and panel) and Input.is_action_just_pressed("hit") and not d.play.stopped(): d._wants.rpc_id(1, not Net.me() in d.pub.want)
	_view.visible = map and d.phase == "play"; if d.phase != "play": return
	_mark = maxf(0.0, _mark - dt); _nt = maxf(0.0, _nt - dt); _note.visible = _nt > 0.0; for w: Array in _waves: w[1] -= dt
	_waves = _waves.filter(func(w: Array) -> bool: return w[1] > 0.0); _pin.queue_redraw(); _bar.queue_redraw(); var p := d.pub; var l: Array = p.st.get(Net.me(), []); var sq := str(l); if sq != _lseq: _lseq = sq; _life = l[2] if l else 0.0
	_life = maxf(0.0, _life - dt); var t: Array = [["%d:%02d" % [int(d.left) / 60, int(d.left) % 60], Color("ff7a5a") if d.left < 60.0 else UI.GOLD]]; var W := Color(1, 1, 1, 0.92); var G := Color(0.5, 1, 0.65, 0.65)
	if d.bad(): t.append(["Не дайте никому сбежать", Color("ff9a80")])
	for k: String in ["keys", "wheel", "battery", "canister"]: var ok: bool = p.got[k] >= p.need[k]; t.append([("✓ " if ok else "• ") + Slasher.PARTS[k][0] + (" %d/%d" % [p.got[k], p.need[k]] if p.need[k] > 1 else ""), G if ok else W])
	t.append([("✓ " if p.eng >= 1.0 else "• ") + "Завести мотор", G if p.eng >= 1.0 else W if _fit() else Color(1, 1, 1, 0.4)]); t.append([("✓ " if p.gate >= 1.0 else "• ") + "Открыть ворота", G if p.gate >= 1.0 else W if p.eng >= 1.0 else Color(1, 1, 1, 0.4)]); if p.gate >= 1.0: t.append(["Машина уехала, бегите за ворота" if p.get("gone_car", false) else "Уезжайте или бегите за ворота", UI.GOLD]); if "go_car" in p and not p.get("gone_car", false): t.append(["Отъезд через %d с" % maxi(0, ceili(d.left - float(p.go_car))), Color("ffb060")])
	t.append(["%s  карта" % Settings.key("map"), Color(1, 1, 1, 0.5)]); _fill(_goals, t, 16); _goals.queue_redraw(); var a: Array = []
	if d.bad():
		var K := d.K(); var w := d.pw; var cq: float = d.dash_cool if p.kind == "butcher" else w.cq; a.append(["%s  %s%s" % [Settings.key("sab"), K.q[0].to_lower(), " через %d с" % ceili(cq) if cq > 0.0 else " (%d из %d)" % [p.traps.size(), Killers.TRAPS] if p.kind == "hunter" else ""], Color(1, 1, 1, 0.5 if cq > 0.0 else 1.0)])
		var cw: float = w.load_ if p.kind == "ranger" else w.cw; a.append(["%s  %s%s" % [Settings.key("block"), K.w[0].to_lower(), (" перезарядка" if cw > 0.0 else " (держать), болтов %d" % p.bolts) if p.kind == "ranger" else " через %d с" % ceili(cw) if cw > 0.0 else ""], Color(1, 1, 1, 0.5 if cw > 0.0 or p.kind == "ranger" and p.bolts == 0 else 1.0)])
		if p.veil: a.append(["Вас почти не видно, бить нельзя", Color("8ab8ff")])
		if p.rage: a.append(["Двери и заслоны не удержат", Color("ff8a5a")])
		a.append(["%s  удар" % Settings.key("hit"), Color(1, 0.45, 0.35, 0.5 if d.cool > 0.0 else 1.0)])
	elif d.able(Net.me()):
		if Net.me() in p.snared: a.append(["Капкан: выбираетесь", Color("ff7a5a")])
		if p.mark == Net.me(): a.append(["На вас метка: скройтесь с глаз", Color("ffd06a")])
		var v: Array = p.inv.get(Net.me(), ["", ""]); if v[0] != "": a.append(["Несёте: %s   (%s бросить)" % [Slasher.PARTS[v[0]][0].to_lower(), Settings.key("drop")], UI.GOLD])
		if v[1] != "": a.append([Slasher.TOOLS[v[1]] + ("   (%s применить)" % Settings.key("hit") if v[1] in ["medkit", "cracker"] else "   (чинит быстрее)" if v[1] == "toolbox" else "   (отнесите к лодке)"), Color("9ad0ff")])
		if Net.me() in p.hid: a.append(["Вас не видно. Дышите тише", Color("8dffb0")])
	_fill(_act, a, 20)
func _fill(c: VBoxContainer, t: Array, z: int) -> void:
	while c.get_child_count() > t.size(): var q := c.get_child(-1); c.remove_child(q); q.queue_free()
	for i in t.size():
		if i >= c.get_child_count(): c.add_child(UI.label("", z, Color.WHITE, 650))
		var l: Label = c.get_child(i); if l.text != t[i][0]: l.text = t[i][0]
		l.modulate = t[i][1]
