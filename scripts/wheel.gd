class_name Wheel extends Control
# колесо эмоций: зажать клавишу, повести мышь, отпустить. Показывает своего зверя, он живой. Колёсико мыши листает страницы
const PAGES := [["wave", "cheer", "dance", "clap", "point", "laugh", "cower", "sit"], ["bow", "think", "flex", "robot", "spin", "sleep", "cry", "angry"]]
const L := {"wave": "Привет", "dance": "Танец", "cheer": "Ура!", "cower": "Страшно", "point": "Туда!", "sit": "Сесть", "clap": "Браво", "laugh": "Ха-ха", "bow": "Поклон", "think": "Хм...", "flex": "Силач", "robot": "Робот", "spin": "Юла", "sleep": "Спать", "cry": "Плакать", "angry": "Злюсь"}
const N := 8
var kind := "": set = _set_kind
var page := 0
var pick := ""
var _m := Vector2.ZERO
var _k := 0.0
var _vp: SubViewport
var _an: Array[Animal] = []
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE; visible = false
func _set_kind(k: String) -> void:   # восемь маленьких копий своего зверя снимает отдельная камера, пока колесо открыто
	if k == kind or k == "": return
	kind = k
	if _vp: _vp.queue_free()
	_an.clear(); _vp = SubViewport.new(); _vp.size = Vector2i(1024, 512); _vp.transparent_bg = true; _vp.own_world_3d = true; _vp.msaa_3d = Viewport.MSAA_4X; _vp.render_target_update_mode = SubViewport.UPDATE_DISABLED; _vp.process_mode = Node.PROCESS_MODE_DISABLED; add_child(_vp)
	var we := WorldEnvironment.new(); var e := Environment.new(); we.environment = e; e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("b0a8d0"); e.ambient_light_energy = 0.7; _vp.add_child(we)
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-0.7, PI + 0.6, 0); l.light_color = Color("ffe8c8"); l.light_energy = 1.3; _vp.add_child(l)
	var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = 3.4; c.rotation = Vector3(-0.10, PI, 0); c.position = Vector3(0, 0.90, -9.0); _vp.add_child(c); c.current = true
	for i in N: var a := Animal.make(kind); a.solo = true; a.position = Vector3((1.5 - i % 4) * 1.7, 0.19 - 1.7 * (i / 4), 0); _vp.add_child(a); _an.append(a)
	_turn()
func _turn() -> void:
	for i in _an.size(): _an[i].mood = PAGES[page][i]; _an[i].rotation.y = {"point": -1.1, "sit": 0.5, "bow": 0.7, "sleep": 0.6}.get(PAGES[page][i], 0.25)
func flip(s: int) -> void:
	page = posmod(page + s, PAGES.size()); _turn(); _aim(); Snd.play("hover", -8.0, 0.8)
func open() -> void:
	visible = true; pick = ""; _m = Vector2.ZERO; _k = 0.0; Snd.play("hover", -10.0)
	if _vp: _vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; _vp.process_mode = Node.PROCESS_MODE_INHERIT
func shut() -> String:
	visible = false
	if _vp: _vp.render_target_update_mode = SubViewport.UPDATE_DISABLED; _vp.process_mode = Node.PROCESS_MODE_DISABLED
	return pick
func move(r: Vector2) -> void:
	_m = (_m + r * 0.9).limit_length(100.0); _aim()
func _aim() -> void:
	var was := pick; pick = ""
	if _m.length() > 34.0: pick = PAGES[page][posmod(roundi((_m.angle() + PI / 2) / (TAU / N)), N)]
	if pick != was and pick != "": Snd.play("hover", -12.0)
func _process(d: float) -> void:
	if visible: _k = minf(1.0, _k + d * 7.0); queue_redraw()
func _word(f: Font, at: Vector2, t: String, z: int, c: Color) -> void:
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x; draw_string_outline(f, at - Vector2(w / 2, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, z, 6, UI.INK); draw_string(f, at - Vector2(w / 2, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, z, c)
func _draw() -> void:
	var c := get_viewport_rect().size / 2; var s := 1.0 - pow(1.0 - _k, 3.0); var f := UI.bold(750)
	draw_circle(c, 330.0 * s, Color(0.02, 0.01, 0.06, 0.35))
	for i in N:
		var e: String = PAGES[page][i]; var a := i * TAU / N - PI / 2; var on := e == pick; var r1 := 92.0 * s; var r2 := (296.0 if on else 278.0) * s; var p := PackedVector2Array(); var g := TAU / N / 2 - 0.02
		for q in 13: p.append(c + Vector2.from_angle(a - g + 2 * g * q / 12.0) * r2)
		for q in 13: p.append(c + Vector2.from_angle(a + g - 2 * g * q / 12.0) * r1)
		draw_colored_polygon(p, Color("5a3fd0", 0.95) if on else Color(0.09, 0.06, 0.2, 0.88)); p.append(p[0]); draw_polyline(p, UI.GOLD if on else Color("6a4fd0"), 3.0 if on else 2.0, true)
		var o := c + Vector2.from_angle(a) * 198.0 * s; var z := (196.0 if on else 172.0) * s
		if _vp: draw_texture_rect_region(_vp.get_texture(), Rect2(o - Vector2(z, z) / 2 - Vector2(0, 12), Vector2(z, z)), Rect2((i % 4) * 256, (i / 4) * 256, 256, 256))
		_word(f, o + Vector2(0, 62 * s), L[e], 17, UI.GOLD if on else Color.WHITE)
	draw_circle(c, 84.0 * s, Color(0.09, 0.06, 0.2, 0.9)); draw_arc(c, 84.0 * s, 0, TAU, 48, Color("6a4fd0"), 2.0, true)
	for q in PAGES.size(): draw_circle(c + Vector2((q - (PAGES.size() - 1) * 0.5) * 20.0, 50.0 * s), 6.0 if q == page else 4.0, UI.GOLD if q == page else Color(1, 1, 1, 0.4))
	_word(f, c + Vector2(0, -44 * s), "крутите", 14, Color(1, 1, 1, 0.7)); _word(f, c + Vector2(0, -28 * s), "колёсико", 14, Color(1, 1, 1, 0.7)); draw_circle(c + _m * 0.45, 8.0, UI.GOLD)
