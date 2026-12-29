class_name DuelUI extends Control
# экран «Дуэли»: полосы, счёт, прицел, арсенал, итоги
var d: Duel
var panel := true
var _hud: Control
var _big: Control
var _red: ColorRect
var _sig := ""
var _pops: Array = []
var _feed: Array = []
var _show := {}              # плавные полосы: id -> [здоровье, след, силы]
var _no := 0.0
var _word: Array = ["", 0.0, Color.WHITE]
var _mark := 0.0
var _faces := {}
var _cnt := 99
var _splats: Array = []
func splat() -> void: for i in 4: _splats.append([Vector2(randf_range(0.2, 0.8), randf_range(0.2, 0.75)), randf_range(0.05, 0.12), 3.2, randf() * 99.0])
func cut(id: int, by: int, part: String) -> void:
	var me := Net.me(); var w := d.wpn(id); if id != me and by != me: return
	var n: String = {"r": "лапу", "l": "лапу", "p": "ногу", "q": "ногу", "h": "голову", "t": "хвост", "e": "ухо", "f": "ухо"}[part]
	if id == me: say("Вам отрезали %s. %s" % [n, "Остались одни пинки" if not d.has_blade(me) and not d.has_gun(me) else "Оружие в другой лапе" if part in ["r", "l"] and w != "pistol" else "Остался кинжал" if part == "l" else "Остался пистолет" if part == "r" else "Теперь только прыжками" if d.legs(me) == 1 and part in ["p", "q"] else "Теперь только ползком" if d.legs(me) == 0 else "Обидно, но терпимо"], Color("ffb0a0"), 2.2)
	else: say("Отрезали %s!" % n, Color("fff0d0"), 1.2)
class Pic extends SubViewportContainer:   # оружие в рамке
	static func make(w: String, z: Vector2) -> Pic:
		var f := Pic.new(); f.custom_minimum_size = z; f.stretch = true; f.mouse_filter = Control.MOUSE_FILTER_IGNORE; var v := SubViewport.new(); v.own_world_3d = true; v.transparent_bg = true; v.msaa_3d = Viewport.MSAA_4X; v.size = Vector2i(z); f.add_child(v)
		var put := func(n: String, p: Vector3, r: Vector3, s := 1.0) -> void: var m := Kit.kart("c_" + n); m.position = p; m.rotation = r; m.scale = Vector3.ONE * s; v.add_child(m)
		match w:
			"sword": put.call("dsword", Vector3(-0.32, -0.20, 0), Vector3(0, 0, -0.98), 1.0)
			"spear": put.call("dspear", Vector3(-0.27, -0.17, 0), Vector3(0, 0, -0.98), 0.62)
			"rifle": put.call("drifle", Vector3(-0.10, 0.03, 0), Vector3(0, 0, -PI / 2), 0.92)
			"great": put.call("dgreat", Vector3(-0.38, -0.24, 0), Vector3(0, 0, -0.98), 0.76)
			"shield": put.call("dsword", Vector3(-0.36, -0.22, -0.1), Vector3(0, 0, -0.98), 1.0); put.call("dshield", Vector3(0.05, 0, 0.12), Vector3(0, PI - 0.35, 0), 0.86)
			"hammer": put.call("dhammer", Vector3(-0.27, -0.16, 0), Vector3(0, 0, -0.98), 0.62)
			"axes": put.call("daxe", Vector3(-0.17, -0.22, 0), Vector3(0, 0, -0.62), 1.0); put.call("daxe", Vector3(0.17, -0.22, -0.1), Vector3(0, 0, 0.62), 1.0)
			"bow": put.call("dbow", Vector3(-0.03, 0.04, 0), Vector3(0, -PI / 2, -1.0), 0.72); put.call("darrow", Vector3(-0.24, -0.16, 0.1), Vector3(0, 0, -0.98), 0.80)
			"shotgun": put.call("dshotgun", Vector3(-0.16, 0.02, 0), Vector3(0, 0, -PI / 2), 1.15)
			"staff": put.call("dstaff", Vector3(-0.10, -0.07, 0), Vector3(0, 0, -0.98), 0.50); put.call("dskull", Vector3(-0.10, -0.07, 0) + Vector3(0.862 * 0.5 * sin(0.98), 0.862 * 0.5 * cos(0.98), 0), Vector3(0, PI, 0), 0.55)
			"pistol": put.call("dpistol", Vector3(-0.20, 0.05, 0), Vector3(0, 0, -PI / 2), 1.2); put.call("ddagger", Vector3(-0.22, -0.20, 0), Vector3(0, 0, -1.35), 1.25)
		var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = 0.72; c.position = Vector3(0, 0, 2); v.add_child(c)
		for q: Array in [[Vector3(-0.7, 0.6, 0), Color("ffe8c8"), 1.8], [Vector3(-0.2, -2.4, 0), Color("8a90ff"), 1.0]]: var l := DirectionalLight3D.new(); l.rotation = q[0]; l.light_color = q[1]; l.light_energy = q[2]; v.add_child(l)
		var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(0, 0, 0, 0); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color("8a86a8"); e.environment.ambient_light_energy = 0.9; v.add_child(e); return f
	var _n := 0
	func _process(_d: float) -> void: _n += 1; if _n > 6: (get_child(0) as SubViewport).render_target_update_mode = SubViewport.UPDATE_DISABLED; set_process(false)
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE; _hud = _layer(); _hud.draw.connect(_paint); _big = _layer(); _red = ColorRect.new(); _red.color = Color(0.7, 0.02, 0, 0); _red.set_anchors_preset(Control.PRESET_FULL_RECT); _red.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_red); visible = false
func _layer() -> Control: var c := Control.new(); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(c); return c
func busy() -> bool: return d.here() and (panel or d.phase == "over")
func no() -> void: _no = 0.35; Snd.play("no", -14.0, 1.6)
func say(t: String, c := UI.GOLD, sec := 0.9) -> void: _word = [t, sec, c]
func pop(p: Vector3, kind: String, n: int, mine: bool) -> void:
	var t: String = {"parry": "Парировал!", "break": "Блок сломан", "burn": str(n)}.get(kind, ("в голову " if kind == "head" else "") + str(n)); if kind in ["parry", "break"] or n > 0: _pops.append([p + Vector3(randf_range(-0.2, 0.2), 0, 0), t, 0.0, {"parry": Color("ffe9a0"), "break": Color("ff9a50"), "crit": Color("ffcf40"), "burn": Color("6affa8")}.get(kind, Color.WHITE if mine else Color(1, 1, 1, 0.6)), 1.5 if kind in ["crit", "parry", "break"] else 1.0])
func blow(a: int, b: int, kind: String, _n: int) -> void:
	var me := Net.me()
	if b == me and kind in ["hit", "heavy", "crit", "head", "shot", "kick", "burn", "boom"]: _red.color.a = 0.2 if kind in ["heavy", "crit"] else 0.11; create_tween().tween_property(_red, "color:a", 0.0, 0.5)
	if a == me and kind in ["hit", "heavy", "crit", "head", "shot", "kick", "boom"]: _mark = 0.18
	if kind == "parry" and b == me: say("Отлично! Бейте в ответ", Color("ffe9a0"))
	elif kind == "bend" and b == me: say("Пуля отбита", Color("ffe9a0"))
	elif kind == "parry" and a == me: say("Вас парировали", Color("ff9a80"))
	elif kind == "break" and b == me: say("Блок сломан", Color("ff7a5a"))
	elif kind == "break" and a == me: say("Открыт! Бейте", Color("ffe9a0"))
	elif kind == "dodge" and b == me: say("Уклонились", Color("a8ffd0"), 0.5)
func feed(id: int, by: int) -> void: _feed.push_front([by, id, 6.0]); if _feed.size() > 5: _feed.resize(5)
func _clean(c: Node) -> void: for q in c.get_children(): c.remove_child(q); q.queue_free()
func refresh(force := false) -> void:
	visible = d.here(); if not visible: return
	var sig := d.phase + str(panel) + str(d.pub.get("round", 0)) + (str(d.pub.get("opt")) + str(d.pub.get("came")) + str(Net.players.size()) if d.phase == "wait" else ""); if sig == _sig and not force: return
	if d.phase != "wait" and _sig.begins_with("wait"): panel = false; sig = d.phase + "false" + str(d.pub.get("round", 0))
	if d.phase == "wait" and _sig != "" and not _sig.begins_with("wait"): panel = true
	_sig = sig; _clean(_big)
	if d.phase == "over": _over()
	elif panel: _arsenal()
	if d.phase in ["wait", "pick"]: _pops.clear(); _feed.clear(); _show.clear()
func _card(w: float, c := Color("7a5a30")) -> VBoxContainer:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", UI.box(Color(0.075, 0.05, 0.085, 0.94), 22, 3, c, 20)); p.custom_minimum_size.x = w; UI.pin(p, "c"); _big.add_child(p); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 9); p.add_child(v); return v
func _line(v: Node, t: String, z := 18, c := Color.WHITE, w := 600) -> Label:
	var l := UI.label(t, z, c, w); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(l); return l
func _tile(on: bool, f: Callable, z: Vector2) -> Button:   # плитка выбора
	var b := Button.new(); b.custom_minimum_size = z; b.focus_mode = Control.FOCUS_NONE; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for st in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(st, UI.box(Color("5a3420") if on else Color("2a2030") if st == "normal" else Color("3a2c40"), 14, 3 if on else 2, UI.GOLD if on else Color("4a3c50"), 8))
	b.pressed.connect(func() -> void: Snd.play("click", -8.0); f.call()); return b
func _in(b: Button) -> VBoxContainer: var v := VBoxContainer.new(); v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8); v.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_theme_constant_override("separation", 2); b.add_child(v); return v
func _opt(k: String, x: int) -> String: return ArenaMaps.NAMES[x] if k == "map" else Duel.MODES[x] if k == "mode" else ("без ботов" if x == 0 else "%d" % x) if k == "fill" else str(Duel.points(int(d.pub.opt.mode), x)) + (" с" if int(d.pub.opt.mode) == 4 else "")
func _arsenal() -> void:
	var v := _card(1130); _line(v, "Дуэль чемпионов" if d.phase == "wait" else "Арсенал", 32, Color("ffcf70"), 900)
	if d.phase != "wait": _line(v, "Новое снаряжение наденете перед следующим выходом", 15, Color(1, 1, 1, 0.7))
	var r := GridContainer.new(); r.columns = 6; r.add_theme_constant_override("h_separation", 8); r.add_theme_constant_override("v_separation", 8); v.add_child(r)
	for w: String in Moves.SETS:
		var b := _tile(d.kit[0] == w, func() -> void: d.choose([w, d.kit[1], d.kit[2]]), Vector2(177, 152)); r.add_child(b); var q := _in(b); var c := CenterContainer.new(); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; q.add_child(c); c.add_child(Pic.make(w, Vector2(150, 58))); _line(q, Moves.NAMES[w], 16, UI.GOLD if d.kit[0] == w else Color.WHITE, 800).mouse_filter = Control.MOUSE_FILTER_IGNORE; _line(q, Moves.ABOUT[w], 11, Color(1, 1, 1, 0.75), 500).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r2 := HBoxContainer.new(); r2.add_theme_constant_override("separation", 10); v.add_child(r2)
	for i in 3: var b := _tile(d.kit[1] == i, func() -> void: d.choose([d.kit[0], i, d.kit[2]]), Vector2(140, 82)); r2.add_child(b); var q := _in(b); _line(q, Moves.ARMOR[i] + " броня", 15, UI.GOLD if d.kit[1] == i else Color.WHITE, 800).mouse_filter = Control.MOUSE_FILTER_IGNORE; _line(q, Moves.ARM_ABOUT[i], 11, Color(1, 1, 1, 0.7), 500).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k: String in Moves.TRICKS: var b := _tile(d.kit[2] == k, func() -> void: d.choose([d.kit[0], d.kit[1], k]), Vector2(140, 82)); r2.add_child(b); var q := _in(b); _line(q, Moves.TRICK[k], 15, UI.GOLD if d.kit[2] == k else Color.WHITE, 800).mouse_filter = Control.MOUSE_FILTER_IGNORE; _line(q, Moves.TRICK_ABOUT[k], 11, Color(1, 1, 1, 0.7), 500).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var K := func(k: String) -> String: return Settings.key(k)
	if d.kit[0] in Moves.GUN: _line(v, "%s стрелять%s     %s прицелиться, так точнее     %s перезарядка     %s %s\n%s кувырок     %s шаг     %s особый приём     %s держать взгляд, СКМ следующий" % [K.call("hit"), ", держать: очередь" if d.kit[0] == "rifle" else "", K.call("block"), K.call("report"), K.call("sab"), "удар прикладом" if d.kit[0] == "rifle" else "удар кинжалом", K.call("jump"), K.call("duck"), K.call("use"), K.call("map")], 14, Color("d8c8ff"), 600)
	else: _line(v, "%s удар, держать: сильный     %s блок, вовремя: парирование     %s кувырок     %s шаг\n%s пинок ломает блок     %s особый приём     %s держать взгляд, СКМ следующий" % [K.call("hit"), K.call("block"), K.call("jump"), K.call("duck"), K.call("sab"), K.call("use"), K.call("map")], 14, Color("d8c8ff"), 600)
	if d.phase == "wait" and Net.is_host():
		var o: Dictionary = d.pub.get("opt", d.opt); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); v.add_child(h)
		for a: Array in Duel.OPTS:
			var c := VBoxContainer.new(); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(c); _line(c, a[1], 14, Color(1, 1, 1, 0.7)); var e := HBoxContainer.new(); c.add_child(e); var i: int = maxi(0, a[2].find(int(o[a[0]]))); var n: int = a[2].size()
			e.add_child(UI.button("‹", func() -> void: d.set_opt(a[0], a[2][posmod(i - 1, n)]), Color("5a3a28"), 15)); var t := UI.label(_opt(a[0], int(o[a[0]])), 17, UI.GOLD, 750); t.size_flags_horizontal = Control.SIZE_EXPAND_FILL; t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; e.add_child(t); e.add_child(UI.button("›", func() -> void: d.set_opt(a[0], a[2][posmod(i + 1, n)]), Color("5a3a28"), 15))
		_line(v, ["Двое на песке, остальные на трибунах с помидорами. Победитель остаётся, проигравший идёт в конец очереди.", "Все против всех, упавшие возвращаются через четыре секунды.", "Две команды поровну, раунд до последнего на ногах.", "Все против всех. За каждую победу дают новое оружие, последним достаётся меч.", "Стойте в круге посередине одни: каждая секунда идёт в счёт.", "Все против всех, жизнь одна. Огненное кольцо сжимается, раунд берёт последний на ногах."][int(o.mode)] + " " + ArenaMaps.ABOUT[int(o.get("map", 0))] + ("" if maxi(Net.players.size(), int(o.fill)) > 1 else " Нужен соперник: позовите друга или добавьте бота."), 14, Color("a8ffc4"))
	elif d.phase == "wait": _line(v, "Бой начнёт хозяин комнаты.", 15, Color("a8ffc4"))
	var e2 := HBoxContainer.new(); e2.add_theme_constant_override("separation", 10); v.add_child(e2)
	if d.phase == "wait" and Net.is_host(): var s := UI.button("Открыть ворота" if d.enough() else "Нужен соперник" if d.ready_all() else "Ждём остальных", d.start, Color("b8421f"), 22); s.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.disabled = not d.enough(); e2.add_child(s)
	var z := UI.button("Размяться" if d.phase == "wait" else "Закрыть", func() -> void: panel = false; refresh(true), Color("3a4a80"), 18); z.size_flags_horizontal = Control.SIZE_EXPAND_FILL; e2.add_child(z)
	if d.phase == "wait" and Net.is_host(): e2.add_child(UI.button("В холл", func() -> void: d.play.move_all("hall"), Color("4a4460"), 18))
func _over() -> void:
	var F: Dictionary = d.pub.final; var m := int(d.pub.opt.mode); var v := _card(820, UI.GOLD); _line(v, ("Победили красные" if F.win == 0 else "Победили синие") if m == 2 else "Чемпион: %s" % d.who(F.win)[0], 38, Duel.SHIRT[F.win].lightened(0.3) if m == 2 else UI.GOLD, 900)
	if m == 2: _line(v, "%d : %d" % [d.pub.ts[0], d.pub.ts[1]], 26, Color.WHITE, 800)
	else: var c := CenterContainer.new(); v.add_child(c); c.add_child(DecoyUI.Face.make(d.who(F.win)[1], 170))
	var g := GridContainer.new(); g.columns = 4; g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 8); v.add_child(g); var i := 0
	var par := 0; var dm := 0; for id: int in F.order: par = maxi(par, F.stat[id].parry); dm = maxi(dm, F.stat[id].dmg)
	for id: int in F.order:
		var q: Dictionary = F.stat[id]; var b := PanelContainer.new(); b.custom_minimum_size = Vector2(188, 0); b.add_theme_stylebox_override("panel", UI.box(Color("3a2a16") if i == 0 and m != 2 else Color("241c2c"), 12, 2, Duel.SHIRT[d.team(id)] if m == 2 else UI.GOLD if i == 0 else Color("4a3c50"), 6)); g.add_child(b); var h := HBoxContainer.new(); b.add_child(h); h.add_child(DecoyUI.Face.make(d.who(id)[1], 54)); var t := VBoxContainer.new(); t.add_theme_constant_override("separation", -2); h.add_child(t); i += 1
		var nm := UI.label(d.who(id)[0], 16, Color.WHITE, 750); nm.clip_text = true; nm.custom_minimum_size.x = 112; t.add_child(nm); t.add_child(UI.label("побед %d, урон %d" % [d.pub.score[id] if m != 2 else q.kill, q.dmg], 13, Color(1, 1, 1, 0.8)))
		var md := "железная лапа" if q.parry == par and par > 0 else "самый злой" if q.dmg == dm and dm > 0 else ""; if q.parry or md: t.add_child(UI.label(md if md else "парирований %d" % q.parry, 12, Color("ffd890") if md else Color(1, 1, 1, 0.55)))
	var e := HBoxContainer.new(); e.add_theme_constant_override("separation", 10); v.add_child(e)
	if Net.is_host():
		for q: Array in [["Ещё раз", d.start, Color("b8421f")], ["Сменить правила", d.opening, Color("3a4a80")], ["В холл", func() -> void: d.play.move_all("hall"), Color("4a4460")]]: var b := UI.button(q[0], q[1], q[2], 20); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; e.add_child(b)
	else: _line(v, "Хозяин решает, играть ли ещё.", 16, Color(1, 1, 1, 0.7))
# ---------- поверх боя ----------
func _process(dt: float) -> void:
	if not visible or not d.on(): return
	_no = maxf(0.0, _no - dt); _word[1] -= dt; _mark = maxf(0.0, _mark - dt); for q: Array in _pops: q[2] += dt
	for q: Array in _splats: q[2] -= dt
	_splats = _splats.filter(func(q: Array) -> bool: return q[2] > 0.0)
	_pops = _pops.filter(func(q: Array) -> bool: return q[2] < 0.9); for q: Array in _feed: q[2] -= dt
	_feed = _feed.filter(func(q: Array) -> bool: return q[2] > 0.0)
	for id: int in d.vit:
		var v: Array = d.vit[id]; if not id in _show: _show[id] = [v[0], v[0], v[1]]
		var s: Array = _show[id]; s[0] = lerpf(s[0], v[0], 1.0 - exp(-18.0 * dt)); s[1] = maxf(s[0], move_toward(s[1], s[0], dt * 28.0)) if s[1] >= s[0] else s[0]; s[2] = lerpf(s[2], v[1], 1.0 - exp(-14.0 * dt))
	if d.phase == "pick":
		var c := ceili(d.left); if c != _cnt and c <= 3 and c > 0: say(str(c), UI.GOLD, 0.95); Snd.play("clock", -4.0)
		_cnt = c
	elif _cnt != 99: _cnt = 99; if d.phase == "fight": say("Бой!", Color("ff8a50"), 1.0)
	_hud.queue_redraw()
func _bar(r: Rect2, v: float, ghost: float, c: Color, back := false) -> void:
	_hud.draw_style_box(UI.box(Color(0.05, 0.02, 0.05, 0.78), int(r.size.y / 2.6), 0, Color.WHITE, 0), r.grow(3)); var f := func(k: float, col: Color) -> void: var w := r.size.x * clampf(k, 0.0, 1.0); if w > 3.0: _hud.draw_style_box(UI.box(col, int(minf(r.size.y / 3.0, w / 2)), 0, Color.WHITE, 0), Rect2(r.position + Vector2(r.size.x - w if back else 0.0, 0), Vector2(w, r.size.y)))
	if ghost > v: f.call(ghost, Color(1, 0.9, 0.7, 0.8))
	f.call(v, c); f.call(v, Color(1, 1, 1, 0.0))
func _txt(p: Vector2, t: String, z: int, c := Color.WHITE, al := 0, w := 750) -> void:   # al: 0 слева, 1 по центру, 2 справа
	var f: Font = _fonts[w] if w in _fonts else UI.bold(w); _fonts[w] = f; var l: float = f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x; p.x -= l * [0.0, 0.5, 1.0][al]; _hud.draw_string_outline(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, z, maxi(5, z / 4), Color(0.05, 0.02, 0.08, 0.8 * c.a)); _hud.draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, z, c)
var _fonts := {}
func _hp(id: int) -> Array: return _show.get(id, [100.0, 100.0, 100.0])
func _paint() -> void:
	if not d.here() or d.phase == "over" or panel: return
	var Z := _hud.size; var me := Net.me(); var ph := d.phase; var r := d.rig(me); var m := int(d.pub.opt.mode); var run := ph in ["pick", "fight", "end"]
	if r and (ph == "wait" or d.fit(me)) and not d.dead(me):   # мои силы
		var w := 380.0; var o := Vector2(Z.x / 2 - w / 2, Z.y - 74); var s := _hp(me); if ph != "wait": _bar(Rect2(o, Vector2(w, 18)), s[0] / 100.0, s[1] / 100.0, Color("e03a3a").lerp(Color("ff7a40"), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012)) if s[0] < 28.0 else Color("d83434"))
		_bar(Rect2(o + Vector2(0, 26), Vector2(w, 10)), s[2] / 100.0, 0.0, Color("ff6a50") if _no > 0.0 and fmod(_no, 0.12) > 0.06 else Color("6adf6a"))
		var k := d.r_trick(); var c := Vector2(o.x + w + 44, o.y + 16); var u: float = 1.0 - d.cool / Moves.TRICK_COOL; _hud.draw_circle(c, 25, Color(0.05, 0.02, 0.05, 0.75)); _hud.draw_arc(c, 23, -PI / 2, -PI / 2 + TAU * u, 40, UI.GOLD if u >= 1.0 else Color(0.8, 0.7, 0.5, 0.7), 5.0, true); _txt(c + Vector2(0, 7), Settings.key("use") if u >= 1.0 else str(ceili(d.cool)), 20, Color.WHITE if u >= 1.0 else Color(1, 1, 1, 0.6), 1, 850); _txt(c + Vector2(34, 6), Moves.TRICK[k], 15, Color(1, 1, 1, 0.8))
		var tip := ""; if d.has_gun(me): tip = "%s стрелять     %s прицел     %s перезарядка     %s %s" % [Settings.key("hit"), Settings.key("block"), Settings.key("report"), Settings.key("sab"), {"pistol": "кинжал", "staff": "ударить посохом", "bow": "пинок"}.get(r.w, "приклад")]
		if r and r.w == "bow" and d.has_gun(me): tip = "%s держать: натянуть, отпустить: выстрел     %s взять ещё стрел     %s пинок" % [Settings.key("hit"), Settings.key("report"), Settings.key("sab")]
		elif r and r.w == "axes" and d.has_blade(me): tip = "%s удар, держать: сильный     %s блок     %s кувырок     %s метнуть топор" % [Settings.key("hit"), Settings.key("block"), Settings.key("jump"), Settings.key("sab")]
		elif d.has_blade(me) and not d.has_gun(me): tip = "%s удар, держать: сильный     %s блок     %s кувырок     %s пинок" % [Settings.key("hit"), Settings.key("block"), Settings.key("jump"), Settings.key("sab")]
		if tip != "" and (ph == "wait" or d.tm < 14.0): _txt(Vector2(Z.x / 2, o.y - 16), tip, 17, Color(1, 0.96, 0.86, 0.95), 1)
		if d.has_gun(me):
			if Moves.GUN[r.w].auto: _txt(Vector2(o.x - 30, o.y + 28), str(d.ammo), 34, Color("f0b860") if d.ammo > 6 else Color("ff7a5a"), 2, 850); _txt(Vector2(o.x - 26, o.y + 28), "/%d" % d.mag(), 15, Color(1, 1, 1, 0.6))
			else: for i in d.mag(): _hud.draw_style_box(UI.box(Color("f0b860") if i < d.ammo else Color(1, 1, 1, 0.16), 4, 0, Color.WHITE, 0), Rect2(o.x - 22 - (d.mag() - i) * minf(15.0, 200.0 / d.mag()), o.y + 4, minf(9.0, 130.0 / d.mag()), 24))
			if r.move == "reload": _txt(Vector2(o.x - 128, o.y - 10), "перезарядка", 13, UI.GOLD, 1)
			if r.move != "reload":
				var q := Z / 2; var gp := 7.0 if d._up.get(me, false) else 14.0; for a in 4: var n := Vector2.from_angle(a * PI / 2); _hud.draw_line(q + n * gp, q + n * (gp + 9), Color(0.05, 0.02, 0.05, 0.6), 5.0, true); _hud.draw_line(q + n * gp, q + n * (gp + 9), Color(1, 0.95, 0.8, 0.95), 3.0, true)
				_hud.draw_circle(q, 2.2, Color(1, 0.5, 0.3))
	elif run and not d.fit(me): _txt(Vector2(Z.x / 2, Z.y - 52), "%s  бросить помидор     %s  другой боец     %s  арсенал" % [Settings.key("hit"), Settings.key("map"), Settings.key("drop")], 18, Color(1, 1, 1, 0.85), 1)
	if ph == "wait": _txt(Vector2(Z.x / 2, 46), "Разминка. %s  %s" % [Settings.key("drop"), "арсенал и начало боя" if Net.is_host() else "арсенал, бой начнёт хозяин"], 20, UI.GOLD, 1)
	if run: _top(Z, m)
	var cam := get_viewport().get_camera_3d(); var z := Z / get_viewport().get_visible_rect().size
	if cam:
		for id: int in d.folk:
			var p := d.body(id); if p == null or id == me or not d.live(id) or not run: continue
			var h := p.position + Vector3(0, 1.32, 0); var l := cam.global_position.distance_to(h); if cam.is_position_behind(h) or l > 26.0 or l < 0.6: continue
			var s := cam.unproject_position(h) * z; var foe := d.foes(me, id) or not d.fit(me); if (m or not d.fit(me)) and (l < 9.0 or id == d.tgt or not d.fit(me) or m == 2): _txt(s + Vector2(0, -8), d.who(id)[0], 13, Color("ffb0a0") if foe and m != 2 else Duel.SHIRT[d.team(id)].lightened(0.45) if m == 2 else Color.WHITE, 1)
			if m: _bar(Rect2(s + Vector2(-34, 0), Vector2(68, 7)), _hp(id)[0] / 100.0, _hp(id)[1] / 100.0, Duel.SHIRT[d.team(id)] if m == 2 else Color("e04a3a"))
		if d.tgt and d.body(d.tgt) and not (r and r.aim): var q := d.body(d.tgt).position + Vector3(0, 0.52, 0); if not cam.is_position_behind(q): var s := cam.unproject_position(q) * z; _hud.draw_circle(s, 6.0, Color(0, 0, 0, 0.4)); _hud.draw_circle(s, 4.0, Color(1, 0.95, 0.85, 0.95))
		for q: Array in _pops:
			if cam.is_position_behind(q[0]): continue
			var u: float = q[2] / 0.9; var s := cam.unproject_position(q[0]) * z + Vector2(0, -46.0 * (1.0 - pow(1.0 - u, 2.0))); _txt(s, q[1], int(19 * q[4] * (1.0 + 0.4 * maxf(0.0, 1.0 - u * 6.0))), Color(q[3], q[3].a * (1.0 - smoothstep(0.6, 1.0, u))), 1, 850)
	for q: Array in _splats: var z2 := Vector2(q[0].x * Z.x, q[0].y * Z.y + (3.2 - q[2]) * 26.0); var al := clampf(q[2], 0.0, 1.0) * 0.86; for i in 9: var u: Vector2 = Vector2.from_angle(q[3] + i * 0.7) * q[1] * Z.y * (0.55 + 0.4 * sin(q[3] * i)); _hud.draw_circle(z2 + u, q[1] * Z.y * (0.30 + 0.25 * absf(cos(q[3] + i * 2.0))), Color(0.78, 0.07, 0.03, al))
	if _mark > 0.0: var o := Z / 2; for a in 4: var u := Vector2.from_angle(PI / 4 + a * PI / 2); _hud.draw_line(o + u * 9, o + u * 19, Color(1, 0.95, 0.85, _mark * 5.0), 3.0, true)
	for i in _feed.size(): var q: Array = _feed[i]; var a := clampf(q[2], 0.0, 1.0); _txt(Vector2(Z.x - 24, 96 + i * 24), "%s  ⚔  %s" % [d.who(q[0])[0], d.who(q[1])[0]] if q[0] else "%s: сам виноват" % d.who(q[1])[0], 16, Color(1, 0.9, 0.8, a), 2)
	if _word[1] > 0.0: var big: bool = _word[0].length() < 5; _txt(Vector2(Z.x / 2, Z.y * (0.36 if big else 0.70)), _word[0], 84 if big else 25, Color(_word[2], clampf(_word[1] * 4.0, 0.0, 1.0)), 1, 900)
	if ph == "end": _result(Z, m)
	elif ph == "pick" and _cnt > 3: _versus(Z, m)
	elif ph == "fight" and d.dead(me): _txt(Vector2(Z.x / 2, Z.y * 0.80), "Возвращаетесь через миг" if m in Duel.BACK else "Вы пали. Команда ещё держится" if m == 2 else "Вы пали. Досмотрите раунд", 22, Color("ffb0a0"), 1)
	if ph == "fight" and not m in Duel.BACK and d.tm > Duel.RING_AT and d.tm < Duel.RING_AT + 4.0: _txt(Vector2(Z.x / 2, Z.y * 0.25), "Кольцо сжимается!", 30, Color("7affb0"), 1, 900)
func _top(Z: Vector2, m: int) -> void:
	var c := Z.x / 2; var g := d.goal()
	if m == 0 and d.pub.fit.size() == 2:
		for i in 2:
			var id: int = d.pub.fit[i]; var w := minf(400.0, Z.x * 0.285); var x := c - 56 - w if i == 0 else c + 56; var s := _hp(id); _bar(Rect2(x, 40, w, 20), s[0] / 100.0, s[1] / 100.0, [Color("e8432c"), Color("2f86ee")][i], i == 0); _bar(Rect2(x + (w * 0.4 if i == 0 else 0.0), 68, w * 0.6, 6), s[2] / 100.0, 0.0, Color("6adf6a"), i == 0)
			_txt(Vector2(x + (w if i == 0 else 0.0), 31), d.who(id)[0], 19, UI.GOLD if id == Net.me() else Color.WHITE, 2 if i == 0 else 0, 850)
			for k in g: var q := Vector2(x + (w - 10 - k * 20 if i == 0 else 10 + k * 20), 88); _hud.draw_circle(q, 7, Color(0.05, 0.02, 0.05, 0.8)); _hud.draw_circle(q, 5, UI.GOLD if k < d.pub.score[id] else Color(1, 1, 1, 0.18))
		_txt(Vector2(c, 60), "%d" % maxi(0, int(d.tm)), 28, Color("7affb0") if d.tm > Duel.RING_AT else Color.WHITE, 1, 850)
		if d.pub.get("next", []): _txt(Vector2(c, 116), "дальше: " + ", ".join(d.pub.next.slice(0, 3).map(func(i: int) -> String: return d.who(i)[0])), 14, Color(1, 1, 1, 0.7), 1)
	elif m != 2 and m != 0:
		_txt(Vector2(c, 46), "%d:%02d" % [int(d.left) / 60, int(d.left) % 60] if d.phase == "fight" and m != 5 else "", 28, Color.WHITE, 1, 850); var l: Array = d.pub.cast.duplicate(); l.sort_custom(func(a: int, b: int) -> bool: return d.pub.score[a] > d.pub.score[b]); _txt(Vector2(26, 84), "До %d секунд в круге" % g if m == 4 else "До %d побед" % g, 14, Color(1, 1, 1, 0.7))
		if m == 4 and d.phase == "fight": var kg: int = d.pub.get("king", 0); _txt(Vector2(c, 78), "За круг дерутся" if int(d.pub.get("fuss", 0)) == 2 else "Круг ваш!" if kg == Net.me() else "В круге %s" % d.who(kg)[0] if kg else "Круг свободен", 19, UI.GOLD if kg == Net.me() else Color("a8ffc4"), 1)
		if m == 3 and Net.me() in d.pub.score and d.phase == "fight": var nx: int = int(d.pub.score[Net.me()]) + 1; _txt(Vector2(c, 78), "дальше: %s" % Moves.NAMES[Duel.LADDER[clampi(nx + Duel.LADDER.size() - g, 0, Duel.LADDER.size() - 1)]] if nx < g else "последнее оружие", 17, Color(1, 1, 1, 0.8), 1)
		for i in l.size(): _txt(Vector2(26, 108 + i * 22), "%d   %s" % [d.pub.score[l[i]], d.who(l[i])[0]], 17, UI.GOLD if l[i] == Net.me() else Color(1, 1, 1, 0.55 if d.dead(l[i]) else 0.95))
	elif m == 2:
		for t in 2:
			var s := -1.0 if t == 0 else 1.0; _txt(Vector2(c + s * 44, 58), str(d.pub.ts[t]), 44, Duel.SHIRT[t].lightened(0.25), 1, 900); var k := 0
			for id: int in d.pub.fit: if d.team(id) == t: var q := Vector2(c + s * (96 + k * 24), 42); _hud.draw_circle(q, 10, Color(0.05, 0.02, 0.05, 0.8)); _hud.draw_circle(q, 7.5, Color(1, 1, 1, 0.15) if d.dead(id) else Duel.SHIRT[t]); k += 1
		_txt(Vector2(c, 54), ":", 34, Color.WHITE, 1, 850); _txt(Vector2(c, 84), "до %d" % g, 14, Color(1, 1, 1, 0.7), 1)
func _versus(Z: Vector2, m: int) -> void:
	var y := Z.y * 0.30
	if m == 0: _txt(Vector2(Z.x / 2, y), "%s  ⚔  %s" % [d.who(d.pub.fit[0])[0], d.who(d.pub.fit[1])[0]], 40, UI.GOLD, 1, 900)
	else: _txt(Vector2(Z.x / 2, y), ("Вы за красных" if d.team(Net.me()) == 0 else "Вы за синих") if m == 2 and d.team(Net.me()) >= 0 else Duel.MODES[m], 40, Duel.SHIRT[d.team(Net.me())].lightened(0.3) if m == 2 and d.team(Net.me()) >= 0 else UI.GOLD, 1, 900)
	_txt(Vector2(Z.x / 2, y + 34), "%s  сменить снаряжение" % Settings.key("drop") if m != 3 else "Оружие меняется после каждой победы", 17, Color(1, 1, 1, 0.75), 1)
func _result(Z: Vector2, m: int) -> void:
	var w: int = d.pub.res.win; _txt(Vector2(Z.x / 2, Z.y * 0.32), ("Раунд за красными" if w == 0 else "Раунд за синими") if m == 2 else "Вы победили!" if w == Net.me() else "Победа: %s" % d.who(w)[0], 46, Duel.SHIRT[w].lightened(0.3) if m == 2 else UI.GOLD, 1, 900)
