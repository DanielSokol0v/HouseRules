class_name TactUI extends Control
# экран «ТАКТИКИ»: команды, лавка, перекрестие, план, лента, таблица, итоги
const RED := Color("ff6a5a")
const BLU := Color("7ab4ff")
const BONE := Color("f2e6cf")
const WHY := {"kill": "враги кончились", "time": "время вышло", "blast": "Сердце разорвалось", "calm": "Сердце остановлено", "match": ""}
const COLS := [["pistol"], ["smg", "shotgun", "heavy"], ["rifle", "sniper"], ["nade"], ["gear"]]
var g: Tact
var panel := true            # окно команд перед матчем
var store := false
var table := false: set = _table
var _hud: Control
var _big: Control
var _red: ColorRect
var _white: ColorRect
var _sc: Control
var _team: Array[HBoxContainer] = []
var _sig := ""
var _tsig := ""
var _feed: Array = []        # [кто, кого, чем, часть, сквозь стену, помог, время]
var _word: Array = ["", 0.0, Color.WHITE]
var _big_w: Array = ["", "", 0.0, Color.WHITE]
var _mark: Array = [0.0, false, false]
var _hurts: Array = []       # [откуда, время]
var _got: Array = []         # [деньги, за что, время]
var _wheel := 0.0
var _cash := -1.0
var _tip := ""
var _last := 99
var _hp := 100.0
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE; _sc = _layer(); _sc.draw.connect(_scope); _hud = _layer(); _hud.draw.connect(_paint)
	for s in 2: var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 4); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.anchor_left = 0.5; h.anchor_right = 0.5; h.offset_top = 14; h.offset_left = -84.0 if s == 0 else 84.0; h.offset_right = h.offset_left; h.grow_horizontal = Control.GROW_DIRECTION_BEGIN if s == 0 else Control.GROW_DIRECTION_END; h.alignment = BoxContainer.ALIGNMENT_END if s == 0 else BoxContainer.ALIGNMENT_BEGIN; _hud.add_child(h); _team.append(h)
	_red = _sheet(Color(0.7, 0.02, 0, 0)); _white = _sheet(Color(1, 1, 1, 0)); _big = _layer(); visible = false
func _layer() -> Control: var c := Control.new(); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(c); return c
func _sheet(c: Color) -> ColorRect: var r := ColorRect.new(); r.color = c; r.set_anchors_preset(Control.PRESET_FULL_RECT); r.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(r); return r
func busy() -> bool: return g.here() and ((panel and g.phase == "wait") or store or g.phase == "over")
func _table(v: bool) -> void: if v != table: table = v; refresh(true)
func shop() -> void:
	if g.phase == "wait": panel = not panel; store = false
	elif store: store = false
	elif g.can_buy(Net.me()): store = true; _cat = -1
	else: say("Лавка открыта только у своего лагеря в начале раунда" if g.alive(Net.me()) else "Дождитесь следующего раунда", RED, 1.6); return
	refresh(true)
func say(t: String, c := UI.GOLD, sec := 1.4) -> void: _word = [t, sec, c]
func head(t: String, sub: String, c: Color, sec := 3.0) -> void: _big_w = [t, sub, sec, c]
func cash(n: int, why: String) -> void: if n != 0: _got.push_front([n, why, 3.5]); _got.resize(mini(_got.size(), 4))
func wheel_() -> void: _wheel = 2.2
func bought(id: int, k: String) -> void: if id == Net.me(): _now.append(k); say("Куплено: " + (Guns.GEAR[k].n if k in Guns.GEAR else Guns.ALL[k].n), Color("b8ffb0"), 1.0); refresh(true)
func hurt(from: Vector3) -> void: _hurts.append([from, 1.2])
func dazzle(v: float) -> void: _white.color.a = maxf(_white.color.a, v); var t := create_tween(); t.tween_interval(1.3 * v); t.tween_property(_white, "color:a", 0.0, 1.9 * v)
func hit(a: int, b: int, dm: int, z: String, _at: Vector3, _k: String) -> void:
	if a == Net.me() and b != a: _mark = [0.22, z == "h", false]
	if b == Net.me(): _red.color.a = clampf(0.12 + dm * 0.004, 0.0, 0.4); create_tween().tween_property(_red, "color:a", 0.0, 0.5)
func feed(id: int, by: int, k: String, z: String, wall: bool, help: int) -> void:
	_feed.push_front([by, id, k, z, wall, help, 6.5]); if _feed.size() > 6: _feed.resize(6)
	if by == Net.me() and id != by: _mark = [0.45, z == "h", true]; say("%s%s" % ["В голову! " if z == "h" else "", g.who(id)[0]], Color("ffd9a0"), 1.3)
	elif id == Net.me(): say("Вас достал %s: %s" % [g.who(by)[0], _gun(k)] if by and by != id else "Вы сами себя", RED, 3.0)
func _gun(k: String) -> String: return "Сердце (бомба)" if k == "heart" else Guns.ALL[k].n if k in Guns.ALL else ""
func event(e: String, id: int) -> void:
	match e:
		"planted": head("СЕРДЦЕ ЗАВЕДЕНО", "точка %s, сорок секунд до взрыва. %s" % [{"A": "А", "B": "Б"}.get(g.bomb().get("site", ""), ""), "Не подпускайте Орден!" if g.side(Net.me()) == 0 else "Подойдите к нему и держите %s, чтобы остановить" % Settings.key("use")], RED, 4.5)
		"calm": say("%s остановил Сердце" % g.who(id)[0], BLU, 3.0)
		"heart_down": if g.side(Net.me()) == 0: say("Сердце упало! Подберите", RED, 2.4)
		"heart_up": if id == Net.me(): say("Бомба у вас: отнесите Сердце на точку А или Б и держите %s" % Settings.key("use"), UI.GOLD, 3.0)
func phase_(ph: String) -> void:
	match ph:
		"wait": panel = true; store = false; _feed.clear(); _got.clear()
		"buy":
			panel = false; store = false; table = false; _hurts.clear(); _last = 99; var me := Net.me(); var s := g.side(me)
			if g.pub.get("swap", false): head("СМЕНА СТОРОН", "теперь вы %s" % Tact.SIDE[maxi(s, 0)], UI.GOLD, 4.0)
			else: head("РАУНД %d" % g.pub.round, ("Бомба у вас! Отнесите Сердце на точку А или Б" if s == 0 and g.my.get("heart", false) else "Прикрывайте того, кто несёт Сердце, до точки А или Б" if s == 0 else "Защищайте точки А и Б: не дайте завести Сердце") + ". %s: лавка" % Settings.key("shop"), RED if s == 0 else BLU, 4.0)
		"live": head("ВПЕРЁД!", "", BONE, 1.0); _prev = _now if _now else _prev; _now = []
		"end": store = false; var r: Dictionary = g.pub.get("res", {}); if r: head("ПОБЕДА" if r.win == g.side(Net.me()) else "РАУНД ЗА ВРАГОМ" if g.side(Net.me()) >= 0 else Tact.SIDE[r.win], "%s: %s%s" % [Tact.SIDE[r.win], WHY.get(r.why, ""), ". Лучший: " + g.who(r.star)[0] if r.star else ""], RED if r.win == 0 else BLU, 4.6)
		"over": store = false; table = false
func _clean(c: Node) -> void: for q in c.get_children(): c.remove_child(q); q.queue_free()
func refresh(force := false) -> void:
	visible = g.here(); if not visible: return
	if store and not g.can_buy(Net.me()): store = false; force = true
	_faces(); var sig := g.phase + str(panel, store, table, g.pub.get("round", 0)) + (str(g.pub.get("team"), g.pub.get("came"), g.pub.get("opt"), Net.players.size()) if g.phase == "wait" else str(g.pub.get("cash", {}).get(Net.me()), g.my.get("inv", {}).size(), g.my.get("nades"), g.hp.get(Net.me())) if store else str(g.pub.get("kd"), g.pub.get("alive")) if table else ""); if sig == _sig and not force: return
	_sig = sig; _clean(_big); _hud.visible = g.phase != "over"
	if g.phase == "over": _over()
	elif g.phase == "wait": (_wait() if panel else null)
	elif store: _shop()
	elif table: _board(_card(900, Color("6a5236")))
func _faces() -> void:   # лица обеих команд сверху, выбывшие гаснут
	for h in _team: h.visible = g.phase in ["buy", "live", "end"]
	if not g.phase in ["buy", "live", "end"]: _tsig = ""; return
	var sig := str(g.pub.get("team"), g.pub.get("alive")); if sig == _tsig: return
	_tsig = sig
	for s in 2:
		_clean(_team[s]); var l := g.crew(s); var z := 42 if l.size() < 5 else 34
		for id: int in l:
			var b := PanelContainer.new(); b.mouse_filter = Control.MOUSE_FILTER_IGNORE; var on := g.alive(id); b.add_theme_stylebox_override("panel", UI.box(Color(0.06, 0.04, 0.05, 0.75), 9, 3 if id == Net.me() else 2, UI.GOLD if id == Net.me() else [RED, BLU][s], 3)); b.add_child(DecoyUI.Face.make(g.who(id)[1], z)); b.modulate = Color.WHITE if on else Color(0.35, 0.33, 0.38, 0.6); _team[s].add_child(b)
func _card(w: float, c: Color) -> VBoxContainer: var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", UI.box(Color(0.070, 0.050, 0.062, 0.95), 18, 3, c, 20)); p.custom_minimum_size.x = w; UI.pin(p, "c"); _big.add_child(p); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 9); p.add_child(v); return v
func _line(v: Node, t: String, z := 17, c := Color.WHITE, w := 600) -> Label: var l := UI.label(t, z, c, w); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; UI.wrap(l); v.add_child(l); return l
func _row(v: Node, sep := 10) -> HBoxContainer: var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation", sep); v.add_child(h); return h
func _opt(k: String, x: int) -> String:
	match k:
		"map": return TactPlace.TITLE[TactPlace.MAPS[x]] if x < 5 else "случайная"
		"goal": return "по числу игроков" if x == 0 else str(x)
		"fill": return "без ботов" if x == 0 else str(x)
	return ["робкие", "обычные", "злые"][x]
func _wait() -> void:
	var v := _card(860, Color("8a6a3a")); _line(v, "ХОХОТУН: ТАКТИКА", 34, UI.GOLD, 900); _line(v, "Сердце Хохотуна это бомба. Она у одного бойца Гильдии: он несёт её на точку А или Б и заводит, держа %s. Через сорок секунд взрыв, и раунд за Гильдией. Орден не даёт завести Сердце или останавливает его. Кто перебил всех врагов, тоже победил." % Settings.key("use"), 16, Color("d8c8b0"))
	var h := _row(v, 14); h.alignment = BoxContainer.ALIGNMENT_CENTER
	for s in 2:
		var p := PanelContainer.new(); p.custom_minimum_size = Vector2(395, 236); var mine: bool = g.side(Net.me()) == s; p.add_theme_stylebox_override("panel", UI.box(Color(Outfit.COL[s], 0.20), 14, 3 if mine else 1, [RED, BLU][s], 12)); h.add_child(p); var q := VBoxContainer.new(); q.add_theme_constant_override("separation", 5); p.add_child(q)
		_line(q, Tact.SIDE[s].to_upper(), 22, [RED, BLU][s], 850); _line(q, "нападение" if s == 0 else "защита", 14, Color("b8a890")); var fl := GridContainer.new(); fl.columns = 2; fl.add_theme_constant_override("h_separation", 8); fl.size_flags_vertical = Control.SIZE_EXPAND_FILL; q.add_child(fl)
		for id: int in g.crew(s): var r := HBoxContainer.new(); r.custom_minimum_size.x = 176; r.add_child(DecoyUI.Face.make(Net.players[id].kind if id in Net.players else "rat", 36)); var l := UI.label(g.who(id)[0], 16, UI.GOLD if id == Net.me() else Color.WHITE, 700); l.clip_text = true; l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; r.add_child(l); fl.add_child(r)
		if not mine: var b := UI.button("Вступить", func() -> void: g._team.rpc_id(1, s), Outfit.COL[s].darkened(0.1), 17); b.disabled = g.pub.get("team") == null or not g.fits(Net.me(), s); q.add_child(b)
		else: _line(q, "вы здесь", 15, UI.GOLD)
	var no := Net.players.keys().filter(func(i: int) -> bool: return g.side(i) < 0); if no: _line(v, "Выбирают: " + ", ".join(no.map(func(i: int) -> String: return Net.players[i].name)), 15, Color("c8b8a0"))
	var gr := GridContainer.new(); gr.columns = 2; gr.add_theme_constant_override("h_separation", 26); gr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; v.add_child(gr)
	for o: Array in Tact.OPTS:
		var x: int = g.pub.opt[o[0]]; var r := HBoxContainer.new(); r.custom_minimum_size.x = 390; gr.add_child(r); var l := UI.label(o[1], 16); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; r.add_child(l); var i: int = o[2].find(x)
		if Net.is_host(): r.add_child(UI.button("‹", func() -> void: g.set_opt(o[0], o[2][posmod(i - 1, o[2].size())]), Color("4a3a5a"), 15))
		var t := UI.label(_opt(o[0], x), 16, UI.GOLD, 700); t.custom_minimum_size.x = 168; t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; r.add_child(t)
		if Net.is_host(): r.add_child(UI.button("›", func() -> void: g.set_opt(o[0], o[2][posmod(i + 1, o[2].size())]), Color("4a3a5a"), 15))
	var m: int = g.pub.opt.map; if m < 5: _line(v, TactPlace.ABOUT[TactPlace.MAPS[m]], 15, Color("b8c8d8"))
	var b := _row(v)
	if Net.is_host():
		var st := UI.button("Начать", g.start, Color("3f8a4a"), 22); st.custom_minimum_size.x = 260; st.disabled = not g.enough(); b.add_child(st)
	else: b.add_child(UI.label("Ждём, когда хозяин начнёт", 17, Color("c8b8a0")))
	b.add_child(UI.button("В тир", shop, Color("3a5a8a"), 18)); if Net.is_host(): b.add_child(UI.button("В холл", func() -> void: g.play.move_all("hall"), Color("5a4a5a"), 18))
	if Net.is_host() and not g.enough(): _line(v, "Нужны игроки в обеих командах. Можно добавить ботов." if g.ready_all() else "Ждём, пока все выберут сторону.", 14, Color("c0a890"))
static var _ics := {}
static func icon(k: String) -> Texture2D:
	if not k in _ics: var f := "res://art/tact/ic_%s.png" % k; _ics[k] = load(f) if ResourceLoader.exists(f) else null
	return _ics[k]
const HEAD := ["Пистолеты", "Средний класс", "Винтовки", "Гранаты", "Снаряжение"]
var _cat := -1                # какой раздел лавки открыт цифрой
var _now: Array = []          # куплено в этом раунде
var _prev: Array = []         # закупка прошлого раунда
func _wares(c: int) -> Array:   # товары раздела по порядку цифр
	var o := []
	for q: String in COLS[c]: o.append_array(Guns.GEAR.keys().filter(func(k: String) -> bool: return k != "kit" or g.side(Net.me()) == 1) if q == "gear" else Guns.list(q))
	return o
func keys(e: InputEvent) -> bool:   # лавка с клавиатуры: цифра раздела, потом цифра товара
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT and _cat >= 0: _cat = -1; refresh(true); return true
	if not e is InputEventKey or not e.pressed: return false
	var n: int = e.physical_keycode - KEY_0
	if e.physical_keycode == KEY_BACKSPACE or n == 0: _cat = -1; refresh(true); return true
	if e.is_action("report"): repeat_(); return true
	if n < 1 or n > 9: return false
	if _cat < 0: _cat = n - 1 if n <= COLS.size() else -1
	else:
		var l := _wares(_cat); if n <= l.size(): trade(l[n - 1]); _cat = -1
	refresh(true); return true
func _back(k: String) -> bool: return k in g.my.get("paid", {}) and not k in Guns.NADES   # вернуть можно купленное сейчас
func trade(k: String) -> void: (g._sell if _back(k) else g._buy).rpc_id(1, k)   # повторный выбор купленного возвращает его, как в КС
func sold(id: int, k: String, c: int) -> void:
	if id != Net.me(): return
	_now.erase(k); say("Возвращено: %s, +%d" % [Guns.GEAR.get(k, Guns.ALL.get(k, {})).get("n", ""), c], Color("b8ffb0")); Snd.play("click", -4.0, 0.8); refresh(true)
func repeat_() -> void: for k: String in _prev: g._buy.rpc_id(1, k)
func _shop() -> void:
	var v := _card(1190, Color("9a7436")); var me := Net.me(); var money: int = g.pub.cash.get(me, 0); var top := HBoxContainer.new(); top.add_theme_constant_override("separation", 18); v.add_child(top); top.add_child(UI.label("ЛАВКА", 28, UI.GOLD, 900)); var a := UI.label("%d монет" % money, 28, Color("b8ffb0"), 900); a.size_flags_horizontal = Control.SIZE_EXPAND_FILL; top.add_child(a)
	if _prev: top.add_child(UI.button("%s  как в прошлый раз" % Settings.key("report"), repeat_, Color("3a5a8a"), 15))
	top.add_child(UI.button("%s  закрыть" % Settings.key("shop"), shop, Color("5a4a5a"), 15)); var h := _row(v, 8); h.alignment = BoxContainer.ALIGNMENT_BEGIN
	var tip := UI.label("Цифра открывает раздел, вторая цифра покупает: например, 3 и 1. Или мышью. Купленное можно вернуть: выберите его ещё раз, гранату правой кнопкой." if _cat < 0 else "Цифра покупает. 0 или правая кнопка мыши: назад к разделам.", 16, Color("d8c8b0")); tip.custom_minimum_size.y = 46; tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for ci in COLS.size():
		var pc := PanelContainer.new(); var act := _cat == ci; pc.add_theme_stylebox_override("panel", UI.box(Color(0.20, 0.15, 0.09, 0.95) if act else Color(0.11, 0.08, 0.09, 0.85), 10, 2 if act else 0, UI.GOLD, 8)); pc.size_flags_vertical = Control.SIZE_EXPAND_FILL; pc.modulate.a = 1.0 if _cat < 0 or act else 0.55; h.add_child(pc)
		var q := VBoxContainer.new(); q.custom_minimum_size.x = 204; q.add_theme_constant_override("separation", 5); pc.add_child(q); var hd := UI.button("%d   %s" % [ci + 1, HEAD[ci]], func() -> void: _cat = -1 if _cat == ci else ci; refresh(true), Color("6a4c22") if act else Color("33272c"), 16); q.add_child(hd); var num := 0
		for k: String in _wares(ci):
			num += 1; var d: Dictionary = Guns.GEAR.get(k, Guns.ALL.get(k, {})); var f: Dictionary = g.my; var vt: Array = g.hp.get(me, [100, 0, false]); var cost: int = 350 if k == "helm" and vt[1] >= 100 else int(d.cost)
			var own: bool = f.get("inv", {}).values().any(func(z: Dictionary) -> bool: return z.k == k) or (k == "vest" and vt[1] >= 100) or (k == "helm" and vt[2] and vt[1] >= 100) or (k == "kit" and f.get("kit", false)); var cnt: int = f.get("nades", []).count(k)
			var bk: bool = _back(k); var b := UI.button("", func() -> void: trade(k), Color("4a3d30") if not own else Color("2f5a3a"), 14); b.custom_minimum_size = Vector2(204, 52); b.disabled = cost > money and not own; q.add_child(b); var ic := icon(k)
			if ic: var tr := TextureRect.new(); tr.texture = ic; tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; tr.position = Vector2(96, 4); tr.size = Vector2(104, 42); tr.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(tr); tr.modulate.a = 0.4 if b.disabled else 1.0
			var n := UI.label("%d  %s" % [num, d.n] + (" ×%d" % cnt if cnt else ""), 14, UI.GOLD if act else Color.WHITE, 750); n.position = Vector2(9, 4); n.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(n); var pr := UI.label("вернуть +%d" % f.paid[k][0] if bk else "есть" if own else str(cost), 15, Color("b8ffb0") if cost <= money else RED, 750); pr.position = Vector2(9, 25); pr.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(pr); b.gui_input.connect(func(e: InputEvent) -> void: if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT and k in g.my.get("paid", {}): b.accept_event(); g._sell.rpc_id(1, k))
			b.mouse_entered.connect(func() -> void: tip.text = _about(k, d))
	v.add_child(tip)
static func _about(k: String, d: Dictionary) -> String:
	var t: String = d.n + ". " + d.ab
	if "mag" in d: t += "\nУрон %d%s, магазин %d, выстрелов в минуту %d, за убийство %d" % [d.dmg, " ×%d" % d.n_ if "n_" in d else "", d.mag, int(60.0 / d.gap), d.pay]
	return t if k != "" else ""
func _board(v: VBoxContainer) -> void:
	var sc: Array = g.pub.get("score", [0, 0])
	for s in 2:
		_line(v, "%s   %d" % [Tact.SIDE[s], sc[s]], 21, [RED, BLU][s], 850); var gr := GridContainer.new(); gr.columns = 8; gr.add_theme_constant_override("h_separation", 14); gr.add_theme_constant_override("v_separation", 2); v.add_child(gr)
		for t: String in ["", "", "убил", "погиб", "помог", "урон", "звёзды", "монеты"]: var l := UI.label(t, 13, Color("b0a088")); l.custom_minimum_size.x = 82 if t else 0; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; gr.add_child(l)
		var ids := g.crew(s); ids.sort_custom(func(a: int, b: int) -> bool: return g.pub.kd.get(a, {"k": 0}).k > g.pub.kd.get(b, {"k": 0}).k)
		for id: int in ids:
			var q: Dictionary = g.pub.kd.get(id, {"k": 0, "d": 0, "a": 0, "dmg": 0, "mvp": 0}); var on := g.alive(id) or g.phase == "over"; var see: bool = s == g.side(Net.me()) and g.phase != "over"; gr.add_child(DecoyUI.Face.make(g.who(id)[1], 30)); var nm := UI.label(g.who(id)[0] + (" (бот)" if id < 0 else ""), 16, UI.GOLD if id == Net.me() else Color.WHITE if on else Color(0.55, 0.5, 0.55), 700); nm.custom_minimum_size.x = 210; gr.add_child(nm)
			for t: String in [str(q.k), str(q.d), str(q.a), str(q.dmg), "★".repeat(mini(q.mvp, 5)), str(g.pub.cash.get(id, 0)) if see else ""]: var l := UI.label(t, 16, Color.WHITE if on else Color(0.6, 0.55, 0.6), 650); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; gr.add_child(l)
func _over() -> void:
	var v := _card(920, Color("9a7436")); var w: int = g.pub.get("res", {}).get("win", -1); var s := g.side(Net.me()); _line(v, "НИЧЬЯ" if w < 0 else "ПОБЕДА" if w == s else "ПОРАЖЕНИЕ" if s >= 0 else Tact.SIDE[w].to_upper(), 42, UI.GOLD if w < 0 else [RED, BLU][w], 900); _line(v, "%s, %d : %d" % [TactPlace.TITLE.get(g.pub.map, ""), g.pub.score[0], g.pub.score[1]], 18, Color("d8c8b0")); _board(v); var b := _row(v)
	if Net.is_host(): b.add_child(UI.button("Ещё матч", func() -> void: g._again.rpc_id(1), Color("3f8a4a"), 19)); b.add_child(UI.button("В холл", func() -> void: g.play.move_all("hall"), Color("5a4a5a"), 19))
	else: _line(v, "Хозяин решает, играть ли ещё", 15, Color("c0b0a0"))
# ---------- рисованное
func _txt(p: Vector2, t: String, z: int, c: Color, al := 0, w := 750) -> void: var f := UI.bold(w); var l := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x; p.x -= l * al * 0.5; _hud.draw_string_outline(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, z, maxi(4, z / 5), Color(0.05, 0.03, 0.06, 0.85 * c.a)); _hud.draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, z, c)
func _box(r: Rect2, c := Color(0.05, 0.035, 0.05, 0.62), rad := 10) -> void: _hud.draw_style_box(UI.box(c, rad, 0, Color.WHITE, 0), r)
func _scope() -> void:   # оптика: круг с сеткой, всё вокруг чёрное
	var m := g.me_; var k := m.cur(); var w: Dictionary = Guns.ALL.get(k, {}); if not (g.here() and m.zoom > 0 and int(w.get("scope", 0)) > 0 and not m.watching()): return
	var p := m.p(); if p == null or absf(p.cam.fov - p.lens) >= 22.0: return
	var z := size; var c := z * 0.5; var r := z.y * 0.46; var bk := Color(0.012, 0.010, 0.014); var pts := PackedVector2Array()
	for i in 49: var a := TAU * i / 48.0; pts.append(c + Vector2(cos(a), sin(a)) * r)
	for i in 48: var a := (pts[i] - c).normalized(); var b := (pts[i + 1] - c).normalized(); _sc.draw_colored_polygon(PackedVector2Array([pts[i], c + a * z.x, c + b * z.x, pts[i + 1]]), bk)
	for q in 5: _sc.draw_arc(c, r - q * 3.0, 0, TAU, 72, Color(0, 0, 0, 0.55 - q * 0.1), 4.0, true)
	var gap := 5.0 + m.sp_now * z.y / 90.0; var ln := Color(0.02, 0.02, 0.02, 0.92)
	for v: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN]: _sc.draw_line(c + v * gap, c + v * r * 0.45, ln, 1.4); _sc.draw_line(c + v * r * 0.45, c + v * r, ln, 4.0)
	_sc.draw_line(c + Vector2.UP * gap, c + Vector2.UP * r, ln, 1.4); _sc.draw_circle(c, 1.6, Color("ff4a3a"))
func _paint() -> void:
	if not g.here(): return
	var me := Net.me(); var m := g.me_; var z := size; var c := z * 0.5; var ph := g.phase; var p := m.p(); if p == null: return
	if ph == "wait": _txt(Vector2(c.x, z.y - 54), "%s команды и старт    1-4 оружие    %s стрелять    %s перезарядка" % [Settings.key("shop"), Settings.key("hit"), Settings.key("report")], 17, BONE, 1) if not panel else null
	else: _top(z, c); _plan(z); _sites(z, c)
	if not m.watching(): _body(z, c, me, m)
	else: var o := g.body(m._eye); if o: _box(Rect2(c.x - 170, z.y - 108, 340, 58)); _txt(Vector2(c.x, z.y - 82), g.who(m._eye)[0], 21, [RED, BLU][maxi(g.side(m._eye), 0)], 1, 850); _txt(Vector2(c.x, z.y - 60), "%s  следующий" % Settings.key("hit"), 14, BONE, 1)
	var y := 78.0
	for q: Array in _feed:   # лента
		var al := clampf(q[6], 0.0, 1.0); var t0: String = g.who(q[0])[0] if q[0] and q[0] != q[1] else ""; var t1: String = g.who(q[1])[0]; var mid := "  %s%s%s  " % [_gun(q[2]), " ◎" if q[3] == "h" else "", " ▒" if q[4] else ""]; var f := UI.bold(750); if q[5]: t0 += " + " + g.who(q[5])[0]
		var w0 := f.get_string_size(t0, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x; var w1 := f.get_string_size(t1, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x; var wm := f.get_string_size(mid, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x; var x := z.x - 26 - w0 - w1 - wm; _box(Rect2(x - 9, y - 17, w0 + w1 + wm + 18, 24), Color(0.05, 0.03, 0.05, (0.8 if me in [q[0], q[1]] else 0.5) * al), 6)
		_txt(Vector2(x, y), t0, 15, Color([RED, BLU][maxi(g.side(q[0]), 0)], al)); _txt(Vector2(x + w0, y), mid, 14, Color(BONE, al)); _txt(Vector2(x + w0 + wm, y), t1, 15, Color([RED, BLU][maxi(g.side(q[1]), 0)], al)); y += 28.0
	if _big_w[2] > 0.0: var al := clampf(_big_w[2] * 1.6, 0.0, 1.0); _txt(Vector2(c.x, z.y * 0.24), _big_w[0], 44, Color(_big_w[3], al), 1, 900); _txt(Vector2(c.x, z.y * 0.24 + 30), _big_w[1], 19, Color(BONE, al), 1)
	if _word[1] > 0.0: _txt(Vector2(c.x, z.y * 0.70), _word[0], 21, Color(_word[2], clampf(_word[1] * 3.0, 0.0, 1.0)), 1, 800)
func _sites(z: Vector2, c: Vector2) -> void:   # где точки и Сердце, прямо в мире: куда нести и куда бежать
	var me := Net.me(); var p := g.me_.p(); if p == null or not g.phase in ["buy", "live"]: return
	var cam := get_viewport().get_camera_3d(); var bm := g.bomb(); var mine: bool = g.my.get("heart", false) and g.alive(me); var l := []
	if bm.st == "planted" or (bm.st == "ground" and g.side(me) == 0): l.append(["♥", bm.p + Vector3(0, 0.5, 0), RED])
	elif bm.st != "planted" and (mine or g.phase == "buy" or g.side(me) == 1): for n: String in g.map().info.site: var q: Array = g.map().info.site[n]; l.append([{"A": "А", "B": "Б"}.get(n, n), Vector3((q[0] + q[2]) * 0.5, p.position.y + 1.3, (q[1] + q[3]) * 0.5), Color("ffd860")])
	for q: Array in l:
		if cam.is_position_behind(q[1]): continue
		var s := cam.unproject_position(q[1]) * z / get_viewport_rect().size; if s.x < 30 or s.x > z.x - 30 or s.distance_to(c) < 40.0: continue
		var al := 0.85 if mine or q[0] == "♥" else 0.4; s.y = clampf(s.y, 120, z.y - 130); _hud.draw_circle(s, 15, Color(0.05, 0.03, 0.05, 0.55 * al)); _hud.draw_arc(s, 15, 0, TAU, 28, Color(q[2], al), 2.0, true); _txt(s + Vector2(0, 7), q[0], 19, Color(q[2], al), 1, 900); _txt(s + Vector2(0, 32), "%d м" % int(p.position.distance_to(q[1])), 13, Color(BONE, al), 1)
	if mine and g.phase == "live" and g.map().in_site(p.position) == "" and not g.me_.watching(): _txt(Vector2(c.x, z.y - 122), "Вы несёте бомбу (Сердце). Отнесите на точку А или Б", 16, Color(UI.GOLD, 0.9), 1)
func _top(z: Vector2, c: Vector2) -> void:
	var sc: Array = g.pub.get("score", [0, 0]); _box(Rect2(c.x - 78, 10, 156, 62)); var t := g.left; var tx := "%d:%02d" % [int(t) / 60, int(t) % 60]; var cl := BONE
	if g.planted(): tx = "♥ %d" % ceili(g.bomb().t); cl = Color("ff5a4a").lerp(Color.WHITE, 0.35 + 0.35 * sin(Time.get_ticks_msec() * 0.012))
	elif t < 10.0 and g.phase == "live": cl = RED
	_txt(Vector2(c.x, 38), tx, 25, cl, 1, 850); _txt(Vector2(c.x - 44, 64), str(sc[0]), 21, RED, 1, 850); _txt(Vector2(c.x + 44, 64), str(sc[1]), 21, BLU, 1, 850); _txt(Vector2(c.x, 62), "до %d" % g.goal(), 12, Color("b8a890"), 1)
	if g.phase == "buy": _txt(Vector2(c.x, 100), "%s  лавка" % Settings.key("shop"), 17, UI.GOLD, 1)
	if z.x < 0: pass
func _plan(z: Vector2) -> void:   # план в углу: свои, Сердце, замеченные враги
	var pl := g.map(); if pl.tex == null: return
	var b: Array = pl.info.box; var s := minf(z.y * 0.26, 230.0); var k: float = s / maxf(b[2] - b[0], b[3] - b[1]); var r := Rect2(Vector2(20, 58), Vector2(b[2] - b[0], b[3] - b[1]) * k); _box(r.grow(6), Color(0.05, 0.035, 0.05, 0.7)); _hud.draw_texture_rect(pl.tex, r, false, Color(1, 1, 1, 0.92)); var at := func(p: Vector3) -> Vector2: return r.position + pl.on_map(p) * r.size
	for n: String in pl.info.site: var q: Array = pl.info.site[n]; _txt(at.call(Vector3((q[0] + q[2]) * 0.5, 0, (q[1] + q[3]) * 0.5)) + Vector2(0, 7), {"A": "А", "B": "Б"}.get(n, n), 20, Color("ffd860"), 1, 900)
	var me := Net.me(); var s0 := g.side(me)
	for id: int in g.pub.get("alive", []):
		var p := g.body(id); if p == null or (g.side(id) != s0 and s0 >= 0 and not id in _seen): continue
		var a: Vector2 = at.call(p.position); var yw := p.yaw if p.mine else p.body.rotation.y; var v := Vector2(-sin(yw), -cos(yw)); var c: Color = UI.GOLD if id == me else [RED, BLU][maxi(g.side(id), 0)]; _hud.draw_colored_polygon(PackedVector2Array([a + v * 8, a + v.rotated(2.45) * 6, a + v.rotated(-2.45) * 6]), c)
	var bm := g.bomb(); if bm.st == "planted" or (bm.st == "ground" and s0 == 0): var a: Vector2 = at.call(bm.p); _hud.draw_circle(a, 5.0 + 1.5 * sin(Time.get_ticks_msec() * 0.01), Color("ff3a2a")); _hud.draw_arc(a, 8.0, 0, TAU, 18, Color.WHITE, 1.5)
	var me_p := g.me_.p(); if me_p and not g.me_.watching(): _txt(Vector2(r.position.x, r.end.y + 24), pl.region(me_p.position), 15, BONE)
	_txt(Vector2(r.position.x, r.end.y + 48), "%d монет" % int(_cash), 21, Color("b8ffb0"), 0, 850); var y := r.end.y + 70
	for q: Array in _got: _txt(Vector2(r.position.x, y), "%+d %s" % [q[0], q[1]], 14, Color(Color("b8ffb0") if q[0] > 0 else RED, clampf(q[2], 0, 1))); y += 18.0
var _seen := {}              # враги, которых сейчас видит кто-то из своих
var _st := 0.0
func _look(d: float) -> void:
	for id: int in _seen.keys(): _seen[id] -= d; if _seen[id] <= 0.0: _seen.erase(id)
	_st -= d; if _st > 0.0 or not g.phase in ["live", "end"]: return
	_st = 0.25; var s := g.side(Net.me()); var sp := g.play.get_world_3d().direct_space_state
	for a: int in g.pub.get("alive", []):
		var p := g.body(a); if g.side(a) != s or p == null: continue
		var f := Basis(Vector3.UP, p.yaw if p.mine else p.body.rotation.y) * Vector3.FORWARD; var e := p.position + Vector3(0, 0.84, 0)
		for b: int in g.pub.alive: var o := g.body(b); if g.side(b) == s or o == null or b in _seen and _seen[b] > 0.6: continue; var t := o.position + Vector3(0, 0.6, 0); if (t - e).normalized().dot(f) > 0.6 and sp.intersect_ray(PhysicsRayQueryParameters3D.create(e, t, 1)).is_empty() and not g.nades.fogged(e, t): _seen[b] = 1.0
func _body(z: Vector2, c: Vector2, me: int, m: TactMe) -> void:
	var h: Array = g.hp.get(me, [100, 0, false]) if g.phase != "wait" else [100, 0, false]; var k := m.cur(); var w: Dictionary = Guns.ALL.get(k, {}); var sc_on: bool = m.zoom > 0 and int(w.get("scope", 0)) > 0
	if g.phase != "wait":
		_box(Rect2(20, z.y - 82, 262, 46)); _hud.draw_rect(Rect2(82, z.y - 50, 186, 6), Color(0, 0, 0, 0.5)); _hud.draw_rect(Rect2(82, z.y - 50, 186.0 * _hp / 100.0, 6), RED if _hp < 30 else Color("7ae08a")); _txt(Vector2(32, z.y - 50), str(int(h[0])), 27, RED if h[0] < 30 else Color.WHITE, 0, 850)
		_txt(Vector2(92, z.y - 58), ("броня %d%s" % [int(h[1]), " + шлем" if h[2] else ""]) if h[1] > 0 else "без брони", 14, BLU if h[1] > 0 else Color("a09488")); if g.my.get("kit", false): _txt(Vector2(210, z.y - 58), "ключи", 14, Color("b8ffb0"))
	var q := m.gun()
	if q: _box(Rect2(z.x - 262, z.y - 82, 242, 46)); _txt(Vector2(z.x - 32, z.y - 48), "%d / %d" % [q.mag, q.res], 28, RED if q.mag <= int(w.mag) * 0.2 else Color.WHITE, 2, 850); _txt(Vector2(z.x - 252, z.y - 52), w.n, 15, BONE)
	else: _box(Rect2(z.x - 262, z.y - 82, 242, 46)); _txt(Vector2(z.x - 32, z.y - 50), w.get("n", ""), 20, BONE, 2, 800)
	var y := z.y - 100.0; var l := m.bag(); l.reverse()   # что ещё есть
	for n: String in l:
		var on := n == k; var a := 0.95 if on else 0.42 + 0.4 * clampf(_wheel, 0.0, 1.0); var ic := icon(n); if ic and Guns.is_gun(n): _hud.draw_texture_rect(ic, Rect2(z.x - 132, y - 26, 104, 34), false, Color(1, 1, 1, a)); y -= 36.0
		else: _txt(Vector2(z.x - 32, y), _gun(n) + (" ×%d" % g.my.nades.count(n) if n in g.my.get("nades", []) and g.my.nades.count(n) > 1 else ""), 15, Color(UI.GOLD if on else BONE, a), 2); y -= 22.0
	if Guns.is_gun(k) and not sc_on and not busy() and m.p().cam:   # перекрестие: растёт вместе с разбросом
		var gap := 3.0 + tan(deg_to_rad(m.sp_now)) / tan(deg_to_rad(m.p().cam.fov * 0.5)) * z.y * 0.5; var cc := Color("a8ffb0") if m.act == "" else Color(0.7, 0.8, 0.7, 0.5)
		if w.get("scope", 0) != 2:
			for v: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]: _hud.draw_line(c + v * (gap - 0.5), c + v * (gap + 9.5), Color(0, 0, 0, 0.6), 4.0); _hud.draw_line(c + v * gap, c + v * (gap + 9), cc, 2.0)
	elif not Guns.is_gun(k): _hud.draw_circle(c, 3.0, Color(0, 0, 0, 0.6)); _hud.draw_circle(c, 1.8, Color("e8ffe0"))
	if _mark[0] > 0.0: var a := clampf(_mark[0] * 5.0, 0, 1); var mc := Color(Color("ff4a3a") if _mark[2] else Color("ffd860") if _mark[1] else Color.WHITE, a); for v: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]: _hud.draw_line(c + v * 6, c + v * (15 if _mark[2] else 12), Color(0, 0, 0, 0.5 * a), 4.5); _hud.draw_line(c + v * 6, c + v * (15 if _mark[2] else 12), mc, 2.4)
	for q2: Array in _hurts:   # откуда стреляли
		var o: Vector3 = q2[0] - m.p().position; var a := Vector2(o.x, o.z).angle() - Vector2(-sin(m.p().yaw), -cos(m.p().yaw)).angle() - PI * 0.5; _hud.draw_arc(c, 120.0, a - 0.28, a + 0.28, 12, Color(0.95, 0.15, 0.1, clampf(q2[1], 0, 1) * 0.85), 9.0, true)
	if m.act in ["plant", "defuse"]: var tot := Tact.PLANT if m.act == "plant" else Tact.DEFUSE * (0.5 if g.my.get("kit", false) else 1.0); var on_: bool = m.r() != null and m.r().move == m.act; _work = minf(1.0, _work + get_process_delta_time() / tot) if on_ else 0.0; _box(Rect2(c.x - 150, z.y * 0.62, 300, 20)); _hud.draw_rect(Rect2(c.x - 146, z.y * 0.62 + 4, 292.0 * _work, 12), [RED, BLU][0 if m.act == "plant" else 1]); _txt(Vector2(c.x, z.y * 0.62 - 8), "Стойте на месте" if not on_ else "Заводим Сердце" if m.act == "plant" else "Останавливаем Сердце", 17, BONE, 1)
	else:
		_work = 0.0; var t := ""; var p := m.p(); if g.phase == "live":
			if g.side(me) == 0 and g.my.get("heart", false) and g.map().in_site(p.position) != "": t = "Держите %s: завести Сердце" % Settings.key("use")
			elif g.side(me) == 1 and g.at_heart(p.position): t = "Держите %s: остановить Сердце" % Settings.key("use")
		if t == "" and g.phase in ["buy", "live"]: var it := m.near_item(); if it: t = "%s  взять: %s" % [Settings.key("use"), _gun(g.pub.item[it].k)]
		if t: _txt(Vector2(c.x, z.y * 0.62), t, 19, UI.GOLD, 1)
var _work := 0.0
func _process(d: float) -> void:
	if not g.here(): return
	for q: Array in _feed: q[6] -= d
	_feed = _feed.filter(func(q: Array) -> bool: return q[6] > 0.0); for q: Array in _got: q[2] -= d
	_got = _got.filter(func(q: Array) -> bool: return q[2] > 0.0); for q: Array in _hurts: q[1] -= d
	_hurts = _hurts.filter(func(q: Array) -> bool: return q[1] > 0.0); _word[1] -= d; _big_w[2] -= d; _mark[0] -= d; _wheel -= d; var money: float = g.pub.get("cash", {}).get(Net.me(), 0); _cash = money if _cash < 0.0 else move_toward(_cash, money, maxf(30.0, absf(money - _cash) * 4.0) * d); _hp = lerpf(_hp, float(g.hp.get(Net.me(), [100])[0]), 1.0 - exp(-9.0 * d)); _look(d)
	if store and not g.can_buy(Net.me()): store = false; refresh(true)
	if g.phase == "buy" and g.left < 5.5 and ceili(g.left) != _last: _last = ceili(g.left); Snd.play("click", -12.0, 1.2 if _last > 1 else 1.6)
	_hud.queue_redraw(); _sc.queue_redraw()
