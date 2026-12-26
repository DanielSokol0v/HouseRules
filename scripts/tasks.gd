class_name TaskUI extends Control
# мини-игры заданий: правила в окне 760 на 500, мышь тянет, крутит и нажимает; сам стол с предметами рисует Bench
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
var bench: Bench
var quiet := false   # только прогреть, без звука
var _pic := TextureRect.new()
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
	bench = Bench.make(self); add_child(bench); var dim := ColorRect.new(); dim.color = Color(0.01, 0, 0.04, 0.6); dim.set_anchors_preset(Control.PRESET_FULL_RECT); dim.mouse_filter = Control.MOUSE_FILTER_IGNORE; dim.show_behind_parent = true; add_child(dim); _pic.texture = bench.get_texture(); _pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _pic.mouse_filter = Control.MOUSE_FILTER_IGNORE; _pic.show_behind_parent = true; add_child(_pic); _fit()
	if kind == "noise" and not quiet: _play()
func _add(i: int, home: Vector2, to: Vector2) -> void:
	pcs.append({"id": i, "pos": home, "home": home, "to": to, "on": false})
func k() -> float: var z := get_viewport_rect().size; return minf(z.x / W.x, z.y / W.y) * 0.92
func _o() -> Vector2: return (get_viewport_rect().size - W * k()) / 2
func _fit() -> void:   # картинка стола ровно по точкам экрана, но не больше 1600
	_pic.position = _o(); _pic.size = W * k(); var px := W * k() * get_viewport().get_final_transform().get_scale() * Gfx.res(); px *= minf(1.0, 1600.0 / px.x); var z := Vector2i(px); if bench.size != z: bench.size = z
func _win() -> void:
	if won: return
	won = true; Snd.play("yes", -4.0); _wait = 1.1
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
	_fit(); queue_redraw()
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouse: m = (e.position - _o()) / k()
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
			for i in 3: for q in 2: if m.distance_to(Vector2([420, 700][q], 170 + i * 95)) < 32: v[i] = posmod(v[i] + q * 2 - 1, 4); _flash[20 + i * 2 + q] = 0.15; Snd.play("click", -10.0)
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
# надписи поверх стола
func _txt(p: Vector2, s: String, z := 18, c := Color.WHITE) -> void:
	var w := _f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x; var q := p - Vector2(w / 2, -z * 0.35); draw_string_outline(_f, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, int(z * 0.3), Color(0.05, 0.02, 0.08, 0.85)); draw_string(_f, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, c)
func _box(r: Rect2, c: Color, b := Color(0, 0, 0, 0), rad := 12, w := 3) -> void: draw_style_box(UI.box(c, rad, w if b.a > 0 else 0, b, 0), r)
func _draw() -> void:
	draw_set_transform(_o(), 0.0, Vector2.ONE * k()); _txt(Vector2(380, 33), INFO[kind][0], 25, UI.GOLD); var s: String = "Готово!" if won else INFO[kind][1]; var w := _f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	_box(Rect2(380 - w / 2 - 14, 68, w + 28, 26), Color(0.05, 0.02, 0.09, 0.78), Color("8dffb0") if won else Color(1, 0.8, 0.4, 0.35), 13, 1); _txt(Vector2(380, 81), s, 16, Color("8dffb0") if won else Color(1, 1, 1, 0.95)); _box(Rect2(706, 12, 40, 38), Color("8a2a44"), Color("ffb0a0", 0.6), 10, 2); _txt(Vector2(726, 30), "×", 27)
	if kind == "noise": _txt(Vector2(380, 290), "Слушайте" if _seq < 0 else "Ваш ход", 15)
	if kind in ["curtain", "valve"]: var u: float = clampf((v[0] if v else 0.0) / (14.0 if kind == "valve" else 20.0), 0, 1); _box(Rect2(180, 446, 400, 16), UI.INK, Color("a08050"), 8, 2); if u > 0.03: _box(Rect2(182, 448, 396 * u, 12), Color("4dff8f"), Color(0, 0, 0, 0), 6)
