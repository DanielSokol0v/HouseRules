class_name TactMe extends Node
# своё управление: стрельба с предсказанием, отдача, прицел, вещи, взгляд погибшего
var g: Tact
var idx := 0.0               # которая пуля очереди
var n := 0                   # номер выстрела: из него же хозяин берёт разброс
var next := 0.0              # когда можно стрелять
var zoom := 0
var last := "knife"
var trig := false
var act := ""                # reload draw throw cook plant defuse
var at := 0.0
var slow := 0.0
var sp_now := 1.0            # разброс сейчас, для перекрестия
var shake := 0.0
var _jolt := Vector2.ZERO   # толчок выстрела: взгляд подбрасывает и отпускает
var _far := true             # бросок изо всех сил
var _cook := false
var _re := false             # снова прицелиться после перезарядки затвора
var _eye := 0
var _spec: Camera3D
var _t := 0.0
var bot_fire := false        # для проверок
func p() -> Player: return g.play.me()
func r() -> GunRig: return g.rig(Net.me())
func cur() -> String: return g.my.get("cur", "nut")
func gun() -> Dictionary: return g.my.get("inv", {}).get(Guns.slot(cur()), {}) if Guns.is_gun(cur()) else {}
func shells() -> bool: return Guns.ALL[cur()].get("shells", false)
func live() -> bool: return g.phase == "wait" or (g.alive(Net.me()) and g.phase in ["buy", "live", "end"])
func watching() -> bool: return g.phase in ["buy", "live", "end"] and not g.alive(Net.me())
func free_kit() -> void: g.my = {"inv": {1: {"k": "thunder", "mag": 30, "res": 90}, 2: {"k": "nut", "mag": 15, "res": 60}}, "nades": ["frag", "flash", "smoke", "fire"], "heart": false, "kit": false, "cur": "thunder"}
func fresh() -> void: _jolt = Vector2.ZERO; act = ""; zoom = 0; idx = 0.0; trig = false; _cook = false; slow = 0.0; _eye = 0; next = 0.0
func got() -> void: var R := r(); if R and p(): R.hold(p().body, cur())   # пришло снаряжение
func held(k: String) -> void:
	if cur() != k or not r() or r().arm != k: _wear(k)
	g.my.cur = k
func _wear(k: String) -> void:
	var R := r(); if cur() != k: last = cur()
	g.my.cur = k; zoom = 0; idx = 0.0; act = "draw"; at = float(Guns.ALL[k].get("draw", 0.4)); _cook = false; if R: R.hold(p().body, k); R.act("draw", at)
	Snd.play("t_draw", -12.0, randf_range(0.95, 1.05)); g.ui.wheel_()
func take(k: String) -> void:
	if not live() or k == cur() or act in ["plant", "defuse"]: return
	var ok: bool = k == "knife" or (k == "heart" and g.my.get("heart", false)) or k in g.my.get("nades", []) or g.my.get("inv", {}).get(Guns.slot(k), {}).get("k", "") == k; if not ok: return
	_wear(k); if g.phase != "wait": g._sw.rpc_id(1, k)
func slot(i: int) -> void:
	var iv: Dictionary = g.my.get("inv", {})
	match i:
		1, 2: if i in iv: take(iv[i].k)
		3: take("knife")
		4: var l: Array = Guns.NADES.filter(func(k: String) -> bool: return k in g.my.get("nades", [])); if l: take(l[(l.find(cur()) + 1) % l.size()])
		5: take("heart")
func bag() -> Array:   # всё, что можно достать, по порядку
	var o := []; var iv: Dictionary = g.my.get("inv", {})
	for i in [1, 2]: if i in iv: o.append(iv[i].k)
	o.append("knife"); for k: String in Guns.NADES: if k in g.my.get("nades", []): o.append(k)
	if g.my.get("heart", false): o.append("heart")
	return o
func _input(e: InputEvent) -> void:
	if not g.here() or p() == null or p().bot or e.is_echo() or g.play.stopped() or g.play.wheel.visible: return
	var vp := get_viewport()
	if e.is_action_pressed("shop"): g.ui.shop(); vp.set_input_as_handled(); return
	if e.is_action("map"): g.ui.table = e.is_pressed(); vp.set_input_as_handled(); return
	if g.ui.store and g.ui.keys(e): vp.set_input_as_handled(); return
	if g.ui.busy(): return
	if watching(): if e.is_action_pressed("hit") or e.is_action_pressed("jump"): _eye = _other(1); vp.set_input_as_handled(); return
	if not live(): return
	if e is InputEventKey and e.pressed and e.physical_keycode >= KEY_1 and e.physical_keycode <= KEY_5: slot(e.physical_keycode - KEY_0); vp.set_input_as_handled(); return
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: var b := bag(); take(b[posmod(b.find(cur()) + (1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1), b.size())]); vp.set_input_as_handled(); return
	var used := true
	if e.is_action_pressed("hit"): trig = true; press()
	elif e.is_action_released("hit"): trig = false; release()
	elif e.is_action_pressed("block"): alt()
	elif e.is_action_released("block"):
		(release() if _cook and not _far else null); if Guns.is_gun(cur()) and Guns.ALL[cur()].get("scope", 0) != 2: zoom = 0
	elif e.is_action_pressed("report"): reload()
	elif e.is_action_pressed("sab"):
		take(last if last in bag() else bag()[0])
	elif e.is_action_pressed("drop"):
		if g.phase != "wait" and act in ["", "draw", "reload"]: act = ""; g._drop.rpc_id(1)
	elif e.is_action_pressed("view"): look()
	elif e.is_action_pressed("use"): use()
	elif e.is_action_released("use"): stop_work()
	else: used = false
	if used: vp.set_input_as_handled()
func look() -> void: if act == "" and r() and r().move == "": r().act("look", 2.6); Snd.play("t_draw", -16.0, 0.8)
func press() -> void:
	var k := cur()
	if k == "knife": _knife(false)
	elif k in Guns.NADES: _start(true)
	elif k == "heart": use()
	elif Guns.is_gun(k) and act in ["", "reload"]: fire()
func alt() -> void:
	var k := cur()
	if k == "knife": _knife(true)
	elif k in Guns.NADES: _start(false)
	elif Guns.is_gun(k) and act == "": var z: Array = Guns.ALL[k].zoom; zoom = (zoom + 1) % (z.size() + 1) if Guns.ALL[k].get("scope", 0) == 2 else 1; if Guns.ALL[k].get("scope", 0) == 2: Snd.play("t_zoom", -14.0, 1.0 + 0.1 * zoom)
func _knife(h: bool) -> void:
	if act == "draw" and at > 0.1 or _t < next: return
	next = _t + (0.9 if h else 0.42); act = ""; r().act("stab" if h else "knife", 0.8 if h else 0.42); Snd.play("t_knife", -6.0, 0.85 if h else randf_range(0.95, 1.1)); g._stab.rpc_id(1, h, p().yaw)
func _start(far: bool) -> void:
	if act in ["", "draw"] and (act == "" or at < 0.12) and not _cook and g.phase in ["live", "wait"]: _cook = true; _far = far; act = "cook"; at = 99.0; r().act("cook", 0.3); r().dur = 0.3; Snd.play("t_pin", -8.0)
func release() -> void:
	if not _cook: return
	_cook = false; act = "throw"; at = 0.5; var k := cur(); r().act("throw", 0.5); var m := p(); var f := -m.cam.global_basis.z; var v := (f * 13.5 + Vector3(0, 2.6, 0) if _far else f * 5.0 + Vector3(0, 1.8, 0)) + m.velocity * 0.6; var from := m.cam.global_position + f * 0.25; Snd.play("whoosh", -12.0, 1.4)
	if g.phase == "wait": g.nades.throw_(-randi() % 100000, k, Net.me(), from, v)
	else: g.my.nades.erase(k); g._toss.rpc_id(1, k, from, v)
func reload() -> void:
	var q := gun(); if q.is_empty() or act != "" or q.res <= 0 or q.mag >= int(Guns.ALL[q.k].mag): return
	zoom = 0; act = "reload"; at = Guns.ALL[q.k].rl; r().act("reload", at); g.fx.reload_(p(), q.k, at); if g.phase != "wait": g._re.rpc_id(1)
var _job := false            # хозяин знает, что я держу «действие»
func job() -> String:   # что можно сделать с Сердцем прямо здесь
	var m := p(); if m == null or g.phase != "live" or not live(): return ""
	if g.side(Net.me()) == 0: return "plant" if g.my.get("heart", false) and g.map().in_site(m.position) != "" else ""
	return "defuse" if g.at_heart(m.position) else ""
func _begin(j: String) -> void:
	if j == "plant" and cur() != "heart": take("heart")
	act = j; at = 99.0; _job = true; zoom = 0; _cook = false; trig = false; p().velocity = Vector3.ZERO; g._work.rpc_id(1, true)
func use() -> void:
	if p() == null or act in ["plant", "defuse"]: return
	if job() != "": _begin(job()); return
	var k := near_item(); if k: g._grab.rpc_id(1, k)
func near_item() -> int:
	var m := p(); if m == null or m.cam == null: return 0
	var best := 0; var bl := 1.6; var f := -m.cam.global_basis.z
	for k: int in g.pub.get("item", {}): var q: Dictionary = g.pub.item[k]; var l: float = m.position.distance_to(q.p); if q.k != "kit" and l < bl and (q.p - m.cam.global_position).normalized().dot(f) > 0.5: bl = l; best = k
	return best
func stop_work() -> void: if _job: _job = false; act = "" if act in ["plant", "defuse"] else act; g._work.rpc_id(1, false); var R := r(); if R and R.move in ["plant", "defuse"]: R.move = ""
func speed() -> float: var m := p(); return Vector2(m.velocity.x, m.velocity.z).length()
func fire() -> void:
	var q := gun(); var m := p(); var R := r(); if q.is_empty() or m == null or R == null or _t < next: return
	var k: String = q.k; var w: Dictionary = Guns.ALL[k]
	if g.phase == "buy": return
	if act == "draw" or (act == "reload" and not shells()) or act in ["plant", "defuse", "throw"]: return
	if q.mag <= 0: next = _t + 0.25; Snd.play("t_dry", -8.0); if q.res > 0: act = ""; reload()
	if q.mag <= 0: return
	act = ""; next = maxf(_t, next) + float(w.gap); if next < _t: next = _t + float(w.gap)
	n += 1; q.mag -= 1; var sp := Guns.spread(k, idx, speed(), m._air, m.low_walk, zoom); var from := m.cam.global_position; var yaw := m.yaw; var pitch := m.pitch
	g.fx.shot(Net.me(), k, from, Guns.dirs(k, yaw, pitch, idx, sp, Net.me(), n)); if g.phase != "wait": g._shot.rpc_id(1, k, from, yaw, pitch, idx, sp, n, zoom)
	R.act("shot", float(w.gap) if float(w.gap) > 0.25 else 0.16); if is_instance_valid(R.eyes): (R.eyes as GunHands).bang(k)
	var jl: float = {"pistol": 1.5, "smg": .55, "rifle": .9, "shotgun": 3.6, "sniper": 4.2, "heavy": .6}.get(w.cat, .8); _jolt = Vector2(randf_range(-0.25, 0.25) * jl, minf(_jolt.y + jl, jl * 1.6)); idx += 1.0; shake = maxf(shake, {"shotgun": .5, "sniper": .55, "heavy": .22, "pistol": .2}.get(w.cat, .16))
	if w.get("scope", 0) == 2 and zoom > 0: _re = true; zoom = 0
	if q.mag <= 0 and q.res > 0: create_tween().tween_callback(func() -> void: if act == "" and cur() == k: reload()).set_delay(float(w.gap) + 0.15)
func died(by: int) -> void: act = ""; zoom = 0; trig = false; _cook = false; _eye = by if by else 0; _look = 2.2; shake = 1.0
var _look := 0.0             # сколько ещё смотреть на обидчика
func _other(step: int) -> int:
	var l: Array = g.pub.get("alive", []).filter(func(i: int) -> bool: return (g.side(i) == g.side(Net.me()) or g.side(Net.me()) < 0) and g.body(i) != null)
	if l.is_empty(): l = g.pub.get("alive", []).filter(func(i: int) -> bool: return g.body(i) != null)
	return l[posmod(l.find(_eye) + step, l.size())] if l else 0
func _spectate(d: float) -> void:
	var m := p()
	if not watching(): if _spec: _spec.queue_free(); _spec = null; m.cam.current = true
	if not watching(): return
	_look -= d; if g.body(_eye) == null or (not g.alive(_eye) and _look <= 0.0) or (_look <= 0.0 and _look + d > 0.0): _eye = _other(0 if g.alive(_eye) and g.side(_eye) == g.side(Net.me()) else 1)
	if _spec == null: _spec = Camera3D.new(); _spec.fov = 68; _spec.attributes = m.cam.attributes; _spec.far = m.cam.far; g.play.add_child(_spec); _spec.global_transform = m.cam.global_transform; _spec.current = true
	var o := g.body(_eye); var c := o.global_position if o else Vector3(g.map().info.looks[0][3], g.map().info.looks[0][4], g.map().info.looks[0][5]); var at := c + Vector3(0, 0.80, 0)
	var w := at + Basis(Vector3.UP, m.yaw) * Basis(Vector3.RIGHT, clampf(m.pitch - 0.15, -1.2, 0.2)) * Vector3(0.0, 0.12, 2.3); var q := g.play.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at, w, 1)); if q: w = q.position.lerp(at, 0.12)
	_spec.global_position = _spec.global_position.lerp(w, 1.0 - exp(-(9.0 if _look <= 0.0 else 3.0) * d)); if _spec.global_position.distance_to(at) > 0.1: _spec.look_at(at)
func quit() -> void: if _spec: _spec.queue_free(); _spec = null
func _process(d: float) -> void:
	if not g.here(): return
	var m := p(); if m == null or m.cam == null: return
	_t += d; _spectate(d); var R := r(); var L := live(); var stop := g.ui.busy() or g.play.stopped(); var w_ := watching()
	if g.phase == "wait" and g.my.is_empty(): free_kit()
	m.frozen = stop or g.phase == "over"; m.lock_first = g.phase != "over"; m.lock_third = false; m.strafe = true; m.lit = false; m.eye = 0.84; m.sneak = L; m.leap = 5.1; m.quiet = 3.1; m.collision_layer = 2 if L else 0; m.body.visible = true
	if not m.bot and DisplayServer.window_is_focused(): var want := Input.MOUSE_MODE_VISIBLE if stop or g.phase == "over" else Input.MOUSE_MODE_CAPTURED; if Input.mouse_mode != want: Input.mouse_mode = want
	var k := cur(); var w: Dictionary = Guns.ALL[k]; var run: float = Guns.RUN * float(w.get("run", 1.0)) * (0.62 if zoom > 0 else 1.0); slow = maxf(0.0, slow - d * 1.6); m.pace = Vector2(run, run * 0.52); m.rate = 0.0 if not L or g.phase == "buy" or act in ["plant", "defuse"] or w_ else (0.58 if m.low_walk else 1.0) * (1.0 - 0.45 * minf(slow, 1.0)); m.hop = L and g.phase != "buy" and not act in ["plant", "defuse"]
	if g.phase == "wait": m.box = AABB(Vector3(-60, -5, -60), Vector3(120, 40, 120))
	if act != "": at -= d; if at <= 0.0: _done()
	if Guns.is_gun(k): if _t > next + float(w.gap) * 0.15: idx = Guns.cool(k, idx, d)
	var kk := Guns.kick(k, idx) * (0.80 if zoom == 0 else 0.90) if Guns.is_gun(k) and idx > 0.0 else Vector2.ZERO; _jolt = _jolt.lerp(Vector2.ZERO, 1.0 - exp(-11.0 * d)); kk += _jolt; m.punch = m.punch.lerp(kk, 1.0 - exp(-(38.0 if kk.length() > m.punch.length() else 13.0) * d))
	if _re and _t > next - 0.35 and Guns.ALL[k].get("scope", 0) == 2: _re = false; if Input.is_action_pressed("block") or Settings.v.get("rescope", true): zoom = 1
	m.lens = 82.0 if zoom == 0 else float(w.zoom[mini(zoom, w.zoom.size()) - 1]); if act in ["reload", "draw"] and zoom > 0: zoom = 0
	sp_now = lerpf(sp_now, Guns.spread(k, idx, speed(), m._air, m.low_walk, zoom) if Guns.is_gun(k) else 0.8, 1.0 - exp(-18.0 * d))
	if L and not stop and ((trig and w.get("auto", false)) or bot_fire): fire()
	if R: R.aim = zoom > 0; R.block = false; if is_instance_valid(R.eyes): (R.eyes as GunHands).hidden = zoom > 0 and int(w.get("scope", 0)) > 0 and absf(m.cam.fov - m.lens) < 22.0
	var e := Input.is_action_pressed("use"); if _job and not m.bot and not e and not (Input.is_action_pressed("hit") and cur() == "heart"): stop_work()
	if e and not m.bot and not stop and not act in ["plant", "defuse", "cook", "throw"] and job() != "": _begin(job())   # добежал с зажатой клавишей
	shake = move_toward(shake, 0.0, d * 3.2); var s := shake * shake * 0.045; m.cam.h_offset = randf_range(-s, s); m.cam.v_offset = randf_range(-s, s)
func _done() -> void:
	var a := act; act = ""
	match a:
		"throw": if g.phase == "wait": take(have_gun())
		"reload":
			var q := gun(); if q.is_empty(): return
			var w: Dictionary = Guns.ALL[q.k]
			if g.phase == "wait": q.res = w.res
			var k: int = mini(1 if shells() else int(w.mag) - q.mag, q.res); q.mag += k; q.res -= k   # хозяин пришлёт то же самое
			if shells() and q.mag < int(w.mag) and q.res > 0 and not trig: act = "reload"; at = w.rl; r().act("reload", at); g.fx.reload_(p(), q.k, at)
func have_gun() -> String: return bag()[0]
func got_hit(dm: int, from: Vector3) -> void: slow = minf(1.0, slow + 0.35 + dm * 0.006); shake = maxf(shake, 0.35 + dm * 0.004); var m := p(); m.pitch += deg_to_rad(randf_range(0.2, 0.9)) * (0.4 if g.hp.get(Net.me(), [0, 0])[1] > 0 else 1.0); g.ui.hurt(from)
