class_name Intro extends Node3D
# Заставка: дорога, приезд, двор, холл, двери захлопываются, призрак объясняет правила. Героями снимаются сами игроки.
signal done
var kinds: Array = []
var names: Array = []
var ids: Array = []
var _vo := {}
var out: Outside
var hall: Hall
var skip := false
var cam := Camera3D.new()
var acts: Array[Animal] = []
var clown: Clown
var bus: Node3D
var hud: Control
var sub: Label
var _bars: Array[ColorRect] = []
var black: ColorRect
var _c0 := [Vector3.ZERO, Vector3.ZERO]
var _c1 := [Vector3.ZERO, Vector3.ZERO]
var _ct := 0.0
var _cd := 1.0
var _shake := 0.0
var _drive := []            # z0, z1, секунд, прошло
var _follow := Callable()
var _tk := {}               # зверь -> сколько ещё говорит
var _line := []             # речь призрака: env, прошло
var _eng: AudioStreamPlayer
var only := ""              # для проверок: начать с этого кадра
var part := "":             # имя текущего кадра
	set(v):
		part = v
		if only != "": skip = v != only and skip
static func spot(i: int, n: int) -> Vector3:
	var row := i / 4
	var inrow := mini(4, n - row * 4)
	return Vector3((i % 4 - (inrow - 1) * 0.5) * 1.15 + (0.3 if row % 2 else 0.0), 0, 5.2 + row * 1.15)
func _ready() -> void:
	add_child(cam)
	var fl := OmniLight3D.new()
	fl.light_cull_mask = 2
	fl.light_energy = 0.55
	fl.omni_range = 11.0
	fl.light_color = Color("cfe0ff")
	fl.position = Vector3(0.8, 0.6, 0.2)
	cam.add_child(fl)
	cam.fov = 58
	var l := CanvasLayer.new()
	l.layer = 5
	add_child(l)
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_child(hud)
	for q in 2:
		var b := ColorRect.new()
		b.color = Color.BLACK
		b.set_anchors_preset(Control.PRESET_TOP_WIDE if q == 0 else Control.PRESET_BOTTOM_WIDE)
		b.offset_top = 0 if q == 0 else -96
		b.offset_bottom = 48 if q == 0 else 0
		hud.add_child(b)
		_bars.append(b)
	black = ColorRect.new(); black.color = Color.BLACK; black.set_anchors_preset(Control.PRESET_FULL_RECT); hud.add_child(black)
	sub = UI.label("", 25, Color.WHITE, 650)
	sub.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	sub.offset_top = -92
	sub.offset_bottom = -4
	sub.offset_left = 140
	sub.offset_right = -140
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud.add_child(sub)
	for i in kinds.size(): var a := Animal.make(kinds[i]); acts.append(a)
	Voice.heard.connect(func(i: int, lv: float, mn: int) -> void: _vo[i] = [lv, mn])
	run()
func w(t: float) -> void:
	var e := t
	while e > 0.0 and not skip and is_inside_tree(): await get_tree().process_frame; e -= get_process_delta_time()
func shot(p0: Vector3, l0: Vector3, p1: Vector3, l1: Vector3, d: float) -> void:
	_c0 = [p0, l0]
	_c1 = [p1, l1]
	_ct = 0.0
	_cd = d
	_follow = Callable()
func fade(to: float, d: float) -> void:
	if skip: black.color.a = to
	else: create_tween().tween_property(black, "color:a", to, d)
func who(i: int) -> Animal:
	return acts[i % acts.size()]
func say(i: int, t: String, d: float, manner := 1) -> void:
	if skip: return
	i = i % acts.size()
	sub.text = "%s:  %s" % [names[i], t]
	sub.add_theme_color_override("font_color", Color(Animal.TINT[kinds[i]]).lightened(0.45))
	_tk[acts[i]] = d * 0.75
	acts[i].manner = manner
	Snd.babble(acts[i], kinds[i], int(d * 5.0))
	await w(d)
	sub.text = ""
func ghost(n: String, pose: String, evil: float, extra := 0.5) -> void:
	if skip: return
	clown.target_evil = evil
	clown.pose = pose
	var l: Dictionary = Snd.lines[n]
	sub.add_theme_color_override("font_color", Color("ff8a80") if evil > 0.5 else Color("a8ffc4"))
	sub.text = l.text if n in ["laugh", "laugh2"] else "Хохотун:  " + String(l.text)
	_line = [l, 0.0]
	var p := Snd.play("v_" + n, 2.0)
	await w(float(l.len) + extra)
	sub.text = ""
	if skip and is_instance_valid(p): p.stop()
func ghost_bg(n: String, pose: String, evil: float) -> void:
	ghost(n, pose, evil)
func put(a: Animal, par: Node3D, p: Vector3, yaw := 0.0, m := "idle") -> void:
	if a.get_parent(): a.get_parent().remove_child(a)
	par.add_child(a)
	a.position = p
	a.rotation = Vector3(0, yaw, 0)
	a.mood = m
	a.speed = 0.0
	if a.mesh: a.mesh.layers = 2 if par == hall else 8
func walk(a: Animal, to: Vector3, d: float, yaw := 0.0) -> void:
	var g := to - a.position
	a.rotation.y = atan2(-g.x, -g.z)
	a.speed = g.length() / d
	a.mood = "idle"
	var t := create_tween()
	t.tween_property(a, "position", to, d)
	await w(d)
	if skip: t.kill()
	a.position = to
	a.speed = 0.0
	if not skip: create_tween().tween_property(a, "rotation:y", yaw, 0.3)
func _process(d: float) -> void:
	_ct += d; var k := clampf(_ct / _cd, 0, 1); k = k * k * (3.0 - 2.0 * k); var p: Vector3 = _c0[0].lerp(_c1[0], k); var l: Vector3 = _c0[1].lerp(_c1[1], k)
	if _drive.size(): _drive[3] += d
	if _drive.size():
		var u2: float = clampf(_drive[3] / _drive[2], 0, 1)
		if _drive.size() > 4: u2 = 1.0 - pow(1.0 - u2, 2.0)
		var z: float = lerpf(_drive[0], _drive[1], u2)
		var dx := (Outside.road_x(z + 0.5) - Outside.road_x(z - 0.5))
		bus.position = Vector3(Outside.road_x(z), 0.03 * absf(sin(z * 2.1)) + 0.02 * sin(z * 5.3), z)
		bus.rotation = Vector3(0.006 * sin(z * 2.7), atan2(dx, 1.0), 0.010 * sin(z * 1.9))
	if _follow.is_valid(): var r: Array = _follow.call(k); p = r[0]; l = r[1]
	_shake = maxf(0.0, _shake - d * 1.8)
	p += Vector3(sin(_ct * 71.0), sin(_ct * 83.0 + 1.0), 0) * 0.05 * _shake
	if cam.is_inside_tree() and p.distance_to(l) > 0.01: cam.global_position = p; cam.look_at(l)
	for a: Animal in _tk.keys():
		_tk[a] -= d
		if is_instance_valid(a): a.talk = (0.45 + 0.55 * absf(sin(_ct * 14.0))) if _tk[a] > 0.0 else 0.0
	for i in mini(ids.size(), acts.size()):
		if ids[i] in _vo and is_instance_valid(acts[i]) and _tk.get(acts[i], 0.0) <= 0.0: acts[i].talk = _vo[ids[i]][0]; acts[i].manner = _vo[ids[i]][1]
	if _line.size() and clown: _line[1] += d; clown.voice(_line[0], _line[1])
func scene(n: Node3D) -> void:   # показать только улицу или только холл
	for q: Node3D in [out, hall]:
		if q == n and q.get_parent() == null: add_child(q)
		elif q != n and q.get_parent() == self: remove_child(q)
	cam.current = true
func run() -> void:
	scene(hall); hall.mood(0.0); scene(out); out.lit(0.0); bus = Node3D.new(); out.add_child(bus); var bm := Kit.model("bus", false, false); bus.add_child(bm)
	for q in [-1, 1]:
		var hl := SpotLight3D.new()
		hl.position = Vector3(q * 0.88, 0.92, -2.9)
		hl.rotation.x = -0.08
		hl.spot_range = 26
		hl.spot_angle = 26
		hl.light_color = Color("fff0c0")
		hl.light_energy = 9.0
		bus.add_child(hl)
	var il := OmniLight3D.new(); il.position = Vector3(0, 2.3, -0.4); il.light_color = Color("ffc480"); il.light_energy = 1.5; il.omni_range = 3.6; bus.add_child(il)
	for i in acts.size(): put(acts[i], bus, Vector3([-0.42, 0.42, -1.0, 1.0][i % 4], 0.68 + 0.13 * (i / 4 % 3), [-0.70, 0.50, 1.70][i / 4 % 3]), 0.0, "sit")
	Snd.music("m_road", -9.0); _eng = Snd.play("engine", -24); _eng.stream = Snd.get_s("engine", true); _eng.play()
	part = "road"
	_drive = [196.0, 128.0, 7.0, 0.0]
	var zc := 158.0
	shot(Vector3(Outside.road_x(zc) + 4.2, 0.9, zc), Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, 7.0)
	var cp: Vector3 = _c0[0]
	_follow = func(_k: float) -> Array: return [cp, bus.position + Vector3(0, 1.2, 0)]
	fade(0.0, 1.2)
	await w(5.0)
	if not skip:
		for a in acts:
			if randf() < 0.5: a.mood = "sit"
	part = "cabin"; _drive = [150.0, 62.0, 15.0, 0.0]; _follow = func(k: float) -> Array: return [bus.to_global(Vector3(lerpf(0.28, -0.28, k), 2.34, -2.62)), bus.to_global(Vector3(0, 1.30, 0.25))]
	_ct = 0.0
	_cd = 15.0
	await w(0.8)
	await say(0, "Дворец, камин, бассейн! И всё за копейки!", 3.2)
	await say(1, "А почему так дёшево?", 2.2)
	await say(2, "Отзыв всего один: «Мы до сих пор здесь».", 3.4)
	await say(0, "Вот! Людям так понравилось, что не уехали!", 3.3)
	await w(0.5)
	part = "gate"
	Snd.music("m_arrive", -7.0, 2.5)
	_drive = [74.0, 17.0, 9.0, 0.0, 1]
	_ct = 0.0
	_cd = 9.0
	_follow = func(k: float) -> Array: return [Vector3(Outside.road_x(bus.position.z + 8.0) * 0.8, lerpf(2.6, 6.2, k), bus.position.z + lerpf(8.5, 11.0, k)), Vector3(0, lerpf(2.5, 7.0, k), minf(bus.position.z - 14.0, 0.0))]
	await w(1.0)
	Snd.play("gate", -4.0)
	for q in 2: create_tween().tween_property(out.gates[q], "rotation:y", 1.75 if q == 0 else -1.75, 2.6).set_trans(Tween.TRANS_SINE)
	await w(3.6)
	if not skip: out.lightning(); Snd.play("thunder", 0.0); _shake = 0.5
	await w(1.0); var lt := create_tween(); lt.tween_method(func(v: float) -> void: out.lit(v), 0.0, 1.0, 2.2); await w(3.4)
	if is_instance_valid(_eng): create_tween().tween_property(_eng, "volume_db", -60.0, 0.6)
	part = "yard"
	_drive = []
	for q in bus.get_children(): if q is SpotLight3D: q.light_energy = 2.0; q.light_cull_mask = 1
	bus.position = Vector3(5.6, 0, 19.0)
	bus.rotation = Vector3(0, 0.55, 0)
	out.lit(1.0)
	for i in acts.size(): var sp := spot(i, acts.size()); put(acts[i], out, Vector3(sp.x, 0.02, sp.z + 5.2), 0.0)
	shot(Vector3(-1.6, 0.7, 15.4), Vector3(0, 4.2, 0), Vector3(1.4, 1.1, 14.6), Vector3(0, 6.6, 0), 5.5)
	if not skip:
		for a in acts: a.look = Vector2(0, 0.45)
	await w(0.8); await say(1, "Ого... Это точно наш?", 2.4); await w(0.3)
	shot(Vector3(0, 2.5, 5.9), Vector3(0, 0.95, 11), Vector3(0, 2.1, 6.6), Vector3(0, 0.95, 11), 5.5)
	await w(0.5)
	Snd.play("creak", -2.0)
	for q in 2: create_tween().tween_property(out.doors[q], "rotation:y", 1.45 if q == 0 else -1.45, 2.2).set_trans(Tween.TRANS_SINE)
	await w(1.0)
	if not skip:
		for a in acts: a.mood = "startle"
	await w(0.9)
	if not skip:
		for a in acts: a.mood = "idle"; a.look = Vector2.ZERO
	await say(0, "Дверь сама открылась. Сервис!", 2.6); part = "enter"
	fade(1.0, 0.35)
	await w(0.4)
	scene(hall)
	hall.mood(0.0)
	hall.open_front(1.0)
	for i in acts.size(): var sp := spot(i, acts.size()); put(acts[i], hall, Vector3(clampf(sp.x, -1.2, 1.2), 0, 15.0 + sp.z * 0.55))
	shot(Vector3(-2.4, 3.6, -1.6), Vector3(0, 1.2, 12), Vector3(-4.6, 1.8, 1.0), Vector3(0, 1.4, 8), 7.0); fade(0.0, 0.5); Snd.music("m_hall", -11.0, 2.0)
	for i in acts.size(): _enter(i)
	await w(6.2)
	shot(Vector3(2.8, 1.0, 9.0), Vector3(0, 3.6, -4), Vector3(1.0, 1.7, 9.6), Vector3(0, 4.6, -6), 4.5)
	if not skip:
		for i in acts.size(): acts[i].look = Vector2(0.5 if i % 2 else -0.5, 0.3)
	await say(3, "Да это же дворец! Чур, моя комната самая большая!", 3.4); part = "slam"; await w(0.4)
	shot(Vector3(0.0, 1.5, 9.2), Vector3(0, 2.0, 14), Vector3(0.0, 1.5, 8.6), Vector3(0, 2.0, 14), 1.6)
	await w(0.7)
	Snd.music("", 0, 0.05)
	for q in 2: create_tween().tween_property(hall.leaves[q], "rotation:y", 0.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await w(0.16)
	hall.open_front(0.0)
	if not skip:
		Snd.play("slam", 4.0)
		_shake = 1.6
		for a in acts: a.mood = "startle"; a.look = Vector2.ZERO; create_tween().tween_property(a, "rotation:y", PI, 0.25); Snd.at("gasp", a, -6.0, randf_range(0.8, 1.4))
	await w(1.0)
	part = "dark"
	shot(Vector3(0, 1.7, 1.6), Vector3(0, 1.0, 7), Vector3(0, 1.4, 2.4), Vector3(0, 1.0, 7), 6.0)
	if not skip:
		for a in acts: create_tween().tween_property(a, "rotation:y", 0.0, 0.3)
	for v in [0.2, 1.0, 0.1, 0.7, 0.0]:
		hall.mood(0.0, v)
		if not skip: Snd.play("zap", -8.0, randf_range(0.8, 1.2))
		await w(randf_range(0.07, 0.22))
	await w(0.7)
	hall.mood(0.75, 0.0)
	Snd.music("m_hall_dark", -13.0, 2.0)
	if not skip:
		for a in acts: a.mood = "cower"
	await say(1, "Эй! Кто закрыл дверь?", 2.0, 0); await say(2, "Не я...", 1.6, 0); await say(0, "И не я...", 1.4, 0)
	part = "ghost"
	clown = Clown.new()
	hall.add_child(clown)
	clown.scale = Vector3.ONE * 2.0
	clown.position = Vector3(0, -1.6, 9.8)
	clown.rotation.y = 0.0
	clown.look_at_pos = Vector3(0, 1.2, 2.4)
	clown.evil = 1.0; clown.target_evil = 1.0
	clown.show = 0.0
	var ct := create_tween().set_parallel()
	ct.tween_property(clown, "position:y", 0.75, 1.6).set_trans(Tween.TRANS_SINE)
	ct.tween_property(clown, "show", 1.0, 1.2)
	if not skip: Snd.play("ghost", -2.0); shot(Vector3(0, 1.4, 2.4), Vector3(0, 1.0, 7), Vector3(0, 1.3, 2.0), Vector3(0, 2.0, 9), 2.4)
	await w(1.5); await ghost("c1", "scare", 1.0, 0.1)
	if not skip:   # бросок прямо в камеру
		Snd.play("scream", 3.0); _shake = 1.8; shot(Vector3(0, 1.45, 2.0), Vector3(0, 1.5, 9), Vector3(0, 1.45, 1.8), Vector3(0, 1.45, 9), 1.2); clown.rage = 1.0
		for a in acts: a.mood = "cower"
		var lt2 := create_tween(); lt2.tween_property(clown, "position", Vector3(0, -0.28, 5.0), 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN); lt2.tween_property(clown, "position", Vector3(0, -0.24, 4.45), 0.75)
		clown.look_at_pos = Vector3(0, 1.4, 1.8)
	await w(1.05); black.color.a = 1.0; await w(0.35); clown.rage = 0.0; clown.target_evil = 0.0; clown.evil = 0.0; clown.position = Vector3(0, 0.75, 9.8); await w(0.45); black.color.a = 0.0
	if not skip:
		for a in acts: a.mood = "startle"; create_tween().tween_property(a, "rotation:y", PI, 0.22); Snd.at("gasp", a, -4.0, randf_range(0.8, 1.4))
	shot(Vector3(-2.2, 1.9, 5.6), Vector3(0, 2.2, 9.8), Vector3(-1.5, 2.0, 6.2), Vector3(0, 2.3, 9.8), 4.5)
	if clown: clown.look_at_pos = Vector3(-1.5, 2, 6)
	await ghost("laugh", "laugh", 0.0, 0.3)
	await ghost("c2", "bow", 0.0, 0.2)
	if not skip:
		for a in acts: a.mood = "idle"
	part = "rules"
	hall.mood(0.6, 1.0)
	clown.position = Vector3(0, 1.5, 0.6)
	clown.show = 1.0
	clown.rotation.y = PI
	clown.look_at_pos = Vector3(0, 1.4, 7)
	for a in acts: a.rotation.y = 0.0
	if not skip: Snd.play("whoosh", -6.0)
	shot(Vector3(2.2, 1.7, 5.0), Vector3(0, 2.9, 0.6), Vector3(1.4, 2.0, 4.6), Vector3(0, 3.0, 0.6), 5.4); await ghost("c3", "talk", 0.0, 0.3)
	if clown: clown.position = Vector3(-5.2, 1.2, 7.2); clown.rotation.y = -PI * 0.55; clown.look_at_pos = Vector3(4.5, 2, 6)
	shot(Vector3(4.5, 2.2, 6.5), Vector3(-10, 2.2, 3.5), Vector3(1.6, 2.4, 0.5), Vector3(-10, 2.2, -6), 6.6); await ghost("c4", "point_r", 0.0, 0.4)
	part = "cellar"
	hall.mood(0.95, 0.4)
	shot(Vector3(-5.6, 1.6, -7.6), Vector3(-6.5, 1.7, -14), Vector3(-6.1, 1.4, -9.4), Vector3(-6.0, 1.7, -14), 7.0)
	if clown: clown.position = Vector3(-4.2, 0.0, -12.6); clown.rotation.y = PI * 0.95; clown.look_at_pos = Vector3(-6.4, 1.3, -11)
	await ghost("c5", "point_l", 1.0, 0.3); hall.mood(0.6, 1.0); part = "end"; clown.position = Vector3(0, 1.3, 1.2); clown.rotation.y = PI; clown.look_at_pos = Vector3(0, 1.2, 7)
	shot(Vector3(-2.6, 1.6, 9.4), Vector3(0, 2.0, 1), Vector3(-1.8, 1.9, 8.8), Vector3(0, 2.2, 1), 7.0)
	await ghost("c6", "juggle", 0.0, 0.3)
	shot(Vector3(0, 1.6, 4.0), Vector3(0, 3.0, 1.2), Vector3(0, 1.8, 3.6), Vector3(0, 3.1, 1.2), 5.0)
	await ghost("c7", "talk", 0.0, 0.1)
	await ghost("laugh", "laugh", 0.0, 0.2)
	fade(1.0, 0.3); await w(0.35); finish()
func finish() -> void:
	set_process(false)
	if is_instance_valid(_eng): _eng.queue_free()
	hall.mood(0.6)
	hall.open_front(0.0)
	scene(hall)
	if clown: clown.queue_free()
	if bus: bus.queue_free()
	for a in acts:
		if is_instance_valid(a): a.queue_free()
	remove_child(hall); done.emit()
func _enter(i: int) -> void:
	await w(0.25 * i)
	await walk(acts[i], Vector3(acts[i].position.x, 0, 12.6), 1.1)
	await walk(acts[i], spot(i, acts.size()), 3.0)
