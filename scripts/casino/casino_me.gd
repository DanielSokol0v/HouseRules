class_name CasinoMe extends WildMe
# свой игрок на лайнере: садится за столы, ставит мышью прямо на сукно, пользуется баром, кассой и рындой
var chip := 5                # какой фишкой ставлю
var hint: Array = []         # [что, данные, подпись]: что рядом
var _at := Vector3.ZERO
var _to := Vector3.ZERO
var _in := 0.0
var _rest := false           # сижу на диване
func c() -> Casino: return g as Casino
func u() -> CasinoUI: return g.ui as CasinoUI
func v() -> CasinoView: return c().view(Net.me())
func free_() -> void: hint = []; _rest = false; _in = 0.0
func near() -> Array:
	var m := b(); if m == null or not m.able() or v() or _rest: return []
	var o := m.p.position; var L := c().deck(); var best := 1.7; var r := []; var K := Settings.key("use")
	if c().ev() == "mask" and not Net.me() in g.pub.ev.done and WildPlace.v(g.pub.ev.at).distance_to(o) < 2.2: return ["mask", 0, "%s  поговорить с незнакомцем" % K]
	for w in L.views:
		if w.position.distance_squared_to(o) > 16.0: continue
		for j in w.seats.size():
			var s := w.global_transform * w.seat(j).origin; var d := Vector2(s.x - o.x, s.z - o.z).length(); if w.seats[j] > 0 or w.seats[j] < 0 and w.st.get("ph", "") != "wait" or d >= best: continue
			best = d; r = ["sit", [w.i, j], "%s  %s%s" % [K, CasinoView.NAME[w.skin if w.k == "slot" else w.k].capitalize(), "  (стол для своих)" if w.vip and not Net.me() in g.pub.vip else ""]]
	for q: Array in L.info.use:
		var d := WildPlace.v(q, 1).distance_to(o); var top := {"dance": 3.2, "bar": 3.4, "sofa": 1.1, "bell": 1.7}.get(q[0], 2.0) as float; if d > top or (q[0] in ["bar", "dance"] and r) or d > best and q[0] in ["sofa"]: continue
		if q[0] == "tray" and (Net.me() in g.pub.job or not m.holds().is_empty()): continue
		if q[0] == "dance" and g.pub.dance and Net.me() in g.pub.dance.who: continue
		r = [q[0], q, K + "  " + {"cash": "касса: занять или вернуть", "shop": "лавка: шляпы и пропуск", "bar": "заказать напиток", "tray": "взять поднос: работа официанта", "dance": "танцевать на деньги" if not g.pub.dance else "вступить в танец", "bell": "звонить в рынду!", "dare": "спросить капитана о деле", "sofa": "присесть"}[q[0]]]
	return r
func _input(e: InputEvent) -> void:
	if not g.here() or e.is_echo(): return
	if v() and not u().menu and not g.play.stopped():
		if e.is_action_pressed("use"): c().do("rise"); get_viewport().set_input_as_handled(); return
		if e is InputEventKey and e.pressed:
			var i: int = [KEY_1, KEY_2, KEY_3, KEY_4].find(e.physical_keycode); if i >= 0: chip = CasinoTable.CHIP[i]; Snd.play("z_chip", -12.0); g.ui.refresh(); get_viewport().set_input_as_handled()
			elif e.physical_keycode == KEY_SPACE: u().main_key(); get_viewport().set_input_as_handled()
		return
	if u().dance_key(e): get_viewport().set_input_as_handled(); return
	if e.is_action_pressed("use") and _rest: _stand(); get_viewport().set_input_as_handled(); return
	if e.is_action_pressed("use") and ok() and hint: _use(); get_viewport().set_input_as_handled(); return
	super(e)
func _use() -> void:
	match String(hint[0]):
		"sit": c().do("sit", hint[1])
		"cash", "shop", "bar", "mask": u().open("deal" if hint[0] == "mask" else hint[0])
		"tray", "dance", "bell": c().do(hint[0])
		"dare": u().tell("На конце бруса висит рында. Позвоните в неё: сто пятьдесят фишек, в качку вдвое", 0)
		"sofa":
			var m := b(); var q: Array = hint[1]; var x := Transform3D(Basis(Vector3.UP, float(q[4]) + PI), WildPlace.v(q, 1)); _rest = true; m.p.pin = func() -> Transform3D: return x
			m.p.emote("sit")
func _stand() -> void: _rest = false; var m := b(); if m: m.p.pin = Callable(); m.p.velocity = Vector3.ZERO; m.p.position += -m.p.body.global_basis.z.normalized() * 0.5; m.p.position.y = 0.1; m.p.emote("")
func ray() -> Array: var q := g.play.me().cam; var p := get_viewport().get_mouse_position(); return [q.project_ray_origin(p), q.project_ray_normal(p)]
func _unhandled_input(e: InputEvent) -> void:   # мышь по сукну: кнопки экрана забирают нажатие раньше
	var w := v() if g.here() else null; if w == null or u().menu or not e is InputEventMouseButton or not e.pressed: return
	var r := ray(); var ph: String = w.st.get("ph", "")
	if e.button_index == MOUSE_BUTTON_LEFT:
		match w.k:
			"roul", "craps": var q := w.cell(r[0], r[1]); if q and ph == "bet": c().do("tab", ["bet", q, chip])
			"jack": if ph == "bet": c().do("tab", ["bet", chip])
			"slot":
				if ph == "bonus":
					var j := w.pick(r[0], r[1]); if j >= 0: c().do("tab", ["pick", j])
				else: c().do("tab", ["spin", chip])
	elif e.button_index == MOUSE_BUTTON_RIGHT and ph == "bet" and w.k != "poker": c().do("tab", ["clear"])
	get_viewport().set_input_as_handled()
func _physics_process(d: float) -> void:
	super(d); var m := b(); if m == null or not g.here() or m.p == null: return
	if v():   # сижу крепко: ни уступ, ни удар не снимут со стула
		m.hang = []; m.climb = []; var x := v().global_transform * v().seat(c().seat[Net.me()][1]); m.p.pin = func() -> Transform3D: return x
	if v(): m.p.away = true; hint = []; m.bal = 100.0
	else: hint = near() if ok() else []
	if _rest and (Input.is_action_just_pressed("fwd") or Input.is_action_just_pressed("jump") or m.p.pin.is_null()): _stand()
	var bz: Array = g.pub.get("buzz", {}).get(Net.me(), [-1, 0.0, 0]); var k: float = clampf(float(bz[2]), 0.0, 5.0) * (1.0 if float(bz[1]) > g.clock else 0.0); if k > 1.0: m.p.lean += sin(g.clock * 1.3) * 0.012 * k * d * 12.0; m.p.yaw += sin(g.clock * 0.9) * 0.05 * k * d
func _process(d: float) -> void:
	var m := b(); if m == null or not g.here() or m.p == null: return
	for w in c().deck().views: w.hot = ""
	var w := v(); if w == null:
		if _in > 0.0: m.p.body.visible = true
		_in = 0.0; super(d); return
	var cam := m.p.cam; if cam == null: return
	if _in <= 0.0: _at = cam.global_position; _to = _at - cam.global_basis.z
	_in += d; var e := w.eye(c().seat[Net.me()][1]); var x := w.global_transform; var k := 1.0 - exp(-5.0 * d); var mo := (get_viewport().get_mouse_position() / get_viewport().get_visible_rect().size - Vector2(0.5, 0.5)).clampf(-0.5, 0.5)
	_at = _at.lerp(x * (e[0] as Vector3), k); _to = _to.lerp(x * (e[1] as Vector3) + x.basis.x * mo.x * 0.16 + x.basis.z * mo.y * 0.10, k); cam.top_level = true; cam.global_position = _at; if _at.distance_to(_to) > 0.05: cam.look_at(_to)
	m.p.body.visible = false   # своя голова не заслоняет стол
	cam.rotation.z = -c().deck().roll.x * 0.35; cam.fov = lerpf(cam.fov, 62.0, k); if w.st.get("ph", "") == "bet" and not u().menu and not u().over(): var r := ray(); w.hot = w.cell(r[0], r[1])
