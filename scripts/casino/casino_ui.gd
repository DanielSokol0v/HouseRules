class_name CasinoUI extends WildUI
# экран казино: кошелёк, событие, подсказка рядом, кнопки у стола, касса, лавка, бар, танец, итоги. Сами игры в мире, не здесь
const LOST := ["на корме у левого борта", "у ящиков на корме", "в самом конце прогулочной палубы", "у шлюпки на палубе", "за стеллажом с посудой", "возле танцпола", "в углу большого зала", "у автоматов справа"]
const HOW := {"roul": "Фишка мышью на число или поле. Правая кнопка вернёт ставки", "craps": "Ставьте на проход и бросайте. 7 или 11 сразу выигрывает, 2, 3, 12 проигрывает, иначе повторите своё число раньше семёрки", "jack": "Наберите больше дилера, но не больше 21", "poker": "Две свои карты и пять общих. Лучшая пятёрка забирает банк", "slot": "Три одинаковых платят больше всего. Меняйте фишку, чтобы ставить больше"}
var menu := ""
var _win := [0, 0.0]
var _note := ["", 0, 0.0]
var _bar_: Control
var _msig := ""
var _step := {}
func c() -> Casino: return g as Casino
func m() -> CasinoMe: return g.me_ as CasinoMe
func busy() -> bool: return g.here() and (panel and g.phase == "wait" or g.phase == "over" or menu != "" or c().seated(Net.me()))
func over() -> bool: var h := get_viewport().gui_get_hovered_control(); return h != null and h.mouse_filter == Control.MOUSE_FILTER_STOP
func tell(t: String, n: int) -> void: _note = [t, n, 4.0]; if n > 0: Snd.play("z_coin", -4.0)
func won(n: int) -> void: _win = [n, 2.6]
func open(k: String) -> void: menu = k; refresh(true)
func phase_(ph: String) -> void: menu = ""; super(ph)
func _input(e: InputEvent) -> void:
	if not visible or e.is_echo(): return
	if menu and (e.is_action_pressed("ui_cancel") or e.is_action_pressed("use")): menu = ""; refresh(true); get_viewport().set_input_as_handled(); return
	if c().seated(Net.me()): return
	super(e)
func refresh(force := false) -> void:
	visible = g.here(); if not visible: return
	var s := g.phase + menu + str(panel); var v := c().view(Net.me())
	if menu: s += str(c().chips(Net.me()), c().debt(Net.me()), g.pub.get("hat"), g.pub.get("vip"), g.pub.get("ev", {}).get("k", ""))
	elif panel and g.phase == "wait": s += str(g.pub.get("opt"), g.pub.get("until"), g.pub.get("chips", {}).size())
	elif v: s += str(v.i, v.st.get("ph"), v.st.get("turn"), v.st.get("need"), v.st.get("com", []).size() if v.k == "poker" else 0, m().chip, c().chips(Net.me()) / 5, v.st.get("bets", {}).hash() if v.k != "poker" else v.st.get("now", {}).hash(), v.st.get("who"))
	if s == _msig and not force: return
	_msig = s; for q in _big.get_children(): _big.remove_child(q); q.queue_free()
	if g.phase == "over": _over()
	elif menu: call("_m_" + menu)
	elif v: _table(v)
	elif g.phase == "wait" and panel: _wait()
# ---------- доска у входа
func _wait() -> void:
	var o: Dictionary = g.opt.merged(g.pub.get("opt", {}), true); var v := _card(880, Color("c8962a")); _line(v, "БЕЗУМНОЕ КАЗИНО", 34, UI.GOLD, 900); _line(v, "Лайнер «Большой куш», шторм, полночь. Ходите где хотите, садитесь за любой свободный стол", 17, BONE)
	var K := func(k: String) -> String: return Settings.key(k)
	for q: Array in [["Рулетка, очко, покер, кости, автоматы", "подойдите к столу и нажмите %s. Встать: %s" % [K.call("use"), K.call("use")]], ["Кончились деньги", "касса даёт взаймы, но долг вычтут из итога. Ещё можно работать"], ["Работа", "поднос у бара, потерянные часы, танец за деньги, рында над водой"], ["Лавка и бар", "шляпы, пропуск к столам для своих, напитки с характером"], ["Шторм", "качка, темнота, вор, незнакомец в маске и общий банк"]]:
		var h := _row(v, 14); var a := UI.label(q[0], 16, UI.GOLD, 800); a.custom_minimum_size.x = 300; a.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; h.add_child(a); var b := UI.label(q[1], 15, Color("e0d0b8"), 550); b.custom_minimum_size.x = 500; b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; h.add_child(b)
	if Net.is_host():
		_line(v, "Сколько длится вечер", 16, BONE); var h := _row(v); for i in Casino.LENS.size(): _tile(h, "без конца" if i == 0 else "%d минут" % Casino.LENS[i], 150, 42, int(o.get("len", 0)) == i, func() -> void: g.set_opt("len", i))
		var b := _row(v, 14); b.add_child(UI.button("Начать вечер заново" if g.pub.get("until", 0.0) > 0.0 else "Начать вечер", func() -> void: c().do("evening"); panel = false; refresh(true), Color("3a8a5a"))); b.add_child(UI.button("Подвести итоги", func() -> void: c().do("total"), Color("8a6a2a"))); b.add_child(UI.button("В особняк", func() -> void: g.play.move_all("hall"), Color("5a4058")))
	else: _line(v, "Длину вечера выбирает хозяин комнаты, а играть можно уже сейчас", 15, Color("c8b8a0"))
	_row(v).add_child(UI.button("Гулять", func() -> void: panel = false; refresh(true), Color("2a6a8a"))); _line(v, "%s: открыть и спрятать эту доску" % K.call("map"), 14, Color("a89888"))
# ---------- касса, лавка, бар, незнакомец
func _shut(v: Node) -> void: _row(v).add_child(UI.button("Уйти", func() -> void: menu = ""; refresh(true), Color("5a4058")))
func _m_cash() -> void:
	var v := _card(560, Color("c8962a")); var me := Net.me(); var d := c().debt(me); var n := c().chips(me); _line(v, "КАССА", 28, UI.GOLD, 900); _line(v, "Фишек %d, долг %d" % [n, d], 18, BONE); var h := _row(v, 12)
	var b := UI.button("Занять %d (вернуть %d)" % [Casino.LOAN, Casino.OWE], func() -> void: c().do("loan"), Color("8a5a2a")); b.disabled = d + Casino.OWE > Casino.TOPDEBT; h.add_child(b)
	var r := _row(v, 12); for q: int in [100, 500, d]: if q > 0 and (q < d or q == d) and d > 0: var x := UI.button("Вернуть %s" % ("всё" if q == d else str(q)), func() -> void: c().do("repay", [q]), Color("3a7a5a")); x.disabled = n <= 0; r.add_child(x)
	_line(v, "Больше не дадут. Работа: поднос у бара, часы, танец, рында" if b.disabled else "Долг вычтут из вашего результата в конце вечера", 14, Color("c8b8a0")); _shut(v)
func _m_shop() -> void:
	var v := _card(640, Color("8a3ac8")); var me := Net.me(); var n := c().chips(me); _line(v, "ЛАВКА", 28, UI.GOLD, 900); _line(v, "У вас %d" % n, 17, BONE); var own: Array = g.pub.have.get(me, [])
	for i in Casino.HATS.size():
		var q: Array = Casino.HATS[i]; var has: bool = i + 1 in own; var on: bool = g.pub.hat.get(me, 0) == i + 1; var h := _row(v, 12); var l := UI.label(String(q[0])[0].to_upper() + String(q[0]).substr(1), 17, BONE, 650); l.custom_minimum_size.x = 300; h.add_child(l)
		var b := UI.button("снять" if on else "надеть" if has else "купить за %d" % q[1], func() -> void: c().do("hat", [i + 1]), Color("3a7a5a") if has else Color("6a3a8a"), 16); b.custom_minimum_size.x = 190; b.disabled = not has and n < q[1]; h.add_child(b)
	var p := UI.button("Пропуск в ложу для своих: %d" % Casino.PASS if not me in g.pub.vip else "Пропуск в ложу у вас есть", func() -> void: c().do("vip"), Color("a8782a")); p.disabled = me in g.pub.vip or n < Casino.PASS; _row(v).add_child(p); _line(v, "В ложе ставки вдесятеро выше", 14, Color("c8b8a0")); _shut(v)
func _m_bar() -> void:
	var v := _card(640, Color("2a7ac8")); var n := c().chips(Net.me()); var hp := c().ev() == "happy"; _line(v, "БАР", 28, UI.GOLD, 900); _line(v, "У вас %d%s" % [n, ". Сейчас всё за полцены!" if hp else ""], 17, BONE)
	for i in Casino.DRINKS.size():
		var q: Array = Casino.DRINKS[i]; var cost: int = q[1] / (2 if hp else 1); var h := _row(v, 12); var l := UI.label("%s: %s" % [q[0], q[2]], 16, BONE, 600); l.custom_minimum_size.x = 420; h.add_child(l); var b := UI.button("за %d" % cost, func() -> void: c().do("drink", [i]); menu = ""; refresh(true), Color("2a6a8a"), 16); b.custom_minimum_size.x = 110; b.disabled = n < cost; h.add_child(b)
	_line(v, "Напитки действуют чуть больше минуты. После второго начинает покачивать и без шторма", 14, Color("c8b8a0")); _shut(v)
func _m_deal() -> void:
	if c().ev() != "mask": menu = ""; return
	var d: Array = Casino.DEALS[g.pub.ev.deal]; var v := _card(560, Color("c83a8a")); _line(v, d[0].to_upper(), 28, UI.GOLD, 900); _line(v, "«%s»" % d[1], 18, BONE); var h := _row(v, 14); h.add_child(UI.button("По рукам", func() -> void: c().do("deal"); menu = ""; refresh(true), Color("8a2a5a"))); h.add_child(UI.button("Не сегодня", func() -> void: menu = ""; refresh(true), Color("5a4058")))
# ---------- кнопки у стола
func _act(h: Node, t: String, a: Array, col := Color("3a8a5a"), off := false) -> void: var b := UI.button(t, func() -> void: c().do("tab", a), col, 18); b.disabled = off; h.add_child(b)
func _table(w: CasinoView) -> void:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", UI.box(Color(0.06, 0.035, 0.05, 0.86), 16, 2, Color("8a6a2a"), 10)); UI.pin(p, "b"); _big.add_child(p); p.position.y -= 14; var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 6); p.add_child(v); _bar_ = p
	var me := Net.me(); var n := c().chips(me); var ph: String = w.st.ph; var h := _row(v, 10); var least := 100 if w.vip else 5
	if w.k != "poker" and ph in ["bet", "idle", "show"]:
		for i in 4:
			var q: int = CasinoTable.CHIP[i]; if q < least: continue
			var b := UI.button(str(q), func() -> void: m().chip = q; Snd.play("z_chip", -12.0); refresh(), [Color("b03038"), Color("2f8a4a"), Color("22202c"), Color("6a3ab0")][i], 18); b.custom_minimum_size = Vector2(66, 0); b.disabled = n < q; if m().chip == q: b.add_theme_color_override("font_color", UI.GOLD); b.text = "▸ %d" % q
			h.add_child(b)
		if m().chip < least: m().chip = least
	match w.k:
		"roul", "craps":
			if ph == "bet":
				var any := false; for b: Dictionary in w.st.bets.values(): any = any or me in b
				_act(h, "Вернуть ставки", ["clear"], Color("6a4a3a"), not any); _act(h, "Бросать кости!" if w.k == "craps" and w.st.who == me else "Хватит, крутим" if w.k == "roul" else "Готово", ["go"], Color("3a8a5a"), w.st.bets.is_empty() or (w.k == "craps" and w.st.who != me and not any))
		"jack":
			if ph == "bet": _act(h, "Поставить %d" % m().chip, ["bet", m().chip], Color("8a6a2a"), n < m().chip); _act(h, "Вернуть", ["clear"], Color("6a4a3a"), not me in w.st.bets); _act(h, "Раздавайте", ["go"], Color("3a8a5a"), not me in w.st.bets)
			elif ph == "play" and w.st.turn == me: _act(h, "Ещё карту", ["hit"]); _act(h, "Хватит", ["stand"], Color("8a4a3a")); _act(h, "Удвоить", ["double"], Color("8a6a2a"), w.st.hands[me].size() != 2 or n < int(w.st.bets[me]))
		"slot": if ph == "idle": _act(h, "Крутить за %d" % m().chip, ["spin", m().chip], Color("a82a3a"), n < m().chip)
		"poker":
			if ph == "bet" and w.st.turn == me:
				var need: int = mini(n, w.st.need - int(w.st.now.get(me, 0))); var pot := 0; for q: int in w.st.put.values(): pot += q
				_act(h, "Сбросить", ["fold"], Color("8a3a3a")); _act(h, "Пропустить" if need <= 0 else "Уравнять %d" % need, ["call"])
				var up := [int(w.st.raise), maxi(int(w.st.raise), pot / 2 / w.st.bb * w.st.bb), n - need]; for i in 3: if up[i] > 0 and n > need and (i == 0 or up[i] != up[i - 1]): _act(h, "Ва-банк" if i == 2 else "Поднять на %d" % up[i], ["raise", up[i]], Color("8a6a2a") if i < 2 else Color("a82a3a"), n < need + int(w.st.raise) and i < 2)
	h.add_child(UI.button("Встать (%s)" % Settings.key("use"), func() -> void: c().do("rise"), Color("4a4058"), 18)); var how := _line(v, HOW[w.k], 14, Color("c8b8a0"), 550); how.custom_minimum_size.x = 720
func main_key() -> void:   # пробел: самое очевидное действие
	var w := c().view(Net.me()); if w == null: return
	var ph: String = w.st.ph; match w.k:
		"slot": if ph == "idle": c().do("tab", ["spin", m().chip])
		"poker": if w.st.turn == Net.me(): c().do("tab", ["call"])
		"jack": c().do("tab", ["hit"] if ph == "play" else ["go"])
		_: c().do("tab", ["go"])
# ---------- итоги
func _over() -> void:
	var r: Dictionary = g.pub.get("res", {}); if not r.has("l"): return
	var v := _card(820, UI.GOLD); _line(v, "ВЕЧЕР ОКОНЧЕН", 34, UI.GOLD, 900); if r.l: _line(v, "Богаче всех %s" % r.l[0].n, 20, BONE)
	var gr := GridContainer.new(); gr.columns = 6; gr.add_theme_constant_override("h_separation", 22); gr.add_theme_constant_override("v_separation", 4); gr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; v.add_child(gr); for q: String in ["", "", "фишки", "долг", "итог", "лучший выигрыш"]: gr.add_child(UI.label(q, 14, Color("a89888"), 600))
	for q: Dictionary in r.l: gr.add_child(DecoyUI.Face.make(q.kind, 32)); gr.add_child(UI.label(q.n, 18, UI.GOLD if q == r.l[0] else BONE, 700)); for x: int in [q.chips, q.debt, q.net, q.s.get("best", 0)]: gr.add_child(UI.label(str(x), 18, BONE, 650))
	var tl := []; for q: Array in [["job", "самый трудолюбивый"], ["lose", "щедрее всех к казино"], ["best", "поймал удачу за хвост"]]:
		var b: Dictionary = {}; for x: Dictionary in r.l: if int(x.s.get(q[0], 0)) > int(b.get("s", {}).get(q[0], 0)): b = x
		if b: tl.append("%s: %s" % [q[1], b.n])
	_line(v, "    ".join(tl), 15, Color("d8c0a0")); var h := _row(v, 14); if Net.is_host(): h.add_child(UI.button(g.words.again, func() -> void: g.again(), Color("3a8a5a"))); h.add_child(UI.button("В особняк", func() -> void: g.play.move_all("hall"), Color("5a4058")))
	else: _line(v, g.words.soon, 15, Color("a89888"))
# ---------- танец: стрелки в такт
func dance_key(e: InputEvent) -> bool:
	var q: Dictionary = g.pub.get("dance", {}); if not q or not Net.me() in q.who or g.clock > float(q.t0) + q.seq.size() * Casino.BEAT + 0.3: return false
	for i in 4: if e.is_action_pressed(["left", "fwd", "back", "right"][i]):
		var t := g.clock - float(q.t0); var n := roundi(t / Casino.BEAT); if n >= 0 and n < q.seq.size() and not n in _step: _step[n] = q.seq[n] == i and absf(t - n * Casino.BEAT) < 0.24; c().do("step", [n, i, g.clock]); Snd.play("z_step" if _step[n] else "z_miss", -6.0, 1.0 + i * 0.08); g.play.me().emote(["dance", "spin", "robot", "cheer"][i] if _step[n] else "cower")
		return t > -1.0
	return false
func _process(d: float) -> void:
	super(d); if not visible: return
	_win[1] = maxf(0.0, _win[1] - d); _note[2] = maxf(0.0, _note[2] - d); if g.pub.get("dance", {}).is_empty(): _step = {}
	refresh()
	if menu in ["cash", "shop", "bar"] and not c().near(Net.me(), menu, 5.0): menu = ""; refresh(true)
func _paint() -> void:
	if not g.here() or g.phase == "over": return
	var w := c().view(Net.me()); if w == null: super()
	var Z := _hud.size; var x := Z / 2; var me := Net.me(); var n := c().chips(me)
	# кошелёк
	_hud.draw_style_box(UI.box(Color(0.06, 0.035, 0.05, 0.82), 14, 2, Color("8a6a2a"), 0), Rect2(20, 66, 250, 60 if c().debt(me) == 0 else 86)); _hud.draw_circle(Vector2(52, 96), 19, Color("b03038")); _hud.draw_arc(Vector2(52, 96), 15, 0, TAU, 28, Color.WHITE, 3.0, true); _txt(Vector2(84, 108), str(n), 34, UI.GOLD, 0, 900); if c().debt(me): _txt(Vector2(84, 138), "долг %d" % c().debt(me), 16, Color("ff8a7a"), 0, 650)
	_txt(Vector2(24, 176 if c().debt(me) else 150), "Большой куш: %d" % g.pub.get("jack", 0), 15, Color("ffd27a"), 0, 650); var ids: Array = g.pub.get("chips", {}).keys(); ids.sort_custom(func(a: int, b: int) -> bool: return c().net(a) > c().net(b)); var y := 40.0
	for id: int in ids.slice(0, 12): _txt(Vector2(Z.x - 24, y), "%s   %d" % [g.who(id), c().net(id)], 16, UI.GOLD if id == me else BONE, 2, 650); y += 22.0
	if float(g.pub.get("until", 0.0)) > 0.0: var t := maxf(0.0, float(g.pub.until) - g.clock); _txt(Vector2(x.x, 34), clock_(t), 26, UI.GOLD if t > 60.0 else Color("ff7a5a"), 1, 850)
	var e := c().ev(); if e: var q: Dictionary = g.pub.ev; var k := clampf((float(q.t1) - g.clock) / maxf(1.0, float(q.t1) - float(q.t0)), 0.0, 1.0); _txt(Vector2(x.x, 64), Casino.EV[e][1], 20, Color("ffb060"), 1, 850); _bar(Rect2(x.x - 110, 74, 220, 7), k, Color("ffb060")); if e == "storm": _bar(Rect2(x.x - 150, 92, 300, 14), clampf(float(q.got) / q.goal, 0, 1), Color("5ab8ff")); _txt(Vector2(x.x, 126), "общий банк %d из %d" % [q.got, q.goal], 15, BONE, 1)
	if e == "happy": _txt(Vector2(x.x, 104), "выигрыши ×1,5", 15, UI.GOLD, 1)
	if w: _seat_text(w, Z)
	elif not busy():
		var h := m().hint; if h: _txt(Vector2(x.x, Z.y - 104), h[2], 20, UI.GOLD, 1)
		if n < 5: _txt(Vector2(x.x, Z.y - 132), "Карман пуст. Касса даст взаймы, а в баре ждёт поднос", 17, Color("ff9a7a"), 1)
		var L := c().deck(); if me in g.pub.get("job", {}): var j: Array = g.pub.job[me]; _point(L.guest(j[0], g.clock)[0] + Vector3(0, 1.6, 0), "напиток, ещё %d" % j[1], UI.GOLD, Z)
		var it := g.me_.b().item() if g.me_.b() else null; if it and it.k == "watch" and g.pub.lost: _point(L.guest(g.pub.lost.g, g.clock)[0] + Vector3(0, 1.6, 0), "хозяйка часов", UI.GOLD, Z)
		if e == "mask" and not me in g.pub.ev.done: _point(WildPlace.v(g.pub.ev.at) + Vector3(0, 1.8, 0), "незнакомец", Color("ff8ad0"), Z)
		if e == "thief": _point(L.guest(-1, g.clock)[0] + Vector3(0, 1.7, 0), "вор", Color("ff6a5a"), Z)
	_dance(Z)
	if w and _word[1] > 0.0: _txt(Vector2(x.x, Z.y * 0.62), _word[0], 21, Color(_word[2], minf(1.0, _word[1] * 3.0)), 1)
	if w and _head[2] > 0.0: var al := minf(1.0, _head[2] * 2.0); _txt(Vector2(x.x, Z.y * 0.24), _head[0], 42, Color(_head[3], al), 1, 900); _txt(Vector2(x.x, Z.y * 0.24 + 32), _head[1], 18, Color(1, 1, 1, al), 1)
	if _win[1] > 0.0: var k := minf(1.0, _win[1] * 1.6); _txt(Vector2(x.x, Z.y * 0.36 - (2.6 - _win[1]) * 16.0), "%+d" % _win[0], 54 if _win[0] > 0 else 38, Color(UI.GOLD if _win[0] > 0 else Color("d88a7a"), k), 1, 900)
	if _note[2] > 0.0: _txt(Vector2(x.x, Z.y * 0.70), _note[0] + ("  %+d" % _note[1] if _note[1] else ""), 21, Color(UI.GOLD if _note[1] >= 0 else Color("ff9a8a"), minf(1.0, _note[2] * 2.0)), 1)
func _seat_text(w: CasinoView, Z: Vector2) -> void:   # одна строка: что сейчас происходит
	var st := w.st; var ph: String = st.ph; var me := Net.me(); var t := ""; var y := Z.y - (_bar_.size.y + 34 if is_instance_valid(_bar_) else 130.0); var sec := ceili(w.left)
	match w.k:
		"roul": t = "Делайте ставки" + (", %d" % sec if w.left > 0.0 else "") if ph == "bet" else "Ставок больше нет" if ph == "spin" else "Выпало %d, %s" % [st.n, "зеро" if st.n == 0 else "красное" if st.n in Luck.RED else "чёрное"]
		"craps": var s: int = st.dice[0] + st.dice[1]; t = ("Бросает %s" % g.who(st.who) if st.who else "Сделайте ставку, и кости ваши") + (", %d" % sec if w.left > 0.0 else "") + (". Повторите %d раньше семёрки" % st.point if st.point else "") if ph == "bet" else "Кости летят" if ph == "roll" else "Выпало %d%s" % [s, ". Теперь цель %d" % s if st.point == s else ""]
		"jack":
			var h: Array = st.hands.get(me, []); var mine := "У вас %d" % Luck.jack(h)[0] if h else ""; var D: Array = st.dl.filter(func(q: int) -> bool: return q >= 0)
			t = "Ставка %d" % st.bets.get(me, 0) + (", раздача через %d" % sec if w.left > 0.0 else ". Нажмите на стол или кнопку") if ph == "bet" else mine + (". Ваш ход, %d" % sec if st.turn == me else ". Ходит %s" % g.who(st.turn) if st.turn else "") + (". У дилера %d" % Luck.jack(D)[0] if D else "")
			if ph == "done" and h: var a: int = Luck.jack(h)[0]; t = "Перебор: %d" % a if a > 21 else "Очко!" if Luck.natural(h) else "%d против %d у дилера" % [a, Luck.jack(D)[0]]
		"slot": t = "" if ph == "idle" else "Крутится" if ph == "spin" else "Бонус! Выберите сундук" if ph == "bonus" else ("Выигрыш %d" % st.win if st.win else "Мимо")
		"poker":
			var pot := 0; for q: int in st.put.values(): pot += q
			var h := w.mine if w.mine and me in st.ord and not me in st.out else []; var name_ := Luck.hand_name(Luck.best(h + st.com)) if h and st.com.size() >= 3 else ""; var who_ := func(id: int) -> String: return g.who(id) if id > 0 else st.names.get(id, "гость")
			t = "Ждём раздачу" if ph == "wait" else "Банк %d" % pot + (". У вас %s" % name_ if name_ else "") + (". Ваш ход, %d" % sec if st.turn == me else ". Думает %s" % who_.call(st.turn) if st.turn else "")
			if ph == "done":
				var l := []; for id: int in st.win: l.append("%s забирает %d%s" % [who_.call(id), st.win[id], " (%s)" % st.get("names_", {})[id] if id in st.get("names_", {}) else ""])
				t = ". ".join(l) if ph == "done" else t
			for j in w.seats.size():   # имена и деньги над местами
				var id: int = w.seats[j]; if id == 0 or id == me: continue
				var cam := get_viewport().get_camera_3d(); var o := w.global_transform * (w.spot(j, 860) + Vector3(0, 0.05, 0)); if cam and not cam.is_position_behind(o): var p := cam.unproject_position(o) * Z / get_viewport_rect().size; _txt(p, "%s  %d%s" % [who_.call(id), c().chips(id) if id > 0 else st.purse.get(id, 0), "  пас" if id in st.out else ""], 15, UI.GOLD if st.turn == id else BONE, 1, 650)
	if t: _txt(Vector2(Z.x / 2, y), t, 23, UI.GOLD, 1, 800)
	if w.k == "roul" and st.get("hist", []): for i in st.hist.size(): var q: int = st.hist[i]; var p := Vector2(Z.x / 2 - 154 + i * 28, 150); _hud.draw_circle(p, 12.0, Color("177a4e") if q == 0 else Color("c22a34") if q in Luck.RED else Color("16141c")); _txt(p + Vector2(0, 5), str(q), 13, Color.WHITE, 1)
func _dance(Z: Vector2) -> void:
	var q: Dictionary = g.pub.get("dance", {}); if not q or not Net.me() in q.who: return
	var t := g.clock - float(q.t0); var o := Vector2(Z.x / 2, Z.y * 0.80); _hud.draw_style_box(UI.box(Color(0.06, 0.03, 0.09, 0.8), 14, 2, Color("ff5ab0"), 0), Rect2(o - Vector2(330, 36), Vector2(660, 72))); _hud.draw_arc(o, 27, 0, TAU, 36, UI.GOLD, 4.0, true); if t < 0.0: _txt(o + Vector2(0, -50), "Танец через %d. Жмите в такт: %s %s %s %s" % [ceili(-t), Settings.key("left"), Settings.key("fwd"), Settings.key("back"), Settings.key("right")], 18, UI.GOLD, 1)
	for i in q.seq.size():
		var x: float = (i * Casino.BEAT - t) * 150.0; if absf(x) > 310.0: continue
		var p := o + Vector2(x, 0); var a: float = [PI, -PI / 2, PI / 2, 0.0][q.seq[i]]; var col: Color = [Color("ff5a7a"), Color("5ad0ff"), Color("ffd24a"), Color("8af07a")][q.seq[i]]; if i in _step: col = Color(1, 1, 1, 0.9) if _step[i] else Color(0.4, 0.3, 0.35)
		var P := PackedVector2Array(); for v: Vector2 in [Vector2(20, 0), Vector2(0, -17), Vector2(0, -7), Vector2(-17, -7), Vector2(-17, 7), Vector2(0, 7), Vector2(0, 17)]: P.append(p + v.rotated(a))
		_hud.draw_colored_polygon(P, col)
