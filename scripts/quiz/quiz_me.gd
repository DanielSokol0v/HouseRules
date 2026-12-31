class_name QuizMe extends WildMe
# свой игрок в студии: за трибуной камера над плечом и мышь свободна, в подвижных раундах обычный бег. Между планами камера переключается, как на телевидении
const EMO := ["wave", "clap", "laugh", "cheer", "dance", "cry", "angry", "think"]
var _at := Vector3.ZERO
var _to := Vector3.ZERO
var _in := 0.0
var _cut := ""
func q() -> Quiz: return g as Quiz
func u() -> QuizUI: return g.ui as QuizUI
func free_() -> void: _in = 0.0; _cut = ""
func can() -> bool: var s := q().step(); return q().seated(Net.me()) and Net.me() in s.get("want", []) and not Net.me() in g.pub.get("done", []) and not q().mine.get("sent", false) and g.clock < float(s.t1)
func send(v: Variant) -> void: q().mine.sent = true; q().answer(v); g.ui.refresh(true)
func _input(e: InputEvent) -> void:
	if not g.here() or e.is_echo(): return
	if not q().seated(Net.me()): super(e); return
	if not e is InputEventKey or not e.pressed or g.play.stopped() or get_viewport().gui_get_focus_owner() is LineEdit: return
	var k: String = q().step().get("k", ""); var c: int = e.physical_keycode
	if can():
		if k == "buzz" and c == KEY_SPACE: press(); get_viewport().set_input_as_handled(); return
		if k == "react" and c == KEY_SPACE: press(); get_viewport().set_input_as_handled(); return
		if k == "keys":
			var d := -1
			for i in 4: if e.is_action_pressed(["fwd", "left", "back", "right"][i]) or c == [KEY_UP, KEY_LEFT, KEY_DOWN, KEY_RIGHT][i]: d = i
			if d >= 0:
				var a: Array = q().mine.get("pick", []); a.append(d); q().mine.pick = a; Snd.play("qz_pick", -6.0, [1.2, 0.9, 0.8, 1.05][d]); if a.size() >= int(q().step().len): send(a)
				get_viewport().set_input_as_handled(); return
	var i: int = c - KEY_1; if i >= 0 and i < EMO.size(): g.play.me().emote(EMO[i]); get_viewport().set_input_as_handled()
func press() -> void:   # красная кнопка
	if not can(): return
	var s := q().step(); g.deck().press(q().pod(Net.me())); Snd.play("qz_pick", -4.0); send(g.clock - float(s.t0))
func ray() -> Array: var c := g.play.me().cam; var p := get_viewport().get_mouse_position(); return [c.project_ray_origin(p), c.project_ray_normal(p)]
func aim() -> int:   # куда смотрит мышь: строка экрана или предмет на сцене
	if not can() or u().over(): return -1
	var r := ray(); var k: String = q().step().k
	return q().deck().ray_screen(r[0], r[1]) if k in ["board", "pick"] else q().deck().ray_item(r[0], r[1]) if k in ["odd", "seq"] else -1
func _unhandled_input(e: InputEvent) -> void:
	if not g.here() or not q().seated(Net.me()) or not e is InputEventMouseButton or not e.pressed or e.button_index != MOUSE_BUTTON_LEFT: return
	var k: String = q().step().get("k", ""); get_viewport().set_input_as_handled()
	if k in ["buzz", "react"]: press(); return
	var i := aim(); if i < 0: return
	if k in ["board", "pick"]:
		if k == "board" and i in q().step().used or k == "pick" and i == int(q().step().own.get(Net.me(), -1)): Snd.play("qz_wrong", -12.0, 1.3); return
		Snd.play("qz_pick", -4.0); q().mine.pick = [i]; send(i)
	else:
		var a: Array = q().mine.get("pick", []); if i in a: a.erase(i)
		else: a.append(i)
		q().mine.pick = a; Snd.play("qz_pick", -6.0, 0.9 + a.size() * 0.06); if a.size() >= int(q().step().get("pickn", 3)): send(a.duplicate())
func _physics_process(d: float) -> void:
	super(d); var m := b(); if m == null or not g.here() or m.p == null: return
	var sit := q().seated(Net.me())
	if sit: m.hang = []; m.climb = []; m.bal = 100.0; var x := q().deck().stand(q().pod(Net.me())); m.p.pin = func() -> Transform3D: return x
	elif _in > 0.0 and m.p.pin.is_valid(): m.p.pin = Callable(); m.p.velocity = Vector3.ZERO; m.p.position += m.p.body.global_basis.z.normalized() * 0.9; m.p.position.y = 0.1; m.p.yaw = q().deck().pod_x(maxi(0, q().pod(Net.me()))).basis.get_euler().y
	m.p.away = sit
func _process(d: float) -> void:
	var m := b(); if m == null or not g.here() or m.p == null: return
	if not q().seated(Net.me()) and not (g.phase == "over" and q().pod(Net.me()) >= 0):
		if _in > 0.0 and not m.p.pin.is_valid(): _in = 0.0
		super(d); return
	var cam := m.p.cam; if cam == null: return
	var D := q().deck(); var s := q().step(); var X := D.stand(q().pod(Net.me())); var shot: Variant = s.get("cam", 0); var mo := (get_viewport().get_mouse_position() / get_viewport().get_visible_rect().size - Vector2(0.5, 0.5)).clampf(-0.5, 0.5)
	var e := Vector3(X.origin.x * 0.12, 3.3, 0.6); var to := Vector3(mo.x * 0.7, 3.55 - mo.y * 0.5, -10.0); var fov := 47.0   # большой экран во весь кадр, ведущий рядом с ним
	if shot is String and g.host_clown: var h := g.host_clown.global_position; e = Vector3(sin(g.clock * 0.25) * 1.2, 2.3, 3.2); to = h + Vector3(0, 1.75, 0); fov = 50.0
	elif shot is int and shot != 0 and q().pod(shot) >= 0: var z := D.stand(q().pod(shot)); e = z * Vector3(-0.5 + 0.25 * sin(g.clock * 0.7), 1.25, -3.1 if s.get("k", "") == "meet" else -4.0); to = z * Vector3(0.35, 0.85, 0); fov = 46.0
	elif s.get("k", "") in ["odd", "look", "seq", "parade", "hide", "dance"]: e = Vector3(X.origin.x * 0.10, 3.0, 2.2); to = Vector3(mo.x * 0.8, 1.5 if s.k != "dance" else 2.0, -3.6 - mo.y * 0.5); fov = 60.0
	var cut := str(shot) + (String(s.k) if s.get("k", "") in ["odd", "look", "seq", "parade"] else ""); var k := 1.0 - exp(-(2.2 if cut == _cut else 60.0) * d)
	if _in <= 0.0 or (cut != _cut and str(shot) != "0"): k = 1.0
	_cut = cut; _in += d; _at = _at.lerp(e, k); _to = _to.lerp(to, k); cam.top_level = true; cam.global_position = _at; if _at.distance_to(_to) > 0.05: cam.look_at(_to)
	cam.fov = lerpf(cam.fov, fov, k); D.screen.hot = aim() if s.get("k", "") in ["board", "pick"] else -1
