class_name QuizScreen extends Control
# большой экран студии: всё, что на нём написано. По строкам и клеткам можно нажимать мышью прямо в студии, hit() говорит, во что попали
const S := Vector2(1280, 720)
const INK := Color("140c26")
var g: Quiz
var hot := -1
var _n := -1
var _rects: Array[Rect2] = []
var _pic: TextureRect
var _pm: ShaderMaterial
var _in := 0.0
var _st := {}
var pic_view: SubViewport
var _obj: Node3D
func _ready() -> void:
	size = S; mouse_filter = MOUSE_FILTER_IGNORE; _pm = ShaderMaterial.new(); _pm.shader = load("res://shaders/mosaic.gdshader")
	pic_view = SubViewport.new(); pic_view.size = Vector2i(512, 512); pic_view.own_world_3d = true; pic_view.transparent_bg = false; pic_view.render_target_update_mode = SubViewport.UPDATE_DISABLED; add_child(pic_view)
	var c := Camera3D.new(); pic_view.add_child(c); c.fov = 28; c.look_at_from_position(Vector3(0.7, 0.9, 2.7), Vector3.ZERO); var l := DirectionalLight3D.new(); pic_view.add_child(l); l.rotation = Vector3(-0.8, 0.7, 0); l.light_energy = 1.7
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("6a4fa0"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.7; we.environment = e; pic_view.add_child(we)
func _lab(t: String, r: Rect2, z: int, c := Color.WHITE, w := 800, al := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := UI.label(t, z, c, w); l.position = r.position; l.size = r.size; l.custom_minimum_size = r.size; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.horizontal_alignment = al; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; l.clip_text = true; add_child(l)
	var f: Font = l.get_theme_font("font"); while z > 18 and f.get_multiline_string_size(t, al, r.size.x, z).y > r.size.y: z -= 2
	l.add_theme_font_size_override("font_size", z); return l
func _row(r: Rect2, t: String, c: Color, z := 30, al := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var p := Panel.new(); p.position = r.position; p.size = r.size; p.add_theme_stylebox_override("panel", UI.box(c, 14, 2, c.lightened(0.35), 6)); add_child(p); _lab(t, r.grow_individual(-18, 0, -18, 0), z, Color.WHITE, 750, al); _rects.append(r)
func hit(uv: Vector2) -> int:
	for i in _rects.size(): if _rects[i].has_point(uv * S): return i
	return -1
func apply(q: Quiz) -> void:
	g = q; _st = q.step(); var n := int(_st.get("n", -1)) if q.phase == "show" else -2 if q.phase == "over" else -3
	if n == _n: return
	_n = n; _rects = []; _in = 0.0; hot = -1; _pic = null
	for c in get_children(): if c != pic_view: c.queue_free()
	if q.phase == "wait" or _st.is_empty(): _idle(); return
	var k: String = _st.k; var T := Rect2(40, 24, 1200, 74); if q.pub.has("round") and k != "award": _lab("РАУНД %d ИЗ %d" % q.pub.round, Rect2(40, 672, 380, 36), 20, Color("c8b4f0"), 650, HORIZONTAL_ALIGNMENT_LEFT)
	if q.pub.has("twist"): _lab(q.pub.twist, Rect2(700, 672, 540, 36), 20, Color("ff9a6a"), 700, HORIZONTAL_ALIGNMENT_RIGHT)
	match k:
		"info", "hide", "spot", "find", "look", "parade", "odd", "seq": _lab(_st.title, Rect2(60, 170, 1160, 170), 92, UI.GOLD, 900); _lab(_st.get("text", ""), Rect2(120, 370, 1040, 190), 42, Color("f0e6ff"), 650)
		"meet": _lab("ЗНАКОМЬТЕСЬ", T, 34, Color("c8b4f0")); _lab(_st.text, Rect2(100, 150, 1080, 420), 62, UI.GOLD, 850)
		"board": _board()
		"type", "ring", "buzz":
			_lab(_st.title, T, 40, UI.GOLD, 850); _lab(_st.q, Rect2(80, 130, 1120, 400), 64, Color.WHITE, 800)
			if k == "buzz": _lab("ПРОБЕЛ или красная кнопка", Rect2(80, 560, 1120, 60), 34, Color("ff8a80"))
		"truth": _lab(_st.q, Rect2(80, 110, 1120, 380), 62, Color.WHITE, 800); _lab("◀  ПРАВДА", Rect2(80, 520, 520, 110), 62, Color("7dffa0"), 900); _lab("ЛОЖЬ  ▶", Rect2(680, 520, 520, 110), 62, Color("ff7a70"), 900)
		"pic":
			_lab(_st.title, T, 40, UI.GOLD, 850); _pic = TextureRect.new(); _pic.texture = pic_view.get_texture(); _pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _pic.position = Vector2(374, 108); _pic.size = Vector2(532, 532); _pic.material = _pm; add_child(_pic); _pm.set_shader_parameter("how", int(_st.how)); _model(_st.m, float(_st.turn))
		"stake": _lab(_st.title, Rect2(60, 90, 1160, 120), 72, UI.GOLD, 900); _lab(_st.text, Rect2(120, 240, 1040, 260), 50, Color("f0e6ff"), 700)
		"pick":
			_lab(_st.title, T, 40, UI.GOLD, 850); _lab(_st.get("text", ""), Rect2(80, 96, 1120, 80), 32, Color("d8c8f0"), 650); var N: int = _st.rows.size(); var two := N > 6; var h := minf(92.0, 480.0 / ceili(N / (2.0 if two else 1.0)) - 10.0); var own := int(_st.own.get(Net.me(), -1))
			for i in N: var x := 60.0 + (590.0 if two and i % 2 else 0.0); _row(Rect2(x, 186 + (i / 2 if two else i) * (h + 10), 570 if two else 1160, h), _st.rows[i] + ("  (ваше)" if i == own else ""), Color("3a2a5c") if i != own else Color("2a2438"), 30)
		"react": _lab(_st.title, Rect2(60, 220, 1160, 260), 130, Color.WHITE, 900)
		"dance": _lab(_st.title, T, 44, UI.GOLD, 850)
		"keys": _lab(_st.title, Rect2(60, 140, 1160, 160), 76, UI.GOLD, 900); _lab(_st.text, Rect2(100, 340, 1080, 120), 40, Color("f0e6ff"), 650)
		"show": _result()
		"table": _table(_st.l)
		"award": _lab(_st.title, Rect2(60, 40, 1160, 130), 78, UI.GOLD, 900); _lab(_st.text, Rect2(80, 170, 1120, 70), 32, Color("f0e6ff"), 650); _list(_st.l.slice(0, 5), 260, 72)
func _idle() -> void:
	_lab("ШОУ", Rect2(40, 110, 1200, 170), 150, UI.GOLD, 900); _lab("ХОХОТУНА", Rect2(40, 270, 1200, 170), 150, UI.GOLD, 900); _lab("Знания необязательны. Наглость приветствуется" if g.phase != "over" else "Спасибо, что пережили это вместе с нами", Rect2(140, 480, 1000, 100), 40, Color("e0d0ff"), 650)
func _board() -> void:
	_lab(_st.title, Rect2(40, 18, 1200, 56), 38, UI.GOLD, 850)
	for c in 5:
		var x := 40 + c * 242; _lab(String(_st.cats[c]).to_upper(), Rect2(x, 82, 232, 84), 28, Color("d8c8ff"), 850)
		for r in 5: var b := c * 5 + r; var used: bool = b in _st.used; var q := Rect2(x, 176 + r * 98, 232, 88); _row(q, "" if used else str((r + 1) * 100), Color("1c1430") if used else Color("4a2a8c").lerp(Color("a03a5a"), r / 4.0), 46, HORIZONTAL_ALIGNMENT_CENTER)
func _result() -> void:
	_lab(_st.title, Rect2(60, 24, 1160, 110), 34, Color("d8c8f0"), 700); var A: String = _st.ans; _lab(A.left(1).to_upper() + A.substr(1), Rect2(60, 134, 1160, 120), 62, Color("7dffa0"), 900); _lab(_st.note, Rect2(80, 252, 1120, 64), 28, Color("f0e6ff"), 600)
	var ids: Array = _st.res.keys(); ids.sort_custom(func(a: int, b: int) -> bool: return _st.res[a][2] > _st.res[b][2]); var two := ids.size() > 5; var h := minf(56.0, 270.0 / ceili(ids.size() / (2.0 if two else 1.0)) - 6.0)
	for i in ids.size():
		var r: Array = _st.res[ids[i]]; var x := 60.0 + (590.0 if two and i % 2 else 0.0); var y := 326.0 + (i / 2 if two else i) * (h + 6.0); var W := 570.0 if two else 1160.0; var c: Color = [Color("6a2a34"), Color("2a6a44"), Color("34304a")][int(r[0]) if r[0] >= 0 else 2]
		_row(Rect2(x, y, W, h), g.who(ids[i]) + (":  " + String(r[1]) if String(r[1]) != "" else ""), c, 24); _lab(("+%d" if r[2] > 0 else "%d") % r[2], Rect2(x + W - 130, y, 112, h), 26, UI.GOLD if r[2] > 0 else Color("ffb0a0"), 800, HORIZONTAL_ALIGNMENT_RIGHT)
	_lab(_st.line, Rect2(60, 606, 1160, 60), 26, Color("8affc0"), 650)
func _table(l: Array) -> void: _lab(_st.title, Rect2(60, 20, 1160, 90), 62, UI.GOLD, 900); _list(l, 124, 80); _lab(_st.line, Rect2(60, 606, 1160, 60), 28, Color("8affc0"), 650)
func _list(l: Array, y: float, hh: float) -> void:
	var two := l.size() > 6; var h := minf(hh, (596.0 - y) / ceili(l.size() / (2.0 if two else 1.0)) - 8.0)
	for i in l.size(): var x := 60.0 + (590.0 if two and i % 2 else 0.0); var W := 570.0 if two else 1160.0; var r := Rect2(x, y + (i / 2 if two else i) * (h + 8), W, h); _row(r, "%d.  %s" % [i + 1, g.who(l[i])], Color("6a4a1c") if i == 0 else Color("3a2a5c"), 34); _lab(str(g.pts(l[i])), Rect2(x + W - 220, r.position.y, 200, h), 36, UI.GOLD, 900, HORIZONTAL_ALIGNMENT_RIGHT)
func _model(m: String, turn: float) -> void:
	if is_instance_valid(_obj): _obj.queue_free()
	_obj = QuizPlace.thing(m, 1.25, true); pic_view.add_child(_obj); _obj.rotation.y = turn; pic_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
func tick(d: float) -> void:   # общая картинка: время, подсветка, прояснение
	_in += d
	if _pic and _st and g:
		_pm.set_shader_parameter("k", clampf((g.clock - float(_st.t0)) / maxf(0.1, float(_st.t1) - float(_st.t0)), 0.0, 1.0))
		if is_instance_valid(_obj): _obj.rotation.y += d * 0.35
	elif _pic == null and pic_view.render_target_update_mode != SubViewport.UPDATE_DISABLED: pic_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	modulate.a = clampf(_in * 5.0, 0.0, 1.0); queue_redraw()
func _draw() -> void:
	var c := g.clock if g else 0.0; var k: String = _st.get("k", ""); var base := INK
	if k == "react" and g.phase == "show": base = Color("1c8a3c") if _st.get("on", false) else Color("8a1c24")
	draw_rect(Rect2(Vector2.ZERO, S), base)
	for i in 9: var a := c * 0.12 + i * TAU / 9.0; draw_colored_polygon(PackedVector2Array([S / 2, S / 2 + Vector2.from_angle(a) * 900.0, S / 2 + Vector2.from_angle(a + TAU / 18.0) * 900.0]), Color(0.45, 0.25, 0.85, 0.10))
	if g == null or g.phase != "show" or _st.is_empty(): return
	if hot >= 0 and hot < _rects.size(): draw_rect(_rects[hot].grow(6), UI.GOLD, false, 5.0)
	var t1 := float(_st.t1); var t0 := float(_st.t0)
	if not k in ["info", "meet", "show", "table", "award", "hide", "react"]: var x := clampf((t1 - c) / maxf(0.1, t1 - t0), 0.0, 1.0); draw_rect(Rect2(40, 654, 1200, 12), Color(1, 1, 1, 0.12)); draw_rect(Rect2(40, 654, 1200 * x, 12), UI.GOLD if x > 0.3 else Color("ff5a4a"))
	if k == "dance":
		var i := int((c - t0 - 0.4) / 0.75); if i >= 0 and i < _st.keys.size() and fmod(c - t0 - 0.4, 0.75) < 0.6: arrow(self, S / 2 + Vector2(0, 20), 190.0, int(_st.keys[i]))
static func arrow(on: Control, o: Vector2, r: float, dir: int) -> void:   # 0 вверх, 1 влево, 2 вниз, 3 вправо
	var a: float = [-PI / 2, PI, PI / 2, 0.0][dir]; var c: Color = [Color("5ab0ff"), Color("ff5a7a"), Color("ffd23a"), Color("7dff8a")][dir]; var P := PackedVector2Array()
	for q: Vector2 in [Vector2(1, 0), Vector2(0.05, 0.85), Vector2(0.05, 0.36), Vector2(-0.95, 0.36), Vector2(-0.95, -0.36), Vector2(0.05, -0.36), Vector2(0.05, -0.85)]: P.append(o + (q * r).rotated(a))
	on.draw_colored_polygon(P, c)
