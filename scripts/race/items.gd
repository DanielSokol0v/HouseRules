class_name RaceItems extends Node3D
# предметы гонки. Полёт считается одинаково у всех, попадание по своей машине замечает её хозяин
# название, модель, штук, для какого места (0 первый, 1 последний), ширина, частота
const DB := {
	"wisp": ["Огоньки", "it_wisp", 1, 0.05, 0.35, 0.9], "slime": ["Слизь", "it_slime", 1, 0.1, 0.35, 1.3], "skull": ["Череп-хохотун", "it_skull", 1, 0.3, 0.35, 1.2], "web": ["Паутина", "it_web", 1, 0.45, 0.25, 0.5],
	"skull3": ["Три черепа", "it_skull3", 3, 0.5, 0.3, 0.8], "bat": ["Летучая мышь", "it_bat", 1, 0.5, 0.35, 1.2], "candle": ["Свеча", "it_candle", 1, 0.45, 0.35, 1.2], "bomb": ["Тыква-бомба", "it_bomb", 1, 0.4, 0.3, 0.7],
	"ghost": ["Плащ призрака", "it_ghost", 1, 0.35, 0.3, 0.5], "laugh": ["Хохот", "it_laugh", 1, 0.3, 0.35, 0.35], "candle3": ["Канделябр", "it_candle3", 3, 0.8, 0.3, 1.2], "moon": ["Полнолуние", "it_moon", 1, 0.95, 0.25, 0.9],
	"piano": ["Рояль", "it_piano", 1, 0.75, 0.25, 0.35], "clock": ["Полночь", "it_clock", 1, 1.0, 0.2, 0.35], "hand": ["Рука дома", "it_hand", 1, 1.05, 0.2, 0.8]}
const HOLD := ["slime", "skull", "bomb"]          # можно держать позади как щит
const FEED := {"slime": "%s поскользнулся на слизи: %s", "skull": "%s получил черепом: %s", "bat": "%s укушен мышью: %s", "bomb": "%s взорван тыквой: %s", "piano": "%s под роялем: %s", "clock": "%s бьёт полночь", "laugh": "%s оглушён хохотом: %s", "star": "%s сбит полнолунием: %s"}
var race: Race
var live := {}               # uid -> {k, key, w, s, x, vs, vx, t, node, tg, h}
static func roll(q: float, first: bool, busy: Dictionary) -> String:
	var sum := 0.0; var w := {}
	for n: String in DB:
		var e: Array = DB[n]; var v: float = e[5] * exp(-pow((q - e[3]) / e[4], 2.0) * 1.6)
		if first and n in ["piano", "clock", "hand", "moon", "bat", "web", "ghost"]: v = 0.0
		if n in ["piano", "clock"] and busy.get(n, 0.0) > 0.0: v = 0.0
		w[n] = v; sum += v
	var r := randf() * sum
	for n: String in w:
		r -= w[n]
		if r <= 0.0: return n
	return "candle"
func clear() -> void:
	for u: int in live: if is_instance_valid(live[u].node): live[u].node.queue_free()
	live.clear()
func _model(k: String) -> Node3D:
	var n := Node3D.new(); add_child(n)
	if k == "bat":
		n.add_child(Kit.kart("it_bat"))
		for q in [-1, 1]: var w := Kit.kart("it_batw"); w.position = Vector3(q * 0.12, 0.05, 0); w.scale.x = q; w.name = "W%d" % q; n.add_child(w)
		n.scale = Vector3.ONE * 1.6
	else: var m := Kit.kart("it_" + ("skull" if k == "skull3" else k)); n.add_child(m); n.scale = Vector3.ONE * float({"slime": 1.7, "bomb": 1.5, "piano": 2.6}.get(k, 1.35))
	for g in n.find_children("*", "GeometryInstance3D", true, false): g.set_instance_shader_parameter("warped", 1.0)
	return n
func spawn(uid: int, k: String, key: int, a: Array) -> void:   # a: путь, s, x, назад, цель
	var tr := race.place.track; var o := {"k": k, "key": key, "w": int(a[0]), "s": float(a[1]), "x": float(a[2]), "back": bool(a[3]), "tg": int(a[4]), "t": 0.0, "vs": 0.0, "vx": 0.0, "h": 0.0, "bn": 0, "arc": 0.0, "node": _model(k)}
	match k:
		"skull": o.vs = -30.0 if o.back else 41.0; o.vx = clampf(float(a[5]) * 40.0, -9.0, 9.0); o.s += -2.4 if o.back else 2.4
		"slime": o.arc = 0.0 if o.back else 0.7; o.s += -2.6 if o.back else 20.0
		"bomb": o.arc = 0.0 if o.back else 0.8; o.s += -2.8 if o.back else 24.0
		"bat": o.vs = 36.0; o.s += 2.5; o.h = 1.2; Snd.at("r_bat", o.node, 0.0)
		"piano": Snd.at("r_piano_up", o.node, 0.0)
	if o.w == 0: o.s = fposmod(o.s, tr.length)
	else: o.s = clampf(o.s, 0.0, tr.ways[o.w].length)
	live[uid] = o; _put(o)
func _put(o: Dictionary) -> void:
	var tr := race.place.track; var q := tr.spot(o.w, o.s); var n: Node3D = o.node; var y: float = o.h
	if o.arc > 0.0 and o.t < o.arc: var u: float = o.t / o.arc; y += 14.0 * u * (1.0 - u) + 0.8 * (1.0 - u); q = tr.spot(o.w, o.s - 18.0 * (1.0 - u))
	n.position = q.p + q.r * o.x + q.u * y; var f: Vector3 = q.t * (1.0 if o.vs >= 0.0 else -1.0); n.rotation.y = atan2(-f.x, -f.z)
	if o.k in ["slime", "bomb"]: n.basis = Basis(q.r, q.u, -q.t).scaled(n.scale)
func _end(uid: int, fx := "") -> void:
	if not uid in live: return
	var o: Dictionary = live[uid]; live.erase(uid)
	if fx != "": race.boom(fx, (o.node as Node3D).position)
	o.node.queue_free()
func gone(uid: int, fx := "") -> void: _end(uid, fx)
func tick(d: float) -> void:
	var tr := race.place.track
	for uid: int in live.keys():
		if not uid in live: continue
		var o: Dictionary = live[uid]; o.t += d; var n: Node3D = o.node; var w := tr.ways[o.w]
		match o.k:
			"skull":
				o.s += o.vs * d; o.x += o.vx * d; n.get_child(0).rotation.x -= d * 14.0
				if o.w and (o.s < 0.0 or o.s > w.length): o.s = tr.along(tr.spot(o.w, o.s)); o.w = 0; o.x = 0.0; w = tr.ways[0]
				if o.w == 0: o.s = fposmod(o.s, tr.length)
				var q := tr.spot(o.w, o.s); o.x -= q.k * o.vs * d * 3.0; var lim := q.hw - 0.3
				if absf(o.x) > lim: o.x = signf(o.x) * lim; o.vx = -signf(o.x) * maxf(4.0, absf(o.vx)); o.bn += 1; Snd.at("r_bone", n, -6.0, randf_range(0.9, 1.2))
				_put(o)
				if o.bn > 7 or o.t > 12.0 or not q.ground: _end(uid, "bone"); continue
			"bat":
				var tk: Kart = race.karts.get(o.tg); (n.get_node("W1") as Node3D).rotation.z = sin(o.t * 30.0) * 0.7; (n.get_node("W-1") as Node3D).rotation.z = -sin(o.t * 30.0) * 0.7
				if tk == null or o.t > 14.0: _end(uid, "puff"); continue
				var ds := fposmod(tr.along(tk.at) - o.s + tr.length * 0.5, tr.length) - tr.length * 0.5
				if absf(ds) < 14.0 or o.has("dive"): o.dive = true; var g := tk.position + Vector3(0, 0.8, 0) - n.position; n.position += g.normalized() * minf(g.length(), 40.0 * d); n.rotation.y = atan2(-g.x, -g.z);
				else: o.s = fposmod(o.s + o.vs * d, tr.length); var q := tr.spot(0, o.s); o.x = lerpf(o.x, clampf(tk.at.x, -q.hw + 1.0, q.hw - 1.0), 1.0 - exp(-1.5 * d)); o.h = 1.3 + 0.3 * sin(o.t * 6.0); _put(o)
			"slime": _put(o); (n.get_child(0) as Node3D).scale = Vector3(1.0 + 0.04 * sin(o.t * 5.0), 1.0 + 0.12 * sin(o.t * 5.0 + 1.0), 1.0 + 0.04 * sin(o.t * 5.0 + 2.0)); if o.t > 70.0: _end(uid); continue
			"bomb":
				_put(o); var fuse: float = 14.0 if o.back else 3.0; var left: float = fuse - o.t; if left < 1.5: (n.get_child(0) as Node3D).scale = Vector3.ONE * (1.0 + 0.18 * absf(sin(left * left * 9.0)))
				if left <= 0.0: _blast(uid, o); continue
			"piano":
				var tk: Kart = race.karts.get(o.tg)
				if tk == null and not o.has("at"): _end(uid); continue
				if o.t < 1.9: o.at = tk.position + tk.vel * 0.42; n.position = tk.position + tk.vel * 0.1 + Vector3(0, 6.5 + 0.3 * sin(o.t * 9.0), 0); n.rotation.y = o.t * 2.0; race.shade(uid, o.at, o.t / 1.9)
				else:
					var u: float = (o.t - 1.9) / 0.35; n.position = (o.at as Vector3) + Vector3(0, 6.5 * (1.0 - u * u), 0); race.shade(uid, o.at, 1.0)
					if u >= 1.0: race.shade(uid, o.at, -1.0); _blast(uid, o); continue
		_touch(uid, o)
	if race.multiplayer.is_server(): _cross()
func _cross() -> void:   # летящее сбивает то, что лежит или летит навстречу. Решает хозяин
	for u: int in live.keys():
		if not u in live or not live[u].k in ["skull", "bat"] or live[u].t < 0.3: continue
		for v: int in live.keys():
			if v == u or not v in live or not live[v].k in ["slime", "bomb", "skull"] or live[v].t < maxf(0.3, live[v].arc) or (live[v].node as Node3D).position.distance_to(live[u].node.position) > 1.3: continue
			race.tell_clash(u, v); break
func threat(k: Kart) -> Array:   # что летит в меня: [вид, метров]
	var best := []
	for o: Dictionary in live.values():
		if o.key == k.key and o.t < 1.5: continue
		var l: float = (o.node as Node3D).position.distance_to(k.position)
		if o.k in ["bat", "piano"] and o.tg == k.key: pass
		elif o.k == "skull" and o.w == k.at.w and l < 40.0:
			var ds := race.place.track.gap(k.at.s, o.s); if ds * signf(o.vs) < 0.0 or absf(o.x - k.at.x) > 3.5: continue
		else: continue
		if best.is_empty() or l < best[1]: best = [o.k, l]
	return best
func _touch(uid: int, o: Dictionary) -> void:
	if o.k == "piano" or (o.arc > 0.0 and o.t < o.arc): return
	var p: Vector3 = o.node.position; var r: float = {"slime": 1.55, "skull": 1.45, "bat": 1.5, "bomb": 1.7}[o.k]
	for k: Kart in race.karts.values():
		if not k.mine or (k.key == o.key and o.t < (1.0 if o.k == "skull" else 0.7)) or k.lost > 0.0 or k.ghost > 0.0 or k.position.distance_to(p) > r: continue
		if o.k == "bat" and k.key != o.tg: continue
		if o.k == "bomb": race.tell_blast(uid); _blast(uid, o); return
		if o.k in ["skull", "bat"] and k.trail != "" and k.fwd().dot(p - k.position) < 0.3: k.trail = ""; race.lose(k); race.tell_hit(uid, k.key, "block", o.key); return
		if o.k == "skull" and k.orbit() and k.star <= 0.0: race.lose(k); race.tell_hit(uid, k.key, "block", o.key); return
		var hit := race.strike(k, "spin" if o.k in ["slime", "skull"] else "blast")
		race.tell_hit(uid, k.key, o.k if hit else "block", o.key); return
func blast(uid: int) -> void: if uid in live: _blast(uid, live[uid])
func _blast(uid: int, o: Dictionary) -> void:
	var p: Vector3 = o.node.position; var pi_: bool = o.k == "piano"; _end(uid, "piano" if pi_ else "blast")
	for k: Kart in race.karts.values():
		if k.mine and k.position.distance_to(p) < (3.6 if pi_ else 5.2) and race.strike(k, "crush" if pi_ else "blast"): race.tell_hit(0, k.key, o.k, o.key)
