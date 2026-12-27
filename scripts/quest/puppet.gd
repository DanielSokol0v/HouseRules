class_name Puppet extends Node3D
# кукла «Приключения»: жители, враги, боссы. Мягкие стоят на скелете героев (Animal), поэтому рот, глаза и голос у них те же; ножницы и сундук собраны из частей {буква: ось}
const KINDS := {
	"scis": {"at": {"b": Vector3(0, 0.56, 0), "l": Vector3(0, 0.56, 0.012), "r": Vector3(0, 0.56, -0.012)}, "way": "snip", "tall": 1.05},
	"mimic": {"at": {"b": Vector3.ZERO, "h": Vector3(0, 0.38, 0.20)}, "way": "hop", "tall": 0.8}}
# куклы на общем скелете: походка, во сколько раз больше героя, рост до макушки
const DOLLS := {"owl": ["walk", 1.0, 1.1], "mole": ["walk", 1.0, 1.1], "toad": ["walk", 1.05, 1.35], "bear": ["walk", 1.18, 1.05], "cat": ["walk", 1.0, 1.2], "hedge": ["walk", 0.95, 1.05], "beaver": ["walk", 1.02, 1.05],
	"moth": ["fly", 1.0, 1.7], "shroom": ["walk", 1.0, 1.2], "spool": ["crawl", 1.0, 0.8], "wolf": ["walk", 1.12, 1.1], "dummy": ["walk", 1.12, 1.15], "slime": ["hop", 1.05, 0.75], "pin": ["hop", 1.0, 0.95], "sheet": ["float", 1.0, 1.3], "bog": ["walk", 1.15, 1.2], "sock": ["snake", 1.05, 1.0],
	"rat": ["walk", 1.0, 1.1], "ox": ["walk", 1.0, 1.1], "tiger": ["walk", 1.0, 1.1], "rabbit": ["walk", 1.0, 1.1], "dragon": ["walk", 1.0, 1.1], "snake": ["walk", 1.0, 1.1], "horse": ["walk", 1.0, 1.1], "goat": ["walk", 1.0, 1.1], "monkey": ["walk", 1.0, 1.1], "rooster": ["walk", 1.0, 1.1], "dog": ["walk", 1.0, 1.1], "pig": ["walk", 1.0, 1.1],   # прохожие
	"queen": ["fly", 2.1, 1.6], "tailor": ["walk", 1.28, 2.05], "drag": ["walk", 2.2, 1.2]}
var kind := "moth"
var size := 1.0
var pose := "idle"           # поза прохожего, как эмоция у героев
var act := ""                # hit hurt die cast talk cheer
var at := 0.0
var speed := 0.0             # едет ли
var body: Animal             # кукла на общем скелете, у ножниц и сундука её нет
var talk := 0.0              # громкость голоса: рот открывается так же, как у героев
var chat := 0.0              # сколько ещё болтать
var _wing: Array[Node3D] = []
var part := {}
var home := {}
var dead := false
var _t := randf() * 20.0
var _look := 0.0
var _lk := 0.0
var _hurt := 0.0
var _mats: Array = []
static func make(k: String, s := 1.0) -> Puppet: var p := Puppet.new(); p.kind = k; p.size = s; return p
static func parts_of(k: String) -> Dictionary: return KINDS[k] if k in KINDS else {"at": {}, "way": DOLLS[k][0], "tall": DOLLS[k][2] * DOLLS[k][1], "big": DOLLS[k][1] > 1.25}
func info() -> Dictionary: return parts_of(kind)
func tall() -> float: return info().tall * size
func _ready() -> void:
	scale = Vector3.ONE * size
	if kind in DOLLS: _sew(); return
	for k: String in info().at:
		var h := Node3D.new(); h.position = info().at[k]; home[k] = h.position; add_child(h); part[k] = h
		var o := Kit.kart("c_q%s_%s" % [info().get("mesh", kind), k]); o.layers = 2; h.add_child(o)
func play(a: String) -> void: act = a; at = 0.0; dead = a == "die" or (dead and a != "rise")
func _swing(x: float, a: float, b: float, c: float) -> float: return smoothstep(0.0, a, x) if x < a else 1.0 if x < b else 1.0 - smoothstep(b, c, x)   # вверх, держит, вниз
func _sew() -> void:
	body = Animal.make(kind); body.scale = Vector3.ONE * float(DOLLS[kind][1]); body.extra = _pose; add_child(body); var q := body.doll
	if q.has("wings"):
		for s in 2: var at_ := BoneAttachment3D.new(); at_.bone_name = "spine"; body.skel.add_child(at_); var h := Node3D.new(); h.position = Vector3(0.05 * (s * 2 - 1), float(q.at[1]) - 0.40, float(q.at[2])); at_.add_child(h); var o := Kit.kart("c_%s_%s" % [q.wings, "lr"[s]]); o.scale = Vector3.ONE * (1.35 if kind == "moth" else 0.62 if kind == "queen" else 0.52); o.layers = 2; h.add_child(o); _wing.append(h)
	for s: Array in [["right", "foreR", Vector3(-0.31, 0.385, 0)], ["left", "foreL", Vector3(0.33, 0.39, -0.05)]]:
		if not q.has(s[0]): continue
		var at_ := BoneAttachment3D.new(); at_.bone_name = s[1]; body.skel.add_child(at_); var o := Kit.kart("c_" + String(q[s[0]])); o.layers = 2; at_.add_child(o); var b := body.skel.get_bone_global_rest(body.skel.find_bone(s[1])).origin; o.position = s[2] - b; o.rotation = Vector3(-1.57, 0, 0) if s[0] == "right" else Vector3(0, 0.5, 0); o.scale = Vector3.ONE * 0.85
func look_to(p: Vector3) -> void: if body: var v := body.global_transform.affine_inverse() * p; body.look = Vector2(clampf(atan2(-v.x, -v.z), -0.9, 0.9), clampf(atan2(v.y - 0.8, Vector2(v.x, v.z).length()), -0.4, 0.4))
func say(sec: float) -> void: chat = sec   # болтает: рот, голова и лапы
func _pose(p: Array[Vector3]) -> Vector3:
	var t := _t; var go := clampf(speed, 0.0, 1.0); var off := Vector3.ZERO; var way: String = DOLLS[kind][0]; var H := Animal.HIPS; var S := Animal.SPINE; var D := Animal.HEAD; var AL := Animal.ARML; var AR := Animal.ARMR; var FL := Animal.FOREL; var FR := Animal.FORER; var LL := Animal.LEGL; var LR := Animal.LEGR; var KL := Animal.FOOTL; var KR := Animal.FOOTR
	match way:
		"fly": off.y = 0.42 + 0.06 * sin(t * 2.3); p[H] = Vector3(-0.30 - 0.25 * go, 0, 0.06 * sin(t * 1.4)); p[S].x = 0.16; p[D].x += 0.18; p[LL] = Vector3(-0.35 + 0.15 * sin(t * 2.0), 0, 0.12); p[LR] = Vector3(-0.35 + 0.15 * sin(t * 2.0 + 1.3), 0, -0.12); p[KL].x = -0.7; p[KR].x = -0.7; p[AL] = Vector3(0.5 + 0.1 * sin(t * 3.0), 0.5, -0.5); p[AR] = Vector3(0.5 + 0.1 * sin(t * 3.0 + 1.0), -0.5, 0.5); p[Animal.TAIL1] = Vector3(-0.25 + 0.12 * sin(t * 2.3), 0, 0); p[Animal.TAIL2] = Vector3(-0.20 + 0.15 * sin(t * 2.3 - 0.8), 0.1 * sin(t * 1.7), 0)
		"float": off.y = 0.16 + 0.05 * sin(t * 1.8); p[H] = Vector3(-0.10 - 0.25 * go, 0, 0.06 * sin(t * 1.1)); p[S] = Vector3(0.05 * sin(t * 1.5), 0, 0.05 * sin(t * 1.3)); p[AL] = Vector3(0.2 * sin(t * 1.6), 0.2, 0.10 + 0.2 * sin(t * 1.4)); p[AR] = Vector3(0.2 * sin(t * 1.6 + 1.0), -0.2, -0.10 - 0.2 * sin(t * 1.4 + 0.7))
		"crawl":
			var st := t * (3.0 + 8.0 * go); var a := 0.05 + 0.22 * go; off.y = 0.015 * sin(t * 2.6); p[H] = Vector3(0, 0, 0.03 * sin(st)); p[S] = Vector3.ZERO; p[AL] = Vector3(0, a * sin(st), 0.10 * maxf(0.0, cos(st)) * (0.3 + go)); p[LR] = Vector3(0, -a * sin(st), -0.10 * maxf(0.0, cos(st)) * (0.3 + go)); p[AR] = Vector3(0, a * sin(st), -0.10 * maxf(0.0, -cos(st)) * (0.3 + go)); p[LL] = Vector3(0, -a * sin(st), 0.10 * maxf(0.0, -cos(st)) * (0.3 + go)); for b: int in [FL, FR, KL, KR]: p[b] = Vector3.ZERO
		"hop": var h := absf(sin(t * 5.0)) * go; off.y = 0.16 * h; body._squash = 1.0 + 0.045 * sin(t * 2.7) + 0.13 * (h - 0.35) * go; p[H] = Vector3(0, 0, 0.04 * sin(t * 1.9)); p[LL] = Vector3(0.5 * h, 0, 0); p[LR] = Vector3(0.5 * h, 0, 0); p[AL] = Vector3(0, 0, 0.15 * sin(t * 2.2) + 0.5 * h); p[AR] = -p[AL]
		"snake": p[H] = Vector3(0, 0.05 * sin(t * 0.9), 0); p[S] = Vector3(0.10 * sin(t * 1.5), 0.22 * sin(t * 1.1), 0.14 * sin(t * 1.9)); p[D] += Vector3(0.10 * sin(t * 1.7), 0.12 * sin(t * 1.3), 0.08 * sin(t * 1.3)); for b: int in [LL, LR, AL, AR, KL, KR]: p[b] = Vector3.ZERO
	var legs := way in ["walk", "hop"]
	if pose == "sweep": var s := sin(t * 3.4); p[H].y += 0.22 * s; p[S] = Vector3(-0.22, 0.30 * s, 0); p[D].x += 0.10; p[AR] = Vector3(0.55, -0.75 + 0.5 * s, 0.15); p[AL] = Vector3(0.45, 0.95 + 0.4 * s, -0.2); p[FL].y = 0.6
	match act:
		"hit":
			var a := _swing(at, 0.18, 0.24, 0.55); var w := 1.0 - smoothstep(0.0, 0.2, at) if at < 0.2 else 0.0; off.z += 0.12 * w - 0.34 * a; p[H].x += 0.25 * w - 0.35 * a; p[S].x += 0.20 * w - 0.30 * a; p[D].x += 0.35 * a; if way != "crawl": p[AR] = Vector3(2.2 * w + 0.9 * a, -0.9 * a, 0.3); p[AL] = Vector3(1.6 * w + 0.7 * a, 0.7 * a, -0.3)
			if legs: p[LL].x = 0.6 * a; p[LR].x = -0.4 * a
			if at > 0.6: act = ""
		"wind": var a := smoothstep(0.0, 0.35, at); off.z += 0.14 * a; p[H].x += 0.22 * a; p[S].x += 0.16 * a; p[S].y += 0.35 * a; p[D].x += 0.10 * a + 0.03 * sin(at * 34.0); if way != "crawl": p[AR] = Vector3(2.5 * a, -0.2 * a, 0.35 * a + 0.05 * sin(at * 30.0)); p[AL] = Vector3(0.8 * a, 0.5 * a, 0.2 * a)
		"cast":
			var a := _swing(at, 0.35, 0.75, 1.1); off.y += 0.10 * a; p[S].x += 0.22 * a; p[D].x += 0.25 * a; if way != "crawl": p[AL] = Vector3(0.3 * a, 0, 1.25 * a); p[AR] = Vector3(0.3 * a, 0, -1.25 * a)
			if at > 1.1: act = ""
		"hurt": var a := exp(-at * 6.0); off.z += 0.18 * a; p[H].x += 0.35 * a; p[H].z += 0.2 * a * sin(at * 30.0); p[D].x += 0.4 * a; if at > 0.6: act = ""
		"talk": p[AR] += Vector3(0.5 + 0.35 * sin(t * 4.1), -0.5, 0.2 * sin(t * 2.7)); p[D].z += 0.08 * sin(t * 3.3); p[S].y += 0.10 * sin(t * 1.9)
		"cheer": off.y += 0.10 * absf(sin(t * 7.0)); p[AL] = Vector3(0, 0, 1.1); p[AR] = Vector3(0, 0, -1.1)
	return off
func _doll(d: float) -> void:
	chat = maxf(0.0, chat - d); body.speed = speed * 2.2 if DOLLS[kind][0] == "walk" and not dead else 0.0; body.talk = maxf(talk, (0.35 + 0.6 * absf(sin(_t * 8.3) * sin(_t * 3.1 + 1.0))) if chat > 0.0 else 0.0); if act == "hit" and at < 0.45 or act == "cast": body.talk = 0.9; body.manner = 2
	else: body.manner = 1
	if chat > 0.0 and act == "": act = "talk"
	elif chat <= 0.0 and act == "talk" and talk <= 0.0: act = ""
	body.mood = "dead" if dead else pose if pose != "sweep" else "idle"; var fl: bool = DOLLS[kind][0] == "fly"; var f := sin(_t * (6.5 if DOLLS[kind][1] > 1.5 else 15.0)); if kind == "drag": f = 0.35 * sin(_t * 1.6)
	for i in _wing.size(): var s := 1.0 if i else -1.0; _wing[i].rotation = Vector3(0.15, -s * ((0.25 + 0.75 * f) if fl or act != "" else 0.3 + f * 0.3), 0.0) if not dead else Vector3(0, -s * 1.2, 0)
	if dead: var a := smoothstep(0.0, 0.5, at); body.rotation.x = 1.45 * a - (absf(sin(clampf((at - 0.5) * 8.0, 0.0, PI))) * 0.05 if at > 0.5 else 0.0); body.position.y = 0.12 * a * float(DOLLS[kind][1])
	else: body.rotation.x = 0.0; body.position.y = 0.0
func _process(d: float) -> void:
	if not is_visible_in_tree(): return
	if body: _t += d; at += d; _doll(d); return
	_t += d; at += d; var way: String = info().way; var t := _t; var go := clampf(speed, 0.0, 1.0); var P := {}; var R := {}; var S := Vector3.ONE; var Y := 0.0; var Z := 0.0; var tip := 0.0; var lean := 0.0
	for k: String in home: P[k] = home[k]; R[k] = Vector3.ZERO
	_look = lerpf(_look, _lk, 1.0 - exp(-4.0 * d)); if fmod(t, 3.1) < d: _lk = randf_range(-0.35, 0.35)
	var st := t * (5.0 + 6.0 * go)
	match way:
		"fly":
			var f := sin(t * (13.0 if size < 1.5 and not info().get("big", false) else 6.5)); R.l = Vector3(0, 0.35 + 0.75 * f, 0.10 * f); R.r = -R.l; R.l.x = 0.15; R.r.x = 0.15; Y = 0.07 * sin(t * 2.3) + 0.02 * f; R.b = Vector3(0.12 * sin(t * 1.7) + 0.2 * go, 0, 0); R.h = Vector3(0.08 * sin(t * 1.9), _look, 0)
		"float": Y = 0.06 * sin(t * 1.8); R.b = Vector3(0.10 * sin(t * 1.3) + 0.25 * go, 0, 0.05 * sin(t * 1.1)); R.h = R.b; R.l = Vector3(0.3 * sin(t * 1.6), 0, 0.2 + 0.2 * sin(t * 1.4)); R.r = Vector3(0.3 * sin(t * 1.6 + 1.0), 0, -0.2 - 0.2 * sin(t * 1.4 + 0.7))
		"walk", "roll", "drag":
			var b := absf(sin(st)); Y = (0.030 * b * go if way != "roll" else 0.0) + 0.0; lean = 0.05 * sin(st) * go if way != "roll" else 0.02 * sin(t * 1.4); S.y = 1.0 + 0.018 * sin(t * 2.1); S.x = 1.0 - 0.009 * sin(t * 2.1); R.h = Vector3(0.05 * sin(t * 1.3), _look * 0.8, 0.06 * sin(t * 0.9))
			if "l" in P: R.l = Vector3(0.12 * sin(t * 1.6) - 0.5 * sin(st) * go, 0, -0.06 + 0.04 * sin(t * 1.9)); R.r = Vector3(0.12 * sin(t * 1.6 + 2.0) + 0.5 * sin(st) * go, 0, 0.06 - 0.04 * sin(t * 1.9))
			if way == "drag": R.l = Vector3(0.0, 0.45 + 0.10 * sin(t * 1.2), 0.12 * sin(t * 1.2)); R.r = Vector3(0, -R.l.y, -R.l.z); R.j = Vector3(-0.10 - 0.05 * sin(t * 1.7), R.h.y, 0); P.h.y += 0.03 * sin(t * 1.2)
		"crawl": R.l = Vector3(0, 0.16 * sin(st * 1.7) * maxf(go, 0.15), 0.06 * sin(st * 1.7 + 1.5) * maxf(go, 0.2)); R.r = Vector3(0, 0.16 * sin(st * 1.7) * maxf(go, 0.15), 0.06 * sin(st * 1.7) * maxf(go, 0.2)); Y = 0.015 * sin(t * 2.6); R.h = Vector3(0.1 * sin(t * 2.0), _look, 0.1 * sin(t * 1.3))
		"snip": var o := 0.16 + 0.10 * sin(t * 2.2) + 0.20 * absf(sin(st)) * go; R.l = Vector3(0, 0, -o); R.r = Vector3(0, 0, o); lean = 0.12 * sin(st) * go + 0.04 * sin(t * 1.3); Y = -0.03 * o
		"beast": var g := sin(st * 1.2); Y = 0.05 * absf(g) * go; R.b = Vector3(0.10 * g * go, 0, 0); R.h = Vector3(0.05 * sin(t * 2.0) - 0.08 * g * go, _look, 0.05 * sin(t * 1.1)); S.x = 1.0 + 0.012 * sin(t * 2.6)
		"hop": var h := absf(sin(st * 0.6)) * go; Y = 0.16 * h; var q := 0.05 * sin(t * 2.7) + 0.10 * (h - 0.4) * go; S = Vector3(1.0 - q * 0.6, 1.0 + q, 1.0 - q * 0.6); R.h = Vector3(0, _look * 0.35, 0); tip = 0.03 * sin(t * 1.9)
		"snake": R.b = Vector3(0.05 * sin(t * 1.5), 0.10 * sin(t * 1.1), 0.05 * sin(t * 1.9)); var bb := Basis.from_euler(R.b); P.h = bb * P.h; R.h = Vector3(0.12 * sin(t * 1.7), _look + R.b.y, 0.10 * sin(t * 1.3))
	match act:
		"hit":
			var a := _swing(at, 0.18, 0.24, 0.55); var w := 1.0 - smoothstep(0.0, 0.2, at) if at < 0.2 else 0.0; Z = -0.30 * a + 0.10 * w; tip -= 0.26 * a
			if "r" in R and way in ["walk", "roll", "float"]: R.r.x += -1.2 * smoothstep(0.0, 0.13, at) * (1.0 - smoothstep(0.13, 0.24, at)) * -1.0 + 1.9 * a
			if way == "snip": R.l.z = -0.75 * (1.0 - a); R.r.z = 0.75 * (1.0 - a)
			if way in ["beast", "snake", "crawl", "drag"]: P.h.z -= 0.16 * a; R.h.x = (R.h.x if "h" in R else 0.0) - 0.25 * a + 0.4 * w
			if "j" in R: R.j.x = -0.65 * _swing(at, 0.14, 0.22, 0.34); P.j.z -= 0.16 * a
			if at > 0.6: act = ""
		"wind": var a := smoothstep(0.0, 0.35, at); Z = 0.12 * a; tip += 0.22 * a + 0.02 * sin(at * 34.0); if way == "snip": R.l.z = -0.75 * a; R.r.z = 0.75 * a
		"cast":
			var a := _swing(at, 0.35, 0.75, 1.1); Y += 0.12 * a; tip += 0.14 * a
			if "l" in R and not way in ["fly", "drag", "snip"]: R.l = Vector3(2.1 * a, 0, -0.5 * a); R.r = Vector3(2.1 * a, 0, 0.5 * a)
			if "j" in R: R.j.x = -0.6 * a
			S *= 1.0 + 0.05 * a * sin(t * 40.0) * 0.4; if at > 1.1: act = ""
		"hurt": var a := exp(-at * 7.0) * sin(at * 30.0); tip += 0.30 * exp(-at * 6.0); Z = 0.16 * exp(-at * 6.0); lean += 0.12 * a; if at > 0.6: act = ""
		"talk": if "h" in R: R.h.x += 0.10 * sin(t * 9.0) * absf(sin(t * 2.7)); R.h.z += 0.05 * sin(t * 5.0)
		"cheer": Y += 0.12 * absf(sin(t * 8.0)); if "l" in R and way == "walk": R.l = Vector3(2.6, 0, -0.3); R.r = Vector3(2.6, 0, 0.3)
	if dead:
		var a := smoothstep(0.0, 0.5, at); var bn := absf(sin(clampf((at - 0.5) * 8.0, 0.0, PI))) * 0.05 if at > 0.5 else 0.0; tip = (1.42 * a - bn) if way in ["walk", "roll", "drag"] else 0.0
		if way in ["fly", "float"]: Y = -home.b.y * 0.86 * a; lean = 2.6 * a if way == "fly" else 0.0; S = Vector3(1, 1.0 - 0.55 * a if way == "float" else 1.0, 1)
		elif way in ["hop"]: S = Vector3(1.0 + 0.45 * a, 1.0 - 0.72 * a, 1.0 + 0.45 * a); Y = 0.0
		elif way in ["beast", "snake", "crawl"]: lean = 1.45 * a; Y = (0.30 if way == "beast" else 0.10) * a if way != "crawl" else 0.05
		elif way == "snip": R.l = Vector3(0, 0, -1.45 * a); R.r = Vector3(0, 0, 1.45 * a); Y = -0.45 * a; tip = 1.2 * a
	for k: String in part:
		var b := Basis.from_euler(R[k]); part[k].transform = Transform3D(b, P[k])
		if k == "h" and "b" in R and way in ["beast", "fly", "float"]: var bb := Basis.from_euler(R.b); part[k].position = home.b + bb * (P.h - home.b)
	var pv := Vector3(0, home.b.y if way in ["fly", "float"] and "b" in home else 0.0, 0); var B := Basis.from_euler(Vector3(tip, 0, lean)).scaled_local(S)
	for k: String in part: var q: Transform3D = part[k].transform; part[k].transform = Transform3D(B, pv + Vector3(0, Y, Z) - B * pv) * q
