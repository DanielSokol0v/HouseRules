class_name SlasherPowers extends Node
# способности маньяков. Просит игрок, решает хозяин, показывает каждый у себя. Числа в killers.gd
var d: Slasher
# у маньяка на экране
var cq := 0.0                # сколько ждать первую способность
var cw := 0.0                # и вторую
var hold := 0.0              # занят движением способности
var aiming := false
var ready_ := 0.0            # сколько уже целится
var still := 0.0             # сколько стоит спокойно (следопыт)
var load_ := 0.0
var trail: Array = []        # [место, возраст, когда показали]
# у всех
var _traps := {}
var _wall: Node3D
var _wsig := ""
var _ghost: Node3D
var _ga := Vector3.ZERO
var _gb := Vector3.ZERO
var _gt := -1.0
var _hum: AudioStreamPlayer3D
var _eerie := 0.0
var _shine := 0.0
func _ready() -> void: name = "Powers"
func kind() -> String: return d.pub.get("kind", "butcher")
func info() -> Dictionary: return Killers.ALL[kind()]
func _on() -> bool: return d.here() and d.phase == "play"
func fiend() -> Player: var k := d.killer(); return d.folk[k] if k in d.folk and is_instance_valid(d.folk[k]) else null
func fresh() -> void:
	cq = 4.0; cw = 6.0; hold = 0.0; aiming = false; ready_ = 0.0; still = 0.0; load_ = 0.0; trail = []; clear()
func clear() -> void:
	for k: int in _traps: if is_instance_valid(_traps[k]): _traps[k].queue_free()
	_traps = {}; if is_instance_valid(_wall): _wall.queue_free()
	_wall = null; _wsig = ""; if is_instance_valid(_ghost): _ghost.queue_free()
	_ghost = null; _gt = -1.0; if is_instance_valid(_hum): _hum.queue_free()
	_hum = null; _eerie = 0.0
static func pub_new() -> Dictionary: return {"traps": {}, "snared": {}, "wall": [], "mark": 0, "veil": false, "rage": false, "bolts": Killers.BOLTS}
# ---------- хозяин ----------
func begin() -> void: d.S.pw = {"q": 0.0, "w": 0.0, "veil": 0.0, "rage": 0.0, "wall": 0.0, "mark": 0.0, "lost": 0.0, "load": 0.0, "bolt": Killers.BOLT_T, "snare": {}, "free": {}, "trail": {}, "tt": 0.0, "wait": [], "n": 0, "ghost": 0.0, "age": {}, "used": {}}
func use(id: int, slot: int, from: Vector3, yaw: float, pitch: float) -> void:
	if id < 0: cast(id, slot, from, yaw, pitch)
	else: _ask.rpc_id(1, slot, from, yaw, pitch)
@rpc("any_peer", "call_local", "reliable") func _ask(slot: int, from: Vector3, yaw: float, pitch: float) -> void: if multiplayer.is_server(): cast(d._by(), slot, from, yaw, pitch)
func _no(by: int, t: String) -> void: if by > 0: _deny.rpc_id(by, t)
@rpc("authority", "call_local", "reliable") func _deny(t: String) -> void: cq = minf(cq, 0.6); d.ui.say(t, Color("ff9a80"), 1.6); Snd.play("click", -4.0, 0.6)
func cast(by: int, slot: int, from: Vector3, yaw: float, pitch: float) -> void:
	if d.phase != "play" or d.S.is_empty() or by != d.killer() or d.S.stun > 0.0 or by in d.S.jobs.on: return
	var w: Dictionary = d.S.pw; var key: String = ["q", "w"][slot]; if w[key] > 0.3 or w.wait: return
	if d.hold() and not (kind() == "butcher" and slot == 1): return
	if from.distance_to(d.pos(by)) > 2.0: from = d.pos(by)
	var f := Basis(Vector3.UP, yaw) * Vector3.FORWARD; var c := d.camp(); var cd: float = info()[key][2]
	match "%s%d" % [kind(), slot]:
		"butcher1": w.rage = Killers.RAGE; d.pub.rage = true; d.loud(from, 45.0, by); d._all(&"_fx", ["rage", by, 0]); d._push()
		"hunter0":
			var p := from + f * 0.85; p.y = c.high(p.x, p.z) if not c.inside(p) else from.y; var bad_ := c.cages.any(func(q: Dictionary) -> bool: return Slasher.flat(q.p, p) < 3.2) or Slasher.flat(c.car.position, p) < 3.0 or Slasher.flat(c.lever.position, p) < 2.0
			for i: int in d.pub.traps: if Slasher.flat(d.pub.traps[i][0], p) < 1.4: bad_ = true
			if bad_: _no(by, "Здесь капкан не поставить"); return
			if d.pub.traps.size() >= Killers.TRAPS:   # лишний старый капкан убирается
				var free_: Array = d.pub.traps.keys().filter(func(i: int) -> bool: return d.pub.traps[i][2] == 0); if free_.is_empty(): _no(by, "Все капканы заняты"); return
				d.pub.traps.erase(free_[0])
			w.wait = [0.75, func() -> void: w.n += 1; d.pub.traps[w.n] = [p, yaw, 0]; w.age[w.n] = 0.0; d._push()]; _act.rpc("trap", 1.0)
		"hunter1":
			var l := []; for id: int in w.trail: for q: Array in w.trail[id]: if Slasher.flat(q[0], from) < 34.0: l.append([q[0], d.S.tm - q[1]])
			_act.rpc("sniff", 1.2); if by > 0: _smell.rpc_id(by, l)
			elif l: l.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1]); d.brain.B[by].ear = l[0][0]; d.brain.B[by].et = 9.0
		"wraith0": w.veil = Killers.VEIL; d.pub.veil = true; _act.rpc("vanish", 0.7); d._push()
		"wraith1":
			var a := from + f * 1.2; var sp := d.play.get_world_3d().direct_space_state; var q := sp.intersect_ray(PhysicsRayQueryParameters3D.create(from + Vector3(0, 0.9, 0), from + f * 26.0 + Vector3(0, 0.9, 0), 1)); var l := 26.0 if q.is_empty() else maxf(2.0, from.distance_to(q.position) - 1.0); w.ghost = Killers.GHOST; _act.rpc("phantom", 0.8); _mirage.rpc(a, from + f * l)
		"brute0": _act.rpc("slam", 1.35); d.loud(from, 24.0, by); w.wait = [1.0, _slam.bind(by)]
		"brute1":
			var p := from + f * 2.1; p.y = c.high(p.x, p.z) if not c.inside(p) else from.y; var bad_ := p.z > 42.0 or c.cages.any(func(q: Dictionary) -> bool: return Slasher.flat(q.p, p) < 3.6) or Slasher.flat(c.car.position, p) < 4.0 or Slasher.flat(c.lever.position, p) < 3.0 or Slasher.flat(c.boat.position, p) < 4.0
			for id: int in d.S.life: if d.S.life[id].able() and Slasher.flat(d.pos(id), p) < 1.5: bad_ = true
			if bad_: _no(by, "Здесь проход не завалить"); return
			_act.rpc("wall", 1.1); d.loud(from, 30.0, by); w.wait = [0.55, func() -> void: w.wall = Killers.WALL; d.pub.wall = [p, yaw]; d._push()]
		"ranger0":
			var dir := Basis.from_euler(Vector3(pitch, yaw, 0)) * Vector3.FORWARD; var best := 0; var bd := 0.93; var eye := from + Vector3(0, d.K().eye, 0)
			for id: int in d.S.life:
				if not d.S.life[id].able() or id in d.pub.hid: continue
				var g := d.pos(id) + Vector3(0, 0.6, 0) - eye; var v := g.normalized().dot(dir); if g.length() < 48.0 and v > bd and not d.wall(from, d.pos(id)): bd = v; best = id
			if best == 0: _no(by, "Наведите взгляд на выжившего"); return
			w.mark = Killers.MARK; w.lost = 0.0; d.pub.mark = best; _act.rpc("mark", 0.7); d._push()
		_: return
	w.used[key] = w.used.get(key, 0) + 1; w[key] = cd * d.K().cool_k; if by > 0: _went.rpc_id(by, slot, w[key])
@rpc("authority", "call_local", "reliable") func _went(slot: int, cd: float) -> void:
	if slot == 0: cq = cd
	else: cw = cd
func _slam(by: int) -> void:
	var p := d.pos(by); if not by in d.folk: return
	var o := p + Basis(Vector3.UP, d.folk[by].yaw) * Vector3(0, 0, -1.5); _quake.rpc(o); d.loud(o, 40.0, by); var c := d.camp(); var ch := false
	for i: int in d.pub.pals.keys(): if d.pub.pals[i] == 1 and Slasher.flat(c.pals[i].p, o) < 2.8: d.pub.pals[i] = 2; ch = true
	for i: int in d.pub.doors.keys(): if d.pub.doors[i] == 1 and Slasher.flat(c.leaves[i].p, o) < 2.8: d.pub.doors[i] = 2; ch = true
	for id: int in d.S.life:
		var l: Life = d.S.life[id]; if not l.able() or l.safe > 0.0 or id in d.pub.hid or id in d.pub.car or id in d.pub.boat: continue
		var r := Slasher.flat(d.pos(id), o); if r > 4.8 or absf(d.pos(id).y - p.y) > 1.5 or d.wall(p, d.pos(id)): continue
		if r < 1.9: d.wound(by, id)
		var v := (d.pos(id) - o) * Vector3(1, 0, 1); _knock.rpc(id, v.normalized() * lerpf(7.5, 4.0, r / 4.8)); d._unhand(id)
	if ch: d._push()
func let_go(id: int) -> void:   # вытащили из капкана или выбрался
	if not id in d.pub.snared: return
	d.pub.traps.erase(d.pub.snared[id]); d.pub.snared.erase(id); d.S.pw.snare.erase(id); d.S.pw.free[id] = 2.5
func serve(dt: float) -> bool:   # каждый кадр у хозяина; true: надо разослать
	var w: Dictionary = d.S.get("pw", {}); if w.is_empty(): return false
	var ch := false; var by := d.killer(); w.q = maxf(0.0, w.q - dt); w.w = maxf(0.0, w.w - dt); w.load = maxf(0.0, w.load - dt)
	if w.wait:
		w.wait[0] -= dt
		if d.S.stun > 0.0: w.wait = []
		elif w.wait[0] <= 0.0: var f: Callable = w.wait[1]; w.wait = []; f.call()
	if w.veil > 0.0:
		w.veil -= dt; if w.veil <= 0.0 or d.S.stun > 0.0: w.veil = 0.0; d.pub.veil = false; d.S.kcool = maxf(d.S.kcool, 0.9); ch = true
	if w.rage > 0.0:
		w.rage -= dt; var c := d.camp(); var p := d.pos(by)
		for i: int in d.pub.pals: if d.pub.pals[i] == 1 and Slasher.flat(c.pals[i].p, p) < 1.5: d.pub.pals[i] = 2; d.loud(p, 40.0, by); ch = true
		for i: int in d.pub.doors: if d.pub.doors[i] == 1 and Slasher.flat(c.leaves[i].p, p) < 1.35: d.pub.doors[i] = 2; d.loud(p, 40.0, by); ch = true
		if w.rage <= 0.0 or d.S.stun > 0.0: w.rage = 0.0; d.pub.rage = false; ch = true
	if w.wall > 0.0: w.wall -= dt; if w.wall <= 0.0: d.pub.wall = []; ch = true
	if w.ghost > 0.0: w.ghost -= dt
	if d.pub.mark:
		var m: int = d.pub.mark; w.mark -= dt; w.lost = w.lost + dt if m in d.pub.hid or d.wall(d.pos(by), d.pos(m)) else 0.0
		if w.mark <= 0.0 or w.lost > 4.0 or m in d.pub.hid or not m in d.S.life or not d.S.life[m].able(): d.pub.mark = 0; ch = true
	if d.pub.bolts < Killers.BOLTS: w.bolt -= dt; if w.bolt <= 0.0: w.bolt = Killers.BOLT_T; d.pub.bolts += 1; ch = true
	for id: int in w.free.keys(): w.free[id] -= dt; if w.free[id] <= 0.0: w.free.erase(id)
	for i: int in w.age: w.age[i] += dt
	for i: int in d.pub.traps:
		var q: Array = d.pub.traps[i]; if q[2] != 0 or w.age.get(i, 0.0) < 1.0: continue
		for id: int in d.S.life:
			if d.S.life[id].able() and not id in d.pub.snared and not id in w.free and not id in d.pub.hid and Slasher.flat(d.pos(id), q[0]) < 0.46 and absf(d.pos(id).y - q[0].y) < 0.7: q[2] = id; d.pub.snared[id] = i; w.snare[id] = Killers.TRAP_SELF; w.used.snap = w.used.get("snap", 0) + 1; d._unhand(id); _snap.rpc(i, id); d.S.noise.make(q[0], 70.0, id); if by > 0: d._ping_at.rpc_id(by, q[0])
			if q[2] != 0: ch = true; break
	for id: int in w.snare.keys():
		if not id in d.S.life or not d.S.life[id].able(): let_go(id); ch = true; continue
		if d.S.jobs.busy("untrap:%d" % id): continue
		w.snare[id] -= dt; if w.snare[id] <= 0.0: let_go(id); ch = true
	w.tt -= dt
	if w.tt <= 0.0 and kind() == "hunter":
		w.tt = 0.8
		for id: int in d.S.life:
			if not d.S.life[id].able() or id in d.pub.hid: continue
			if not id in w.trail: w.trail[id] = []
			var l: Array = w.trail[id]; if l.is_empty() or Slasher.flat(l[-1][0], d.pos(id)) > 0.8: l.append([d.pos(id), d.S.tm])
			while l and d.S.tm - l[0][1] > 14.0: l.pop_front()
	return ch
# выстрел: хозяин отматывает всех на то время, которое видел стрелок
@rpc("any_peer", "call_local", "reliable") func _shot(from: Vector3, dir: Vector3, steady: bool) -> void: if multiplayer.is_server(): shot(d._by(), from, dir, steady)
func shot(by: int, from: Vector3, dir: Vector3, steady: bool) -> void:
	if d.phase != "play" or by != d.killer() or kind() != "ranger" or d.S.is_empty() or d.S.stun > 0.0 or d.S.pw.load > 0.25 or d.pub.bolts <= 0 or d.hold(): return
	var p := d.pos(by); if from.distance_to(p + Vector3(0, 1.6, 0)) > 2.0: from = p + Vector3(0, d.K().eye, 0)
	var sp := 0.004 if steady else 0.016; dir = (dir.normalized() + Vector3(randfn(0, sp), randfn(0, sp), randfn(0, sp))).normalized(); d.pub.bolts -= 1
	var q := d.play.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + dir * Killers.FAR, 1)); var end: Vector3 = q.position if q else from + dir * Killers.FAR; var best := from.distance_to(end); var h := 0; var now := Time.get_ticks_msec() / 1000.0; var lag: float = 0.0 if by <= 1 else minf(d.S.lag.get(by, 0.1), 0.25)
	for id: int in d.S.life:
		var l: Life = d.S.life[id]; if not l.able() or l.safe > 0.0 or id in d.pub.hid or id in d.pub.car or id in d.pub.boat: continue
		var g: Vector3 = d.S.hits.at(id, now - lag); var low: bool = id in d.folk and d.folk[id].low_walk; var a := g + Vector3(0, 0.25, 0); var b := g + Vector3(0, 0.6 if low else 0.95, 0); var r := Geometry3D.get_closest_points_between_segments(from, from + dir * best, a, b)
		if r[0].distance_to(r[1]) < 0.34: best = from.distance_to(r[0]); h = id
	d.S.pw.used["hit" if h else "miss"] = d.S.pw.used.get("hit" if h else "miss", 0) + 1
	d.S.pw.load = 2.8 if h else 4.2; _flew.rpc(from, from + dir * best, h, d.S.pw.load); d.loud(from, 50.0, by); if h: d.wound(by, h)
	else: d._push()
@rpc("any_peer", "call_local", "reliable") func _light() -> void:   # выживший высветил обман
	if multiplayer.is_server() and d.S and d.S.pw.ghost > 0.0 and d._by() in d.S.life: d.S.pw.ghost = 0.0; _melt.rpc()
# ---------- у каждого ----------
@rpc("authority", "call_local", "reliable") func _act(n: String, sec: float) -> void:
	if not _on(): return
	var p := fiend(); if p == null: return
	(p.body as Butcher).act(n, sec); if p.mine and n != "mark": hold = sec
	match n:
		"trap": Snd.at("s_trapset", p, -4.0)
		"sniff": Snd.at("s_sniff", p, 0.0)
		"vanish": Snd.at("s_vanish", p, 2.0).max_distance = 45.0; _puff(p, Color(0.4, 0.55, 1.2, 0.35))
		"phantom": Snd.at("s_whisper", p, -3.0)
		"slam": Snd.at("s_roar", p, 4.0).max_distance = 60.0
		"wall": Snd.at("s_rock", p, 3.0).max_distance = 50.0
		"mark": if p.mine: Snd.play("s_mark", -4.0)
func _puff(p: Node3D, c: Color) -> void: var g := Gfx.bits(26, 1.3, Vector3(0.35, 0.8, 0.35), Vector3.UP, 0.9, Vector2(0.7, 0.7), c, "dot", Vector3(0, 0.4, 0), 180.0); g.position.y = 1.0; p.add_child(g); Gfx.burst(g); get_tree().create_timer(2.0).timeout.connect(g.queue_free)
@rpc("authority", "call_local", "reliable") func _smell(l: Array) -> void: trail = l.map(func(q: Array) -> Array: return [q[0], q[1], 0.0]); d.ui.say("Следов нет" if l.is_empty() else "Здесь недавно прошли", Color("b8ff7a"), 2.0)
@rpc("authority", "call_local", "reliable") func _snap(i: int, id: int) -> void:
	if not _on(): return
	if i in _traps: Snd.at("s_trapsnap", _traps[i], 5.0).max_distance = 60.0
	if id == Net.me(): d.ui.flash(); d.ui.say("Капкан! Вырываетесь, или пусть поможет друг", Color("ff7a5a"), 4.0)
	if id in d.folk and is_instance_valid(d.folk[id]): Snd.at("scream", d.folk[id], -4.0, 1.5)
@rpc("authority", "call_local", "reliable") func _knock(id: int, v: Vector3) -> void:
	if not _on() or not id in d.folk or not is_instance_valid(d.folk[id]): return
	var p: Player = d.folk[id]; Snd.at("jump", p, -2.0, 0.6); if not p.sim: return
	p.push = v; p.stun = 0.75; get_tree().create_timer(0.38).timeout.connect(func() -> void: if is_instance_valid(p): p.push = Vector3.ZERO)
	if p.mine: d.ui.say("Сбило с ног", Color("ffb060"), 1.2)
@rpc("authority", "call_local", "reliable") func _quake(o: Vector3) -> void:
	if not _on(): return
	var n := Node3D.new(); n.position = o; d.camp().add_child(n); get_tree().create_timer(3.0).timeout.connect(n.queue_free); Snd.at("s_slam", n, 7.0).max_distance = 70.0; Gfx.ring(n, 4.8, Color("ffb060"), 0.5, 0.15); Gfx.flash(n, Color("ff9a50"), 4.0, 8.0, 0.3, 0.5)
	for q: Array in [[40, Vector2(0.10, 0.10), 6.0, Color(0.42, 0.34, 0.26)], [22, Vector2(0.8, 0.8), 2.2, Color(0.5, 0.44, 0.36, 0.35)]]: var g := Gfx.bits(q[0], 1.1, Vector3(0.9, 0.1, 0.9), Vector3.UP, q[2], q[1], q[3], "dot", Vector3(0, -9 if q[2] > 3.0 else 0, 0), 70.0); g.position.y = 0.1; n.add_child(g); Gfx.burst(g)
	var m := d.play.me(); if m: var r := m.position.distance_to(o); if r < 16.0: m.shake(clampf(1.0 - r / 16.0, 0.0, 1.0) * 0.5)
@rpc("authority", "call_local", "reliable") func _mirage(a: Vector3, b: Vector3) -> void:
	if not _on(): return
	if is_instance_valid(_ghost): _ghost.queue_free()
	var g := Butcher.born("wraith"); _ghost = g; d.camp().add_child(g); g.mesh.layers = 2; _ga = a; _gb = b; _gt = 0.0; g.position = a; g.rotation.y = atan2(-(b - a).x, -(b - a).z); g.speed = 4.2; g.rage = 0.8; g.veil = 0.45 if d.bad() else 0.12; Snd.at("s_ghost", g, 3.0).max_distance = 40.0
@rpc("authority", "call_local", "reliable") func _melt() -> void:
	if is_instance_valid(_ghost): _puff_at(_ghost.global_position); Snd.at("s_vanish", d.camp().car, -80.0); _ghost.queue_free()
	_ghost = null; _gt = -1.0
func _puff_at(p: Vector3) -> void: var n := Node3D.new(); d.camp().add_child(n); n.position = p; _puff(n, Color(0.4, 0.55, 1.2, 0.35)); Snd.at("s_vanish", n, -2.0, 1.3); get_tree().create_timer(2.4).timeout.connect(n.queue_free)
@rpc("authority", "call_local", "reliable") func _flew(a: Vector3, b: Vector3, h: int, sec: float) -> void:
	if not _on(): return
	var p := fiend(); if p: var bt := p.body as Butcher; bt.loaded = false; bt.kick(); Snd.at("s_shot", p, 5.0).max_distance = 70.0; get_tree().create_timer(0.55).timeout.connect(func() -> void: if is_instance_valid(bt): bt.act("load", sec - 0.6); if p.mine: Snd.play("s_reload", -8.0)); get_tree().create_timer(sec).timeout.connect(func() -> void: if is_instance_valid(bt): bt.loaded = d.pub.get("bolts", 0) > 0)
	if p and p.mine: load_ = sec; aiming = false; ready_ = 0.0; if h: d.ui.mark()
	var o := Kit.kart("c_bolt"); d.camp().add_child(o); o.global_position = a; if a.distance_to(b) > 0.2: o.look_at(b, Vector3.UP if absf((b - a).normalized().y) < 0.98 else Vector3.RIGHT)
	var t := o.create_tween(); t.tween_property(o, "global_position", b, a.distance_to(b) / 90.0); t.tween_callback(func() -> void: Snd.at("s_thunk", o, 0.0, randf_range(0.9, 1.1)); if h: o.queue_free()); if h == 0: t.tween_interval(12.0); t.tween_callback(o.queue_free)
	if h == Net.me(): d.ui.flash()
# чистота мира: капканы, глыбы, дымка
func dress() -> void:
	if not "traps" in d.pub or d.camp() == null: return
	var c := d.camp()
	for i: int in _traps.keys():
		if i in d.pub.traps: continue
		if is_instance_valid(_traps[i]): _traps[i].queue_free()
		_traps.erase(i)
	for i: int in d.pub.traps:
		var q: Array = d.pub.traps[i]; var shut: bool = q[2] != 0; if i in _traps and _traps[i].get_meta("shut") != shut: _traps[i].queue_free(); _traps.erase(i)
		if i in _traps: continue
		var n := Kit.kart("c_beartrapc" if shut else "c_beartrap"); n.set_meta("shut", shut); n.position = q[0] + Vector3(0, 0.01, 0); n.rotation.y = q[1]; c.add_child(n); _traps[i] = n; if d.bad(): var s := Gfx.sparks(4, 1.6, Vector3(0.25, 0.05, 0.25), Vector3.UP, 0.25, 0.05, Color(0.8, 1.8, 0.5)); n.add_child(s)
	var sg := str(d.pub.wall)
	if sg != _wsig:
		_wsig = sg; if is_instance_valid(_wall): var bp: Vector3 = _wall.position; _wall.queue_free(); _dust(bp); _wall = null; d.brain.block([], false)
		if d.pub.wall:
			_wall = Node3D.new(); c.add_child(_wall); _wall.position = d.pub.wall[0]; _wall.rotation.y = d.pub.wall[1]; var m := Kit.kart("c_rockwall"); _wall.add_child(m); var b := StaticBody3D.new(); var s := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(2.7, 2.2, 0.9); s.shape = bx; s.position.y = 1.0; b.add_child(s); _wall.add_child(b); m.position.y = -2.0; m.create_tween().tween_property(m, "position:y", -0.05, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); _dust(_wall.position); d.brain.block(d.pub.wall, true)
func _dust(p: Vector3) -> void:
	var n := Node3D.new(); d.camp().add_child(n); n.position = p; Snd.at("s_rock", n, 2.0, 0.8).max_distance = 50.0; var g := Gfx.bits(26, 1.2, Vector3(1.2, 0.3, 0.4), Vector3.UP, 1.4, Vector2(0.8, 0.8), Color(0.5, 0.46, 0.4, 0.35), "dot", Vector3.ZERO, 90.0); g.position.y = 0.4; n.add_child(g); Gfx.burst(g); get_tree().create_timer(2.5).timeout.connect(n.queue_free)
func ghost_at() -> Vector3: return _ghost.global_position if is_instance_valid(_ghost) else Vector3(0, -999, 0)
func _process(dt: float) -> void:
	if not _on(): return
	cq = maxf(0.0, cq - dt); cw = maxf(0.0, cw - dt); hold = maxf(0.0, hold - dt); load_ = maxf(0.0, load_ - dt); for q: Array in trail: q[2] += dt
	trail = trail.filter(func(q: Array) -> bool: return q[2] < 7.0); var p := fiend(); var m := d.play.me(); if m == null: return
	if p and p.body is Butcher:
		var b := p.body as Butcher; var v := 1.0 if d.pub.veil else 0.0; b.veil = move_toward(b.veil, v, dt * 1.6)
		if d.pub.veil and not is_instance_valid(_hum): _hum = Snd.at("s_hum", p, -2.0, 1.0, true); _hum.max_distance = 22.0
		elif not d.pub.veil and is_instance_valid(_hum): _hum.queue_free(); _hum = null; Snd.at("s_appear", p, 3.0).max_distance = 40.0; _puff(p, Color(0.4, 0.55, 1.2, 0.35))
		if p.mine: b.aim = 1.0 if aiming else 0.0
		elif kind() == "ranger": b.aim = 1.0 if aiming else 0.0
		if d.pub.rage: b.rage = 1.0
	if _gt >= 0.0 and is_instance_valid(_ghost):
		_gt += dt; var l := _ga.distance_to(_gb); var u := minf(1.0, _gt * 4.2 / maxf(l, 0.1)); var q := _ga.lerp(_gb, u); q.y = d.camp().high(q.x, q.z) if not d.camp().inside(q) else q.y; _ghost.position = q; (_ghost as Butcher).speed = 4.2 if u < 1.0 else 0.0
		if _gt > Killers.GHOST - 0.8: (_ghost as Butcher).veil = minf(1.0, (_ghost as Butcher).veil + dt * 1.4)
		if _gt > Killers.GHOST: _melt()
		elif not d.bad() and d.able(Net.me()) and m.lit: var g := q + Vector3(0, 1, 0) - m.cam.global_position; var on_: bool = g.length() < 11.0 and g.normalized().dot(-m.cam.global_basis.z) > 0.93 and not d.wall(m.position, q); _shine = _shine + dt if on_ else 0.0; if _shine > 0.9: _shine = 0.0; _light.rpc_id(1)
	if d.bad(): _mine(m, dt)
	elif kind() == "wraith" and p and d.able(Net.me()): _haunt(m, p, dt)
func _haunt(m: Player, p: Player, dt: float) -> void:   # присутствие: чем ближе, тем больше врут глаза и уши
	var r := minf(m.position.distance_to(p.position), m.position.distance_to(ghost_at()) + 3.0); var h := clampf(1.0 - (r - 4.0) / 13.0, 0.0, 1.0); d.eerie = h; if h <= 0.0: return
	if m.torch and m.lit: m.torch.dip = h * (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.031) * sin(Time.get_ticks_msec() * 0.0073))
	_eerie -= dt * h; if _eerie <= 0.0: _eerie = randf_range(1.6, 3.4); var a := randf() * TAU; var n := Node3D.new(); d.camp().add_child(n); n.position = m.position + Vector3(sin(a), 0.4, cos(a)) * 3.0; Snd.at(["s_whisper", "soft1", "creak"][randi() % 3], n, -6.0, randf_range(0.7, 1.0)); get_tree().create_timer(3.0).timeout.connect(n.queue_free)
func _mine(m: Player, dt: float) -> void:   # руки маньяка
	still = still + dt if Vector2(m.velocity.x, m.velocity.z).length() < 0.25 else 0.0
	if aiming: ready_ += dt; if m.stun > 0.0 or d.job or load_ > 0.0: aiming = false; ready_ = 0.0
	m.lens = 46.0 if aiming else 0.0; if aiming != _told: _told = aiming; _aims.rpc(aiming)
var _told := false
@rpc("any_peer", "call_remote", "reliable") func _aims(v: bool) -> void: if d._by() == d.killer(): aiming = v
func steady() -> bool: return still > 1.5
func press(a: String) -> bool:   # Q и ПКМ у маньяка
	var m := d.play.me(); if m.stun > 0.0 or d.job or hold > 0.0: return true
	var slot := 0 if a == "sab" else 1; var had := d.runners().any(func(i: int) -> bool: return d.st(i) == Life.CARRY)
	if slot == 0 and kind() == "butcher": d.dash(); return true
	if had and not (kind() == "butcher" and slot == 1): return true
	if slot == 1 and kind() == "ranger":
		if d.pub.bolts <= 0: d.ui.say("Болтов нет, новый скоро", Color("ff9a80"), 1.4)
		elif load_ <= 0.0: aiming = true; ready_ = 0.0; Snd.play("s_aim", -8.0)
		return true
	if (cq if slot == 0 else cw) > 0.0: Snd.play("click", -10.0, 0.6); return true
	if d.pub.veil and slot == 1: return true
	_ask.rpc_id(1, slot, m.position, m.yaw, m.pitch); return true
func fire() -> bool:   # ЛКМ пока целится
	if not aiming: return false
	if ready_ >= Killers.AIM: var m := d.play.me(); _shot.rpc_id(1, m.cam.global_position, -m.cam.global_basis.z, steady())
	return true
func pace() -> float:   # как способность меняет шаг
	if hold > 0.0: return 0.22
	if aiming: return 0.5
	if load_ > 0.0: return 0.86
	return 1.2 if d.pub.get("veil", false) else 1.05 if d.pub.get("rage", false) else 1.0
# ---------- боты: когда что применить
func bot(id: int, b: Dictionary, p: Player, t: int, tl: float, dt: float) -> bool:   # true: занят, сам не ходит
	b.pq = maxf(0.0, b.get("pq", 6.0) - dt); b.pw = maxf(0.0, b.get("pw", 8.0) - dt); b.ph = maxf(0.0, b.get("ph", 0.0) - dt); if b.ph > 0.0: p.wish = Vector2.ZERO; return true
	var go := func(s: int, wait: float, y2: float) -> bool:
		p.yaw = y2; b[["pq", "pw"][s]] = float(info()[["q", "w"][s]][2]) + randf() * 6.0; b.ph = wait; use(id, s, p.position, p.yaw, 0.0); return true
	var y := p.yaw; if t: var g0 := d.pos(t) - p.position; y = atan2(-g0.x, -g0.z)
	match kind():
		"butcher": if t and b.pw <= 0.0 and tl < 9.0: go.call(1, 0.0, p.yaw)
		"hunter":
			if t == 0 and b.pq <= 0.0 and b.wait <= 0.0 and p.velocity.length() > 1.0 and randf() < dt * 0.4: return go.call(0, 1.0, p.yaw)
			if t == 0 and b.pw <= 0.0 and b.get("et", 0.0) <= 0.0: return go.call(1, 1.2, p.yaw)
		"wraith":
			if t and b.pq <= 0.0 and tl > 8.0: go.call(0, 0.0, p.yaw)
			elif t == 0 and b.pw <= 0.0 and randf() < dt * 0.3: go.call(1, 0.0, p.yaw)
		"brute":
			if t and b.pq <= 0.0 and tl < 3.4 and tl > 1.6: return go.call(0, 1.3, y)
			if t and b.pw <= 0.0 and tl > 5.0 and tl < 8.0: return go.call(1, 0.8, y)
		"ranger":
			if t and b.pq <= 0.0 and tl > 6.0: go.call(0, 0.0, y)
			b.pa = b.get("pa", 0.0)
			if t and tl > 5.0 and tl < 30.0 and d.pub.bolts > 0 and (d.S.is_empty() or d.S.pw.load <= 0.0):
				p.yaw = lerp_angle(p.yaw, y, 1.0 - exp(-9.0 * dt)); p.wish = Vector2.ZERO; b.pa += dt; aiming = true
				if b.pa > 1.3: b.pa = 0.0; aiming = false; var e := p.position + Vector3(0, 1.65, 0); var g: Vector3 = d.pos(t) + Vector3(0, 0.6, 0) + d.folk[t].velocity * 0.05 - e; var s := 0.05; shot(id, e, g.normalized() + Vector3(randfn(0, s), randfn(0, s * 0.4), randfn(0, s)), true)
				return true
			b.pa = 0.0; aiming = false
	return false
