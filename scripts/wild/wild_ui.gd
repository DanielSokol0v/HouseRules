class_name WildUI extends Control
# экран «ДИКОЙ ПОТАСОВКИ»: выбор игры и арены, равновесие и силы, счёт, метки над кругом и мячом, лента вылетов, итоги
const TEAM := [Color("ff6a5a"), Color("5ab0ff")]
const TNAME := ["КРАСНЫЕ", "СИНИЕ"]
const BONE := Color("f2e6cf")
var g: Wild
var panel := true
var count := 0.0
var task: Array = []         # [задание, сколько, готово]
var _hud: Control
var _big: Control
var _dark: ColorRect
var _sig := ""
var _word: Array = ["", 0.0, Color.WHITE]
var _head: Array = ["", "", 0.0, Color.WHITE, 3.6]
var _feed: Array = []        # [текст, цвет, время]
var _mark := 0.0
var _mbig := false
var _hurt := 0.0
var _hdir := 0.0
var _tired := 0.0
var _bal := 1.0
static var _ics := {}
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE; _hud = _layer(); _hud.draw.connect(_paint); _dark = ColorRect.new(); _dark.color = Color(0, 0, 0, 0); _dark.set_anchors_preset(Control.PRESET_FULL_RECT); _dark.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_dark); _big = _layer(); visible = false
func _layer() -> Control: var c := Control.new(); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(c); return c
func busy() -> bool: return g.here() and ((panel and g.phase == "wait") or g.phase == "over")
func say(t: String, c := UI.GOLD, sec := 1.6) -> void: _word = [t, sec, c]
func head(t: String, sub: String, c: Color, sec := 3.0) -> void: _head = [t, sub, sec, c, sec]
func blink(k := 0.6) -> void: _dark.color.a = 1.0; create_tween().tween_property(_dark, "color:a", 0.0, k)
func mark(big: bool) -> void: _mark = 0.22; _mbig = big
func hurt(v: Vector3, b: float) -> void: _hurt = clampf(b / 60.0, 0.25, 1.0); _hdir = atan2(v.x, v.z)
func puffed() -> void: _tired = 0.8; Snd.play("w_tired", -10.0, randf_range(0.95, 1.1))
func feed(id: int, by: int) -> void: feed_text("%s выкидывает: %s" % [g.who(by), g.who(id)] if by else "%s улетает" % g.who(id), TEAM[g.side(by)] if by and g.side(by) >= 0 else BONE)
func feed_text(t: String, c: Color) -> void: _feed.push_front([t, c, 5.0]); if _feed.size() > 6: _feed.pop_back()
func phase_(ph: String) -> void: panel = ph == "wait"; count = 3.6 if ph == "count" else 0.0; refresh(true); if ph == "wait": _feed = []; task = []
static func pic(m: String) -> Texture2D:
	if not m in _ics: var f := "res://art/wild/pic_%s.jpg" % m; _ics[m] = load(f) if ResourceLoader.exists(f) else null
	return _ics[m]
func _input(e: InputEvent) -> void:
	if not visible or e.is_echo(): return
	if g.phase == "wait" and e.is_action_pressed("map"): panel = not panel; refresh(true); get_viewport().set_input_as_handled()
func refresh(force := false) -> void:
	visible = g.here(); if not visible: return
	var sig := g.phase + str(panel) + (str(g.pub.get("came"), g.pub.get("opt"), Net.players.size()) if g.phase == "wait" else ""); if sig == _sig and not force: return
	_sig = sig; for c in _big.get_children(): _big.remove_child(c); c.queue_free()
	if g.phase == "wait" and panel: _wait()
	elif g.phase == "over": _over()
func _card(w: float, c: Color) -> VBoxContainer: var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", UI.box(Color(0.075, 0.050, 0.070, 0.95), 18, 3, c, 18)); p.custom_minimum_size.x = w; UI.pin(p, "c"); _big.add_child(p); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 8); p.add_child(v); return v
func _line(v: Node, t: String, z := 17, c := Color.WHITE, w := 600) -> Label: var l := UI.label(t, z, c, w); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(l); return l
func _row(v: Node, sep := 8) -> HBoxContainer: var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation", sep); v.add_child(h); return h
func _tile(v: Node, t: String, w: float, h: float, on: bool, f: Callable, tex: Texture2D = null, z := 15) -> void:
	var b := Button.new(); b.custom_minimum_size = Vector2(w, h); b.focus_mode = Control.FOCUS_NONE; b.disabled = not Net.is_host(); b.clip_contents = true
	for s: String in ["normal", "hover", "pressed", "disabled"]: b.add_theme_stylebox_override(s, UI.box(Color("6a3a2a") if on else Color(0.17, 0.11, 0.15) if s != "hover" else Color(0.30, 0.18, 0.22), 10, 2 if on else 0, UI.GOLD, 4))
	if tex: var p := TextureRect.new(); p.texture = tex; p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4); p.offset_bottom = -22; p.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(p); p.modulate = Color.WHITE if on else Color(0.72, 0.68, 0.72)
	var l := UI.label(t, z, UI.GOLD if on else Color("e8d8c0"), 750); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM if tex else VERTICAL_ALIGNMENT_CENTER; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 3); l.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(l); b.pressed.connect(func() -> void: Snd.play("click", -10.0); f.call()); v.add_child(b)
func _wait() -> void:
	var o: Dictionary = g.pub.get("opt", g.opt); var v := _card(900, Color("d8622a")); _line(v, "ДИКАЯ ПОТАСОВКА", 32, UI.GOLD, 900); var a := _row(v)
	for i in Wild.MODES.size(): _tile(a, Wild.MODE[Wild.MODES[i]][0], 136, 50, int(o.mode) == i, func() -> void: g.set_opt("mode", i))
	_line(v, Wild.MODE[Wild.MODES[int(o.mode)]][1], 16, BONE); var m := _row(v)
	for i in WildPlace.MAPS.size(): _tile(m, WildPlace.NAMES[WildPlace.MAPS[i]].capitalize(), 164, 112, int(o.map) == i, func() -> void: g.set_opt("map", i), pic(WildPlace.MAPS[i]), 13)
	var h := _row(v, 18)
	for q: Array in [["mod", "Причуда", Wild.MODS.size(), Wild.MODS[int(o.mod)][1]], ["bots", "Куклы", 12, "без кукол" if int(o.bots) == 0 else str(int(o.bots))]]:
		h.add_child(UI.label(q[1], 16, Color("e8d8c0"), 650)); var i: int = o[q[0]]; if Net.is_host(): var b := UI.button("<", func() -> void: g.set_opt(q[0], posmod(i - 1, q[2])), Color("6a4060"), 16); b.custom_minimum_size.x = 36; h.add_child(b)
		var n := UI.label(q[3], 16, UI.GOLD, 700); n.custom_minimum_size.x = 170 if q[0] == "mod" else 80; n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; h.add_child(n); if Net.is_host(): var b := UI.button(">", func() -> void: g.set_opt(q[0], posmod(i + 1, q[2])), Color("6a4060"), 16); b.custom_minimum_size.x = 36; h.add_child(b)
	var K := func(k: String) -> String: return Settings.key(k)
	var keys := [[K.call("hit"), "удар, с разбега обеими ногами"], [K.call("block"), "держать: захват зверя или предмета"], [K.call("use"), "поднять схваченного, взять предмет"], [K.call("drop"), "бросить"], [K.call("sab"), "толкнуть"], [K.call("duck"), "пригнуться, на бегу подкат"], [K.call("jump"), "прыжок, вырваться из захвата"], ["у края", "зацепиться и влезть"]]
	var gr := GridContainer.new(); gr.columns = 4; gr.add_theme_constant_override("h_separation", 12); gr.add_theme_constant_override("v_separation", 4); gr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; v.add_child(gr)
	for q: Array in keys: var x := UI.label(q[0], 15, UI.GOLD, 800); x.custom_minimum_size.x = 88; x.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; gr.add_child(x); var y := UI.label(q[1], 14, Color("d8c8b0"), 550); y.custom_minimum_size.x = 292; gr.add_child(y)
	var c := _row(v, 14); if Net.is_host(): var b := UI.button("Начать драку" if g.ready_all() else "Ждём остальных", func() -> void: g.start(), Color("3a8a5a")); b.disabled = not g.ready_all(); c.add_child(b); c.add_child(UI.button("В особняк", func() -> void: g.play.move_all("hall"), Color("5a4058"), 17))
	else: _line(v, "Драку начнёт хозяин комнаты", 16, Color("c8b8a0"))
	_line(v, "%s: спрятать окно и размяться на арене%s" % [Settings.key("map"), "    Одному соперниками будут куклы" if Net.players.size() == 1 else ""], 14, Color("a89888"))
static func clock_(t: float) -> String: return "%d:%02d" % [int(t) / 60, int(t) % 60]
func _over() -> void:
	var r: Dictionary = g.pub.get("res", {}); if r.is_empty(): return
	var v := _card(860, UI.GOLD); var win: Array = r.get("win", []); var tm: bool = r.has("side"); var solo: bool = r.f.size() == 1
	var t := "НИЧЬЯ" if win.is_empty() else "ПОБЕДИЛИ %s" % TNAME[r.side] if tm else "ВЫ ПРОДЕРЖАЛИСЬ %s" % clock_(r.t) if solo and g.mode() == "storm" else "ПОБЕДА: %s" % g.who(win[0]).to_upper() if win.size() == 1 else "ПОБЕДИЛИ СРАЗУ НЕСКОЛЬКО"
	_line(v, t, 34, TEAM[r.side] if tm and r.side >= 0 else UI.GOLD, 900); _line(v, "%s, %s%s" % [Wild.MODE[g.mode()][0].capitalize(), WildPlace.NAMES[g.pub.map].capitalize(), "    %d : %d" % [r.ts[0], r.ts[1]] if tm else ""], 17, BONE)
	if solo and g.mode() == "storm": _line(v, "Золотой результат: две минуты" if r.t < 60.0 else "Серебро! Золото за две минуты" if r.t < 120.0 else "ЗОЛОТО!", 18, UI.GOLD)
	var ids: Array = r.f.keys(); ids.sort_custom(func(a: int, b: int) -> bool: return r.score.get(a, 0) > r.score.get(b, 0) if r.score.get(a, 0) != r.score.get(b, 0) else r.f[a].ko > r.f[b].ko)
	var gr := GridContainer.new(); gr.columns = 7; gr.add_theme_constant_override("h_separation", 20); gr.add_theme_constant_override("v_separation", 3); gr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; v.add_child(gr); for q: String in ["", "", "очки", "выкинул", "улетел", "попал", "бросил"]: gr.add_child(UI.label(q, 14, Color("a89888"), 600))
	for id: int in ids:
		var f: Dictionary = r.f[id]; var s := g.side(id); gr.add_child(DecoyUI.Face.make(g.kind(id), 34 if ids.size() < 9 else 26)); gr.add_child(UI.label(g.who(id) + ("  ★" if f.star else ""), 17, UI.GOLD if id in win else TEAM[s] if s >= 0 else Color("f0e4d0"), 750 if id == Net.me() else 600)); for q: Variant in [r.score.get(id, 0), f.ko, f.fall, f.hit, f.throw]: gr.add_child(UI.label(str(q), 17, BONE, 650))
	var tl := []
	for q: Array in [["hit", "самые тяжёлые лапы"], ["throw", "грузчик вечера"], ["fall", "лучший летун"], ["coin", "казначей"]]:
		var b := 0
		for id: int in r.f: if int(r.f[id][q[0]]) > (int(r.f[b][q[0]]) if b else 0): b = id
		if b: tl.append("%s: %s" % [q[1], g.who(b)])
	_line(v, "    ".join(tl), 15, Color("d8c0a0")); if r.f.values().any(func(f: Dictionary) -> bool: return f.star): _line(v, "★ личное задание выполнено", 13, Color("a89888"))
	var c := _row(v, 14); if Net.is_host(): c.add_child(UI.button("Ещё раз", func() -> void: g.again(), Color("3a8a5a"))); c.add_child(UI.button("В особняк", func() -> void: g.play.move_all("hall"), Color("5a4058")))
	else: _line(v, "Скоро следующая драка", 15, Color("a89888"))
func _process(d: float) -> void:
	if not visible: return
	_word[1] = maxf(0.0, _word[1] - d); _head[2] = maxf(0.0, _head[2] - d); _mark = maxf(0.0, _mark - d); _hurt = maxf(0.0, _hurt - d * 1.8); _tired = maxf(0.0, _tired - d); count = maxf(0.0, count - d); for f: Array in _feed.duplicate(): f[2] -= d; if f[2] <= 0.0: _feed.erase(f)
	if g.here() and not g.play.stopped() and g.play.me() and not g.play.me().bot: var want := Input.MOUSE_MODE_VISIBLE if busy() else Input.MOUSE_MODE_CAPTURED; if Input.mouse_mode != want and DisplayServer.window_is_focused(): Input.mouse_mode = want
	_hud.queue_redraw()
func _txt(p: Vector2, t: String, z: int, c: Color, al := 0, w := 750) -> void: var f := UI.bold(w); var s := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x; p.x -= s / 2 if al == 1 else s if al == 2 else 0.0; _hud.draw_string_outline(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, z, 6, Color(0.05, 0.03, 0.05, 0.85 * c.a)); _hud.draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, z, c)
func _bar(r: Rect2, k: float, c: Color) -> void:
	_hud.draw_style_box(UI.box(Color(0.06, 0.04, 0.06, 0.8), 7, 0, Color.WHITE, 0), r.grow(3.0)); if k > 0.02: _hud.draw_style_box(UI.box(c, 5, 0, Color.WHITE, 0), Rect2(r.position, Vector2(r.size.x * k, r.size.y)))
func _point(o: Vector3, t: String, c: Color, Z: Vector2) -> void:   # метка в мире, за краем экрана прижимается к краю
	var cam := get_viewport().get_camera_3d(); if cam == null: return
	var back := cam.is_position_behind(o); var p := cam.unproject_position(o) * Z / get_viewport_rect().size; if back: p = Vector2(Z.x - p.x, Z.y)
	p = p.clamp(Vector2(60, 110), Z - Vector2(60, 130)); _hud.draw_circle(p, 9.0, Color(0, 0, 0, 0.5)); _hud.draw_circle(p, 6.5, c); var l := cam.global_position.distance_to(o); _txt(p + Vector2(0, -14), "%s %d м" % [t, int(l)], 15, c, 1)
func _paint() -> void:
	if not g.here() or g.phase == "over": return
	var Z := _hud.size; var c := Z / 2; var b := g.me_.b(); var q := g.play.me(); if q == null or b == null: return
	if _hurt > 0.0: for i in 5: _hud.draw_rect(Rect2(Vector2.ONE * i * 7, Z - Vector2.ONE * i * 14), Color(1.0, 0.25, 0.15, 0.16 * _hurt * (5 - i) / 5.0), false, 14.0)
	if not busy() and b.gone <= 0.0:
		_hud.draw_circle(c, 3.6, Color(0, 0, 0, 0.45)); _hud.draw_circle(c, 2.2, Color(1, 1, 1, 0.75))
		if _mark > 0.0: var k := 8.0 + (0.22 - _mark) * 60.0; for v: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]: _hud.draw_line(c + v * k * 0.6, c + v * k * 1.2, Color("ff7a5a") if _mbig else Color.WHITE, 3.0 if _mbig else 2.0, true)
		_bal = lerpf(_bal, clampf(b.bal / 100.0, 0, 1), 0.25); var x := c.x - 130; var col := Color("ff5a4a").lerp(Color("8de87a"), _bal); _bar(Rect2(x, Z.y - 46, 260, 11), _bal, col); _bar(Rect2(x, Z.y - 28, 260, 7), b.sta / 100.0, Color("ffd24a") if _tired <= 0.0 or fmod(_tired, 0.2) > 0.1 else Color("ff5a4a")); _txt(Vector2(x - 10, Z.y - 35), "равновесие", 13, BONE, 2, 600); _txt(Vector2(x - 10, Z.y - 20), "силы", 13, BONE, 2, 600)
		_help(Z, c, b)
	_score(Z, c)
	if g.phase == "wait" and not panel: _txt(Vector2(c.x, 40), "Разминка. %s: выбрать игру и арену" % Settings.key("map"), 19, UI.GOLD, 1)
	for i in _feed.size(): _txt(Vector2(Z.x - 24, 110 + i * 24), _feed[i][0], 16, Color(_feed[i][1], minf(1.0, _feed[i][2])), 2, 650)
	if task and g.phase == "go": _txt(Vector2(24, Z.y - 28), ("★ " if task[2] else "") + "Задание: %s  %d/%d" % [WildRules.TASKS[task[0]][0].to_lower(), mini(task[1], WildRules.TASKS[task[0]][1]), WildRules.TASKS[task[0]][1]], 15, UI.GOLD if task[2] else Color("d8c8b0"), 0, 600)
	if count > 0.6 and g.phase == "count": var n := ceili(count - 0.6); var u := fposmod(count - 0.6, 1.0); _txt(Vector2(c.x, c.y + 60), str(n), int(90 + 50 * u), Color(UI.GOLD, minf(1.0, u * 3.0)), 1, 900); _txt(Vector2(c.x, 150), Wild.MODE[g.mode()][0], 40, UI.GOLD, 1, 900); _txt(Vector2(c.x, 186), Wild.MODE[g.mode()][1], 18, BONE, 1, 600); if g.side(Net.me()) >= 0: _txt(Vector2(c.x, 224), "Вы за команду: %s" % TNAME[g.side(Net.me())], 24, TEAM[g.side(Net.me())], 1, 850)
	if b.gone > 0.0 and g.phase == "go": _txt(Vector2(c.x, Z.y - 60), "Сейчас вернётесь" if not g.mode() in ["last", "storm"] else "Вы вылетели. Смотрим, кто останется", 20, BONE, 1)
	if _word[1] > 0.0: _txt(Vector2(c.x, Z.y * 0.70), _word[0], 21, Color(_word[2], minf(1.0, _word[1] * 3.0)), 1)
	if _head[2] > 0.0 and count <= 0.0: var al := minf(1.0, minf(_head[2] * 2.0, (_head[4] - _head[2]) * 5.0 + 0.2)); _txt(Vector2(c.x, Z.y * 0.24), _head[0], 46, Color(_head[3], al), 1, 900); _txt(Vector2(c.x, Z.y * 0.24 + 34), _head[1], 19, Color(1, 1, 1, al), 1)
func _help(Z: Vector2, c: Vector2, b: WildBody) -> void:   # подсказка по делу
	var l: Array = []; var h := b.holds(); var it := b.item(); var K := func(k: String) -> String: return Settings.key(k)
	if b.by: l = ["%s: вырывайтесь!" % K.call("jump")]
	elif b.hang: l = ["вперёд: влезть", "%s: отпустить" % K.call("duck")]
	elif it:
		l = ["%s %s" % [K.call("hit"), "ударить" if it.a().get("w", false) else "бросить"], "%s бросить" % K.call("drop"), "%s положить" % K.call("block")]; if it.a().has("v"): l[0] = "несите в свою тележку: %d" % int(it.a().v)
	elif h.get("t", "") == "p":
		l = ["%s поднять" % K.call("use") if h.mode == "hold" else "%s швырнуть" % K.call("hit"), "%s бросить" % K.call("drop")]; if h.mode == "hold": l.append("%s бить" % K.call("hit"))
	else:
		var o := b.p.position; for q: Array in g.map().info.gun: if WildPlace.v(q).distance_to(o) < 1.5: l = ["%s пальнуть из пушки" % K.call("use")]
		if g.mode() == "loot" and g.phase == "go" and g.side(Net.me()) >= 0 and WildPlace.v(g.map().info.bank[1 - g.side(Net.me())]).distance_to(o) < 1.9: l = ["%s украсть мешок" % K.call("use")]
		if l.is_empty(): for i: int in g.items: var x: WildItem = g.items[i]; if is_instance_valid(x) and not g.item_holder(i) and not x.a().has("no") and x.global_position.distance_to(o + Vector3(0, 0.4, 0)) < 1.3 + x.radius(): l = ["%s взять: %s" % [K.call("block"), x.a().n]]; break
	if it: _txt(Vector2(c.x, Z.y - 92), it.a().n + (", %d кг" % int(it.mass) if it.mass > 12.0 else "") + ("   ГОРИТ!" if it.k == "bomb" else ""), 17, UI.GOLD, 1)
	if l: _txt(Vector2(c.x, Z.y - 66), "     ".join(l), 17, Color(1, 1, 1, 0.92), 1, 650)
func _score(Z: Vector2, c: Vector2) -> void:
	if not g.phase in ["go", "count", "round"]: return
	var m := g.mode(); var left := maxf(0.0, float(g.pub.get("end", 0.0)) - g.clock)
	if g.teams():
		for i in 2: var x := c.x + (-118 if i == 0 else 118); _hud.draw_style_box(UI.box(Color(TEAM[i].darkened(0.45), 0.88), 10, 2, TEAM[i], 0), Rect2(x - 48, 14, 96, 46)); _txt(Vector2(x, 48), str(g.pub.ts[i]), 30, Color.WHITE, 1, 900)
	else:
		var ids: Array = g.pub.score.keys(); ids.sort_custom(func(a: int, b: int) -> bool: return g.pub.score[a] > g.pub.score[b]); var y := 78.0
		for id: int in ids.slice(0, 12): var dead: bool = m in ["last", "storm"] and not id in g.pub.alive; _hud.draw_circle(Vector2(32, y - 6), 8.0, Color(Animal.TINT[g.kind(id)], 0.35 if dead else 1.0)); _txt(Vector2(48, y), "%s%s" % [g.who(id), "" if m == "storm" else "   %d" % g.pub.score[id]], 16, Color(UI.GOLD if id == Net.me() else BONE, 0.4 if dead else 1.0), 0, 650); y += 22.0
	if m in WildRules.TIME:
		_txt(Vector2(c.x, 46), clock_(left if g.phase == "go" else float(WildRules.TIME[m])), 28, UI.GOLD if left > 30.0 or g.phase != "go" else Color("ff7a5a"), 1, 850); if m in WildRules.GOAL: _txt(Vector2(c.x, 68), "до %d" % WildRules.GOAL[m], 14, BONE, 1, 600)
	elif m == "last": _txt(Vector2(c.x, 42), "Раунд %d из %d" % [g.pub.get("round", 1), WildRules.ROUNDS], 22, UI.GOLD, 1); _txt(Vector2(c.x, 66), "на арене: %d" % g.pub.alive.size(), 16, BONE, 1)
	else: _txt(Vector2(c.x, 42), "на ногах: %d" % g.pub.alive.size(), 22, UI.GOLD, 1)
	if g.phase != "go": return
	match m:
		"king": _point(g.map().hills[int(g.pub.get("hill", 0))] + Vector3(0, 1.6, 0), "круг", UI.GOLD, Z)
		"team": for i in 2: var o: int = g.pub.own[i]; _point(g.map().hills[g.pub.zones[i]] + Vector3(0, 1.6, 0), "круг", TEAM[o] if o >= 0 else BONE, Z)
		"ball": var o: Variant = g.items.get(g.pub.get("ball", 0)); if is_instance_valid(o): _point(o.global_position + Vector3(0, 1.2, 0), "мяч", UI.GOLD, Z)
		"loot": if g.side(Net.me()) >= 0 and g.me_.b().item(): _point(WildPlace.v(g.map().info.bank[g.side(Net.me())]) + Vector3(0, 1.4, 0), "тележка", TEAM[g.side(Net.me())], Z)
