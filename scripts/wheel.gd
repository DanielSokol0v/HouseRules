class_name Wheel extends Control
# колесо эмоций: зажать клавишу, повести мышь, отпустить
const L := {"wave": "Привет", "dance": "Танец", "cheer": "Ура!", "cower": "Страшно", "point": "Туда!", "sit": "Сесть"}
var pick := ""
var _m := Vector2.ZERO
var _k := 0.0
var _tex := {}
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE; visible = false
	for e: String in L: _tex[e] = load("res://art/emotes/%s.png" % e)
func open() -> void:
	visible = true; pick = ""; _m = Vector2.ZERO; _k = 0.0; Snd.play("hover", -10.0)
func shut() -> String:
	visible = false; return pick
func move(r: Vector2) -> void:
	_m = (_m + r * 0.9).limit_length(100.0); var was := pick; pick = ""
	if _m.length() > 34.0: pick = L.keys()[posmod(roundi((_m.angle() + PI / 2) / (TAU / L.size())), L.size())]
	if pick != was and pick != "": Snd.play("hover", -12.0)
func _process(d: float) -> void:
	if visible: _k = minf(1.0, _k + d * 7.0); queue_redraw()
func _draw() -> void:
	var c := get_viewport_rect().size / 2; var s := 1.0 - pow(1.0 - _k, 3.0); var n := L.size(); var i := 0; var f := UI.bold(750)
	for e: String in L:
		var a := i * TAU / n - PI / 2; var on := e == pick; var r1 := 78.0 * s; var r2 := (232.0 if on else 216.0) * s; var p := PackedVector2Array(); var g := TAU / n / 2 - 0.025
		for q in 13: p.append(c + Vector2.from_angle(a - g + 2 * g * q / 12.0) * r2)
		for q in 13: p.append(c + Vector2.from_angle(a + g - 2 * g * q / 12.0) * r1)
		draw_colored_polygon(p, Color("5a3fd0", 0.95) if on else Color(0.09, 0.06, 0.2, 0.86)); p.append(p[0]); draw_polyline(p, UI.GOLD if on else Color("6a4fd0"), 3.0 if on else 2.0, true)
		var o := c + Vector2.from_angle(a) * 152.0 * s; var z := (112.0 if on else 98.0) * s; draw_texture_rect(_tex[e], Rect2(o - Vector2(z, z) / 2 - Vector2(0, 9), Vector2(z, z)), false)
		var w := f.get_string_size(L[e], HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x; draw_string_outline(f, o + Vector2(-w / 2, 55 * s), L[e], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 6, UI.INK); draw_string(f, o + Vector2(-w / 2, 55 * s), L[e], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, UI.GOLD if on else Color.WHITE); i += 1
	draw_circle(c, 70.0 * s, Color(0.09, 0.06, 0.2, 0.86)); draw_arc(c, 70.0 * s, 0, TAU, 48, Color("6a4fd0"), 2.0, true); draw_circle(c + _m * 0.45, 8.0, UI.GOLD)
