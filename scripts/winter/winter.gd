class_name Winter extends Wild
# режим «НОВОГОДНИЙ ПЕРЕПОЛОХ»: деревня, где все гуляют вместе, и шесть забав из неё. Тела, удары, предметы и сеть те же, что в «Потасовке»; здесь снежки, ракеты, стенки, коробы и праздник
const GAMES := ["snow", "fire", "gift", "tree", "peak", "sled"]
const GAME := {"snow": ["СНЕЖНАЯ БИТВА", "Лепите снежки, стройте стенки, превращайте друзей в снеговиков"], "fire": ["ВОЙНА ФЕЙЕРВЕРКОВ", "Ракеты, петарды и салюты. Праздник, но в упор"], "gift": ["ОГРАБЛЕНИЕ С ПОДАРКАМИ", "Две команды. Тащите подарки к себе, крадите чужие"], "tree": ["ЁЛОЧНЫЙ ХАОС", "Ищите игрушки и вешайте на большую ёлку. Мешать другим разрешено"], "peak": ["ЛЕДЯНАЯ ГОРА", "Лёд ломается, сверху летят глыбы. Остаётся один"], "sled": ["САННЫЕ ГОНКИ", "Сани, трамплины, трюки и три зимние трассы"]}
const WHERE := {"snow": ["fort", "roofs", "pier"], "fire": ["roofs", "fort", "pier"], "gift": ["fort", "pier", "roofs"], "tree": ["village"], "peak": ["peak"], "sled": ["frost", "yule", "glacier"]}
const BASE := {"gift": "loot", "peak": "last"}   # эти две забавы живут по правилам «Потасовки»
const PERK := {"snow": ["icy", "huge", "triple", "trap"], "fire": ["rk2", "rk3", "rk4", "pet", "salvo", "fount"], "gift": ["icy", "huge", "trap"], "tree": ["icy", "huge", "trap"], "peak": ["icy", "huge", "triple"], "sled": []}
const PNAME := {"icy": ["ледяные снежки", 4], "huge": ["огромный снежок", 1], "triple": ["веер снежков", 3], "trap": ["ловушка", 2], "rk2": ["самонаводящаяся ракета", 2], "rk3": ["прыгучая ракета", 2], "rk4": ["громадная ракета", 1], "pet": ["петарды", 3], "salvo": ["короб с салютом", 1], "fount": ["фонтан искр", 1]}
const FULL := 10
var shots := Shots.new()
var cold := {}               # номер -> 0..100: насколько замёрз или обгорел
var bag := {}                # мой запас: снег, особое, сколько его
var men := {}                # снеговики в деревне: место -> сколько слеплено
var traps := {}              # номер -> [куда, чья, модель]
var keep := {}               # звёзды, пока все уехали кататься на санях
var stars := {}              # звёзды вечера: у всех
var _busy := false
var _zone := ""
func _ready() -> void:
	name = "Winter"; pid = "winter"; process_physics_priority = -10; words = {"again": "В деревню", "soon": "Скоро все вернутся в деревню"}; opt = {"mode": 0, "map": 0, "mod": 0, "bots": 0, "side": 0}
	rules = WinterRules.new(); rules.g = self; me_ = WinterMe.new(); me_.g = self; add_child(me_); ui = WinterUI.new(); ui.g = self; play.hud.add_child(ui); shots.g = self; add_child(shots)
func land() -> WinterPlace: return play.place as WinterPlace
func game() -> String: return GAMES[int(pub.get("opt", opt).mode)]
func mode() -> String: return BASE.get(game(), game())
func mod() -> String: return ""
func teams() -> bool: return game() == "gift" or (int(pub.get("opt", opt).get("side", 0)) == 1 and game() in ["snow", "fire", "tree"])
func mname() -> String: return GAME[game()][0]
func mnote() -> String: return GAME[game()][1]
func pname() -> String: return WinterPlace.TITLE.get(pub.map, "")
func needs_foe() -> bool: return true
func arms() -> Array: return ["roll", "gift", "fish", "beach"] if phase != "wait" else ["roll", "beach", "gift"]
func slip(p: Vector3) -> bool: return land().slick() or land().on_rink(p)
func drag(id: int) -> float: return 1.0 - 0.0035 * float(cold.get(id, 0.0)) * float(game() == "snow") - (0.35 if float(S.get("slow", {}).get(id, 0.0)) > clock or _slow > clock and id == Net.me() else 0.0)
func brain() -> WildBrain: return WinterBrain.new()
func idle_text() -> String: return "%s: доска забав. Гуляйте, катайтесь, кидайтесь снегом" % Settings.key("map")
func armed() -> bool: return phase in ["wait", "go"]
var _slow := 0.0
# ---------- хозяин: вечер
func opening() -> void: super(); pub.map = "village"; pub.men = {}; pub.stars = keep; keep = {}; _fresh(); _push()
func _fresh() -> void: S.merge({"snow": {}, "perk": {}, "cool": {}, "box": {}, "traps": {}, "slow": {}, "cold": {}, "hurt": {}, "safe": {}, "walls": {}, "wn": 0, "sn": S.get("sn", 0)}, true); _all(&"_clean", [])
func set_opt(k: String, v: int) -> void:
	if not multiplayer.is_server() or phase != "wait" or _busy: return
	opt[k] = v; if k == "mode": opt.map = 0
	pub.opt = opt; _push()
func start() -> void:   # сначала все переезжают на карту забавы, потом свисток
	if not multiplayer.is_server() or phase != "wait" or _busy or not here() or not ready_all(): return
	if game() == "sled": keep = pub.stars.duplicate(); play.race.sled(WHERE.sled[int(opt.map)]); return
	_busy = true; _wipe_items(); _all(&"_clean", []); pub.map = WHERE[game()][int(opt.map)]; _push(); for i in 4: await get_tree().physics_frame
	_busy = false; if not here() or phase != "wait": return
	super()
func round_() -> void: _fresh(); super()
func again() -> void:
	if phase == "over": pub.map = "village"; pub.men = {}; _fresh()
	super()
func finish(res: Dictionary) -> void:
	for id: int in res.get("win", []): if id > 0: pub.stars[id] = int(pub.stars.get(id, 0)) + 1
	super(res)
func gone(id: int) -> void: super(id); if pub.has("stars"): pub.stars.erase(id)
func _feed(d: float) -> void: if phase == "wait" or game() == "peak": super(d)
func joined(id: int) -> void:
	if id == 1: return
	for n: String in land().walls: _wall.rpc_id(id, n, land().walls[n].n.position, land().walls[n].n.rotation.y, land().walls[n].hp)
	for n: String in range(land().info.wall.size()).map(func(i: int) -> String: return "w%d" % i): if not n in land().walls: _crack.rpc_id(id, n, 0)
	for i: int in S.traps: _trap.rpc_id(id, i, S.traps[i][0], S.traps[i][1])
	for k: String in pub.get("hung", []): _hang.rpc_id(id, k, land().hung.size())
# ---------- хозяин: просьбы
func own(id: int) -> int: return int(S.snow.get(id, 5))
func _tell(id: int) -> void: var k: Array = S.perk.get(id, ["", 0]); _to(id, &"_bag", [own(id), k[0], k[1]])
func extra(id: int, w: String, p: Player, v: Vector3) -> void:
	if S.is_empty() or not S.has("snow") or id in S.back or not armed(): return
	match w:
		"ball": _fire(id, p, v)
		"perk": _special(id, p, v)
		"mold": if land().sole(p.position) == "o_snow": S.snow[id] = mini(FULL, own(id) + 3); _tell(id); event("mold", id, p.position)
		"wall": _build(id, p, v)
		"spot": _spot(id, p, int(v.x))
func from(p: Player, v: Vector3) -> Vector3:   # откуда вылетает: не сквозь стену, у которой стоим
	var a := p.position + Vector3(0, 0.92, 0); var b := a + (v * Vector3(1, 0.4, 1)).normalized() * 0.55; var h := shots.ray(a, b); return a if h else b
func shoot(k: String, id: int, p: Vector3, v: Vector3, tgt := 0) -> void: S.sn = int(S.sn) + 1; _all(&"_shot", [S.sn, k, p, v, id, tgt])
func _fire(id: int, p: Player, v: Vector3) -> void:   # длина v: насколько замахнулись
	var c := clampf(v.length(), 0.0, 1.0); if c < 0.05 or float(S.cool.get(id, -9.0)) > clock: return
	v = v.normalized(); var o := from(p, v)
	if game() == "fire" and phase == "go":
		var n := own(id); if n <= 0: return
		S.snow[id] = n - 1; S.cool[id] = clock + 0.32; shoot("rk1", id, o, v * float(Shots.ALL.rk1.sp)); _tell(id); return
	if own(id) <= 0: _tell(id); return
	var k := "hard" if c > 0.85 else "snow"; S.snow[id] = own(id) - 1; S.cool[id] = clock + 0.26; shoot(k, id, o, v * float(Shots.ALL[k].sp) * (0.75 + 0.25 * c)); _tell(id); event("fling", id, o)
func _special(id: int, p: Player, v: Vector3) -> void:
	var q: Array = S.perk.get(id, ["", 0]); if q[1] <= 0 or v.length() < 0.05 or float(S.cool.get(id, -9.0)) > clock: return
	v = v.normalized(); var o := from(p, v); S.cool[id] = clock + 0.4; var k: String = q[0]; var g_: Vector3 = p.position + Basis(Vector3.UP, p.yaw) * Vector3(0, 0.6, -1.0); var h := shots.ray(g_, g_ - Vector3(0, 1.4, 0))
	match k:
		"triple": for a: float in [-0.13, 0.0, 0.13]: shoot("hard", id, o, v.rotated(Vector3.UP, a) * float(Shots.ALL.hard.sp) * 0.85)
		"trap", "salvo", "fount":
			if h.is_empty() or h.normal.y < 0.7 or h.collider.has_meta("mv"): return
			if k == "trap": S.sn = int(S.sn) + 1; S.traps[S.sn] = [h.position, id]; _all(&"_trap", [S.sn, h.position, id])
			else: _device(k, id, h.position)
		"rk2": shoot(k, id, o, v * float(Shots.ALL[k].sp), _aimed(id, o, v))
		_: shoot(k, id, o, v * float(Shots.ALL[k].sp)); if k == "rk4": knock(id, -v * Vector3(5, 0, 5) + Vector3.UP * 3.0, 0.0, "world", 0)
	q[1] -= 1; S.perk[id] = q if q[1] > 0 else ["", 0]; _tell(id); event("fling", id, o)
func _aimed(id: int, o: Vector3, v: Vector3) -> int:   # в кого смотрит
	var best := 0; var bd := 0.35
	for z: int in folk: if foe(id, z) and body(z) and not z in S.back: var c := (body(z).position + Vector3(0, 0.6, 0) - o).normalized().dot(v); if c > bd: bd = c; best = z
	return best
func _device(k: String, id: int, p: Vector3) -> void:
	var ph := phase; var rd: int = S.round; var ok := func() -> bool: return here() and phase == ph and S.get("round", -1) == rd
	_all(&"_gadget", [k, p]); await get_tree().create_timer(0.9).timeout
	if k == "salvo":
		for i in 12:
			if not ok.call(): return
			var l := folk.keys().filter(func(z: int) -> bool: return foe(id, z) and body(z) != null and not z in S.back and body(z).position.distance_to(p) < 22.0); var to: Vector3 = body(l.pick_random()).position if l else p + Vector3(randf_range(-7, 7), 0, randf_range(-7, 7)); to += Vector3(randf_range(-1.2, 1.2), 0, randf_range(-1.2, 1.2))
			var t := 1.6; var e := to - p - Vector3(0, 0.5, 0); shoot("shell", id, p + Vector3(randf_range(-0.2, 0.2), 0.5, randf_range(-0.15, 0.15)), Vector3(e.x / t, e.y / t + 0.5 * float(Shots.ALL.shell.g) * t, e.z / t)); await get_tree().create_timer(0.17).timeout
	else:
		for i in 12:
			if not ok.call(): return
			for z: int in folk: var q := body(z); if q and foe(id, z) and not z in S.back and Vector2(q.position.x - p.x, q.position.z - p.z).length() < 2.1 and absf(q.position.y - p.y) < 1.6: chill(z, 15.0, id); knock(z, ((q.position - p) * Vector3(1, 0, 1)).normalized() * 3.6 + Vector3.UP * 2.0, 8.0, "world", id)
			await get_tree().create_timer(0.45).timeout
func _build(id: int, p: Player, _v: Vector3) -> void:   # стенка из снега перед собой
	if own(id) < 3 or game() == "fire" and phase == "go" or not p.is_on_floor() and p.velocity.y > 1.0: _tell(id); return
	var f := Basis(Vector3.UP, p.yaw) * Vector3.FORWARD; var a := p.position + f * 1.25 + Vector3(0, 0.7, 0); var h := shots.ray(a, a - Vector3(0, 1.4, 0)); if h.is_empty() or h.normal.y < 0.8 or h.collider.has_meta("mv") or h.collider.has_meta("tile") or h.collider.has_meta("wall"): _to(id, &"_nope", []); return
	for z: int in folk: if z != id and body(z) and body(z).position.distance_to(h.position) < 1.1: _to(id, &"_nope", []); return
	for n: String in land().walls: if land().walls[n].n.position.distance_to(h.position) < 1.0: _to(id, &"_nope", []); return
	S.snow[id] = own(id) - 3; S.wn = int(S.wn) + 1; var n := "b%d" % S.wn; var l: Array = S.walls.get(id, []); l.append(n); if l.size() > 4: _all(&"_crack", [l.pop_front(), 0])
	S.walls[id] = l; _all(&"_wall", [n, h.position, p.yaw, 4]); _tell(id)
func _use(id: int, p: Player, v: Vector3) -> void:   # снежная пушка: огромный снежок туда, куда смотришь
	var l: Array = map().info.gun
	for i in l.size():
		var o := WildPlace.v(l[i]); if o.distance_to(p.position + Vector3(0, 0.4, 0)) > 1.7 or float(S.gun.get(i, -99.0)) > clock - 4.0: continue
		S.gun[i] = clock; event("cannon", i, o); shoot("huge", id, o + Vector3(0, 0.9, 0) + (v * Vector3(1, 0, 1)).normalized() * 0.9, (v * Vector3(1, 0, 1)).normalized() * 17.0 + Vector3(0, 5.0, 0)); return
	if game() == "gift" and phase == "go": rules.steal(id, p)
	elif holds.get(id, {}).is_empty(): _grab(id, p, v)
func _spot(id: int, p: Player, i: int) -> void:   # забавы на площади
	var l: Array = map().info.use; if phase != "wait" or i < 0 or i >= l.size() or WildPlace.v(l[i], 1).distance_to(p.position) > 2.6 or float(S.gun.get("u%d" % i, -99.0)) > clock - 1.0: return
	S.gun["u%d" % i] = clock
	match String(l[i][0]):
		"snowman": pub.men[i] = (int(pub.men.get(i, 0)) + 1) % 4; _push(); event("man", i, WildPlace.v(l[i], 1))
		"salute": S.gun["u%d" % i] = clock + 4.0; event("salute", id, WildPlace.v(l[i], 1))
		"photo": S.gun["u%d" % i] = clock + 5.0; event("photo", i, WildPlace.v(l[i], 1))
# ---------- хозяин: попадания
func struck(e: Dictionary, to: Vector3, r: float) -> int:
	for z: int in folk:
		var q := body(z); if q == null or (z == e.by and e.t < 0.5) or z in S.back or (phase == "go" and not z in pub.alive) or (z != e.by and not foe(e.by, z)): continue
		var c := Geometry3D.get_closest_points_between_segments(e.p, to, q.position + Vector3(0, 0.25, 0), q.position + Vector3(0, 1.0, 0)); if c[0].distance_to(c[1]) < r + 0.36: return z
	return 0
func burst(n: int, z := 0, hit: Object = null) -> void:
	if not n in shots.all: return
	var e: Dictionary = shots.all[n]; var a: Dictionary = Shots.ALL[e.k]; var p: Vector3 = e.p; var by: int = e.by if e.by in folk else 0; _all(&"_pop", [n, p])
	if z: _hurt(z, float(a.chill), (e.v as Vector3).normalized() * Vector3(1, 0, 1) * float(a.push) + Vector3.UP * float(a.up), by, e.k)
	if z and a.has("slow"): S.slow[z] = clock + float(a.slow); _to(z, &"_chilly", [clock + float(a.slow)])
	if hit and is_instance_valid(hit) and hit.has_meta("wall") and not a.has("boom"): _wreck(hit.get_meta("wall"), int(a.get("wall", 1)))
	if not a.has("boom"): return
	var r: float = a.boom
	for q_: int in folk:
		var q := body(q_); if q_ == z or q == null or q_ in S.back or (phase == "go" and not q_ in pub.alive) or (q_ != by and not foe(by, q_)): continue
		var v := q.position + Vector3(0, 0.55, 0) - p; var l := v.length(); if l > r or shots.ray(p + Vector3(0, 0.15, 0), q.position + Vector3(0, 0.8, 0)): continue   # за стенкой не достаёт
		var k := 1.0 - l / r * 0.6; _hurt(q_, float(a.chill) * k * (0.0 if q_ == by else 1.0), (v * Vector3(1, 0, 1)).normalized() * float(a.push) * k + Vector3.UP * float(a.up) * (0.5 + 0.5 * k), by if q_ != by else 0, e.k)
	for w: String in land().walls.keys(): if land().walls[w].n.position.distance_to(p) < r + 0.5: _wreck(w, int(a.get("wall", 2)))
	for it: WildItem in items.values(): var v := it.global_position - p; if v.length() < r + 0.6 and not item_holder(it.iid): it.sleeping = false; it.linear_velocity += (v.normalized() * 6.0 + Vector3.UP * 3.0) * clampf(16.0 / it.mass, 0.2, 1.2)
	if r > 2.5: for i in map().tiles.size(): if map().tiles[i].x.origin.distance_to(p) < 1.6: tile(i)
func _wreck(n: String, k: int) -> void: if n in land().walls: _all(&"_crack", [n, int(land().walls[n].hp) - k])
func _hurt(z: int, c: float, v: Vector3, by: int, k: String) -> void:
	if S.back.has(z): return
	var heavy: bool = k in ["huge", "rk4", "pet"]; if holds.get(z, {}) and c > 0.0: let(z, v * 0.4 + Vector3.UP * 2.0)   # подарок вылетает из лап
	if k in ["snow", "icy"] and game() == "peak": v *= 1.5
	knock(z, v, 95.0 if heavy else c * 0.75, "blast" if heavy else "snow" if k in ["snow", "hard", "icy"] else "world", by); if by and by in S.f and by != z: S.f[by].hit += 1
	chill(z, c, by)
func chill(z: int, c: float, by: int) -> void:   # копится холод или жар; полный: выбыл
	if phase != "go" or not game() in ["snow", "fire"] or c <= 0.0 or z in S.back or not z in pub.alive or clock < float(S.safe.get(z, -9.0)): return
	S.cold[z] = float(S.cold.get(z, 0.0)) + c; S.hurt[z] = clock; if S.cold[z] < 100.0: _all(&"_cool", [z, S.cold[z]]); return
	S.cold[z] = 0.0; S.snow[z] = 5 if game() == "snow" else 3; S.safe[z] = clock + 5.0; let(z); var h := holder_of(z); if h: let(h)
	if z in S.f: S.f[z].fall += 1
	if by and by in S.f and by != z: S.f[by].ko += 1
	else: by = 0
	_all(&"_iced", [z, by, body(z).position]); (rules as WinterRules).iced(z, by); _tell(z); _push()
# ---------- хозяин: каждый шаг
func _physics_process(d: float) -> void:
	super(d); if not here() or not multiplayer.is_server() or S.is_empty() or not S.has("snow"): return
	for z: int in S.cold.keys(): if S.cold[z] > 0.0 and clock - float(S.hurt.get(z, 0.0)) > 4.0: S.cold[z] = maxf(0.0, S.cold[z] - 9.0 * d); if fmod(clock, 0.4) < d: _all(&"_cool", [z, S.cold[z]])
	if not armed(): return
	if game() == "fire" and phase == "go" or phase == "wait":   # ракеты возвращаются сами, в деревне снег тоже
		for z: int in folk: if own(z) < (4 if phase == "go" else FULL): S.cool[[z, "r"]] = float(S.cool.get([z, "r"], 0.0)) + d; if S.cool[[z, "r"]] > 1.15: S.cool[[z, "r"]] = 0.0; S.snow[z] = own(z) + 1; _tell(z)
	if phase != "go": return
	for i in land().boxes.size():
		if float(S.box.get(i, -9.0)) > 0.0:
			S.box[i] -= d; if S.box[i] <= 0.0: _all(&"_boxed", [i, true, 0])
		else:
			for z: int in pub.alive: var q := body(z); if q and not z in S.back and q.position.distance_to(land().boxes[i].position - Vector3(0, 0.4, 0)) < 1.15:
				S.box[i] = 13.0; var k: String = PERK[game()].pick_random(); S.perk[z] = [k, PNAME[k][1]]; S.snow[z] = maxi(own(z), 6 if game() != "fire" else 4); _tell(z); _all(&"_boxed", [i, false, z]); break
	for i: int in S.traps.keys():
		var t: Array = S.traps[i]
		for z: int in pub.alive: var q := body(z); if q and (z != t[1] and foe(t[1], z)) and not z in S.back and q.position.distance_to(t[0]) < 0.85 and q.is_on_floor(): S.traps.erase(i); _all(&"_untrap", [i]); S.slow[z] = clock + 3.5; _to(z, &"_chilly", [clock + 3.5]); _hurt(z, 30.0, Vector3.UP * 2.2, t[1], "hard"); break
# ---------- у всех
@rpc("authority", "call_local", "reliable") func _shot(n: int, k: String, p: Vector3, v: Vector3, by: int, tgt: int) -> void: if here(): shots.add(n, k, p, v, by, tgt)
@rpc("authority", "call_local", "reliable") func _pop(n: int, p: Vector3) -> void: if here(): shots.pop(n, p)
@rpc("authority", "call_local", "reliable") func _wall(n: String, p: Vector3, y: float, hp: int) -> void: if here(): land().wall(n, p, y, hp); WildFx.at(self, "w_snow", p, -2.0, 0.8)
@rpc("authority", "call_local", "reliable") func _crack(n: String, hp: int) -> void: if here(): land().crack(n, hp)
@rpc("authority", "call_local", "reliable") func _cool(id: int, c: float) -> void: cold[id] = c
@rpc("authority", "call_local", "reliable") func _chilly(t: float) -> void: _slow = t
@rpc("authority", "call_local", "reliable") func _bag(n: int, k: String, q: int) -> void: bag = {"n": n, "k": k, "q": q}
@rpc("authority", "call_local", "reliable") func _boxed(i: int, on_: bool, id: int) -> void:
	if not here() or i >= land().boxes.size(): return
	var b := land().boxes[i]; b.visible = on_; if not on_: WildFx.at(self, "n_box", b.position, 0.0, randf_range(0.95, 1.05)); WildFx.puff(self, b.position, 26, Color(1.4, 2.0, 2.8), 0.14, 5.0, "star"); if id == Net.me(): ui.say("Сюрприз! %s: пустить в дело" % Settings.key("drop"), UI.GOLD, 2.2)
@rpc("authority", "call_local", "reliable") func _trap(i: int, p: Vector3, by: int) -> void:
	if not here() or i in traps: return
	var o := Kit.kart("c_v_trapw"); o.layers = 2; o.position = p; map().add_child(o); traps[i] = [p, by, o]; WildFx.at(self, "w_snow", p, -4.0, 1.2)
@rpc("authority", "call_local", "reliable") func _untrap(i: int) -> void:
	if i in traps: var o: Variant = traps[i][2]; if is_instance_valid(o): WildFx.puff(self, o.position, 40, Color(0.95, 0.98, 1.08), 0.13, 5.0, "dot"); WildFx.at(self, "n_splat", o.position, 2.0, 0.8); o.queue_free()
	traps.erase(i)
@rpc("authority", "call_local", "reliable") func _gadget(k: String, p: Vector3) -> void:   # поставили на снег короб или фонтан
	if not here(): return
	var o := Kit.kart("c_v_" + k); o.layers = 2; o.position = p; map().add_child(o); var h := Node3D.new(); o.add_child(h); Snd.at("w_fuse", o, 0.0); var t := o.create_tween(); t.tween_interval(0.9)
	if k == "fount": t.tween_callback(WinterFx.fountain.bind(o))
	t.tween_interval(5.6 if k == "fount" else 3.2); t.tween_callback(func() -> void: WildFx.puff(self, p + Vector3(0, 0.4, 0), 8, Color(0.6, 0.6, 0.65, 0.5), 0.8)); t.tween_callback(o.queue_free)
@rpc("authority", "call_local", "reliable") func _iced(id: int, by: int, p: Vector3) -> void:
	if not here(): return
	cold[id] = 0.0; WinterFx.frost(self, id, p, game() == "fire"); ui.feed_text(("%s замораживает: %s" if game() == "snow" else "%s взрывает: %s") % [who(by), who(id)] if by else ("%s превращается в снеговика" if game() == "snow" else "%s улетает с праздником") % who(id), WildUI.TEAM[side(by)] if by and side(by) >= 0 else WildUI.BONE)
	if id in bodies: var b: WildBody = bodies[id]; b.gone = 99.0; b.p.pin = b._away
	if by == Net.me(): Snd.play("w_bank", -6.0, 1.3)
@rpc("authority", "call_local", "reliable") func _hang(k: String, n: int) -> void: if here(): land().hang(k, n); WildFx.at(self, "n_chime", land().hung[-1].position if land().hung else Vector3.ZERO, 0.0, randf_range(0.9, 1.2))
@rpc("authority", "call_local", "reliable") func _clean() -> void:
	shots.wipe(); cold = {}; _slow = 0.0; for i: int in traps: var o: Variant = traps[i][2]; if is_instance_valid(o): o.queue_free()
	traps = {}; bag = {"n": 5, "k": "", "q": 0}; if here(): for b in land().boxes: b.visible = true
func _swap(m: String) -> void: shots.wipe(); traps = {}; _men = {}; super(m)
func arrived() -> void: shots.wipe(); traps = {}; cold = {}; _men = {}; bag = {"n": 5, "k": "", "q": 0}; Snd.open_air = true; super()
func leave() -> void: Snd.open_air = false; shots.wipe(); super(); traps = {}; _men = {}; cold = {}
func _clown() -> void: super(); if map().map == "village": host_clown.position = Vector3(0, 5.5, 14.0)
func _enter(ph: String) -> void:
	super(ph); if ph == "over" and pub.res.get("win", []): WinterFx.sky(self, Vector3(0, 0, -8), 8, 0.35)
func tune() -> String:
	if phase in ["count", "go", "round"]: return "m_x_" + game()
	var q := play.me(); return "m_x_rink" if q and land() and land().on_rink(q.position) else "m_x_village"
func _music(n: String) -> void: super("m_x_win" if n == "m_wwin" else tune() if n.begins_with("m_w_") else n)
func say(n: String) -> void: super(("x_" + n.trim_prefix("w_").trim_prefix("x_")) if n in ["w_intro"] or n.begins_with("w_go_") or n.begins_with("x_") else n)
func fx(e: String, id: int, p: Vector3) -> void:
	match e:
		"go": ui.head({"snow": "СНЕГОМ ИХ!", "fire": "ПОДЖИГАЙ!", "gift": "ХВАТАЙ ПОДАРКИ!", "tree": "НАРЯЖАЕМ!", "peak": "ДЕРЖИСЬ!"}.get(game(), ""), "", UI.GOLD, 1.6); Snd.play("w_gong", -3.0); say("w_go_" + game())
		"mold": var q := body(id); if q: Snd.at("o_snow", q, 0.0, 0.8); WildFx.puff(self, q.position + Vector3(0, 0.2, 0), 8, Color(0.95, 0.98, 1.05), 0.08, 1.6, "dot")
		"fling": var q := body(id); if q: Snd.at("w_whoosh", q, -9.0, randf_range(1.2, 1.4)); if not id in bodies: acts[id] = ["throw", 0.0]
		"cannon": WildFx.at(self, "o_cannon", p, 2.0, 1.15); WildFx.puff(self, p + Vector3(0, 0.8, 0), 22, Color(0.95, 0.98, 1.05, 0.7), 1.1, 5.0); WildFx.shake(self, p, 7.0, 0.4)
		"man": _show_men(); WildFx.at(self, "w_snow", p, 0.0, 0.9); WildFx.puff(self, p + Vector3(0, 0.6, 0), 24, Color(0.95, 0.98, 1.05), 0.10, 3.0, "dot")
		"salute": WinterFx.sky(self, p, 4, 0.3)
		"photo": _photo(id)
		"hung": ui.feed_text("%s вешает на ёлку" % who(id), WildUI.TEAM[side(id)] if side(id) >= 0 else UI.GOLD); WildFx.puff(self, p + Vector3(0, 1.0, 0), 34, Color(2.4, 1.8, 0.6), 0.14, 5.0, "star")
		"golden": ui.head("ЗОЛОТАЯ ЗВЕЗДА!", "пять очков тому, кто её повесит", UI.GOLD, 2.6); WildFx.at(self, "n_chime", p, 2.0, 0.7)
		"finale": ui.head("С НОВЫМ ГОДОМ!", "ёлка наряжена", UI.GOLD, 4.0); WinterFx.sky(self, Vector3(0, 0, -6), 12, 0.22)
		"rolls": ui.say("С горки катятся снежные комья", Color("bfe4ff"), 2.4)
		_: super(e, id, p)
var _men := {}
func _show_men() -> void:   # снеговики видны всем, и пришедшим позже тоже
	for i: int in pub.get("men", {}):
		var n: int = pub.men[i]; if _men.get(i, [0])[0] == n: continue
		if i in _men and is_instance_valid(_men[i][1]): _men[i][1].queue_free()
		var o: Node3D = null
		if n: o = Kit.kart("c_v_sman%d" % n); o.layers = 2; o.position = WildPlace.v(map().info.use[i], 1); map().add_child(o); o.scale = Vector3.ONE * 0.7; o.create_tween().tween_property(o, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_men[i] = [n, o]
func _photo(i: int) -> void:   # общий снимок: камера встаёт перед рамкой, кадр ложится в папку «photos» игры
	var q: Array = map().info.use[i]; var o := WildPlace.v(q, 1); var m := play.me(); if m == null: return
	for k in 3: ui.say("Улыбаемся! %d" % (3 - k), UI.GOLD, 0.9); Snd.play("w_tick", -4.0, 1.0 + k * 0.15); await get_tree().create_timer(0.8).timeout; if not here() or phase != "wait": return
	Snd.play("n_photo", 0.0); WinterFx.light(self, o + Vector3(0, 2, 0), Color(1, 1, 1), 9.0)
	if m.position.distance_to(o) > 6.0 or DisplayServer.get_name() == "headless": return
	var c := Camera3D.new(); c.fov = 48.0; map().add_child(c); c.global_position = o + Basis(Vector3.UP, float(q[4])) * Vector3(0, 1.5, 5.2); c.look_at(o + Vector3(0, 1.2, 0)); var was := get_viewport().get_camera_3d(); c.current = true; play.hud.visible = false; for k in 2: await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image(); DirAccess.make_dir_recursive_absolute("user://photos"); var f := "user://photos/%s.jpg" % Time.get_datetime_string_from_system().replace(":", "-"); im.save_jpg(f, 0.92); await get_tree().create_timer(1.2).timeout
	play.hud.visible = true; if is_instance_valid(was): was.current = true
	if is_instance_valid(c): c.queue_free()
	ui.say("Снимок сохранён в папке photos", UI.GOLD, 2.4)
func _process(d: float) -> void:
	super(d); if not here(): return
	stars = pub.get("stars", {}); if phase == "wait":
		_show_men(); var t := tune(); if t != _zone: _zone = t; _music("m_w_")
	else: _zone = ""
