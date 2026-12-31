class_name WildPose
# позы «Дикой потасовки»: поверх обычной походки, по названию действия и времени с его начала
const LONG := {"punchl": 0.34, "punchr": 0.34, "kick": 0.75, "shove": 0.42, "swing": 0.5, "slam": 0.72, "throw": 0.40, "stag": 0.42, "rise": 0.55, "land": 0.35, "wob": 0.7}
static func paw(p: Player, right: bool) -> Vector3:   # где сейчас сама лапа, в осях тела
	var s := p.body.skel; var i := Animal.FORER if right else Animal.FOREL; return Basis(Vector3.UP, p.body.rotation.y).inverse() * (s.global_transform * (s.get_bone_global_pose(i) * Vector3(-0.09 if right else 0.09, 0, 0)) - p.global_position - Vector3(0, p.body.position.y, 0))
static func grip_at(g: Wild, p: Player, id: int, it: WildItem) -> Transform3D:   # где предмет в лапах
	var a: Array = g.acts.get(id, ["", 0.0]); var t: float = a[1]; var b := Basis(Vector3.UP, p.body.rotation.y); var o := p.global_position + Vector3(0, p.body.position.y, 0); var w: Dictionary = it.a()
	if w.get("big", false):
		var up := 1.25 + (float(w.s[1]) if w.s[0] == "s" else float(w.s[2]) * 0.5) * it.size; var f := 0.0
		if a[0] == "throw": f = sin(clampf(t / 0.2, 0, 1) * PI / 2) * 0.5
		return Transform3D(b, o + b * Vector3(0, up, -f) + Vector3(0, sin(p.body._step * 2.0) * 0.02, 0))
	if not w.get("w", false): return Transform3D(b, o + b * ((paw(p, true) + paw(p, false)) * 0.5 + Vector3(0, 0.02, -it.radius() * 0.72)))
	var an := 0.35; var up := 0.35   # замах: угол вокруг тела, подъём
	if a[0] == "swing":
		var u := t / 0.5; an = lerpf(-1.5, 1.7, smoothstep(0.20, 0.55, u)) if u > 0.02 else 0.0; an = lerpf(an, 0.35, smoothstep(0.7, 1.0, u)); up = lerpf(0.35, 0.05, smoothstep(0.0, 0.4, u))
	elif a[0] == "slam": var u := t / 0.72; up = lerpf(1.7, -0.55, smoothstep(0.38, 0.58, u)) if u > 0.1 else lerpf(0.35, 1.7, u * 10.0); an = 0.1; up = lerpf(up, 0.35, smoothstep(0.8, 1.0, u))
	var r: float = (0.24 if it.k == "chair" else 0.44) * it.size + 0.04; var dir := Vector3(sin(an + PI / 2 - 1.75) * cos(up), sin(up), -cos(an + PI / 2 - 1.75) * cos(up)); var hand := paw(p, true); var x := dir.normalized(); var z := x.cross(Vector3.UP).normalized() if absf(x.y) < 0.95 else Vector3.BACK; var y := z.cross(x)
	return Transform3D(b * Basis(x, y, z), o + b * (hand + x * r))
static func apply(g: Wild, p: Player, id: int, b: Array) -> Vector3:
	var a: Array = g.acts.get(id, ["", 0.0]); var t: float = a[1]; var n: String = a[0]; var h: Dictionary = g.holds.get(id, {}); var off := Vector3.ZERO; var turn := Vector3.ZERO; var s := p.body._t
	var AL := Animal.ARML; var AR := Animal.ARMR; var FL := Animal.FOREL; var FR := Animal.FORER; var LL := Animal.LEGL; var LR := Animal.LEGR
	if h.get("t", "") == "i":   # предмет
		var it: WildItem = g.items.get(h.id)
		if is_instance_valid(it) and it.a().get("big", false): b[AL] = Vector3(0.1, 0.35, 1.30); b[AR] = Vector3(0.1, -0.35, -1.30); b[Animal.SPINE].x -= 0.05
		elif is_instance_valid(it) and it.a().get("w", false): b[AL] = Vector3(0.15, 1.45, -0.05); b[AR] = Vector3(0.15, -1.25, 0.05)
		else: b[AL] = Vector3(0.1, 1.35, -0.15); b[AR] = Vector3(0.1, -1.35, 0.15)
	elif h.get("t", "") == "p":
		if h.mode == "lift": b[AL] = Vector3(0.1, 0.35, 1.30); b[AR] = Vector3(0.1, -0.35, -1.30)
		elif h.get("one", false): b[AL] = Vector3(0.15, 1.4, -0.05)
		else: b[AL] = Vector3(0.12, 1.4, -0.1); b[AR] = Vector3(0.12, -1.4, 0.1); b[Animal.SPINE].x += 0.12
	match n:
		"punchl", "punchr":
			var u := clampf(t / 0.34, 0, 1); var k := sin(minf(1.0, u * 2.4) * PI / 2) * (1.0 - smoothstep(0.55, 1.0, u)); var sd := 1.0 if n == "punchl" else -1.0; var arm := AL if n == "punchl" else AR; var oth := AR if n == "punchl" else AL
			b[arm] = b[arm].lerp(Vector3(0.18, 1.55 * sd, -0.05 * sd), k); b[FL if n == "punchl" else FR].y = 0.0; b[oth] = Vector3(0.3, -0.7 * sd, 0.3 * sd); b[Animal.HIPS].y += -0.45 * sd * k; b[Animal.SPINE].y += -0.35 * sd * k; off.z = -0.06 * k
		"kick":   # прыжок ногами вперёд
			var k := sin(clampf(t / 0.75, 0, 1) * PI); turn = Vector3(1.05 * k, 0, 0); b[LL] = Vector3(0.55 * k, 0, 0.05); b[LR] = Vector3(0.55 * k, 0, -0.05); b[AL] = Vector3(0, 0, 0.9 * k); b[AR] = Vector3(0, 0, -0.9 * k); b[Animal.HEAD].x -= 0.4 * k; off.y = 0.12 * k
		"shove": var u := t / 0.42; var k := smoothstep(0.1, 0.35, u) * (1.0 - smoothstep(0.6, 1.0, u)); b[AL] = Vector3(0.15, lerpf(0.6, 1.5, k), 0); b[AR] = Vector3(0.15, -lerpf(0.6, 1.5, k), 0); b[FL].y = 0.9 * (1.0 - k); b[FR].y = -0.9 * (1.0 - k); b[Animal.SPINE].x -= 0.35 * k; b[LL].x = 0.5 * k; b[LR].x = -0.4 * k
		"swing": var k := smoothstep(0.1, 0.55, t / 0.5) * (1.0 - smoothstep(0.75, 1.0, t / 0.5)); b[Animal.HIPS].y += lerpf(-0.5, 0.6, k); b[Animal.SPINE].y += lerpf(-0.3, 0.45, k)
		"slam": var u := t / 0.72; var k := smoothstep(0.38, 0.58, u); b[AL] = Vector3(0.1, 0.9, lerpf(1.4, -0.4, k)); b[AR] = Vector3(0.1, -0.9, -lerpf(1.4, -0.4, k)); b[Animal.SPINE].x += lerpf(0.35, -0.6, k)
		"throw": var u := t / 0.40; var k := smoothstep(0.0, 0.45, u) * (1.0 - smoothstep(0.7, 1.0, u)); b[AL] = Vector3(0.1, 1.3 * k, 1.2 * (1.0 - k)); b[AR] = Vector3(0.1, -1.3 * k, -1.2 * (1.0 - k)); b[Animal.SPINE].x -= 0.45 * k; b[LL].x = 0.6 * k
		"stag": var k := 1.0 - t / 0.42; b[Animal.SPINE].x += 0.5 * k; b[Animal.HEAD].x += 0.5 * k; b[AL] = Vector3(0, 0, 0.9 * k); b[AR] = Vector3(0, 0, -0.9 * k); b[LL].x = -0.5 * k
		"wob": var k := (1.0 - t / 0.7) * sin(t * 26.0); b[AL] = Vector3(0, 0, 1.0 + 0.5 * k); b[AR] = Vector3(0, 0, -1.0 + 0.5 * k); b[Animal.SPINE].z = 0.3 * k; b[LL].x = 0.5 * k; b[LR].x = -0.5 * k
		"fly": turn = Vector3(1.4 + sin(t * 5.0) * 0.5, 0, 0) if t < 0.3 else Vector3(1.2 + t * 6.0, 0, 0); turn.x = lerpf(0.0, turn.x, minf(1.0, t * 5.0)); off.y = 0.30; b[AL] = Vector3(0, 0, 0.7 + 0.5 * sin(s * 19.0)); b[AR] = Vector3(0, 0, -0.7 + 0.5 * sin(s * 17.0)); b[LL].x = 0.7 * sin(s * 15.0); b[LR].x = -0.7 * sin(s * 15.0); b[Animal.HEAD].x = 0.3
		"down": var bn := 0.10 * absf(sin(clampf(t / 0.35, 0, 1) * PI)); turn = Vector3(1.52, 0, 0); off = Vector3(0, 0.20 + bn, 0); b[Animal.HEAD] = Vector3(0.1, 0.3 * sin(s * 2.0), 0); b[Animal.HIPS] = Vector3.ZERO; b[Animal.SPINE] = Vector3.ZERO; b[LL] = Vector3(0.45, 0, 0.3); b[LR] = Vector3(0.05, 0, -0.3); b[AL] = Vector3(0.2, 0, 0.55 + 0.1 * sin(s * 3.0)); b[AR] = Vector3(0.2, 0, -0.5)
		"rise": var u := smoothstep(0.0, 1.0, t / 0.55); turn = Vector3(1.52 * (1.0 - u), 0, 0); off.y = 0.20 * (1.0 - u) + 0.05 * sin(u * PI); b[AL] = Vector3(-0.8 * (1.0 - u), 0.2, 0.4); b[AR] = Vector3(-0.8 * (1.0 - u), -0.2, -0.4); b[LL].x = 1.3 * sin(u * PI); b[LR].x = 0.7 * sin(u * PI)
		"held": b[AL] = Vector3(0, 0, 0.7 + 0.4 * sin(s * 14.0)); b[AR] = Vector3(0, 0, -0.7 + 0.4 * sin(s * 14.0)); b[LL].x = 0.8 * sin(s * 13.0); b[LR].x = -0.8 * sin(s * 13.0); b[Animal.HEAD].z = 0.2 * sin(s * 9.0)
		"tote": turn = Vector3(0, 0, 1.5); off = Vector3(0, 0.25, 0); b[AL] = Vector3(0, 0, 0.5 + 0.5 * sin(s * 13.0)); b[AR] = Vector3(0, 0, -0.5 + 0.5 * sin(s * 12.0)); b[LL].x = 0.7 * sin(s * 14.0); b[LR].x = -0.7 * sin(s * 14.0)
		"slide": turn = Vector3(0.95, 0, 0); off = Vector3(0, 0.05, 0); b[LL] = Vector3(0.75, 0, 0.1); b[LR] = Vector3(0.35, 0, -0.1); b[Animal.FOOTR].x = -0.8; b[AL] = Vector3(-0.6, 0, 0.6); b[AR] = Vector3(-0.6, 0, -0.6); b[Animal.HEAD].x = -0.5
		"hang": b[AL] = Vector3(0.1, 0.55, 1.35); b[AR] = Vector3(0.1, -0.55, -1.35); b[LL].x = 0.35 * sin(s * 5.0); b[LR].x = -0.35 * sin(s * 5.0 + 0.6)
		"climb": var q := sin(p.position.y * 7.0); b[AL] = Vector3(0.2, 1.1, 0.75 + 0.35 * q); b[AR] = Vector3(0.2, -1.1, -0.75 + 0.35 * q); b[LL].x = 0.7 + 0.5 * q; b[LR].x = 0.7 - 0.5 * q
		"mantle": b[AL] = Vector3(0.3, 1.2, -0.55); b[AR] = Vector3(0.3, -1.2, 0.55); b[LL].x = 1.2; b[LR].x = 0.1; b[Animal.SPINE].x = -0.35
		"zip": b[AL] = Vector3(0.1, 0.15, 1.5); b[AR] = Vector3(0.1, -0.15, -1.5); b[LL].x = 0.6; b[LR].x = 0.3
		"angel": var q := 0.75 + 0.65 * sin(t * 4.2); turn = Vector3(1.52, 0, 0); off = Vector3(0, 0.12, 0); b[Animal.HIPS] = Vector3.ZERO; b[Animal.SPINE] = Vector3.ZERO; b[AL] = Vector3(0, 0, q); b[AR] = Vector3(0, 0, -q); b[LL] = Vector3(0, 0, 0.25 * q); b[LR] = Vector3(0, 0, -0.25 * q)
		"mold": b[AL] = Vector3(0.1, 1.15 + 0.15 * sin(t * 14.0), -0.75); b[AR] = Vector3(0.1, -1.15 + 0.15 * sin(t * 14.0), 0.75); b[Animal.SPINE].x -= 0.55; b[Animal.HEAD].x -= 0.2; b[LL].x = 0.5; b[LR].x = 0.3; off.y = -0.06
		"aim": b[AR] = Vector3(0.1, -0.5, -1.25); b[AL] = Vector3(0.15, 1.2, 0.1); b[Animal.HIPS].y += 0.35; b[Animal.SPINE].y += 0.25
		"win": var j := absf(sin(s * 6.0)); off.y = 0.12 * j; b[AL] = Vector3(0, 0, 1.2); b[AR] = Vector3(0, 0, -1.2); b[LL].x = 0.3 * j
		"lose": b[Animal.HEAD].x = -0.6; b[Animal.SPINE].x = -0.3; b[AL] = Vector3(0, 0, -0.5); b[AR] = Vector3(0, 0, 0.5)
	p.body.skel.basis = Basis(turn.normalized(), turn.length()) if turn.length() > 0.001 else Basis(); var mid := Vector3(0, 0.5, 0); p.body.skel.position = Vector3.ZERO if turn == Vector3.ZERO else mid - p.body.skel.basis * mid + Vector3(0, off.y - 0.12, 0) if n in ["fly", "kick"] else Vector3(0, off.y, 0)
	return off if turn == Vector3.ZERO else Vector3.ZERO
