extends SceneTree
# рисует сукно столов, карты, числа колеса и символы автоматов -> art/casino/*.png. Окно нужно: godot --path . -s tools/casino_art.gd
const INK := Color("f6e8c4"); const GOLD := Color("e8b850"); const RED := Color("c22a34"); const BLK := Color("16141c"); const GREEN := Color("0f5a3c")
class Pad extends Control:
	var f: Callable
	func _draw() -> void: f.call(self)
var _f := {}
func font(w := 800) -> Font:   # UI здесь нельзя: ему нужны автозагрузки игры
	if not w in _f: var v := FontVariation.new(); v.base_font = load("res://fonts/Inter.woff2"); v.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): w}; _f[w] = v
	return _f[w]
func box(c: Color, r: int, b: int, bc: Color) -> StyleBoxFlat: var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(r); s.set_border_width_all(b); s.border_color = bc; return s
func txt(c: Control, p: Vector2, t: String, z: int, col: Color, w := 800, rot := 0.0) -> void:
	var f := font(w); var s := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, z); c.draw_set_transform(p, rot); c.draw_string(f, Vector2(-s.x / 2, f.get_ascent(z) - s.y / 2), t, HORIZONTAL_ALIGNMENT_LEFT, -1, z, col); c.draw_set_transform(Vector2.ZERO)
func shot(n: String, z: Vector2i, f: Callable) -> void:
	var v := SubViewport.new(); v.size = z; v.transparent_bg = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; v.msaa_2d = Viewport.MSAA_4X; root.add_child(v); var p := Pad.new(); p.f = f; p.size = z; v.add_child(p); for i in 3: await process_frame
	await RenderingServer.frame_post_draw; v.get_texture().get_image().save_png("res://art/casino/%s.png" % n); v.queue_free(); print("готово ", n)
func poly(c: Control, o: Vector2, z: float, pts: Array, col: Color) -> void: var a := PackedVector2Array(); for q: Vector2 in pts: a.append(o + q * z)
func ring_(c: Control, o: Vector2, r: float, col: Color, w := 6.0) -> void: c.draw_arc(o, r, 0, TAU, 72, col, w, true)
func suit(c: Control, o: Vector2, z: float, s: int) -> void:   # пики, червы, бубны, трефы
	var col := RED if s in [1, 2] else BLK; var a := PackedVector2Array()
	match s:
		0, 1:
			var k := 1.0 if s == 1 else -1.0; for i in 33: var t := PI - TAU * i / 32.0; var x := 16.0 * pow(sin(t), 3); var y := 13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t); a.append(o + Vector2(x, -y * k - 1.0 * k) * z / 17.0)
			a.remove_at(32); c.draw_colored_polygon(a, col); if s == 0: c.draw_colored_polygon(PackedVector2Array([o + Vector2(0, 0.1) * z, o + Vector2(0.42, 1.05) * z, o + Vector2(-0.42, 1.05) * z]), col)
		2: c.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -1.05) * z, o + Vector2(0.75, 0) * z, o + Vector2(0, 1.05) * z, o + Vector2(-0.75, 0) * z]), col)
		3:
			for q: Vector2 in [Vector2(0, -0.48), Vector2(-0.50, 0.22), Vector2(0.50, 0.22)]: c.draw_circle(o + q * z, 0.46 * z, col, true, -1, true)
			c.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -0.1) * z, o + Vector2(0.38, 1.0) * z, o + Vector2(-0.38, 1.0) * z]), col)
func card(c: Control, o: Vector2, i: int) -> void:   # 160 на 224
	var r := i % 13; var s := i / 13; var col := RED if s in [1, 2] else BLK; var sb := box(Color("fbf4e4"), 14, 3, Color("b8a888")); c.draw_style_box(sb, Rect2(o + Vector2(3, 3), Vector2(154, 218))); var t: String = ["2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K", "A"][r]
	txt(c, o + Vector2(28, 30), t, 40, col, 900); suit(c, o + Vector2(28, 66), 14, s); txt(c, o + Vector2(132, 194), t, 40, col, 900, PI); suit(c, o + Vector2(132, 158), 14, s)
	var m := o + Vector2(80, 112)
	if r == 12: suit(c, m, 46, s)
	elif r < 9:
		var L := [[], [], [0], [], [], [], [], [], []]; var n := r + 2; var P: Array = {2: [[0, -1], [0, 1]], 3: [[0, -1], [0, 0], [0, 1]], 4: [[-1, -1], [1, -1], [-1, 1], [1, 1]], 5: [[-1, -1], [1, -1], [0, 0], [-1, 1], [1, 1]], 6: [[-1, -1], [1, -1], [-1, 0], [1, 0], [-1, 1], [1, 1]], 7: [[-1, -1], [1, -1], [0, -0.5], [-1, 0], [1, 0], [-1, 1], [1, 1]], 8: [[-1, -1], [1, -1], [0, -0.5], [-1, 0], [1, 0], [0, 0.5], [-1, 1], [1, 1]], 9: [[-1, -1], [1, -1], [-1, -0.34], [1, -0.34], [0, 0], [-1, 0.34], [1, 0.34], [-1, 1], [1, 1]], 10: [[-1, -1], [1, -1], [0, -0.67], [-1, -0.34], [1, -0.34], [-1, 0.34], [1, 0.34], [0, 0.67], [-1, 1], [1, 1]]}[n]
		for q: Array in P: suit(c, m + Vector2(q[0] * 21, q[1] * 64), 14, s)
	else:   # картинки: шут, дама, король в медальоне
		c.draw_circle(m, 52, GOLD, true, -1, true); c.draw_circle(m, 46, Color("3a2458") if s in [0, 3] else Color("6a1c30"), true, -1, true); c.draw_circle(m + Vector2(0, 10), 22, Color("f4dcc0"), true, -1, true); for k in [-1, 1]: c.draw_circle(m + Vector2(8 * k, 8), 3.4, BLK, true, -1, true)
		c.draw_arc(m + Vector2(0, 14), 9, 0.3, PI - 0.3, 12, RED, 3.0, true); suit(c, m + Vector2(0, 42), 9, s)
		if r == 9: for k in [-1, 0, 1]: c.draw_colored_polygon(PackedVector2Array([m + Vector2(k * 14 - 9, -8), m + Vector2(k * 14 + 9, -8), m + Vector2(k * 26, -36 + absf(k) * 12)]), [RED, GOLD, Color("3a9a8c")][k + 1]); c.draw_circle(m + Vector2(k * 26, -37 + absf(k) * 12), 5, GOLD, true, -1, true)
		elif r == 10: c.draw_arc(m + Vector2(0, 8), 24, PI, TAU, 20, Color("a8602c"), 12.0, true); for k in [-1, 0, 1]: c.draw_circle(m + Vector2(k * 13, -22 - (4 if k == 0 else 0)), 5, Color("7ae0ff"), true, -1, true)
		else: c.draw_colored_polygon(PackedVector2Array([m + Vector2(-22, -8), m + Vector2(-26, -36), m + Vector2(-11, -22), m + Vector2(0, -40), m + Vector2(11, -22), m + Vector2(26, -36), m + Vector2(22, -8)]), GOLD); c.draw_arc(m + Vector2(0, 14), 20, 0.4, PI - 0.4, 16, Color("8a5a34"), 7.0, true)
func cards(c: Control) -> void:
	for i in 52: card(c, Vector2(i % 13 * 160, i / 13 * 224), i)
	var o := Vector2(0, 896); c.draw_style_box(box(Color("5a1626"), 14, 7, Color("fbf4e4")), Rect2(o + Vector2(3, 3), Vector2(154, 218))); var m := o + Vector2(80, 112)
	for y in range(-4, 5): for x in range(-3, 4): c.draw_circle(m + Vector2(x * 20 + (10 if y % 2 else 0), y * 22), 3, Color("a8485a"), true, -1, true)
	c.draw_circle(m, 40, GOLD, true, -1, true); c.draw_circle(m, 35, Color("2a1430"), true, -1, true); for k in [-1, 1]: c.draw_circle(m + Vector2(13 * k, -8), 7, GOLD, true, -1, true)
	c.draw_arc(m + Vector2(0, 2), 20, 0.25, PI - 0.25, 20, GOLD, 6.0, true)
# сукно рулетки: ячейки те же, что в CasinoTable.CELL: 14 на 5 клеток по 96
func roul(c: Control) -> void:
	c.draw_rect(Rect2(0, 0, 1344, 480), GREEN); var k := 96.0; var cell := func(x: float, y: float, w: float, h: float, col: Color, t: String, z := 44, rot := 0.0) -> void: c.draw_rect(Rect2(x * k, y * k, w * k, h * k), col); c.draw_rect(Rect2(x * k + 2, y * k + 2, w * k - 4, h * k - 4), INK, false, 4.0); txt(c, Vector2((x + w / 2) * k, (y + h / 2) * k), t, z, INK, 800, rot)
	cell.call(0, 0, 1, 3, Color("177a4e"), "0", 60)
	for n in range(1, 37): cell.call(1 + (n - 1) / 3, 2 - (n - 1) % 3, 1, 1, RED if n in Luck.RED else BLK, str(n))
	for i in 3: cell.call(13, 2 - i, 1, 1, GREEN, "2:1", 32); cell.call(1 + i * 4, 3, 4, 1, GREEN, ["1 – 12", "13 – 24", "25 – 36"][i])
	for i in 6: cell.call(1 + i * 2, 4, 2, 1, [GREEN, GREEN, RED, BLK, GREEN, GREEN][i], ["1–18", "ЧЁТ", "КРАСНОЕ", "ЧЁРНОЕ", "НЕЧЕТ", "19–36"][i], 30)
func wheel(c: Control) -> void:   # кольцо чисел: 1024, центр посередине
	var o := Vector2(512, 512)
	for i in 37:
		var n: int = Luck.WHEEL[i]; var a := TAU * i / 37.0 - PI / 2; var h := PI / 37; var p := PackedVector2Array(); for j in 7: p.append(o + Vector2.from_angle(a - h + h * j / 3.0) * 508)
		for j in 7: p.append(o + Vector2.from_angle(a + h - h * j / 3.0) * 250)
		c.draw_colored_polygon(p, Color("177a4e") if n == 0 else RED if n in Luck.RED else BLK); c.draw_line(o + Vector2.from_angle(a - h) * 250, o + Vector2.from_angle(a - h) * 508, GOLD, 5.0, true); txt(c, o + Vector2.from_angle(a) * 456, str(n), 44, INK, 800, a + PI / 2)
	ring_(c, o, 505, GOLD, 8); ring_(c, o, 398, GOLD, 5); ring_(c, o, 252, GOLD, 8)
func deco(c: Control, z: Vector2, col: Color) -> void: c.draw_rect(Rect2(Vector2.ZERO, z), col); for i in 2: c.draw_rect(Rect2(Vector2(18 + i * 16, 18 + i * 16), z - Vector2(36 + i * 32, 36 + i * 32)), Color(GOLD, 0.9 - i * 0.45), false, 5.0 - i * 2)
func felt(c: Control, col: Color, t: String, sub: String, n: int) -> void:   # 1024 на 640, игроки снизу, дилер сверху
	c.draw_rect(Rect2(0, 0, 1024, 640), col); var o := Vector2(512, -260); for r: float in [470.0, 560.0]: c.draw_arc(o, r, 0.35, PI - 0.35, 64, GOLD, 5.0, true)
	for i in t.length(): var a := PI / 2 - (i - (t.length() - 1) / 2.0) * 0.068; txt(c, o + Vector2.from_angle(a) * 515, t[i], 46, GOLD, 900, a - PI / 2)
	txt(c, Vector2(512, 345), sub, 24, Color(INK, 0.8), 600)
	for i in n: var a := PI / 2 - (i - (n - 1) / 2.0) * (0.25 if n == 5 else 0.205); var p := o + Vector2.from_angle(a) * 760; c.draw_set_transform(p, a - PI / 2); c.draw_style_box(box(Color(0, 0, 0, 0.16), 12, 4, INK), Rect2(-48, -64, 96, 128)); c.draw_set_transform(Vector2.ZERO); suit(c, p, 20, i % 4)
func craps(c: Control) -> void:   # ячейки как в CasinoTable.CELL: 12 на 5 клеток по 100
	c.draw_rect(Rect2(0, 0, 1200, 500), Color("1c3a6c")); var cell := func(x: float, y: float, w: float, h: float, col: Color, t: String, sub := "", z := 44) -> void: c.draw_rect(Rect2(x * 100, y * 100, w * 100, h * 100), col); c.draw_rect(Rect2(x * 100 + 3, y * 100 + 3, w * 100 - 6, h * 100 - 6), INK, false, 5.0); var m := Vector2((x + w / 2) * 100, (y + h / 2) * 100); txt(c, m - Vector2(0, 16 if sub else 0), t, z, INK, 900); if sub: txt(c, m + Vector2(0, 26), sub, 21, GOLD, 700)
	for i in 6: cell.call(i * 2, 0, 2, 1.5, Color("24508c"), ["4", "5", "ШЕСТЬ", "8", "ДЕВЯТЬ", "10"][i], ["9 : 5", "7 : 5", "7 : 6", "7 : 6", "7 : 5", "9 : 5"][i], 54 if i in [0, 1, 3, 5] else 42)
	cell.call(0, 1.5, 7, 1, Color("1a6a4a"), "ПОЛЕ  2 · 3 · 4 · 9 · 10 · 11 · 12", "2 и 12 платят вдвойне", 32); cell.call(7, 1.5, 2.5, 1, RED, "СЕМЬ", "4 : 1"); cell.call(9.5, 1.5, 2.5, 1, Color("6a3a8c"), "КРЭПС", "2, 3, 12 · 7 : 1", 40)
	cell.call(0, 2.5, 12, 1.25, Color("173058"), "ПРОТИВ БРОСАЮЩЕГО", "1 : 1", 40); cell.call(0, 3.75, 12, 1.25, Color("24508c"), "НА ПРОХОД", "1 : 1", 52)
func sym(c: Control, o: Vector2, n: String) -> void:   # 256 на 256
	var m := o + Vector2(128, 128); var D := func(p: Vector2, r: float, col: Color) -> void: c.draw_circle(m + p, r, col, true, -1, true)
	var P := func(a: Array, col: Color) -> void: c.draw_colored_polygon(PackedVector2Array(a.map(func(q: Vector2) -> Vector2: return m + q)), col)
	c.draw_rect(Rect2(o, Vector2(256, 256)), Color("fbf2dc")); c.draw_line(o + Vector2(0, 2), o + Vector2(256, 2), Color("d8c8a0"), 4)
	match n:
		"cherry": c.draw_arc(m + Vector2(60, -20), 90, PI, PI * 1.45, 16, Color("3a7a34"), 9, true); c.draw_line(m + Vector2(30, -90), m + Vector2(36, 20), Color("3a7a34"), 9, true); D.call(Vector2(-34, 42), 46, RED); D.call(Vector2(42, 50), 46, Color("e03a44")); D.call(Vector2(-48, 26), 12, Color("ffb0b0")); D.call(Vector2(28, 34), 12, Color("ffc0c0")); P.call([Vector2(30, -90), Vector2(70, -108), Vector2(98, -80), Vector2(62, -72)], Color("58a848"))
		"lemon": D.call(Vector2(0, 8), 62, Color("f8d838")); P.call([Vector2(50, -30), Vector2(94, -28), Vector2(62, 18)], Color("f8d838")); P.call([Vector2(-50, 46), Vector2(-92, 44), Vector2(-60, -2)], Color("f8d838")); D.call(Vector2(-20, -20), 16, Color("fff4a8")); P.call([Vector2(10, -52), Vector2(40, -96), Vector2(56, -64)], Color("58a848"))
		"plum": D.call(Vector2(0, 14), 66, Color("7a3aa8")); D.call(Vector2(-22, -10), 16, Color("c89ae8")); c.draw_arc(m + Vector2(14, 14), 62, 2.1, 4.1, 18, Color("5a2484"), 6, true); P.call([Vector2(0, -48), Vector2(34, -92), Vector2(52, -58)], Color("58a848"))
		"bell": P.call([Vector2(-26, -66), Vector2(26, -66), Vector2(52, 20), Vector2(80, 56), Vector2(-80, 56), Vector2(-52, 20)], GOLD); D.call(Vector2(0, -64), 27, GOLD); D.call(Vector2(0, 68), 20, Color("a8742c")); P.call([Vector2(-20, -58), Vector2(-8, -58), Vector2(-26, 30), Vector2(-44, 30)], Color("ffeca8"))
		"seven": txt(c, m + Vector2(5, 7), "7", 230, BLK, 900); txt(c, m, "7", 230, RED, 900)
		"shell": for i in 7: var a := PI + PI * (i + 0.5) / 7; P.call([Vector2(0, 66), Vector2.from_angle(a - 0.25) * 94 + Vector2(0, 40), Vector2.from_angle(a + 0.25) * 94 + Vector2(0, 40)], Color("ff9a8a") if i % 2 else Color("ffc8b0"))
		"fish": P.call([Vector2(-40, 0), Vector2(-98, -52), Vector2(-98, 52)], Color("2a86c0")); D.call(Vector2(10, 0), 58, Color("3aa0dc")); P.call([Vector2(-20, -48), Vector2(20, -92), Vector2(50, -40)], Color("2a86c0")); D.call(Vector2(34, -14), 15, Color.WHITE); D.call(Vector2(38, -14), 8, BLK); c.draw_arc(m + Vector2(56, 12), 16, 1.2, 2.8, 8, BLK, 5, true)
		"anchor": c.draw_line(m + Vector2(0, -60), m + Vector2(0, 78), Color("3a4a66"), 20, true); c.draw_line(m + Vector2(-42, -28), m + Vector2(42, -28), Color("3a4a66"), 16, true); c.draw_arc(m + Vector2(0, -78), 20, 0, TAU, 24, Color("3a4a66"), 12, true); c.draw_arc(m + Vector2(0, 4), 74, 0.25, PI - 0.25, 28, Color("3a4a66"), 18, true); for k in [-1, 1]: P.call([Vector2(k * 52, 30), Vector2(k * 100, 26), Vector2(k * 78, -14)], Color("3a4a66"))
		"pearl": D.call(Vector2(0, 0), 66, Color("a8c4dc")); D.call(Vector2(-4, -5), 60, Color("e8f2fa")); D.call(Vector2(-24, -26), 18, Color.WHITE)
		"chest":
			P.call([Vector2(-84, -10), Vector2(-74, -62), Vector2(74, -62), Vector2(84, -10)], Color("8a5426")); P.call([Vector2(-84, 0), Vector2(84, 0), Vector2(78, 74), Vector2(-78, 74)], Color("70401c")); for k: float in [-58, 58]: P.call([Vector2(k - 9, -62), Vector2(k + 9, -62), Vector2(k + 9, 74), Vector2(k - 9, 74)], GOLD)
			c.draw_line(m + Vector2(-80, -5), m + Vector2(80, -5), Color("fff0a0"), 14, true); D.call(Vector2(0, 14), 18, GOLD); D.call(Vector2(0, 14), 7, BLK)
		"candle": P.call([Vector2(-24, -10), Vector2(24, -10), Vector2(24, 82), Vector2(-24, 82)], Color("e8dcc0")); D.call(Vector2(0, -40), 24, Color("ff9a2a")); P.call([Vector2(-20, -52), Vector2(0, -106), Vector2(20, -52)], Color("ff9a2a")); D.call(Vector2(0, -36), 12, Color("fff0a0")); D.call(Vector2(-14, -2), 14, Color("e8dcc0"))
		"bat":
			for k in [-1, 1]: P.call([Vector2(0, -8), Vector2(k * 60, -56), Vector2(k * 108, 6), Vector2(k * 78, 0), Vector2(k * 62, 34), Vector2(k * 40, 14), Vector2(0, 36)], Color("4a3a78")); P.call([Vector2(k * 6, -30), Vector2(k * 30, -30), Vector2(k * 24, -66)], Color("34265c"))
			D.call(Vector2(0, -8), 34, Color("34265c")); for k in [-1, 1]: D.call(Vector2(k * 13, -12), 8, Color("ffe070"))
		"skull":
			D.call(Vector2(0, -16), 66, Color("dcd2c0")); P.call([Vector2(-36, 30), Vector2(36, 30), Vector2(30, 78), Vector2(-30, 78)], Color("dcd2c0")); for k in [-1, 1]: D.call(Vector2(k * 26, -12), 19, BLK)
			P.call([Vector2(0, 12), Vector2(10, 32), Vector2(-10, 32)], BLK); for x in [-15, 0, 15]: c.draw_line(m + Vector2(x, 52), m + Vector2(x, 78), BLK, 5, true)
		"moon": D.call(Vector2(0, 0), 78, Color("f0c850")); D.call(Vector2(36, -18), 64, Color("fbf2dc")); for q: Vector2 in [Vector2(40, -40), Vector2(64, 24), Vector2(22, 12)]: D.call(q, 8, GOLD)
		"clown":
			for k in [-1, 1]: D.call(Vector2(k * 74, -8), 36, Color("ff7a2a"))
			D.call(Vector2(0, 6), 70, Color("f2f8ea")); P.call([Vector2(-34, -48), Vector2(34, -48), Vector2(10, -118)], Color("6a3aa0")); D.call(Vector2(10, -114), 14, GOLD); for k in [-1, 1]: D.call(Vector2(k * 26, -10), 17, Color("ffe060")); D.call(Vector2(k * 24, -8), 8, BLK)
			D.call(Vector2(0, 14), 17, RED); c.draw_arc(m + Vector2(0, 14), 44, 0.25, PI - 0.25, 28, RED, 13, true); c.draw_arc(m + Vector2(0, 14), 44, 0.35, PI - 0.35, 28, Color.WHITE, 4, true)
func syms(c: Control) -> void: for y in 3: for i in 5: sym(c, Vector2(i * 256, y * 256), Luck.SLOT.values()[y].sym[i])
func _init() -> void:
	await process_frame; if "vegas" in OS.get_cmdline_user_args(): await shot("vegas", Vector2i(1024, 1024), vegas); quit(); return
	await shot("vegas", Vector2i(1024, 1024), vegas); await shot("cards", Vector2i(2080, 1120), cards); await shot("roul", Vector2i(1344, 480), roul); await shot("wheel", Vector2i(1024, 1024), wheel); await shot("craps", Vector2i(1200, 500), craps); await shot("syms", Vector2i(1280, 768), syms)
	await shot("jack", Vector2i(1024, 640), func(c: Control) -> void: felt(c, Color("0f5a3c"), "ОЧКО ПЛАТИТ ТРИ К ДВУМ", "дилер берёт до семнадцати", 5)); await shot("poker", Vector2i(1024, 640), func(c: Control) -> void: felt(c, Color("5a1c34"), "ТЕХАССКИЙ ХОЛДЕМ", "две свои, пять общих, лучшая пятёрка забирает банк", 6)); quit()

func vegas(c: Control) -> void:   # ковёр Лас-Вегаса: крупные завитки, веера и круги, края сходятся
	c.draw_rect(Rect2(0, 0, 1024, 1024), Color("7a0f2c"))
	for ox in [-1024, 0, 1024]: for oy in [-1024, 0, 1024]:
		var o := Vector2(ox, oy)
		for q: Array in [[Vector2(256, 256), 210.0, Color("2a1050")], [Vector2(768, 768), 210.0, Color("0d3a52")]]:
			c.draw_circle(o + q[0], q[1], q[2], true, -1, true); ring_(c, o + q[0], q[1], GOLD, 12.0); ring_(c, o + q[0], q[1] - 26, Color("d8386a"), 7.0)
			for k in 12:
				var a := TAU * k / 12.0; var u := Vector2.from_angle(a); var P := PackedVector2Array(); for j in 17: var t := j / 16.0 * PI; P.append(o + q[0] + u * (60.0 + 100.0 * sin(t / 2.0)) + u.orthogonal() * sin(t * 2.0) * 24.0)
				P.append(o + q[0] + u * 60.0); c.draw_circle(o + q[0] + u * 150.0, 13.0, GOLD, true, -1, true); c.draw_line(o + q[0] + u * 58.0, o + q[0] + u * 138.0, Color("f0a83c") if k % 2 else Color("e0406c"), 14.0, true)
			c.draw_circle(o + q[0], 46.0, GOLD, true, -1, true); c.draw_circle(o + q[0], 30.0, Color("8a1230"), true, -1, true)
		for q: Array in [[Vector2(768, 256), 1.0], [Vector2(256, 768), -1.0]]:
			for m in 4:
				var P := PackedVector2Array(); for j in 60: var t := j / 59.0; var r := 226.0 * (1.0 - t * 0.86); P.append(o + q[0] + Vector2.from_angle(m * TAU / 4.0 + t * 5.4 * q[1]) * r)
				c.draw_polyline(P, Color("3a0818"), 34.0, true); c.draw_polyline(P, [GOLD, Color("e0406c"), Color("2f9ab0"), Color("f08a30")][m], 20.0, true); c.draw_circle(P[0], 18.0, GOLD, true, -1, true)
			for m in 8: c.draw_circle(o + q[0] + Vector2.from_angle(m * TAU / 8.0 + 0.4) * 262.0, 9.0, Color("f4d488"), true, -1, true)
