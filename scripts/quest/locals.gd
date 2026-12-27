class_name Locals extends Node3D
# жизнь края: прохожие гуляют, болтают, сидят, метут; дети играют в догонялки; в грозу все прячутся; в глуши шныряет мелочь.
# Картинка своя у каждого игрока, по сети не ходит и на игру не влияет
const TALK := [["Опять крышу сдуло.", "Пришей обратно."], ["Нитки подорожали.", "А пуговицы?"], ["Ты слышишь смех по ночам?", "Я сплю в шапке."], ["Говорят, у ведущего кубик нечестный.", "Тише ты!"], ["Мельник снова уснул.", "Значит, хлеб будет завтра."], ["Крот обещал скидку.", "Он всем обещает."], ["Кисель на болоте убежал.", "Догонят?"], ["Кузнец себе лапу отбил.", "Опять левую?"], ["Мне приснился дом с дверями.", "Не открывай."], ["Видели облако? Вылитый Хохотун.", "Не смотри на него!"]]
const HI := ["Здравствуйте, герои!", "Ого, настоящие!", "Доброго пути!", "Не ходите ночью!", "Какие костюмы!", "Удачи вам!", "Берегите пуговицы!"]
const NIGHT := ["Фонари бы поярче…", "Пора по домам.", "Кто там хихикает?", "Спокойной ночи!"]
const WET := ["Ай, мокро!", "Я линяю!", "Скорее под крышу!"]
const GOSSIP := {"moth": ["У короля съели ковёр. И короля.", "Моль ест шерсть. А я шерстяной!"], "tailor": ["Пришейте глаза покрепче.", "Ночью щёлкали ножницы…"], "dragon": ["Не мните коробки, они помнят.", "Дракон-то картонный. А жжётся."]}
const KID := ["Не догонишь!", "Чур, не я!", "Теперь ты!", "Попался!"]
const WILD := {"forest": ["shroom", 0.34], "swamp": ["toad", 0.32], "grave": ["sheet", 0.34], "castle": ["pin", 0.34], "cave": ["spool", 0.36], "shroom": ["shroom", 0.40], "field": ["mole", 0.36], "snow": ["wolf", 0.34]}
const CLOTH := [["b8733e", "4a5a3a"], ["6a8aa8", "5a4030"], ["c8a23a", "6a3a30"], ["8a5a8a", "3a4458"], ["a84a3a", "3a3a48"], ["5a8a5a", "6a5440"], ["d8c8a8", "7a4a3a"]]
var land: QuestPlace
var d: Quest
var folk: Array[Dictionary] = []
var wild: Array[Dictionary] = []
var _tile := -9
var _hi := 0.0
var _gab := 3.0
static func make(l: QuestPlace, q: Quest) -> Locals: var o := Locals.new(); o.land = l; o.d = q; o.name = "Locals"; return o
func _ready() -> void:
	for s: Dictionary in land.spots: if s.tile == 0: land.solid_.append([s.p.x, s.p.z, 1.8 if s.sc == "well" else 0.75])
	var used: Array = d.crew().map(func(id: int) -> String: return d.who(id)[1]); var K: Array = Animal.KINDS.filter(func(k: String) -> bool: return not k in used); K.shuffle(); while K.size() < 7: K.append(Animal.KINDS.pick_random())
	var n := 7 if Gfx.high else 5; for i in n:
		var kid := i % 2 == 1 and i < 6; var p := Puppet.make(K[i], 0.66 if kid else 1.0); add_child(p); var c: Array = CLOTH[i % CLOTH.size()]; p.body.wear(Color(c[0]), Color(c[1])); var f := {"p": p, "kid": kid, "do": "stand", "t": randf_range(0.5, 4.0), "to": Vector3.ZERO, "way": [], "v": 0.0, "say": null, "cool": 0.0, "stuck": 0.0}
		if not kid: _wear(p, i)
		var at := _spot(); p.position = at; p.rotation.y = randf() * TAU; folk.append(f)
	for i in folk.size(): if folk[i].kid: folk[i].it = i == 1; folk[i].do = "tag"
func _wear(p: Puppet, i: int) -> void:
	var on := func(b: int, m: String, at: Vector3, r: Vector3, k: float) -> Node3D: var a := BoneAttachment3D.new(); a.bone_name = p.body.skel.get_bone_name(b); p.body.skel.add_child(a); var o := Kit.kart("c_" + m); o.position = at; o.rotation = r; o.scale = Vector3.ONE * k; o.layers = 2; a.add_child(o); return o
	on.call(Animal.HEAD, ["qhat_straw", "qhat_kerch"][(i / 2) % 2], d.stage.crown(p.body) + Vector3(0, -0.035, 0), Vector3.ZERO, 1.16)
	var paw: Vector3 = Vector3(-0.31, 0.385, 0) - p.body.skel.get_bone_global_rest(Animal.FORER).origin
	if i == 0: on.call(Animal.FORER, "qbroom", paw, Vector3(-0.35, 0, 0), 1.0); p.set_meta("broom", true)
	elif i == 2 or i == 6: on.call(Animal.FORER, "qbask", paw + Vector3(0, -0.24, 0), Vector3.ZERO, 0.85)
# ---------- где можно пройти ----------
func _ok(x: float, z: float) -> bool:
	if Vector2(x, z).length() > 17.0 or Vector2(x, z).length() < 1.9: return false
	for c: Array in land.solid_: if Vector2(x - c[0], z - c[1]).length() < c[2]: return false
	return true
func _spot() -> Vector3:
	for k in 40: var a := randf() * TAU; var r := randf_range(2.6, 12.5); var x := sin(a) * r; var z := cos(a) * r; if _ok(x, z): return land.on_land(Vector3(x, 0, z))
	return land.on_land(Vector3(0, 0, 3.0))
func _go(f: Dictionary, to: Vector3) -> void: f.to = to; f.stuck = 0.0
func _step(f: Dictionary, dt: float, v: float) -> bool:   # шаг к цели, обходя углы: пробует отклониться всё сильнее
	var p: Puppet = f.p; var g := Vector2(f.to.x - p.position.x, f.to.z - p.position.z); var L := g.length(); if L < 0.25: f.v = 0.0; return true
	var a := atan2(g.x, g.y); var mine := d.pos(d.me()); var side: float = f.get("side", 1.0); var ok := false; for k in 9:
		var b: float = a + side * (0.0 if k == 0 else 0.42 * ceilf(k / 2.0) * (1.0 if k % 2 else -1.0)); var q := p.position + Vector3(sin(b), 0, cos(b)) * 0.55
		var free := _ok(q.x, q.z) and Vector2(q.x - mine.x, q.z - mine.z).length() > 0.75
		if free: for o: Dictionary in folk: if o != f and not (f.kid and o.kid) and Vector2(o.p.position.x - q.x, o.p.position.z - q.z).length() < 0.6: free = false
		if free: a = b; ok = true; break
	f.stuck += dt * (2.0 if not ok else 0.35); if f.stuck > 6.0: f.side = -side; f.stuck = 0.0; return true
	f.v = move_toward(f.v, v if ok else 0.0, dt * 5.0); p.rotation.y = lerp_angle(p.rotation.y, a + PI, 1.0 - exp(-8.0 * dt)); p.position += Vector3(sin(a), 0, cos(a)) * f.v * dt; p.position.y = land.high(p.position.x, p.position.z); return false
func _face(f: Dictionary, to: Vector3, dt: float) -> void: var p: Puppet = f.p; var v := to - p.position; p.rotation.y = lerp_angle(p.rotation.y, atan2(-v.x, -v.z), 1.0 - exp(-6.0 * dt)); p.look_to(to + Vector3(0, 0.8, 0))
func _say(f: Dictionary, t: String) -> void:   # слова над головой
	if f.cool > 0.0: return
	var p: Puppet = f.p; if is_instance_valid(f.say): f.say.queue_free()
	var l := Label3D.new(); l.text = t; l.font = UI.bold(700); l.font_size = 44; l.outline_size = 14; l.outline_modulate = Color(0.12, 0.06, 0.08, 0.9); l.modulate = Color("fff0d0"); l.pixel_size = 0.0042 / p.size; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.width = 620; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.position.y = 1.55; l.visibility_range_end = 13.0; l.visibility_range_end_margin = 3.0; l.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF; p.add_child(l); f.say = l; var s := 0.9 + t.length() * 0.055; f.cool = s + 0.6; p.say(s); if d.pos(d.me()).distance_to(p.position) < 14.0: d.stage._chirp(p, s)
	var w := create_tween(); w.tween_interval(s + 1.0); w.tween_property(l, "modulate:a", 0.0, 0.35); w.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.35); w.tween_callback(l.queue_free)
# ---------- каждый кадр ----------
func _process(dt: float) -> void:
	if land.where != "world" or not is_instance_valid(d.stage) or land.realm == null: visible = false; return
	visible = true; var me := d.pos(d.me()); var near := Vector2(me.x, me.z).length() < 34.0; for f: Dictionary in folk: if not f.get("in", false): f.p.visible = near
	_beasts(dt, me); if not near: return
	_hi -= dt; _gab -= dt; var bad: bool = land.mood == "storm" or (d.fighting() and Vector2(d.pub.fray.at.origin.x, d.pub.fray.at.origin.z).length() < 30.0); var night: bool = land.mood == "night"; var dance: bool = d.play.me() != null and d.play.me()._emote in ["dance", "robot", "spin"]
	for i in folk.size():
		var f: Dictionary = folk[i]; var p: Puppet = f.p; f.t -= dt; f.cool = maxf(0.0, f.cool - dt); p.pose = "idle"; var home: bool = bad or (night and i % 2 == 0); var gap := Vector2(me.x - p.position.x, me.z - p.position.z).length()
		if f.get("in", false):
			if not home and f.t < 0.0: f["in"] = false; p.visible = true; f.do = "tag" if f.kid else "stand"; f.t = randf_range(1.0, 3.0)
			continue
		if home:
			if f.do != "home": f.do = "home"; p.position.y = land.high(p.position.x, p.position.z); _go(f, _door(p.position)); if randf() < 0.6: _say(f, (WET if land.mood == "storm" else ["Драка! Прячься!", "Ой, мамочки!", "Бей их, герои!"] if bad else NIGHT).pick_random())
			if _step(f, dt, 2.9 if bad else 1.4) and Vector2(p.position.x - f.to.x, p.position.z - f.to.z).length() < 0.6: f["in"] = true; p.visible = false; f.t = randf_range(2.0, 9.0)
			elif f.v == 0.0: _go(f, _door(p.position))
		elif dance and gap < 5.5: _face(f, me, dt); f.v = 0.0; p.pose = "dance" if i % 3 else "clap"; f.do = "stand" if f.do == "bench" else f.do; p.position.y = land.high(p.position.x, p.position.z)
		elif f.kid: _tag(f, dt, me, gap)
		else: _adult(f, dt, me, gap)
		p.speed = clampf(f.v / 2.2, 0.0, 1.3)
		if f.v > 0.1: p.look_to(p.position - p.global_basis.z * 3.0 + Vector3(0, 0.8, 0))
func _door(p: Vector3) -> Vector3:
	var b := Vector3.ZERO
	for k: int in [0, 1, 4, 5]: var a := Atlas.face(k); var q := Vector3(sin(a), 0, cos(a)) * 10.3; b = q if b == Vector3.ZERO or p.distance_to(q) < p.distance_to(b) else b
	return b
func _adult(f: Dictionary, dt: float, me: Vector3, gap: float) -> void:
	var p: Puppet = f.p
	if gap < 3.0 and f.do in ["stand", "walk", "sweep"] and _hi <= 0.0: _hi = 9.0; f.do = "hello"; f.t = 2.4; f.v = 0.0; _say(f, (HI + GOSSIP.get(land.plan.story, [])).pick_random())
	match f.do:
		"hello": _face(f, me, dt); p.pose = "wave" if f.t > 1.0 else "idle"; if f.t < 0.0: _next(f)
		"walk": if _step(f, dt, 1.15): f.v = 0.0; _next(f)
		"sit":   # идёт к лавке, потом садится
			if _step(f, dt, 1.15): f.do = "bench"; f.v = 0.0; f.t = randf_range(9.0, 18.0); var b: Transform3D = f.b; p.position = b * Vector3(f.bx, 0.0, -0.13); p.position.y = b.origin.y + 0.15; p.rotation.y = b.basis.get_euler().y
		"bench": p.pose = "sit"; p.look_to(me + Vector3(0, 0.8, 0) if gap < 5.0 else p.position - p.global_basis.z * 3.0 + Vector3(0, 0.8 + 0.3 * sin(f.t), 0)); if f.t < 0.0: var o: Transform3D = f.b; p.position = land.on_land(o * Vector3(f.bx, 0, -1.0)); _next(f)
		"chat":
			var o: Dictionary = f.mate; if o.do != "chat" or o.mate != f: _next(f); return
			if f.p.position.distance_to(o.p.position) > 1.25 and f.t > 0.0: _step(f, dt, 1.15); f.to = o.p.position; return
			f.v = 0.0; _face(f, o.p.position, dt); if f.t > 0.0: f.t = 0.0; f.line = 0
			if f.lead:
				if f.line == 0: f.line = 1; f.q = TALK.pick_random(); _say(f, f.q[0])
				elif f.line == 1 and f.t < -2.4: f.line = 2; _say(o, f.q[1])
				elif f.line == 2 and f.t < -5.2: f.line = 0 if randf() < 0.5 else 3; f.t = 0.0
				elif f.line == 3 and f.t < -1.5: _next(f); _next(o)
			elif f.t < -30.0: _next(f)
		"sweep": p.pose = "sweep"; if f.t < 0.0: _next(f)
		_: p.pose = "think" if int(f.t) % 5 == 3 else "idle"; if f.t < 0.0: _next(f)
func _next(f: Dictionary) -> void:
	var r := randf(); f.v = 0.0
	if r < 0.24:
		for o: Dictionary in folk: if o != f and not o.kid and o.do in ["stand", "walk"]: for q: Array in [[f, o, true], [o, f, false]]: q[0].do = "chat"; q[0].mate = q[1]; q[0].lead = q[2]; q[0].t = 25.0; q[0].line = 0; q[0].v = 0.0; _go(q[0], q[1].p.position)
		if f.do == "chat": return
	if r < 0.44 and land.benches:
		var k := randi() % (land.benches.size() * 2); var b: Transform3D = land.benches[k / 2]; if not folk.any(func(o: Dictionary) -> bool: return o != f and o.get("bk", -1) == k and o.do in ["sit", "bench"]): f.bk = k; f.b = b; f.bx = -0.38 + 0.76 * (k % 2); f.do = "sit"; _go(f, b * Vector3(f.bx, 0, -0.85)); return
	if r < 0.62 and f.p.has_meta("broom"): f.do = "sweep"; f.t = randf_range(5.0, 9.0); return
	if r < 0.80 or f.do != "walk": f.do = "walk"; _go(f, _spot()); return
	f.do = "stand"; f.t = randf_range(2.0, 5.0)
func _tag(f: Dictionary, dt: float, me: Vector3, gap: float) -> void:   # догонялки: один водит
	var p: Puppet = f.p; var kids: Array = folk.filter(func(o: Dictionary) -> bool: return o.kid and not o.get("in", false))
	if f.do == "yay": p.pose = "cheer"; f.v = 0.0; f.do = "tag" if f.t < 0.0 else "yay"
	elif f.do == "rest": p.pose = "laugh"; f.v = 0.0; _face(f, me if gap < 4.0 else Vector3.ZERO, dt); f.do = "tag" if f.t < 0.0 else "rest"; f.t = randf_range(10.0, 20.0) if f.t < 0.0 else f.t
	elif f.get("it", false):
		var b: Dictionary = {}; for o: Dictionary in kids: if o != f and (b.is_empty() or o.p.position.distance_to(p.position) < b.p.position.distance_to(p.position)): b = o
		if b.is_empty(): f.do = "rest"; f.t = 3.0; return
		f.to = b.p.position; f.stuck = 0.0; _step(f, dt, 2.7); if p.position.distance_to(b.p.position) < 0.55: f.it = false; b.it = true; b.do = "rest"; b.t = 1.8; f.do = "yay"; f.t = 0.9; _say(f, KID[2 + randi() % 2])
	else:
		if f.t < -20.0: f.do = "rest"; f.t = 2.5; return
		if _step(f, dt, 2.45) or f.v < 0.1: _go(f, _spot()); if randf() < 0.12: _say(f, KID[randi() % 2])
# ---------- мелочь в глуши ----------
func _beasts(dt: float, me: Vector3) -> void:
	var t := Atlas.tile(me); if t != _tile:
		_tile = t; for w: Dictionary in wild: w.p.queue_free()
		wild.clear(); if t > 0 and land.plan.tiles[t] in WILD:
			var q: Array = WILD[land.plan.tiles[t]]; for i in (4 if Gfx.high else 2): var p := Puppet.make(q[0], q[1]); add_child(p); p.position = _den(t, me); wild.append({"p": p, "to": p.position, "t": randf() * 3.0, "v": 0.0, "k": 1.0, "gone": false})
	for w: Dictionary in wild:
		var p: Puppet = w.p; var v := Vector2(p.position.x - me.x, p.position.z - me.z); w.t -= dt
		if w.gone:
			w.k = maxf(0.001, w.k - dt * 3.0); if w.t < 0.0 and w.k < 0.01: p.position = _den(t, me); w.to = p.position; w.gone = false; w.t = 2.0
		else: w.k = minf(1.0, w.k + dt * 2.0)
		if v.length() < 3.6 and not w.gone and w.t < 100.0 and not w.get("run", false): w.run = true; w.to = land.on_land(p.position + Vector3(v.x, 0, v.y).normalized() * 5.0); w.t = 1.5; Snd.at("talk%d" % (randi() % 8), p, -9.0, 1.9)
		if w.get("run", false) and w.t < 0.0: w.run = false; w.gone = true; w.t = randf_range(4.0, 9.0)
		elif not w.gone and not w.get("run", false) and w.t < 0.0: w.t = randf_range(1.5, 5.0); var a := randf() * TAU; var q := p.position + Vector3(sin(a), 0, cos(a)) * randf_range(0.8, 2.4); if not land._busy(q.x, q.z, 0.3): w.to = q
		var g := Vector2(w.to.x - p.position.x, w.to.z - p.position.z); w.v = move_toward(w.v, (3.2 if w.get("run", false) else 0.7) if g.length() > 0.15 else 0.0, dt * 9.0)
		if g.length() > 0.05: p.rotation.y = lerp_angle(p.rotation.y, atan2(-g.x, -g.y), 1.0 - exp(-10.0 * dt)); g = g.normalized() * minf(g.length(), w.v * dt); p.position += Vector3(g.x, 0, g.y)
		p.position.y = land.high(p.position.x, p.position.z); p.speed = clampf(w.v * 1.4, 0.0, 1.0); p.scale = Vector3.ONE * p.size * float(w.k)
func _den(t: int, me: Vector3) -> Vector3:
	var h := Atlas.hub(t); for k in 30: var a := randf() * TAU; var r := randf_range(3.0, 17.0); var p := h + Vector3(sin(a), 0, cos(a)) * r; if not land._busy(p.x, p.z, 0.6) and Vector2(p.x - me.x, p.z - me.z).length() > 8.0: return land.on_land(p)
	return land.on_land(h + Vector3(5, 0, 5))
