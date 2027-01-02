class_name Stage extends Node
# постановка «Приключения»: одежда героев, вступление, камера, бой на глазах, говорящие жители, великан Хохотун за горами
const MAILS := ["quilt", "clips", "lids", "curtain"]   # купленная броня надевается поверх костюма
const WEAR := {"warrior": ["8a3428", "5a3c28"], "mage": ["2c3478", "4a2a68"], "archer": ["4f6c32", "6a4a30"], "rogue": ["3a3450", "2a2638"], "paladin": ["28509c", "8a90a4"], "cleric": ["e8dcc4", "d8c8a8"], "bard": ["8c2a62", "e0ac34"], "alchemist": ["b07a2c", "4a3a30"]}   # рубаха и штаны под костюмом
const HELD := {"warrior": ["qsword", 1.0], "mage": ["qstaff", 1.0], "archer": ["qbow", 1.0], "rogue": ["qknife", 1.15], "paladin": ["qhammer", 1.0], "cleric": ["qbell", 1.0], "bard": ["qlute", 1.0], "alchemist": ["qflask", 1.1]}
const FAR := ["mage", "archer", "cleric", "bard", "alchemist"]
# чем светит способность: цвет, частицы, звук, летит ли до цели
const LOOK := {"spark": ["ff7a2a", "flame", "q_fire", 1], "frost": ["7ad8ff", "star", "q_ice", 1], "storm": ["a8c0ff", "streak", "thunder", 0], "snare": ["c8a060", "dot", "q_arrow", 1], "smoke": ["8a8a9a", "smoke", "d_roll", 0], "smite": ["ffe28a", "star", "d_slam", 0], "ward": ["8ac8ff", "star", "q_magic", 0], "oath": ["ffd24a", "star", "q_heal", 0], "mend": ["8dffb0", "star", "q_heal", 0], "bless": ["fff0b0", "star", "q_heal", 0], "raise": ["b0ffd0", "star", "q_heal", 0], "mock": ["ff7ad0", "star", "h_giggle", 1], "march": ["ffb04a", "star", "q_heal", 0], "lull": ["b08aff", "star", "h_chime", 0], "fire": ["ff6a20", "flame", "q_fire", 1], "acid": ["9aff4a", "smoke", "d_splat", 1], "brew": ["70e0a0", "smoke", "q_heal", 0], "taunt": ["ff5040", "star", "d_shout", 0],
	"dust": ["e0c890", "smoke", "q_magic", 1], "spore": ["b0d060", "smoke", "d_splat", 0], "web": ["f0f0f0", "streak", "stretch", 1], "goo": ["e060b0", "dot", "d_splat", 1], "pins": ["d0d8e0", "streak", "q_arrow", 1], "fear": ["80ffd0", "smoke", "h_giggle", 0], "vines": ["60a040", "streak", "stretch", 0], "howl": ["c0c0ff", "smoke", "groan1", 0], "guard": ["a0a8b8", "star", "d_block", 0], "storm_": ["e8d8a0", "smoke", "wind", 0], "cutall": ["e8f0ff", "streak", "s_swing", 0], "flame": ["ff8a30", "flame", "q_fire", 1], "cheat": ["ff4060", "star", "zap", 0], "burn": ["ff7a2a", "flame", "q_fire", 0]}
var d: Quest
var cam: Camera3D
var cl: Clown                # ведущий: за столом или великан за горами
var gear := {}               # id -> {sig, n: [узлы]}
var acts := {}               # id -> [что делает, сколько, цель]
var fight := {}              # foes: [куклы], n
var tt := -1.0               # время вступления
var _giant := 0.0            # сколько ещё великан стоит за горами
var _rise := 0.0
var _gdir := Vector3(0, 0, -1)
var _mini: Array[Node3D] = []
var _clouds: Node3D
var _eye := Transform3D()
var _snap := true
var _shake := 0.0
var _spin := 0.0
var _who := 0                # с кем говорю: место
var _crown := {}
var _dead_t := {}
var _held := false
func P(id: int) -> Player: return d.play.players.get(id)
func land() -> QuestPlace: return d.land()
func ready_() -> bool: return land() != null and land().plan.size() > 0
# ---------- вход и выход ----------
func setup() -> void:
	cam = Camera3D.new(); cam.fov = 62; cam.far = 700.0; cam.near = 0.05; land().add_child(cam); cl = Clown.new(); land().add_child(cl); cl.scale = Vector3.ONE * 1.6; cl.position = QuestPlace.STUDY + Vector3(0, 1.5, -3.3); cl.rotation.y = PI; _snap = true; acts = {}; fight = {}; tt = -1.0
	for id: int in d.play.players: var p := P(id); p.low = -9999.0
func leave() -> void:
	for id: int in gear.keys(): _strip(id)
	for id: int in d.play.players: _free(id)
	gear = {}; acts = {}; fight = {}; _mini = []; cam = null; cl = null; _clouds = null; tt = -1.0; var m := d.play.me(); if m: m.lock_third = false; m.frozen = false; m.pace = Vector2(Player.WALK, Player.RUN); m.cam.current = true
func _free(id: int) -> void:
	var p := P(id); if p == null: return
	p.pin = Callable(); p.pose = ""; p.body.extra = Callable(); p.body.rotation.x = 0.0; p.body.scale = Vector3.ONE; p.tall = 1.0; p.eye = 0.86; p.home = Vector3(0, 0.5, 10); p.low = -8.0
func enter(ph: String) -> void:
	if not d.here(): return
	_snap = true; _drop_minis()
	match ph:
		"wait":
			_fight_off(); land().wipe(); _sit(); d.play.me().cam.current = true; Snd.music("m_qmenu", -14.0)
		"tale":
			_fight_off(); d.play._flash.color.a = 1.0; land().wipe(); land().build(int(d.pub.seed), d.pub.story, true); _sit(); tt = -1.0; cam.current = true; Snd.music("m_tale", -15.0); d.built()
		"play":
			land().build(int(d.pub.seed), d.pub.story)
			tt = -1.0; for id: int in d.play.players: var p := P(id); p.pin = Callable(); p.pose = ""; p.body.extra = _act.bind(id); p.home = Vector3(0, 0.6, 4)
			if d.play.me().position.y < -200.0: d.play.me().place(Vector3(randf_range(-3, 3), 0.2, 4.0), 0.0)   # пришёл позже всех
			d.play.me().cam.current = true
		"over":
			_fight_off(); tt = -1.0; var ids := d.crew(); if land().plan.is_empty(): return
			if is_instance_valid(land().bunt): land().bunt.visible = false
			for i in ids.size():
				if P(ids[i]): var a := (i - (ids.size() - 1) / 2.0) * minf(0.34, 2.6 / ids.size()); P(ids[i]).place(Vector3(sin(a + 0.65) * 3.1, 0.1, cos(a + 0.65) * 3.1), PI + a + 0.65); P(ids[i]).pose = "cheer" if Tale.ENDS[d.pub.result.end][2] > 0 else "cry"
			cam.current = true; Snd.music("m_qgood" if Tale.ENDS[d.pub.result.end][2] > 0 else "m_qbad", -12.0)
func roll_film(t: float) -> void:   # у всех с одного места
	if tt < 0.0: create_tween().tween_property(d.play._flash, "color:a", 0.0, 1.2)
	tt = maxf(t, 0.001)
func _sit() -> void:   # все за столом
	var ids: Array = d.play.players.keys(); ids.sort(); var n := ids.size()
	for i in n:
		var p := P(ids[i]); var c := (i * 12 / maxi(1, n)); var a := (c + 0.5) * TAU / 12
		if d.phase == "tale": var t := Transform3D(Basis(Vector3.UP, a), QuestPlace.STUDY + Vector3(sin(a), 0.0, cos(a)) * 2.02 + Vector3(0, 0.62, 0)); p.pin = func() -> Transform3D: return t; p.pose = "sit"
		else: p.pin = Callable(); p.pose = ""; p.body.extra = Callable(); p.place(QuestPlace.STUDY + Vector3(sin(a) * 3.2, 0.1, cos(a) * 3.2), a)
func _drop_minis() -> void:
	for m in _mini: if is_instance_valid(m): m.queue_free()
	_mini.clear(); if is_instance_valid(_clouds): _clouds.queue_free()
	_clouds = null
# ---------- одежда ----------
func _strip(id: int) -> void:
	for n: Node in gear.get(id, {}).get("n", []): if is_instance_valid(n): n.queue_free()
	if gear.has(id) and P(id): P(id).body.wear(); P(id).body.hang = 0.0
	gear.erase(id)
func _on(a: Animal, bone: int, model: String, p: Vector3, r := Vector3.ZERO, k := 1.0) -> Node3D:
	var ba := BoneAttachment3D.new(); a.skel.add_child(ba); ba.bone_name = a.skel.get_bone_name(bone); var o := Kit.kart("c_" + model); o.position = p; o.rotation = r; o.scale = Vector3.ONE * k; o.layers = 2; ba.add_child(o); return ba
func crown(a: Animal) -> Vector3:   # где макушка, от кости головы. Уши, рога и чёлка не в счёт: шапка сидит на голове, а уши проходят сквозь неё
	if a.kind in _crown: return _crown[a.kind]
	var h := a.skel.get_bone_global_rest(Animal.HEAD).origin; var l: Array[float] = []
	for s in a.mesh.mesh.get_surface_count():
		var q: Array = a.mesh.mesh.surface_get_arrays(s); var V: PackedVector3Array = q[Mesh.ARRAY_VERTEX]; var B: PackedInt32Array = q[Mesh.ARRAY_BONES]; var W: PackedFloat32Array = q[Mesh.ARRAY_WEIGHTS]; var c := B.size() / maxi(1, V.size())
		for i in V.size():
			var v := V[i]; if v.y < h.y + 0.15 or absf(v.x) > 0.10 or absf(v.z - h.z) > 0.10: continue
			for k in c: if W[i * c + k] > 0.6 and a.mesh.skin.get_bind_name(B[i * c + k]) == &"head" or W[i * c + k] > 0.6 and a.mesh.skin.get_bind_bone(B[i * c + k]) == Animal.HEAD: l.append(v.y)
	l.sort(); var y: float = l[int(l.size() * 0.5)] + 0.03 if l else h.y + 0.40
	_crown[a.kind] = Vector3(0, y - h.y, 0); return _crown[a.kind]
# вне боя: [модель, кость, место, поворот, размер]
const CARRY := {"warrior": [["qsword", Animal.HIPS, Vector3(0.200, 0.345, 0.02), Vector3(2.35, 0, 0), 0.74], ["qshield", Animal.SPINE, Vector3(0, 0.450, 0.195), Vector3(0, PI, 0), 0.72]], "mage": [["qstaff", Animal.SPINE, Vector3(0.02, 0.47, 0.235), Vector3(0, 0, 0.62), 0.72]], "archer": [["qbow", Animal.SPINE, Vector3(0.07, 0.44, 0.235), Vector3(0, 0, -0.62), 0.80]], "rogue": [["qknife", Animal.HIPS, Vector3(-0.195, 0.345, 0.03), Vector3(2.5, 0, 0), 0.92]], "paladin": [["qhammer", Animal.SPINE, Vector3(0.05, 0.38, 0.245), Vector3(0, 0, 0.60), 0.72]], "cleric": [["qbell", Animal.HIPS, Vector3(0.200, 0.235, -0.02), Vector3(0, 0, -0.10), 0.62]], "bard": [["qlute", Animal.SPINE, Vector3(-0.02, 0.50, 0.255), Vector3(0, PI, -0.60), 0.80]], "alchemist": [["qflask", Animal.HIPS, Vector3(-0.210, 0.265, 0.01), Vector3(0, 0, -0.10), 0.62]]}
static func outfit(st: Stage, a: Animal, c: String, armor := "") -> Array:   # шапка, костюм или купленная броня, оружие в лапах (бой) и на спине (дорога)
	var L: Array = []; var fr := a.skel.get_bone_global_rest(Animal.FORER).origin; L.append(st._on(a, Animal.HEAD, "qhat_" + c, st.crown(a) + Vector3(0, -0.035, 0), Vector3.ZERO, 1.16)); var h: Array = HELD[c]; var held: Array = [st._on(a, Animal.FORER, h[0], Vector3(-0.31, 0.385, 0) - fr, Vector3(-1.57, 0, 0), 0.85 * h[1])]
	if c == "warrior": held.append(st._on(a, Animal.FOREL, "qshield", Vector3(0.33, 0.39, -0.05) - a.skel.get_bone_global_rest(Animal.FOREL).origin, Vector3(0, 0.5, 0), 0.82))
	for n: Node3D in held: n.set_meta("way", "hand"); n.visible = false
	for q: Array in CARRY[c]: var n := st._on(a, q[1], q[0], q[2] - a.skel.get_bone_global_rest(q[1]).origin, q[3], q[4]); n.set_meta("way", "back"); L.append(n)
	L.append_array(held); var w: Array = WEAR[c]; a.wear(Color(w[0]), Color(w[1])); a.hang = 1.1 if c in ["warrior", "paladin", "rogue", "alchemist"] or armor == "curtain" else 0.35 if c in ["archer", "bard"] else 0.0
	for q: Array in [["qtop_", Animal.SPINE], ["qhem_", Animal.HIPS], ["qslvl_", Animal.ARML], ["qslvr_", Animal.ARMR], ["qcufl_", Animal.FOREL], ["qcufr_", Animal.FORER], ["qbotl_", Animal.FOOTL], ["qbotr_", Animal.FOOTR]]: L.append(st._on(a, q[1], q[0] + c, -a.skel.get_bone_global_rest(q[1]).origin))
	if armor in MAILS: L.append(st._on(a, Animal.SPINE, "qmail_" + armor, -a.skel.get_bone_global_rest(Animal.SPINE).origin))
	return L
static func wield(L: Array, fight_: bool, seen := true) -> void: for n: Node3D in L: if is_instance_valid(n): var w: String = n.get_meta("way", ""); n.visible = seen and (w == "" or (w == "hand") == fight_)
func dress(_old_pub: Dictionary) -> void:
	if not d.here(): return
	for id: int in d.play.players:
		var h := d.hero(id); var p := P(id); if h.is_empty() or h.cls == "": _strip(id); continue
		var sig: String = str(p.body.get_instance_id()) + h.cls + h.a; if gear.get(id, {}).get("sig", "") != sig: _strip(id); gear[id] = {"sig": sig, "n": outfit(self, p.body, h.cls, h.a)}
	if not ready_() or d.phase == "wait": return
	land().mood = d.pub.get("mood", "day"); if d.pub.get("keys", []).size() >= 3 and land().mood == "day": land().mood = "night"
	if d.fighting() and d.pub.fray.boss: land().mood = "storm"
	for i: int in d.pub.get("done", []): if i < land().spots.size(): land().settle(land().spots[i], tt >= 0.0)
	for D: Dictionary in land().plan.deeps:
		if d.flag("open") and D.main: land().open_lock(D.n)
		for s: Dictionary in land().spots: if s.get("deep_n", -1) == D.n and s.sc == "secret" and s.id in d.pub.done: land().open_secret(D.n)
	if d.fighting(): _fight_on()
	elif fight: _fight_off()
# ---------- перемещения ----------
func port(w: Dictionary, dark: bool) -> void:
	var mine: bool = d.me() in w; if mine and dark: create_tween().tween_property(d.play._flash, "color:a", 1.0, 0.22); Snd.play("whoosh", -8.0); await get_tree().create_timer(0.28).timeout
	if not d.here(): return
	for id: int in w:
		var p := P(id); if p == null: continue
		var q: Vector3 = w[id][0]; if q.y > -50.0 and ready_(): q.y = maxf(q.y, land().high(q.x, q.z) + 0.15)
		p.pin = Callable(); p.pose = ""; p.place(q, w[id][1]); p.home = q
	_snap = true; if mine and dark: await get_tree().create_timer(0.15).timeout; create_tween().tween_property(d.play._flash, "color:a", 0.0, 0.5)
func ouch(id: int) -> void:
	act(id, "hurt"); if P(id): Snd.at("s_grunt", P(id), -4.0, randf_range(1.2, 1.5))
	if id == d.me(): _shake = 0.5; d.ui.sting()
func rolled(r: Dictionary) -> void: if r.by == d.me() or d.pos(d.me()).distance_to(r.p) < 16.0: Snd.play("q_dice", -3.0)
func level(id: int) -> void:
	var p := P(id); if p == null: return
	Gfx.ring(p, 1.6, Color("ffe07a"), 0.7); boom(p.global_position + Vector3(0, 0.6, 0), Color("ffe07a"), "star", 26); Snd.at("q_win", p, -4.0)
func dance() -> void: var m := d.play.me(); if m and d.phase == "play" and not d.in_fray(d.me()): m.emote("dance")
# ---------- позы героев ----------
func act(id: int, a: String, to := Vector3.ZERO) -> void: acts[id] = [a, 0.0, to]
func _bump(x: float, a: float, b: float, c: float) -> float: return smoothstep(0.0, a, x) if x < a else 1.0 if x < b else 1.0 - smoothstep(b, c, x)
func _act(p: Array[Vector3], id: int) -> Vector3:
	var o := Vector3.ZERO; var L := Animal.ARML; var R := Animal.ARMR; var S := Animal.SPINE; var H := Animal.HIPS; var D := Animal.HEAD; var fl: bool = d.in_fray(id) and not d.hero(id).get("down", false); var c: String = d.hero(id).get("cls", "warrior"); var q: Array = acts.get(id, ["", 9.0, Vector3.ZERO]); var t: float = q[1]
	if d.hero(id).get("down", false) and d.fighting(): return o
	if fl or q[0] != "":   # стойка: колени мягкие, оружие впереди
		var br := sin(Time.get_ticks_msec() * 0.003 + id % 7); p[S].x -= 0.10; p[R] = Vector3(0.85 + 0.05 * br, -0.35, 0.18); p[Animal.FORER].x += 0.35; p[L] = Vector3(0.6, 0.35, -0.15); o.y -= 0.02 + 0.008 * br
	match q[0]:
		"hit":
			var w := _bump(t, 0.16, 0.20, 0.30); var a := _bump(t, 0.34, 0.42, 0.75) if t > 0.2 else 0.0
			if c in ["archer"]: p[L] = Vector3(1.45, 0.25, -0.1); p[R] = Vector3(1.35, -0.5 - 0.7 * w, 0.2); p[H].y += 0.35 * (w + a) * 0.5
			else: p[R] = Vector3(2.5 * w + 1.15 * a, -0.5 * w + 0.55 * a, 0.3 * w); p[S].y += -0.45 * w + 0.55 * a; p[S].x += 0.18 * w - 0.35 * a; p[H].x -= 0.18 * a
		"spin": var a := smoothstep(0.1, 0.7, t); p[H].y += a * TAU * 2.0 if t < 0.72 else 0.0; p[R] = Vector3(0.4, 0, -1.2); p[L] = Vector3(0.4, 0, 1.2)
		"cast": var a := _bump(t, 0.3, 0.6, 1.0); o.y += 0.10 * a; p[S].x += 0.24 * a; p[D].x += 0.22 * a; p[L] = Vector3(0.4 * a + 0.5, 0, 1.25 * a); p[R] = Vector3(2.4 * a + 0.5, 0, -0.2 * a)
		"throw": var w := _bump(t, 0.2, 0.26, 0.36); var a := _bump(t, 0.4, 0.46, 0.8) if t > 0.26 else 0.0; p[R] = Vector3(2.9 * w + 1.5 * a, 0, 0.3 * w); p[S].x += 0.25 * w - 0.25 * a
		"song": var a := _bump(t, 0.2, 1.1, 1.4); p[L] = Vector3(0.95 * a, 0.5 * a, -0.1); p[R] = Vector3(0.75 * a + 0.35 * a * sin(t * 22.0), -0.55 * a, 0.2); p[H].z += 0.12 * a * sin(t * 9.0); o.y += 0.03 * a * absf(sin(t * 9.0)); p[D].z += 0.12 * a * sin(t * 4.5)
		"guard": var a := _bump(t, 0.15, 0.9, 1.3); p[L] = Vector3(1.4 * a, 0.7 * a, 0); p[R] = Vector3(1.2 * a, -0.6 * a, 0); o.y -= 0.10 * a; p[S].x -= 0.15 * a
		"dodge": var u := clampf(t / 0.36, 0.0, 1.0); var a := sin(u * PI); o.y += 0.10 * a - 0.10 * (1.0 - absf(u * 2.0 - 1.0)); p[H].x -= u * TAU if t < 0.36 else 0.0; p[S].x -= 0.9 * a; p[D].x -= 0.5 * a; p[Animal.LEGL].x += 1.5 * a; p[Animal.LEGR].x += 1.5 * a; p[Animal.FOOTL].x -= 1.6 * a; p[Animal.FOOTR].x -= 1.6 * a
		"hurt": var a := exp(-t * 6.0); o.z += 0.16 * a; p[H].x += 0.32 * a; p[D].x += 0.4 * a; p[S].z += 0.2 * a * sin(t * 30.0)
	return o
# ---------- бой: выход на поле ----------
func at(who: int) -> Vector3:   # где сейчас стоит
	if who > 0: return d.pos(who)
	var o := body_of(who); return o.get_meta("at") if o else d.fray.spot_of(who)
func body_of(who: int) -> Node3D: return (P(who) as Node3D) if who > 0 else (fight.foes[-1 - who] as Node3D) if fight and -1 - who < fight.foes.size() else null
func _fight_on() -> void:
	if not d.fighting() or not ready_(): return
	if fight and fight.n != d.pub.fray.n: _fight_off()   # прошлый бой сменился новым без паузы
	var f: Dictionary = d.pub.fray; var fresh := fight.is_empty(); if fresh: fight = {"n": f.n, "foes": [], "spot": int(f.spot), "mine": false}
	if fresh and fight.spot >= 0: var s: Dictionary = land().spots[fight.spot]; for p: Puppet in s.get("pups", []) + ([s.pup] if s.has("pup") and (s.sc in ["boss"] or s.sc.begins_with("k_")) else []): p.visible = false
	if d.in_fray(d.me()) and not fight.mine:   # я в бою
		fight.mine = true; Snd.play("whoosh", -4.0); Snd.music(_battle(f), -12.0, 0.4); if f.boss: d.play._flash.color.a = 1.0; create_tween().tween_property(d.play._flash, "color:a", 0.0, 0.45)
		if is_instance_valid(fight.get("edge")): fight.edge.queue_free()
		fight.edge = _decal("edge", (f.at as Transform3D).origin, 0.0, float(f.R) + 0.5, Color("ffd890"), 0.7)
	while fight.foes.size() < f.foes.size():
		var i: int = fight.foes.size(); var k: String = f.foes[i].k; var o: Node3D
		if k == "clown": var c := Clown.new(); c.scale = Vector3.ONE * 2.2; c.target_evil = 1.0; o = c
		else: o = Puppet.make(k, float(Tale.FOES[k].s) * (1.25 if not Tale.FOES[k].get("boss", false) else 1.0))
		var q: Vector3 = d.fray.net[i][0] if i < d.fray.net.size() else f.foes[i].p; land().add_child(o); fight.foes.append(o); o.global_position = q; o.set_meta("at", q); o.rotation.y = (f.at as Transform3D).basis.get_euler().y + PI; boom(q + Vector3(0, 0.5, 0), Color("ffb060"), "smoke", 14)
		if f.foes[i].hp <= 0: o.visible = false
func _fight_off() -> void:
	if fight.is_empty(): return
	for o: Node3D in fight.foes: if is_instance_valid(o): o.queue_free()
	for q: Node in _tele: if is_instance_valid(q): q.queue_free()
	if is_instance_valid(fight.get("edge")): fight.edge.queue_free()
	if ready_() and fight.spot >= 0 and fight.spot < land().spots.size() and not fight.spot in d.pub.get("done", []): var s: Dictionary = land().spots[fight.spot]; for p: Puppet in s.get("pups", []) + ([s.pup] if s.has("pup") else []): p.visible = true
	fight = {}; acts = {}; _tele = []; _dead_t = {}; var m := d.play.me(); if m: m.push = Vector3.ZERO; m.strafe = false; m.side = 0.0; m.mute_keys = false; m.rate = 1.0; m.body.rotation.x = 0.0
# ---------- бой: зоны замаха на земле ----------
var _tele: Array = []
static var _tex := {}
static func _zone_tex(kind: String, ang := 0.0) -> Array:   # ring круг, cone веер вперёд, edge тонкая граница
	var key := "%s%.2f" % [kind, ang]; if key in _tex: return _tex[key]
	var n := 512 if kind == "edge" else 192; var im := Image.create(n, n, false, Image.FORMAT_RGBA8); var lt := Image.create(n, n, false, Image.FORMAT_RGB8)
	for y in n:
		for x in n:
			var v := Vector2(x + 0.5, y + 0.5) / n * 2.0 - Vector2.ONE; var r := v.length(); var a := 0.0; var w := 0.0
			if kind == "edge": a = 0.8 * smoothstep(0.012, 0.0, absf(r - 0.96)) * (0.35 + 0.65 * float(int((atan2(v.y, v.x) + PI) / TAU * 96.0) % 2))
			else:
				var g := 1.0; if kind == "cone": var q := absf(angle_difference(atan2(v.x, -v.y), 0.0)); g = smoothstep(ang + 0.02, ang - 0.02, q); w = smoothstep(0.07 / maxf(r, 0.1), 0.0, ang - q) * g
				a = smoothstep(1.0, 0.98, r) * g; w = maxf(w * a, smoothstep(0.90, 0.95, r) * a); a = a * (0.22 + 0.25 * r) + 0.55 * w
			im.set_pixel(x, y, Color(1, 1, 1, a)); lt.set_pixel(x, y, Color(a, a, a))
	im.generate_mipmaps(); lt.generate_mipmaps(); _tex[key] = [ImageTexture.create_from_image(im), ImageTexture.create_from_image(lt)]; return _tex[key]
func _decal(kind: String, p: Vector3, yaw: float, r: float, c: Color, a := 1.0, ang := 0.0) -> Decal:
	var q := Decal.new(); var x := _zone_tex(kind, ang); q.texture_albedo = x[0]; q.texture_emission = x[1]; q.emission_energy = 1.1; q.set_meta("c", c); _tint(q, a); q.size = Vector3(r * 2, 2.4 if kind != "edge" else 6.0, r * 2); q.cull_mask = 1; q.normal_fade = 0.45; q.upper_fade = 0.6; q.lower_fade = 0.6; land().add_child(q); q.global_position = p; q.rotation.y = yaw; return q
func _tint(q: Decal, a: float) -> void: var c: Color = q.get_meta("c"); q.modulate = Color(c.r * a, c.g * a, c.b * a, a)
func _warn(z: Array, sec: float, c: Color) -> void:   # заливка доходит до края в миг удара
	var a := _decal(z[0], z[1], z[2], z[3], c, 0.75, z[4]); var b := _decal(z[0], z[1], z[2], z[3], c.lightened(0.25), 0.9, z[4]); b.size = Vector3(0.05, 2.4, 0.05); var tw := b.create_tween(); tw.tween_property(b, "size", Vector3(float(z[3]) * 2, 2.4, float(z[3]) * 2), sec)
	_tele.append(a); _tele.append(b); await get_tree().create_timer(sec + 0.06).timeout
	for q: Decal in [a, b]:
		_tele.erase(q); if is_instance_valid(q): var t := q.create_tween(); t.tween_method(func(a_: float) -> void: _tint(q, a_), 0.8, 0.0, 0.18); t.tween_callback(q.queue_free)
# ---------- бой: удары ----------
func boom(p: Vector3, c: Color, kind: String, n := 18, k := 1.0) -> void:
	var g := Gfx.burst(Gfx.bits(n, 0.7 if kind != "smoke" else 1.3, Vector3.ONE * 0.18 * k, Vector3.UP, 2.6 * k, (Vector2(0.03, 0.5) if kind == "streak" else Vector2(0.5, 0.6) if kind in ["flame", "smoke"] else Vector2(0.22, 0.22)) * k, Color(c.r * 1.7, c.g * 1.7, c.b * 1.7, 0.55 if kind == "smoke" else 1.0), kind, Vector3(0, -2.0 if kind in ["star", "dot"] else 0.4, 0), 80.0)); land().add_child(g); g.global_position = p; get_tree().create_timer(2.4).timeout.connect(func() -> void: if is_instance_valid(g): g.queue_free())
func _fly(a: Vector3, b: Vector3, c: Color, sec: float, kind := "") -> void:   # искра или стрела летит дугой
	var n := Node3D.new(); land().add_child(n); n.global_position = a; if kind == "arrow": var m := Kit.kart("c_dspear"); m.scale = Vector3(0.6, 0.42, 0.6); m.rotation.x = -PI / 2; m.position.z = 0.2; n.add_child(m)
	else: var g := Gfx.bits(22, 0.35, Vector3.ONE * 0.05, Vector3.UP, 0.4, Vector2(0.28, 0.28), Color(c.r * 2, c.g * 2, c.b * 2), "dot"); g.local_coords = false; n.add_child(g); var l := OmniLight3D.new(); l.light_color = c; l.light_energy = 2.0; l.omni_range = 4.0; n.add_child(l)
	var h := 0.5 if kind == "arrow" else 0.8; var tw := n.create_tween(); tw.tween_method(func(u: float) -> void:
		var q := a.lerp(b, u) + Vector3(0, sin(u * PI) * h, 0); var v := q - n.global_position; if v.length() > 0.01: n.look_at(q + v, Vector3.UP if absf(v.normalized().y) < 0.95 else Vector3.RIGHT)
		n.global_position = q, 0.0, 1.0, sec); tw.tween_callback(n.queue_free)
func _foe_act(who: int, a: String) -> void:
	var o := body_of(who); if o is Puppet: (o as Puppet).play(a)
	elif o is Clown: (o as Clown).pose = {"hit": "scare", "cast": "point_l", "hurt": "laugh", "die": "bow"}.get(a, "float"); (o as Clown).rage = 1.0 if a == "hit" else 0.3
func blow(e: Dictionary) -> void:
	if fight.is_empty() or not ready_(): return
	var by: int = e.by; var who := body_of(by); if who == null: return
	if e.act == "wind":
		_foe_act(by, "wind" if (e.zone as Array).is_empty() or e.zone[0][0] == "cone" else "cast"); var wc := Color(LOOK["storm_" if e.sk == "storm" else e.sk][0]) if e.sk in LOOK else Color("ff6a4a"); for z: Array in e.zone: _warn(z, float(e.sec), wc.lerp(Color("ff4a2a"), 0.55))
		if e.sk != "": Snd.at("wind", who, -8.0, 1.5)
		return
	if e.act == "roll": d.ui.cast(e, who); return
	if e.act == "stop": _foe_act(by, "hurt"); return
	if e.act == "dodge": if by != d.me(): act(by, "dodge", P(by).velocity); Snd.at("d_roll", who, -6.0)
	if e.act == "dodge": return
	var hits: Array = e.hits; var c: String = d.hero(by).get("cls", "") if by > 0 else ""; var sk: String = e.get("sk", ""); if sk == "storm" and by < 0: sk = "storm_"
	var far := c in FAR or sk in LOOK; var tgt := Vector3.ZERO; var aimed: Array = hits.filter(func(q: Array) -> bool: return q[0] != by and body_of(q[0]) != null)
	if aimed: tgt = at(aimed[0][0])
	elif int(e.get("to", 0)) != 0 and body_of(e.to): tgt = at(e.to)
	var a: String = e.act; var hold := 0.36; var chest := who.global_position + Vector3(0, 0.8, 0)
	if a in ["hit", "cast", "throw", "song", "spin", "guard"]:
		if by > 0:
			act(by, a, tgt); if tgt != Vector3.ZERO and a != "spin": var v := tgt - who.global_position; if Vector2(v.x, v.z).length() > 0.3 and not (by == d.me() and P(by).first): P(by).body.rotation.y = atan2(-v.x, -v.z)
		elif a == "hit": _foe_act(by, "hit"); if who is Puppet: (who as Puppet).at = 0.16
	elif a in ["item", "env"]:
		act(by, "throw" if a == "env" or Tale.ITEMS.get(e.get("item", ""), {}).has("blast") else "cast")
	elif a == "call": _foe_act(by, "cast"); Snd.at("groan2", who, 2.0)
	if e.has("n") and not e.has("shown"): d.ui.toss(who, int(e.n), int(e.b), int(e.get("ac", 0)), by < 0); Snd.at("click", who, -4.0 if by > 0 else -10.0, 1.5)
	if a == "hit": Snd.at("q_arrow" if c == "archer" else "d_swing" if c != "paladin" and not Tale.FOES.get(d.fray.foe(by).k if by < 0 else "", {}).get("boss", false) else "d_big", who, -2.0)
	if a == "guard": Snd.at("d_block", who, -8.0, 0.8)
	if sk in LOOK or (far and a == "hit"):
		var q: Array = LOOK.get(sk, [{"mage": "8ab0ff", "archer": "ffe0a0", "cleric": "ffe9a0", "bard": "ff8ad8", "alchemist": "a0ff70"}.get(c, "ffffff"), "star", "", 1]); hold = 0.62 if q[3] else 0.5; var col := Color(q[0]); if q[2] != "": Snd.at(q[2], who, 0.0, randf_range(0.93, 1.07))
		if q[3] and (by > 0 or e.get("zone", []).is_empty()):
			for h: Array in aimed: _fly(chest, at(h[0]) + Vector3(0, 0.7, 0), col, 0.42, "arrow" if c == "archer" else "")
		else: boom(chest, col, q[1], 22); Gfx.ring(who, 1.6, col, 0.6)
	if by < 0:   # враг уже отмахнул своё: удар ложится сразу
		hold = 0.05 if e.get("zone", []) or not Tale.FOES[d.fray.foe(by).k].sp in ["pins"] else 0.0
		for z: Array in e.get("zone", []):
			var zc := Color(LOOK[sk][0]) if sk in LOOK else Color("ff8a50"); _shake = maxf(_shake, 0.35 if d.pos(d.me()).distance_to(z[1]) < float(z[3]) + 3.0 else 0.0); for x in (3 if z[0] == "ring" else 5): var u := (x + 0.5) / (3 if z[0] == "ring" else 5); boom((z[1] as Vector3) + (Vector3(sin(x * 2.1), 0, cos(x * 2.1)) * float(z[3]) * 0.5 if z[0] == "ring" else Basis(Vector3.UP, z[2]) * Vector3(sin(x * 9.0) * u * float(z[3]) * tan(minf(1.0, z[4])) * 0.6, 0, -u * float(z[3]))) + Vector3(0, 0.4, 0), zc, LOOK[sk][1] if sk in LOOK else "smoke", 14, 1.5)
		if c == "" and d.fray.foe(by).k == "pin" and sk == "" and tgt != Vector3.ZERO: _fly(chest, tgt + Vector3(0, 0.6, 0), Color("d0d8e0"), 0.14, "arrow"); hold = 0.12
	var bang: Vector3 = who.global_position + (P(by).body.global_basis * Vector3(0, 0.4, -3.0) if by > 0 else Vector3.ZERO)
	if e.get("item", "") != "" and Tale.ITEMS[e.item].has("blast"): hold = 0.55; _fly(chest, bang, Color("ffb040"), 0.5)
	await get_tree().create_timer(hold).timeout
	if fight.is_empty() or not d.here() or not d.fighting() or not is_instance_valid(who): return
	var col := Color(LOOK[sk][0]) if sk in LOOK else Color("fff0c8")
	if a == "env" and hits.size() > 0 and hits[0][0] < 0: var mid := at(hits[0][0]); _shake = 0.9; Snd.at("d_slam", who, 4.0); for i in 6: boom(mid + Vector3(randf_range(-2, 2), 0.3, randf_range(-1, 1)), Color("c8b090"), "smoke", 8, 1.6)
	if e.get("item", "") != "" and Tale.ITEMS[e.item].has("blast"): boom(bang, Color("ff9a30"), "flame", 40, 2.0); Snd.at("r_blast", who, 2.0); _shake = 0.9
	if sk == "storm": for h: Array in aimed: _bolt(at(h[0]))
	for h: Array in hits: _land(h, by, col, sk)
	for w: int in e.get("dead", []):
		if body_of(w) == null: continue
		if w < 0: _foe_act(w, "die"); Snd.at("rip", body_of(w), 0.0, 1.1); _dead_t[w] = 0.0
		else: Snd.at("gasp", P(w), 2.0, 0.9); boom(P(w).position + Vector3(0, 0.6, 0), Color("fff4e0"), "dot", 30)
	if e.get("gold", 0) > 0: Snd.at("q_coin", who); d.ui.pop(chest + Vector3(0, 0.8, 0), "+%d монет" % e.gold, Color("ffd24a"))
func _bolt(p: Vector3) -> void:
	var im := ImmediateMesh.new(); im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP); var x := Vector3.ZERO; var r := cam.global_basis.x
	for i in 12: var q := p + Vector3(0, (11 - i) * 0.8, 0) + x; im.surface_add_vertex(q - r * 0.05); im.surface_add_vertex(q + r * 0.05); x = Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.4, 0.4)) if i < 10 else Vector3.ZERO
	im.surface_end(); var m := MeshInstance3D.new(); m.mesh = im; var t := StandardMaterial3D.new(); t.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; t.albedo_color = Color(3.0, 3.4, 5.0); t.cull_mode = BaseMaterial3D.CULL_DISABLED; m.material_override = t; land().add_child(m); boom(p + Vector3(0, 0.3, 0), Color("b0c8ff"), "star", 16); get_tree().create_timer(0.16).timeout.connect(m.queue_free); _shake = 0.6
func _land(h: Array, by: int, col: Color, sk: String) -> void:
	var o := body_of(h[0]); if o == null: return
	var p := o.global_position + Vector3(0, 0.7 if h[0] > 0 else minf(1.6, (o as Puppet).tall() * 0.55) if o is Puppet else 1.4, 0); var up := p + Vector3(0, 0.8 if h[0] > 0 else 1.05, 0)
	match h[2]:
		"miss": d.ui.pop(up, "мимо", Color(1, 1, 1, 0.8)); Snd.at("d_roll", o, -8.0, 1.3)
		"dodge": d.ui.pop(up, "уворот!", Color("a8f0ff")); Snd.at("d_roll", o, -6.0, 1.5)
		"block": d.ui.pop(up, "блок", Color("c8d8ff")); Snd.at("d_block", o, -2.0); boom(p, Color("ffe0a0"), "star", 10)
		"hit", "crit", "burn":
			var big: bool = h[2] == "crit"; d.ui.pop(up, "-%d" % h[1], Color("ffcf40") if big else Color("ff8a70") if h[0] > 0 else Color.WHITE, 1.6 if big else 1.0, h[3] if h.size() > 3 else []); boom(p, col, LOOK[sk][1] if sk in LOOK else "star", 26 if big else 12, 1.3 if big else 0.9); Snd.at("d_hit2" if big else "d_hit", o, 0.0, randf_range(0.92, 1.1)); _shake = maxf(_shake, 0.7 if big else 0.28)
			if big: Gfx.flash(o, Color("ffd890"), 4.0, 5.0)
			if h[0] > 0:
				act(h[0], "hurt"); if h[0] == d.me(): d.ui.sting()
			elif d.fray.foe(h[0]).hp > 0: _foe_act(h[0], "hurt")
		"heal": d.ui.pop(up, "+%d" % h[1], Color("8dffb0"), 1.0, h[3] if h.size() > 3 else []); boom(p, Color("8dffb0"), "star", 14)
		"rise": d.ui.pop(up, "Снова в строю!", Color("b0ffd0")); boom(p, Color("b0ffd0"), "star", 26); Snd.at("q_heal", o)
		"ward": boom(p, Color("8ac8ff"), "star", 14); d.ui.pop(up, "щит", Color("a8d8ff"))
		"stun": d.ui.pop(up, "обездвижен", Color("ffe0a0"))
		"sleep": d.ui.pop(up, "Z-z-z", Color("c0a8ff"))
		_: boom(p, Color("ffe9a0"), "star", 12); d.ui.pop(up, {"aid": "+4 к удару", "bless": "+3 к броскам", "march": "+3 к урону"}.get(h[2], ""), Color("ffe9a0"))
# ---------- разговор ----------
func spot() -> Dictionary: var i := int(d.talk.get("i", -1)); return land().spots[i] if ready_() and i >= 0 and i < land().spots.size() else {}
func hail() -> void:   # житель заговорил: рот, лепет и поворот к гостю
	var s := spot(); if s.is_empty(): return
	var sec := clampf(String(d.talk.t).length() * 0.045, 1.2, 6.0); var m := d.play.me(); var v: Vector3 = s.p - m.position; m.yaw = atan2(-v.x, -v.z); m.body.rotation.y = m.yaw
	if s.has("pup") and is_instance_valid(s.pup) and s.pup.visible: s.pup.say(sec); _chirp(s.pup, sec)
func _chirp(o: Puppet, sec: float) -> void:
	var k := clampf(1.05 / maxf(0.7, o.tall()), 0.55, 1.35) * (0.9 + 0.05 * (o.kind.hash() % 5)); var t := 0.0
	while t < sec and is_instance_valid(o) and o.is_inside_tree() and o.chat > 0.0: Snd.at("talk%d" % (randi() % 8), o, -3.0, k * randf_range(0.92, 1.1)); var w := randf_range(0.11, 0.24); t += w; await get_tree().create_timer(w).timeout
# ---------- каждый кадр ----------
var greet := false
func giant(sec: float) -> void:   # ведущий выглядывает из-за гор
	if not ready_() or land().where != "world" or cam == null: return
	var c := get_viewport().get_camera_3d(); if c and _giant <= 0.0: _gdir = -c.global_basis.z; _gdir.y = 0; _gdir = _gdir.normalized()
	_giant = maxf(_giant, sec + 1.2)
func _process(dt: float) -> void:
	if not d.here() or cam == null or not is_instance_valid(cam): return
	var me := d.play.me(); if me == null: return
	for k: int in acts: acts[k][1] += dt; if acts[k][1] > 1.5: acts[k][0] = ""
	_shake = move_toward(_shake, 0.0, dt * 1.6); _spin += dt; var ft: Array = []
	for id: int in d.play.players:
		var p := P(id); ft.append(p.position); var h := d.hero(id); var dn: bool = h.get("down", false) and d.fighting(); var b: Dictionary = h.get("buff", {}); var k := 1.32 if b.has("big") else 0.66 if b.has("small") else 1.0; p.body.scale = p.body.scale.lerp(Vector3.ONE * k, 1.0 - exp(-4.0 * dt)); p.tall = p.body.scale.x; p.eye = 0.86 * p.body.scale.x
		if d.phase == "play": p.pose = "dead" if dn else ""; p.body.rotation.x = lerpf(p.body.rotation.x, 1.45 if dn else 0.0, 1.0 - exp(-8.0 * dt)); if dn: p.body.position.y = 0.12
		wield(gear.get(id, {}).get("n", []), d.in_fray(id), not p.body.first_person)
	if ready_(): land().feet = ft; if land()._jobs.is_empty() and land().life == null: land().life = Locals.make(land(), d); land().W.add_child(land().life)
	_people(dt, me); _fighters(dt); _host(dt); _view(dt, me)
	var ph := d.phase; var free := false; var fr: bool = ph == "play" and d.in_fray(d.me()); free = d.ui.busy() or d.play.stopped(); me.frozen = ph in ["tale", "over"] or d.ui.busy() or (fr and (d.hero(d.me()).down or d.fray.st(d.me()).has("stun") or (d.pub.fray.turn == "intro" and d.pub.fray.boss)))
	me.mute_keys = fr; me.strafe = fr and not d.hero(d.me()).down; me.side = move_toward(me.side, 0.78 if fr else 0.0, dt * 1.8); me.rate = float(d.fray.can(d.me()) or d.hand._push > 0.0 or not d.fray.live()) if fr else 1.0
	if fr and d.pub.fray.boss and d.pub.fray.turn != "end" and not d.hero(d.me()).down: var c0: Vector3 = d.pub.fray.at.origin; var g := Vector2(me.position.x - c0.x, me.position.z - c0.z); if g.length() > float(d.pub.fray.R) + 0.4: g = g.normalized() * (float(d.pub.fray.R) + 0.4); me.position.x = c0.x + g.x; me.position.z = c0.z + g.y   # от хозяина подземелья не уйти
	me.lock_third = d.in_fray(d.me()) or ph in ["tale", "over"] or _duo_on; me.pace = Vector2(Player.WALK, Player.RUN) * (1.28 if d.hero(d.me()).get("buff", {}).has("wind") else 1.12)
	if ph == "tale": free = d.play.stopped()
	if not me.bot and DisplayServer.window_is_focused(): var want := Input.MOUSE_MODE_VISIBLE if free or ph == "over" else Input.MOUSE_MODE_CAPTURED; if Input.mouse_mode != want: Input.mouse_mode = want
	if ph == "play" and me.position.y > -60.0 and ready_() and not me.pin.is_valid() and me.position.y < land().high(me.position.x, me.position.z) - 4.0: me.place(land().on_land(me.position) + Vector3(0, 0.6, 0), me.yaw)
	if ph == "play" and not d.in_fray(d.me()): _tune(dt, me)
const AIR := {"village": "m_qvillage", "forest": "m_qforest", "swamp": "m_qswamp", "grave": "m_qgrave", "castle": "m_qpalace", "cave": "m_qrock", "shroom": "m_qshroom", "field": "m_quest", "snow": "m_qsnow"}
var _air := ""
var _airt := 0.0
func _battle(f: Dictionary) -> String:   # у каждого хозяина своя тема, простые бои зависят от места и погоды
	var k: String = f.foes[0].k; for e: Dictionary in f.foes: if Tale.FOES[e.k].get("boss", false): k = e.k
	var own: String = {"queen": "m_qqueen", "tailor": "m_qtailor", "drag": "m_qboss", "clown": "m_qclown"}.get(k, "")
	return own if own else "m_qboss" if f.boss else "m_qfight3" if land().where == "deep" else "m_qfight" if (land().mood == "day") == (absi(int(f.spot)) % 3 != 0) else "m_qfight2"
func _tune(dt: float, me: Player) -> void:   # музыка места: край, погода, подземелье, загадка рядом
	_airt -= dt; if _airt > 0.0 or land().plan.is_empty(): return
	_airt = 0.5; var slow := 1.0; var p := me.position; var n := "m_quest"; var pl: Dictionary = land().plan
	if land().where == "deep":
		n = "m_qcave"
		for D: Dictionary in pl.deeps: if absf(p.x - D.at.x) < 128.0: n = {"cave": "m_qcave", "castle": "m_qcastle", "crypt": "m_qcrypt"}.get(D.th, n)
	elif land().where == "world": var t := Atlas.tile(p); var nt: bool = land().mood == "night"; n = "m_qstorm" if land().mood == "storm" else "m_qriddle" if t < 0 else "m_qnight" if nt and pl.tiles[t] in ["village", "field", "forest"] else AIR.get(pl.tiles[t], "m_quest"); slow = 0.94 if nt and n != "m_qnight" else 1.0
	for s: Dictionary in land().spots:
		if (s.sc.begins_with("k_") or s.sc in ["lever", "riddle"]) and not int(s.id) in d.pub.get("done", []) and p.distance_to(s.p) < (11.0 if _air == "m_qriddle" else 8.0): n = "m_qriddle"
	if n != _air: _air = n; _airt = 2.5
	Snd.music(n, -15.0 if slow == 1.0 else -17.0, 2.2); if Snd._mus: Snd._mus.pitch_scale = slow   # ночью край поёт ниже и тише
func _people(_dt: float, me: Player) -> void:
	if not ready_(): return
	for s: Dictionary in land().spots:
		if not s.has("pup") or not is_instance_valid(s.pup) or not s.pup.is_visible_in_tree(): continue
		if not s.pup.has_meta("yaw"): s.pup.set_meta("yaw", s.pup.rotation.y)
		var tv: Vector3 = me.position - s.pup.global_position; var near: bool = _duo_on and int(s.id) == _duo_i; s.pup.rotation.y = lerp_angle(s.pup.rotation.y, atan2(-tv.x, -tv.z) - (s.pup.get_parent() as Node3D).global_rotation.y if near else float(s.pup.get_meta("yaw")) + (PI if s.get("job", 0.0) > 0.0 and s.folk in ["bear", "beaver"] else 0.0), 1.0 - exp(-5.0 * _dt)); if s.get("folk", "") != "": _craft(s, _dt, near or me.position.distance_to(s.p) < 4.5)
		var g: float = me.position.distance_to(s.p); if g > 9.0: s.pup.look_to(s.pup.global_position - s.pup.global_basis.z * 3.0 + Vector3(0, 0.8, 0)); continue
		s.pup.look_to(me.position + Vector3(0, 0.8, 0)); if g < 5.0 and s.get("folk", "") != "" and not s.get("hi", false): s.hi = true; s.pup.play("cheer"); get_tree().create_timer(1.2).timeout.connect(func() -> void: if is_instance_valid(s.pup) and s.pup.act == "cheer": s.pup.play(""))
func _craft(s: Dictionary, dt: float, seen: bool) -> void:   # у каждого жителя своё занятие, пока никто не подошёл
	var p: Puppet = s.pup; s.job = -1.0 if seen else float(s.get("job", -3.0)) + dt; if seen or s.job < 0.0: p.pose = "idle"; return
	var u := fmod(float(s.job), 14.0); match String(s.folk):
		"bear", "beaver":   # кузнец и плотник стучат молотом
			if u > 9.0: p.pose = "think" if u > 11.5 else "idle"
			elif float(s.job) >= float(s.get("beat", 0.0)): s.beat = float(s.job) + 1.15; p.play("hit"); get_tree().create_timer(0.2).timeout.connect(func() -> void: if is_instance_valid(p) and p.is_visible_in_tree(): Snd.at("d_block" if s.folk == "bear" else "s_chop", p, -13.0, randf_range(0.95, 1.1)); if s.folk == "bear": boom(p.global_position - p.global_basis.z * 0.75 + Vector3(0, 0.75, 0), Color("ffb050"), "dot", 7))
		"owl": p.pose = "think" if u < 9.0 else "idle"
		"cat": p.pose = "wave" if u < 2.0 else "clap" if u > 8.0 and u < 10.0 else "idle"
		"mole": p.pose = "laugh" if u < 1.6 else "point" if u > 7.0 and u < 9.5 else "idle"
		"hedge": p.pose = "sweep" if u < 8.0 else "idle"
		_: p.pose = "idle"
func _fighters(dt: float) -> void:
	if fight.is_empty() or not d.fighting(): return
	if is_instance_valid(fight.get("edge")): var c0: Vector3 = d.pub.fray.at.origin; var me := d.pos(d.me()); var ea := 0.12 + 0.88 * smoothstep(float(d.pub.fray.R) - 4.5, float(d.pub.fray.R) - 0.5, Vector2(me.x - c0.x, me.z - c0.z).length()); _tint(fight.edge, ea)
	for i in fight.foes.size():
		var o: Node3D = fight.foes[i]; var w: int = -1 - i; if not is_instance_valid(o) or i >= d.pub.fray.foes.size(): continue
		var live_: bool = d.pub.fray.foes[i].hp > 0; var was: Vector3 = o.get_meta("at"); var q := was; var k := 1.0 - exp(-14.0 * dt)
		if i < d.fray.net.size() and live_: q = was.lerp(d.fray.net[i][0], k); o.rotation.y = lerp_angle(o.rotation.y, d.fray.net[i][1], k)
		o.set_meta("at", q); o.global_position = q + (Vector3(0, 1.6, 0) if o is Clown else Vector3.ZERO); var me := d.fray.F().foes[i] as Dictionary; var see := d.pos(d.me()) + Vector3(0, 0.8, 0)
		if o is Clown: (o as Clown).look_at_pos = see
		if o is Puppet: var v := Vector2(q.x - was.x, q.z - was.z).length() / maxf(dt, 0.001); (o as Puppet).speed = lerpf((o as Puppet).speed, clampf(v / 2.2, 0.0, 1.0) if live_ and not me.st.has("sleep") else 0.0, 1.0 - exp(-9.0 * dt)); (o as Puppet).look_to(see)
		if w in _dead_t: _dead_t[w] += dt; if _dead_t[w] > 1.3: o.visible = false; boom(o.global_position + Vector3(0, 0.3, 0), Color("fff4e0"), "smoke", 10); _dead_t.erase(w)
func _host(dt: float) -> void:   # Хохотун: речь одна на всех телах
	var L: Array = d.play._line; var on := L.size() > 0; if on: cl.voice(L[0], L[1])
	else: cl.talk = 0.0
	cl.pose = d.play.clown.pose if on else "juggle" if fmod(_spin, 20.0) > 15.0 and land().where == "study" else "float"; cl.target_evil = d.play.clown.target_evil if on else 0.0
	var study := land().where == "study"; _giant -= dt
	if study: cl.visible = true; cl.scale = Vector3.ONE * 1.6; cl.position = QuestPlace.STUDY + Vector3(sin(_spin * 0.6) * 0.35, 1.35 + 0.12 * sin(_spin * 1.3), -3.15); cl.rotation.y = PI; cl.look_at_pos = d.play.me().position + Vector3(0, 0.8, 0) if tt < 0.0 else QuestPlace.STUDY + Vector3(0, 1, 2); _rise = 0.0; return
	_rise = move_toward(_rise, 1.0 if _giant > 0.0 else 0.0, dt * 0.9); cl.visible = _rise > 0.01 and land().where == "world"; if not cl.visible: return
	cl.scale = Vector3.ONE * 92.0; var e := smoothstep(0.0, 1.0, _rise); cl.position = _gdir * 195.0 + Vector3(0, lerpf(-190.0, lerpf(-44.0, 2.0, clampf(get_viewport().get_camera_3d().global_position.y / 26.0, 0.0, 1.0)), e) + sin(_spin) * 2.0, 0); cl.rotation.y = atan2(_gdir.x, _gdir.z); cl.look_at_pos = get_viewport().get_camera_3d().global_position
	for q: Clown in [cl]: if q._wisp: q._wisp.visible = false
func _clear(a: Vector3, b: Vector3) -> Vector3:   # камера не залезает в стену
	var sp := land().get_world_3d().direct_space_state; var q := PhysicsRayQueryParameters3D.create(a, b, 1); var r := sp.intersect_ray(q); if r: b = a.lerp(r.position, 0.88)
	if b.y > -50.0: b.y = maxf(b.y, land().high(b.x, b.z) + 0.45)
	return b
# ---------- разговор: оба в кадре, на уровне глаз ----------
var _duo_on := false
var _duo_t := 0.0
var _duo_f := 60.0
var _duo_first := false      # смотрел из глаз: вернуть после разговора
var _duo_side := 1.0
var _duo_a := Vector2(0.52, 0.0)   # угол вокруг пары и лишняя высота
var _duo_i := -1             # с каким местом говорим: помним и пока катится кубик
func _chat() -> bool:
	if d.talk and spot(): return true
	return _duo_on and d.roll.size() > 0 and d.roll.by == d.me() and not d.fighting() and _duo_i < land().spots.size()
func _duo(me: Player) -> Array:   # [откуда, куда, угол]
	if d.talk: var i := int(d.talk.i); if i != _duo_i or not _duo_on: _duo_i = i; _side(me)
	if not _duo_on: _duo_on = true; _duo_first = me.first; _snap = true
	_duo_t = 0.0; var s: Dictionary = land().spots[_duo_i]; var pup: Puppet = s.pup if s.has("pup") and is_instance_valid(s.pup) and s.pup.is_visible_in_tree() else null; var N: Vector3 = pup.global_position if pup else s.p; var tl := pup.tall() if pup else 1.1; var v := N - me.position; v.y = 0.0; var l := maxf(v.length(), 0.6); v = v.normalized() if v.length() > 0.05 else -me.body.global_basis.z; var r := Vector3(-v.z, 0, v.x) * _duo_side
	var mid := me.position.lerp(Vector3(N.x, me.position.y, N.z), 0.54); var from := _seat(mid, v, r, l, tl); from = _clear(mid + Vector3(0, 0.9, 0), from)
	var hd := mid + Vector3(0, 0.80 + maxf(0.0, tl - 1.3) * 0.35 + (N.y - me.position.y) * 0.5, 0); var g := Vector2(hd.x - from.x, hd.z - from.z).length(); return [from, hd - Vector3(0, tan(deg_to_rad(8.0)) * g, 0), 43.0]   # головы выше листа с ответами
func _seat(mid: Vector3, v: Vector3, r: Vector3, l: float, tl: float) -> Vector3: var a := _duo_a.x + sin(_spin * 0.3) * 0.03; return mid + (r * cos(a) - v * sin(a)) * (1.65 + l * 0.64 + maxf(0.0, tl - 1.3) * 1.5) + Vector3(0, 0.98 + _duo_a.y + maxf(0.0, tl - 1.3) * 0.25, 0)   # сбоку и чуть со стороны героя: лицо жителя видно лучше
func _side(me: Player) -> void:   # с какой стороны ничего не заслоняет
	var s: Dictionary = land().spots[_duo_i]; var v: Vector3 = s.p - me.position; v.y = 0.0; v = v.normalized(); var best := -1.0; var sp := land().get_world_3d().direct_space_state
	var l: float = maxf(0.6, Vector2(s.p.x - me.position.x, s.p.z - me.position.z).length()); var mid := me.position.lerp(Vector3(s.p.x, me.position.y, s.p.z), 0.54); var tl: float = s.pup.tall() if s.has("pup") and is_instance_valid(s.pup) else 1.1
	var pick := _duo_a; var ps := 1.0
	for w: Vector3 in [Vector3(0.52, 0, 0), Vector3(0.20, 0, 0.1), Vector3(0.85, 0.15, 0.15), Vector3(0.52, 0.55, 0.25), Vector3(1.05, 0.65, 0.35), Vector3(-0.35, 0.3, 0.45)]:   # углы от любимого к запасным
		for q: float in [1.0, -1.0]:
			_duo_a = Vector2(w.x, w.y); var c := _seat(mid, v, Vector3(-v.z, 0, v.x) * q, l, tl); var open := -w.z
			for a: Vector3 in [mid + Vector3(0, 0.9, 0), me.position + Vector3(0, 0.75, 0), s.p + Vector3(0, 0.80, 0)]: var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(c, a, 1)); open += 1.0 if h.is_empty() or a.distance_to(h.position) < 0.35 else 0.3 * c.distance_to(h.position) / c.distance_to(a)
			if open > best + 0.01: best = open; ps = q; pick = _duo_a
	_duo_a = pick; _duo_side = ps
var _hid: Array[Node3D] = []
func _aside_off() -> void:
	for n in _hid: if is_instance_valid(n): n.visible = true
	_hid.clear()
func _aside(me: Player) -> void:   # кто встал между камерой и говорящими, на время разговора не рисуется
	for n in _hid: if is_instance_valid(n): n.visible = true
	_hid.clear(); if not _duo_on or _duo_i < 0: return
	var L: Array[Node3D] = []; for id: int in d.play.players: if id != d.me(): L.append(P(id))
	if land().life: for f: Dictionary in land().life.folk: L.append(f.p)
	var c := cam.global_position; var N: Vector3 = land().spots[_duo_i].p
	for n in L:
		if not n.visible: continue
		var q := n.global_position; for t: Vector3 in [me.position, N]:
			var u := Vector2(t.x - c.x, t.z - c.z); var w := Vector2(q.x - c.x, q.z - c.z); var k := w.dot(u) / maxf(0.01, u.length_squared()); if k < 0.93 and k > -0.2 and (w - u * k).length() < 0.62 and not n in _hid: _hid.append(n); n.visible = false
func _duo_off(me: Player) -> void: if _duo_on: _aside_off(); _duo_on = false; _duo_i = -1; me.body.visible = true; me.lock_third = false; me.first = _duo_first
func _view(dt: float, me: Player) -> void:
	var use := false; var p := Vector3.ZERO; var to := Vector3.ZERO; var k := 4.0; var fov := 62.0
	if d.phase == "tale":
		if tt >= 0.0: tt += dt; tt = lerpf(tt, 34.0 - d.left, 0.08) if d.left > 0.0 and absf(tt - 34.0 + d.left) < 6.0 else tt; _film()
		else: d.play._flash.color = Color.BLACK
		return
	if d.phase == "wait" and greet: use = true; var a := 0.25 * sin(_spin * 0.25); p = QuestPlace.STUDY + Vector3(sin(a) * 2.0, 1.75, cos(a) * 1.75); to = QuestPlace.STUDY + Vector3(0, 1.75, -2.2); fov = 48.0
	elif d.phase == "over" and ready_(): use = true; var a := 0.65 + sin(_spin * 0.2) * 0.16; var far := 6.7 + d.crew().size() * 0.22; p = Vector3(sin(a) * far, 1.75, cos(a) * far); to = Vector3(sin(0.65) * 3.1, 1.75 - (far - 3.1) * 0.54, cos(0.65) * 3.1); k = 2.0
	elif d.in_fray(d.me()) and fight and d.pub.fray.turn == "intro" and d.pub.fray.boss:   # хозяин подземелья показывается сам
		use = true; var T: Transform3D = d.pub.fray.at; var a := sin(_spin * 0.35); var big := 2.4 if body_of(-1) is Clown else 0.0; p = _clear(T * Vector3(0, 1.7, 0.4), T * Vector3(a * 1.6, 0.9 + big * 0.3, 1.7 + big)); to = at(-1) + Vector3(0, 1.5 + big * 0.8, 0); k = 3.0
	elif d.in_fray(d.me()) and fight and d.hero(d.me()).get("down", false):   # лежу и смотрю, как друзья стараются
		use = true; var a := _spin * 0.25; var o := me.position; p = _clear(o + Vector3(0, 1.0, 0), o + Vector3(sin(a) * 3.4, 2.5, cos(a) * 3.4)); to = o.lerp(d.pub.fray.at.origin, 0.25) + Vector3(0, 0.5, 0); k = 2.5
	elif d.phase == "play" and _chat(): use = true; var q := _duo(me); p = q[0]; to = q[1]; fov = q[2]; k = 5.5
	if not use:
		if _duo_on and cam.current and d.phase == "play" and not d.fighting():   # возвращаемся в глаза или за спину плавно
			_duo_t += dt; var w := smoothstep(0.0, 0.45, _duo_t); cam.global_transform = _eye.interpolate_with(me.cam.global_transform, w); cam.fov = lerpf(_duo_f, me.cam.fov, w); me.body.visible = cam.global_position.distance_to(me.position + Vector3(0, 0.8, 0)) > 0.75; if w < 1.0: return
		_duo_off(me); if cam.current and d.phase in ["play", "wait"]: me.cam.current = true
		if me.cam == null: return
		if _shake > 0.0: me.cam.h_offset = sin(_spin * 91.0) * 0.04 * _shake; me.cam.v_offset = cos(_spin * 77.0) * 0.04 * _shake
		else: me.cam.h_offset = 0.0; me.cam.v_offset = 0.0
		_snap = true; return
	if _duo_on and not _chat(): _duo_off(me)
	var T2 := Transform3D(Basis.looking_at(to - p, Vector3.UP), p); if _snap or not cam.current: _eye = me.cam.global_transform if _duo_on else T2; cam.fov = me.cam.fov if _duo_on else fov; _snap = false
	_eye = _eye.interpolate_with(T2, 1.0 - exp(-k * dt)); cam.global_transform = _eye; cam.fov = lerpf(cam.fov, fov, 1.0 - exp(-4.0 * dt)); if _shake > 0.0: cam.h_offset = sin(_spin * 91.0) * 0.05 * _shake; cam.v_offset = cos(_spin * 77.0) * 0.05 * _shake
	else: cam.h_offset = 0.0; cam.v_offset = 0.0
	if _duo_on: me.body.visible = cam.global_position.distance_to(me.position + Vector3(0, 0.8, 0)) > 0.75   # выезжаем из своих глаз, не сквозь затылок
	_aside(me); _duo_f = cam.fov; if not cam.current: cam.current = true
# ---------- вступление: стол, карта, облака, долина ----------
func _film() -> void:
	var s := QuestPlace.STUDY; var T := tt; var st: Dictionary = Tale.STORIES[d.pub.story]; var p: Vector3; var to: Vector3; var fov := 58.0; var tale_: float = Snd.lines[st.voice].len; var A := 1.2; var B := A + tale_ + 0.4; var E := B + 2.9
	if T > A and not _held: _held = true; if d.phase == "tale": d.play.speak(st.voice, "talk", 0.0)
	if T < A: _held = false
	var ln: Array = Snd.lines[st.voice].env; var act2 := A + tale_ * 0.62
	if T < E:
		if T < A + tale_ * 0.30: var u := T / (A + tale_ * 0.30); var a := lerpf(0.55, -0.35, smoothstep(0.0, 1.0, u)); p = s + Vector3(sin(a) * 4.2, 2.35, cos(a) * 3.7); to = s + Vector3(0, 1.35, -1.6)
		elif T < B:
			var u := (T - A - tale_ * 0.30) / (tale_ * 0.7 + 0.4); var a := lerpf(-0.9, 0.5, u); p = s + Vector3(sin(a) * 1.15, lerpf(1.75, 1.28, u), cos(a) * 1.15); to = s + Vector3(0, 0.86 if T < act2 - 0.6 else lerpf(0.86, 1.02, smoothstep(0.0, 0.8, T - act2 + 0.6)), 0); fov = lerpf(50.0, 42.0 if T < act2 else 46.0, u)
		else: var u := clampf((T - B) / (E - B), 0.0, 1.0); var q := u * u * u; p = s + Vector3(0.0, lerpf(2.5, 0.84, q), lerpf(1.1, 0.02, q)); to = s + Vector3(0, 0.80, -0.05); fov = lerpf(58.0, 80.0, q)
		if T > A + tale_ * 0.30 and _mini.is_empty(): _figures()
		for i in _mini.size():
			var m := _mini[i]; var t0 := (A + tale_ * 0.34 + i * 0.35) if i < 4 else act2; var u := clampf((T - t0) / 0.35, 0.0, 1.0); m.visible = u > 0.0; m.position.y = 0.0 + s.y + float(m.get_meta("y")) + (1.0 - u * u) * 0.5; if u >= 1.0 and not m.has_meta("k"): m.set_meta("k", 1); Snd.at("knock", m, -10.0 if i < 4 else 0.0, 1.8 if i < 4 else 0.8); if i == 4: (m as Puppet).play("cast")
		if T > B and not land().has_meta("go"): land().set_meta("go", 1); d.play.speak("q_go", "point_l", 0.0); Snd.play("whoosh", -2.0, 0.7)
		if T > E - 0.35: d.play._flash.color = Color(0.93, 0.95, 1.0, clampf((T - E + 0.35) / 0.35, 0.0, 1.0))
	else:
		if land().has_meta("go"): land().remove_meta("go"); _drop_minis(); _sky(); Snd.music("m_quest", -13.0, 1.0); _air = "m_quest"; _airt = 0.0; land().feet = []
		var u := clampf((T - E) / maxf(6.0, 33.0 - E), 0.0, 1.0); d.play._flash.color = Color(0.93, 0.95, 1.0, clampf(1.0 - (T - E) / 1.1, 0.0, 1.0)) if T - E < 1.2 else Color(0, 0, 0, clampf((T - 33.2) / 0.5, 0.0, 1.0)); var h := smoothstep(0.0, 1.0, pow(u, 0.72)); var a := lerpf(2.5, 0.0, h); var r := lerpf(92.0, 15.0, pow(h, 0.8)); p = Vector3(sin(a) * r, lerpf(78.0, 4.2, pow(h, 0.62)), cos(a) * r); p.y = maxf(p.y, land().high(p.x, p.z) + 3.0); to = Vector3(0, lerpf(0.0, 2.2, h), 0) + Vector3(-sin(a), 0, -cos(a)) * lerpf(20.0, 0.0, h); fov = lerpf(72.0, 60.0, h); var g := smoothstep(3.6, 5.4, T - E) * (1.0 - smoothstep(9.6, 12.0, T - E)); to = to.lerp(_gdir * 150.0 + Vector3(0, 30, 0), g)   # взгляд на великана за горами
		if T > E + 3.4 and _giant <= 0.0 and not land().has_meta("hi"): land().set_meta("hi", 1); _gdir = -Vector3(p.x, 0, p.z).normalized(); giant(6.0); d.play.speak("q_land", "talk", 0.0)
		if _clouds: _clouds.visible = p.y > 30.0
	cam.global_transform = Transform3D(Basis.looking_at(to - p, Vector3.UP if absf((to - p).normalized().y) < 0.98 else Vector3(0, 0, -1)), p); cam.fov = fov; if not cam.current: cam.current = true
	ln = ln
func _figures() -> void:   # фигурки на карте, пятый: злодей
	var s := QuestPlace.STUDY; var L := ["owl", "bear", "hedge", "cat"]
	for i in 5: var o := Puppet.make(L[i] if i < 4 else Tale.STORIES[d.pub.story].boss, 0.17 if i < 4 else 0.13); land().add_child(o); var a := i * 1.4 + 0.4; o.position = s + (Vector3(sin(a) * 0.30, 0.815, cos(a) * 0.24) if i < 4 else Vector3(0, 0.815, -0.08)); o.set_meta("y", 0.815); o.visible = false; o.rotation.y = PI + randf_range(-0.6, 0.6); _mini.append(o)
func _sky() -> void:   # облака, сквозь которые падает камера
	land().remove_meta("hi") if land().has_meta("hi") else null; _clouds = Node3D.new(); land().add_child(_clouds); var g := MultiMeshInstance3D.new(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; var q := QuadMesh.new(); mm.mesh = q; mm.instance_count = 90
	for i in 90: var a := i * 2.4; var r := sqrt(i / 90.0) * 105.0; mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(randf_range(38, 66), randf_range(20, 32), 1)), Vector3(sin(a) * r, randf_range(44, 64), cos(a) * r))); mm.set_instance_custom_data(i, Color(randf(), 0, 0))
	var mt := ShaderMaterial.new(); mt.shader = load("res://shaders/quest_cloud.gdshader"); g.multimesh = mm; g.material_override = mt; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _clouds.add_child(g)
