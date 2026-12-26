class_name TaskUI extends Control
# мини-игры заданий: всё рисуется в окне 760 на 500, мышь тянет, крутит и нажимает
signal finished
signal closed
const INFO := {"wires": ["Провода", "Соедините концы одного цвета"], "fuses": ["Предохранители", "Щёлкайте, пока ряды не совпадут с лампами сверху"], "lights": ["Свет на сцене", "Поставьте каждый прожектор на золотую метку"], "curtain": ["Занавес", "Зажмите ручку и крутите по кругу"], "gears": ["Механизм сцены", "Посадите шестерни на свои оси"],
	"makeup": ["Грим по фото", "Соберите лицо как на фотографии"], "mirror": ["Разбитое зеркало", "Верните осколки на место"], "dress": ["Костюмы", "Разложите вещи по коробкам с их силуэтом"], "boxes": ["Поиск в ящиках", "Найдите нужный предмет"], "keys": ["Ключи", "Подберите ключ к замку"], "gen": ["Генератор", "Нажмите, когда стрелка в зелёном. Три раза"],
	"sound": ["Настройка звука", "Совместите свою волну с зелёной"], "noise": ["Помехи", "Повторите мелодию"], "decor": ["Декорации", "Расставьте декорации по чертежу"], "board": ["Рубильники", "Опустите рычаги по порядку номеров"], "valve": ["Вентиль давления", "Зажмите вентиль и крутите"], "prop": ["Реквизит", "Отнесите луну со склада на сцену"], "posters": ["Старые афиши", "Сорвите три афиши в коридорах"]}
const COL: Array[Color] = [Color("ff5a5a"), Color("ffd24a"), Color("5ab4ff"), Color("5fe08a"), Color("d07aff"), Color("ff9a4a")]
const W := Vector2(760, 500)
var kind := "wires"
var pcs: Array[Dictionary] = []   # фишки: pos, home, to, id, on
var v: Array = []                 # значения ручек
var aim: Array = []               # чего добиваемся
var held := -1
var m := Vector2.ZERO
var t := 0.0
var turn := 0.0
var won := false
var _wait := 0.0
var _seq := 0
var _flash := {}
var _f: Font
var tx: Texture2D = load("res://art/tex/portraits.res")   # держим, иначе картинка выгрузится
static func make(k: String) -> TaskUI:
	var o := TaskUI.new(); o.kind = k; return o
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_STOP; _f = UI.bold(750); var ix: Array = range(4); ix.shuffle()
	match kind:
		"wires": for i in 4: _add(i, Vector2(120, 140 + i * 85), Vector2(640, 140 + ix[i] * 85))
		"gears": for i in 3: _add(i, Vector2(150 + (ix.filter(func(q: int) -> bool: return q < 3).find(i)) * 230, 405), [Vector2(255, 215), Vector2(392, 178), Vector2(490, 250)][i])
		"mirror":
			var a: Array = range(6); a.shuffle(); v = [randi() % 8]
			for i in 6: _add(i, Vector2([110, 150, 110, 650, 610, 650][a[i]], [150, 280, 410, 150, 280, 410][a[i]]), Vector2(290 + i % 2 * 180, 145 + i / 2 * 130))
		"dress", "decor": for i in 4: _add(i, Vector2(130 + ix[i] * 165, 415), Vector2(130 + i * 165, 190) if kind == "dress" else [Vector2(580, 185), Vector2(170, 240), Vector2(410, 242), Vector2(290, 165)][i])
		"keys":
			v = [randi() % 5]
			for i in 5: _add(i, Vector2(120 + i * 130, 400), Vector2(380, 190) if i == v[0] else Vector2(-999, 0))
		"lights": for i in 4: aim.append(randf_range(0.2, 0.95)); v.append(0.05)
		"sound": aim = [randf_range(0.35, 0.95), randf_range(0.3, 0.9)]; v = [0.1, 0.05]
		"makeup": aim = [randi() % 4, randi() % 4, randi() % 4]; v = [(aim[0] + 1 + randi() % 3) % 4, (aim[1] + 1 + randi() % 3) % 4, (aim[2] + 1 + randi() % 3) % 4]
		"fuses":
			for i in 10: aim.append(randi() % 2); v.append(randi() % 2)
			v[3] = 1 - aim[3]; v[7] = 1 - aim[7]
		"board": aim = range(5); aim.shuffle(); v = [0, 0, 0, 0, 0]
		"boxes": v = [0, 0, 0, 0, 0, 0, 0, 0]; aim = [randi() % 4, randi() % 8]
		"noise": for i in 4: aim.append(randi() % 4)
		"gen": v = [0]
	if kind == "noise": _play()
func _add(i: int, home: Vector2, to: Vector2) -> void:
	pcs.append({"id": i, "pos": home, "home": home, "to": to, "on": false})
func _o() -> Vector2: return (get_viewport_rect().size - W) / 2
func _win() -> void:
	if won: return
	won = true; Snd.play("yes", -4.0); _wait = 0.7
func _process(d: float) -> void:
	t += d
	if won: _wait -= d; if _wait <= 0.0: set_process(false); finished.emit()
	for k: int in _flash.keys(): _flash[k] -= d; if _flash[k] <= 0.0: _flash.erase(k)
	if held >= 0 and not won:
		if pcs: pcs[held].pos = m
		elif kind == "lights":
			v[held] = clampf((385.0 - m.y) / 250.0, 0, 1)
			if v.size() == 4 and range(4).all(func(i: int) -> bool: return absf(v[i] - aim[i]) < 0.045): _win()
		elif kind == "sound":
			v[held] = clampf((m.x - 200.0) / 420.0, 0, 1)
			if absf(v[0] - aim[0]) < 0.035 and absf(v[1] - aim[1]) < 0.03: _win()
		elif kind in ["curtain", "valve"]:
			var a := (m - Vector2(380, 290)).angle(); var g := wrapf(a - turn, -PI, PI); turn = a; var was: float = v[0] if v else 0.0; v = [was + absf(minf(g, 0.6))]
			if int(was) != int(v[0]): Snd.play("creak", -16.0, 1.8)
			if v[0] > (14.0 if kind == "valve" else 20.0): _win()
	queue_redraw()
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouse: m = e.position - _o()
	if won or not e is InputEventMouseButton or e.button_index != MOUSE_BUTTON_LEFT: return
	if e.pressed: _press()
	else: _drop()
func _unhandled_key_input(e: InputEvent) -> void:
	if e.pressed and not e.is_echo() and kind == "gen" and e.physical_keycode == KEY_SPACE: _press(); get_viewport().set_input_as_handled()
func _press() -> void:
	if Rect2(706, 8, 44, 40).has_point(m): closed.emit(); return
	for i in range(pcs.size() - 1, -1, -1):
		if not pcs[i].on and pcs[i].pos.distance_to(m) < 58.0: held = i; Snd.play("click", -12.0); return
	match kind:
		"lights": for i in 4: if absf(m.x - (170 + i * 140)) < 50 and m.y > 110: held = i
		"sound": for i in 2: if absf(m.y - (365 + i * 60)) < 28: held = i
		"curtain", "valve": if m.distance_to(Vector2(380, 290)) < 190: held = 0; turn = (m - Vector2(380, 290)).angle()
		"makeup":
			for i in 3: for q in 2: if m.distance_to(Vector2([420, 700][q], 170 + i * 95)) < 32: v[i] = posmod(v[i] + q * 2 - 1, 4); Snd.play("click", -10.0)
			if v == aim: _win()
		"fuses":
			for i in 10: if Rect2(110 + i % 5 * 115, 190 + i / 5 * 140, 80, 110).has_point(m): v[i] = 1 - v[i]; Snd.play("click", -8.0, 0.8)
			if v == aim: _win()
		"board":
			for i in 5:
				if absf(m.x - (150 + i * 115)) < 45 and m.y > 130 and not v[i]:
					if aim[i] == _seq: v[i] = 1; _seq += 1; Snd.play("zap", -14.0, 1.0 + _seq * 0.1)
					else: v = [0, 0, 0, 0, 0]; _seq = 0; _flash[99] = 0.4; Snd.play("no", -8.0)
			if _seq == 5: _win()
		"boxes":
			for i in 8:
				if Rect2(90 + i % 4 * 150, 165 + i / 4 * 160, 130, 130).has_point(m) and not v[i]: v[i] = 1; Snd.play("knock", -10.0, 1.3); if i == aim[1]: _win()
		"gen":
			if absf(_needle()) < 0.22:
				v[0] += 1
				Snd.play("engine", -14.0, 1.0 + v[0] * 0.2)
				if v[0] >= 3: _win()
			else: v[0] = maxi(0, v[0] - 1); _flash[99] = 0.4; Snd.play("no", -10.0)
		"noise":
			if _wait > 0.0 or _seq < 0: return
			for i in 4:
				if m.distance_to(_pad(i)) < 62:
					_tone(i)
					if aim[_seq] == i:
						_seq += 1
						if _seq == aim.size(): _win()
					else: _seq = -1; Snd.play("no", -8.0); _play()
func _drop() -> void:
	if held >= 0 and pcs:
		var p := pcs[held]
		if p.pos.distance_to(p.to) < 48.0: p.pos = p.to; p.on = true; Snd.play("grab", -14.0, 1.6)
		else: p.pos = p.home; if kind == "keys": Snd.play("no", -14.0)
		if kind == "keys" and p.on or pcs.all(func(q: Dictionary) -> bool: return q.on): _win()
	held = -1
func _needle() -> float: return sin(t * (2.4 + (0.7 * v[0] if v else 0.0)))
func _pad(i: int) -> Vector2: return Vector2(380, 290) + Vector2.from_angle(i * PI / 2 - PI / 2) * 115.0
func _tone(i: int) -> void: _flash[i] = 0.32; Snd.play("ask", -14.0, [0.8, 1.0, 1.2, 1.5][i])
func _play() -> void:
	_seq = -1; await get_tree().create_timer(0.8).timeout
	for i: int in aim:
		if not is_inside_tree(): return
		_tone(i); await get_tree().create_timer(0.48).timeout
	_seq = 0
# рисование
func _txt(p: Vector2, s: String, z := 18, c := Color.WHITE) -> void:
	var w := _f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x; draw_string(_f, p - Vector2(w / 2, -z * 0.35), s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, c)
func _box(r: Rect2, c: Color, b := Color(0, 0, 0, 0), rad := 12, w := 3) -> void: draw_style_box(UI.box(c, rad, w if b.a > 0 else 0, b, 0), r)
func _gear(p: Vector2, r: float, c: Color, a: float, line := false) -> void:
	var q := PackedVector2Array(); var n := int(r / 6.5)
	for i in n * 4: q.append(p + Vector2.from_angle(a + i * TAU / (n * 4)) * (r if i % 4 < 2 else r * 0.80))
	if line: q.append(q[0]); draw_polyline(q, c, 2.5, true)
	else: draw_colored_polygon(q, c); draw_arc(p, r * 0.58, 0, TAU, 32, c.darkened(0.3), 5.0, true); draw_circle(p, r * 0.2, UI.INK)
func _thing(i: int, p: Vector2, c: Color, k := 1.0) -> void:   # 0 шляпа 1 рубашка 2 ключ-маска 3 сапог
	var P := [[[-40, 18], [40, 18], [40, 8], [22, 8], [18, -34], [-18, -34], [-22, 8], [-40, 8]], [[-18, -34], [18, -34], [44, -14], [32, 6], [22, -4], [22, 38], [-22, 38], [-22, -4], [-32, 6], [-44, -14]], [[-14, -36], [14, -36], [18, -10], [42, 34], [-42, 34], [-18, -10]], [[-22, -36], [8, -36], [8, 6], [40, 18], [40, 34], [-22, 34]]]
	var q := PackedVector2Array()
	for z: Array in P[i]: q.append(p + Vector2(z[0], z[1]) * k)
	draw_colored_polygon(q, c); q.append(q[0]); draw_polyline(q, c.lightened(0.3), 2.0, true)
func _deco(i: int, p: Vector2, c: Color) -> void:   # декорации: луна, ёлка, замок, звезда
	if i == 0: draw_circle(p, 40, c); draw_circle(p + Vector2(12, -8), 8, c.darkened(0.15)); draw_circle(p + Vector2(-14, 10), 11, c.darkened(0.15))
	elif i == 3:
		var q := PackedVector2Array()
		for z in 10: q.append(p + Vector2.from_angle(z * PI / 5 - PI / 2) * (36.0 if z % 2 == 0 else 15.0))
		draw_colored_polygon(q, c)
	else:
		var P := [[[-10, 50], [-10, 30], [-42, 30], [-20, 0], [-32, 0], [-10, -28], [-16, -28], [0, -54], [16, -28], [10, -28], [32, 0], [20, 0], [42, 30], [10, 30], [10, 50]], [[-52, 48], [-52, -20], [-40, -20], [-40, -8], [-28, -8], [-28, -20], [-16, -20], [-16, 4], [16, 4], [16, -48], [28, -48], [28, -36], [40, -36], [40, -48], [52, -48], [52, 48]]]
		var q := PackedVector2Array()
		for z: Array in P[i - 1]: q.append(p + Vector2(z[0], z[1]))
		draw_colored_polygon(q, c)
func _key(i: int, p: Vector2, c: Color) -> void:
	draw_arc(p + Vector2(0, -34), 20, 0, TAU, 28, c, 8.0, true); draw_line(p + Vector2(0, -14), p + Vector2(0, 52), c, 8.0)
	for z: int in [[1, 0, 2], [2, 1, 0], [0, 2, 2], [2, 0, 1], [1, 2, 1]][i].size(): var w: int = [[1, 0, 2], [2, 1, 0], [0, 2, 2], [2, 0, 1], [1, 2, 1]][i][z]; draw_rect(Rect2(p.x + 3, p.y + 14 + z * 14, 8 + w * 10, 9), c)
func _face(o: Vector2, a: Array) -> void:
	draw_circle(o, 88, Color("f2d6b8")); for q in [-1, 1]: draw_circle(o + Vector2(q * 32, -14), 15, Color.WHITE); draw_circle(o + Vector2(q * 32, -12), 8, UI.INK)
	for q in [-1, 1]:
		var b := o + Vector2(q * 32, -46); var c := Color("4a2a20")
		match int(a[0]): 
			0: draw_line(b + Vector2(-16, 0), b + Vector2(16, 0), c, 7)
			1: draw_line(b + Vector2(-16 * q, 9), b + Vector2(16 * q, -7), c, 7)
			2: draw_arc(b + Vector2(0, 10), 18, PI + 0.4, TAU - 0.4, 12, c, 7)
			3: draw_line(b + Vector2(-16 * q, -9), b + Vector2(16 * q, 6), c, 7)
	match int(a[1]):
		0: draw_circle(o + Vector2(0, 14), 17, Color("e0303a"))
		1: draw_colored_polygon(PackedVector2Array([o + Vector2(0, -8), o + Vector2(16, 26), o + Vector2(-16, 26)]), Color("e8a050"))
		2: draw_circle(o + Vector2(0, 16), 9, Color("3a6fd0"))
		3: draw_rect(Rect2(o + Vector2(-9, -4), Vector2(18, 30)), Color("4fae6a"))
	var L := o + Vector2(0, 46)
	match int(a[2]):
		0: draw_arc(L - Vector2(0, 16), 32, 0.35, PI - 0.35, 20, Color("c0202c"), 9, true)
		1: draw_arc(L + Vector2(0, 26), 30, PI + 0.4, TAU - 0.4, 20, Color("7a2a8a"), 9, true)
		2: draw_circle(L + Vector2(0, 4), 13, Color("c0202c"))
		3: draw_line(L + Vector2(-28, 4), L + Vector2(28, 4), Color("3a3a4a"), 9)
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), Color(0.01, 0, 0.04, 0.55)); draw_set_transform(_o()); _box(Rect2(Vector2.ZERO, W), Color("1c1430"), UI.GOLD if won else Color("6a4a3a"), 20, 5); _box(Rect2(14, 60, W.x - 28, W.y - 74), Color("2a2038") if not 99 in _flash else Color("5a2030"), Color("120c24"), 12)
	_txt(Vector2(380, 24), INFO[kind][0], 26, UI.GOLD); _txt(Vector2(380, 84), "Готово!" if won else INFO[kind][1], 18, Color("8dffb0") if won else Color(1, 1, 1, 0.85)); _box(Rect2(706, 8, 44, 40), Color("6a3050"), Color(0, 0, 0, 0), 10); _txt(Vector2(728, 27), "×", 28)
	match kind:
		"wires":
			for p in pcs:
				var c := COL[p.id]; _box(Rect2(p.to - Vector2(8, 22), Vector2(90, 44)), c.darkened(0.35), c, 6); _box(Rect2(p.home - Vector2(82, 22), Vector2(90, 44)), c.darkened(0.35), c, 6); var a: Vector2 = p.home; var b: Vector2 = p.pos; var q := PackedVector2Array()
				for i in 25: var u := i / 24.0; q.append(a.bezier_interpolate(a + Vector2(130, 50), b - Vector2(130, -50), b, u) if a != b else a)
				if a != b: draw_polyline(q, UI.INK, 17, true); draw_polyline(q, c, 11, true)
				draw_circle(b, 15, c.lightened(0.2)); _txt(p.home - Vector2(50, 0), str(p.id + 1), 18); _txt(p.to + Vector2(50, 0), str(p.id + 1), 18)
		"gears":
			for p in pcs: _gear(p.to, [84.0, 56.0, 70.0][p.id], Color(1, 1, 1, 0.35), 0.0, true); draw_circle(p.to, 9, Color("b8a080"))
			for p in pcs: _gear(p.pos, [84.0, 56.0, 70.0][p.id], [Color("d8a040"), Color("a8b0c8"), Color("b8704a")][p.id], t * [1.0, -1.5, 1.2][p.id] if won else 0.0)
		"mirror":
			_box(Rect2(190, 72, 380, 406), Color("0e0a18"), UI.GOLD, 8, 5); var z := tx.get_size() / Vector2(4, 2)
			for q in [0, 1]:
				for p in pcs:
					if p.on != (q == 0): continue
					var r := Rect2(p.pos - Vector2(88, 63), Vector2(176, 126)); draw_texture_rect_region(tx, r, Rect2(Vector2(v[0] % 4, v[0] / 4) * z + Vector2(p.id % 2, p.id / 2) * z / Vector2(2, 3), z / Vector2(2, 3))); draw_rect(r, Color(0.8, 0.9, 1.0, 0.9 if not won else 0.25), false, 2.0); draw_line(r.position + Vector2(30, 0), r.position + Vector2(0, 40), Color(1, 1, 1, 0.35), 3)
		"dress":
			for p in pcs: _box(Rect2(p.to - Vector2(68, 68), Vector2(136, 136)), Color("4a3428"), Color("8a6a4a"), 8, 4); _thing(p.id, p.to, Color(0, 0, 0, 0.45))
			for p in pcs: _thing(p.id, p.pos, COL[p.id])
		"decor":
			_box(Rect2(60, 105, 640, 205), Color("223a70"), Color("8a1c30"), 6, 6); for p in pcs: _deco(p.id, p.to, Color(1, 1, 1, 0.16))
			for p in pcs: _deco(p.id, p.pos, [Color("f0d890"), Color("3f8a5a"), Color("9a90a8"), Color("ffd24a")][p.id])
		"keys":
			_box(Rect2(290, 110, 180, 170), Color("8a6a30"), UI.GOLD, 16, 5); _key(v[0], Vector2(380, 190), Color(0.05, 0.03, 0.05)); for p in pcs: _key(p.id, p.pos, Color("e8c060") if p.id % 2 else Color("c8ccd8"))
		"lights":
			for i in 4:
				var x := 170 + i * 140; var c := COL[i]; draw_colored_polygon(PackedVector2Array([Vector2(x - 12, 112), Vector2(x + 12, 112), Vector2(x + 44, 160), Vector2(x - 44, 160)]), Color(c, 0.1 + 0.8 * v[i])); _box(Rect2(x - 7, 135, 14, 250), Color("120c24"), Color("4a4060"), 7, 2); var ay: float = 385 - aim[i] * 250
				draw_line(Vector2(x - 34, ay), Vector2(x + 34, ay), UI.GOLD, 4); _box(Rect2(x - 30, 385 - v[i] * 250 - 13, 60, 26), c if absf(v[i] - aim[i]) < 0.045 else c.darkened(0.45), Color.WHITE, 8, 2); _txt(Vector2(x, 430), str(i + 1), 20)
		"sound":
			_box(Rect2(70, 110, 620, 210), Color("08140e"), Color("3a6a4a"), 10, 3)
			for q in 2:
				var a: Array = aim if q == 0 else v; var l := PackedVector2Array()
				for i in 121: l.append(Vector2(80 + i * 5, 215 + sin(i * 0.05 * (1.0 + a[0] * 6.0) + t * 3.0) * (8.0 + a[1] * 85.0)))
				draw_polyline(l, Color("4dff8f", 0.55) if q == 0 else UI.GOLD, 7 if q == 0 else 3, true)
			for i in 2: _txt(Vector2(125, 365 + i * 60), ["Частота", "Сила"][i], 17); _box(Rect2(200, 359 + i * 60, 420, 12), Color("120c24"), Color("4a4060"), 6, 2); draw_circle(Vector2(200 + v[i] * 420, 365 + i * 60), 17, UI.GOLD)
		"makeup":
			_box(Rect2(50, 120, 240, 270), Color("e8e0d0"), Color("b8a890"), 4, 6); _face(Vector2(170, 245), aim); _txt(Vector2(170, 412), "Фото", 18); _face(Vector2(560, 265), v)
			for i in 3: for q in 2: draw_circle(Vector2([420, 700][q], 170 + i * 95), 27, Color("5a3fd0")); _txt(Vector2([420, 700][q], 170 + i * 95), ["‹", "›"][q], 32)
		"fuses":
			for i in 10:
				var x := 110 + i % 5 * 115; draw_circle(Vector2(x + 25 + (i / 5) * 30, 140), 11, Color("4dff8f") if aim[i] else Color("3a2030")); draw_arc(Vector2(x + 25 + (i / 5) * 30, 140), 11, 0, TAU, 20, Color(1, 1, 1, 0.3), 2)
				var r := Rect2(x, 190 + i / 5 * 140, 80, 110); _box(r, Color("d8d0c0"), Color("4dff8f") if v[i] == aim[i] else Color("8a4040"), 8, 4); _box(Rect2(r.position + Vector2(24, 16 if v[i] else 58), Vector2(32, 38)), Color("3a9a5a") if v[i] else Color("a03040"), Color(0, 0, 0, 0), 6)
			_txt(Vector2(62, 140), "Надо", 16, Color(1, 1, 1, 0.6))
		"board":
			for i in 5: var x := 150 + i * 115; _box(Rect2(x - 38, 140, 76, 270), Color("3a4050"), Color("707890"), 10, 3); _box(Rect2(x - 6, 175, 12, 180), UI.INK, Color(0, 0, 0, 0), 6); var y := 335.0 if v[i] else 195.0; draw_line(Vector2(x, 265), Vector2(x, y), Color("c8ccd8"), 10); draw_circle(Vector2(x, y), 21, Color("4dff8f") if v[i] else Color("e04048")); _txt(Vector2(x, 388), str(aim[i] + 1), 24, UI.GOLD)
		"boxes":
			_txt(Vector2(350, 130), "Ищем:", 20); _thing(aim[0], Vector2(440, 126), UI.GOLD, 0.6)
			for i in 8:
				var r := Rect2(90 + i % 4 * 150, 165 + i / 4 * 160, 130, 130); _box(r, Color("241a14") if v[i] else Color("8a6238"), Color("5a3c20"), 6, 6)
				if v[i]: _thing(aim[0] if i == aim[1] else (aim[0] + 1 + i % 3) % 4, r.get_center(), UI.GOLD if i == aim[1] else Color("6a6070"))
				else: draw_line(r.position + Vector2(8, 8), r.end - Vector2(8, 8), Color("5a3c20"), 8); draw_line(r.position + Vector2(122, 8), r.position + Vector2(8, 122), Color("5a3c20"), 8)
		"gen":
			var o := Vector2(380, 380); draw_arc(o, 200, PI, TAU, 60, Color("4a4060"), 34, true); draw_arc(o, 200, -PI / 2 - 0.22 * 1.35, -PI / 2 + 0.22 * 1.35, 24, Color("4dff8f"), 34, true); draw_line(o, o + Vector2.from_angle(-PI / 2 + _needle() * 1.35) * 205, Color("ff5a5a"), 8, true); draw_circle(o, 24, Color("c8ccd8"))
			for i in 3: draw_circle(Vector2(330 + i * 50, 440), 14, Color("4dff8f") if i < v[0] else UI.INK)
		"noise": for i in 4: draw_circle(_pad(i), 58, COL[i] if i in _flash else COL[i].darkened(0.6)); draw_arc(_pad(i), 58, 0, TAU, 40, COL[i], 4, true); if i == 0: _txt(Vector2(380, 290), "Слушайте" if _seq < 0 else "Ваш ход", 18)
		"curtain", "valve":
			var u: float = clampf((v[0] if v else 0.0) / (14.0 if kind == "valve" else 20.0), 0, 1); var o := Vector2(380, 290); var a: float = v[0] if v else 0.0
			if kind == "curtain": _box(Rect2(30, 105, 700, 370), Color("16305a"), Color(0, 0, 0, 0), 6); for q in 2: _box(Rect2(30 if q == 0 else 380 + 350 * u * 0.85, 105, 350 * (1.0 - u * 0.85), 370), Color("8a1c30"), Color("c03048"), 6, 3)
			for i in 4: draw_line(o, o + Vector2.from_angle(a + i * PI / 2) * 112, Color("c8ccd8"), 13, true)
			draw_arc(o, 115, 0, TAU, 60, Color("d03840") if kind == "valve" else Color("a87040"), 24, true); draw_circle(o, 26, UI.GOLD); draw_circle(o + Vector2.from_angle(a) * 115, 20, UI.GOLD); _box(Rect2(180, 448, 400, 16), UI.INK, Color(0, 0, 0, 0), 8); _box(Rect2(180, 448, 400 * u, 16), Color("4dff8f"), Color(0, 0, 0, 0), 8)
