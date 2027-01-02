class_name WinterMe extends WildMe
# свой боец зимой: замах и бросок снежка, лепка, стенка, особое, забавы на площади
var hold := -1.0             # сколько держим замах
var mold := 0.0
var _ride: Array = []        # катимся с горки: [откуда, куда, время]
func w() -> Winter: return g as Winter
func free_() -> void: hold = -1.0; mold = 0.0; _ride = []
func spot() -> int:   # у какой забавы стоим
	var m := b(); if g.phase != "wait" or m == null: return -1
	var l: Array = g.map().info.use; for i in l.size(): if WildPlace.v(l[i], 1).distance_to(m.p.position) < 2.0: return i
	return -1
func aim(sp: float, gr: float) -> Vector3:   # туда, где перекрестье, с поправкой на падение
	var m := b(); var c := m.p.cam; var a := c.global_position; var f := -c.global_basis.z; var h := m.ray(a + f * (m.p._dist * 0.8), a + f * 60.0, 1 | 2); var to: Vector3 = h.position if h else a + f * 40.0; var o := m.p.position + Vector3(0, 0.92, 0); var v := to - o; if v.dot(f) < 0.5: v = f * 10.0
	var l := minf(v.length(), 26.0); return (v.normalized() + Vector3.UP * gr * l / (2.0 * sp * sp)).normalized()
func _input(e: InputEvent) -> void:
	if not g.here() or e.is_echo() or not ok(): return
	var m := b(); var used := true; var gun: bool = w().game() == "fire" and g.phase == "go"; var full: bool = w().bag.get("n", 0) > 0
	if e.is_action_pressed("hit"):
		if not m.holds().is_empty() or not full and not gun or not w().armed(): m.punch()
		elif gun: _go(m, "ball", aim(Shots.ALL.rk1.sp, Shots.ALL.rk1.g))
		else: hold = 0.0
	elif e.is_action_released("hit"):
		if hold >= 0.0 and m.able(): var c := clampf(hold / 0.7, 0.0, 1.0); var k: Dictionary = Shots.ALL["hard" if c > 0.85 else "snow"]; _go(m, "ball", aim(float(k.sp) * (0.75 + 0.25 * c), k.g) * maxf(0.12, c))
		hold = -1.0
	elif e.is_action_pressed("drop"):
		if m.holds().is_empty() and w().bag.get("q", 0) > 0: var k: Dictionary = Shots.ALL.get(w().bag.k, Shots.ALL.hard); _go(m, "perk", aim(k.sp, k.g))
		else: m.throw()
	elif e.is_action_pressed("shop"):
		if m.able() and m.holds().is_empty(): m.p.body.rotation.y = m.p.yaw; g.ask(m.id, "wall", Vector3.ZERO)
	elif e.is_action_pressed("use"):
		var i := spot()
		if i >= 0 and m.able(): _do(m, i)
		else: m.lift()
	else: super(e); return
	if used: get_viewport().set_input_as_handled()
func _go(m: WildBody, what: String, v: Vector3) -> void:
	if not m.able() or m.cd > 0.0: return
	m.p.body.rotation.y = m.p.yaw; m.say("throw", 0.30); m.cd = 0.24; g.ask(m.id, what, v)
func _do(m: WildBody, i: int) -> void:
	var q: Array = g.map().info.use[i]
	match String(q[0]):
		"slide": m.p.pin = _sliding; _ride = [WildPlace.v(q, 1), WildPlace.v(q[4]), 0.0]; m.say("slide"); g.sound(m.p, "n_sled", -2.0)
		"dance": m.p.emote("dance")
		"angel": m.say("angel", 3.4); m.p.velocity = Vector3.ZERO; m.p.stun = 3.4; var at := m.p.position; var y := m.p.body.rotation.y; await get_tree().create_timer(3.2).timeout; if g.here() and is_instance_valid(m) and m.act == "angel": _angel.rpc(at, y)
		_: g.ask(m.id, "spot", Vector3(i, 0, 0)); if q[0] == "snowman": m.say("mold", 0.9)
@rpc("any_peer", "call_local", "reliable") func _angel(p: Vector3, y: float) -> void: if g.here() and g.phase == "wait" and p.is_finite(): WinterFx.angel(w(), p, y); Snd.at("o_snow", g.map(), -6.0)
func _sliding() -> Transform3D:
	var a: Vector3 = _ride[0]; var c: Vector3 = _ride[1]; var v := c - a; return Transform3D(Basis(Vector3.UP, atan2(-v.x, -v.z)), a.lerp(c, clampf(_ride[2], 0.0, 1.0)) + Vector3(0, 0.06, 0))
func _physics_process(d: float) -> void:
	super(d); var m := b(); if m == null or not g.here() or m.p == null: return
	if _ride:
		_ride[2] += d * (0.25 + 1.6 * _ride[2]); if _ride[2] >= 1.0: var v: Vector3 = ((_ride[1] - _ride[0]) * Vector3(1, 0, 1)).normalized(); _ride = []; m.p.pin = Callable(); m.p.velocity = v * 9.0; m.slide = 0.9
		return
	if hold >= 0.0: hold = hold + d if m.able() and ok() else -1.0
	if hold > 0.12 and m.act != "aim": m.say("aim")
	elif hold < 0.0 and m.act == "aim": m.say("")
	var want: bool = ok() and not m.p.bot and Input.is_action_pressed("report") and m.able() and m.p.is_on_floor() and m.holds().is_empty() and w().armed() and w().bag.get("n", 0) < Winter.FULL and not (w().game() == "fire" and g.phase == "go")
	if not want: if mold > 0.0: mold = 0.0; if m.act == "mold": m.say("")
	if not want: return
	if mold == 0.0: m.say("mold")
	mold += d; m.p.rate = 0.25; if mold > 0.65: mold = 0.001; if g.map().sole(m.p.position) == "o_snow": g.ask(m.id, "mold", Vector3.ZERO)
	else: g.ui.say("Здесь снега не набрать", UI.GOLD, 1.2)
