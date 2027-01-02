class_name Race extends Node3D
# режим «Загробный заезд». Свою машину считает её игрок, кукол и предметы раздаёт хозяин комнаты
const PTS := [15, 12, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1]
const CLASS := [["Прогулка", 0.86], ["Поминки", 1.0], ["Преисподняя", 1.16]]
var play: PlayHall
var place: RacePlace
var ui: RaceUI
var items := RaceItems.new()
var phase := "off"           # off garage load intro count run end
var pub := {}
var left := 0.0
var opt := {"cup": 0, "map": 0, "class": 1, "all": 12}
var karts := {}              # номер -> Kart
var my: Kart
var cam := Camera3D.new()
var ref := Clown.new()       # Хохотун: судья, спасатель и болельщик
var mad: Madness             # только на карте «Безумие»
var girls: StartGirls        # Луна и Вега с флагами
var _stalled := false
var _jumped := false
var _line := {}
var _lt := 0.0
var _rp := Vector3.ZERO
var _ry := 0.0
var clock := 0.0
var back := false            # взгляд назад
var picked := [0, 0, 0]
var _hold := 0.0             # сколько держат газ до старта
var _stall := 0.0
var _send := 0.0
var _shake := 0.0
var _cp := Vector3.ZERO
var _cl := Vector3.ZERO
var _fov := 70.0
var _t := 0.0
var _shades := {}
var _drag := {}              # кто сколько в чужом следе
var _bumped := {}
var _said := {}
# только у хозяина
var S := {}
var came := {}
func _ready() -> void:
	name = "Race"; add_child(items); items.race = self; add_child(cam); add_child(ref); ref.visible = false; cam.far = 700.0; cam.near = 0.1; ui = RaceUI.new(); ui.r = self; play.hud.add_child(ui); play.hud.move_child(ui, 0); ui.visible = false
func _exit_tree() -> void:
	if ui and is_instance_valid(ui): ui.queue_free()
func on() -> bool: return phase != "off"
func here() -> bool: return play.place is RacePlace
func _by() -> int: var s := multiplayer.get_remote_sender_id(); return s if s else 1
func _all(m: StringName, a := []) -> void: for id: int in Net.here.keys(): if id in Net.players: callv("rpc_id", [id, m] + a)
func _push(t := -1.0) -> void:
	if t >= 0.0: left = t
	pub.t = left; pub.opt = opt; _all(&"_got", [phase, pub])
# хозяин: ход вечера
func opening() -> void:
	S = {"picks": {}, "ready": {}}; Parts.sled = sledmap != ""; opt.map = RacePlace.SLED.find(sledmap) if sledmap else mini(opt.map, RacePlace.MAPS.size() - 1); if sledmap: opt.cup = 0
	phase = "garage"; pub = _base().merged({"picks": {}}); _push(0.0)
func close() -> void: phase = "off"; came = {}; pub = {}; _push(0.0)
var sledmap := ""             # санные гонки: какая зимняя трасса, пусто: обычный заезд
func sled(m: String) -> void: sledmap = m; play.move_all("race")
func _base() -> Dictionary: return {"ready": [], "sled": sledmap != "", "map": RacePlace.maps()[opt.map]}
func set_opt(k: String, v: int) -> void:
	if not multiplayer.is_server() or phase != "garage": return
	if k == "map": v = clampi(v, 0, RacePlace.maps().size() - 1)
	opt[k] = v; pub.map = RacePlace.maps()[opt.map]; _push()
func begin() -> void:   # хозяин нажал «Поехали»
	if not multiplayer.is_server() or phase != "garage": return
	var ids: Array = Net.players.keys(); ids.sort(); var g: Array = []
	for id: int in ids: g.append([id, Net.players[id].kind, Net.players[id].name, pub.picks.get(id, Parts.any()), 0.0])
	var free := range(11); free.shuffle(); var n := maxi(maxi(ids.size(), 6 if ids.size() < 2 else 2), mini(12, int(opt.all)))   # одному всегда есть с кем ехать
	for i in n - ids.size(): g.append([-1001 - i, "clown%d" % free[i], "Клоун " + ClownRider.NAMES[free[i]], Parts.any(), randf_range(0.35, 1.0)])
	S.racers = g; S.pts = {}; S.n = 0; S.maps = [RacePlace.maps()[opt.map]] if not opt.cup else RacePlace.maps().duplicate(); _next()
func _seats() -> void:   # перед заездом: ушедших убрать, пришедших посадить
	var g: Array = S.racers; var fresh: Array = Net.players.keys().filter(func(i: int) -> bool: return not g.any(func(q: Array) -> bool: return q[0] == i)); fresh.sort()
	for id: int in fresh:
		var q: Array = [id, Net.players[id].kind, Net.players[id].name, pub.get("picks", {}).get(id, Parts.any()), 0.0]; var j := -1
		for i in g.size(): if g[i][0] > 0 and not g[i][0] in Net.players and g[i][1] == q[1] and g[i][2] == q[2]: j = i
		if j >= 0: S.pts[id] = S.pts.get(g[j][0], 0); S.pts.erase(g[j][0]); q[3] = g[j][3]; g[j] = q; continue   # вернулся тот же игрок: очки его
		if g.size() >= 12: for i in g.size(): if g[i][0] < 0: S.pts.erase(g[i][0]); g.remove_at(i); break
		if g.size() < 12: g.append(q)
	for i in range(g.size() - 1, -1, -1): if g[i][0] > 0 and not g[i][0] in Net.players: S.pts.erase(g[i][0]); g.remove_at(i)
	if g.size() < 2: g.append([-1012, "clown0", "Клоун " + ClownRider.NAMES[0], Parts.any(), 0.6])
func _next() -> void:
	_seats()
	var g: Array = S.racers.duplicate(); g.shuffle()
	if S.pts: g.sort_custom(func(a: Array, b: Array) -> bool: return S.pts.get(a[0], 0) < S.pts.get(b[0], 0))
	else: g.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < 0 and b[0] > 0)
	S.loaded = {}; S.fin = {}; S.first = -1.0; S.uid = 1; S.busy = {}; phase = "load"; pub = {"map": S.maps[S.n], "grid": g, "n": S.n, "of": S.maps.size(), "pts": S.pts.duplicate(), "fin": {}, "picks": pub.get("picks", {}), "ready": [], "sled": sledmap != ""}; _push(14.0)
func _serve(d: float) -> void:
	if phase != "garage" and Net.players.is_empty(): return
	match phase:
		"load": if left <= 0.0 or Net.players.keys().all(func(i: int) -> bool: return i in S.loaded): phase = "intro"; _push(7.5)
		"intro": if left <= 0.0: phase = "count"; _push(4.0)
		"count": if left <= 0.0: phase = "run"; _push(0.0)
		"run":
			for k: String in S.busy.keys(): S.busy[k] = S.busy[k] - d
			var hum: Array = S.racers.filter(func(q: Array) -> bool: return q[0] > 0 and q[0] in Net.players); var wait := hum.filter(func(q: Array) -> bool: return not q[0] in S.fin)
			if S.fin.size() and S.first < 0.0 and hum.any(func(q: Array) -> bool: return q[0] in S.fin): S.first = 30.0; pub.last = 30.0; _push(0.0)
			if S.first > 0.0: S.first -= d
			if wait.is_empty() and S.first < 27.0 and S.first >= 0.0 or (S.first < 0.0 and S.fin.size() and hum.any(func(q: Array) -> bool: return q[0] in S.fin)) or clock > 420.0: _finish()
		"end": if left <= 0.0: _after()
func _finish() -> void:
	var o := order(); var res: Array = []
	for i in o.size(): var k: Kart = o[i]; S.pts[k.key] = S.pts.get(k.key, 0) + PTS[i]; res.append([k.key, k.nick, k.kind, S.fin.get(k.key, 0.0), PTS[i], S.pts[k.key]])
	phase = "end"; pub.res = res; pub.pts = S.pts.duplicate(); pub.final = S.n + 1 >= S.maps.size(); _push(13.0 if pub.final else 9.0)
func skip_end() -> void: if multiplayer.is_server() and phase == "end": left = 0.0
func _after() -> void:
	S.n += 1
	if S.n < S.maps.size(): _next()
	elif sledmap: home()   # победителю звезда вечера, и все обратно в деревню
	else: var pk: Dictionary = pub.picks; phase = "garage"; pub = _base().merged({"picks": pk}); _push(0.0)
func home() -> void:
	var l: Array = pub.get("res", []).duplicate(); l.sort_custom(func(a: Array, b: Array) -> bool: return a[5] > b[5]); if l and l[0][0] > 0: var w: Dictionary = play.winter.keep; w[l[0][0]] = int(w.get(l[0][0], 0)) + 1
	play.move_all("winter" if sledmap else "hall")
func gone(id: int) -> void:   # игрок ушёл: за руль садится кукла
	came.erase(id)
	if not on(): return
	if "picks" in pub: pub.picks.erase(id); pub.ready.erase(id)
	if id in karts and multiplayer.is_server() and phase in ["count", "run", "intro"]: var k: Kart = karts[id]; k.mine = true; k.auto = true; k.brain = Brain.make(k, 0.6); k.nick += " (кукла)"
	_push(left)
@rpc("any_peer", "call_local", "reliable") func _came() -> void:
	if multiplayer.is_server(): came[_by()] = true; if on(): rpc_id(_by(), &"_got", phase, pub.merged({"t": left, "opt": opt, "clock": clock}, true))
@rpc("any_peer", "call_local", "reliable") func _pick(p: Array, rd: bool) -> void:
	var by := _by(); if not multiplayer.is_server() or phase != "garage" or not by in Net.players: return
	pub.picks[by] = Parts.fix(p); pub.ready.erase(by); if rd: pub.ready.append(by)
	_push()
@rpc("any_peer", "call_local", "reliable") func _loaded() -> void: if multiplayer.is_server() and phase == "load": S.loaded[_by()] = true
@rpc("any_peer", "call_local", "reliable") func _fin(key: int, t: float) -> void:
	if not multiplayer.is_server() or phase != "run" or key in S.fin or not _own(key): return
	S.fin[key] = maxf(t, 1.0); pub.fin = S.fin.duplicate(); _push(0.0)
func _own(key: int) -> bool: var by := _by(); return by == key or by == 1   # свою машину ведёт игрок, кукол хозяин
@rpc("authority", "call_local", "reliable") func _got(ph: String, p: Dictionary) -> void:
	var was := phase if not multiplayer.is_server() else _was; phase = ph; _was = ph; pub = p; left = p.get("t", 0.0); opt = p.get("opt", opt); var sl: bool = pub.get("sled", false) and ph != "off"; var swap := sl != Parts.sled and ph != "off"; if ph != "off": Parts.sled = sl
	if not here() or place == null: return
	if swap: _own_parts(); pick(picked, false)
	if was != ph or ph == "garage": _enter(ph, was)
	ui.refresh()
var _was := "off"
# у каждого
func arrived() -> void:
	place = play.place; place.chop.connect(_chopped); ui.visible = true; Voice.rule = _hear; cam.current = true; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; _own_parts(); if phase == "off": pub = {"map": "grave", "picks": {}, "ready": []}
	place.load_map(pub.get("map", "grave")); _enter(phase, "off"); _came.rpc_id(1); pick(picked, false); if not _heard: _heard = true; Voice.heard.connect(func(i: int, lv: float, mn: int) -> void: if i in karts and karts[i].look: karts[i].look.rider.talk = lv; karts[i].look.rider.manner = mn)
func _own_parts() -> void: var c := ConfigFile.new(); c.load(Settings._path); picked = Parts.fix(c.get_value("race", "sled" if Parts.sled else "parts", [0, 0, 0]))
var _heard := false
func _chopped(p: Vector3) -> void:   # великан рубанул: доска подпрыгивает, летит стружка
	var near := clampf(1.0 - cam.global_position.distance_to(p) / 60.0, 0.0, 1.0); if near <= 0.0: return
	_shake = maxf(_shake, near * 0.9); var h := Node3D.new(); play.place.add_child(h); h.position = p; get_tree().create_timer(2.0).timeout.connect(func() -> void: if is_instance_valid(h): h.queue_free()); _puffs(h, 14, 0.7, 5.0, 1.6, Color(0.95, 0.72, 0.42, 0.7), "smoke", 0.5)
func leave() -> void:
	Voice.rule = Callable(); Voice.plain(); _wipe(); ui.visible = false; place = null; Parts.sled = false; sledmap = ""; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func _hear(_id: int, p: Node, _mn: int) -> bool:   # в гонке все говорят как по рации
	if p is AudioStreamPlayer3D: p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED; p.max_distance = 0.0; p.panning_strength = 0.0; p.bus = "Voice"; p.volume_db = 5.0
	return true
func pick(p: Array, rd: bool) -> void:
	picked = Parts.fix(p); var c := ConfigFile.new(); c.load(Settings._path); c.set_value("race", "sled" if Parts.sled else "parts", picked); c.save(Settings._path); _pick.rpc_id(1, picked, rd)
func _wipe() -> void:
	items.clear(); for k: Kart in karts.values(): if k.look: k.look.queue_free(); k.queue_free()
	if mad: mad.queue_free(); mad = null
	if girls: girls.queue_free(); girls = null
	karts.clear(); my = null; _drag.clear(); for q: Node3D in _shades.values(): q.queue_free()
	_shades.clear()
func _make(q: Array, i: int) -> void:
	var k := Kart.new(); k.key = q[0]; k.kind = q[1]; k.nick = q[2]; k.parts = Parts.fix(q[3]); k.track = place.track; k.race = self; k.mine = k.key == Net.me() or (k.key < 0 and multiplayer.is_server()); k.seat = i; add_child(k); k.setup(); k.look = KartLook.make(k.kind, k.parts); add_child(k.look)
	var g := place.track.grid(i); k.put(g[0], g[1]); k.at.x = -2.4 if i % 2 else 2.4; k.turbo = CLASS[opt["class"]][1]; if k.prog > 0.0: k.prog -= place.track.length
	if k.key < 0 and multiplayer.is_server(): k.auto = true; k.brain = Brain.make(k, q[4])
	if k.key == Net.me(): my = k
	else:
		var l := Label3D.new(); l.text = k.nick; l.font = UI.bold(700); l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.position.y = 2.2; l.pixel_size = 0.0045; l.font_size = 44; l.outline_size = 12; l.visibility_range_begin = 7.0; l.modulate = ClownRider.tint(k.kind).lightened(0.35); l.visibility_range_end = 45.0; k.look.add_child(l); l.name = "Nick"
	karts[k.key] = k; k.landed.connect(func(v: float) -> void: k.look.bounce(clampf(v * 0.35, 0.0, 5.0)); if v > 3.0: _snd("land", k, -8.0))
	k.boosted.connect(func(lv: int) -> void: if k == my and lv == 3 and girls and clock > 6.0: girls.chat(girls.pick("g_d", 3)))
	k.boosted.connect(func(lv: int) -> void: _snd("r_boost", k, -4.0 if lv > 1 else -7.0, [1.0, 0.95, 1.05, 1.2, 1.25][clampi(lv, 0, 4)])); k.fell.connect(func() -> void: _snd("r_fall", k, 0.0)); k.show_look(0.016)
func _enter(ph: String, was: String) -> void:
	match ph:
		"garage":
			if was in ["end", "run", "load", "intro", "count"] or place.map != pub.map: _wipe(); place.load_map(pub.map)
			Snd.music("m_x_village" if Parts.sled else "m_garage", -13.0); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; _stand()
		"load":
			play._flash.color.a = 1.0; _wipe(); ui.load_card(); await get_tree().process_frame; await get_tree().process_frame; if place == null: return
			place.load_map(pub.map); for i in pub.grid.size(): _make(pub.grid[i], i)
			_madden(); _girls(); _said = {}; _line = {}; _rp = Vector3.ZERO; clock = 0.0; place.clock = 0.0; _hold = 0.0; _stall = 0.0
			for i in 3: await get_tree().process_frame
			if place: _loaded.rpc_id(1); Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		"intro": create_tween().tween_property(play._flash, "color:a", 0.0, 0.5); Snd.music("m_" + pub.map, -11.0, 0.3)
		"count":
			if karts.is_empty(): _late()
			_cp = Vector3.ZERO
		"run":
			if karts.is_empty(): _late()
			if was == "count": Snd.play("r_go", -3.0); _start(); girls.go()
		"end": Snd.music("m_x_win" if Parts.sled else "m_result", -11.0, 0.6); _podium()
		"off": pass
func _madden() -> void: if pub.map == "mad" and mad == null: mad = Madness.new(); mad.race = self; add_child(mad)
func _girls() -> void: if girls == null: girls = StartGirls.new(); add_child(girls); girls.setup(self); _stalled = false; _jumped = false
func _late() -> void:   # пришли посреди заезда: смотрим
	play._flash.color.a = 0.0; place.load_map(pub.map); clock = pub.get("clock", 0.0); place.clock = clock; for i in pub.get("grid", []).size(): _make(pub.grid[i], i)
	_madden(); _girls()
func _stand() -> void:   # гараж: машины всех, кто выбирает, стоят на старте
	var ids: Array = Net.players.keys(); ids.sort(); ids.erase(Net.me()); ids.push_front(Net.me())
	for k: int in karts.keys(): if not k in ids: karts[k].look.queue_free(); karts[k].queue_free(); karts.erase(k)
	for i in ids.size():
		var id: int = ids[i]; if not id in Net.players: continue
		var p: Array = pub.get("picks", {}).get(id, [0, 0, 0]) if id != Net.me() else picked
		if id in karts:
			if karts[id].parts != p: karts[id].parts = p; karts[id].look.dress(p); karts[id].look.bounce(3.0); karts[id].setup()
			continue
		_make([id, Net.players[id].kind, Net.players[id].name, p, 0.0], i); var k: Kart = karts[id]; var o := place.track.spot(0, 6.0 - i * 3.0); k.position = o.p + o.r * (0.0 if i == 0 else 3.6 * (1 if i % 2 else -1)); k.at = place.track.whole(k.position); k.show_look(0.016)
func repick() -> void: _stand()
func _start() -> void:   # отсчёт кончился
	clock = 0.0; place.clock = 0.0
	for k: Kart in karts.values():
		if not k.mine: continue
		var h := _hold if k == my else randf_range(0.0, 2.2) if randf() < 0.8 else 0.0
		if h > 0.7 and h < 1.75:
			k.give(1.25, 1.1); k.boosted.emit(2); if k == my: _jumped = true
		elif h >= 2.6 and k == my: _stall = 1.1; _stalled = true; boom("puff", k.position); Snd.play("r_stall", -3.0)
func order() -> Array:   # по местам
	var a: Array = karts.values(); var f: Dictionary = pub.get("fin", {}); a.sort_custom(func(x: Kart, y: Kart) -> bool:
		var fx: float = f.get(x.key, x.time if x.done and x.mine else 1e6); var fy: float = f.get(y.key, y.time if y.done and y.mine else 1e6)
		return fx < fy if fx != fy else x.prog > y.prog)
	return a
func _process(d: float) -> void:
	if not on() or not here() or place == null: return
	d = minf(d, 0.1); _t += d; left = maxf(0.0, left - d); if multiplayer.is_server(): _serve(d)
	if place == null: return
	_shake = maxf(0.0, _shake - d * 2.5)
	if phase == "run": clock += d
	if phase in ["run", "end", "count", "intro"]:
		var n := maxi(1, ceili(d / 0.0168)); for i in n: _step(d / n)
		var o := order(); for i in o.size(): o[i].rank = i + 1
		_net(d)
	if phase == "count": _count(d)
	items.tick(d); for k: Kart in karts.values(): k.show_look(d)
	_camera(d); if mad: mad.tick(d)
	if girls: girls.tick(d)
	if place.giant: place.giant.eyes_to = my.position if my else cam.position
	if my: place.dust_at(cam.position)
	_judge(d); ui.tick(d)
var _beep := 9
func _count(d: float) -> void:
	var c := ceili(left)
	if c != _beep and c in [1, 2, 3]: Snd.play("r_beep", -9.0); girls.count(c)
	_beep = c; if my: _hold = _hold + d if _gas() > 0.5 else 0.0; my.look.rider.g.y = sin(_t * 30.0) * 0.1 if _hold > 0.0 else 0.0
func _gas() -> float:
	if _bot: return 1.0 if left < 1.3 or phase == "run" else 0.0
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: return 0.0
	return clampf(Input.get_action_strength("fwd") - Input.get_action_strength("back") + _pad(JOY_BUTTON_A) - _pad(JOY_BUTTON_B), -1.0, 1.0)
static func _pad(b: int) -> float: return 1.0 if Input.is_joy_button_pressed(0, b) else 0.0
var _bot := false            # проверки: едет сам
var _hop_was := false
var _use_was := false
func _drive(d: float) -> void:   # мои клавиши или геймпад
	var k := my; if k == null: return
	if _bot or k.done:
		if k.brain == null: k.brain = Brain.make(k, 0.8)
		k.auto = true; return
	var cap := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED; k.gas = _gas() if _stall <= 0.0 else 0.0; _stall -= d; var jx := Input.get_joy_axis(0, JOY_AXIS_LEFT_X); var want: float = (Input.get_axis("left", "right") if cap else 0.0) + (jx if absf(jx) > 0.15 else 0.0)
	k.steer = move_toward(k.steer, clampf(want, -1.0, 1.0), d * (7.0 if absf(want) > 0.1 else 9.0)); var h: bool = cap and Input.is_action_pressed("jump") or _pad(JOY_BUTTON_RIGHT_SHOULDER) > 0.0; k.hop_now = h and not _hop_was; k.hop = h; _hop_was = h
	var u: bool = cap and (Input.is_action_pressed("use") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)) or _pad(JOY_BUTTON_X) > 0.0 or _pad(JOY_BUTTON_LEFT_SHOULDER) > 0.0
	if u and not _use_was: press(k)
	elif not u and _use_was: release(k, k.gas < -0.1 or back)
	_use_was = u; back = cap and Input.is_action_pressed("view") or _pad(JOY_BUTTON_Y) > 0.0
func _step(d: float) -> void:
	if phase == "run" and my: _drive(d)
	var run := phase in ["run", "end"]
	for k: Kart in karts.values():
		if not k.mine: k.follow(d); continue
		if not run: k.hop_now = false; k.steer = 0.0; continue
		if k.brain and (k.auto or k.done): k.brain.bad = _bad(k); k.brain.think(d); if not k.done: _doll_items(k, d)
		if k.rollt > 0.0: k.rollt -= d
		var was := k.prog; k.step(d); k.hop_now = false
		if k.auto and not k.done and k != my: k.turbo = CLASS[opt["class"]][1] * _band(k)
		if k.lost > 0.0: k.time = clock; continue
		_pick_up(k); _meet(k, d)
		if place.hz_hit(k.at, k.at.h) and strike(k, "spin"): _snd("r_hit", k, 0.0); boom("stars", k.position)
		var L := place.track.length
		if not k.done:
			k.time = clock; var lp := clampi(floori(k.prog / L) + 1, 1, place.track.laps); if lp > k.lap: k.lap = lp; if k == my: _lap(lp)
			if k.prog >= L * place.track.laps and was < k.prog: k.done = true; _fin.rpc_id(1, k.key, clock); if k == my: _done()
func unstick() -> String:
	if phase != "run" or my == null or my.done: return "Сейчас нельзя"
	if my.lost <= 0.0: my._fall()
	return ""
func _band(k: Kart) -> float:   # соперники держатся рядом с лучшим из людей
	var best := -1e9; for q: Kart in karts.values(): if q.key > 0: best = maxf(best, q.prog)
	return 0.90 + 0.09 * k.brain.skill + clampf((best - k.prog) / 260.0, -0.09, 0.08) + (0.03 if opt["class"] == 2 else 0.0)
func _bad(k: Kart) -> Array:
	var a: Array = []
	for h in place.hz: if h.now[2] > -1.0 and h.now[2] < 3.0: a.append([h.now[0], h.now[1], h.r])
	for o: Dictionary in items.live.values(): if o.k in ["slime", "bomb"] and o.w == 0: a.append([o.s, o.x, 1.2])
	return a
func _lap(n: int) -> void:
	if n < 2: return
	var last := n == place.track.laps; Snd.play("r_final" if last else "r_lap", -1.0); if last and randf() < 0.5: _once("last", "r4")
	elif last and girls: girls.say(girls.pick("g_l", 4))
	ui.banner("ПОСЛЕДНИЙ КРУГ!" if last else "КРУГ %d" % n, UI.GOLD if last else Color.WHITE)
	if last and Snd._mus: Snd._mus.create_tween().tween_property(Snd._mus, "pitch_scale", 1.12, 0.6)
func _done() -> void: Snd.play("r_finish", 0.0); my.look.win = my.rank <= 3; ui.banner("%d МЕСТО" % my.rank if my.rank > 1 else "ПОБЕДА!", UI.GOLD)
func _podium() -> void: for k: Kart in karts.values(): k.look.win = k.rank <= 3
# столкновения, ящики, огоньки
func _pick_up(k: Kart) -> void:
	for i in place.boxes.size():
		var b: Array = place.boxes[i]; if b[1] > 0.3 or k.position.distance_squared_to(b[0] - Vector3(0, 0.6, 0)) > 3.4: continue
		b[1] = 3.0
		if b[4]: _taken.rpc(0, i); boom("laugh", b[0]); _snd("v_laugh2", k, -4.0); if mad: mad.add(k, 0.45)
		if b[4]: continue
		_open.rpc_id(1, k.key, i); boom("box", b[0]); _snd("r_box", k, -3.0)
	for i in place.wisps.size():
		var b: Array = place.wisps[i]; if b[1] > 0.3 or k.position.distance_squared_to(b[0] - Vector3(0, 0.5, 0)) > 2.2: continue
		b[1] = 9.0; _taken.rpc(1, i); if k.wisps < 10: k.wisps += 1
		if k.boost < 0.15 and k.speed > 10.0: k.speed += 0.6
		if k == my: Snd.play("r_wisp", -8.0, 1.0 + k.wisps * 0.05)
	for l: Array in place.loose:   # чужие и свои огоньки с дороги
		if l[3] < 0.55 or not l[5] or k.stun > 0.0 or k.lost > 0.0 or k.position.distance_squared_to(l[4] - Vector3(0, 0.5, 0)) > 2.6: continue
		_scoop.rpc(l[0]); if k.wisps < 10: k.wisps += 1
		if k == my: Snd.play("r_wisp", -8.0, 1.0 + k.wisps * 0.05)
		break
@rpc("any_peer", "call_local", "reliable") func _scoop(id: String) -> void: if place: place.loose = place.loose.filter(func(l: Array) -> bool: return l[0] != id)
var _spn := 0
@rpc("any_peer", "call_local", "reliable") func _spill(key: int, no: int, n: int, w: int, s: float, x: float) -> void:   # удар выбил огоньки: они ложатся на дорогу, поднять может любой
	if place == null or not _own(key) or not key in karts or w < 0 or w >= place.track.ways.size() or not is_finite(s + x): return
	for i in clampi(n, 0, 3): place.spill("%d_%d" % [key, no], i, w, s, x, karts[key].position + Vector3(0, 1.0, 0))
@rpc("any_peer", "call_remote", "unreliable") func _taken(t: int, i: int) -> void:
	if not here() or place == null: return
	var a: Array = place.wisps if t else place.boxes; if i >= 0 and i < a.size(): a[i][1] = 9.0 if t else 3.0
func _meet(k: Kart, d: float) -> void:   # толчки по весу и езда след в след
	var dr := false
	for o: Kart in karts.values():
		if o == k or o.lost > 0.0: continue
		var g := k.position - o.position; if absf(g.y) > 1.6: continue
		g.y = 0.0; var l := g.length(); var sz := 1.55 * (0.5 * (k.look.size + o.look.size))
		if l < sz and l > 0.01:
			var n := g / l; var kw := k.s_wgt * (0.5 if k.small > 0.0 else 1.0) * (4.0 if k.star > 0.0 or k.pull > 0.0 else 1.0); var ow := o.s_wgt * (0.5 if o.small > 0.0 else 1.0) * (4.0 if o.star > 0.0 or o.pull > 0.0 else 1.0); var sh := ow / (kw + ow); k.position += n * (sz - l) * sh; var rel := (k.vel - o.vel).dot(n)
			if rel < 0.0: k.vel -= n * rel * sh * 1.5; k.vel += n * 1.6 * sh
			if _t - float(_bumped.get(k.key, -9.0)) > 0.35: _bumped[k.key] = _t; if mad and o.fury > 0.0: mad.add(k, 0.5)
			if _bumped.get(k.key, -9.0) == _t: k.look.bounce(1.4); o.look.bounce(1.4); if k == my or o == my: Snd.play("r_bump", -5.0, randf_range(0.9, 1.15)); _shake = maxf(_shake, 0.25)
			if (o.star > 0.0 or o.pull > 0.0) and strike(k, "spin"): tell_hit(0, k.key, "star", o.key)
			elif o.small <= 0.0 and k.small > 0.0 and k.stun <= 0.0 and strike(k, "crush"): pass
		if l < 11.0 and l > 2.2 and o.speed > 14.0 and k.grounded and g.normalized().dot(-k.fwd()) > 0.965 and k.fwd().dot(o.fwd()) > 0.9: dr = true
	var v: float = _drag.get(k.key, 0.0); v = v + d if dr and k.boost <= 0.0 and k.speed > 15.0 else maxf(0.0, v - d * 1.5)
	if v > 1.3: v = 0.0; k.give(1.0, 0.9); k.boosted.emit(1)
	_drag[k.key] = v; k.draft = v
func strike(k: Kart, how: String) -> bool:
	if not k.hurt(how): return false
	var n := mini(3, k.wisps); if n: k.wisps -= n; _spn += 1; _spill.rpc(k.key, _spn, n, k.at.w, k.at.s, k.at.x); if k == my: for i in n: get_tree().create_timer(0.09 * i).timeout.connect(Snd.play.bind("r_wisp", -7.0, 0.8 - 0.12 * i))
	if k.trail != "": k.trail = ""; lose(k)
	if k == my: _shake = 1.0
	return true
# предметы
@rpc("any_peer", "call_local", "reliable") func _open(key: int, i: int) -> void:
	if not multiplayer.is_server() or phase != "run" or not _own(key) or not key in karts: return
	_taken.rpc(0, i); var k: Kart = karts[key]; var far := clampf((order()[0].prog - k.prog) / 220.0, 0.0, 1.0); var q := 0.5 * float(k.rank - 1) / maxf(1.0, karts.size() - 1) + 0.5 * far; var it := RaceItems.roll(q, k.rank == 1, S.busy); if it in ["piano", "clock"]: S.busy[it] = 25.0
	for z in 2 if i >= 0 and i < place.boxes.size() and place.boxes[i][5] else 1:   # двойной ящик: второй предмет про запас
		if z: it = RaceItems.roll(minf(q, 0.5), k.rank == 1, {"piano": 1.0, "clock": 1.0})
		if k.mine: _give(key, it)
		else: _give.rpc_id(key, key, it)
@rpc("authority", "call_remote", "reliable") func _give(key: int, it: String) -> void:
	var k: Kart = karts.get(key); if k == null or k.slots.size() >= 2 or not it in RaceItems.DB: return
	k.slots.append([it, RaceItems.DB[it][2]])
	if k.slots.size() == 1:
		k.rollt = 2.4; if k == my: Snd.play("r_roll", -6.0)
	elif k == my: Snd.play("r_get", -8.0)
func lose(k: Kart) -> void:   # предмет потрачен
	if k.slots.is_empty(): return
	k.slots[0][1] -= 1; if k.slots[0][1] <= 0: k.slots.pop_front(); if k.slots.size(): k.rollt = 0.0
func press(k: Kart) -> void:
	if k.rollt > 0.0: k.rollt = 0.0 if k.rollt < 1.8 else k.rollt; return   # остановить барабан раньше
	if k.slots.is_empty() or k.rollt > 0.0 or k.stun > 0.0 or k.lost > 0.0 or k.ghost > 0.0 and k.slots[0][0] != "candle" or k.pull > 0.0: return
	if k.slots[0][0] in RaceItems.HOLD:
		k.trail = k.slots[0][0]
		if k == my: Snd.play("r_get", -10.0, 0.8)
	else: fire(k, k.gas < -0.1 or (k == my and back))
func release(k: Kart, bk: bool) -> void: if k.trail != "": k.trail = ""; if k.slots.size(): fire(k, bk or (k == my and k.slots[0][0] == "slime" and not Input.is_action_pressed("fwd")) or k.slots[0][0] == "slime" and not _aim(k))
func _aim(k: Kart) -> bool: return k == my and Input.is_action_pressed("run")   # слизь обычно роняют назад, с Shift бросают вперёд
func fire(k: Kart, bk: bool) -> void:
	var it: String = k.slots[0][0]; lose(k)
	match it:
		"candle", "candle3": k.give(1.35, 1.35); _snd("r_boost", k, 0.0); if k == my: _shake = 0.3
		"moon": k.star = 7.5; k.stun = 0.0; k.small = 0.0; _snd("r_star", k, 0.0)
		"hand": k.pull = lerpf(3.0, 6.5, clampf(float(k.rank) / karts.size(), 0.0, 1.0)); k.stun = 0.0; k.star = 0.0; _snd("grab", k, 2.0); _snd("r_hand", k, 0.0)
		"wisp": k.wisps = mini(10, k.wisps + 2); k.give(0.5, 0.7); _snd("r_wisp", k, -4.0)
		_:
			if it == "ghost": k.ghost = 5.5; _snd("ghost", k, -2.0)
			_use.rpc_id(1, k.key, it, [k.at.w, k.at.s, k.at.x, bk, 0, k.steer * -0.0 + (k.fwd().dot(k.at.r))])
@rpc("any_peer", "call_local", "reliable") func _use(key: int, it: String, a: Array) -> void:   # хозяин решает, кому прилетит
	if not multiplayer.is_server() or phase != "run" or not _own(key) or not key in karts or not it in RaceItems.DB or a.size() != 6: return
	var o := order(); var i := o.find(karts[key]); a[4] = 0
	if it == "bat": a[4] = o[i - 1].key if i > 0 else -1
	elif it == "piano": a[4] = o[0].key if i != 0 else o[mini(1, o.size() - 1)].key
	elif it == "ghost":
		var c := o.filter(func(q: Kart) -> bool: return q.key != key); c.shuffle(); if c.size(): _all(&"_steal", [key, c[0].key])
		return
	S.uid += 1; _all(&"_spawn", [S.uid, "skull" if it == "skull3" else it, key, a])
@rpc("authority", "call_local", "reliable") func _spawn(uid: int, it: String, key: int, a: Array) -> void:
	if place == null: return
	var k: Kart = karts.get(key); if k == null: return
	match it:
		"web":
			_snd("r_web", k, 0.0); for o: Kart in karts.values(): if o.mine and o.prog > k.prog and o.star <= 0.0: _web(o)
		"clock":
			Snd.play("r_clock", 0.0); ui.flash(Color(0.6, 0.6, 1.0, 0.7)); ui.feed(RaceItems.FEED.clock % k.nick)
			for o: Kart in karts.values(): if o.mine and o != k and o.star <= 0.0 and o.pull <= 0.0 and o.ghost <= 0.0: o.small = lerpf(8.5, 4.0, float(o.rank) / karts.size()); strike(o, "spin"); o.slots = []
		"laugh":
			boom("laugh", k.position); _snd("v_laugh2", k, 4.0)
			for o: Kart in karts.values(): if o.mine and o != k and o.position.distance_to(k.position) < 9.5 and strike(o, "blast"): tell_hit(0, o.key, "laugh", key)
			for u: int in items.live.keys(): var q: Dictionary = items.live[u]; if (q.node as Node3D).position.distance_to(k.position) < 11.0: shade(u, Vector3.ZERO, -1.0); items.gone(u, "puff")
		_: items.spawn(uid, it, key, a); _snd("r_throw", k, -3.0)
func _web(o: Kart) -> void:
	if o == my: ui.webs(5.5)
	elif o.brain: o.brain.lane = randf_range(-1, 1)
@rpc("authority", "call_local", "reliable") func _steal(to: int, from: int) -> void:
	var a: Kart = karts.get(from); if a == null or not a.mine or a.slots.is_empty(): return
	var s: Array = a.slots.pop_front(); a.trail = ""; if a == my: ui.feed("%s стащил у вас: %s" % [karts[to].nick if to in karts else "Призрак", RaceItems.DB[s[0]][0].to_lower()])
	_stolen.rpc_id(1, to, s[0])
@rpc("any_peer", "call_local", "reliable") func _stolen(to: int, it: String) -> void:
	if not multiplayer.is_server() or not to in karts or not it in RaceItems.DB: return
	if karts[to].mine: _give(to, it)
	elif to in Net.players: _give.rpc_id(to, to, it)
func tell_hit(uid: int, key: int, how: String, by: int) -> void: _hit.rpc(uid, key, how, by)
func tell_clash(a: int, b: int) -> void: _clash.rpc(a, b)
@rpc("authority", "call_local", "reliable") func _clash(a: int, b: int) -> void:   # два предмета столкнулись
	for u in [a, b]:
		if not u in items.live: continue
		if items.live[u].k == "bomb": items.blast(u)
		else: items.gone(u, "bone" if items.live[u].k == "skull" else "puff")
func tell_blast(uid: int) -> void: _boomed.rpc(uid)
@rpc("any_peer", "call_remote", "reliable") func _boomed(uid: int) -> void: if place: items.blast(uid)
@rpc("any_peer", "call_local", "reliable") func _hit(uid: int, key: int, how: String, by: int) -> void:
	if place == null or not key in karts or not _own(key): return
	var k: Kart = karts[key]; if uid: items.gone(uid)
	if how == "block": boom("puff", k.position + Vector3(0, 0.6, 0)); _snd("r_bone", k, -2.0); return
	boom("stars", k.position); _snd("r_hit", k, 0.0); if by == Net.me() and key != by: Snd.play("yes", -6.0)
	if how in RaceItems.FEED and (key == Net.me() or by == Net.me()): ui.feed(RaceItems.FEED[how] % [k.nick, karts[by].nick if by in karts else "судьба"])
func _doll_items(k: Kart, d: float) -> void:   # куклы пользуются тем, что выпало
	if k.slots.is_empty() or k.rollt > 0.0: return
	var it: String = k.slots[0][0]; k.set_meta("w", float(k.get_meta("w", 0.0)) + d); var w: float = k.get_meta("w"); if it in RaceItems.HOLD and w > 0.8 and k.brain.skill > 0.55: k.trail = it
	if w < 1.5 + 3.0 * (1.0 - k.brain.skill) or randf() > d * 0.6: return
	var near := karts.values().any(func(q: Kart) -> bool: return q != k and q.position.distance_to(k.position) < 9.0)
	if it in ["candle", "candle3"] and (absf(k.at.k) > 0.03 or k._off): return
	if it == "laugh" and not near and w < 12.0: return
	k.set_meta("w", 0.0); k.trail = ""; fire(k, it == "slime" or (it in ["bomb", "skull"] and k.rank == 1))
# звуки и вспышки
func _snd(n: String, k: Kart, db := 0.0, pitch := 1.0) -> void:
	if k == my: Snd.play(n, db - 3.0, pitch)
	elif cam.position.distance_to(k.position) < 45.0 and k.look: var p := Snd.at(n, k.look, db - 2.0, pitch); p.bus = "Fx"
func fx(k: Kart, n: String) -> void:
	match n:
		"hop": _snd("r_hop", k, -9.0); k.look.bounce(-1.6)
		"trick": _snd("r_trick", k, 0.0, 0.94 + 0.08 * k.trick_no); boom("trick", k.position); if k == my: ui.trick()
		"trickland": boom("ring", k.position); k.look.bounce(3.0); if k == my: _shake = 0.25
		"wing": _snd("r_wing", k, -2.0)
		"bump": _snd("r_bump", k, -5.0); if k == my: _shake = maxf(_shake, 0.35)
func boom(n: String, p: Vector3) -> void:   # вспышка в точке; узлы сами исчезают
	if cam.position.distance_to(p) > 90.0: return
	var h := Node3D.new(); h.position = p; add_child(h); if mad: mad.shift(h)
	var near := 1.0 - clampf(cam.position.distance_to(p) / 30.0, 0.0, 1.0)
	match n:
		"blast", "piano":
			var c := Color(1.0, 0.40, 0.08); _shake = maxf(_shake, near); Snd.at("r_blast" if n == "blast" else "r_piano", h, 3.0); Gfx.flash(h, c, 9.0, 13.0, 0.5); Gfx.ring(h, 6.0, c * 1.4); _puffs(h, 14, 0.55, 5.5, 2.3, c * 1.7, "flame", 0.9); _puffs(h, 12, 1.5, 4.0, 2.6, Color(0.10, 0.09, 0.12, 0.75), "smoke", 1.4); _puffs(h, 44, 0.75, 17.0, 0.07, c * 2.6, "streak", -16.0); _puffs(h, 1, 0.16, 0.0, 6.5, Color(1.0, 0.8, 0.5) * 1.2, "star", 0.0)
		"box": var c := Color(0.72, 0.36, 1.0); Gfx.flash(h, c, 3.0, 6.0); _puffs(h, 26, 0.5, 8.0, 0.05, c * 2.2, "streak", -9.0); _puffs(h, 12, 0.65, 3.5, 0.6, Color(1.0, 0.85, 0.45) * 1.3, "star", 0.0); _puffs(h, 7, 0.5, 2.0, 1.1, c * 0.7, "flame", 0.4)
		"puff": _puffs(h, 10, 0.8, 2.6, 1.3, Color(0.62, 0.66, 0.80, 0.7), "smoke", 0.9)
		"stars": var c := Color(1.0, 0.82, 0.28); _puffs(h, 14, 0.8, 5.0, 0.85, c * 1.3, "star", -4.0); _puffs(h, 22, 0.4, 9.0, 0.05, c * 2.0, "streak", -12.0); Gfx.ring(h, 2.2, c, 0.35)
		"trick": var c := Color(0.30, 1.0, 0.65); _puffs(h, 30, 0.45, 9.0, 0.05, c * 2.0, "streak", 0.0); _puffs(h, 9, 0.6, 3.5, 0.7, c * 1.2, "star", 0.0); Gfx.flash(h, c, 2.5, 6.0)
		"ring": var c := Color(1.0, 0.72, 0.25); Gfx.ring(h, 4.2, c * 1.3, 0.5); _puffs(h, 12, 0.7, 5.0, 1.0, Color(KartLook.dust_col, 0.55), "smoke", 0.5); _puffs(h, 26, 0.45, 9.0, 0.05, c * 2.2, "streak", -10.0)
		"bone": _puffs(h, 8, 0.5, 2.5, 0.8, Color(0.85, 0.82, 0.74, 0.7), "smoke", 0.3); _puffs(h, 12, 0.35, 6.0, 0.045, Color(1.4, 1.3, 1.1), "streak", -12.0)
		"laugh": var c := Color(1.0, 0.12, 0.30); Gfx.flash(h, c, 7.0, 14.0, 0.6); Gfx.ring(h, 10.0, c * 1.5, 0.6); _puffs(h, 14, 0.8, 7.0, 2.4, c * 1.2, "flame", 0.8); _puffs(h, 40, 0.7, 15.0, 0.06, c * 2.4, "streak", 0.0); _puffs(h, 12, 0.9, 6.0, 1.0, Color(1.0, 0.4, 0.5) * 1.2, "star", 0.0)
	get_tree().create_timer(2.2).timeout.connect(h.queue_free)
static func _puffs(h: Node3D, n: int, life: float, sp: float, sz: float, c: Color, kind: String, g: float) -> void:
	var q := Gfx.bits(n, life, Vector3.ONE * 0.25, Vector3.UP, sp, Vector2(sz, sz * 11.0) if kind == "streak" else Vector2.ONE * sz, c, kind, Vector3(0, g, 0), 180.0 if kind != "smoke" else 80.0); q.position.y = 0.35; if n == 1: q.amount = 1
	h.add_child(q); Gfx.burst(q)
func shade(uid: int, p: Vector3, u: float) -> void:   # растущая тень под роялем
	if u < 0.0: if uid in _shades: _shades[uid].queue_free(); _shades.erase(uid)
	if u < 0.0: return
	if not uid in _shades: var m := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 1.0; c.bottom_radius = 1.0; c.height = 0.02; m.mesh = c; var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.albedo_color = Color(0.5, 0.0, 0.05, 0.6); m.material_override = mt; add_child(m); _shades[uid] = m
	_shades[uid].position = p + Vector3(0, 0.12, 0); _shades[uid].scale = Vector3(1, 1, 1) * (0.5 + 3.0 * u)
# Хохотун
func say(n: String) -> void:   # реплика судьи
	if not n in Snd.lines or (_lt < _line.get("len", 0.0) + 1.0 and _line) or (girls and girls.busy()): return
	_line = Snd.lines[n]; _lt = 0.0; Snd.play("v_" + n, 2.0); ref.target_evil = 1.0 if _line.kind == "evil" else 0.0
func _judge(d: float) -> void:
	_lt += d; var tr := place.track; var k := my; ref.visible = true; ref.talk = 0.0; ref.vow = 0.0; var p := Vector3.ZERO; var to := cam.position; var sp := 5.0; ref.pose = "float"; ref.light.light_energy = 1.2
	if _line:
		var i := int(_lt / float(_line.step))
		if i < _line.env.size(): ref.talk = _line.env[i]; ref.vow = _line.shape[i]
		elif _lt > _line.len + 1.0: _line = {}
	var s := tr.spot(0, 0.0)
	match phase:
		"garage", "off": s = tr.spot(0, 8.5); p = s.p - s.r * 2.3 + Vector3(0, 0.6 + 0.2 * sin(_t * 1.3), 0); ref.pose = "juggle"
		"load", "intro": s = tr.spot(0, 16.0); p = s.p + Vector3(0, 1.0, 0); if phase == "intro" and girls and not girls.solo(): _once("start", "r%d" % (1 + int(pub.get("n", 0) + pub.get("grid", [[0]])[0][0]) % 3))
		"count":
			s = tr.spot(0, k.prog + tr.length + 7.5 if k else 14.0); var u := clampf((4.0 - left) / 0.8, 0.0, 1.0); p = s.p - s.r * 2.6 + Vector3(0, 1.5 + (1.0 - u) * 5.0 + 0.1 * sin(_t * 2.0), 0); ref.pose = "point_l" if left < 1.0 else "talk"
		_:
			if k and k.lost > 0.0: p = k.position + Vector3(0, 1.75, 0) + k.fwd() * -0.2; ref.pose = "scare"; sp = 14.0; _off(k.lap)
			elif phase == "run" and clock < 2.5: p = _rp + Vector3(0, 9.0 * d * clock, 0); sp = 30.0; ref.pose = "scare"
			elif k and k.done or phase == "end": var o: Kart = k if k else order()[0]; p = o.position + o.fwd() * 0.5 - o.fwd().cross(Vector3.UP) * 1.9 + Vector3(0, 0.6 + 0.15 * sin(_t * 1.7), 0); ref.pose = "laugh" if k and k.rank > 3 else "juggle"; sp = 7.0
			else: s = tr.spot(0, 4.0); p = s.p - s.r * (s.hw + 0.6) + Vector3(0, 1.6 + 0.3 * sin(_t * 1.1), 0); ref.pose = "laugh" if fmod(_t, 7.0) < 2.5 else "bow"; sp = 60.0
	if k and k.done and not _said.has("fin"): _cheer(k.rank)
	if _rp.distance_to(p) > 60.0 or _rp == Vector3.ZERO: _rp = p
	_rp = _rp.lerp(p, 1.0 - exp(-sp * d)); ref.position = _rp; if mad: var w := mad.warp(_rp); ref.position = Vector3(w.x, w.y, w.z)
	var g := to - _rp; _ry = lerp_angle(_ry, atan2(-g.x, -g.z), 1.0 - exp(-8.0 * d)); ref.rotation.y = _ry; ref.look_at_pos = to_global(to)
func _off(lap: int) -> void:   # вылетел с дороги: замечание от Хохотуна или от девушек
	if _said.has("f%d" % lap): return
	_said["f%d" % lap] = 1
	if randf() < 0.5 and girls: girls.say(girls.pick("g_x", 6))
	else: say("r5" if randf() < 0.6 else "r6")
func _cheer(rank: int) -> void:   # финиш: победу и последние места встречают девушки, остальное Хохотун
	if girls and (rank == 1 or rank > 3) and girls.say(girls.pick("g_w" if rank == 1 else "g_f", 6), true): _line = {}; _said.fin = 1
	else: _once("fin", "r7" if rank <= 3 else "r8")
func _once(k: String, n: String) -> void:
	if not _said.has(k): _said[k] = 1; say(n)
# камера
func _camera(d: float) -> void:
	var tr := place.track
	if phase in ["garage", "off"]:
		var k0: Kart = karts.get(Net.me()); if k0 == null: return
		var a := _t * 0.28 + 0.6; var to := k0.position + Vector3(0, 0.75, 0); var p := to + Vector3(sin(a) * 4.6, 1.15 + 0.35 * sin(_t * 0.4), cos(a) * 4.6); cam.position = p if _cp == Vector3.ZERO else cam.position.lerp(p, 1.0 - exp(-3.0 * d)); _cp = p; cam.look_at(to); cam.fov = 50.0; return
	if phase == "intro" and left > 1.6:   # облёт
		var u := 1.0 - (left - 1.6) / 5.9; var sh := mini(2, int(u * 3.0)); var v := fposmod(u * 3.0, 1.0); var s0: float = tr.length * [0.18, 0.52, 0.86][sh]; var o := tr.spot(0, s0 + v * 34.0); var side: float = [1.0, -1.0, 1.0][sh]
		cam.position = o.p + o.r * side * 5.0 + Vector3(0, 5.5 - 1.5 * v, 0); cam.look_at(tr.spot(0, s0 + v * 34.0 + 26.0).p + Vector3(0, 1.5, 0)); cam.fov = 66.0; _cp = Vector3.ZERO; return
	var k: Kart = my if my else (order()[0] if karts.size() else null); if k == null: return
	if phase == "end" or (k.done and clock - k.time > 1.5):   # после финиша камера обходит машину
		var a := _t * 0.45; var to := k.position + Vector3(0, 0.8, 0); cam.position = cam.position.lerp(to + Vector3(sin(a) * 5.5, 1.9, cos(a) * 5.5), 1.0 - exp(-4.0 * d)); cam.look_at(to); cam.fov = 60.0; return
	var f := k.fwd(); if not back: f = f.rotated(Vector3.UP, k.look.yawn * 0.25)
	var dist := 4.7 - (0.5 if k.boost > 0.0 else 0.0); var hh := 2.15 if not k.glide else 2.9
	if back: f = -f
	var want := k.position - f * dist + Vector3(0, hh, 0); var lk := k.position + f * 3.5 + Vector3(0, 0.95, 0)
	if k.lost > 0.0: want = cam.position.lerp(want, 0.4)
	if _cp == Vector3.ZERO or _cp.distance_to(want) > 25.0 or back != _bk: _cp = want; _cl = lk
	_bk = back; _cp += k.vel * d; _cl += k.vel * d; _cp = _cp.lerp(want, 1.0 - exp(-9.0 * d)); _cl = _cl.lerp(lk, 1.0 - exp(-14.0 * d)); cam.position = _eye(k.position + k.up * 1.05, _cp, d) + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake * 0.10
	if cam.position.distance_to(_cl) > 0.1: cam.look_at(_cl)
	cam.rotation.z = lerpf(cam.rotation.z, 0.0, 0.5) - k.look.lean * 0.35; _fov = lerpf(_fov, 70.0 + clampf(k.speed / 23.0, 0.0, 1.4) * 8.0 + (13.0 if k.boost > 0.0 or k.pull > 0.0 else 0.0), 1.0 - exp(-6.0 * d)); cam.fov = _fov
var _bk := false
var _arm := 9.0              # сколько места за машиной до стены
func _eye(a: Vector3, b: Vector3, d: float) -> Vector3:   # камера не выходит за стены, землю и большие вещи
	var v := b - a; var L := v.length(); if L < 0.1: return b
	var u := v / L; var side := u.cross(Vector3.UP).normalized() * 0.28; var free := L; var sp := get_viewport().world_3d.direct_space_state
	for o: Vector3 in [Vector3.ZERO, side, -side]: var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(a, a + u * (L + 0.35) + o, 16)); free = free if h.is_empty() else minf(free, maxf(0.9, (h.position - a).dot(u) - 0.35))
	_arm = free if free < _arm else lerpf(_arm, free, 1.0 - exp(-4.0 * d)); return a + u * minf(L, _arm)
# движение по сети
func _net(d: float) -> void:
	_send -= d
	if _send > 0.0 or Net.players.size() < 2: return
	_send = 0.05; var a := PackedFloat32Array()
	for k: Kart in karts.values(): if k.mine: a.append_array(PackedFloat32Array(k.pack()))
	if a.size(): for id: int in Net.here: if id != Net.me() and id in Net.players: _st.rpc_id(id, a)
@rpc("any_peer", "call_remote", "unreliable_ordered", 1) func _st(a: PackedFloat32Array) -> void:
	if place == null or a.size() % Kart.PACK or a.size() > Kart.PACK * 12: return
	var by := _by()
	for i in a.size() / Kart.PACK:
		var st := int(a[i * Kart.PACK]); var gr: Array = pub.get("grid", []); if st < 0 or st >= gr.size(): continue
		var key: int = gr[st][0]; if (by != 1 and key != by) or not key in karts or karts[key].mine: continue
		var ok := true; for j in Kart.PACK: ok = ok and is_finite(a[i * Kart.PACK + j])
		if ok: karts[key].unpack(a, i * Kart.PACK)
