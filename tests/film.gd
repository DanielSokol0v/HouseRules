extends Node
# снимает партию от лица хозяина для ролика: кадры ПАПКА/миллисекунды.jpg и журнал ПАПКА/log.txt
var p: PlayHall
var dir := ""
var t0 := -1
var _next := 0
var _cur: Polygon2D
var _tick := 0
func say(s: String) -> void: var f := FileAccess.open(dir + "/log.txt", FileAccess.READ_WRITE if FileAccess.file_exists(dir + "/log.txt") else FileAccess.WRITE); f.seek_end(); f.store_line("%.1f %s" % [(Time.get_ticks_msec() - t0) / 1000.0, s])
func _process(_d: float) -> void:
	if t0 < 0: return
	var ms := Time.get_ticks_msec() - t0
	if ms >= _next: _next = ms + 62; var im := get_viewport().get_texture().get_image(); var n := "%s/%06d.jpg" % [dir, ms]; WorkerThreadPool.add_task(func() -> void: im.save_jpg(n, 0.9))
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func turn(y: float, pit := -0.05, s := 0.6) -> void:
	var m := p.me(); var a := m.yaw; var b := m.pitch; var u := 0.0
	while u < 1.0: u = minf(1.0, u + get_process_delta_time() / s); var e := smoothstep(0.0, 1.0, u); m.yaw = lerp_angle(a, y, e); m.pitch = lerpf(b, pit, e); await get_tree().process_frame
func go(x: float, z: float, lim := 6.0) -> void:   # пешком к точке на карте
	var m := p.me(); var to := p.place.position + Vector3(x, 0, z); var t := 0.0
	while t < lim:
		var g := to - m.position; g.y = 0.0
		if g.length() < 0.25: break
		m.yaw = lerp_angle(m.yaw, atan2(-g.x, -g.z), 0.10); m.pitch = lerpf(m.pitch, -0.05, 0.05); m.wish = Vector2(0, -1); t += get_process_delta_time(); await get_tree().process_frame
	m.wish = Vector2.ZERO
func cursor(v: bool) -> void:
	if _cur == null: var l := CanvasLayer.new(); l.layer = 50; add_child(l); _cur = Polygon2D.new(); _cur.polygon = PackedVector2Array([Vector2(0, 0), Vector2(0, 26), Vector2(7, 20), Vector2(12, 31), Vector2(17, 29), Vector2(12, 18), Vector2(21, 18)]); _cur.color = Color.WHITE; var o := Line2D.new(); o.points = _cur.polygon; o.closed = true; o.width = 2.0; o.default_color = Color.BLACK; _cur.add_child(o); l.add_child(_cur); _cur.position = Vector2(640, 420)
	_cur.visible = v
func ev(q: Vector2, down := -1, hold := false) -> void:
	_cur.position = q; var e: InputEventMouse
	if down < 0: e = InputEventMouseMotion.new()
	else: e = InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down == 1
	if hold: e.button_mask = MOUSE_BUTTON_MASK_LEFT
	e.position = q; e.global_position = q; get_viewport().push_input(e); await get_tree().process_frame
func slide(q: Vector2, s := 0.45, hold := false) -> void:
	var a := _cur.position; var u := 0.0
	while u < 1.0: u = minf(1.0, u + get_process_delta_time() / s); await ev(a.lerp(q, smoothstep(0.0, 1.0, u)), -1, hold)
func click(q: Vector2, s := 0.5) -> void: await slide(q, s); await ev(q, 1); await wait(0.08); await ev(q, 0)
func button(t: String) -> Vector2:
	for b in p.decoy.ui.find_children("*", "Button", true, false): if b.text == t and b.is_visible_in_tree(): return b.get_global_rect().get_center()
	return Vector2(640, 360)
func run() -> void:
	var m := p.me(); var c := p.decoy; m.bot = true; m.lit = true; t0 = Time.get_ticks_msec(); say("подвал")
	await go(-1.5, 0.0); await turn(1.2, 0.0, 0.7); await wait(0.6); await turn(-1.0, 0.0, 1.1); await go(0, -8.6); say("дверь"); p.ask("decoy")
	while p.place.id == "cellar": await get_tree().process_frame
	say("театр"); m = p.me(); m.lit = false; cursor(true); await wait(2.5)
	while not c.ready_all(): await get_tree().process_frame
	for q: Array in [["tasks", 7], ["talk", 0], ["vote", 20], ["cool", 40]]: c.set_opt(q[0], q[1])
	await wait(1.0); await click(button("Занавес!"), 1.0); cursor(false); say("роли")
	var o: Array = c.pub.cast.filter(func(i: int) -> bool: return i != 1)
	c.S.roles = {1: false, o[0]: true, o[1]: false, o[2]: false, o[3]: false}; for i: int in c.S.tasks: if i != 1: c.S.tasks[i] = []
	c.S.tasks[1] = []; for k: String in ["lights", "curtain", "gears", "wires", "makeup", "gen", "posters"]: c.S.tasks[1].append({"k": k, "done": false, "n": 0, "set": [6, 0, 2] if k == "posters" else []})
	c.pub.total = 28; c._mine.rpc_id(1, c.S.tasks[1]); c.S.sabcd = 999.0
	while c.phase != "play": await get_tree().process_frame
	c.evil = false; say("игра"); await turn(0.0, 0.0, 0.5); await go(-1.6, 18.0); await go(0, 15.0); await go(0, 3.0, 5.0); await wait(0.4)
	m.place(p.place.position + Vector3(-3.5, 0.65, -2.6), PI / 2); await go(-5.9, -2.6, 2.0); await turn(PI / 2, -0.35, 0.4); say("задание"); await wait(0.4); c._look(); c.act(); cursor(true); await wait(0.5)
	if c.game:
		var g := c.game; var k := g._o(); var z: float = g.k()
		for i in 4: await slide(k + Vector2(170 + i * 140, 385 - g.v[i] * 250) * z, 0.35); await ev(_cur.position, 1); await slide(k + Vector2(170 + i * 140, 385 - g.aim[i] * 250) * z, 0.5, true); await ev(_cur.position, 0)
	await wait(1.2); cursor(false); say("саботаж"); await turn(-1.0, 0.0, 0.6); c.pub.sab = "dark"; c._push(0.0); await wait(1.2); m.lit = true
	m.place(p.place.position + Vector3(10, 0.05, -1), 0.0); await go(10, -8, 3.0); await go(13.5, -8, 2.0); await go(18.3, -8.2, 3.0); await turn(-PI / 2, -0.05, 0.3); say("ремонт"); c._look(); c.act(); cursor(true); await wait(0.4)
	if c.game:
		var g := c.game; var k := g._o(); var z: float = g.k()
		for i in 10: if g.v[i] != g.aim[i]: await click(k + Vector2(150 + i % 5 * 115, 245 + i / 5 * 140) * z, 0.28)
	await wait(1.0); cursor(false); m.lit = false
	var v: Player = p.players[o[1]]; c.pub.alive.erase(o[1]); c.pub.bodies[o[1]] = [p.place.position + Vector3(14.5, 0, 9.5), 0.6, v.kind]; c._push(0.0)
	m.place(p.place.position + Vector3(10, 0.05, 13.5), 0.0); say("тело"); await go(10.2, 11.2, 2.0); await go(13.0, 10.8, 2.5); await turn(-0.9, -0.35, 0.5); await wait(1.2); c._report.rpc_id(1, o[1])
	while c.phase != "meet": await get_tree().process_frame
	say("собрание"); cursor(true); await wait(1.6)
	for b in c.ui.find_children("*", "Button", true, false):
		if b.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == Net.players[o[0]].name): await click(b.get_global_rect().get_center(), 0.8); break
	for i in [2, 3]: c.S.votes[o[i]] = o[0]; c.pub.voted.append(o[i])
	c.S.votes[o[0]] = 0; c.pub.voted.append(o[0]); c._push(); await wait(1.0); cursor(false); c._count(); say("изгнание"); m.pitch = 0.1
	for i in p.players: if i == o[0]: var q: Player = p.players[i]; var g := q.position - m.position; await turn(atan2(-g.x, -g.z), 0.05, 0.8)
	while c.phase != "over": await get_tree().process_frame
	say("итоги"); await wait(6.0); say("конец"); t0 = -1; await wait(1.0); get_tree().quit()
