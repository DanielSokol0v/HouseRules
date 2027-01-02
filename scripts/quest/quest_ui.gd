class_name QuestUI extends Control
# экран «Приключения»: герои, компас, разговоры, кубик, бой, книга, лавка, карты, итоги
const INK := Color("3a2212")
const RED := Color("8a2416")
const GRADE := {"crit": ["Критический успех!", "c07a00"], "ok": ["Успех", "2f7a34"], "part": ["Почти: успех с ценой", "a06a10"], "no": ["Провал", "a03020"], "fumble": ["Критический провал!", "b01010"]}
static var serif: Font
var d: Quest
var shop := false
var panel := true            # выбор героя
var book := ""               # hero bag quest map log
var _hud: Control
var _big: Control
var _bar: Control
var _team: Control
var _red: ColorRect
var _sig := ""
var _bsig := ""
var _tsig := ""
var _pops: Array = []
var _logs: Array = []        # [текст, цвет, сколько видно]
var _notes: Array = []
var _hp := {}
var _die: DieBox               # мой кубик у полосы приёмов
var _mine := []              # что на нём выпало
var _slots: Array[Slot] = []
var _type: Label
var _card_t := 0.0
var _cards: Control
var _items: VBoxContainer
var _rolled := false
var _seen := ""
var _look := ""              # кого смотрю в списке классов
var _t := 0.0
var _hail := ""
static func face(w := 500) -> Font:
	if serif == null: var s := SystemFont.new(); s.font_names = PackedStringArray(["Cambria", "Palatino Linotype", "Georgia", "Times New Roman", "serif"]); s.fallbacks = [UI.font]; serif = s
	if w < 700: return serif
	if _bold == null: var s := SystemFont.new(); s.font_names = PackedStringArray(["Cambria", "Palatino Linotype", "Georgia", "Times New Roman", "serif"]); s.font_weight = 700; s.fallbacks = [UI.font]; _bold = s
	return _bold
static var _bold: Font
# ---------- картинка модели: рисуется один раз и дальше просто картинка ----------
class Pict extends TextureRect:
	static var _c := {}
	var _v: SubViewport
	var _key := ""
	var _n := 0
	static func mesh_name(m: String) -> String: return m if m.begins_with("i_") or m.begins_with("it_") or m.begins_with("p_") else "c_" + m
	static func item(m: String, z: float) -> Pict:
		var f := _new("m_" + m, z); if f._key == "": return f
		var o := Kit.kart(mesh_name(m)); var b := o.get_aabb(); var k := 1.0 / maxf(0.01, maxf(b.size.x, maxf(b.size.y, b.size.z))); o.scale = Vector3.ONE * k; o.position = -b.get_center() * k; var h := Node3D.new(); h.add_child(o); h.rotation = Vector3(0.28, PI - 0.55, 0); f._v.add_child(h); f._cam(1.22, 0.0); return f
	static func hero(st: Stage, k: String, c: String, z: float) -> Pict:
		var f := _new("h_%s_%s" % [k, c], z); if f._key == "": return f
		var a := Animal.make(k); a.solo = true; a.rotation.y = PI - 0.35; a.ready.connect(func() -> void: Stage.outfit(st, a, c)); f._v.add_child(a); a.extra = func(p: Array[Vector3]) -> Vector3: p[Animal.ARMR] = Vector3(0.9, -0.35, 0.18); p[Animal.FORER].x += 0.4; p[Animal.ARML] = Vector3(0.5, 0.3, -0.15); return Vector3.ZERO
		f._cam(1.72, 0.76); return f
	static func _new(k: String, z: float) -> Pict:
		var f := Pict.new(); f.custom_minimum_size = Vector2(z, z); f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; f.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; f.mouse_filter = Control.MOUSE_FILTER_IGNORE; if k in _c: f.texture = _c[k]; return f
		f._key = k; f._v = SubViewport.new(); f._v.own_world_3d = true; f._v.transparent_bg = true; f._v.msaa_3d = Viewport.MSAA_4X; f._v.size = Vector2i(256, 256); f._v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; f.add_child(f._v); f.texture = f._v.get_texture()
		for q: Array in [[Vector3(-0.7, 0.6, 0), Color("ffe8c8"), 2.6], [Vector3(-0.2, -2.4, 0), Color("a0a8ff"), 1.6]]: var l := DirectionalLight3D.new(); l.rotation = q[0]; l.light_color = q[1]; l.light_energy = q[2]; f._v.add_child(l)
		var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(0, 0, 0, 0); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color("a098b0"); e.environment.ambient_light_energy = 0.9; f._v.add_child(e); return f
	func _cam(z: float, y: float) -> void: var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = z; c.position = Vector3(0, y, 4); _v.add_child(c)
	func _process(_d: float) -> void:
		if _key == "": set_process(false); return
		if not is_visible_in_tree(): return
		_n += 1; if _n == 14: var im := _v.get_texture().get_image(); if im and not im.is_empty(): im.generate_mipmaps(); _c[_key] = ImageTexture.create_from_image(im); texture = _c[_key]; _v.queue_free(); _key = ""
class Sheet extends PanelContainer:   # лист пергамента
	var bg := ColorRect.new()
	static func make(w: float, pad := 30, night := 0.0) -> Sheet:
		var s := Sheet.new(); s.add_theme_stylebox_override("panel", StyleBoxEmpty.new()); s.custom_minimum_size.x = w; var m := ShaderMaterial.new(); m.shader = load("res://shaders/parch.gdshader"); m.set_shader_parameter("dark", night); s.bg.material = m; s.bg.mouse_filter = Control.MOUSE_FILTER_IGNORE; s.add_child(s.bg); var g := MarginContainer.new(); for k: String in ["left", "right", "top", "bottom"]: g.add_theme_constant_override("margin_" + k, pad)
		s.add_child(g); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 8); g.add_child(v); s.set_meta("v", v); s.resized.connect(func() -> void: m.set_shader_parameter("size", s.size)); return s
	func v() -> VBoxContainer: return get_meta("v")
class DieBox extends SubViewportContainer:
	var die: Die
	static func make(z: float) -> DieBox:
		var f := DieBox.new(); f.custom_minimum_size = Vector2(z, z); f.stretch = true; f.mouse_filter = Control.MOUSE_FILTER_IGNORE; var v := SubViewport.new(); v.own_world_3d = true; v.transparent_bg = true; v.msaa_3d = Viewport.MSAA_4X; v.size = Vector2i(int(z), int(z)); f.add_child(v); f.die = Die.make(1.0); f.die.up = Vector3(0, 0.0, 1).normalized(); f.die.top = Vector3.UP; v.add_child(f.die)
		var c := Camera3D.new(); c.fov = 32; c.position = Vector3(0, 0.28, 4.9); v.add_child(c); for q: Array in [[Vector3(-0.7, 0.5, 0), Color("ffe8c8"), 1.6], [Vector3(-0.1, -2.2, 0), Color("ff9a60"), 1.2]]: var l := DirectionalLight3D.new(); l.rotation = q[0]; l.light_color = q[1]; l.light_energy = q[2]; v.add_child(l)
		var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(0, 0, 0, 0); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color("a090a8"); v.add_child(e); return f
class Slot extends Control:   # гнездо приёма: картинка, клавиша, перерыв
	var ui: QuestUI
	var what := ""
	var arg := ""
	var key := ""
	var cap := ""
	var col := Color.WHITE
	var n := -1              # сколько осталось
	var _o := Control.new()
	var _was := 0.0
	var _pop := 0.0
	static func make(u: QuestUI, w: String, a: String, k: String, c: String, pic: String, co: Color, z := 62.0) -> Slot:
		var s := Slot.new(); s.ui = u; s.what = w; s.arg = a; s.key = k; s.cap = c; s.col = co; s.custom_minimum_size = Vector2(z, z + 18); s.mouse_filter = Control.MOUSE_FILTER_IGNORE; var p := Pict.item(pic, z - 12); p.position = Vector2(6, 6); p.size = Vector2(z - 12, z - 12); s.add_child(p); s._o.mouse_filter = Control.MOUSE_FILTER_IGNORE; s._o.set_anchors_preset(Control.PRESET_FULL_RECT); s._o.draw.connect(s._over); s.add_child(s._o); return s
	func left() -> float: var f := ui.d.fray; var me := ui.d.me(); var k := arg if what == "sk" else "_" if what == "hit" else what; return f.cool(me, k) if what == "sk" else 0.0
	func off() -> bool: return n == 0 or (not ui.d.fray.can(ui.d.me()) if what == "end" else not ui.d.fray.pay(ui.d.me(), what, arg)) or (what == "sk" and arg == "")
	func _process(dt: float) -> void: var l := left(); if _was > 0.02 and l <= 0.02 and what != "hit": _pop = 1.0
	func _draw() -> void:
		var z := size.x; draw_style_box(UI.box(Color(0.08, 0.05, 0.06, 0.88), 13, 0, Color.WHITE, 0), Rect2(-3, -3, z + 6, z + 6)); draw_style_box(UI.box(col.darkened(0.62), 11, 2, col.lerp(Color.WHITE, 0.15) if not off() else Color(0.35, 0.32, 0.3), 0), Rect2(0, 0, z, z))
	func _over() -> void:
		var z := size.x; var l := left(); _was = l; _pop = maxf(0.0, _pop - 0.05); var full := l
		if off() and l < 0.9: _o.draw_style_box(UI.box(Color(0.05, 0.03, 0.05, 0.62), 11, 0, Color.WHITE, 0), Rect2(0, 0, z, z))
		elif l > 0.02:
			var u := clampf(l / full, 0.0, 1.0); var P := PackedVector2Array([Vector2(z, z) / 2]); for i in 33: var a := -PI / 2 + TAU * (1.0 - u) + TAU * u * i / 32.0; var v := Vector2(cos(a), sin(a)); P.append(Vector2(z, z) / 2 + v / maxf(absf(v.x), absf(v.y)) * (z / 2 - 2))
			if u > 0.01: _o.draw_colored_polygon(P, Color(0.04, 0.02, 0.05, 0.72))
			if l > 0.9: ui._txt(Vector2(z / 2, z / 2 + 9), "%d" % ceili(l), 26, Color.WHITE, 1, 700, _o)
		if _pop > 0.0: _o.draw_style_box(UI.box(Color(1, 0.95, 0.7, 0.45 * _pop), 11, 3, Color(1, 0.9, 0.5, _pop), 0), Rect2(0, 0, z, z))
		var w := maxf(20.0, QuestUI.face(700).get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 10); _o.draw_style_box(UI.box(Color("f0dcb0"), 6, 0, Color.WHITE, 0), Rect2(-5, -7, w, 18)); _o.draw_string(QuestUI.face(700), Vector2(-5 + w / 2 - (w - 10) / 2.0 if w > 20.0 else 1.5, 6), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, INK)
		if n > 0: ui._txt(Vector2(z - 4, z - 5), str(n), 17, Color("ffe07a"), 2, 700, _o)
		ui._txt(Vector2(z / 2, z + 15), cap, 11, Color(1, 0.95, 0.85, 0.5 if off() else 0.95), 1, 500, _o)
# ---------- основа ----------
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE; _hud = _layer(); _hud.draw.connect(_paint); _team = _layer(); _bar = _layer(); _red = ColorRect.new(); _red.color = Color(0.7, 0.02, 0, 0); _red.set_anchors_preset(Control.PRESET_FULL_RECT); _red.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_red); _big = _layer(); _cards = _layer(); _items = VBoxContainer.new(); _items.mouse_filter = Control.MOUSE_FILTER_IGNORE; UI.pin(_items, "tr", Vector2(20, 120)); add_child(_items); move_child(_items, _big.get_index()); visible = false
func _layer() -> Control: var c := Control.new(); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(c); return c
func _clean(c: Node) -> void: for q in c.get_children(): c.remove_child(q); q.queue_free()
func busy() -> bool: return d.here() and (d.phase == "over" or (d.phase == "wait" and panel) or (d.phase == "play" and (book != "" or shop or d.talk.size() > 0 or (d.roll.size() > 0 and d.roll.by == d.me()))))
func toggle() -> void:
	if d.phase == "wait": panel = not panel
	elif d.phase == "play" and not d.in_fray(d.me()) and d.talk.is_empty() and d.roll.get("by", 0) != d.me():
		if shop: shop = false
		else: book = "" if book != "" else "hero"; Snd.play("q_page", -6.0)
	refresh(true)
func sting() -> void: _red.color.a = 0.16; create_tween().tween_property(_red, "color:a", 0.0, 0.5)
func note(t: String) -> void: _notes.append([t, 5.0]); log_(t, Color("ffe9b0")); if _notes.size() > 4: _notes.pop_front()
func log_(t: String, c := Color.WHITE, delay := 0.0) -> void:
	if delay > 0.0: await get_tree().create_timer(delay).timeout
	_logs.append([t, c, 9.0]); if _logs.size() > 80: _logs.pop_front()
func pop(p: Vector3, t: String, c: Color, k := 1.0, dice := []) -> void: 
	if t == "": return
	var near := 0; for q: Dictionary in _pops: if not q.has("n") and q.u < 0.75 and (q.p as Vector3).distance_to(p) < 1.6: near += 1
	_pops.append({"p": p, "t": t, "u": 0.0, "c": c, "k": k, "dice": dice, "x": [0.0, 62.0, -62.0, 124.0, -124.0][near % 5]})   # соседние числа расходятся в стороны
func toss(who: Node3D, n: int, b: int, ac: int, foe: bool) -> void:   # d20 катится над тем, кто действует
	_pops = _pops.filter(func(q: Dictionary) -> bool: return q.get("who") != who); _pops.append({"who": who, "h": (who as Puppet).tall() + 0.55 if who is Puppet else 3.0 if foe else 1.85, "p": who.global_position, "n": n, "b": b, "ac": ac, "u": 0.0, "foe": foe, "spin": randf() * 6.0})
	if who == d.play.me() and is_instance_valid(_die): _die.die.roll(n, 0.5); _mine = [n, b, ac, 0.0]
var _cast := {}              # мой бросок: кубик летит, потом ждёт, не перебросят ли
func cast(e: Dictionary, who: Node3D) -> void:
	toss(who, e.n, e.b, e.ac, e.by < 0); if e.by == d.me(): _cast = e.duplicate(); _cast.u = 0.0
func _turns(Z: Vector2) -> void:   # чей ход, что осталось, шанс попасть, мой бросок
	var F: Dictionary = d.pub.fray; var me := d.me(); var f := d.fray; if F.turn != "live": return
	var mine: bool = f.side() > 0; var t: String = "Раунд %d.  %s" % [int(F.rd), "ХОД ГЕРОЕВ" if mine else "ХОД ВРАГОВ"]; _txt(Vector2(Z.x / 2, 92), t, 22, Color("ffe07a") if mine else Color("ff9a7a"), 1)
	if mine and F.who.size() > 1: _txt(Vector2(Z.x / 2 + 190, 92), "%d" % maxi(0, ceili(F.tl)), 20, Color("ff8a6a") if F.tl < 10.0 else Color("f0e4d0"), 1)
	var p := f.ap(me); var y := Z.y - 128; if not d.hero(me).down:
		if mine: _txt(Vector2(Z.x / 2, y), "Ход закончен, ждём остальных" if p[3] else "Действие: %s     Бонусное: %s     Шагов: %.0f м     %s  конец хода" % [int(p[0]) if p[0] > 0 else "нет", "есть" if p[1] > 0 else "нет", maxf(0.0, d.hand.far_() - Vector2(d.pos(me).x - d.hand.from.x, d.pos(me).z - d.hand.from.z).length()), Settings.key("drop")], 16, Color("f0e4d0"), 1, 600)
		else: _txt(Vector2(Z.x / 2, y), "%s  увернуться: враг бросает дважды и берёт худшее" % Settings.key("duck") if p[2] > 0 else "Ответ уже потрачен", 16, Color("a8f0ff"), 1, 600)
	if mine and p[0] > 0 and not p[3] and d.hand.foe < 0 and _cast.is_empty() and -1 - d.hand.foe < F.foes.size():
		var e := f.edge_(me, d.hand.foe); var need := clampi(f.ac_of(d.hand.foe) - f.bonus(me), 2, 20); _txt(Vector2(Z.x / 2, Z.y / 2 + 74), "Далеко для удара" if d.hand.far() else "Попасть: %d%%, нужно %d и больше%s" % [f.chance(me, d.hand.foe), need, ("  (два кубика, %s: %s)" % ["лучший" if e[0] > 0 else "худший", e[1]]) if e[0] != 0 else ""], 17, Color("ffe9b0"), 1, 600)
	if not _cast.is_empty():
		_cast.u += get_process_delta_time(); if _cast.u > float(_cast.sec): _cast = {}; return
		if _cast.u < 0.5: _txt(Z / 2 + Vector2(0, 110), "Бросок...", 24, Color("ffe9b0"), 1); return
		var s: int = _cast.n + _cast.b; var good: bool = _cast.n == 20 or (_cast.n > 1 and (_cast.ac == 0 or s >= _cast.ac)); _txt(Z / 2 + Vector2(0, 112), "%d %+d = %d" % [_cast.n, _cast.b, s] + ("  против %d" % _cast.ac if _cast.ac > 0 else ""), 34, Color("ffe07a") if _cast.n == 20 else Color("a8ffb0") if good else Color("ff9a88"), 1)
		if _cast.two: _txt(Z / 2 + Vector2(0, 136), "выпало %d и %d, %s" % [_cast.two[0], _cast.two[1], _cast.why], 15, Color("d8d0c0"), 1, 500)
		if not good and d.hero(me).luck > 0: _txt(Z / 2 + Vector2(0, 162), "%s  перебросить за удачу (%d)" % [Settings.key("sab"), d.hero(me).luck], 19, Color("a8ffc4"), 1)
func line(v: Node, t: String, z := 18, c := INK, w := 500, mid := false) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_override("font", face(w)); l.add_theme_font_size_override("font_size", z); l.add_theme_color_override("font_color", c); UI.wrap(l); l.mouse_filter = Control.MOUSE_FILTER_IGNORE; if mid: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l); return l
func _ruler(v: Node) -> void: var r := ColorRect.new(); r.color = Color(RED, 0.45); r.custom_minimum_size.y = 2; v.add_child(r)
func _sheet(w: float, side := "c", m := Vector2.ZERO, pad := 30) -> VBoxContainer: var s := Sheet.make(w, pad); UI.pin(s, side, m); _big.add_child(s); return s.v()
func choice(t: String, f: Callable, on := true, z := 18) -> Button:   # строка выбора на пергаменте
	var b := Button.new(); b.text = t; b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.add_theme_font_override("font", face(500)); b.add_theme_font_size_override("font_size", z); b.focus_mode = Control.FOCUS_NONE; b.disabled = not on; b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for s: Array in [["normal", Color(0.45, 0.26, 0.12, 0.10)], ["hover", Color(0.60, 0.20, 0.10, 0.26)], ["pressed", Color(0.60, 0.20, 0.10, 0.40)], ["disabled", Color(0.3, 0.25, 0.2, 0.06)]]: var q := UI.box(s[1], 8, 0, Color.WHITE, 9); q.border_width_left = 4; q.border_color = Color(RED, 0.8 if s[0] != "disabled" else 0.2); b.add_theme_stylebox_override(s[0], q)
	for s: String in ["font_color", "font_hover_color", "font_pressed_color"]: b.add_theme_color_override(s, INK)
	b.add_theme_color_override("font_disabled_color", Color(INK, 0.45)); b.pressed.connect(func() -> void: Snd.play("click", -8.0); f.call()); b.mouse_entered.connect(func() -> void: if not b.disabled: Snd.play("hover", -14.0)); return b
func seal(t: String, f: Callable, c := Color("8a2c1a"), z := 19) -> Button: return UI.button(t, f, c, z)
func refresh(force := false) -> void:
	visible = d.here(); if not visible: panel = true; book = ""; shop = false; _clean(_big); _clean(_bar); _clean(_team); _sig = ""; _bsig = ""; _tsig = ""; _pops.clear(); _logs.clear(); _notes.clear(); _hp.clear(); _die = null; _slots = []; _mine = []; return
	if d.phase != "play": book = ""; shop = false
	var sig := d.phase + str(panel) + book + str(shop); match d.phase:
		"wait": sig += str(d.pub.opt) + str(d.pub.came) + str(d.pub.pick) + str(Net.players.size()) + _look
		"play": sig += str(d.pub.get("vote", {}).get("yes")) + str(d.pub.get("vote", {}).get("no")) + (str(d.hero(d.me())) + str(d.pub.gold) + str(d.pub.sides) + str(d.pub.keys) if book != "" or shop else "")
	if sig == _sig and not force: return
	_sig = sig; _clean(_big); _type = null; _items.visible = not shop and book == ""   # карточки находок не лезут под книгу и лавку
	match d.phase:
		"wait": if panel: _choose()
		"tale": pass
		"over": _over()
		"play":
			if shop: _shop()
			elif d.talk: _talk()
			elif d.roll: _roll()
			elif book != "": _book()
			if d.pub.get("vote", {}): _vote()
# ---------- выбор героя ----------
func _choose() -> void:
	var my: String = d.pub.pick.get(d.me(), ""); var kd: String = Net.players[d.me()].kind; var L: Array = Tale.CLASSES.keys(); if my != "": _look = my
	if _look == "": _look = L[0]
	var v := _sheet(1190, "c", Vector2.ZERO, 34); line(v, "Кем вы будете сегодня?", 32, RED, 800, true); var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 22); v.add_child(row)
	var g := GridContainer.new(); g.columns = 4; g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 8); row.add_child(g)
	for c: String in L:
		var b := Button.new(); b.custom_minimum_size = Vector2(158, 190); b.focus_mode = Control.FOCUS_NONE; var by: Array = d.pub.pick.keys().filter(func(i: int) -> bool: return d.pub.pick[i] == c and i in Net.players); var on := my == c
		for s: String in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(s, UI.box(Color(Color(Tale.CLASSES[c].tint), 0.42 if on else 0.16 if s == "normal" else 0.30), 12, 3 if on or _look == c else 1, RED if on else Color(INK, 0.4), 6))
		b.pressed.connect(func() -> void: Snd.play("click", -8.0); _look = c; d.choose(c); d.play.speak("q_c_" + c, "point_l", 0.0)); b.mouse_entered.connect(func() -> void: if _look != c and d.pub.pick.get(d.me(), "") == "": _look = c; refresh.call_deferred())
		var q := VBoxContainer.new(); q.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5); q.mouse_filter = Control.MOUSE_FILTER_IGNORE; q.add_theme_constant_override("separation", -2); b.add_child(q); var cc := CenterContainer.new(); cc.mouse_filter = Control.MOUSE_FILTER_IGNORE; q.add_child(cc); cc.add_child(Pict.hero(d.stage, kd, c, 132)); line(q, Tale.CLASSES[c].n, 18, INK, 800, true); line(q, ", ".join(by.map(func(i: int) -> String: return Net.players[i].name)) if by else " ", 12, RED, 500, true).clip_text = true; g.add_child(b)
	var T: Dictionary = Tale.CLASSES[_look]; var r := VBoxContainer.new(); r.custom_minimum_size.x = 420; r.add_theme_constant_override("separation", 5); row.add_child(r); line(r, T.n, 27, RED, 800); line(r, T.about, 16); _ruler(r)
	var sg := GridContainer.new(); sg.columns = 2; sg.add_theme_constant_override("h_separation", 18); r.add_child(sg)
	for i in 6: var h := HBoxContainer.new(); sg.add_child(h); var a := line(h, Tale.STAT[Tale.STATS[i]], 15); a.custom_minimum_size.x = 118; a.autowrap_mode = TextServer.AUTOWRAP_OFF; var s := line(h, "%+d" % T.s[i], 16, RED if T.s[i] >= 3 else INK, 800); s.custom_minimum_size.x = 40
	line(r, "Сильная сторона: " + T.plus, 14); line(r, "Слабая: " + T.minus, 14); _ruler(r)
	for i in 3: var S: Dictionary = Tale.SKILLS[T.sk[i]]; line(r, "%s%s. %s" % [S.n, "" if i == 0 else " (с %d уровня)" % (i + 1), S.t], 14)
	if d.pub.pick.get(d.me(), "") != "": r.add_child(choice("Пусть решит кубик: случайный герой", func() -> void: d.choose("")))
	var e := HBoxContainer.new(); e.add_theme_constant_override("separation", 12); v.add_child(e)
	if Net.is_host():
		for a: Array in Quest.OPTS:
			var i: int = (a[2] as Array).find(int(d.pub.opt[a[0]])); var n: int = a[2].size(); var t: String = Quest.DIFF[i] if a[0] == "diff" else ("Любой" if i == 0 else String(Tale.STORIES[Tale.STORIES.keys()[i - 1]].n)); e.add_child(seal("%s: %s" % [a[1], t], func() -> void: d.set_opt(a[0], a[2][(i + 1) % n]), Color("5a4028"), 16))
		var ok := d.ready_all(); var s := seal("Начать сказку" if ok else "Ждём остальных", d.start, Color("a83a18"), 22); s.disabled = not ok; s.size_flags_horizontal = Control.SIZE_EXPAND_FILL; e.add_child(s)
	else: var l := line(e, "Сказку начнёт хозяин комнаты.", 17, INK, 500, true); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.add_child(seal("Осмотреть кабинет", func() -> void: panel = false; refresh(true), Color("5a4028"), 16)); if Net.is_host(): e.add_child(seal("В холл", func() -> void: d.play.move_all("hall"), Color("4a3a40"), 16))
# ---------- разговор и проверка ----------
func _talk() -> void:
	var T: Dictionary = d.talk; var v := _sheet(860, "b", Vector2(0, 26), 28); line(v, T.w, 24, RED, 800); _type = line(v, T.t, 19); _type.visible_ratio = 0.0; var key := "%s%s%s" % [T.i, T.n, T.t]; if key == _seen: _type.visible_ratio = 1.0
	else: _seen = key; d.stage.hail()
	_ruler(v); var k := 1
	for o: Dictionary in T.o:
		var t: String = o.t; var tail := ""
		if o.has("s"): tail = "   [%s, шанс %d%%%s]" % [Tale.STAT[o.s].to_lower(), int(o.p), ", друзья рядом +%d" % o.h if o.h else ""]
		if o.c != "": t = "(%s) " % Tale.CLASSES[o.c].n + t
		if o.g > 0 and not "монет" in t: tail += "   [%d монет]" % o.g
		if o.v: tail += "   [решают все]"
		if o.no != "": tail = "   (%s)" % o.no
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 6); v.add_child(h); var b := choice("%d. %s%s" % [k, t, tail], func() -> void: d.pick(o.q), o.no == "", 17); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.set_meta("k", k); h.add_child(b); if o.bye: b.modulate = Color(1, 1, 1, 0.8)
		if o.get("aid", "") != "" and o.no == "": var a := choice("+6: " + Tale.ITEMS[o.aid].n, func() -> void: d.pick(o.q, true), true, 14); a.custom_minimum_size.x = 170; h.add_child(a)
		k += 1
func _roll() -> void:
	var R: Dictionary = d.roll; var mine: bool = R.by == d.me()
	if not R.has("n"): var v := _sheet(760, "b", Vector2(0, 40), 28); _type = line(v, R.text, 20); _type.visible_ratio = 0.0; v.add_child(choice("Дальше", d.accept)); return
	if not mine and (book != "" or shop or d.talk): return
	var v := _sheet(620 if mine else 420, "c" if mine else "r", Vector2(0 if mine else 20, 0), 28); var o: String = "" if mine else d.who(R.by)[0] + ": "; line(v, "%s%s против %d" % [o, Tale.STAT[R.s], R.dc], 22, RED, 800, true); var cc := CenterContainer.new(); cc.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_child(cc); var b := DieBox.make(230 if mine else 150); cc.add_child(b)
	var bd := VBoxContainer.new(); bd.add_theme_constant_override("separation", 7); v.add_child(bd); line(bd, "%d на кубике %s %d = %d" % [R.n, "+" if R.b >= 0 else "−", absi(R.b), R.sum], 20, INK, 700, true); line(bd, GRADE[R.g][0], 27, Color(GRADE[R.g][1]), 800, true); if mine or R.g in ["crit", "fumble"]: line(bd, R.text, 18, INK, 500, true)
	if mine:
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); bd.add_child(h); var a := choice("Дальше", d.accept); a.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(a)
		if R.luck > 0 and R.g in ["no", "fumble", "part"]: var q := choice("Перебросить (удачи: %d)" % R.luck, d.again); q.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(q)
	if float(R.get("t", 0.0)) > 1.4: b.die.still(R.n)
	else:
		bd.modulate.a = 0.0; b.die.roll(R.n, 1.35); b.die.stopped.connect(func() -> void:
			if is_instance_valid(bd): bd.create_tween().tween_property(bd, "modulate:a", 1.0, 0.2); Snd.play("q_win" if R.g == "crit" else "q_lose" if R.g == "fumble" else "h_chime" if R.g in ["ok", "part"] else "no", -6.0 if R.g in ["crit", "fumble"] else -9.0))
func _vote() -> void:
	var V: Dictionary = d.pub.vote; var v := _sheet(440, "r", Vector2(20, 0), 24); line(v, "Решает компания", 21, RED, 800, true); line(v, "%s предлагает: «%s» (%s)" % [d.who(V.by)[0], V.t, V.w], 17, INK, 500, true); line(v, "За %d, против %d" % [V.yes.size(), V.no.size()], 17, INK, 700, true)
	if not d.me() in V.yes and not d.me() in V.no: line(v, "%s за      %s против" % [Settings.key("yes"), Settings.key("no")], 19, RED, 700, true)
# ---------- книга ----------
func _book() -> void:
	var v := _sheet(1040, "c", Vector2.ZERO, 34); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 6); v.add_child(h)
	for q: Array in [["hero", "Герой"], ["bag", "Сумка"], ["quest", "Задания"], ["map", "Карта"], ["log", "История"]]: var b := seal(q[1], func() -> void: book = q[0]; Snd.play("q_page", -8.0); refresh(true), Color("a83a18") if book == q[0] else Color("6a4a30"), 17); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(b)
	var b2 := Control.new(); b2.custom_minimum_size.y = 480; var in_ := VBoxContainer.new(); in_.custom_minimum_size.y = 480; in_.add_theme_constant_override("separation", 7); v.add_child(in_); b2.free(); var me := d.me(); var H := d.hero(me); if H.is_empty(): return
	match book:
		"hero":
			var r := HBoxContainer.new(); r.add_theme_constant_override("separation", 26); in_.add_child(r); r.add_child(Pict.hero(d.stage, d.who(me)[1], H.cls, 280)); var c := VBoxContainer.new(); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; r.add_child(c); line(c, "%s, %s %d уровня" % [d.who(me)[0], Tale.CLASSES[H.cls].n.to_lower(), H.lvl], 26, RED, 800); line(c, "Здоровье %d из %d     Защита %d     Попадание %+d     Удача: %d перебросов" % [H.hp, d.most(me), d.armor(me), d.aim(me), H.luck], 17); line(c, "Опыт %d" % H.xp + (" из %d" % Tale.xp_for(H.lvl) if H.lvl < 5 else ", выше некуда"), 15); _ruler(c)
			var g := GridContainer.new(); g.columns = 3; g.add_theme_constant_override("h_separation", 26); c.add_child(g); for k: String in Tale.STATS: var q := line(g, "%s %+d" % [Tale.STAT[k], d.stat(me, k)], 18, RED if d.stat(me, k) >= 4 else INK, 700); q.autowrap_mode = TextServer.AUTOWRAP_OFF; q.custom_minimum_size.x = 180
			_ruler(c); for i in 3: var S: Dictionary = Tale.SKILLS[Tale.CLASSES[H.cls].sk[i]]; line(c, "%s: %s%s" % [S.n, S.t, "" if H.lvl > i else ". Откроется на %d уровне" % (i + 1)], 16, INK if H.lvl > i else Color(INK, 0.5))
			_ruler(in_); var s: Array = Tale.SECRETS[H.sec[0]]; line(in_, "Тайное задание, только для вас. %s: %s (%d из %d)%s" % [s[0], s[1].to_lower(), mini(H.sec[1], s[3]), s[3], ". Выполнено!" if H.sec[2] else ""], 17, RED)
			if H.buff: line(in_, "Сейчас на вас: " + ", ".join(H.buff.keys().map(func(k: String) -> String: return {"wind": "попутный ветер", "slip": "скользкий кубик", "small": "маленький рост", "big": "большой рост", "mail": "заговор на защиту", "sharp": "заточка"}.get(k, k))), 15)
		"bag":
			var g := GridContainer.new(); g.columns = 3; g.add_theme_constant_override("h_separation", 10); g.add_theme_constant_override("v_separation", 10); in_.add_child(g)
			for i in 3: var k: String = H[["w", "a", "c"][i]]; _thing(g, k, ["Оружие", "Броня", "Талисман"][i], [["Снять", func() -> void: d.bag("off", i)]] if k != "" else [])
			_ruler(in_); var g2 := GridContainer.new(); g2.columns = 3; g2.add_theme_constant_override("h_separation", 10); g2.add_theme_constant_override("v_separation", 10); in_.add_child(g2)
			for i in Quest.BAG:
				var k: String = H.bag[i] if i < H.bag.size() else ""; var A: Array = []
				if k != "":
					var t: Dictionary = Tale.ITEMS[k]; if t.k != "u": A.append(["Надеть", func() -> void: d.bag("use", i)])
					elif t.has("heal"): A.append(["Съесть", func() -> void: d.bag("use", i)])
				if k != "": for o: int in d.crew(): if o != me and d.pos(o).distance_to(d.pos(me)) < 6.0 and A.size() < 4: A.append(["Дать: " + d.who(o)[0], func() -> void: d.bag("give", i, o)])
				_thing(g2, k, "Пусто", A)
			line(in_, "Монеты общие: %d. Отдать вещь можно тому, кто стоит рядом." % d.pub.gold, 15)
		"quest":
			var S: Dictionary = Tale.STORIES[d.pub.story]; line(in_, S.n, 25, RED, 800); line(in_, S.goal, 17); var r := HBoxContainer.new(); r.add_theme_constant_override("separation", 12); in_.add_child(r); var T: Array = d.land().plan.tiles
			for b: String in S.keys: var k: String = S.keys[b]; var has: bool = d.has_key(k); var c := VBoxContainer.new(); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; r.add_child(c); var cc := CenterContainer.new(); c.add_child(cc); var p := Pict.item(Tale.ITEMS[k].m, 104); p.modulate = Color.WHITE if has else Color(0.25, 0.16, 0.1, 0.45); cc.add_child(p); line(c, Tale.ITEMS[k].n, 17, INK, 700, true); line(c, "у вас" if has else "%s, %s" % [Tale.BIOMES[b].n, Quest.side_of(T.find(b))], 15, Color("2f7a34") if has else INK, 500, true)
			var e := ""; for b: String in T: if Tale.BIOMES[b].get("deep", "") == S.end: e = "%s, %s" % [Tale.BIOMES[b].n, Quest.side_of(T.find(b))]
			line(in_, "Логово: %s. Каждая вещь отнимает у хозяина логова часть здоровья и открывает другие выходы. Можно прийти и без них. Можно, но больно." % e, 16); _ruler(in_); line(in_, "Поручения жителей", 20, RED, 800); if d.pub.sides.is_empty(): line(in_, "Пока ни одного. Поговорите с кем-нибудь в деревне.", 16)
			for k: String in d.pub.sides: line(in_, "%s. %s" % [Tale.SIDES[k].n, {1: Tale.SIDES[k].t, 2: "Сделано, вернитесь за наградой", 3: "Награда получена"}[int(d.pub.sides[k])]], 16, INK if d.pub.sides[k] < 3 else Color(INK, 0.5))
			if d.pub.marks > 0: line(in_, "Меченые кубики ведущего: %d из 3. Он делает вид, что не замечает." % d.pub.marks, 16, RED)
		"map": var m := Control.new(); m.custom_minimum_size = Vector2(960, 480); m.draw.connect(_map.bind(m)); in_.add_child(m); var tm := Timer.new(); tm.wait_time = 0.2; tm.autostart = true; tm.timeout.connect(m.queue_redraw); m.add_child(tm)
		"log":
			var s := ScrollContainer.new(); s.custom_minimum_size.y = 480; s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; in_.add_child(s); var c := VBoxContainer.new(); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.add_child(c); for q: Array in _logs: line(c, q[0], 15, INK)
			await get_tree().process_frame; if is_instance_valid(s): s.scroll_vertical = 99999
func _thing(g: Node, k: String, none: String, A: Array) -> void:
	var p := PanelContainer.new(); p.custom_minimum_size = Vector2(316, 98); p.add_theme_stylebox_override("panel", UI.box(Color(0.45, 0.26, 0.12, 0.10), 10, 2, Color(INK, 0.25) if k == "" else Tale.RAR[Tale.ITEMS[k].r].darkened(0.25), 6)); g.add_child(p); if k == "": line(p, none, 16, Color(INK, 0.45), 500, true).vertical_alignment = VERTICAL_ALIGNMENT_CENTER; return
	var t: Dictionary = Tale.ITEMS[k]; var h := HBoxContainer.new(); p.add_child(h); h.add_child(Pict.item(t.m, 78)); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 0); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(v); line(v, t.n, 16, RED, 700); line(v, t.t, 13); var f := HFlowContainer.new(); v.add_child(f); for a: Array in A: var b := choice(a[0], a[1], a.size() < 3 or a[2], 13); b.autowrap_mode = TextServer.AUTOWRAP_OFF; f.add_child(b)
func _shop() -> void:
	var v := _sheet(1030, "c", Vector2.ZERO, 32); line(v, "Лавка крота", 28, RED, 800, true); line(v, "«Всё честное. Почти всё. Монет у вас: %d»" % d.pub.gold, 17, INK, 500, true); var g := GridContainer.new(); g.columns = 3; g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 8); v.add_child(g); var L: Array = d.pub.get("shop", [])
	for i in L.size(): _thing(g, L[i], "", [["Купить за %d" % d.price(L[i]), func() -> void: d.buy(i), d.pub.gold >= d.price(L[i]) and d.hero(d.me()).bag.size() < Quest.BAG]])
	line(v, "Из вашей сумки:", 17, RED, 700); var f := HFlowContainer.new(); v.add_child(f); var B: Array = d.hero(d.me()).bag; for i in B.size(): var b := choice("%s: продать за %d" % [Tale.ITEMS[B[i]].n, int(Tale.ITEMS[B[i]].g) / 2], func() -> void: d.bag("sell", i), true, 14); b.autowrap_mode = TextServer.AUTOWRAP_OFF; f.add_child(b)
	v.add_child(choice("Уйти", func() -> void: shop = false; d.shut()))
func _map(m: Control) -> void:
	var Z := m.size; var c := Z / 2; var l := d.land(); if l == null or l.plan.is_empty(): return
	var k := 150.0 / maxf(1.0, Atlas.hub(1).length()); var f := face(700); var g := face(500); var T: Array = l.plan.tiles; var S: Dictionary = Tale.STORIES[d.pub.story]
	for i in T.size():
		var h := Atlas.hub(i); var p := c + Vector2(h.x * 1.45, h.z) * k; var R := 84.0; var P := PackedVector2Array(); for q in 7: var a := q * TAU / 6; P.append(p + Vector2(cos(a) * 1.45, sin(a)) * (R + 3.0 * sin(q * 2.3 + i)))
		var col: Color = {"village": Color("d8a05a"), "forest": Color("6a9a50"), "swamp": Color("8a7a9a"), "grave": Color("9a9a90"), "castle": Color("c08a7a"), "cave": Color("a08870"), "shroom": Color("c87a8a"), "field": Color("d8c060"), "snow": Color("b8d0e0")}[T[i]]; m.draw_colored_polygon(P.slice(0, 6), Color(col, 0.55)); m.draw_polyline(P, Color(INK, 0.6), 2.0, true); if i > 0: m.draw_dashed_line(c + (p - c) * 0.32, c + (p - c) * 0.68, Color(INK, 0.5), 2.0, 7.0)
		m.draw_string(f, p + Vector2(-90, -30), Tale.BIOMES[T[i]].n, HORIZONTAL_ALIGNMENT_CENTER, 180, 17, INK); var ex := "дом, лавка, кузня" if i == 0 else ""; if T[i] in S.keys: ex = "✓ " + Tale.ITEMS[S.keys[T[i]]].n if d.has_key(S.keys[T[i]]) else "здесь: " + Tale.ITEMS[S.keys[T[i]]].n
		m.draw_string(g, p + Vector2(-90, 34), ex, HORIZONTAL_ALIGNMENT_CENTER, 180, 14, Color("2f7a34") if ex.begins_with("✓") else RED); if i > 0 and Tale.BIOMES[T[i]].get("deep", "") == S.end: m.draw_string(f, p + Vector2(-90, 52), "ЛОГОВО", HORIZONTAL_ALIGNMENT_CENTER, 180, 14, RED)
		var n := 0; var al := 0; for s: Dictionary in l.spots: if s.tile == i and s.sc != "foe": al += 1; n += int(s.id in d.pub.done)
		if i > 0: m.draw_string(g, p + Vector2(-90, -12), "найдено %d из %d" % [n, al], HORIZONTAL_ALIGNMENT_CENTER, 180, 12, Color(INK, 0.6))
	for id: int in d.crew():
		var w := d.pos(id); if w.y < -80.0: continue
		var p := c + Vector2(w.x * 1.45, w.z) * k; m.draw_circle(p, 7.0, INK); m.draw_circle(p, 5.0, Color(Animal.TINT.get(d.who(id)[1], "ffffff"))); m.draw_string(g, p + Vector2(9, 5), d.who(id)[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, INK)
	m.draw_string(f, Vector2(18, 40), "С", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, RED); m.draw_line(Vector2(26, 46), Vector2(26, 86), RED, 3.0); m.draw_colored_polygon(PackedVector2Array([Vector2(26, 44), Vector2(19, 58), Vector2(33, 58)]), RED)
# ---------- карты и находки ----------
func card(c: int, id: int) -> void:
	_clean(_cards); var C: Array = Tale.CARDS[c]; var good: bool = C[4]; var s := Sheet.make(340, 26, 0.0 if good else 0.85); UI.pin(s, "c"); s.offset_top -= 40; s.offset_bottom -= 40; _cards.add_child(s); var v := s.v(); var k := INK if good else Color("f0d8c0"); line(v, "Карта ведущего", 14, Color(k, 0.7), 500, true); line(v, C[0], 27, RED if good else Color("ff8a70"), 800, true); var cc := CenterContainer.new(); cc.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_child(cc); cc.add_child(Pict.item(C[3], 190)); line(v, C[1], 17, k, 500, true); line(v, "Досталась: " + d.who(id)[0], 14, Color(k, 0.7), 500, true)
	await get_tree().process_frame; if not is_instance_valid(s): return
	s.pivot_offset = s.size / 2; s.scale = Vector2(0.02, 0.9); s.rotation = -0.12; var t := s.create_tween().set_parallel(); t.tween_property(s, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); t.tween_property(s, "rotation", 0.0, 0.45); t.chain().tween_interval(3.6); t.chain().tween_property(s, "modulate:a", 0.0, 0.35); t.chain().tween_callback(s.queue_free); d.stage.giant(4.0)
	log_("Карта: %s. %s" % [C[0], C[1]], Color("ffe9b0") if good else Color("ffb0a0"))
func item(k: String, id: int, key: bool) -> void:
	var T: Dictionary = Tale.ITEMS[k]; Snd.play("q_page" if not key else "q_win", -6.0); var s := Sheet.make(330, 18); _items.add_child(s); var h := HBoxContainer.new(); s.v().add_child(h); h.add_child(Pict.item(T.m, 84)); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 0); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(v); line(v, T.n, 18, Tale.RAR[T.r].darkened(0.45), 800); line(v, "сюжетная вещь" if key else Tale.RNAME[T.r], 12, Color(INK, 0.6)); line(v, T.t, 14); line(v, d.who(id)[0], 12, Color(INK, 0.6)); s.modulate.a = 0.0; var t := s.create_tween(); t.tween_property(s, "modulate:a", 1.0, 0.25); t.tween_interval(5.5 if key else 3.2); t.tween_property(s, "modulate:a", 0.0, 0.4); t.tween_callback(s.queue_free); if _items.get_child_count() > 4: _items.get_child(0).queue_free()
# ---------- бой: полоса приёмов ----------
const PIC := {"smash": "dgreat", "taunt": "it_laugh", "whirl": "daxe", "spark": "i_thread", "frost": "qicec", "storm": "p_cloud", "aim": "qarrow", "rain": "darrow", "snare": "i_laces", "back": "ddagger", "smoke": "p_cauldron", "steal": "i_bag", "smite": "qhammer", "ward": "dshield", "oath": "i_kingbtn", "mend": "i_kit", "bless": "p_star", "raise": "i_k_needle", "mock": "it_laugh", "march": "drum", "lull": "it_moon", "fire": "i_bomb", "brew": "i_elixir", "acid": "qflask"}
const WEAPON := {"warrior": "dsword", "mage": "qstaff", "archer": "qbow", "rogue": "ddagger", "paladin": "qhammer", "cleric": "qbell", "bard": "qlute", "alchemist": "qflask"}
func _pic(m: String) -> String: return m if ResourceLoader.exists("res://art/%s.res" % Pict.mesh_name(m)) else "p_star"
func _fight_bar() -> void:
	var on: bool = d.fighting() and d.in_fray(d.me()) and d.phase == "play" and not d.hero(d.me()).down; var H := d.hero(d.me()); var sig: String = "-" if not on else str(H.lvl) + H.cls + str(d.pub.fray.who.size() > 1); if sig != _bsig:
		_bsig = sig; _clean(_bar); _slots = []; _die = null; if not on: return
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; UI.pin(h, "b", Vector2(0, 16)); _bar.add_child(h); _die = DieBox.make(92); h.add_child(_die); _die.die.still(20); var sk: Array = Tale.CLASSES[H.cls].sk; var add := func(w: String, a: String, k: String, cap: String, pic: String, c: Color) -> void: var q := Slot.make(self, w, a, k, cap, _pic(pic), c); h.add_child(q); _slots.append(q)
		add.call("hit", "", "ЛКМ", "Удар", WEAPON[H.cls], Color("e0a050")); add.call("def", "", "ПКМ", "Защита", "dshield", Color("8aa0c0"))
		for i in 3: var k: String = sk[i]; var ok: bool = i < int(H.lvl); add.call("sk", k if ok else "", str(i + 1), Tale.SKILLS[k].n if ok else "уровень %d" % (i + 1), PIC[k], Color(Stage.LOOK[k][0]) if k in Stage.LOOK else Color("d06a40"))
		add.call("item", "0", "4", "Лечение", "i_potion", Color("e06080")); add.call("item", "1", "5", "Из сумки", "i_bag", Color("c09050"))
		if d.pub.fray.who.size() > 1: add.call("aid", "", Settings.key("use"), "Помочь", "p_star", Color("ffe08a"))
		add.call("env", "", Settings.key("report"), "Обрушить", "p_chand", Color("b09070")); add.call("dodge", "", Settings.key("duck"), "Уворот", "i_laces", Color("80c8d8")); add.call("end", "", Settings.key("drop"), "Конец хода", "it_moon", Color("c8b8f0"))
	if not on: return
	for q in _slots:
		if q.what == "item":
			var b := d.hand.bag_of(int(q.arg)); q.n = b[1]; if q.arg == "1" and b[0] >= 0: q.cap = Tale.ITEMS[H.bag[b[0]]].n
		elif q.what == "env": q.n = d.pub.fray.env
		q.queue_redraw(); q._o.queue_redraw()
	if _mine: _mine[3] += get_process_delta_time()
func _scale() -> Vector2: return get_viewport().get_visible_rect().size / size if size.x > 0 else Vector2.ONE
func _unhandled_input(e: InputEvent) -> void:
	if not visible or not d.here(): return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		if _type and _type.visible_ratio < 1.0: _type.visible_ratio = 1.0
	elif e is InputEventKey and e.pressed and not e.echo and e.physical_keycode >= KEY_1 and e.physical_keycode <= KEY_9:
		var n: int = e.physical_keycode - KEY_1
		if d.phase == "play" and d.talk:
			if n < d.talk.o.size() and d.talk.o[n].no == "": d.pick(d.talk.o[n].q)
	elif e is InputEventKey and e.pressed and not e.echo and d.phase == "play" and d.roll.get("by", 0) == d.me() and (e.is_action("use") or e.is_action("jump")) and float(d.roll.get("t", 9.0)) > (1.5 if d.roll.has("n") else 0.4): get_viewport().set_input_as_handled(); d.accept()
# ---------- каждый кадр ----------
func _process(dt: float) -> void:
	if not visible or not d.here(): return
	_t += dt; for q: Dictionary in _pops: q.u += dt
	_pops = _pops.filter(func(q: Dictionary) -> bool: return q.u < (1.7 if q.has("n") else 1.35)); for q: Array in _logs: q[2] -= dt
	for q: Array in _notes: q[1] -= dt
	_notes = _notes.filter(func(q: Array) -> bool: return q[1] > 0.0); if _type and _type.visible_ratio < 1.0: _type.visible_ratio += dt * 42.0 / maxf(10.0, _type.text.length())
	if d.phase == "play": _fight_bar(); _party()
	elif _bar.get_child_count() + _team.get_child_count() > 0: _clean(_bar); _slots = []; _clean(_team); _bsig = ""; _tsig = ""
	for id: int in d.crew(): var v: float = float(d.hero(id).hp) / maxf(1.0, d.most(id)); var o: Array = _hp.get(id, [v, v]); o[0] = lerpf(o[0], v, 1.0 - exp(-12.0 * dt)); o[1] = maxf(o[0], move_toward(o[1], o[0], dt * 0.35)); _hp[id] = o
	if d.fighting():
		for i in d.pub.fray.foes.size(): var q: Dictionary = d.pub.fray.foes[i]; var v: float = float(q.hp) / maxf(1.0, q.max); var o: Array = _hp.get(-1 - i, [v, v]); o[0] = lerpf(o[0], v, 1.0 - exp(-10.0 * dt)); o[1] = maxf(o[0], move_toward(o[1], o[0], dt * 0.4)); _hp[-1 - i] = o
	else: for k: int in _hp.keys(): if k < 0: _hp.erase(k)
	_hud.queue_redraw()
func _party() -> void:
	var sig := str(d.crew()); if sig == _tsig: return
	_tsig = sig; _clean(_team); var i := 0; for id: int in d.crew(): var f := DecoyUI.Face.make(d.who(id)[1], 46); f.position = Vector2(18, 76 + i * 54); f.size = Vector2(46, 46); _team.add_child(f); i += 1
func _txt(p: Vector2, t: String, z: int, c := Color.WHITE, al := 0, w := 700, on: Control = null) -> void:
	if on == null: on = _hud
	var f := face(w); var l := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x; p.x -= l * [0.0, 0.5, 1.0][al]; on.draw_string_outline(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, z, maxi(5, z / 4), Color(0.06, 0.03, 0.02, 0.85 * c.a)); on.draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, z, c)
func _life(r: Rect2, id: int, c: Color) -> void:
	var o: Array = _hp.get(id, [1.0, 1.0]); _hud.draw_rect(r.grow(2), Color(0.10, 0.05, 0.03, 0.85)); _hud.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(o[1], 0, 1), r.size.y)), Color(1, 0.9, 0.7, 0.8)); _hud.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(o[0], 0, 1), r.size.y)), c); _hud.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(o[0], 0, 1), r.size.y * 0.4)), Color(1, 1, 1, 0.18))
func _paint() -> void:
	var Z := _hud.size; var c := get_viewport().get_camera_3d(); if c == null: return
	if d.phase == "tale":
		if d.stage.tt < 0.0: _txt(Z / 2, "Ждём, пока у всех построится долина", 24, Color(1, 1, 1, 0.8), 1); return
		var b := Z.y * 0.085; _hud.draw_rect(Rect2(0, 0, Z.x, b), Color.BLACK); _hud.draw_rect(Rect2(0, Z.y - b, Z.x, b), Color.BLACK); _txt(Vector2(Z.x - 24, Z.y - b * 0.4), "Пробел: пропустить", 15, Color(1, 1, 1, 0.6), 2, 500); return
	if d.phase == "wait":
		if d.stage.greet: _txt(Vector2(Z.x - 24, Z.y - 24), "Пробел: пропустить" if int(d.pub.get("show", 0)) == 1 else "Ждём остальных", 15, Color(1, 1, 1, 0.7), 2, 500)
		return
	if d.phase != "play" or not d.pub.has("hero"): return
	var i := 0
	for id: int in d.crew():
		var h := d.hero(id); var y := 76.0 + i * 54; _hud.draw_style_box(UI.box(Color(0.10, 0.06, 0.05, 0.62), 10, 0, Color.WHITE, 0), Rect2(14, y - 3, 246, 51)); _txt(Vector2(70, y + 15), String(d.who(id)[0]).left(16), 15, Color("ffe9c0")); _txt(Vector2(252, y + 15), "%s %d" % [Tale.CLASSES[h.cls].n, h.lvl], 12, Color(1, 1, 1, 0.75), 2, 500); _life(Rect2(70, y + 22, 182, 11), id, Color("d04030") if _hp.get(id, [1.0])[0] < 0.35 else Color("58a848")); _txt(Vector2(161, y + 32), "%d / %d" % [h.hp, d.most(id)], 12, Color.WHITE, 1)
		var s := ""; if d.in_fray(id): var st: Dictionary = d.fray.st(id); s = ", ".join(st.keys().map(func(k: String) -> String: return {"guard": "защита", "taunt": "вызов", "smoke": "дым", "ward": "щит", "bless": "благословение", "march": "марш", "oath": "клятва", "stun": "обездвижен", "blind": "ослеплён", "aid": "помощь", "cover": ""}.get(k, "")).filter(func(k: String) -> bool: return k != ""))
		if h.down and d.fighting(): s = "без чувств"
		_txt(Vector2(70, y + 46), s, 11, Color("ffd8a0"), 0, 500); i += 1
	_txt(Vector2(Z.x - 24, 40), "%d монет     вещи %d из 3     нитки %d" % [d.pub.gold, d.pub.keys.size(), d.pub.lives], 18, Color("ffe07a"), 2); if not d.in_fray(d.me()): _txt(Vector2(Z.x - 24, 62), Settings.key("map") + ": книга героя", 13, Color(1, 1, 1, 0.65), 2, 500)
	if d.land(): _txt(Vector2(Z.x / 2, 34), d.land().room_at(d.pos(d.me())), 22, Color("fff0d0"), 1)
	if d.land() and d.land().where == "world" and not d.in_fray(d.me()) and d.land().plan: _compass(Z, c)
	var y2 := Z.y - (128.0 if d.in_fray(d.me()) else 60.0); var shown := 0; for q in range(_logs.size() - 1, -1, -1):
		if shown >= 6 or _logs[q][2] <= 0.0 or busy(): break
		var f := face(500); var t: String = _logs[q][0]; var w := minf(520.0, Z.x * 0.3); var P := f.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, w, 14); y2 -= P.y + 3; var a := clampf(_logs[q][2], 0.0, 1.0); _hud.draw_multiline_string_outline(f, Vector2(20, y2 + 14), t, HORIZONTAL_ALIGNMENT_LEFT, w, 14, -1, 5, Color(0.06, 0.03, 0.02, 0.8 * a)); _hud.draw_multiline_string(f, Vector2(20, y2 + 14), t, HORIZONTAL_ALIGNMENT_LEFT, w, 14, -1, Color(_logs[q][1], a)); shown += 1
	i = 0; for q: Array in _notes: var a := clampf(q[1], 0.0, 1.0); _txt(Vector2(Z.x / 2, (104 if d.talk else 178) + i * 30), q[0], 20, Color(1.0, 0.92, 0.7, a), 1); i += 1
	if d.fighting(): _foes(Z, c)
	var k := _scale(); for q: Dictionary in _pops:
		if q.has("n"): _cube(q, c, k); continue
		if c.is_position_behind(q.p): continue
		var u: float = q.u / 1.35; var p := c.unproject_position(q.p) / k + Vector2(q.x, -30.0 - 54.0 * u); var a := 1.0 - smoothstep(0.7, 1.0, u); var s := 1.0 + 0.6 * exp(-q.u * 12.0); _txt(p, q.t, int(24 * q.k * s), Color(q.c, a), 1, 700)
		var D: Array = q.dice; if D: for x in mini(6, D.size()): _pip(p + Vector2((x - (mini(6, D.size()) - 1) / 2.0) * 25.0, 19), int(D[x][0]), int(D[x][1]), 11.0, a)   # какие кубики урона выпали
	if d.fighting() and d.in_fray(d.me()): _duel(Z)
const SIDES_C := {4: "3a9a6a", 6: "b8742a", 8: "3a6ac0", 10: "8a4ac0"}
func _pip(p: Vector2, sides: int, n: int, r: float, a: float) -> void:   # маленький кубик: треугольник, квадрат, ромб
	var P := PackedVector2Array(); var m: int = {4: 3, 6: 4, 8: 4, 10: 5}.get(sides, 6); for x in m: P.append(p + Vector2(0, -r * (1.25 if m == 3 else 1.1)).rotated(x * TAU / m + (PI / 4 if sides == 6 else 0.0)))
	_hud.draw_colored_polygon(P, Color(Color(SIDES_C.get(sides, "a03030")), a)); P.append(P[0]); _hud.draw_polyline(P, Color(1, 0.95, 0.8, a), 1.5, true); _txt(p + Vector2(0, 5), str(n), 13, Color(1, 1, 1, a), 1)
func _cube(q: Dictionary, c: Camera3D, k: Vector2) -> void:   # d20: катится и показывает, хватило ли
	if is_instance_valid(q.who): q.p = q.who.global_position
	var w: Vector3 = q.p + Vector3(0, q.h, 0); if c.is_position_behind(w): return
	var far := clampf(1.15 - c.global_position.distance_to(w) * 0.035, 0.55, 1.0); var p := c.unproject_position(w) / k; var a := 1.0 - smoothstep(1.3, 1.7, float(q.u)); var go := clampf(float(q.u) / 0.38, 0.0, 1.0); var r := 25.0 * far * (1.0 + 0.35 * exp(-maxf(0.0, q.u - 0.38) * 9.0) if go >= 1.0 else 1.0); p.y -= absf(sin(go * PI * 2.5)) * (1.0 - go) * 38.0; var t := (1.0 - go) * (1.0 - go) * 14.0 + float(q.spin) * (1.0 - go); var P := PackedVector2Array(); var I := PackedVector2Array()
	for x in 6: P.append(p + Vector2(0, -r).rotated(x * TAU / 6 + t))
	for x in 3: I.append(p + Vector2(0, -r * 0.62).rotated(x * TAU / 3 + t))
	var good: bool = q.n == 20 or (q.n > 1 and (q.ac == 0 or q.n + q.b >= q.ac)); var bc := Color("5a1420") if q.foe else Color("7a1a2a"); if q.n == 20 and go >= 1.0: bc = Color("c08a10")
	_hud.draw_colored_polygon(P, Color(bc, a)); for x in 3:
		var A := PackedVector2Array([I[x], P[x * 2], P[x * 2 + 1]]); _hud.draw_colored_polygon(A, Color(1, 1, 1, 0.10 * a * (x + 1))); for y: Vector2 in [P[x * 2], P[(x * 2 + 1) % 6], P[(x * 2 + 5) % 6]]: _hud.draw_line(I[x], y, Color(1.0, 0.85, 0.5, 0.55 * a), 1.2, true)
	I.append(I[0]); P.append(P[0]); _hud.draw_polyline(I, Color(1.0, 0.85, 0.5, 0.8 * a), 1.4, true); _hud.draw_polyline(P, Color(1.0, 0.85, 0.5, a), 2.0, true)
	_txt(p + Vector2(0, 7 * far), str(1 + randi() % 20) if go < 1.0 else str(q.n), int(20 * far), Color(1, 1, 1, a), 1); if go < 1.0: return
	var t2 := ("%+d" % q.b if q.b != 0 else "") + (" = %d" % (q.n + q.b) if q.b != 0 else "") + ("  против %d" % q.ac if q.ac > 0 else ""); if q.n == 20: t2 = "двадцать!"
	elif q.n == 1: t2 = "единица..."
	_txt(p + Vector2(r + 6, 5), t2, int(15 * far), Color(Color("ffe07a") if q.n == 20 else Color("a8ffb0") if good else Color("ff9a88"), a), 0)
func _duel(Z: Vector2) -> void:   # прицел, подсказки, мой кубик словами
	var F: Dictionary = d.pub.fray; var H := d.hero(d.me()); var m := Z / 2
	if H.down: _txt(Vector2(m.x, Z.y - 90), "Вы без чувств. Друг может поставить вас на ноги: подойти и нажать " + Settings.key("use") if d.fray.ours() else "Все упали...", 20, Color("ffd0c0"), 1); return
	if F.turn == "intro": var a := 1.0; _txt(Vector2(m.x, Z.y * 0.30), Tale.FOES[F.foes[0].k].n if F.boss else "К бою!", 52, Color(1.0, 0.86, 0.5, a), 1); if F.boss: _txt(Vector2(m.x, Z.y * 0.30 + 34), Tale.FOES[F.foes[0].k].t, 20, Color(1, 0.95, 0.85, a), 1, 500)
	if F.turn == "end": _txt(Vector2(m.x, Z.y * 0.30), "Победа!" if d.fray.alive().is_empty() else "", 56, Color("ffe07a"), 1); return
	_turns(Z); _hud.draw_circle(m, 3.0, Color(0.1, 0.05, 0.03, 0.6)); _hud.draw_circle(m, 2.0, Color(1, 0.95, 0.8, 0.95)); var hd := d.hand; if hd.tip_t > 0.0: _txt(m + Vector2(0, 46), hd.tip, 18, Color(1.0, 0.8, 0.7, clampf(hd.tip_t * 3.0, 0, 1)), 1)
	var fl := hd.fallen(); if fl != 0 and d.pos(fl).distance_to(d.pos(d.me())) < 2.5: _txt(m + Vector2(0, 74), "%s  поставить на ноги: %s" % [Settings.key("use"), d.who(fl)[0]], 19, Color("a8ffc4"), 1)
	var s := d.fray.st(d.me()); if s.has("stun"): _txt(m + Vector2(0, 100), "Вы не можете пошевелиться", 20, Color("ffb0a0"), 1)
	if s.has("blind"): for i in 5: _hud.draw_circle(Vector2(Z.x * (0.12 + 0.19 * i), Z.y * (0.22 + 0.5 * absf(sin(i * 2.3)))), 110.0 + 30.0 * sin(_t * 2.0 + i), Color(0.75, 0.6, 0.35, 0.30 * clampf(s.blind, 0.0, 1.0)))
	if _mine and _mine[3] > 0.45 and _mine[3] < 4.0 and is_instance_valid(_die): var r := _die.get_global_rect(); var g: bool = _mine[0] == 20 or (_mine[0] > 1 and (_mine[2] == 0 or _mine[0] + _mine[1] >= _mine[2])); _txt(Vector2(r.get_center().x, r.position.y - 6), "%d%+d" % [_mine[0], _mine[1]] + (" из %d" % _mine[2] if _mine[2] > 0 else ""), 16, Color("ffe07a") if _mine[0] == 20 else Color("a8ffb0") if g else Color("ff9a88"), 1)
	_txt(Vector2(Z.x - 24, 62), "%s закрепить цель" % Settings.key("map") if hd.lock == 0 else "%s другая цель" % Settings.key("map"), 13, Color(1, 1, 1, 0.65), 2, 500)
func _compass(Z: Vector2, c: Camera3D) -> void:
	var yaw := c.global_rotation.y; var w := 250.0; var o := Vector2(Z.x / 2, 60); _hud.draw_style_box(UI.box(Color(0.10, 0.06, 0.05, 0.55), 8, 0, Color.WHITE, 0), Rect2(o.x - w - 14, o.y - 14, w * 2 + 28, 26)); var put := func(b: float, t: String, col: Color, z: int) -> void:
		var x := wrapf(yaw - b, -PI, PI); if absf(x) < 1.35: _txt(o + Vector2(x / 1.35 * w, 6), t, z, Color(col, 1.0 - absf(x) / 1.35 * 0.7), 1)
	for q: Array in [[0.0, "С"], [PI / 2, "З"], [PI, "Ю"], [-PI / 2, "В"]]: put.call(q[0], q[1], Color("e8d8b8"), 15)
	var T: Array = d.land().plan.tiles; var S: Dictionary = Tale.STORIES[d.pub.story]; var me := d.pos(d.me())
	for i in T.size():
		var g := Atlas.hub(i) - me; g.y = 0; if g.length() < 14.0: continue
		var b := atan2(-g.x, -g.z); if i == 0: put.call(b, "⌂", Color("a8ffc4"), 18)
		elif T[i] in S.keys and not d.has_key(S.keys[T[i]]): put.call(b, "◆", Color("ffd24a"), 18)
		elif Tale.BIOMES[T[i]].get("deep", "") == S.end: put.call(b, "☠", Color("ff7a6a"), 18)
	_hud.draw_line(o + Vector2(0, -14), o + Vector2(0, -8), Color("ffe9b0"), 2.0)
func _foes(Z: Vector2, c: Camera3D) -> void:
	var F: Dictionary = d.pub.fray; var near: bool = d.in_fray(d.me()) or d.pos(d.me()).distance_to(F.at.origin) < 26.0; if not near: _txt(Vector2(Z.x / 2, 92), "Идёт бой: %s. %s, чтобы вступить" % [d.land().room_at(F.at.origin), Settings.key("report")], 17, Color("ffb0a0"), 1); return
	var hot := d.hand.foe if d.in_fray(d.me()) else 0; var k := _scale()
	for i in F.foes.size():
		var q: Dictionary = F.foes[i]; var o := d.stage.body_of(-1 - i); if q.hp <= 0 or o == null: continue
		var big: bool = Tale.FOES[q.k].get("boss", false); var w := 150.0 if not big else 520.0; var p: Vector2
		if big: p = Vector2(Z.x / 2, 122)
		else:
			var h := (o as Puppet).tall() + 0.32 if o is Puppet else 2.5; var s := o.global_position + Vector3(0, h, 0); if c.is_position_behind(s): continue
			p = c.unproject_position(s) / k
		var st := ", ".join(q.st.keys().map(func(x: String) -> String: return {"burn": "горит", "stun": "стоит", "sleep": "спит", "soft": "размяк", "weak": "ослаблен", "mad": "злится", "guard": "закрыт"}.get(x, "")))
		_life(Rect2(p.x - w / 2, p.y, w, 9 if not big else 16), -1 - i, Color("c03a2a")); _txt(p + Vector2(0, -7), Tale.FOES[q.k].n + ("   %d / %d" % [q.hp, q.max]), 14 if not big else 21, Color("ffe07a") if hot == -1 - i else Color("ffe0d0"), 1); if st: _txt(p + Vector2(0, 24 if not big else 34), st, 12, Color("ffd8a0"), 1, 500)
	var tb := d.stage.body_of(hot) if hot != 0 else null; if tb and not c.is_position_behind(tb.global_position):   # скобки вокруг цели
		var h := (tb as Puppet).tall() if tb is Puppet else 2.0; var p := c.unproject_position(tb.global_position + Vector3(0, h * 0.5, 0)) / k; var r := absf(c.unproject_position(tb.global_position + Vector3(0, h, 0)).y / k.y - p.y) + 10.0 + 2.0 * sin(_t * 6.0); r = clampf(r, 18.0, 260.0); var cc := Color("ff9a50") if d.hand.lock else Color("ffd870"); if d.hand.far(): cc = Color(0.8, 0.8, 0.85, 0.6)
		for x: float in [-1.0, 1.0]: for y: float in [-1.0, 1.0]: var q := p + Vector2(x * r * 0.8, y * r); _hud.draw_line(q, q - Vector2(x * 14, 0), cc, 3.0, true); _hud.draw_line(q, q - Vector2(0, y * 14), cc, 3.0, true)
# ---------- конец ----------
func _over() -> void:
	var R: Dictionary = d.pub.result; var E: Array = Tale.ENDS[R.end]; var v := _sheet(980, "b", Vector2(0, 22), 34); line(v, E[0], 36, RED, 800, true); line(v, E[1], 19, INK, 500, true); _ruler(v); line(v, "Путь занял %d мин.   Вещей найдено: %d из 3   Поручений: %d   Меченых кубиков: %d из 3" % [maxi(1, int(R.time) / 60), R.keys, R.sides, R.marks], 16, INK, 500, true); var g := GridContainer.new(); g.columns = 4; g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 8); v.add_child(g)
	var best := func(k: String) -> int:
		var b := 0; for id: int in R.stat: b = maxi(b, int(R.stat[id][k]))
		return b
	for id: int in d.crew():
		var q: Dictionary = R.stat.get(id, {}); if q.is_empty(): continue
		var t := ""; for a: Array in [["fail", "Любимец единиц"], ["heal", "Главная швея"], ["dmg", "Гроза игрушек"], ["crit", "Подкупил кубик"], ["down", "Чаще всех лежал"], ["kill", "Последнее слово"]]: if t == "" and int(q[a[0]]) > 0 and int(q[a[0]]) == best.call(a[0]): t = a[1]
		var h := HBoxContainer.new(); h.custom_minimum_size.x = 222; g.add_child(h); h.add_child(DecoyUI.Face.make(d.who(id)[1], 58)); var w := VBoxContainer.new(); w.add_theme_constant_override("separation", -1); w.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(w); line(w, d.who(id)[0], 16, RED, 700); line(w, t if t else "Просто герой", 14); line(w, "урон %d, лечение %d" % [q.dmg, q.heal], 12, Color(INK, 0.7)); var s: Array = d.hero(id).sec; line(w, ("Тайное: " + Tale.SECRETS[s[0]][0]) if s[2] else "", 12, Color("2f7a34"))
	var e := HBoxContainer.new(); e.add_theme_constant_override("separation", 10); v.add_child(e)
	if Net.is_host():
		for q: Array in [["Другая сказка", d.opening, Color("a83a18")], ["В холл", func() -> void: d.play.move_all("hall"), Color("5a4028")]]: var b := seal(q[0], q[1], q[2], 20); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; e.add_child(b)
	else: line(e, "Хозяин решает, рассказывать ли ещё одну.", 16, INK, 500, true).size_flags_horizontal = Control.SIZE_EXPAND_FILL
