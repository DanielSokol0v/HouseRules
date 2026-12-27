class_name Riddle extends TaskUI
# загадки поместья: правила в окне 760 на 500, предметы рисует RiddleBench. Ответ берётся из Lore
const TEXT := {"clock": ["Часы в холле", "Тяните стрелки мышью"], "piano": ["Рояль", "Сыграйте колыбельную целиком"], "shelf": ["Семейные книги", "Переставьте книги местами"], "dolls": ["Кукольный дом", "Разведите жильцов по комнатам"], "dinner": ["Званый ужин", "Рассадите гостей"], "radio": ["Приёмник", "Крутите ручку и слушайте"], "safe": ["Сейф", "Наберите цифры и поверните колесо"]}
signal loud(r: float)
var sol := {}
var at_: Array = []          # куда поставлена каждая фигура
var spot: Array = []         # места
var good := -1               # сколько верно в последний раз
var hum := 0.0               # как близко волна, 0..1
var _still := 0.0
var _dot := 0.0
var _noise: AudioStreamPlayer
static func ask(k: String, s: Dictionary) -> Riddle: var o := Riddle.new(); o.kind = k; o.sol = s; return o
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_STOP; _f = UI.bold(750)
	match kind:
		"clock": v = [12, 0]
		"piano": _seq = 0
		"safe": v = [0, 0, 0]
		"radio": v = [98.0]; _noise = Snd.play("h_static", -14.0) if not quiet else null
		"shelf":
			v = range(5); v.shuffle(); if v == sol.books: v.reverse()
			for i in 5: spot.append(Vector2(380 + (i - 2) * 120, 268))
			for i in 5: _add(i, spot[v.find(i)], Vector2.ZERO)
		"dinner":
			spot = [Vector2(380, 170), Vector2(475, 255), Vector2(380, 340), Vector2(285, 255)]; var l: Array = sol.seats.duplicate(); l.sort()
			for i in 4: _add(l[i], Vector2([95, 95, 665, 665][i], [190, 370, 190, 370][i]), Vector2.ZERO); at_.append(-1)
		"dolls":
			for i in 6: spot.append(Vector2(380 + (i % 3 - 1) * 172, 208 + (i / 3) * 140))
			for i in 4: _add(i, Vector2([62, 62, 698, 698][i], [210, 380, 210, 380][i]), Vector2.ZERO); at_.append(-1)
	bench = RiddleBench.new(); bench.g = self; add_child(bench); var dim := ColorRect.new(); dim.color = Color(0.01, 0, 0.04, 0.55); dim.set_anchors_preset(Control.PRESET_FULL_RECT); dim.mouse_filter = Control.MOUSE_FILTER_IGNORE; dim.show_behind_parent = true; add_child(dim); _pic.texture = bench.get_texture(); _pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _pic.mouse_filter = Control.MOUSE_FILTER_IGNORE; _pic.show_behind_parent = true; add_child(_pic); _fit()
func _process(d: float) -> void:
	t += d
	if won:
		_wait -= d; if _wait <= 0.0: set_process(false); finished.emit()
	for q: Variant in _flash.keys():
		_flash[q] -= d; if _flash[q] <= 0.0: _flash.erase(q)
	if held >= 0 and not won:
		if pcs: pcs[held].pos = m
		elif kind == "clock":
			var a := (m - Vector2(380, 268)).angle() + PI / 2; var was: Array = v.duplicate()
			if held == 1: v[1] = posmod(roundi(a / TAU * 12.0), 12) * 5
			else: v[0] = posmod(roundi(a / TAU * 12.0) - 1, 12) + 1
			if v != was: Snd.play("h_tick", -8.0, randf_range(0.95, 1.05))
		elif kind == "radio":
			var a := (m - Vector2(510, 372)).angle(); var g := wrapf(a - turn, -PI, PI); turn = a; v[0] = clampf(v[0] + g * 1.6, 87.0, 108.0)
	if kind == "radio":
		hum = clampf(1.0 - absf(v[0] - sol.wave) / 1.6, 0.0, 1.0)
		if _noise: _noise.volume_db = lerpf(-14.0, -34.0, hum); _noise.pitch_scale = 0.8 + 0.4 * fmod(v[0], 1.0)
		if not won and hum > 0.90:
			_still += d; _dot -= d
			if _dot <= 0.0: _dot = 0.36; Snd.play("ask", -18.0, 1.7)
			if _still > 1.6: _win()
		else: _still = maxf(0.0, _still - d)
	_fit(); queue_redraw()
func _exit_tree() -> void: if is_instance_valid(_noise): _noise.queue_free()
func _oops() -> void: _flash[99] = 0.45; Snd.play("no", -8.0); loud.emit(11.0)
func _press() -> void:
	if won: return
	if Rect2(706, 8, 44, 40).has_point(m): closed.emit(); return
	for i in range(pcs.size() - 1, -1, -1):
		if pcs[i].pos.distance_to(m) < (62.0 if kind != "shelf" else 58.0) or (kind == "shelf" and absf(pcs[i].pos.x - m.x) < 46.0 and absf(pcs[i].pos.y - m.y) < 120.0):
			held = i; Snd.play("click", -12.0); return
	match kind:
		"clock":
			var g := m - Vector2(380, 268)
			if g.length() > 205.0: return
			var a := g.angle() + PI / 2; var mh := absf(angle_difference(a, v[0] * TAU / 12.0 + v[1] / 60.0 * TAU / 12.0)); var mm := absf(angle_difference(a, v[1] * TAU / 60.0)); held = 1 if mm < mh or g.length() > 120.0 else 0
		"radio": if m.distance_to(Vector2(510, 372)) < 74.0: held = 0; turn = (m - Vector2(510, 372)).angle()
		"piano":
			for i in 8:
				if absf(m.x - key_x(i)) < 32.0 and m.y > 125.0 and m.y < 385.0:
					_flash[i] = 0.25; Snd.play("h_note", -2.0, pow(2.0, Lore.SEMI[i] / 12.0)); loud.emit(12.0)
					if i == sol.notes[_seq]:
						_seq += 1
						if _seq == 6: _win()
					elif i == sol.notes[0]: _seq = 1
					else:
						if _seq > 2: _flash[99] = 0.45
						_seq = 0
		"safe":
			for i in 3:
				for q in 2:
					if m.distance_to(Vector2(255 + i * 125, 116 if q == 0 else 274)) < 28.0: v[i] = posmod(v[i] + 1 - 2 * q, 10); Snd.play("h_tick", -8.0, 1.3); return
			if m.distance_to(Vector2(380, 365)) < 66.0:
				if v == sol.code: _win()
				else: _oops()
static func key_x(i: int) -> float: return 380.0 + (i - 3.5) * 66.0
func _near(l: Array, r: float) -> int:
	var b := -1; for i in l.size(): var g: float = l[i].distance_to(m); if g < r: r = g; b = i
	return b
func _drop() -> void:
	if held < 0: return
	if kind == "clock":
		if v[0] == sol.time[0] and v[1] == sol.time[1]: _win()
	elif kind == "shelf":
		var to := clampi(roundi((m.x - 380.0) / 120.0) + 2, 0, 4); var from := v.find(held); var o: int = v[to]; v[to] = held; v[from] = o; pcs[held].pos = spot[to]; pcs[o].pos = spot[from]; Snd.play("grab", -14.0, 0.8)
		if v == sol.books: _win()
	elif pcs:
		var s := _near(spot, 78.0 if kind == "dinner" else 74.0); if s >= 0 and s in at_ and at_[held] != s: var o := at_.find(s); at_[o] = -1; pcs[o].pos = pcs[o].home
		at_[held] = s; pcs[held].pos = spot[s] if s >= 0 else pcs[held].home; Snd.play("grab", -14.0, 1.4 if s >= 0 else 0.9)
		if not -1 in at_:
			good = 0
			for i in 4:
				if (kind == "dolls" and at_[i] == sol.dolls[i]) or (kind == "dinner" and sol.seats[at_[i]] == pcs[i].id): good += 1
			if good == 4: _win()
			else: _oops()
	held = -1
func _draw() -> void:
	draw_set_transform(_o(), 0.0, Vector2.ONE * k()); _txt(Vector2(380, 33), TEXT[kind][0], 25, UI.GOLD); var s: String = "Готово!" if won else TEXT[kind][1]
	if not won:
		match kind:
			"clock": s += ". Сейчас %d:%02d" % v
			"radio": s = "Волна %.1f%s" % [v[0], ". Кто-то говорит, не двигайте" if hum > 0.9 else ". Что-то слышно" if hum > 0.0 else ""]
			"dolls", "dinner": if good >= 0: s = "На своих местах: %d из 4" % good
	var w := _f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x; var y := 474.0 if kind == "piano" else 78.0 if kind != "clock" else 484.0
	_box(Rect2(380 - w / 2 - 14, y - 13, w + 28, 26), Color(0.05, 0.02, 0.09, 0.78), Color("8dffb0") if won else Color(1, 0.8, 0.4, 0.35), 13, 1); _txt(Vector2(380, y), s, 16, Color("8dffb0") if won else Color(1, 1, 1, 0.95)); _box(Rect2(706, 12, 40, 38), Color("8a2a44"), Color("ffb0a0", 0.6), 10, 2); _txt(Vector2(726, 30), "×", 27)
	match kind:
		"dolls":
			for i in 6: _txt(spot[i] + Vector2(0, 52), Lore.ROOMS[i], 13, Color(1, 1, 1, 0.85))
			for i in 4: _txt(pcs[i].pos + Vector2(0, 66 if at_[i] < 0 or held == i else -48), Lore.FAMILY[i][3], 13, UI.GOLD)
		"dinner":
			for i in 4: _txt([Vector2(380, 108), Vector2(585, 255), Vector2(380, 436), Vector2(175, 255)][i], Lore.SEATS[i], 14, Color(1, 1, 1, 0.8))
			for i in 4: _txt(pcs[i].pos + Vector2(0, 58), Lore.FAMILY[pcs[i].id][3], 14, UI.GOLD)
		"piano": for i in 6: draw_circle(Vector2(380 + (i - 2.5) * 26, 440), 7, Color("ffd24a") if i < _seq else Color(1, 1, 1, 0.22))
