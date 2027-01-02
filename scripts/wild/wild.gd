class_name Wild extends Node
# режим «ДИКАЯ ПОТАСОВКА»: физическая драка зверей. Удары, захваты, предметы и счёт решает хозяин комнаты; свой боец считает себя сам в wild_body.gd, правила шести игр в wild_rules.gd
const MODES := ["last", "team", "king", "ball", "storm", "loot"]
const MODE := {"last": ["ПОСЛЕДНИЙ ЗВЕРЬ", "Выкиньте всех с арены. Арена разваливается, три раунда"], "team": ["СТЕНКА НА СТЕНКУ", "Две команды. Очки за вылеты и за удержание кругов"], "king": ["ЦАРЬ ГОРЫ", "Стойте в круге в одиночку. Круг переезжает"], "ball": ["МЯЧ ХАОСА", "Забейте огромный мяч в чужие ворота. Мяч можно тащить"], "storm": ["ВЫЖИТЬ В БЕДСТВИИ", "Арена взбесилась. Побеждает последний на ногах"], "loot": ["СВАЛКА СОКРОВИЩ", "Тащите сокровища в свою тележку, крадите из чужой"]}
const MODS := [["", "без причуд"], ["moon", "лунное притяжение"], ["ice", "всё скользкое"], ["bang", "могучие удары"], ["fast", "все носятся"], ["big", "гигантские предметы"], ["tiny", "крошечные предметы"]]
const BOTN := ["Пыжик", "Дуралей", "Шлёпыч", "Бублик", "Кекс", "Пончик", "Фунтик", "Батон", "Тюфяк", "Рулет", "Кнопка", "Ватрушка"]
const HIT := {"punch": [1.20, 3.4, 0.9, 22.0], "kick": [1.30, 7.4, 2.8, 46.0], "shove": [1.30, 6.4, 1.1, 26.0], "trip": [0.95, 3.0, 2.4, 70.0]}   # достаёт, толкает, подкидывает, сбивает
var play: PlayHall
var pid := "wild"            # чьё место: зимний режим живёт на том же движке
var me_: WildMe
var ui: WildUI
var rules: WildRules
var phase := "off"           # off wait count go round over
var pub := {}
var opt := {"mode": 0, "map": 0, "mod": 0, "bots": 0}
var clock := 0.0
var folk := {}               # номер -> Player, боты с минусом
var bodies := {}             # номер -> WildBody: те, кого двигаем здесь
var brains := {}
var acts := {}               # номер -> [движение, время]
var holds := {}              # номер -> {t: i|p, id, mode}
var items := {}
var S := {}                  # только у хозяина
var came := {}
var words := {"again": "Ещё раз", "soon": "Скоро следующая драка"}
var _was := "off"
var _tune := ""
var _sayt := 0.0
var host_clown: Clown
func _ready() -> void:
	name = "Wild"; process_physics_priority = -10; rules = WildRules.new(); rules.g = self; me_ = WildMe.new(); me_.g = self; add_child(me_); ui = WildUI.new(); ui.g = self; play.hud.add_child(ui)
func on() -> bool: return phase != "off"
func here() -> bool: return on() and play.place != null and play.place.id == pid
func map() -> WildPlace: return play.place as WildPlace
func body(id: int) -> Player: return folk[id] if id in folk and is_instance_valid(folk[id]) else null
func who(id: int) -> String: return Net.players[id].name if id in Net.players else pub.get("names", {}).get(id, ["Кто-то"])[0]
func kind(id: int) -> String: return Net.players[id].kind if id in Net.players else pub.get("names", {}).get(id, ["", "rat"])[1]
func mode() -> String: return MODES[int(pub.get("opt", opt).mode)]
func mod() -> String: return MODS[int(pub.get("opt", opt).mod)][0]
func teams() -> bool: return mode() in ["team", "ball", "loot"]
func side(id: int) -> int: return int(pub.get("team", {}).get(id, -1))
func gravity() -> float: return 0.45 if mod() == "moon" else 1.0
func mname() -> String: return MODE[mode()][0]
func mnote() -> String: return MODE[mode()][1]
func pname() -> String: return WildPlace.NAMES[pub.map]
func needs_foe() -> bool: return mode() in ["last", "team", "ball", "loot"]
func arms() -> Array: return WildItem.ARMS[map().map]
func slip(_p: Vector3) -> bool: return slippery()
func drag(_id: int) -> float: return 1.0
func brain() -> WildBrain: return WildBrain.new()
func extra(_id: int, _w: String, _p: Player, _v: Vector3) -> void: pass
func joined(_id: int) -> void: pass
func fx(e: String, id: int, p: Vector3) -> void: WildFx.event(self, e, id, p)
func idle_text() -> String: return "Разминка. %s: выбрать игру и арену" % Settings.key("map")
func quick() -> float: return 1.32 if mod() == "fast" else 1.0
func slippery() -> bool: return mod() == "ice" or (here() and map().slick())
func scale_() -> float: return 1.45 if mod() == "big" else 0.68 if mod() == "tiny" else 1.0
func _by() -> int: var s := multiplayer.get_remote_sender_id(); return s if s else 1
func _all(m: StringName, a := []) -> void:
	for id: int in Net.here.keys(): if id in Net.players: callv("rpc_id", [id, m] + a)
func _to(id: int, m: StringName, a := []) -> void: if id > 0 and id in Net.players and id in Net.here: callv("rpc_id", [id, m] + a)
func _push() -> void: _all(&"_got", [phase, pub, clock])
func event(e: String, id := 0, p := Vector3.ZERO) -> void: _all(&"_event", [e, id, p])
# ---------- хозяин: ход игры
func opening() -> void: S = _blank(); pub = {"opt": opt, "came": came.keys(), "names": {}, "bots": [], "team": {}, "score": {}, "ts": [0, 0], "alive": [], "end": 0.0, "map": map().map}; clock = 0.0; phase = "wait"; _push()
func _blank() -> Dictionary: return {"n": S.get("n", 0), "last": {}, "f": {}, "snap": 0.0, "q": 0, "st": 0.0, "spawn": 2.0, "back": {}, "ih": {}, "vt": {}, "t0": 0.0, "round": 0, "left": 0.0, "gun": {}, "tile": {}}
func close() -> void: phase = "off"; came = {}; pub = {}; S = {}; _push()
func ready_all() -> bool: return Net.players.keys().all(func(i: int) -> bool: return i in pub.get("came", []))
func set_opt(k: String, v: int) -> void:
	if not multiplayer.is_server() or phase != "wait": return
	opt[k] = v; pub.opt = opt; if k == "map": _wipe_items(); pub.map = WildPlace.MAPS[v]
	if k == "mod": _wipe_items()
	_push()
func start() -> void:
	if not multiplayer.is_server() or phase != "wait" or not here() or not ready_all(): return
	_wipe_items(); S = _blank(); var want := int(opt.bots); var n := came.size()
	if n + want < 2 and needs_foe(): want = 3   # одному тренироваться с куклами
	want = mini(want, 12 - n); var kinds := Animal.KINDS.duplicate(); kinds.shuffle(); for id: int in came: kinds.erase(kind(id))
	var nm := BOTN.duplicate(); nm.shuffle(); pub.names = {}; pub.bots = []; for i in want: pub.names[-i - 1] = [nm[i], kinds[i % maxi(1, kinds.size())]]; pub.bots.append(-i - 1)
	var ids: Array = came.keys() + pub.bots; pub.team = {}; if teams(): _split(ids)
	pub.score = {}; for id: int in ids: pub.score[id] = 0; S.f[id] = {"ko": 0, "fall": 0, "hit": 0, "throw": 0, "coin": 0, "hold": 0.0, "task": rules.TASKS.keys().pick_random(), "got": 0, "star": false}
	pub.ts = [0, 0]; pub.erase("res"); S.round = 0; pub.round = 0; pub.wins = {}; round_()
func _split(ids: Array) -> void:   # поровну; нечётный игрок уходит туда, где меньше людей, а слабая сторона получает силу удара
	var men := ids.filter(func(i: int) -> bool: return i > 0); var dolls := ids.filter(func(i: int) -> bool: return i < 0); men.shuffle(); var c := [0, 0]
	for id: int in men + dolls: var t := 0 if c[0] < c[1] or (c[0] == c[1] and randf() < 0.5) else 1; pub.team[id] = t; c[t] += 1
	pub.boost = [1.0 + 0.18 * clampi(c[1] - c[0], 0, 3), 1.0 + 0.18 * clampi(c[0] - c[1], 0, 3)]
func round_() -> void:   # раунд с чистого листа
	S.round += 1; pub.round = S.round; _wipe_items(); S.last = {}; S.back = {}; S.tile = {}; pub.alive = pub.score.keys(); phase = "count"; S.left = 3.6; _all(&"_mend", []); _push(); rules.begin(); var i := randi() % 40
	for id: int in pub.score: _spawn(id, i); i += 1
	event("count")
func _spawn(id: int, i := -1) -> void:   # подальше от чужих
	var best := map().spot(i if i >= 0 else 0); var l: Array = map().info.spawn
	if i < 0: var bd := -1.0; for q: Array in l:
		var o := WildPlace.v(q); if o.y < map().kill + 0.3 or not _solid(o): continue
		var m := 30.0; for z: int in folk: if z != id and body(z) and z in pub.alive: m = minf(m, body(z).position.distance_to(o))
		m += randf() * 3.0; if m > bd: bd = m; best = o
	elif not _solid(best): _spawn(id); return
	if id < 0:
		_place(id, best) if true else null
	else: _to(id, &"_place", [id, best])
func _solid(o: Vector3) -> bool: return not map().get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o + Vector3(0, 0.6, 0), o - Vector3(0, 0.6, 0), 1)).is_empty()
func finish(res: Dictionary) -> void:
	phase = "over"; S.left = 40.0; res.f = S.f.duplicate(true); res.score = pub.score.duplicate(); res.ts = pub.ts.duplicate(); res.t = clock - float(S.t0); pub.res = res; for id: int in holds.keys(): let(id)
	_push(); event("over", res.get("win", [0])[0] if res.get("win", []) else 0); print("ПОТАСОВКА ", mode(), " ", pub.map, " ", JSON.stringify(res))
func again() -> void:
	if not multiplayer.is_server() or phase != "over": return
	_wipe_items(); pub.bots = []; pub.names = {}; pub.team = {}; pub.alive = []; phase = "wait"; _all(&"_mend", []); _push(); _all(&"_wake", [])
func gone(id: int) -> void:
	came.erase(id); if not on() or S.is_empty(): return
	pub.came = came.keys(); let(id); for h: int in holds.keys(): if holds[h].t == "p" and holds[h].id == id: let(h)
	pub.alive.erase(id); pub.score.erase(id); pub.team.erase(id); S.f.erase(id); S.back.erase(id); _push(); if phase == "go": rules.left()
# ---------- хозяин: предметы
func make(k: String, p: Vector3, v := Vector3.ZERO, ttl := 0.0, by := 0) -> WildItem:
	S.n += 1; var r := Basis(Vector3.UP, randf() * TAU); _new(S.n, k, Transform3D(r, p), scale_() if not k in ["chaos", "gsnow"] else 1.0); var o: WildItem = items[S.n]; o.linear_velocity = v; o.ttl = ttl; o.by = by; o.byt = clock if by else -9.0
	for id: int in Net.here: if id != 1 and id in Net.players: _item.rpc_id(id, S.n, k, o.transform, o.size)
	return o
func _new(i: int, k: String, x: Transform3D, z: float) -> void: var o := WildItem.new(); o.g = self; o.iid = i; o.k = k; o.size = z; o.transform = x; o.build(); map().add_child(o); items[i] = o
func kill(o: WildItem) -> void:
	var h := item_holder(o.iid); if h: let(h)
	items.erase(o.iid); o.queue_free(); _all(&"_lost", [o.iid])
func _wipe_items() -> void: for o: WildItem in items.values().duplicate(): if is_instance_valid(o): kill(o)
func item_holder(i: int) -> int:
	for id: int in holds: if holds[id].t == "i" and holds[id].id == i: return id
	return 0
func holder_of(id: int) -> int:
	for h: int in holds: if holds[h].t == "p" and holds[h].id == id: return h
	return 0
func _put(id: int, h: Dictionary) -> void: _all(&"_hold", [id, h])
func let(id: int, v := Vector3.ZERO) -> void:   # отпустить
	var h: Dictionary = holds.get(id, {}); if h.is_empty(): return
	_put(id, {})
	if h.t == "i" and h.id in items: var o: WildItem = items[h.id]; o.linear_velocity = v; o.sleeping = false; o.by = id if v != Vector3.ZERO else o.by; o.byt = clock
func _feed(d: float) -> void:   # свежие предметы на арене
	S.spawn -= d; if S.spawn > 0.0: return
	S.spawn = 5.5 if phase == "wait" else maxf(2.2, 6.5 - folk.size() * 0.35); var n := 0; for o: WildItem in items.values(): if not o.a().has("v") and o.k != "chaos": n += 1
	if n >= (5 if phase == "wait" else mini(16, 5 + folk.size())): return
	var l: Array = map().info.item.filter(func(q: Array) -> bool: return q[1] > map().kill + 0.5 and not items.values().any(func(o: WildItem) -> bool: return o.global_position.distance_to(WildPlace.v(q)) < 1.4)); if l.is_empty(): return
	var p := WildPlace.v(l.pick_random()); if not _solid(p - Vector3(0, 0.6, 0)): return
	make(arms().pick_random(), p + Vector3(0, 0.6, 0)); event("item", 0, p)
# ---------- хозяин: просьбы бойцов
func ask(id: int, w: String, v: Vector3) -> void: _ask.rpc_id(1, id, w, v)
@rpc("any_peer", "call_local", "reliable") func _ask(id: int, w: String, v: Vector3) -> void:
	if not multiplayer.is_server() or not here() or (id != _by() and not (id < 0 and _by() == 1)): return
	var p := body(id); if p == null or not v.is_finite(): return
	if w == "splash": event("splash", id, v); return
	if w == "out": _out(id, v); return
	if phase in ["go"] and not id in pub.alive: return
	match w:
		"punch", "kick", "shove", "trip": _strike(id, p, w, v)
		"swing", "slam": _swing(id, p, w, v)
		"grab": _grab(id, p, v)
		"drop": let(id)
		"lift": if holds.get(id, {}).get("t", "") == "p": _put(id, {"t": "p", "id": holds[id].id, "mode": "lift"}); event("lift", id, p.position)
		"throw": _throw(id, p, v)
		"squirm": _squirm(id)
		"use": _use(id, p, v)
		"fell": event("fell", id, p.position)
		_: extra(id, w, p, v)
func foe(a: int, b: int) -> bool: return a != b and b in folk and not (side(a) >= 0 and side(a) == side(b)) and (phase == "wait" or b in pub.get("alive", []))
func _strike(id: int, p: Player, w: String, v: Vector3) -> void:
	var h: Array = HIT[w]; var o := p.position + Vector3(0, 0.55, 0); v.y = 0.0; v = v.normalized(); var any := false
	for z: int in folk:
		var q := body(z); if z == id or q == null or (phase == "go" and not z in pub.alive) or S.vt.get([id, z, w], -9.0) > clock - 0.4: continue
		var e := q.position + Vector3(0, 0.55, 0) - o; if absf(e.y) > 1.1 or Vector2(e.x, e.z).length() > float(h[0]) + 0.35 or (e * Vector3(1, 0, 1)).normalized().dot(v) < 0.45 and Vector2(e.x, e.z).length() > 0.5: continue
		S.vt[[id, z, w]] = clock; var mate := not foe(id, z); knock(z, (v * 0.6 + (e * Vector3(1, 0, 1)).normalized() * 0.4).normalized() * float(h[1]) * (0.5 if mate else 1.0) + Vector3.UP * float(h[2]), 0.0 if mate else float(h[3]), w, id); any = true
		if holds.get(z, {}) and w != "punch": let(z)
	for i: int in items:
		var it: WildItem = items[i]; if item_holder(i): continue
		var e := it.global_position - o; var r := it.radius(); if Vector2(e.x, e.z).length() - r > float(h[0]) or absf(e.y) > 1.0 + r or (e * Vector3(1, 0, 1)).normalized().dot(v) < 0.3: continue
		var sp: float = {"punch": 5.0, "shove": 7.0, "kick": 10.0, "trip": 4.0}[w]; var k := clampf(14.0 / it.mass, 0.15, 1.0); if S.ih.get([id, i], -9.0) > clock - 0.3: continue
		S.ih[[id, i]] = clock; it.sleeping = false; it.linear_velocity += (v * sp + Vector3.UP * (2.4 if w != "trip" else 0.8)) * k; it.by = id; it.byt = clock; any = true; event("bonk_" + String(it.a().snd), id, it.global_position)
	if any and id in S.f: S.f[id].hit += 1
func _swing(id: int, p: Player, _w: String, v: Vector3) -> void:   # предметом наотмашь
	var h: Dictionary = holds.get(id, {}); if h.get("t", "") != "i" or not h.id in items: return
	var it: WildItem = items[h.id]; var a := it.a(); var o := p.position + Vector3(0, 0.6, 0); v.y = 0.0; v = v.normalized(); var hit := false; var r: float = float(a.get("r", 1.6)) * (0.6 + 0.4 * it.size)
	for z: int in folk:
		var q := body(z); if z == id or q == null or (phase == "go" and not z in pub.alive): continue
		var e := q.position + Vector3(0, 0.55, 0) - o; if absf(e.y) > 1.3 or Vector2(e.x, e.z).length() > r + 0.3 or (e * Vector3(1, 0, 1)).normalized().dot(v) < 0.1: continue
		var k: float = float(a.hit) * (0.75 + 0.25 * it.size); var mate := not foe(id, z); knock(z, ((v + (e * Vector3(1, 0, 1)).normalized()).normalized() * (3.6 + 2.6 * k) + Vector3.UP * (1.0 + 1.3 * k)) * (0.5 if mate else 1.0), 0.0 if mate else 32.0 * k, "item_" + String(a.snd), id); hit = true
	for i: int in items:
		var o2: WildItem = items[i]; if i == it.iid or item_holder(i): continue
		var e := o2.global_position - o; if Vector2(e.x, e.z).length() - o2.radius() > r or absf(e.y) > 1.4 or (e * Vector3(1, 0, 1)).normalized().dot(v) < 0.1: continue
		o2.sleeping = false; o2.linear_velocity += (v * 11.0 * float(a.hit) + Vector3.UP * 3.5) * clampf(14.0 / o2.mass, 0.15, 1.1); o2.by = id; o2.byt = clock; hit = true; event("bonk_" + String(o2.a().snd), id, o2.global_position)
	if hit: S.f.get(id, {"hit": 0}).hit += 1; it.set_meta("wear", int(it.get_meta("wear", 0)) + 1); if int(it.get_meta("wear")) >= 9: event("snap_" + String(a.snd), id, it.global_position); kill(it)
func knock(z: int, v: Vector3, b: float, kd: String, by: int) -> void:   # удар дошёл: всем показать, жертва полетит сама
	var k := 1.45 if mod() == "bang" else 1.0; if by and side(by) >= 0 and pub.has("boost"): k *= float(pub.boost[side(by)])
	if by: S.last[z] = [by, clock]
	_all(&"_knock", [z, v * k, b * k, kd, by])
	if b * k >= 45.0 and by and by in S.f: rules.did(by, "floor")
func _grab(id: int, p: Player, v: Vector3) -> void:
	if holds.get(id, {}) or holder_of(id): return
	var o := p.position + Vector3(0, 0.5, 0); v.y = 0.0; v = v.normalized(); var best := 9.0; var h := {}
	for z: int in folk:
		var q := body(z); if z == id or q == null or holder_of(z) or (phase == "go" and not z in pub.alive) or (holds.get(z, {}).get("t", "") == "p"): continue
		var e := q.position + Vector3(0, 0.5, 0) - o; var l := e.length(); if l > 1.55 or (e.normalized().dot(v) < 0.3 and l > 0.6): continue
		if l < best: best = l; h = {"t": "p", "id": z, "mode": "hold"}
	for i: int in items:
		var it: WildItem = items[i]; if item_holder(i) or it.a().has("no"): continue
		var e := it.global_position - o; var l := maxf(0.0, e.length() - it.radius()); if l > 1.25 or (e.normalized().dot(v) < 0.1 and l > 0.5): continue
		if l - 0.15 < best: best = l; h = {"t": "i", "id": i, "mode": "hold"}
	if h.is_empty(): _to(id, &"_nope", []); return
	if h.t == "p" and side(id) >= 0 and side(id) == side(h.id): h.mate = true
	if h.t == "i": var it: WildItem = items[h.id]; it.by = id; it.byt = clock; if it.k == "bomb" and it.fuse < 0.0: it.fuse = 4.2; event("fuse", id, it.global_position)
	if h.t == "p" and h.id in S.f: S.last[h.id] = [id, clock]
	S.f.get(id, {})["sq"] = 0; _put(id, h); event("grab", id, p.position)
func _throw(id: int, p: Player, v: Vector3) -> void:
	var h: Dictionary = holds.get(id, {}); if h.is_empty(): return
	var k := 1.3 if mod() == "bang" else 1.0
	if h.t == "i":
		if not h.id in items: _put(id, {}); return
		var it: WildItem = items[h.id]; var sp := clampf(14.0 - it.mass * 0.16, 5.5, 13.0) * k; var o := p.position + Vector3(0, 0.95 if not it.a().get("big", false) else 1.4, 0) + Vector3(v.x, 0, v.z).normalized() * 0.55; let(id, v * sp + Vector3.UP * (0.2 if it.a().get("big", false) else 1.5) + p.velocity * 0.4); it.global_position = o; it.angular_velocity = Basis(Vector3.UP, p.yaw) * Vector3(-6, 0, 0); it.set_meta("thrown", true)
	else: var z: int = h.id; _put(id, {}); knock(z, Vector3(v.x, 0, v.z).normalized() * (9.0 if h.mode == "lift" else 6.5) * k + Vector3.UP * (4.4 + v.y * 2.0), 100.0, "throw", id)
	if id in S.f: S.f[id].throw += 1
	event("toss", id, p.position); rules.did(id, "toss")
func _squirm(id: int) -> void:   # вырывается: шесть рывков, у слабого держателя меньше
	var h := holder_of(id); if h == 0: return
	S.sq = S.get("sq", {}); S.sq[id] = int(S.sq.get(id, 0)) + 1; event("squirm", id, body(id).position)
	if S.sq[id] >= (7 if holds[h].mode == "hold" else 9): S.sq[id] = 0; let(h); knock(h, (body(h).position - body(id).position) * Vector3(4, 0, 4), 20.0, "shove", id); rules.did(id, "free")
func _use(id: int, p: Player, v: Vector3) -> void:   # пушка на борту или чужая тележка
	var l: Array = map().info.gun
	for i in l.size():
		var o := WildPlace.v(l[i]); if o.distance_to(p.position + Vector3(0, 0.4, 0)) > 1.5 or S.gun.get(i, -99.0) > clock - 6.0: continue
		S.gun[i] = clock; event("gun", i, o); for z: int in folk: var q := body(z); if q and z != id and q.position.distance_to(o) < 2.7 and (phase == "wait" or z in pub.alive): var e := (q.position - o) * Vector3(1, 0, 1); knock(z, e.normalized() * 9.5 + Vector3.UP * 5.0, 80.0, "blast", id)
		return
	if mode() == "loot" and phase == "go": rules.steal(id, p)
	elif holds.get(id, {}).is_empty(): _grab(id, p, v)
func boom(o: Vector3, by: int, r := 3.3, conf := false) -> void:
	event("conf" if conf else "boom", by, o)
	for z: int in folk:
		var q := body(z); if q == null or (phase == "go" and not z in pub.alive): continue
		var e := q.position + Vector3(0, 0.5, 0) - o; var l := e.length(); if l > r: continue
		var k := 1.0 - l / r * 0.6; if by and z != by and not foe(by, z): k *= 0.4
		knock(z, (e * Vector3(1, 0, 1)).normalized() * 9.5 * k + Vector3.UP * 5.5 * k, 110.0 * k, "blast", by if z != by else 0)
	for it: WildItem in items.values(): var e := it.global_position - o; if e.length() < r + 0.6 and not item_holder(it.iid): it.sleeping = false; it.linear_velocity += (e.normalized() * 9.0 + Vector3.UP * 4.0) * clampf(16.0 / it.mass, 0.2, 1.2); if it.k in ["bomb"] and it.fuse < 0.0: it.fuse = 0.35
	for i in map().tiles.size(): if map().tiles[i].x.origin.distance_to(o) < 1.7: tile(i)
func tile(i: int, ever := false) -> void: if map().tiles[i].st < 0.0 or ever: _all(&"_tile", [i, ever])
var _step := {}
func trod(i: int) -> void:   # тяжёлый топот: лёд и гнилые доски держат недолго
	if map().map in ["ice", "manor", "pier", "peak"]: _load.rpc_id(1, i)
@rpc("any_peer", "call_local", "unreliable") func _load(i: int) -> void:
	if not multiplayer.is_server() or not here() or i < 0 or i >= map().tiles.size(): return
	S.tile[i] = float(S.tile.get(i, 0.0)) + 1.0
func _out(id: int, v: Vector3) -> void:   # вылетел за край
	if phase == "count" and id in pub.alive: _spawn(id); return   # свалился на отсчёте: на место, иначе весь раунд смотрел бы со стороны
	if phase != "go" or not id in pub.alive or id in S.back: return
	let(id); var h := holder_of(id); if h: let(h)
	var l: Array = S.last.get(id, [0, -99.0]); var by: int = l[0] if clock - float(l[1]) < 7.0 and l[0] in pub.score else 0; if by == id: by = 0
	if id in S.f: S.f[id].fall += 1
	if by and by in S.f: S.f[by].ko += 1; rules.did(by, "ko")
	S.last.erase(id); event("out", id, v); _all(&"_koed", [id, by]); rules.out(id, by); _push()
# ---------- хозяин: каждый шаг
func _physics_process(d: float) -> void:
	if not here(): return
	clock += d; map().turn(clock, d); for id: int in acts: acts[id][1] += d
	if not multiplayer.is_server() or S.is_empty(): return
	S.st -= d; if S.st <= 0.0: S.st = 1.0; for id: int in Net.here: if id != 1 and id in Net.players: _time.rpc_id(id, clock)
	S.snap -= d; if S.snap <= 0.0: S.snap = 0.066; _send()
	if phase == "count":
		S.left -= d
		if S.left <= 0.0:
			phase = "go"; if S.round == 1: S.t0 = clock
			_push(); event("go"); rules.live()
	if phase in ["wait", "go"]: _feed(d)
	if phase == "go": rules.tick(d)
	elif phase == "round":
		S.left -= d; if S.left <= 0.0: round_()
	elif phase == "over": S.left -= d; if S.left <= 0.0: again()
	for i: int in S.tile.keys(): S.tile[i] = float(S.tile[i]) - d * 20.0; if S.tile[i] > 230.0: S.tile.erase(i); tile(i)
	for i: int in S.tile.keys(): if S.tile[i] <= 0.0: S.tile.erase(i)
	for id: int in S.back.keys(): S.back[id] -= d; if S.back[id] <= 0.0: S.back.erase(id); _spawn(id)
	for o: Variant in items.values(): if is_instance_valid(o): _tend(o, d)   # взрыв одного мог убрать соседей
func _tend(o: WildItem, d: float) -> void:
	if o.ttl > 0.0: o.ttl -= d; if o.ttl <= 0.0: event("puff", 0, o.global_position); kill(o); return
	if o.fuse > 0.0: o.fuse -= d; if o.fuse <= 0.0: var p := o.global_position; var by := o.by; kill(o); boom(p, by); return
	var hold := item_holder(o.iid); if hold: return
	if o.global_position.y < map().kill - 0.6: rules.sunk(o); return
	var v := o.linear_velocity; var sp := v.length(); if sp > 28.0: o.linear_velocity = v * 28.0 / sp
	var f := map().flow(o.global_position - Vector3(0, o.radius(), 0)); if f != Vector3.ZERO: o.sleeping = false; o.linear_velocity.x = move_toward(v.x, f.x, 14.0 * d)
	if map().roll != Vector2.ZERO and o.age > 1.0: o.apply_central_force(Vector3(-map().roll.y, 0, map().roll.x) * o.mass * 14.0); if absf(map().roll.x) > 0.02: o.sleeping = false
	if sp < 3.0 and o._was.length() < 3.0: return
	if o._was.length() > sp: v = o._was
	var th: bool = o.get_meta("thrown", false)
	for z: int in folk:
		var q := body(z); if q == null or (phase == "go" and not z in pub.alive) or (z == o.by and clock - o.byt < 0.45) or S.ih.get([z, o.iid], -9.0) > clock - 0.7: continue
		var c := q.position + Vector3(0, clampf(o.global_position.y - q.position.y, 0.2, 0.95), 0); var e := c - o.nearest(c); if e.length() > (o.radius() if o.round_() else 0.12) + 0.42 or v.dot(e) < 0.0: continue
		var rel := (v - q.velocity).dot(e.normalized()); if rel < 2.6: continue
		S.ih[[z, o.iid]] = clock; if o.a().has("boom") and th: _burst(o); return
		var hit: float = o.a().hit; var by := o.by if clock - o.byt < 4.0 else 0; var mate := by != 0 and not foe(by, z); var b := (12.0 + o.mass * rel * 0.17) * hit
		knock(z, (v * Vector3(1, 0, 1)).normalized() * clampf((2.0 + o.mass * rel * 0.022) * hit, 1.5, 10.0) + Vector3.UP * clampf(1.0 + b * 0.03, 1.0, 4.0), b * (0.3 if mate else 1.0), "item_" + String(o.a().snd), by); if by: rules.did(by, "throwhit")
		if o.k == "gsnow": o.linear_velocity = v
		elif o.k != "chaos": o.linear_velocity = v * 0.35
		if o.a().has("one"): event("puff", 0, o.global_position); kill(o); return
	if th and o.k == "gift" and clock - o.byt > 0.25 and o.get_contact_count() > 0: _burst(o)
	if th and clock - o.byt > 2.0: o.set_meta("thrown", false)
func _burst(o: WildItem) -> void: var p := o.global_position; var by := o.by; var c := o.k == "gift"; kill(o); boom(p, by, 2.9 if c else 3.3, c)
func _send() -> void:
	if Net.players.size() < 2: return
	var b := StreamPeerBuffer.new(); S.q = int(S.q) + 1
	for o: WildItem in items.values():
		if item_holder(o.iid) or (o.sleeping and (o.iid + int(S.q)) % 15 != 0): continue
		var p := o.global_position; var q := o.global_basis.orthonormalized().get_rotation_quaternion(); b.put_u16(o.iid); for v: float in [p.x, p.y, p.z]: b.put_16(clampi(roundi(v * 320.0), -32767, 32767))
		for v: float in [q.x, q.y, q.z, q.w]: b.put_16(roundi(v * 32767.0))
	if b.get_size(): for id: int in Net.here: if id != 1 and id in Net.players: _snap.rpc_id(id, b.data_array)
@rpc("authority", "call_remote", "unreliable_ordered", 2) func _snap(a: PackedByteArray) -> void:
	if not here(): return
	var b := StreamPeerBuffer.new(); b.data_array = a
	while b.get_available_bytes() >= 16:
		var o: WildItem = items.get(b.get_u16()); var p := Vector3(b.get_16(), b.get_16(), b.get_16()) / 320.0; var q := Quaternion(b.get_16(), b.get_16(), b.get_16(), b.get_16()); if is_instance_valid(o): o.snap(Transform3D(Basis((q / 32767.0).normalized()), p))
# ---------- у всех
@rpc("authority", "call_local", "reliable") func _got(ph: String, p: Dictionary, c: float) -> void:
	phase = ph; pub = p; if not multiplayer.is_server(): clock = c if absf(c - clock) > 0.25 else clock
	if here() and p.has("map") and p.map != map().map: _swap(p.map)
	if here(): _crew()
	if here() and ph != _was: _was = ph; _enter(ph)
	ui.refresh()
func _swap(m: String) -> void:   # другая арена на том же месте
	ui.blink(); items = {}; holds = {}; map().build(m); map().bed(); _clown(); for b: WildBody in bodies.values(): b.fresh(); home(b)
	_music("m_w_" + m)
@rpc("authority", "call_local", "unreliable") func _time(c: float) -> void: if not multiplayer.is_server(): clock = c if absf(c - clock) > 0.25 else lerpf(clock, c, 0.3)
@rpc("authority", "call_local", "reliable") func _item(i: int, k: String, x: Transform3D, z: float) -> void: if here() and not i in items: _new(i, k, x, z)
@rpc("authority", "call_local", "reliable") func _lost(i: int) -> void:
	if multiplayer.is_server() or not i in items: return
	var o: Variant = items[i]; items.erase(i)
	if is_instance_valid(o): o.queue_free()
@rpc("authority", "call_local", "reliable") func _hold(id: int, h: Dictionary) -> void:
	var was: Dictionary = holds.get(id, {})
	if h.is_empty(): holds.erase(id)
	else: holds[id] = h
	if was.get("t", "") == "i" and (h.is_empty() or h.t != "i" or h.id != was.id): var o: WildItem = items.get(was.id); if is_instance_valid(o): o.collision_layer = 32; o.collision_mask = 1 | 2 | 32; o.freeze = not multiplayer.is_server(); o._to = o.global_transform
	if was.get("t", "") == "p" and (h.is_empty() or h.t != "p" or h.id != was.id) and was.id in bodies: bodies[was.id].held_by(0, "")
	if h.get("t", "") == "i": var o: WildItem = items.get(h.id); if is_instance_valid(o): o.collision_layer = 0; o.collision_mask = 0; o.freeze = true
	if h.get("t", "") == "p" and h.id in bodies: bodies[h.id].held_by(id, h.mode); if h.id == Net.me(): ui.say("Вас схватили! %s: вырываться" % Settings.key("jump"), UI.GOLD, 2.0)
	if id in bodies and h.is_empty(): bodies[id].grab = false
	if h.get("t", "") == "p" or was.get("t", "") == "p":   # держащий и ноша не толкаются
		var z := body(h.get("id", was.get("id", 0))); var q := body(id); if z and q: if h.get("t", "") == "p": q.add_collision_exception_with(z); z.add_collision_exception_with(q)
		else: q.remove_collision_exception_with(z); z.remove_collision_exception_with(q)
@rpc("authority", "call_local", "reliable") func _knock(z: int, v: Vector3, b: float, kd: String, by: int) -> void:
	if not here(): return
	if z in bodies: bodies[z].hit(v, b, kd, by)
	WildFx.hit(self, z, v, b, kd, by)
@rpc("authority", "call_local", "reliable") func _place(id: int, o: Vector3) -> void:
	if not here() or not id in bodies: return
	var b: WildBody = bodies[id]; b.fresh(); var c := map().hills[0] if map().hills else Vector3.ZERO; var e := c - o; b.p.place(o + Vector3(0, 0.15, 0), atan2(-e.x, -e.z)); b.p.velocity = Vector3.ZERO; if id == Net.me(): ui.blink(0.35)
@rpc("authority", "call_local", "reliable") func _wake() -> void:   # после итогов все снова на арене
	for id: int in bodies: bodies[id].fresh(); home(bodies[id])
@rpc("authority", "call_local", "reliable") func _mend() -> void: if here(): map().mend()
@rpc("authority", "call_local", "reliable") func _tile(i: int, ever: bool) -> void: if here(): map().drop(i, ever)
@rpc("authority", "call_local", "reliable") func _chand(i: int) -> void: if here(): map().fall(i)
@rpc("authority", "call_local", "unreliable_ordered") func _level(r: float, h: float) -> void: if here(): map().rise = r; map().heat = h
@rpc("authority", "call_local", "reliable") func _nope() -> void: if Net.me() in bodies: bodies[Net.me()].say("shove", 0.3)
@rpc("authority", "call_local", "reliable") func _koed(id: int, by: int) -> void: if here(): ui.feed(id, by)
@rpc("authority", "call_local", "reliable") func _event(e: String, id: int, p: Vector3) -> void: if here(): fx(e, id, p)
@rpc("any_peer", "call_local", "reliable") func _act(id: int, a: String) -> void: if id == _by() or _by() == 1: acts[id] = [a, 0.0]; if here() and not id in bodies: WildFx.act(self, id, a)
func tell_act(id: int, a: String) -> void: _act.rpc(id, a)
@rpc("any_peer", "call_local", "unreliable") func _boing(i: int) -> void: if here() and i >= 0 and i < map().springs.size(): map().springs[i].set_meta("u", 1.0); Snd.at("o_boing", map().springs[i], -2.0, randf_range(0.95, 1.08))
func boing(i: int) -> void: _boing.rpc(i)
func tired(id: int) -> void: if id == Net.me(): ui.puffed()
func sound(p: Node3D, n: String, db := 0.0, pitch := 1.0) -> void: if is_instance_valid(p): Snd.at(n, p, db, pitch)
func sound_at(n: String, p: Vector3, db := 0.0, pitch := 1.0) -> void: if multiplayer.is_server(): _snd.rpc(n, p, db, pitch)
@rpc("authority", "call_local", "unreliable") func _snd(n: String, p: Vector3, db: float, pitch: float) -> void: if here(): WildFx.at(self, n, p, db, pitch)
func home(b: WildBody) -> void: b.p.pin = Callable(); b.p.place(map().spot(absi(b.id) + randi() % 20) + Vector3(0, 0.2, 0), b.p.yaw); b.p.velocity = Vector3.ZERO; b.gone = 0.0; b.inv = 1.0; b.fly = false; b.down = 0.0; b.bal = 100.0; b.say(""); if b.id == Net.me(): ui.blink(0.3)
func arrived() -> void:
	folk = {}; bodies = {}; brains = {}; acts = {}; holds = {}; items = {}; _tune = ""; _was = "off"; if pub.has("map") and pub.map != map().map: map().build(pub.map)
	map().bed(); _clown(); _crew(); _came.rpc_id(1); if on(): _was = phase; _enter(phase)
	ui.refresh(true)
@rpc("any_peer", "call_local", "reliable") func _came() -> void:
	var id := _by(); came[id] = true; if not on() or S.is_empty(): return
	pub.came = came.keys(); if phase != "wait": pub.late = pub.get("late", []) + [id]
	_push(); for i: int in items: if id != 1: _item.rpc_id(id, i, items[i].k, items[i].transform, items[i].size)
	for h: int in holds: if id != 1: _hold.rpc_id(id, h, holds[h])
	joined(id)
func _clown() -> void: host_clown = Clown.new(); map().add_child(host_clown); host_clown.scale = Vector3.ONE * 1.7; host_clown.position = Vector3(0, 5.5, -13.0 if map().map != "fair" else -14.5)
func _crew() -> void:   # свои, чужие и куклы
	for id: int in play.players: if not id in folk: folk[id] = play.players[id]; _dress(id)
	for id: int in folk.keys():
		if not is_instance_valid(folk[id]) or (id > 0 and not id in play.players): folk.erase(id); _drop_body(id)
		elif id < 0 and not id in pub.get("bots", []): folk[id].queue_free(); folk.erase(id); _drop_body(id)
	for id: int in pub.get("bots", []):
		if id in folk: continue
		var b := Player.make(id, pub.names[id][1], pub.names[id][0]); b.puppet = true; b.name = "Wbot%d" % -id; b.position = map().spot(-id); play.add_child(b); folk[id] = b; _dress(id)
	for id: int in folk: var q := body(id); var out: bool = phase in ["go", "count", "round", "over"] and not id in pub.get("alive", []); q.visible = not out; q.collision_layer = 0 if out else 2; q.tag(true, WildUI.TEAM[side(id)] if side(id) >= 0 else Color.TRANSPARENT)
func _drop_body(id: int) -> void:
	if id in bodies: bodies[id].queue_free(); bodies.erase(id)
	if id in brains: brains[id].queue_free(); brains.erase(id)
	acts.erase(id); holds.erase(id)
func _dress(id: int) -> void:
	var q := body(id); if q == null: return
	q.body.extra = func(b: Array) -> Vector3: return WildPose.apply(self, q, id, b)
	if q.sim or q.mine:
		var b := WildBody.new(); b.g = self; b.id = id; b.p = q; b.name = "B%d" % id; b.process_physics_priority = -5; add_child(b); bodies[id] = b; q.platform_floor_layers = 0; q.low = -90.0; q.collision_mask = 1 | 2 | 8 | 32; q.floor_max_angle = deg_to_rad(52); q.pace = WildBody.PACE; q.deep = 1.0; q.floor_kind = map().sole
		if q.mine: q.lock_first = false; q.first = false; q._zoom = 4.6; q._dist = 4.6
		if id < 0 and multiplayer.is_server(): var w := brain(); w.g = self; w.b = b; add_child(w); brains[id] = w
func leave() -> void:
	for id: int in folk:
		if not is_instance_valid(folk[id]): continue
		var p: Player = folk[id]; if id < 0: p.queue_free(); continue
		p.away = false; p.pin = Callable(); p.body.extra = Callable(); p.body.skel.transform = Transform3D(); p.visible = true; p.collision_layer = 2; p.pose = ""; p.rate = 1.0; p.grip = 1.0; p.weigh = 1.0; p.leap = 6.0; p.lean = 0.0; p.pace = Vector2(Player.WALK, Player.RUN); p.push = Vector3.ZERO; p.stun = 0.0; p.low = -8.0; p.collision_mask = 9 if p.mine else 0; p.platform_floor_layers = 0xFFFFFFFF; p.tag(true)
		for o: Player in folk.values(): if is_instance_valid(o) and o != p: p.remove_collision_exception_with(o)
	for b: Node in bodies.values() + brains.values(): if is_instance_valid(b): b.queue_free()
	folk = {}; bodies = {}; brains = {}; acts = {}; holds = {}; items = {}; _was = "off"; _tune = ""; host_clown = null; me_.free_()
func _enter(ph: String) -> void:
	ui.phase_(ph); var m := map(); m.wipe(); m.extras(mode() if ph in ["count", "go", "round"] else "")
	if ph == "wait": _music("m_w_" + m.map); say("w_intro")
	elif ph == "count": _music("m_w_" + m.map)
	elif ph == "over": _music("m_wwin"); var win: Array = pub.res.get("win", []); for id: int in bodies: if id in win: bodies[id].say("win", 30.0)
func say(n: String) -> void: if n in Snd.lines and _sayt <= 0.0: _sayt = 5.0; play.speak(n, "talk", 1.0 if Snd.lines[n].kind == "evil" else 0.0)
func hurry() -> void: _music("m_wfin")
func _music(n: String) -> void: if n != _tune: _tune = n; Snd.music(n, -13.0, 1.5)
func _process(d: float) -> void:
	if not here(): return
	_sayt = maxf(0.0, _sayt - d); WildFx.frame(self, d)
	for id: int in play.players: if not id in folk: _crew(); break
@rpc("authority", "call_local", "reliable") func _task(k: String, n: int, ok: bool) -> void: ui.task = [k, n, ok]
