extends Node
# доходит ли мышь до камеры: --camtry. Раз в полсекунды шлёт движение мыши тем же путём, что и окно, и пишет, что мешает
var a: Node
var h: PlayHall
var st := 0.0
var got := 0
var t := 0.0
var last := ""
func _unhandled_input(e: InputEvent) -> void: if e is InputEventMouseMotion: got += 1
func _process(d: float) -> void:
	t += d; if t < 0.5: return
	t = 0.0; h = a.get_parent().play; if h == null: return
	_game()
	var m := h.me(); if m == null: return
	m.bot = false
	got = 0; var e := InputEventMouseMotion.new(); e.position = get_viewport().get_visible_rect().size / 2; e.global_position = e.position; e.relative = Vector2(30, 0); get_viewport().push_input(e)
	var g: Wild = h.winter if h.winter.here() else h.wild if h.wild.here() else null; var b: WildBody = g.bodies.get(Net.me()) if g else null
	var c := get_viewport().get_camera_3d(); var s := "дошло %d заморожен %s бот %s вдали %s колесо %s камера своя %s оторвана %s живёт %s фаза %s выбыл %s" % [got, m.frozen, m.bot, m.away, m.wheel != null, c == m.cam, m.cam.top_level, m.can_process(), g.phase if g else "-", snappedf(b.gone, 1.0) if b else "нет тела"]
	if s != last: last = s; print("МЫШЬ %.1f " % (Time.get_ticks_msec() / 1000.0), s)
func _game() -> void:   # --camtry=НОМЕР_ЗАБАВЫ,КАРТА,СЕКУНД: хозяин начинает сам, потом конец и снова в деревню
	if not multiplayer.is_server() or h.busy: return
	var g: Wild = h.winter if h.winter.here() else h.wild if h.wild.here() else null; if g == null: return
	var o: PackedStringArray = a.arg("camtry", "0,0,30").split(","); st += 0.5
	if g.phase == "wait" and st > 3.0 and g.ready_all(): g.set_opt("mode", int(o[0])); g.set_opt("map", int(o[1])); g.set_opt("bots", 4); g.start(); st = 0.0
	elif g.phase == "go" and st > float(o[2]): g.rules._end(); st = 0.0
	elif g.phase == "over" and st > 5.0: g.again(); st = 0.0
