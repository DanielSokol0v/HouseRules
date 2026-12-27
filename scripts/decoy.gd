class_name Decoy extends Node
# режим «Подмена»: правила. Всё решает хозяин комнаты, остальные только просят. Экран рисует decoy_ui.gd
const POOL := ["lights", "curtain", "gears", "makeup", "mirror", "dress", "boxes", "keys", "gen", "wires", "fuses", "board", "sound", "noise", "decor", "prop", "posters"]
const STAGE := ["lights", "curtain", "gears"]   # что клинит при поломке сцены
const SABS := {"dark": ["Погасить свет", "Свет погас! Фонарик и к предохранителям", ["fuses"], 0.0], "noise": ["Помехи в звуке", "Помехи! Настройте пульт в звуковой", ["noise"], 0.0], "doors": ["Опустить решётки", "Решётки опущены", [], 12.0], "stage": ["Заклинить сцену", "Сцену заклинило! Поднимите рубильники", ["board"], 0.0], "crit": ["Сорвать котёл", "Котёл взорвётся! Два вентиля: кладовая и техническая", ["valve1", "valve2"], 50.0]}
const MAPS := [["theatre", "Театр"], ["hotel", "Отель"], ["manor", "Поместье"], ["hospital", "Больница"], ["museum", "Музей"]]
const OPTS := [["decoys", "Подменышей", [0, 1, 2, 3]], ["tasks", "Заданий каждому", [2, 3, 4, 5, 6, 7]], ["cool", "Пауза между нападениями", [15, 20, 25, 30, 40]], ["talk", "Обсуждение", [0, 10, 15, 30, 60]], ["vote", "Голосование", [20, 30, 45, 60, 90]], ["bells", "Экстренных собраний", [0, 1, 2, 3, 5]], ["show", "Показывать роль изгнанного", [0, 1]]]
var play: PlayHall
var ui: DecoyUI
var phase := "off"           # off wait intro play meet verdict over
var pub := {}                # общее для всех, приходит от хозяина
var opt := {"decoys": 0, "tasks": 4, "cool": 25, "talk": 15, "vote": 45, "bells": 2, "show": 1}
var left := 0.0              # сколько осталось текущей части
var evil := false            # моя роль
var mates: Array = []
var tasks: Array = []        # мои задания: {k, done, n, set}
var cool := 0.0              # до следующего нападения и саботажа
var sab_cool := 0.0
var bell_cool := 0.0
var game: TaskUI
var _use := {}               # что под рукой: {do, k, text}
var _what := ""
var _marks := {}
var _bodies := {}
var _posters: Array[Node3D] = []
var _moons := {}
var _gm: ShaderMaterial
var _tick := 0.0
var _ray := 0.0
# только у хозяина
var S := {}
var came := {}
func _ready() -> void:
	name = "Decoy"; ui = DecoyUI.new(); ui.d = self; play.hud.add_child(ui)
	var i := AudioServer.get_bus_index("Wall")
	if i < 0:
		for q: Array in [["Wall", 900.0], ["Static", 2400.0]]:
			AudioServer.add_bus(); i = AudioServer.bus_count - 1; AudioServer.set_bus_name(i, q[0]); AudioServer.set_bus_send(i, "Voice"); var f := AudioEffectLowPassFilter.new(); f.cutoff_hz = q[1]; AudioServer.add_bus_effect(i, f)
			if q[0] == "Static": var x := AudioEffectDistortion.new(); x.mode = AudioEffectDistortion.MODE_LOFI; x.drive = 0.75; AudioServer.add_bus_effect(i, x)
func _exit_tree() -> void:
	Voice.rule = Callable(); Voice.ears = []; Gfx.fallen(0.0)
	if ui and is_instance_valid(ui): ui.queue_free()
func on() -> bool: return phase != "off"
func alive(id: int) -> bool: return not phase in ["intro", "play", "meet", "verdict"] or id in pub.get("alive", [])
func me_alive() -> bool: return alive(Net.me())
func at(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2]) + play.place.position
func spot(k: String) -> Vector3:
	if k == "stage": return play.place.position + Vector3(0, 0.6, -6.0)
	return at(play.place.info.stations[k].pos)
func room(k: String) -> String: return "Сцена" if k == "stage" else "Коридоры" if k == "posters" else play.place.info.stations[k].room
func _all(m: StringName, a := []) -> void:
	for id: int in Net.here.keys(): if id in Net.players: callv("rpc_id", [id, m] + a)
func _by() -> int:
	var s := multiplayer.get_remote_sender_id(); return s if s else 1
func _pos(id: int) -> Vector3: return play.players[id].position if id in play.players else Vector3(0, -99, 0)
func _near(id: int, p: Vector3, r := 3.6) -> bool: var g := _pos(id) - p; return Vector2(g.x, g.z).length() < r and absf(g.y) < 2.0
# хозяин
func _push(t := -1.0) -> void:
	if t >= 0.0: left = t
	pub.t = left; _all(&"_got", [phase, pub])
func opening() -> void:   # пришли в театр
	phase = "wait"; S = {}; pub = {"opt": opt, "maps": _maps(), "came": came.keys()}; _push(0.0)
func opening_again() -> void:
	opening()
func close() -> void:
	phase = "off"; came = {}; pub = {}; _push(0.0)
static func _file() -> String: return "user://progress_test.cfg" if "test" in Settings._path else "user://progress.cfg"
static func _maps() -> int:
	var c := ConfigFile.new(); c.load(_file()); return clampi(int(c.get_value("decoy", "maps", 1)), 1, MAPS.size())
func set_opt(k: String, v: int) -> void:
	if multiplayer.is_server() and phase == "wait": opt[k] = v; pub.opt = opt; _push()
func ready_all() -> bool: return Net.players.keys().all(func(i: int) -> bool: return i in pub.get("came", []))
func start() -> void:
	if not multiplayer.is_server() or not phase in ["wait", "over"]: return
	var ids: Array = Net.players.keys().filter(func(i: int) -> bool: return i in came); ids.sort(); var n := ids.size()
	if n == 0: return
	var nd: int = opt.decoys if opt.decoys else 1 if n <= 6 else 2 if n <= 9 else 3; nd = 0 if n == 1 else clampi(nd, 1, maxi(1, (n - 1) / 2)); var mix := ids.duplicate(); mix.shuffle()
	S = {"roles": {}, "tasks": {}, "open": {}, "cd": {}, "sabcd": 20.0, "votes": {}, "t0": Time.get_ticks_msec(), "exiled": 0, "valves": {}, "bellcd": 15.0}
	for i in n: S.roles[mix[i]] = i < nd; S.cd[mix[i]] = 10.0
	var bad: Array = mix.slice(0, nd); var total := 0
	for id: int in ids:
		var p := POOL.duplicate(); p.shuffle(); var l: Array = []
		for k: String in p.slice(0, opt.tasks):
			var w: Array = range(play.place.info.posters.size()); w.shuffle(); l.append({"k": k, "done": false, "n": 0, "set": w.slice(0, 3) if k == "posters" else []})
		S.tasks[id] = l
		if not S.roles[id]: total += l.size()
	pub = {"opt": opt, "maps": _maps(), "came": came.keys(), "cast": ids, "alive": ids.duplicate(), "evils": nd, "done": 0, "total": total, "bells": opt.bells, "sab": "", "bodies": {}, "voted": [], "meet": {}, "carry": [], "names": {}}
	for id in ids: pub.names[id] = [Net.players[id].name, Net.players[id].kind]
	for id in ids: rpc_id(id, &"_role", S.roles[id], bad if S.roles[id] else [], S.tasks[id])
	phase = "intro"; _push(7.0)
func _serve(d: float) -> void:
	if phase == "wait" or S.is_empty() or not Net.online(): return
	match phase:
		"intro": if left <= 0.0: phase = "play"; _push(0.0)
		"play":
			for id: int in S.cd: S.cd[id] = maxf(0.0, S.cd[id] - d)
			S.sabcd = maxf(0.0, S.sabcd - d); S.bellcd = maxf(0.0, S.bellcd - d)
			if pub.sab != "" and SABS[pub.sab][3] > 0.0 and left <= 0.0:
				if pub.sab == "crit": _over("decoy", "Котёл взорвался"); return
				_calm()
		"meet": if left <= 0.0: _count()
		"verdict": if left <= 0.0: _after()
func _calm() -> void: pub.sab = ""; S.valves = {}; pub.erase("turned"); _push(0.0)
func _check() -> bool:
	if not phase in ["play", "verdict", "meet"]: return false
	var c := 0; var e := 0
	for id: int in pub.alive:
		if S.roles.get(id, false): e += 1
		else: c += 1
	var cast: int = pub.cast.size()
	if cast > 1 and e == 0: _over("crew", "Все подменыши найдены"); return true
	if cast > 1 and (c == 0 or (e >= c and cast > 3)): _over("decoy", "Подменышей стало не меньше, чем своих"); return true
	if pub.total > 0 and pub.done >= pub.total: _over("crew", "Спектакль готов: все задания сделаны"); return true
	return false
func _over(win: String, why: String) -> void:
	phase = "over"; var dn := {}
	for id: int in S.tasks: dn[id] = S.tasks[id].filter(func(q: Dictionary) -> bool: return q.done).size()
	pub.result = {"win": win, "why": why, "roles": S.roles, "done": dn, "exiled": S.exiled, "time": (Time.get_ticks_msec() - S.t0) / 1000}
	pub.sab = ""; pub.bodies = {}; pub.carry = []; var c := ConfigFile.new(); c.load(_file()); c.set_value("decoy", "maps", maxi(_maps(), 2)); c.save(_file()); pub.maps = _maps(); _push(0.0)
func gone(id: int) -> void:   # игрок вышел
	came.erase(id)
	if "came" in pub: pub.came = came.keys()
	if not phase in ["intro", "play", "meet", "verdict"]:
		if on(): _push()
	else:
		pub.alive.erase(id); pub.carry.erase(id); pub.voted.erase(id); S.votes.erase(id)
		if not S.roles.get(id, true): pub.total -= S.tasks[id].size(); pub.done -= S.tasks[id].filter(func(q: Dictionary) -> bool: return q.done).size()
		S.tasks.erase(id); S.cd.erase(id)
		if not _check(): _push(); _full()
func _meet(by: int, body := 0) -> void:
	pub.meet = {"by": by, "body": body}; pub.bodies = {}; pub.voted = []; S.votes = {}; pub.sab = ""; S.valves = {}; pub.carry = []; pub.erase("turned"); phase = "meet"; _push(float(opt.talk + opt.vote))
func _full() -> void: if phase == "meet" and pub.alive.all(func(i: int) -> bool: return i in S.votes): _count()
func _count() -> void:
	var c := {}; var tally := {}
	for id: int in S.votes: var v: int = S.votes[id]; c[v] = c.get(v, 0) + 1; tally[v] = tally.get(v, []) + [id]
	var best := 0; var top := 0; var tie := false
	for v: int in c:
		if c[v] > top: top = c[v]; best = v; tie = false
		elif c[v] == top: tie = true
	if tie or not best in pub.alive: best = 0
	pub.verdict = {"who": best, "evil": int(S.roles.get(best, false)) if opt.show and best else -1, "tally": tally}
	if best: S.exiled += 1
	phase = "verdict"; _push(14.5 if best else 8.0)
func _after() -> void:
	pub.alive.erase(pub.verdict.who); pub.voted = []; pub.meet = {}
	if _check(): return
	for id: int in S.cd: S.cd[id] = float(opt.cool) * 0.6; if S.roles.get(id, false) and id in Net.players: rpc_id(id, &"_cool", S.cd[id], 15.0)
	S.sabcd = 15.0; S.bellcd = 15.0; phase = "play"; _push(0.0)
# просьбы игроков, каждую хозяин проверяет сам
@rpc("any_peer", "call_local", "reliable") func _came() -> void:
	if not multiplayer.is_server(): return
	came[_by()] = true   # гость мог загрузить театр раньше хозяина
	if on(): pub.came = came.keys(); _push()
@rpc("any_peer", "call_local", "reliable") func _hit(t: int) -> void:
	var by := _by()
	if not multiplayer.is_server() or phase != "play" or not S.roles.get(by, false) or not by in pub.alive or S.cd.get(by, 1.0) > 0.3 or not t in pub.alive or S.roles.get(t, true) or not _near(by, _pos(t), 3.2): return
	if _wall(_pos(by), _pos(t)): return
	S.cd[by] = float(opt.cool); pub.alive.erase(t); pub.carry.erase(t); pub.bodies[t] = [_pos(t), play.players[t].body.rotation.y, play.players[t].kind]; rpc_id(by, &"_cool", float(opt.cool), -1.0)
	if not _check(): _push()
@rpc("any_peer", "call_local", "reliable") func _report(b: int) -> void:
	var by := _by()
	if multiplayer.is_server() and phase == "play" and by in pub.alive and b in pub.bodies and _near(by, pub.bodies[b][0], 4.0): _meet(by, b)
@rpc("any_peer", "call_local", "reliable") func _bell() -> void:
	var by := _by()
	if multiplayer.is_server() and phase == "play" and by in pub.alive and pub.bells > 0 and S.bellcd <= 0.0 and pub.sab != "crit" and _near(by, spot("bell")): pub.bells -= 1; _meet(by)
@rpc("any_peer", "call_local", "reliable") func _open(k: String) -> void: if multiplayer.is_server() and S: S.open[_by()] = [k, Time.get_ticks_msec()]
func _spent(by: int, k: String, ms: int) -> bool: var o: Array = S.open.get(by, ["", 0]); return o[0] == k and Time.get_ticks_msec() - o[1] >= ms
@rpc("any_peer", "call_local", "reliable") func _done(k: String, x := -1) -> void:
	var by := _by()
	if not multiplayer.is_server() or phase != "play" or not by in S.tasks: return
	for q: Dictionary in S.tasks[by]:
		if q.k != k or q.done: continue
		if k == "posters":
			if not x in q.set or not _near(by, at(play.place.info.posters[x])): return
			q.set.erase(x); q.n += 1; q.done = q.n >= 3
		elif k == "prop":
			if q.n == 0 and _near(by, spot("prop")):
				q.n = 1
				if by in pub.alive: pub.carry.append(by)
			elif q.n == 1 and _near(by, spot("stage"), 4.5): q.done = true; pub.carry.erase(by)
			else: return
		else:
			if not _near(by, spot(k)) or not _spent(by, k, 900) or (pub.sab == "stage" and k in STAGE): return
			q.done = true
		if q.done and not S.roles.get(by, true): pub.done += 1
		rpc_id(by, &"_mine", S.tasks[by])
		if not _check(): _push()
		return
@rpc("any_peer", "call_local", "reliable") func _fix(k: String) -> void:
	var by := _by()
	if not multiplayer.is_server() or phase != "play" or pub.sab == "" or not by in pub.alive or not k in SABS[pub.sab][2] or not _near(by, spot(k)) or not _spent(by, k, 900): return
	S.valves[k] = true; pub.turned = S.valves.keys()
	if S.valves.size() >= SABS[pub.sab][2].size(): _calm()
	else: _push()
@rpc("any_peer", "call_local", "reliable") func _sab(k: String) -> void:
	var by := _by()
	if not multiplayer.is_server() or phase != "play" or not S.roles.get(by, false) or not by in pub.alive or pub.sab != "" or S.sabcd > 0.3 or not k in SABS: return
	pub.sab = k; S.valves = {}; pub.erase("turned"); S.sabcd = 30.0 if k != "crit" else 45.0
	for id: int in S.roles: if S.roles[id] and id in Net.players: rpc_id(id, &"_cool", -1.0, S.sabcd)
	_push(SABS[k][3])
@rpc("any_peer", "call_local", "reliable") func _vote(t: int) -> void:   # 0 значит воздержаться
	var by := _by()
	if not multiplayer.is_server() or phase != "meet" or left > opt.vote or not by in pub.alive or by in S.votes or (t != 0 and not t in pub.alive): return
	S.votes[by] = t; pub.voted.append(by); _push(); _full()
func _wall(a: Vector3, b: Vector3) -> bool: return not play.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a + Vector3(0, 0.8, 0), b + Vector3(0, 0.8, 0), 9)).is_empty()
# ответы хозяина
@rpc("authority", "call_local", "reliable") func _role(e: bool, m: Array, l: Array) -> void:
	evil = e; mates = m; tasks = l; cool = 10.0; sab_cool = 20.0
@rpc("authority", "call_local", "reliable") func _mine(l: Array) -> void: tasks = l
@rpc("authority", "call_local", "reliable") func _cool(k: float, s: float) -> void:
	if k >= 0.0: cool = k
	if s >= 0.0: sab_cool = s
@rpc("authority", "call_local", "reliable") func _got(ph: String, p: Dictionary) -> void:
	var was := phase if not multiplayer.is_server() else _was; var old := _old; phase = ph; pub = p; left = p.get("t", 0.0); _was = ph; _old = p.duplicate(true)
	if play.place == null or play.place.id != "theatre": ui.refresh(); return
	_dress(was, old)
	if was != ph: _enter(ph)
	ui.refresh()
var _was := "off"
var _old := {}
func arrived() -> void:   # зашли на карту: рассказать хозяину и показать то, что уже известно
	_posters.clear(); _marks.clear(); _moons.clear(); _bodies.clear(); Voice.rule = _hear
	for a: Array in play.place.info.posters:
		var q := QuadMesh.new(); q.size = Vector2(0.62, 0.86); var m := MeshInstance3D.new(); m.mesh = q; var t := StandardMaterial3D.new(); t.albedo_texture = _paper(_posters.size()); t.roughness = 0.9; t.emission_enabled = true; t.emission_texture = t.albedo_texture; t.emission_energy_multiplier = 0.16; m.material_override = t; m.position = Vector3(a[0], a[1], a[2]) + Vector3(sin(a[3]), 0, cos(a[3])) * 0.03; m.rotation = Vector3(0, a[3], 0.05 * sin(a[0] * 9.0 + a[2])); play.place.add_child(m); _posters.append(m)
	_came.rpc_id(1); var o := phase; if on(): _dress("off", {}); _enter(o)
	ui.refresh()
func _paper(i: int) -> Texture2D:   # старая афиша
	var v := SubViewport.new(); v.size = Vector2i(256, 356); v.render_target_update_mode = SubViewport.UPDATE_ONCE; var b := ColorRect.new(); b.size = v.size; b.color = [Color("c9a86a"), Color("b8543f"), Color("7f9a86"), Color("a88a9a")][i % 4]; v.add_child(b); var f := ReferenceRect.new(); f.position = Vector2(10, 10); f.size = Vector2(236, 336); f.border_color = Color("2a1420"); f.border_width = 5; f.editor_only = false; v.add_child(f)
	var l := UI.label(["ТОЛЬКО\nСЕГОДНЯ", "ПРИЗРАК\nОПЕРЕТТЫ", "ЧУДЕСА\nИ ФОКУСЫ", "ПОСЛЕДНИЙ\nВЫХОД"][i % 4], 36, Color("2a1420"), 900); l.add_theme_constant_override("outline_size", 0); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.position = Vector2(0, 36); l.size.x = 256; v.add_child(l); var c := UI.label(["★", "?", "!", "†"][i % 4], 130, Color("5a1420"), 900); c.add_theme_constant_override("outline_size", 0); c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; c.position = Vector2(0, 140); c.size.x = 256; v.add_child(c); play.place.add_child(v); return v.get_texture()
func leave() -> void:   # карта закрывается
	shut(); Voice.plain(); Gfx.fallen(0.0); Gfx.dread(0.0)
	for id: int in play.players: _ghost(play.players[id], false); play.players[id].hush = {}
func _enter(ph: String) -> void:
	shut(); var m := play.me()
	match ph:
		"intro":
			_ring(pub.cast)
			if pub.evils: play.speak("m1b" if pub.evils > 1 else "m1", "scare", 1.0)
			Snd.play("gate", -6.0); play.place.flicker(1.2)
		"play": Snd.play("ask", -8.0, 0.8); bell_cool = 15.0
		"meet": _ring(pub.alive); Snd.play("thunder", -6.0); play.place.flicker(0.8); play.speak("m2" if pub.meet.body else "m3", "talk", 1.0 if pub.meet.body else 0.0)
		"verdict":
			var w: int = pub.verdict.who; play.speak("m4" if w else "m5", "talk", 0.0)
			if w in play.players: _throw(play.players[w])
		"over": play.speak("w0" if pub.result.win == "crew" else "w1", "talk", 0.0 if pub.result.win == "crew" else 1.0); Snd.play("yes" if (pub.result.win == "decoy") == evil else "no", -2.0)
		"wait": evil = false; tasks = []
	if m: m.frozen = _still()
func _tune() -> void:   # у каждой части спектакля своя музыка
	var n := "m_stage"
	match phase:
		"play": n = "m_sabot" if pub.get("sab", "") in ["crit", "dark", "doors"] else "m_crew2" if pub.get("total", 0) > 0 and pub.get("done", 0) * 2 >= pub.total else "m_crew"
		"meet", "verdict": n = "m_meet"
		"over": n = "m_result" if pub.result.win == "crew" else "m_fall"
	Snd.music(n, {"m_sabot": -13.0, "m_stage": -14.0, "m_meet": -17.0, "m_crew": -17.0, "m_crew2": -16.0}.get(n, -12.0), 0.5 if n == "m_sabot" else 1.4)
func _still() -> bool: return phase in ["intro", "over"] or (phase in ["meet", "verdict"] and me_alive()) or game != null or ui.busy()
func _ring(ids: Array) -> void:   # все вокруг круглого стола в фойе
	var c := play.place.position + Vector3(0, 0, 20); var n := ids.size()
	for i in n:
		if not ids[i] in play.players: continue
		var a := i * TAU / n; play.players[ids[i]].place(c + Vector3(sin(a), 0, cos(a)) * 2.5 + Vector3(0, 0.05, 0), a); play.players[ids[i]].pitch = -0.08
func _throw(p: Player) -> void:   # изгнанного разбирают на вату призрачные руки
	var r := Rip.start(play, p.body); await play.get_tree().create_timer(2.6).timeout
	if not is_instance_valid(p) or phase != "verdict": r.queue_free(); return
	r.global_transform = Transform3D(p.body.global_basis.orthonormalized(), p.body.global_position); p.grabbed = true; p.drag = (play.place.position + Vector3(0, 0, 20) - p.position).normalized(); var c := _look_at(p); await r.play_all()
	if is_instance_valid(c): c.queue_free()
	if play.me() and is_instance_valid(play.me()): play.me().cam.current = true
	if is_instance_valid(p): p.body.visible = true; p.grabbed = false; p.place(play.place.position + Vector3(0, 0.1, 17), 0.0)
func _look_at(p: Player) -> Camera3D:   # на время изгнания все смотрят на жертву
	var f := -p.body.global_basis.z.normalized(); var s := f.cross(Vector3.UP); var c := Camera3D.new(); c.fov = 58.0; c.attributes = play.me().cam.attributes; play.add_child(c); var o := p.body.global_position; var a := o + f * 3.3 + s * 0.9 + Vector3(0, 2.3, 0); c.global_position = a; c.look_at(o + Vector3(0, 1.45, 0)); c.current = true
	var t := c.create_tween(); t.tween_method(func(k: float) -> void: c.global_position = a.lerp(o + f * 2.7 - s * 0.7 + Vector3(0, 2.2, 0), k); c.look_at(o + Vector3(0, 1.45 - 0.3 * k, 0)), 0.0, 1.0, 10.0).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	return c
func _dress(_o: String, old: Dictionary) -> void:   # привести мир в соответствие с тем, что сказал хозяин
	var pl := play.place; var im := me_alive(); var dead: Array = []
	for id: int in play.players: if not alive(id): dead.append(id)
	for id: int in play.players:
		var p: Player = play.players[id]; _ghost(p, id in dead and not (phase == "verdict" and id == pub.verdict.who)); p.visible = not id in dead or not im or p.mine
	if play.me():
		play.me().hush = {}
		if not im: for id: int in play.players: if not id in dead and id != 1: play.me().hush[id] = true   # живым о призраках знать не положено
	Voice.ears = dead if not im else []; Gfx.fallen(0.0 if im else 1.0); var b: Dictionary = pub.get("bodies", {})
	for id: int in _bodies.keys(): if not id in b: _bodies[id].queue_free(); _bodies.erase(id)
	for id: int in b:
		if id in _bodies: continue
		var n := Node3D.new(); n.position = b[id][0] + Vector3(0, 0.20, 0); n.rotation.y = b[id][1]; var a := Animal.make(b[id][2]); a.mood = "dead"; a.rotation.x = PI / 2; a.position.z = -0.5; n.add_child(a); play.add_child(n); _bodies[id] = n; a.mesh.layers = 2; Snd.at("gasp", n, -2.0, 0.8).max_distance = 13.0
		var g := Gfx.sparks(14, 2.2, Vector3(0.25, 0.05, 0.4), Vector3(0, 1, 0), 0.35, 0.05, Color(0.3, 1.0, 0.55, 0.8)); n.add_child(g)
		if id == Net.me() and _o == "play": _scare()
	for id: int in _moons.keys():
		if not id in pub.get("carry", []) or not is_instance_valid(_moons[id]):
			if is_instance_valid(_moons[id]): _moons[id].queue_free()
			_moons.erase(id)
	for id: int in pub.get("carry", []):
		if id in _moons or not id in play.players: continue
		var s := SphereMesh.new(); s.radius = 0.24; s.height = 0.48; var mm := StandardMaterial3D.new(); mm.albedo_color = Color("f0d890"); mm.emission_enabled = true; mm.emission = Color("ffdf90"); mm.emission_energy_multiplier = 0.7; var o := MeshInstance3D.new(); o.mesh = s; o.material_override = mm; o.layers = 2; o.position = Vector3(0, 0.40, -0.50); play.players[id].body.add_child(o); _moons[id] = o
	var sb: String = pub.get("sab", ""); var os: String = old.get("sab", "")
	if sb != os:
		pl.dark = 1.0 if sb == "dark" else 0.0
		if sb == "doors" or os == "doors": for i in pl.gates.size(): pl.gate(i, sb == "doors")
		if sb != "": Snd.play({"dark": "zap", "noise": "zap", "doors": "gate", "stage": "slam", "crit": "thunder"}[sb], -2.0); pl.flicker(0.8)
		elif phase == "play" and os != "": Snd.play("yes", -8.0)
func _ghost(p: Player, v: bool) -> void:
	if p.fallen == v: return
	p.fallen = v; p.lit = false; p.collision_mask = 0 if not p.mine else 1 if v else 9; p.body.fluff = not v
	if v and _gm == null: _gm = ShaderMaterial.new(); _gm.shader = load("res://shaders/ghost.gdshader"); _gm.set_shader_parameter("body", 0.42); _gm.set_shader_parameter("glow", 0.8); _gm.set_shader_parameter("fade_lo", -0.1); _gm.set_shader_parameter("fade_hi", 0.6)
	p.body.mesh.material_override = _gm if v else null
func _scare() -> void:   # последнее, что видит жертва
	var m := play.me(); shut(); Snd.play("scream", 0.0); Gfx.dread(1.0); var h := Horror.new(); m.cam.add_child(h); h.scale = Vector3.ONE * 0.9; h.position = Vector3(0, -0.75, -1.7); h.rotation.y = PI; var hl := OmniLight3D.new(); hl.light_color = Color("ffb090"); hl.light_energy = 2.0; hl.omni_range = 3.0; hl.position = Vector3(0.3, 0.4, 0.1); m.cam.add_child(hl); var t := play.create_tween(); t.tween_property(h, "position", Vector3(0, -0.97, -0.74), 0.22).set_ease(Tween.EASE_IN); t.tween_interval(0.65); t.tween_callback(func() -> void: h.queue_free(); hl.queue_free(); ui.flash())
func _hear(id: int, p: Node, mn: int) -> bool:   # как слышно чужой голос; false значит не слышно
	if me_alive() and not alive(id): return false
	if not p is AudioStreamPlayer3D: return true
	var table := phase in ["wait", "meet", "verdict", "over"] or (not me_alive() and not alive(id)); p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED if table else AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE; p.panning_strength = 0.35 if table else 1.0
	var bad: bool = pub.get("sab", "") == "noise"; var far: float = Voice.FAR[clampi(mn, 0, 2)] * (0.45 if bad else 0.75); var wall := false
	if not table and play.me(): wall = _wall(play.me().position, _pos(id))
	p.max_distance = 0.0 if table else far * (0.6 if wall else 1.0); p.bus = "Voice" if table else "Static" if bad else "Wall" if wall else "Voice"; p.volume_db = 5.0 if not wall or table else -1.0; return true
# у каждого
func _process(d: float) -> void:
	if not on(): return
	if phase == "meet": Snd.count("meet", left, 5, false)
	left = maxf(0.0, left - d); cool = maxf(0.0, cool - d) if phase == "play" else cool; sab_cool = maxf(0.0, sab_cool - d) if phase == "play" else sab_cool
	bell_cool = maxf(0.0, bell_cool - d)
	if multiplayer.is_server(): _serve(d)
	if play.place == null or play.place.id != "theatre" or play.me() == null: return
	var m := play.me(); _tune(); m.frozen = _still() or m.grabbed; _look(); _light(); var sb: String = pub.get("sab", "")
	if sb == "crit":
		_tick -= d; Gfx.dread(0.35 + 0.25 * sin(Time.get_ticks_msec() * 0.006))
		if _tick <= 0.0: _tick = 1.0 if left > 12.0 else 0.5; Snd.play("clock", 0.0, 1.0 + (50.0 - left) * 0.012); if randf() < 0.3: play.place.flicker(0.25)
	elif sb == "noise": _tick -= d; if _tick <= 0.0: _tick = randf_range(1.2, 3.0); Snd.play(["zap", "whisper", "knock", "laugh"].slice(0, 3).pick_random(), -12.0, randf_range(0.5, 1.8))
	for id: int in play.players:
		var p: Player = play.players[id]; if p.mine: continue
		p.tag(p.visible and (p.position.distance_to(m.position) < (3.0 if sb == "dark" else 6.5) or phase in ["wait", "meet", "verdict", "over"]), Color("ff6a70") if evil and id in mates else Color.TRANSPARENT)
	var paused: bool = play.stopped(); var free := game != null or ui.busy() or paused
	if not m.bot and DisplayServer.window_is_focused(): var want := Input.MOUSE_MODE_VISIBLE if free else Input.MOUSE_MODE_CAPTURED; if Input.mouse_mode != want: Input.mouse_mode = want
func _look() -> void:   # что можно сделать прямо здесь
	_use = {}; var m := play.me()
	if phase == "wait" and Net.is_host() and _near(Net.me(), spot("bell"), 2.4): _use = {"do": "panel", "k": "", "text": "настроить спектакль"}; return
	if phase != "play" or game: return
	var best := 2.1; var sb: String = pub.sab
	if m == null: return
	if me_alive():
		if sb: for k: String in SABS[sb][2]: if not k in pub.get("turned", []): var l := m.position.distance_to(spot(k)); if l < best: best = l; _use = {"do": "fix", "k": k, "text": "чинить: " + TaskUI.INFO["valve" if k.begins_with("valve") else k][0].to_lower()}
		if _use: return
		var bl := m.position.distance_to(spot("bell"))
		if bl < 2.0 and pub.bells > 0: best = bl; _use = {"do": "bell", "k": "", "text": "сначала спасите котёл" if sb == "crit" else "звонок заработает через %d с" % ceili(bell_cool) if bell_cool > 0.0 else "созвать собрание (осталось %d)" % pub.bells}
	for q: Dictionary in tasks:
		if q.done: continue
		if q.k == "posters":
			for x: int in q.set: var l := m.position.distance_to(at(play.place.info.posters[x]) - Vector3(0, 1.5, 0)); if l < best: best = l; _use = {"do": "poster", "k": "posters", "x": x, "text": "сорвать афишу"}
			continue
		var k: String = "stage" if q.k == "prop" and q.n == 1 else q.k; var l := m.position.distance_to(spot(k))
		if l < best + (1.4 if k == "stage" else 0.0): best = l; _use = {"do": "prop" if q.k == "prop" else "task", "k": q.k, "text": ("поставить луну" if q.n else "взять луну") if q.k == "prop" else "заклинило, чините рубильники" if sb == "stage" and q.k in STAGE else TaskUI.INFO[q.k][0].to_lower()}
func hint() -> String:
	var s: String = Settings.key("use") + "  " + _use.text if _use else ""
	if phase == "play" and me_alive() and body() and not game: s += ("      " if s else "") + Settings.key("report") + "  сообщить о находке"
	return s
func body() -> int:
	for id: int in _bodies: if play.me().position.distance_to(_bodies[id].position) < 3.0 and id != Net.me(): return id
	return 0
func victim() -> int:   # кто прямо перед глазами
	var m := play.me(); var b := 0; var w := 2.5
	if not evil or not me_alive() or phase != "play": return 0
	for id: int in pub.alive:
		if id in mates or not id in play.players: continue
		var g: Vector3 = play.players[id].position - m.position; g.y = 0.0
		if g.length() < w and (g.length() < 0.6 or g.normalized().dot(Basis(Vector3.UP, m.yaw) * Vector3.FORWARD) > 0.6): w = g.length(); b = id
	return b
func _light() -> void:   # золотые метки над моими заданиями
	var want := {}
	if phase == "play":
		for q: Dictionary in tasks:
			if q.done: continue
			if q.k == "posters":
				for x: int in q.set: want["p%d" % x] = at(play.place.info.posters[x]) + Vector3(0, 0.62, 0)
			else: var k: String = "stage" if q.k == "prop" and q.n else q.k; want[k] = spot(k) + Vector3(0, 1.75, 0)
		if pub.sab: for k: String in SABS[pub.sab][2]: if not k in pub.get("turned", []): want["!" + k] = spot(k) + Vector3(0, 2.0, 0)
		if tasks: for i in _posters.size(): _posters[i].visible = not tasks.any(func(q: Dictionary) -> bool: return q.k == "posters" and (q.n > 0 or q.done) and not i in q.set and _torn.has(i))
	for k: String in _marks.keys(): if not k in want: _marks[k].queue_free(); _marks.erase(k)
	for k: String in want:
		if not k in _marks:
			var l := Label3D.new(); l.text = "!" if k[0] == "!" else "◆"; l.font = UI.bold(900); l.font_size = 90; l.outline_size = 20; l.pixel_size = 0.0024; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.modulate = Color("ff5a5a") if k[0] == "!" else UI.GOLD; l.no_depth_test = k[0] == "!"; play.add_child(l); _marks[k] = l
		_marks[k].position = want[k] + Vector3(0, 0.05 * sin(Time.get_ticks_msec() * 0.004), 0)
var _torn := {}
func shut() -> void:   # закрыть мини-игру
	if game: game.queue_free(); game = null
func act() -> void:
	if _use.is_empty(): return
	match _use.do:
		"panel": ui.panel = true; ui.refresh()
		"bell": _bell.rpc_id(1)
		"prop": _done.rpc_id(1, "prop"); Snd.play("grab", -8.0, 1.3)
		"poster": _torn[_use.x] = true; _done.rpc_id(1, "posters", _use.x); Snd.play("whoosh", -8.0, 1.6)
		_:
			var k: String = _use.k
			if _use.do == "task" and pub.sab == "stage" and k in STAGE: Snd.play("no", -8.0); return
			_what = _use.do; _open.rpc_id(1, k); game = TaskUI.make("valve" if k.begins_with("valve") else k); ui.add_child(game); game.closed.connect(shut); game.finished.connect(func() -> void: finish(k))
func finish(k: String) -> void:
	shut()
	if _what == "fix": _fix.rpc_id(1, k)
	else: _done.rpc_id(1, k)
func sabotage(k: String) -> void: _sab.rpc_id(1, k)
func _input(e: InputEvent) -> void:
	if not on() or play.place == null or play.me() == null or play.me().bot or not e.is_pressed() or e.is_echo() or play.stopped(): return
	var esc: bool = e is InputEventKey and e.physical_keycode == KEY_ESCAPE; var done := true
	if game:
		if esc or e.is_action("use"): shut()
		else: done = false
	elif esc and ui.menu: ui.menu = false; ui.refresh()
	elif esc and ui.panel: ui.panel = false; ui.refresh()
	elif phase == "play" and ui.menu and e is InputEventKey and e.physical_keycode >= KEY_1 and e.physical_keycode <= KEY_5: sabotage(SABS.keys()[e.physical_keycode - KEY_1]); ui.menu = false; ui.refresh()
	elif e.is_action("map") and phase in ["play", "wait"]: ui.map = not ui.map
	elif phase == "play" and evil and me_alive() and e.is_action("sab"): ui.menu = not ui.menu; ui.refresh()
	elif phase == "play" and me_alive() and e.is_action("report") and body(): _report.rpc_id(1, body())
	elif phase == "play" and e.is_action("hit") and victim() and cool <= 0.0: _hit.rpc_id(1, victim())
	elif e.is_action("use") and _use and not ui.busy(): act()
	else: done = false
	if done: get_viewport().set_input_as_handled()
