class_name Pings extends PanelContainer
# Таблица связи: пока держат Tab, видно задержку каждого до хозяина комнаты и потери
var _v := VBoxContainer.new()
func _ready() -> void:
	add_theme_stylebox_override("panel", UI.box(Color(0.06, 0.04, 0.14, 0.88), 14, 2, Color("6a4fd0"), 12)); UI.pin(self, "tr", Vector2(16, 60)); mouse_filter = Control.MOUSE_FILTER_IGNORE; visible = false
	_v.add_theme_constant_override("separation", 3); _v.custom_minimum_size.x = 330; add_child(_v); Net.pinged.connect(func() -> void: if visible: _fill())
func _process(_d: float) -> void:
	var on: bool = Net.playing and Net.players.size() > 1 and Input.is_action_pressed("map") and not get_viewport().gui_get_focus_owner() is LineEdit
	if on != visible: visible = on; if on: _fill()
func _fill() -> void:
	for c in _v.get_children(): _v.remove_child(c); c.queue_free()
	_v.add_child(UI.label("Связь с хозяином комнаты", 14, Color(1, 1, 1, 0.7), 600)); var ids: Array = Net.players.keys(); ids.sort()
	for id: int in ids:
		var h := HBoxContainer.new(); var n := UI.label(String(Net.players[id].name) + (" (вы)" if id == Net.me() else ""), 17, Color(Animal.TINT[Net.players[id].kind]).lightened(0.35), 700); n.size_flags_horizontal = Control.SIZE_EXPAND_FILL; n.clip_text = true; h.add_child(n)
		var q: Array = Net.pings.get(id, [-1, 0]); var ms: int = q[0]; var bad: bool = int(q[1]) >= 8
		var t := "хозяин" if id == 1 else "..." if ms < 0 else "%d мс" % ms + (", потери %d%%" % q[1] if bad else "") + (", " + String(q[2]) if q.size() > 2 and q[2] != "" else "")
		h.add_child(UI.label(t, 17, Color("a8ffc4") if id == 1 or (ms < 90 and not bad) else Color("ffe08a") if ms < 180 and not bad else Color("ff8a80"), 700)); _v.add_child(h)
