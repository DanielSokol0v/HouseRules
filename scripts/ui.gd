class_name UI
# общий вид кнопок и надписей
const INK := Color("120c24")
const GOLD := Color("ffc94a")
static var font: Font = load("res://fonts/Inter.woff2") if ResourceLoader.exists("res://fonts/Inter.woff2") else ThemeDB.fallback_font
static func bold(w := 800) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = font
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): w}
	return f
static func box(c: Color, r := 16, b := 0, bc := Color.WHITE, pad := 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.set_border_width_all(b)
	s.border_color = bc
	s.set_content_margin_all(pad)
	s.anti_aliasing_size = 1.2
	return s
static func pin(c: Control, side: String, m := Vector2(20, 14)) -> Control:   # держит элемент у края или в центре окна при любом его размере
	var x := 0.5 if side in ["c", "t", "b"] else 1.0 if side.contains("r") else 0.0; var y := 0.5 if side in ["c", "l", "r"] else 1.0 if side.contains("b") else 0.0
	c.anchor_left = x; c.anchor_right = x; c.anchor_top = y; c.anchor_bottom = y
	c.grow_horizontal = [Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BEGIN][int(x * 2)]; c.grow_vertical = [Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BEGIN][int(y * 2)]
	var o := Vector2(m.x * (1.0 - 2.0 * x), m.y * (1.0 - 2.0 * y)); c.offset_left = o.x; c.offset_right = o.x; c.offset_top = o.y; c.offset_bottom = o.y; return c
static func wrap(l: Label) -> Label:   # перенос по словам, который не сжимается в столбик по одной букве, когда у родителя нет своей ширины
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.resized.connect(_widen.bind(l, 10)); return l
static func _widen(o: Variant, n: int) -> void:   # десять отложенных вызовов: к этому времени вложенные контейнеры уже разложились, но кадр ещё не нарисован
	if not is_instance_valid(o): return
	var l: Label = o; if l.custom_minimum_size.x > 0.0: return
	if n > 0: _widen.call_deferred(l, n - 1); return
	if l.size.x > 60.0 and l.get_line_count() < 7: return
	var w := minf(l.get_theme_font("font").get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x + 8.0, 620.0)
	if w > l.size.x + 1.0: l.custom_minimum_size.x = w
static func label(t: String, size := 20, c := Color.WHITE, w := 600) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", bold(w))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.12, 0.85))
	l.add_theme_constant_override("outline_size", maxi(4, size / 5))
	return l
static func button(t: String, f: Callable, c := Color("5a3fb0"), size := 21) -> Button:
	var b := Button.new(); b.text = t; b.add_theme_font_override("font", bold(750)); b.add_theme_font_size_override("font_size", size); b.focus_mode = Control.FOCUS_NONE
	for st in [["normal", c], ["hover", c.lightened(0.16)], ["pressed", c.darkened(0.2)], ["disabled", Color(0.22, 0.2, 0.3, 0.8)]]:
		var s := box(st[1], 14, 0, GOLD, 13)
		s.border_width_bottom = 5 if st[0] != "pressed" else 1
		s.border_color = Color(st[1]).darkened(0.4)
		b.add_theme_stylebox_override(st[0], s)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.4))
	b.pressed.connect(func() -> void: Snd.play("click", -8); f.call())
	b.mouse_entered.connect(func() -> void: Snd.play("hover", -14))
	return b
class Soul extends Control:   # душа-голос: зелёная или красная
	var yes := true
	var who := ""
	var t := randf() * 9.0
	var s := 0.0
	func _init(y: bool, w: String) -> void:
		yes = y
		who = w
		custom_minimum_size = Vector2(34, 44)
	func _process(d: float) -> void:
		t += d
		s = minf(1.0, s + d * 4.0)
		queue_redraw()
	func _draw() -> void:
		var c := Color("4dff8f") if yes else Color("ff4a55"); var o := Vector2(17, 21 + sin(t * 3.0) * 3.0); var k := s * (1.0 + 0.5 * (1.0 - s))
		for i in 4: draw_circle(o, (20.0 - i * 2.0) * k, Color(c, 0.07))
		var p := PackedVector2Array()
		for i in 13: var a := PI + PI * i / 12.0; p.append(o + Vector2(cos(a) * 11.0, sin(a) * 12.0 - 2.0) * k)
		for i in 7: p.append(o + Vector2(11.0 - i * 22.0 / 6.0 + sin(t * 4.0 + i) * 1.0, 12.0 + (4.0 if i % 2 == 1 else -1.0) + sin(t * 5.0 + i * 1.7) * 2.0) * k)
		draw_colored_polygon(p, c.lightened(0.25)); draw_circle(o + Vector2(-4, -3) * k, 2.4 * k, UI.INK); draw_circle(o + Vector2(4, -3) * k, 2.4 * k, UI.INK)
		if yes: draw_arc(o + Vector2(0, 1) * k, 4.0 * k, 0.3, PI - 0.3, 8, UI.INK, 2.0)
		else: draw_arc(o + Vector2(0, 7) * k, 4.0 * k, PI + 0.3, TAU - 0.3, 8, UI.INK, 2.0)
