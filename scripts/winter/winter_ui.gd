class_name WinterUI extends WildUI
# экран «НОВОГОДНЕГО ПЕРЕПОЛОХА»: доска забав, запас снега, холод, особое, указатель к ёлке
const ICE := Color("9fd8ff")
func w() -> Winter: return g as Winter
func phase_(ph: String) -> void: var first := g._was == "off" or ph != "wait"; super(ph); if ph == "wait" and not first: panel = false; refresh(true)
func _wait() -> void:
	var o: Dictionary = g.opt.merged(g.pub.get("opt", {}), true); var k: String = Winter.GAMES[int(o.mode)]; var v := _card(920, Color("4a9ad8")); _line(v, "НОВОГОДНИЙ ПЕРЕПОЛОХ", 32, UI.GOLD, 900); var a := _row(v)
	for i in Winter.GAMES.size(): _tile(a, Winter.GAME[Winter.GAMES[i]][0], 142, 54, int(o.mode) == i, func() -> void: g.set_opt("mode", i))
	_line(v, Winter.GAME[k][1], 16, BONE); var m := _row(v)
	for i in Winter.WHERE[k].size(): var n: String = Winter.WHERE[k][i]; _tile(m, WinterPlace.TITLE.get(n, RacePlace.NAMES.get(n, n)).capitalize(), 210, 128, int(o.map) == i, func() -> void: g.set_opt("map", i), pic(n), 14)
	var h := _row(v, 18); var L := []
	if k in ["snow", "fire", "tree"]: L.append(["side", "Кто с кем", 2, ["каждый сам за себя", "команда на команду"][int(o.side)], 190])
	if k != "sled": L.append(["bots", "Куклы", 12, "без кукол" if int(o.bots) == 0 else str(int(o.bots)), 80])
	for q: Array in L:
		h.add_child(UI.label(q[1], 16, Color("e8d8c0"), 650)); var i: int = o[q[0]]; if Net.is_host(): var b := UI.button("<", func() -> void: g.set_opt(q[0], posmod(i - 1, q[2])), Color("3a5a80"), 16); b.custom_minimum_size.x = 36; h.add_child(b)
		var n := UI.label(q[3], 16, UI.GOLD, 700); n.custom_minimum_size.x = q[4]; n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; h.add_child(n); if Net.is_host(): var b := UI.button(">", func() -> void: g.set_opt(q[0], posmod(i + 1, q[2])), Color("3a5a80"), 16); b.custom_minimum_size.x = 36; h.add_child(b)
	var K := func(s: String) -> String: return Settings.key(s)
	var keys := [[K.call("hit"), "снежок, держать: сильный бросок"], [K.call("report"), "держать: лепить снежки"], [K.call("shop"), "стенка из снега, стоит 3 снежка"], [K.call("drop"), "особое из короба, бросить ношу"], [K.call("sab"), "толкнуть"], [K.call("block"), "держать: взять предмет или друга"], [K.call("duck"), "на бегу подкат"], [K.call("use"), "пушка, горка, снеговик, салют"]] if k != "sled" else [[K.call("fwd"), "разгон"], [K.call("jump"), "прыжок и занос, в воздухе трюк"], [K.call("use"), "пустить в дело находку"], [K.call("view"), "взгляд назад"]]
	var gr := GridContainer.new(); gr.columns = 4; gr.add_theme_constant_override("h_separation", 12); gr.add_theme_constant_override("v_separation", 4); gr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; v.add_child(gr)
	for q: Array in keys: var x := UI.label(q[0], 15, UI.GOLD, 800); x.custom_minimum_size.x = 88; x.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; gr.add_child(x); var y := UI.label(q[1], 14, Color("d8c8b0"), 550); y.custom_minimum_size.x = 292; gr.add_child(y)
	var st: Dictionary = g.pub.get("stars", {}); if st: var l := st.keys(); l.sort_custom(func(x: int, y: int) -> bool: return st[x] > st[y]); _line(v, "Звёзды вечера:   " + "    ".join(l.slice(0, 6).map(func(i: int) -> String: return "%s ★%d" % [g.who(i), st[i]])), 16, UI.GOLD)
	var c := _row(v, 14); if Net.is_host(): var b := UI.button("Начать забаву" if g.ready_all() else "Ждём остальных", func() -> void: g.start(), Color("3a8a5a")); b.disabled = not g.ready_all(); c.add_child(b); c.add_child(UI.button("В особняк", func() -> void: g.play.move_all("hall"), Color("5a4058"), 17))
	else: _line(v, "Забаву выбирает хозяин комнаты", 16, Color("c8b8a0"))
	_line(v, "%s: спрятать доску и гулять по деревне%s" % [Settings.key("map"), "    Одному соперниками будут куклы" if Net.players.size() == 1 else ""], 14, Color("a89888"))
func _paint() -> void:
	super(); if not g.here() or g.phase == "over": return
	var b := g.me_.b(); if b == null or b.gone > 0.0 or busy() or not w().armed(): return
	var Z := _hud.size; var c := Z / 2; var fire := w().game() == "fire" and g.phase == "go"; var n: int = w().bag.get("n", 0); var top := 4 if fire else Winter.FULL; var x0 := Z.x - 34.0 - top * 22.0
	for i in top: var o := Vector2(x0 + i * 22.0, Z.y - 40); _hud.draw_circle(o, 9.0, Color(0.05, 0.05, 0.1, 0.6)); if i < n: _hud.draw_circle(o, 7.0, Color("ffb060") if fire else Color("f4faff"))
	_txt(Vector2(Z.x - 24, Z.y - 58), "ракеты" if fire else "снежки   %s лепить   %s стенка" % [Settings.key("report"), Settings.key("shop")], 13, BONE, 2, 600)
	if w().bag.get("q", 0) > 0: _txt(Vector2(Z.x - 24, Z.y - 80), "%s: %s ×%d" % [Settings.key("drop"), Winter.PNAME[w().bag.k][0], w().bag.q], 18, UI.GOLD, 2, 800)
	var me := g.me_ as WinterMe; if me.hold > 0.10: var k := clampf(me.hold / 0.7, 0.0, 1.0); _hud.draw_arc(c, 22.0, -PI / 2, -PI / 2 + TAU * k, 40, UI.GOLD if k >= 0.85 else ICE, 4.0, true)
	if g.phase == "go" and w().game() in ["snow", "fire"]: var k := clampf(float(w().cold.get(Net.me(), 0.0)) / 100.0, 0.0, 1.0); _bar(Rect2(c.x - 130, Z.y - 64, 260, 11), k, Color("5ab8ff") if not fire else Color("ff7a3a")); _txt(Vector2(c.x - 140, Z.y - 53), "мороз" if not fire else "жар", 13, BONE, 2, 600)
	if g.phase == "go" and w().cold.get(Net.me(), 0.0) > 45.0: for i in 4: _hud.draw_rect(Rect2(Vector2.ONE * i * 8, Z - Vector2.ONE * i * 16), Color(0.55, 0.85, 1.0, 0.0028 * float(w().cold[Net.me()]) * (4 - i) / 4.0) if not fire else Color(1.0, 0.45, 0.15, 0.0028 * float(w().cold[Net.me()]) * (4 - i) / 4.0), false, 16.0)
	if w().game() == "tree" and g.phase == "go" and b.item() and b.item().a().has("v"): var t: Array = g.map().info.tree; _point(Vector3(t[0], 3.0, t[2]), "ёлка", UI.GOLD, Z)
	if g.phase == "wait": var i := me.spot(); if i >= 0: _txt(Vector2(c.x, Z.y - 100), "%s %s" % [Settings.key("use"), {"slide": "скатиться с горки", "snowman": "лепить снеговика", "photo": "общий снимок", "salute": "запустить салют", "dance": "танцевать у ёлки", "angel": "снежный ангел"}[g.map().info.use[i][0]]], 19, UI.GOLD, 1)
	if g.phase == "wait" and w().stars: var y := 78.0; for id: int in w().stars: _txt(Vector2(30, y), "★ %d  %s" % [w().stars[id], g.who(id)], 16, UI.GOLD, 0, 650); y += 22.0
