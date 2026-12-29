class_name Quest extends Node
# «Приключение с Хохотуном»: правила. Решает хозяин комнаты, остальные просят. Бой в fray.gd, картинка в stage.gd, экран в quest_ui.gd, данные в tale.gd и scenes.gd
const OPTS := [["story", "Сюжет", [-1, 0, 1, 2]], ["diff", "Сложность", [0, 1, 2]]]
const DIFF := ["Сказка", "Приключение", "Кошмар"]
const BAG := 6
const SIDE_OF := {"honey": "honey", "ore": "ore", "post": "post", "kite": "kite", "tome": "book", "hat": "hat"}
var play: PlayHall
var ui: QuestUI
var fray: Fray
var hand: FrayHand
var stage: Stage
var phase := "off"           # off wait tale play over
var pub := {}
var opt := {"story": -1, "diff": 1}
var left := 0.0
var came := {}
var S := {}                  # только у хозяина
var sd := 0                  # для проверок
var force := []              # для проверок: заданные броски
var talk := {}               # мой разговор
var roll := {}               # последний бросок рядом
var _was := "off"
var _old := {}
func _ready() -> void:
	name = "Quest"; ui = QuestUI.new(); ui.d = self; play.hud.add_child(ui); fray = Fray.new(); fray.d = self; fray.name = "Fray"; add_child(fray); hand = FrayHand.new(); hand.d = self; hand.name = "Hand"; add_child(hand); stage = Stage.new(); stage.d = self; stage.name = "Stage"; add_child(stage)
func on() -> bool: return phase != "off"
func here() -> bool: return on() and play.place != null and play.place.id == "quest"
func land() -> QuestPlace: return play.place as QuestPlace
func me() -> int: return Net.me()
func crew() -> Array: return pub.get("hero", {}).keys()
func hero(id: int) -> Dictionary: return pub.get("hero", {}).get(id, {})
func who(id: int) -> Array: return pub.get("names", {}).get(id, [Net.players[id].name, Net.players[id].kind] if id in Net.players else ["Кто-то", "rat"])
func pos(id: int) -> Vector3: return play.players[id].position if id in play.players else Vector3(0, -999, 0)
func fighting() -> bool: return pub.get("fray", {}).size() > 0
func in_fray(id: int) -> bool: return fighting() and id in pub.fray.who
func _by() -> int: var s := multiplayer.get_remote_sender_id(); return s if s else 1
func _all(m: StringName, a := []) -> void:
	for id: int in Net.here.keys(): if id in Net.players: callv("rpc_id", [id, m] + a)
func _to(id: int, m: StringName, a := []) -> void: if id in Net.players and (id == 1 or id in Net.here): callv("rpc_id", [id, m] + a)
# ---------- характеристики, общие для хозяина и экрана ----------
func stat(id: int, k: String) -> int:
	var h := hero(id); if h.is_empty() or h.cls == "": return 0
	var v: int = Tale.CLASSES[h.cls].s[Tale.STATS.find(k)]; if k == Tale.CLASSES[h.cls].by: v += (h.lvl - 1) / 2
	for g: String in ["w", "a", "c"]: if h[g] != "": v += int(Tale.ITEMS[h[g]].get("st", {}).get(k, 0))
	if h.buff.has("big") and k == "str": v += 3
	if h.buff.has("small"): v += 3 if k == "dex" else -2 if k == "str" else 0
	return v
func most(id: int) -> int: var h := hero(id); return 14 + 3 * maxi(0, stat(id, "con")) + 5 * (h.lvl - 1)
func armor(id: int) -> int: var h := hero(id); return 10 + stat(id, "dex") / 2 + int(Tale.CLASSES[h.cls].ar) + (int(Tale.ITEMS[h.a].get("def", 0)) if h.a != "" else 0) + (2 if h.buff.has("mail") else 0)
func aim(id: int) -> int: var h := hero(id); return stat(id, Tale.CLASSES[h.cls].by) + (h.lvl - 1) / 2 + 1 + (int(Tale.ITEMS[h.w].get("atk", 0)) if h.w != "" else 0)
func power(id: int) -> int: var h := hero(id); return maxi(1, stat(id, Tale.CLASSES[h.cls].by) / 2 + 1) + (int(Tale.ITEMS[h.w].get("dmg", 0)) if h.w != "" else 0) + (2 if h.buff.has("sharp") else 0)
func has_key(k: String) -> bool: return k in pub.get("keys", [])
func flag(k: String) -> bool: return pub.get("flags", {}).has(k)
func helpers(id: int) -> int:   # кто стоит рядом и может помочь
	var n := 0; for o: int in crew(): if o != id and pos(o).distance_to(pos(id)) < 4.5 and not in_fray(o): n += 1
	return mini(2, n)
func spot_near(id: int) -> Dictionary:
	if not here() or phase != "play" or in_fray(id): return {}
	var b := {}; var bd := 99.0; var p := pos(id); var l := land(); if l == null: return {}
	for s: Dictionary in l.spots:
		if s.id in pub.done or s.sc in ["foe"]: continue
		var g: float = p.distance_to(s.p); if g < float(s.r) and g < bd: bd = g; b = s
	return b
func hint() -> String:
	if phase == "wait": return "" if ui.busy() or stage.greet else Settings.key("map") + "  выбрать героя"
	if phase != "play" or ui.busy(): return ""
	if fighting() and not in_fray(me()): return Settings.key("report") + "  вступить в бой"
	var s := spot_near(me()); if s.is_empty(): return ""
	return Settings.key("use") + "  " + ("войти" if s.sc == "gate" else "выйти наверх" if s.sc == "out" else "поговорить: " + Scenes.get_(s.sc).w if s.get("folk", "") != "" else String(Scenes.get_(s.sc if s.sc != "boss" else "boss_" + pub.story).get("w", "")).to_lower())
# ---------- хозяин: начало ----------
func _push(t := -1.0) -> void:
	if t >= 0.0: left = t
	pub.t = left; _all(&"_got", [phase, pub])
func opening() -> void: phase = "wait"; S = {}; _gt = -1.0; pub = {"opt": opt, "came": came.keys(), "pick": {}, "show": 0}; _push(0.0)
var _gt := -1.0               # приветствие ведущего: одно на всех, время у хозяина
var _gs := {}                 # кто просит пропустить
var _built := {}              # у кого готова долина
func _greeting(dt: float) -> void:   # 0 ждём всех, 1 здоровается, 2 правила и выбор героя
	if pub.show == 0:
		if came.is_empty(): return
		_gt = 0.0 if _gt < 0.0 else _gt + dt
		if ready_all() or _gt > 12.0: _gt = 0.0; _gs = {}; pub.show = 1; _push(); _all(&"_speak", ["q_hi"])
	elif pub.show == 1:
		_gt += dt; if _gt > float(Snd.lines["q_hi"].len) + 0.7 or _gs.size() * 2 > Net.players.size(): pub.show = 2; _push(); _all(&"_speak", ["q_rules"])
func close() -> void: phase = "off"; came = {}; pub = {}; S = {}; _push(0.0)
func set_opt(k: String, v: int) -> void: if multiplayer.is_server() and phase == "wait": opt[k] = v; pub.opt = opt; _push()
func ready_all() -> bool: return Net.players.keys().all(func(i: int) -> bool: return i in pub.get("came", []))
func choose(c: String) -> void: _pick.rpc_id(1, c)
@rpc("any_peer", "call_local", "reliable") func _came() -> void: if multiplayer.is_server(): _enter(_by())
func _enter(id: int) -> void:
	came[id] = true; if not on(): return
	pub.came = came.keys(); if phase in ["tale", "play"] and not id in pub.hero and id in Net.players: _late(id)
	_push(); if phase == "tale" and S.get("roll", false): _to(id, &"_rolling", [34.0 - left])
func _late(id: int) -> void:   # пришёл посреди игры: свой прежний герой или новый, не слабее остальных
	var nm: Array = [Net.players[id].name, Net.players[id].kind]; var h: Dictionary = S.lost.get(nm, {}); S.lost.erase(nm)
	if h.is_empty():
		var used := crew().map(func(o: int) -> String: return hero(o).cls); var free: Array = Tale.CLASSES.keys().filter(func(c: String) -> bool: return not c in used); var lv := 1; var xp := 0
		for o: int in crew(): if hero(o).xp > xp: lv = hero(o).lvl; xp = hero(o).xp
		h = {"cls": (free if free else Tale.CLASSES.keys()).pick_random(), "lvl": lv, "xp": xp, "hp": 1, "luck": 1, "w": "", "a": "", "c": "", "bag": ["potion"], "buff": {}, "sec": [randi() % Tale.SECRETS.size(), 0, false], "down": false}
	pub.names[id] = nm; pub.hero[id] = h; h.hp = most(id); h.down = false; if not id in S.stat: S.stat[id] = {"dmg": 0, "heal": 0, "crit": 0, "fail": 0, "kill": 0, "down": 0}
	_all(&"_note", ["%s снова в отряде: %s" % [nm[0], Tale.CLASSES[h.cls].n]])
@rpc("any_peer", "call_local", "reliable") func _pick(c: String) -> void:
	if not multiplayer.is_server() or phase != "wait" or (c != "" and not c in Tale.CLASSES): return
	pub.pick[_by()] = c; _push()
func start() -> void:
	if not multiplayer.is_server() or not phase in ["wait", "over"] or not here() or not ready_all(): return
	var ids: Array = Net.players.keys(); ids.sort(); var free: Array = Tale.CLASSES.keys().filter(func(c: String) -> bool: return not c in pub.get("pick", {}).values()); free.shuffle(); var st: String = Tale.STORIES.keys()[int(opt.story) if int(opt.story) >= 0 else randi() % 3]
	var names := {}; var H := {}; var sc := range(Tale.SECRETS.size()); sc.shuffle(); var i := 0
	for id: int in ids:
		var c: String = pub.get("pick", {}).get(id, ""); if c == "": c = free.pop_back() if free else Tale.CLASSES.keys().pick_random()
		names[id] = [Net.players[id].name, Net.players[id].kind]; H[id] = {"cls": c, "lvl": 1, "xp": 0, "hp": 1, "luck": 0, "w": "", "a": "", "c": "", "bag": ["potion"], "buff": {}, "sec": [sc[i % sc.size()], 0, false], "down": false}; i += 1
	pub = {"opt": opt, "came": came.keys(), "pick": pub.get("pick", {}), "names": names, "hero": H, "seed": sd if sd else 1 + randi() % 999999, "story": st, "gold": 10, "keys": [], "flags": {}, "done": [], "sides": {}, "marks": 0, "lives": 3, "fray": {}, "vote": {}, "mood": "day", "round": _old.get("round", 0) + 1, "best": {}}
	for id: int in ids: H[id].hp = most(id); H[id].luck = 1 + stat(id, "luk") / 2
	S = {"talk": {}, "pend": {}, "tried": {}, "tm": 0.0, "card": 100.0, "deck": range(Tale.CARDS.size()), "said": -99.0, "shop": _stock(), "tiles": {}, "skip": {}, "stat": {}, "again": {}, "rep": 0, "lost": {}, "roll": false, "wait": 0.0}; _built = {}; S.deck.shuffle(); for id: int in ids: S.stat[id] = {"dmg": 0, "heal": 0, "crit": 0, "fail": 0, "kill": 0, "down": 0}
	phase = "tale"; _push(34.0)
func skip() -> void: _skip.rpc_id(1)
@rpc("any_peer", "call_local", "reliable") func _skip() -> void:
	if not multiplayer.is_server(): return
	if phase == "wait": _gs[_by()] = true; return
	if phase != "tale" or not S.roll: return
	S.skip[_by()] = true; if S.skip.size() * 2 > Net.players.size(): left = 0.0
func _stock() -> Array: var L := ["potion", "potion", "kit", ["pick", "tome", "tea", "candy"].pick_random(), "bomb", "elixir"]; var t: Array = Tale.TIER[1].filter(func(k: String) -> bool: return Tale.ITEMS[k].k != "u"); t.shuffle(); L.append_array([t[0], t[1], ["needle", "quilt"].pick_random(), (Tale.TIER[2] as Array).pick_random()]); return L
func gone(id: int) -> void:   # игрок вышел
	came.erase(id); if "came" in pub: pub.came = came.keys(); pub.get("pick", {}).erase(id)
	if not on() or not multiplayer.is_server(): return
	if phase in ["tale", "play"]:
		S.get("talk", {}).erase(id); S.get("pend", {}).erase(id); if fighting(): fray.drop(id)
		if pub.get("vote", {}): pub.vote.yes.erase(id); pub.vote.no.erase(id)
		if id in pub.hero and id in pub.names: S.lost[pub.names[id]] = pub.hero[id]
		pub.hero.erase(id)
	_push()
func built() -> void: _ready_.rpc_id(1)
@rpc("any_peer", "call_local", "reliable") func _ready_() -> void: if multiplayer.is_server(): _built[_by()] = true
@rpc("authority", "call_local", "reliable") func _rolling(t: float) -> void: if phase == "tale" and here(): stage.roll_film(t)
func _serve(d: float) -> void:
	if phase == "wait" and Net.online() and here(): _greeting(d); return
	if not Net.online() or S.is_empty(): return
	if phase == "tale" and not S.roll:   # вступление начинается у всех разом, когда долина построена у каждого
		S.wait += d; left = 34.0; if crew().all(func(i: int) -> bool: return i in _built) or S.wait > 20.0: S.roll = true; _push(34.0); _all(&"_rolling", [0.0])
		return
	if phase == "tale":
		if left <= 0.0:
			phase = "play"; var w := {}; var ids := crew(); for i in ids.size(): var a: float = i * TAU / ids.size() + 0.4; w[ids[i]] = [Vector3(sin(a) * 4.2, 0.1, cos(a) * 4.2), a]
			_all(&"_port", [w, true]); _push(0.0); S.card = 95.0
		return
	if phase != "play": return
	S.tm += d; var dirty := false
	for id: int in crew():
		var h := hero(id); for b: String in h.buff.keys(): if h.buff[b] < 9000.0 and not fighting(): h.buff[b] -= d; if h.buff[b] <= 0.0: h.buff.erase(b); dirty = true
		var k := Atlas.tile(pos(id)); if k >= 0: var q: Dictionary = S.tiles.get_or_add(id, {}); if not k in q: q[k] = 1; _count(id, "tile", 1); dirty = true
	for id: int in S.pend.keys(): S.pend[id].t -= d; if S.pend[id].t <= 0.0: _settle(id)
	if pub.vote: pub.vote.left -= d; if pub.vote.left <= 0.0: _tally(true)
	if fighting(): fray.serve(d)
	else:
		for s: Dictionary in land().spots:   # на стаю можно налететь
			if s.sc != "foe" or s.id in pub.done or S.again.get(s.id, 0.0) > S.tm: continue
			for id: int in crew(): if pos(id).distance_to(s.p) < float(s.r) and not id in S.pend and pub.vote.is_empty() and not fighting(): fray.begin(id, s.foes, s.id, "done;win", int(s.get("hard", 0)))
		if not fighting() and pub.vote.is_empty() and S.pend.is_empty(): S.card -= d; if S.card <= 0.0: S.card = randf_range(110.0, 170.0); _deal()
	if dirty: _push()
# ---------- разговоры и выборы ----------
func use() -> void: var s := spot_near(me()); if s: _open.rpc_id(1, s.id)
@rpc("any_peer", "call_local", "reliable") func _open(i: int) -> void:
	var id := _by(); if not multiplayer.is_server() or phase != "play" or in_fray(id) or id in S.pend or pub.vote or not id in pub.hero: return
	var l := land(); if i < 0 or i >= l.spots.size() or i in pub.done: return
	var s: Dictionary = l.spots[i]; if pos(id).distance_to(s.p) > float(s.r) + 1.5: return
	match s.sc:
		"foe": return
		"gate": var D: Dictionary = l.plan.deeps[s.to]; _all(&"_port", [{id: [D.start + Vector3(-2.9, 0.1, -3.2), PI * 1.25]}, true]); _say("q_deep", 60.0); return
		"out": var g: Dictionary = l.spots[l.plan.deeps[s.deep_n].gate]; _all(&"_port", [{id: [g.p + Vector3(-sin(g.yaw), 0, -cos(g.yaw)) * (float(g.r) - 0.6) + Vector3(0, 0.2, 0), g.yaw]}, true]); return
		"boss": _present(id, "boss_" + String(pub.story), i); return
	if s.get("folk", "") != "": _count(id, "talk", 1, i)
	_present(id, s.sc, i)
func _sid(n: String) -> Dictionary: return Scenes.get_(n)
func _text(t: String) -> String:
	if t == "@goal": return "«" + String(Tale.STORIES[pub.story].goal) + "»"
	if t == "@way":
		var L: Array = []; for b: String in Tale.STORIES[pub.story].keys: var k: String = Tale.STORIES[pub.story].keys[b]; L.append("%s: %s, %s%s" % [Tale.ITEMS[k].n, Tale.BIOMES[b].n, side_of((land().plan.tiles as Array).find(b)), " (уже у вас)" if has_key(k) else ""])
		var e := ""; for b: String in land().plan.tiles: if Tale.BIOMES[b].get("deep", "") == Tale.STORIES[pub.story].end: e = "%s, %s" % [Tale.BIOMES[b].n, side_of((land().plan.tiles as Array).find(b))]
		return "«Вот карта, читайте сами.\n" + "\n".join(L) + ".\nА логово: " + e + "».\nПорядок любой."
	if t == "@code": return "Портрет в маске. Под рамой три мазка краски, слева направо: %s. Художник явно торопился." % ", ".join(Array(String(land().plan.lock).split("")).map(func(c: String) -> String: return {"r": "красный", "b": "синий", "y": "жёлтый"}[c]))
	return t
static func side_of(k: int) -> String: return ["на юге", "на юго-востоке", "на северо-востоке", "на севере", "на северо-западе", "на юго-западе"][k - 1] if k > 0 else "в деревне"
func _present(id: int, n: String, i: int, note := "") -> void:
	var sc := _sid(n); if sc.is_empty(): return
	var L: Array = []; var src: Array = sc.o.duplicate()
	for k: String in Tale.SIDES: if Tale.SIDES[k].by == n and int(pub.sides.get(k, 0)) == 2: src.push_front(["Отдать: " + String(Tale.SIDES[k].n), {"ok": ["«Вот это я понимаю, герои! Держите, заслужили».", "pay " + k]}])
	for q in src.size():
		var o: Dictionary = src[q][1]; var no := ""; if o.has("c") and o.c != hero(id).cls: continue
		if o.has("f") and not (flag(o.f) or has_key(o.f) or int(pub.sides.get(String(o.f).trim_prefix("q_"), 0)) == 1): continue
		if o.has("nf") and (flag(o.nf) or hero(id).buff.has(String(o.nf).trim_prefix("me_"))): continue
		if String(o.ok[1]).contains("once") and flag(_once(n, o, q)): continue
		if String(o.ok[1]).begins_with("side ") and _side_for(n, String(o.ok[1]).get_slice(" ", 1)) == "": continue
		if o.get("g", 0) > pub.gold: no = "не хватает монет"
		elif S.tried.has([i, n, q, id]) or S.tried.has([i, n, q, 0]): no = "уже пробовали"
		var x := {"q": q, "t": src[q][0], "no": no, "bye": o.get("x", false), "c": o.get("c", ""), "g": o.get("g", 0), "v": o.get("v", false) and crew().size() > 1}
		if o.has("s"): x.s = o.s; x.dc = _dc(o); x.b = stat(id, o.s); x.h = helpers(id) * 2; x.slip = -3 if hero(id).buff.has("slip") else 0; x.aid = _aid(id, o.s); x.p = clampi(21 - (x.dc - x.b - x.h - x.slip), 1, 19) * 5
		L.append(x)
	S.talk[id] = {"i": i, "n": n, "src": src}; _to(id, &"_scene", [{"w": sc.w, "t": note if note != "" else _text(sc.t), "o": L, "i": i, "n": n}])
func _dc(o: Dictionary) -> int: return int(o.dc) + [-2, 0, 2][int(pub.opt.diff)] - (3 if flag("easy") and o.s in ["dex", "str"] else 0) - (2 * pub.keys.size() if o.get("ease", false) else 0)
func _once(n: String, o: Dictionary, q: int) -> String: return o.nf if String(o.get("nf", "")).begins_with("once_") else "o_%s_%d" % [n, q]
func _aid(id: int, st: String) -> String:
	for k: String in hero(id).bag: if Tale.ITEMS[k].get("aid", "") == st: return k
	return ""
func pick(q: int, aid := false) -> void: _chose.rpc_id(1, q, aid)
func shut() -> void: talk = {}; _bye.rpc_id(1); ui.refresh(true)
@rpc("any_peer", "call_local", "reliable") func _bye() -> void: if multiplayer.is_server() and "talk" in S and not _by() in S.pend: S.talk.erase(_by())
@rpc("any_peer", "call_local", "reliable") func _chose(q: int, aid: bool) -> void:
	var id := _by(); if not multiplayer.is_server() or phase != "play" or not id in S.talk or id in S.pend or pub.vote or fighting() and in_fray(id): return
	var t: Dictionary = S.talk[id]; if q < 0 or q >= t.src.size() or t.i in pub.done: return
	var o: Dictionary = t.src[q][1]; if S.tried.has([t.i, t.n, q, id]) or S.tried.has([t.i, t.n, q, 0]) or o.get("g", 0) > pub.gold or (o.has("c") and o.c != hero(id).cls): return
	if o.get("x", false): S.talk.erase(id); _to(id, &"_scene", [{}]); return
	if fighting() and (String(o.ok[1]) + String(o.get("no", ["", ""])[1])).contains("fight"): _to(id, &"_note", ["Ведущий занят: уже идёт бой"]); return
	if o.get("v", false) and crew().size() > 1:
		pub.vote = {"by": id, "t": t.src[q][0], "w": _sid(t.n).w, "q": q, "aid": aid, "yes": [id], "no": [], "left": 20.0}; _push(); _tally(false); return
	_do(id, q, aid)
func vote(y: bool) -> void: _voted.rpc_id(1, y)
@rpc("any_peer", "call_local", "reliable") func _voted(y: bool) -> void:
	var id := _by(); if not multiplayer.is_server() or pub.get("vote", {}).is_empty() or id in pub.vote.yes or id in pub.vote.no or not id in pub.hero: return
	pub.vote["yes" if y else "no"].append(id); _push(); _tally(false)
func _tally(late: bool) -> void:
	var v: Dictionary = pub.vote; var n := crew().size(); var y: int = v.yes.size(); var no: int = v.no.size()
	if y * 2 > n or (late and y > no) or (y + no >= n and y > no):
		pub.vote = {}; _push(); if v.by in S.talk: _do(v.by, v.q, v.aid)
	elif late or no * 2 >= n or y + no >= n: pub.vote = {}; _push(); _all(&"_note", ["Большинство против"])
func _do(id: int, q: int, aid: bool) -> void:
	var t: Dictionary = S.talk[id]; var o: Dictionary = t.src[q][1]; if o.get("g", 0) > 0: pub.gold -= int(o.g)
	if String(o.ok[1]).contains("once") and not o.has("s"): pub.flags[_once(t.n, o, q)] = 1
	if not o.has("s"):
		if o.ok[0] == "": S.talk.erase(id); apply(id, o.ok[1], t.i, t.n); return
		S.pend[id] = {"fx": o.ok[1], "t": 40.0, "i": t.i, "n": t.n, "q": q, "good": true}; _to(id, &"_result", [{"by": id, "text": o.ok[0]}]); return
	var it := _aid(id, o.s) if aid else ""; if it != "": hero(id).bag.erase(it)
	for h: int in crew(): if h != id and pos(h).distance_to(pos(id)) < 4.5 and not in_fray(h): _count(h, "help", 1)
	S.pend[id] = {"i": t.i, "n": t.n, "q": q, "o": o, "aid": 6 if it != "" else 0, "help": helpers(id) * 2, "t": 40.0}; _throw(id)
func d20(id := 0) -> int: return force.pop_front() if force else 1 + randi() % 20
func _throw(id: int) -> void:
	var P: Dictionary = S.pend[id]; var o: Dictionary = P.o; var n := d20(id); var slip: int = -3 if hero(id).buff.has("slip") else 0; var b: int = stat(id, o.s) + P.help + P.aid + slip; var dc := _dc(o); var sum := n + b
	var g := "crit" if n == 20 else "fumble" if n == 1 else "ok" if sum >= dc else "part" if sum >= dc - 4 else "no"; hero(id).buff.erase("slip"); P.grade = g; P.good = g in ["crit", "ok", "part"]; P.t = 40.0; var txt: String = o.ok[0] if P.good else o.no[0]; P.fx = o.ok[1] if P.good else o.no[1]
	match g:
		"crit": txt += " Критический успех! Ведущий роняет челюсть, вы получаете ещё удачи."; P.fx = "luck 1;xp 10" + (";" + P.fx if P.fx != "" else "")
		"part": txt += " Но не бесплатно: по дороге вы ободрали бок."; P.fx = "hp -3" + (";" + P.fx if P.fx != "" else "")
		"fumble": txt += " Критический провал! Хохотун хлопает в ладоши."; P.fx = "hp -3" + (";" + P.fx if P.fx != "" else "")
	_all(&"_result", [{"by": id, "text": txt, "n": n, "b": b, "sum": sum, "dc": dc, "s": o.s, "g": g, "help": P.help, "luck": hero(id).luck, "p": pos(id)}]); _push()
	if g == "crit": _count(id, "crit", 1); S.stat[id].crit += 1; _say(["q_crit1", "q_crit2"].pick_random(), 12.0)
	elif g == "fumble": _say(["q_fum1", "q_fum2"].pick_random(), 12.0)
	elif g == "no" and randf() < 0.35: _say(["q_no1", "q_no2", "q_no3"].pick_random(), 30.0)
	elif g == "ok" and randf() < 0.2: _say(["q_ok1", "q_ok2"].pick_random(), 40.0)
func accept() -> void: roll = {}; _accept.rpc_id(1)
func again() -> void: _again.rpc_id(1)
@rpc("any_peer", "call_local", "reliable") func _accept() -> void: if multiplayer.is_server() and _by() in S.get("pend", {}): _settle(_by())
@rpc("any_peer", "call_local", "reliable") func _again() -> void:
	var id := _by(); if not multiplayer.is_server(): return
	if not id in S.get("pend", {}) or not S.pend[id].has("o") or hero(id).get("luck", 0) <= 0: _to(id, &"_unroll", []); return
	hero(id).luck -= 1; _throw(id)
@rpc("authority", "call_local", "reliable") func _unroll() -> void: if roll.get("by", 0) == me(): roll = {}; ui.refresh(true)
func _settle(id: int) -> void:
	var P: Dictionary = S.pend[id]; S.pend.erase(id); S.talk.erase(id); _to(id, &"_unroll", [])
	if P.has("o"):
		if not P.good:
			S.tried[[P.i, P.n, P.q, 0 if P.grade == "fumble" else id]] = 1; _count(id, "fail", 1); S.stat[id].fail += 1
		elif String(P.fx).contains("once"): pub.flags[_once(P.n, P.o, P.q)] = 1
	_to(id, &"_scene", [{}]); if P.good and P.i >= 0: S.last = P.i
	apply(id, P.fx, P.i, P.n); _push()
	if phase == "play" and P.has("o") and not P.good and not fighting() and not P.i in pub.done and not id in S.talk and not id in S.pend: _present(id, P.n, P.i, "Можно попробовать иначе.")
# ---------- последствия ----------
func apply(id: int, fx: String, i := -1, n := "") -> void:
	if fx == "": return
	var at := fx.find("fight "); if at >= 0:
		if at > 0: apply(id, fx.substr(0, at).trim_suffix(";"), i, n)
		var q := fx.substr(at + 6).split(" > "); fray.begin(id, Array(q[0].strip_edges().split(" ")), i, q[1] if q.size() > 1 else "", 0); return
	for part: String in fx.split(";"):
		var a := part.strip_edges().split(" "); var v := a[1] if a.size() > 1 else ""; var num := v.to_int()
		match a[0]:
			"gold": pub.gold = maxi(0, pub.gold + num); _float(id, "%+d монет" % num, Color("ffd24a"))
			"xp": _xp(num)
			"hp": hurt(id, -num)
			"heal": for o: int in (crew() if num >= 99 else [id]): heal(o, num, id)
			"all": for o: int in crew(): hurt(o, -num)
			"luck": for o: int in (crew() if n == "" or n in ["shrine", "tavern"] else [id]): hero(o).luck += num; _float(o, "+удача", Color("8dffb0"))
			"rest": S.shop = _stock(); for o: int in crew(): hero(o).luck = maxi(hero(o).luck, 1 + stat(o, "luk") / 2)
			"item": give(id, v)
			"loot": loot(id, num)
			"key":
				var k := n.trim_suffix("_win").trim_suffix("_no"); if i >= 0 and not k in Tale.ITEMS: k = land().spots[i].sc
				if k in Tale.ITEMS and not has_key(k): pub.keys.append(k); _done(i); _all(&"_got_key", [k, id]); _xp(20); _say("q_key%d" % clampi(pub.keys.size(), 1, 3), 0.0)
			"done": _done(i)
			"win": pass
			"once": pass
			"chest", "chest2": _done(i); _count(id, "chest", 1); var rich := flag("rich"); pub.flags.erase("rich"); pub.flags.erase("easy"); pub.gold += randi_range(8, 16) * (2 if rich else 1); loot(id, 1 if a[0] == "chest" else 2); if a[0] == "chest2" or randf() < 0.5 or rich: loot(id, randi() % 2)
			"flag": pub.flags[v] = 1; if v == "weak": _all(&"_note", ["Вы знаете слабое место хозяина подземелья: у него меньше здоровья"])
			"rep": S.rep += 1; pub.flags.rep = S.rep
			"buff": var tm := a[2].to_float() if a.size() > 2 else 9999.0; for o: int in (crew() if a.size() > 2 else [id]): hero(o).buff[v] = tm
			"mood": pub.mood = v
			"go": _present(id, v, i)
			"side": var k := _side_for(n, v); if k != "" and not k in pub.sides: pub.sides[k] = 2 if flag("got_" + k) else 1; _all(&"_note", ["Новое задание: " + String(Tale.SIDES[k].n)]); _present(id, n, i, "«%s»." % String(Tale.SIDES[k].t)) if pub.sides[k] == 1 else null
			"honey", "ore", "post", "kite", "tome", "hat": var k: String = SIDE_OF[a[0]]; pub.flags["got_" + k] = 1; pub.sides[k] = 2; _done(i); _all(&"_note", ["%s: готово. Верните заказчику" % Tale.SIDES[k].n])
			"pay": pub.sides[v] = 3; _say("q_side", 20.0); apply(id, Tale.SIDES[v].fx, -1, "pay")
			"shop": pub.shop = S.shop; _push(); _to(id, &"_shop_open")
			"riddle": var used: Array = S.get_or_add("riddles", []); var L := range(Tale.RIDDLES.size()).filter(func(x: int) -> bool: return not x in used); var rd: int = L.pick_random() if L else 0; used.append(rd); _riddle(id, rd, a[1], a[2], i)
			"lucky": _present(id, a[1] if d20(id) + stat(id, "luk") * 2 >= 10 else a[2], i)
			"code":
				if v == "!" or v == land().plan.lock: _done(i); pub.flags.open = 1; _xp(15); _all(&"_note", ["За стеной тяжело щёлкнуло. Дверь в логово открыта"])
				else: hurt(id, 4); _all(&"_note", ["Рычаги щёлкнули и ударили током. Не тот порядок"])
			"secret": _done(i); _xp(20); _say("q_secret", 0.0)
			"mark": _done(i); pub.marks += 1; _all(&"_note", ["Меченый кубик ведущего: %d из 3" % pub.marks]); _say("q_mark%d" % clampi(pub.marks, 1, 3), 0.0)
			"boss": fray.boss(id, i)
			"end": finish(v)
			"clown": fray.clown()
			"curtain": _over(S.get("fin", "lost"))
			"ambush": if not fighting(): var t := Atlas.tile(pos(id)); var L: Array = Array(a.slice(1)) if a.size() > 1 else [Tale.BIOMES[land().plan.tiles[t]].foes.pick_random(), Tale.BIOMES[land().plan.tiles[t]].foes.pick_random()] if t > 0 else ["pin", "moth"]; fray.begin(id, L, -1, "", 0)
			"swap":
				var ids: Array = crew().filter(func(x: int) -> bool: return not in_fray(x)); var w := {}; for k in ids.size(): w[ids[k]] = [pos(ids[(k + 1) % ids.size()]) + Vector3(0, 0.1, 0), randf() * TAU]
				if ids.size() > 1: _all(&"_port", [w, false])
			"dance": _all(&"_dance")
	_push()
func _side_for(n: String, v: String) -> String:
	if v != "?" : return v if v in Tale.SIDES and not v in pub.sides else ""
	for k: String in Tale.SIDES: if not k in pub.sides: return k
	return ""
func _riddle(id: int, r: int, win: String, no: String, i: int) -> void:
	var R: Array = Tale.RIDDLES[r]; var L := range(4); L.shuffle(); var src: Array = []; for k: int in L: src.append([R[1][k], {"ok": ["", "go " + (win if k == R[2] else no)]}])
	S.talk[id] = {"i": i, "n": win, "src": src}; var o: Array = []; for q in 4: o.append({"q": q, "t": src[q][0], "no": "", "bye": false, "c": "", "g": 0, "v": false})
	_to(id, &"_scene", [{"w": "Загадка", "t": R[0], "o": o, "i": i, "n": win}])
func _done(i: int) -> void: if i >= 0 and not i in pub.done: pub.done.append(i)
func hurt(id: int, n: int) -> void:   # вне боя до нуля не доводит
	var h := hero(id); if h.is_empty(): return
	if n < 0: heal(id, -n, 0); return
	h.hp = maxi(1, h.hp - n); _count(id, "hurt", n); _float(id, "-%d" % n, Color("ff7a6a")); _all(&"_ouch", [id])
func heal(id: int, n: int, by := 0) -> void:
	var h := hero(id); if h.is_empty(): return
	var was: int = h.hp; h.hp = mini(most(id), h.hp + n); var g: int = h.hp - was; if g > 0: _float(id, "+%d" % g, Color("8dffb0")); if by and by != id: _count(by, "heal", g)
	if by in S.get("stat", {}): S.stat[by].heal += g
func give(id: int, k: String) -> void:
	var h := hero(id); if h.is_empty(): return
	var t: Dictionary = Tale.ITEMS[k]; if t.k != "u" and h[t.k] == "": h[t.k] = k
	elif h.bag.size() < BAG: h.bag.append(k)
	else: pub.gold += int(t.g) / 2; _to(id, &"_note", ["Сумка полна. %s продан за %d монет" % [t.n, int(t.g) / 2]]); return
	_all(&"_card_item", [k, id])
func loot(id: int, tier: int) -> void:
	var t := tier; if randf() < 0.10 + 0.04 * stat(id, "luk"): t = mini(3, t + 1)
	give(id, (Tale.TIER[t] as Array).pick_random())
func _xp(n: int) -> void:
	for id: int in crew():
		var h := hero(id); h.xp += n
		while h.lvl < 5 and h.xp >= Tale.xp_for(h.lvl): h.lvl += 1; h.hp = most(id); h.luck += 1; _all(&"_level", [id, h.lvl])
func _count(id: int, k: String, n: int, once := -1) -> void:   # личное тайное задание
	var h := hero(id); if h.is_empty() or h.sec[2] or Tale.SECRETS[h.sec[0]][2] != k: return
	if once >= 0:
		var u: Dictionary = S.get_or_add("seen", {}); if u.has([id, once]): return
		u[[id, once]] = 1
	h.sec[1] += n; if h.sec[1] >= int(Tale.SECRETS[h.sec[0]][3]): h.sec[2] = true; h.luck += 2; pub.gold += 25; _all(&"_note", ["%s выполняет тайное задание «%s»: +25 монет" % [who(id)[0], Tale.SECRETS[h.sec[0]][0]]])
func _float(id: int, t: String, c: Color) -> void: _all(&"_floated", [id, t, c])
func _say(n: String, gap := 0.0) -> void:
	if not n in Snd.lines or (gap > 0.0 and S.said > S.tm - gap): return
	S.said = S.tm; _all(&"_speak", [n])
# ---------- карты событий ----------
func _deal() -> void:
	if S.deck.is_empty(): S.deck = range(Tale.CARDS.size()); S.deck.shuffle()
	var c: int = S.deck.pop_back(); var ids: Array = crew().filter(func(x: int) -> bool: return not x in S.pend and not in_fray(x)); if ids.is_empty(): return
	var id: int = ids.pick_random(); _all(&"_card", [c, id]); _say("q_card%d" % (1 + randi() % 4) if Tale.CARDS[c][4] else "q_bad%d" % (1 + randi() % 4), 0.0); S.get_or_add("cards", 0); await get_tree().create_timer(4.2).timeout
	if phase == "play" and id in pub.hero and not (fighting() and String(Tale.CARDS[c][2]).begins_with("ambush")): apply(id, Tale.CARDS[c][2])
# ---------- вещи ----------
func buy(i: int) -> void: _buy.rpc_id(1, i)
@rpc("any_peer", "call_local", "reliable") func _buy(i: int) -> void:
	var id := _by(); if not multiplayer.is_server() or phase != "play" or not id in pub.hero or i < 0 or i >= S.shop.size() or pos(id).distance_to(_mole()) > 6.0: return
	var g := price(S.shop[i]); if g > pub.gold or hero(id).bag.size() >= BAG: return
	pub.gold -= g; var k: String = S.shop[i]; if Tale.ITEMS[k].k != "u": S.shop.remove_at(i)
	pub.shop = S.shop; give(id, k); _push(); _to(id, &"_shop_open")
func price(k: String) -> int: return int(Tale.ITEMS[k].g * (0.7 if flag("cheap") else 1.0))
func _mole() -> Vector3:
	for s: Dictionary in land().spots: if s.sc == "mole": return s.p
	return Vector3.ZERO
func bag(what: String, i: int, to := 0) -> void: _bag.rpc_id(1, what, i, to)
@rpc("any_peer", "call_local", "reliable") func _bag(what: String, i: int, to: int) -> void:
	var id := _by(); if not multiplayer.is_server() or phase != "play" or in_fray(id) or not id in pub.hero: return
	var h := hero(id); if what == "off": var g: String = ["w", "a", "c"][clampi(i, 0, 2)]; if h[g] != "" and h.bag.size() < BAG: h.bag.append(h[g]); h[g] = ""; _push()
	if what == "off" or i < 0 or i >= h.bag.size(): return
	var k: String = h.bag[i]; var t: Dictionary = Tale.ITEMS[k]
	match what:
		"use":
			if t.k != "u":
				h.bag.remove_at(i); if h[t.k] != "": h.bag.append(h[t.k])
				h[t.k] = k; h.hp = mini(h.hp, most(id))
			elif t.has("heal"): h.bag.remove_at(i); heal(id, t.heal, id)
			else: _to(id, &"_note", ["Это пригодится в бою" if not t.has("aid") else "Сработает само, когда выберете проверку с подсказкой"]); return
		"give": if to in pub.hero and to != id and hero(to).bag.size() < BAG and pos(id).distance_to(pos(to)) < 6.0: h.bag.remove_at(i); hero(to).bag.append(k); _count(id, "give", 1); _all(&"_note", ["%s отдаёт: %s. Кому: %s" % [who(id)[0], t.n, who(to)[0]]])
		"sell": if pos(id).distance_to(_mole()) < 6.0: h.bag.remove_at(i); pub.gold += int(t.g) / 2
	_push()
# ---------- конец ----------
func finish(e: String) -> void:
	S.fin = e; if pub.marks >= 3 and int(Tale.ENDS[e][2]) > 0 and not S.has("duel"): S.duel = 1; var ids := crew(); _say("q_fin", 0.0); _present(ids[0], "finale", -1); return
	_over(e)
func _over(e: String) -> void:
	phase = "over"; pub.fray = {}; pub.vote = {}; var ng := 0; for k: String in pub.sides: ng += int(pub.sides[k] == 3)
	pub.result = {"end": e, "time": int(S.tm), "stat": S.stat, "sides": ng, "marks": pub.marks, "keys": pub.keys.size()}; _push(0.0); _say({0: "q_e0", 1: "q_e1", 2: "q_e2", 3: "q_e3"}[int(Tale.ENDS[e][2])])
# ---------- у каждого ----------
@rpc("authority", "call_local", "reliable") func _got(ph: String, p: Dictionary) -> void:
	var was := _was; var old := _old; phase = ph; pub = p.duplicate(true) if not multiplayer.is_server() else p; left = p.get("t", 0.0); _was = ph; _old = p.duplicate(true)
	if not here(): ui.refresh(); return
	if was != ph or old.get("round", 0) != pub.get("round", 0): stage.enter(ph)
	if ph == "wait": var sh: int = pub.get("show", 2); if sh != _show or was != ph: _show = sh; stage.greet = sh < 2; ui.panel = sh == 2
	if old.get("fray", {}).get("n", -1) != pub.get("fray", {}).get("n", -1): fray.fresh()
	stage.dress(old); ui.refresh()
var _show := -1
func arrived() -> void:
	stage.setup(); _came.rpc_id(1); if on(): _was = phase; stage.enter(phase); stage.dress({})
	if phase == "wait": _show = pub.get("show", 0); stage.greet = _show < 2; ui.panel = _show == 2
	ui.refresh()
func leave() -> void: talk = {}; roll = {}; stage.leave(); _was = "off"; _old = {}
@rpc("authority", "call_local", "reliable") func _scene(t: Dictionary) -> void:
	talk = t; if t: Snd.play("talk0", -10.0, 1.1); roll = {} if roll.get("by", 0) == me() else roll
	ui.refresh(true)
@rpc("authority", "call_local", "reliable") func _result(r: Dictionary) -> void:
	if r.by == me(): talk = {}; roll = r; roll.t = 0.0
	elif r.has("n") and pos(me()).distance_to(r.p) < 16.0 and roll.get("by", 0) != me() and not in_fray(me()): roll = r; roll.t = 0.0
	if r.has("n"): stage.rolled(r); ui.log_("%s: %s %d%+d против %d. %s" % [who(r.by)[0], Tale.STAT[r.s].to_lower(), r.n, r.b, r.dc, {"crit": "Критический успех!", "ok": "Успех", "part": "Почти", "no": "Провал", "fumble": "Критический провал!"}[r.g]], {"crit": Color("ffe07a"), "ok": Color("a8ffc4"), "part": Color("ffe0a0")}.get(r.g, Color("ffa090")), 1.7)
	ui.refresh(true)
@rpc("authority", "call_local", "reliable") func _note(t: String) -> void: ui.note(t)
@rpc("authority", "call_local", "reliable") func _speak(n: String) -> void: play.speak(n, "laugh" if n.begins_with("q_fum") or n.begins_with("q_no") else "talk", 1.0 if n.begins_with("q_bad") or n in ["q_e0", "q_fin", "q_deep", "q_boss", "q_half", "q_key3", "q_mark2", "q_mark3"] else 0.0); stage.giant(float(Snd.lines[n].len)); ui.log_("Хохотун: " + String(Snd.lines[n].text), Color("d8c8ff"))
@rpc("authority", "call_local", "reliable") func _port(w: Dictionary, dark: bool) -> void: stage.port(w, dark)
@rpc("authority", "call_local", "reliable") func _floated(id: int, t: String, c: Color) -> void: ui.pop(pos(id) + Vector3(0, 1.5, 0), t, c)
@rpc("authority", "call_local", "reliable") func _ouch(id: int) -> void: stage.ouch(id)
@rpc("authority", "call_local", "reliable") func _got_key(k: String, id: int) -> void: ui.item(k, id, true); Snd.play("h_chime", -2.0); ui.log_("%s добывает: %s" % [who(id)[0], Tale.ITEMS[k].n], Color("ffe07a"))
@rpc("authority", "call_local", "reliable") func _card_item(k: String, id: int) -> void: ui.item(k, id, false); ui.log_("%s получает: %s" % [who(id)[0], Tale.ITEMS[k].n], Tale.RAR[Tale.ITEMS[k].r])
@rpc("authority", "call_local", "reliable") func _level(id: int, l: int) -> void:
	ui.pop(pos(id) + Vector3(0, 1.8, 0), "Уровень %d!" % l, Color("ffe07a")); if id == me(): ui.note("Уровень %d: больше здоровья, удары крепче%s" % [l, ", новая способность" if l in [2, 3] else ""])
	stage.level(id)
@rpc("authority", "call_local", "reliable") func _card(c: int, id: int) -> void: ui.card(c, id); Snd.play("whoosh", -6.0)
@rpc("authority", "call_local", "reliable") func _shop_open() -> void: ui.shop = true; ui.refresh(true)
@rpc("authority", "call_local", "reliable") func _dance() -> void: stage.dance()
func _process(d: float) -> void:
	if not on(): return
	if left > 0.0: left -= d
	if roll: roll.t = roll.get("t", 0.0) + d; if roll.by != me() and roll.t > 6.0: roll = {}; ui.refresh(true)
	if multiplayer.is_server(): _serve(d)
func _unhandled_input(e: InputEvent) -> void:
	if not here() or not (e is InputEventKey) or not e.pressed or e.is_echo(): return
	if phase == "wait" and stage.greet and e.is_action("jump"): skip(); return
	if phase == "tale" and (e.is_action("jump") or e.is_action("use")): skip(); return
	if in_fray(me()): return
	if e.is_action("map"): ui.toggle(); get_viewport().set_input_as_handled(); return
	if phase != "play": return
	if pub.get("vote", {}):
		if e.is_action("yes"): vote(true)
		elif e.is_action("no"): vote(false)
	if ui.busy(): return
	if e.is_action("use"): use(); get_viewport().set_input_as_handled()
	elif e.is_action("report") and fighting() and not in_fray(me()): fray.join()
