class_name RaceUI extends Control
# экраны «Загробного заезда»: гараж, полоска сверху, предметы, карта, итоги
var r: Race
var _g: Control              # гараж
var _h: Control              # во время езды
var _e: Control              # итоги
var _bars: Array[Control] = []
var _names: Array[Label] = []
var _maps := {}
var _opt := {}
var _ready_b: Button
var _go: Button
var _who: Label
var _mapn: Label
var _hint: Label
var _place: Label
var _suf: Label
var _lapl: Label
var _wisp: Label
var _wn := 0
var _wl := 0.0
var _warn: PanelContainer
var _warni: TextureRect
var _warnt := 0.0
var _time: Label
var _slot: Array[TextureRect] = []
var _cnt: Label
var _box: Array[Control] = []
var _feed: VBoxContainer
var _ban: Label
var _banq: Array = []
var _big: Label
var _wrong: Label
var _mini: MiniMap
var _webs: WebView
var _fl: ColorRect
var _fast := 0.0
var _speed: ColorRect
var _bw := 0.0
var _roll := 0.0
var _was := -1
var _tr: Label
var _load: Label
var _board: VBoxContainer
var _rd := false
var _title: Label
var _yours: Label
var _pw := 0.0
static func icon(n: String) -> Texture2D: var p := "res://art/icons/%s.png" % n; return load(p) if ResourceLoader.exists(p) else null
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; for q in 3: var c := Control.new(); c.set_anchors_and_offsets_preset(PRESET_FULL_RECT); c.mouse_filter = MOUSE_FILTER_IGNORE; add_child(c); if q == 0: _g = c
	_h = get_child(1); _e = get_child(2); _garage(); _hud(); _end()
	_load = UI.label("", 44, UI.GOLD, 900); UI.pin(_load, "c", Vector2.ZERO); _load.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; add_child(_load)
func _panel(c: Control, side: String, m: Vector2, w := 0.0) -> VBoxContainer:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", UI.box(Color(0.07, 0.05, 0.16, 0.88), 22, 3, Color("5a3fb0"), 18)); UI.pin(p, side, m); p.custom_minimum_size.x = w; c.add_child(p); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 7); p.add_child(v); return v
func _garage() -> void:
	var t := VBoxContainer.new(); UI.pin(t, "t", Vector2(0, 12)); t.add_theme_constant_override("separation", -10); t.mouse_filter = MOUSE_FILTER_IGNORE; _g.add_child(t); var a := UI.label("ЗАГРОБНЫЙ ЗАЕЗД", 46, UI.GOLD, 900); _title = a; a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; t.add_child(a); _mapn = UI.label("", 24, Color("a8ffc4"), 750); _mapn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; t.add_child(_mapn)
	var v := _panel(_g, "l", Vector2(22, 0), 330.0); _yours = UI.label("Ваша машина", 22, UI.GOLD, 800); v.add_child(_yours)
	for i in 3:
		var h := HBoxContainer.new(); v.add_child(h); var ii := i; h.add_child(UI.button("<", func() -> void: _turn(ii, -1), Color("3a4a80"), 20)); var l := UI.label("", 20, Color.WHITE, 750); l.size_flags_horizontal = SIZE_EXPAND_FILL; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; h.add_child(l); _names.append(l); h.add_child(UI.button(">", func() -> void: _turn(ii, 1), Color("3a4a80"), 20))
	for i in 6:
		var h := HBoxContainer.new(); v.add_child(h); var l := UI.label(Parts.ST[i], 15, Color("d8d0ff"), 600); l.custom_minimum_size.x = 118; h.add_child(l); var b := StatBar.new(); h.add_child(b); _bars.append(b)
	_ready_b = UI.button("Готов!", func() -> void: _rd = not _rd; r.pick(r.picked, _rd), Color("2c9a58"), 24); v.add_child(_ready_b)
	var m := _panel(_g, "r", Vector2(22, 0), 330.0); m.add_child(UI.label("Трасса", 22, UI.GOLD, 800)); var gr := GridContainer.new(); gr.columns = 2; gr.add_theme_constant_override("h_separation", 8); gr.add_theme_constant_override("v_separation", 8); m.add_child(gr)
	for id: String in RacePlace.MAPS + RacePlace.SLED:
		var i := maxi(RacePlace.MAPS.find(id), RacePlace.SLED.find(id)); var b := UI.button("", func() -> void: r.set_opt("map", i), Color("2a2450"), 15); b.custom_minimum_size = Vector2(156, 96); b.clip_contents = true; gr.add_child(b); var im := TextureRect.new(); im.texture = icon("map_" + id); im.set_anchors_and_offsets_preset(PRESET_FULL_RECT); im.offset_left = 5; im.offset_top = 5; im.offset_right = -5; im.offset_bottom = -8; im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; im.mouse_filter = MOUSE_FILTER_IGNORE; b.add_child(im)
		var l := UI.label(RacePlace.NAMES[id], 14, Color.WHITE, 800); l.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE); l.offset_top = -30; l.offset_bottom = -9; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.mouse_filter = MOUSE_FILTER_IGNORE; b.add_child(l); _maps[id] = b
	for q: Array in [["cup", "Заезд", ["Одна трасса", "Кубок: все трассы"], [0, 1]], ["class", "Скорость", Race.CLASS.map(func(e: Array) -> String: return e[0]), [0, 1, 2]], ["all", "Кто едет", ["Только игроки", "Игроки и клоуны, 12 машин"], [1, 12]]]:
		var b := UI.button("", func() -> void: r.set_opt(q[0], q[3][(q[3].find(r.opt[q[0]]) + 1) % q[3].size()]), Color("3a4a80"), 17); m.add_child(b); _opt[q[0]] = [b, q]
	var hh := HBoxContainer.new(); hh.add_theme_constant_override("separation", 8); m.add_child(hh); _go = UI.button("ПОЕХАЛИ!", func() -> void: r.begin(), Color("c8401c"), 24); _go.size_flags_horizontal = SIZE_EXPAND_FILL; hh.add_child(_go); var bk := UI.button("В холл", func() -> void: r.home(), Color("6a3050"), 17); hh.add_child(bk); _opt.back = bk
	_who = UI.label("", 17, Color("d8d0ff"), 600); UI.pin(_who, "b", Vector2(0, 46)); _who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _g.add_child(_who); _hint = UI.label("", 15, Color(1, 1, 1, 0.7), 500); UI.pin(_hint, "b", Vector2(0, 14)); _hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _g.add_child(_hint)
func _turn(i: int, s: int) -> void:
	var p: Array = r.picked.duplicate(); var n := Parts.span(i); p[i] = n.x + posmod(p[i] - n.x + s, n.y - n.x)
	if i == 0 and Parts.BODY[p[0]][0] == "melon": p[1] = 6
	_rd = false; r.pick(p, false); r.repick(); Snd.play("r_bump", -12.0, 1.4); refresh()
func _hud() -> void:
	_speed = ColorRect.new(); _speed.set_anchors_and_offsets_preset(PRESET_FULL_RECT); _speed.mouse_filter = MOUSE_FILTER_IGNORE; _speed.material = Gfx.mat("speed"); _h.add_child(_speed); _webs = WebView.new(); _webs.set_anchors_and_offsets_preset(PRESET_FULL_RECT); _webs.mouse_filter = MOUSE_FILTER_IGNORE; _h.add_child(_webs)
	_place = UI.label("1", 104, UI.GOLD, 900); UI.pin(_place, "br", Vector2(74, 8)); _place.add_theme_constant_override("outline_size", 22); _h.add_child(_place); _suf = UI.label("место", 20, Color.WHITE, 800); UI.pin(_suf, "br", Vector2(18, 30)); _h.add_child(_suf)
	_lapl = UI.label("", 27, Color.WHITE, 850); UI.pin(_lapl, "bl", Vector2(22, 48)); _h.add_child(_lapl); _wisp = UI.label("", 25, Color("8ad0ff"), 850); UI.pin(_wisp, "bl", Vector2(22, 14)); _h.add_child(_wisp); _time = UI.label("", 18, Color(1, 1, 1, 0.8), 600); UI.pin(_time, "tr", Vector2(22, 14)); _h.add_child(_time)
	for i in 2:
		var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", UI.box(Color(0.08, 0.05, 0.2, 0.72), 24 if i == 0 else 16, 4 if i == 0 else 3, UI.GOLD if i == 0 else Color("8a70e0"), 5)); p.custom_minimum_size = Vector2.ONE * (112 if i == 0 else 64); UI.pin(p, "tl", Vector2(22, 70) if i == 0 else Vector2(140, 70)); _h.add_child(p); var t := TextureRect.new(); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; p.add_child(t); _slot.append(t); _box.append(p)
	_cnt = UI.label("", 26, Color.WHITE, 900); UI.pin(_cnt, "tl", Vector2(102, 146)); _h.add_child(_cnt); _feed = VBoxContainer.new(); UI.pin(_feed, "l", Vector2(22, 40)); _feed.mouse_filter = MOUSE_FILTER_IGNORE; _h.add_child(_feed); _mini = MiniMap.new(); _mini.ui = self; UI.pin(_mini, "r", Vector2(18, 0)); _h.add_child(_mini)
	_warn = PanelContainer.new(); _warn.add_theme_stylebox_override("panel", UI.box(Color(0.55, 0.05, 0.08, 0.85), 20, 4, Color("ffd24a"), 5)); _warn.custom_minimum_size = Vector2.ONE * 92; UI.pin(_warn, "b", Vector2(0, 40)); _warn.visible = false; _h.add_child(_warn); _warni = TextureRect.new(); _warni.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _warni.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; _warn.add_child(_warni)
	_ban = UI.label("", 62, Color.WHITE, 900); UI.pin(_ban, "c", Vector2.ZERO); _ban.offset_top = -190; _ban.offset_bottom = -190; _ban.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _h.add_child(_ban); _big = UI.label("", 170, UI.GOLD, 900); UI.pin(_big, "c", Vector2.ZERO); _big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _big.add_theme_constant_override("outline_size", 34); _h.add_child(_big); _tr = UI.label("ТРЮК!", 40, Color("7dffb8"), 900); UI.pin(_tr, "c", Vector2.ZERO); _tr.offset_top = 90; _tr.offset_bottom = 90; _tr.modulate.a = 0.0; _h.add_child(_tr)
	_wrong = UI.label("НЕ ТУДА! РАЗВЕРНИТЕСЬ", 44, Color("ff5a5a"), 900); UI.pin(_wrong, "c", Vector2.ZERO); _wrong.visible = false; _h.add_child(_wrong); _fl = ColorRect.new(); _fl.set_anchors_and_offsets_preset(PRESET_FULL_RECT); _fl.color = Color(1, 1, 1, 0); _fl.mouse_filter = MOUSE_FILTER_IGNORE; _h.add_child(_fl)
func _end() -> void: _board = _panel(_e, "l", Vector2(40, 0), 520.0); _board.add_theme_constant_override("separation", 3)
func load_card() -> void: _load.text = RacePlace.NAMES[r.pub.map] + ("\nЗаезд %d из %d" % [r.pub.n + 1, r.pub.of] if r.pub.of > 1 else ""); _load.visible = true; r.play._flash.move_to_front(); _load.z_index = 5; move_to_front()
func refresh() -> void:
	if not visible: return
	var ph := r.phase; _g.visible = ph in ["garage", "off"]; _h.visible = ph in ["count", "run"]; _e.visible = ph == "end"; _load.visible = ph in ["load", "intro"]; var host := r.multiplayer.is_server()
	if ph == "intro": _load.modulate.a = 1.0
	if _g.visible:
		_title.text = "САННЫЙ ЗАЕЗД" if Parts.sled else "ЗАГРОБНЫЙ ЗАЕЗД"; _yours.text = "Ваши сани" if Parts.sled else "Ваша машина"; _opt.back.text = "В деревню" if Parts.sled else "В холл"; for id: String in _maps: (_maps[id] as Button).visible = id in RacePlace.maps()
		for i in 3: _names[i].text = Parts.ALL[i][r.picked[i]][1]
		var s := Parts.stats(r.picked); for i in 6: _bars[i].v = s[i]
		_mapn.text = RacePlace.NAMES.get(r.pub.get("map", "grave"), ""); for id: String in _maps: (_maps[id] as Button).modulate = Color.WHITE if id == r.pub.get("map", "") or r.opt.cup else Color(0.62, 0.62, 0.7); (_maps[id] as Button).disabled = not host
		for k: String in _opt:
			if k == "back": _opt[k].visible = host; continue
			var q: Array = _opt[k][1]; (_opt[k][0] as Button).text = "%s: %s" % [q[1], q[2][q[3].find(r.opt.get(k, q[3][0]))]]; (_opt[k][0] as Button).disabled = not host
		_go.visible = host; _go.text = "ПОЕХАЛИ!" if Net.players.size() > 1 else "ПОЕХАЛИ С КЛОУНАМИ!"; var rd: Array = r.pub.get("ready", []); _rd = Net.me() in rd; _ready_b.text = "Готов, жду остальных" if _rd else "Готов!"; var n := Net.players.size()
		_who.text = "Готовы: %d из %d" % [rd.size(), n] + ("" if host else ". Заезд начинает хозяин комнаты"); _hint.text = "%s%s газ и тормоз   %s%s руль   %s прыжок, занос и трюк   %s или ЛКМ предмет   %s взгляд назад" % [Settings.key("fwd"), Settings.key("back"), Settings.key("left"), Settings.key("right"), Settings.key("jump"), Settings.key("use"), Settings.key("view")]
	if ph == "end": _results()
func _results() -> void:
	for c in _board.get_children(): c.queue_free()
	var fin: bool = r.pub.get("final", true) and r.pub.of > 1; _board.add_child(UI.label("ИТОГ КУБКА" if fin else "Финиш: " + RacePlace.NAMES[r.pub.map], 28, UI.GOLD, 900)); var l: Array = r.pub.res.duplicate(); if fin: l.sort_custom(func(a: Array, b: Array) -> bool: return a[5] > b[5])
	for i in l.size():
		var q: Array = l[i]; var h := HBoxContainer.new(); _board.add_child(h); var c := UI.GOLD if q[0] == Net.me() else Color.WHITE if q[0] > 0 else Color("b8b0d8"); var a := UI.label(str(i + 1), 21, c, 900); a.custom_minimum_size.x = 36; h.add_child(a); var n := UI.label(q[1], 20, c, 750); n.size_flags_horizontal = SIZE_EXPAND_FILL; n.clip_text = true; h.add_child(n)
		var t := UI.label("%d:%05.2f" % [int(q[3]) / 60, fmod(q[3], 60.0)] if q[3] > 0.0 and not fin else "не доехал" if not fin else "", 17, Color(c, 0.8), 600); t.custom_minimum_size.x = 104; h.add_child(t); if r.pub.of > 1: var p := UI.label("+%d" % q[4] if not fin else str(q[5]), 19, Color("8dffb0"), 800); p.custom_minimum_size.x = 48; h.add_child(p)
		h.modulate.a = 0.0; var w := create_tween(); w.tween_interval(0.08 * (l.size() - i)); w.tween_property(h, "modulate:a", 1.0, 0.2)
	if r.multiplayer.is_server(): _board.add_child(UI.button("Дальше", func() -> void: r.skip_end(), Color("2c9a58"), 20)); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
func banner(t: String, c: Color) -> void: _ban.text = t; _ban.add_theme_color_override("font_color", c); _bw = 2.4
func trick() -> void: _tr.modulate.a = 1.0; _tr.text = ["ТРЮК!", "КРАСОТА!", "ВО ДАЁТ!", "СМЕРТЕЛЬНО!"][randi() % 4]; _tr.scale = Vector2.ONE * 1.5; _tr.pivot_offset = _tr.size / 2
func feed(t: String) -> void:
	var l := UI.label(t, 17, Color.WHITE, 650); _feed.add_child(l); if _feed.get_child_count() > 4: _feed.get_child(0).queue_free()
	var w := l.create_tween(); w.tween_interval(3.5); w.tween_property(l, "modulate:a", 0.0, 0.5); w.tween_callback(l.queue_free)
func webs(sec: float) -> void: _webs.start(sec)
func flash(c: Color) -> void: _fl.color = c
func tick(d: float) -> void:
	_fl.color.a = move_toward(_fl.color.a, 0.0, d * 1.4); _bw -= d; _ban.modulate.a = clampf(_bw * 2.0, 0.0, 1.0); _tr.modulate.a = move_toward(_tr.modulate.a, 0.0, d * 1.3); _tr.scale = _tr.scale.lerp(Vector2.ONE, 1.0 - exp(-10.0 * d))
	if r.phase == "intro": _load.modulate.a = clampf(r.left * 1.2 - 0.6, 0.0, 1.0)
	if not _h.visible: return
	var k := r.my
	if r.phase == "count": var c := ceili(r.left); _big.text = str(c) if c <= 3 and c > 0 else ""; _big.modulate.a = 1.0; _big.pivot_offset = _big.size / 2; _big.scale = Vector2.ONE * (0.8 + 0.6 * fposmod(r.left, 1.0))
	else: _big.text = "ЖМИ!" if r.clock < 1.0 else ""; _big.modulate.a = clampf(2.0 - r.clock * 2.0, 0.0, 1.0)
	_mini.queue_redraw(); _time.text = "%d:%05.2f" % [int(r.clock) / 60, fmod(r.clock, 60.0)]; if r.pub.has("last") and r.phase == "run": _time.text += "\nлидер уже на финише"
	_place.visible = k != null; _suf.visible = k != null; for b in _box: b.visible = k != null
	if k == null: _lapl.text = "Вы смотрите заезд, в следующем поедете сами"; return
	_place.text = str(k.rank); _pw = maxf(0.0, _pw - d * 3.0); if _was != k.rank: _pw = 1.0; _was = k.rank
	_place.pivot_offset = _place.size / 2; _place.scale = Vector2.ONE * (1.0 + 0.35 * _pw); _place.add_theme_color_override("font_color", [UI.GOLD, Color("d8e0f0"), Color("e09a5a")][k.rank - 1] if k.rank < 4 else Color("b8a8e8")); _lapl.text = "Круг %d/%d" % [clampi(k.lap, 1, r.place.track.laps), r.place.track.laps]; _wisp.text = "Огоньки %d" % k.wisps + ("  (предел)" if k.wisps == 10 else "")
	if k.wisps < _wn: _wl = 1.0   # потеряли: счётчик вздрагивает красным
	_wn = k.wisps; _wl = maxf(0.0, _wl - d * 1.2); _wisp.modulate = Color.WHITE.lerp(Color(2.0, 0.5, 0.5), _wl); _wisp.pivot_offset = _wisp.size / 2; _wisp.scale = Vector2.ONE * (1.0 + 0.4 * _wl)
	var th: Array = r.items.threat(k) if not k.done else []; _warn.visible = th.size() > 0   # сзади или сверху что-то летит
	if th: _warni.texture = icon("it_" + th[0]); var hz: float = lerpf(9.0, 2.5, clampf(th[1] / 40.0, 0.0, 1.0)); _warnt += d * hz; _warn.pivot_offset = _warn.size / 2; _warn.scale = Vector2.ONE * (1.0 + 0.16 * absf(sin(_warnt * PI))); if _warnt >= 1.0: _warnt = 0.0; Snd.play("r_beep", -15.0, 1.6)
	_wrong.visible = k.wrong > 1.0 and fmod(k.wrong, 0.6) < 0.4 and not k.done
	_roll += d * 14.0; var keys := RaceItems.DB.keys()
	if k.slots.is_empty(): _slot[0].texture = null; _cnt.text = ""
	elif k.rollt > 0.0: _slot[0].texture = icon("it_" + keys[int(_roll) % keys.size()]); _cnt.text = ""
	else:
		var tx := icon("it_" + k.slots[0][0]); if _slot[0].texture != tx: _slot[0].texture = tx; Snd.play("r_get", -5.0)
		_cnt.text = "x%d" % k.slots[0][1] if k.slots[0][1] > 1 else ""
	_slot[1].texture = icon("it_" + k.slots[1][0]) if k.slots.size() > 1 else null; _fast = lerpf(_fast, 1.0 if k.boost > 0.0 or k.pull > 0.0 else 0.35 if k.draft > 0.5 else 0.0, 1.0 - exp(-8.0 * d)); _speed.visible = _fast > 0.02; (_speed.material as ShaderMaterial).set_shader_parameter("amount", _fast)
class StatBar extends Control:
	var v := 3.0
	var _s := 0.0
	func _init() -> void: custom_minimum_size = Vector2(170, 15); size_flags_vertical = SIZE_SHRINK_CENTER; mouse_filter = MOUSE_FILTER_IGNORE
	func _process(d: float) -> void: _s = lerpf(_s, v, 1.0 - exp(-9.0 * d)); queue_redraw()
	func _draw() -> void:
		for i in 6: var x := i * 28.5; draw_rect(Rect2(x, 0, 26, 13), Color(1, 1, 1, 0.12)); var u := clampf(_s - i, 0.0, 1.0); draw_rect(Rect2(x, 0, 26 * u, 13), Color("ffc94a").lerp(Color("ff5a7a"), i / 6.0))
class MiniMap extends Control:
	var ui: RaceUI
	var _id := ""
	var _p: Array[PackedVector2Array] = []
	var _k := 1.0
	var _o := Vector2.ZERO
	func _init() -> void: custom_minimum_size = Vector2(230, 230); mouse_filter = MOUSE_FILTER_IGNORE
	func f(p: Vector3) -> Vector2: return (Vector2(p.x, p.z) - _o) * _k + Vector2(115, 115)
	func _draw() -> void:
		var pl := ui.r.place; if pl == null or pl.track == null: return
		if _id != pl.map:
			_id = pl.map; var a := Vector2(1e9, 1e9); var b := -a; for q in pl.track.ways[0].P: a = a.min(Vector2(q.x, q.z)); b = b.max(Vector2(q.x, q.z))
			_o = (a + b) / 2; _k = 205.0 / maxf(b.x - a.x, b.y - a.y); _p.clear()
			for w in pl.track.ways:
				var l := PackedVector2Array()
				for i in range(0, w.n, 3):
					if l.is_empty() or l[-1].distance_to(f(w.P[i])) > 3.5: l.append(f(w.P[i]))
				if w.closed: l.append(l[0])
				_p.append(l)
		for i in range(_p.size() - 1, -1, -1): draw_polyline(_p[i], Color(0.04, 0.02, 0.1, 0.85), 11.0 if i == 0 else 8.0)
		for i in range(_p.size() - 1, -1, -1): draw_polyline(_p[i], Color(1, 1, 1, 0.92) if i == 0 else Color(0.6, 1.0, 0.75, 0.8), 6.0 if i == 0 else 3.5)
		var st := pl.track.spot(0, 0.0); draw_line(f(st.p + st.r * 9.0), f(st.p - st.r * 9.0), Color("ff4a5a"), 4.0)
		var o := ui.r.order(); o.reverse()
		for k: Kart in o: var me := k == ui.r.my; draw_circle(f(k.position), 9.0 if me else 6.0, UI.INK); draw_circle(f(k.position), 7.0 if me else 4.5, UI.GOLD if me else ClownRider.tint(k.kind))
class WebView extends Control:   # паутина на экране
	var t := 0.0
	var l: Array = []
	func start(s: float) -> void: t = s; l = []; for i in 6: l.append([Vector2(randf_range(0.12, 0.88), randf_range(0.12, 0.8)), randf_range(0.16, 0.30), randf() * TAU])
	func _process(d: float) -> void:
		if t > 0.0: t -= d; queue_redraw()
	func _draw() -> void:
		if t <= 0.0: return
		var a := clampf(t, 0.0, 1.0)
		for q: Array in l:
			var c: Vector2 = q[0] * size + Vector2(0, (1.0 - a) * 90.0); var rr: float = q[1] * size.y * 1.3; var pr := PackedVector2Array()
			for j in 11: var an: float = q[2] + j * TAU / 11; draw_line(c, c + Vector2.from_angle(an) * rr * (0.9 + 0.2 * sin(j * 5.0)), Color(0.95, 0.97, 1.0, 0.9 * a), 4.0, true)
			for z in 6:
				pr.clear(); var rz := rr * (z + 1) / 6.5
				for j in 45: var an: float = q[2] + j * TAU / 44; pr.append(c + Vector2.from_angle(an) * rz * (0.88 + 0.12 * absf(cos((an - q[2]) * 5.5))))
				draw_polyline(pr, Color(0.95, 0.97, 1.0, 0.8 * a), 3.0, true)
			draw_circle(c, rr * 0.75, Color(0.9, 0.93, 1.0, 0.28 * a))
