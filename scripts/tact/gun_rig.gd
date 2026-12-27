class_name GunRig extends FightRig
# стрелок со стороны: ноги, присед, ствол смотрит туда же, куда хозяин, лапы сами находят рукоять, цевьё и магазин
var arm := ""                # что в лапах
var dur := 1.0               # сколько длится движение
var side := 0                # 0 Гильдия, 1 Орден
var look := 0                # вариант наряда
var fall := Vector3.BACK     # куда падать
var walk := false
var empty_ := false
var _left_ := Vector3.ZERO
const BIG := 1.32            # со стороны оружие чуть крупнее: иначе его не видно за лапами
const FLOOR := ["plant", "defuse"]
func _init() -> void: w = "rifle"; crouch = true; pre = "t_"
func spec() -> Dictionary: return {"d": dur} if move != "" else {}
func act(m: String, sec: float, d := Vector3.BACK) -> void: move = m; t = 0.0; dur = maxf(sec, 0.01); fall = d; charge = false; stop = 0.0
func outfit(a: Animal, sd: int, lk: int) -> void:
	strip(); side = sd; look = lk; armor = 0; a.rig = self; Outfit.wear(self, a, sd, lk); for n in _parts: _lay(n, 2)
func hold(a: Animal, k2: String) -> void:
	if arm == k2 and is_instance_valid(main): return
	arm = k2; if is_instance_valid(main): main.queue_free()
	main = null; if k2 == "": return
	main = Guns.model(k2); a.skel.add_child(main); _lay(main, 2); _g = _rest(); act("draw", float(Guns.ALL[k2].get("draw", 0.5)))
func _rest() -> Transform3D: return Transform3D(Basis(), Vector3(.10, .44, -.20))
static func two(k2: String) -> bool: return Guns.is_gun(k2) and Guns.ALL[k2].cat != "pistol"
func pose(a: Animal, d: float, p: Array[Vector3]) -> void:
	tick(d); k = 24.0; var low: bool = a.mood == "duck"; var br := sin(a._t * 2.4); off = a._lo if low else Vector3.ZERO; var tw := two(arm); var turn := Vector3.ZERO; _mid = 0.0
	var lean := -0.42 if tw else -0.12   # левым плечом вперёд
	if not low:
		p[Animal.HIPS] = Vector3(0, lean * 0.4, 0); p[Animal.SPINE] = Vector3(clampf(pitch, -0.7, 0.7) * 0.35 - 0.05 + br * 0.008, lean * 0.6, 0); p[Animal.LEGL] = Vector3(-0.18, 0, 0.10); p[Animal.LEGR] = Vector3(0.20, 0, -0.10); off = Vector3(0, -0.01, 0)
	else: p[Animal.SPINE] = Vector3(-0.10 + clampf(pitch, -0.7, 0.7) * 0.3, lean * 0.5, 0)
	p[Animal.HEAD] = Vector3(clampf(pitch, -0.8, 0.8) * 0.6 + 0.05 + (0.45 if low else 0.0), -lean * 0.95 + a.look.x * 0.3, 0.06 if aim and tw else 0.0)
	var sp := Vector2(vel.x, vel.z).length()
	if sp > 0.25 and not low and move != "die":
		var f := Vector2(vel.x, vel.z) / sp; a._step += d * (4.5 + sp * 2.0) * (-1.0 if f.y > 0.35 else 1.0); var c := cos(a._step); var u := sin(a._step); var am := lerpf(0.45, 1.0, clampf(sp / 5.0, 0, 1)) * clampf(sp, 0.0, 1.0); var fw := absf(f.y); var h := floorf(a._step / PI)
		if h != a._hs: a._hs = h; a.stepped.emit()
		p[Animal.LEGL] = Vector3(u * am * fw, 0, 0.10 + u * am * 0.55 * f.x); p[Animal.LEGR] = Vector3(-u * am * fw, 0, -0.10 - u * am * 0.55 * f.x); p[Animal.FOOTL].x = -maxf(0, -c) * am * 0.9; p[Animal.FOOTR].x = -maxf(0, c) * am * 0.9; off.y += absf(c) * 0.035 * am - 0.01; p[Animal.HIPS].x += 0.12 * f.y * clampf(sp / 5.0, 0, 1); p[Animal.HIPS].z -= f.x * 0.09
	if a.in_air and move != "die": p[Animal.LEGL] = Vector3(0.55, 0, 0.12); p[Animal.LEGR] = Vector3(0.10, 0, -0.12); p[Animal.FOOTL].x = -0.7; p[Animal.FOOTR].x = -0.5
	if move == "die":   # падает от пули: назад, вперёд или вбок
		var u := smoothstep(0.0, 0.42, t); u = u * u * (3.0 - 2.0 * u); var ax := Vector3(fall.z, 0, -fall.x).normalized() if Vector2(fall.x, fall.z).length() > 0.1 else Vector3.RIGHT; turn = ax * 1.50 * u; var bn := 0.05 * sin(clampf((t - 0.42) / 0.22, 0.0, 1.0) * PI); off = Vector3(0, -0.17 * u + bn, 0)
		p[Animal.HEAD] = Vector3(0.12 * u, 0.40 * u, 0.12 * u); p[Animal.HIPS] = Vector3.ZERO; p[Animal.SPINE] = Vector3(0.05, 0.1, 0) * u; p[Animal.LEGL] = Vector3(0.50 * u, 0, 0.24); p[Animal.LEGR] = Vector3(0.10 * u, 0, -0.26); p[Animal.FOOTL].x = -0.7 * u; p[Animal.ARML] = Vector3(0.3, 0, 0.55 * u); p[Animal.ARMR] = Vector3(0.2, 0, -0.45 * u); k = 30.0
	elif move == "win": var j := absf(sin(t * 6.0)); off.y = j * 0.08; p[Animal.LEGL].x = 0.2 * j; p[Animal.LEGR].x = -0.2 * j
	elif move in FLOOR: p[Animal.HIPS] = Vector3(-0.50, 0, 0); p[Animal.SPINE] = Vector3(-0.40, 0, sin(t * 7.0) * 0.03); p[Animal.HEAD] = Vector3(0.10 + sin(t * 3.0) * 0.05, 0, 0); p[Animal.LEGL] = Vector3(0.95, 0, 0.10); p[Animal.LEGR] = Vector3(0.75, 0, -0.10); p[Animal.FOOTL].x = -0.8; p[Animal.FOOTR].x = -0.9; off = Vector3(0, -0.11, 0)
	a.skel.basis = Basis(turn.normalized(), turn.length()) if turn.length() > 0.001 else Basis(); a.skel.position = Vector3.ZERO
	# ствол
	var e2 := 1.0 - exp(-30.0 * d); var ci := _chest_inv(p); var ch := ci.affine_inverse() * Vector3(0, 0.5, 0); var pb := Basis(Vector3.RIGHT, clampf(pitch, -1.1, 1.1)); var o := Vector3(.085, -.035, -.175) if tw else Vector3(.035, .015, -.30) if Guns.is_gun(arm) else Vector3(.17, -.05, -.20)
	if aim and tw: o += Vector3(-.03, .035, .0)
	var g := Transform3D(pb, ch + pb * o); var u := clampf(t / dur, 0.0, 1.0)
	match move:
		"shot": var kk := 1.0 - smoothstep(0.0, 0.11, t); g.origin += pb * Vector3(0, 0.006, 0.040) * kk; g.basis = g.basis * Basis(Vector3.RIGHT, 0.10 * kk); e2 = 1.0 - exp(-70.0 * d)
		"reload": var v := smoothstep(0.0, 0.14, u) * (1.0 - smoothstep(0.86, 1.0, u)); g.basis = g.basis * Basis(Vector3.RIGHT, 0.30 * v) * Basis(Vector3.BACK, -0.35 * v); g.origin += Vector3(-0.02, -0.02, 0.03) * v; p[Animal.HEAD].x -= 0.25 * v
		"draw": var v := 1.0 - smoothstep(0.0, 1.0, u); g.basis = g.basis * Basis(Vector3.RIGHT, -0.9 * v); g.origin += Vector3(0, -0.12, 0.08) * v
		"knife", "stab": var v := sin(clampf(u * 1.6, 0.0, 1.0) * PI); g.origin = ch + pb * Vector3(.17 - .22 * v, .0, -.20 - .16 * v); g.basis = pb * Basis(Vector3.UP, 0.9 * v) * Basis(Vector3.BACK, 0.6 * v)
		"cook": g.origin = ch + Vector3(.20, .20, .06); e2 = 1.0 - exp(-18.0 * d); p[Animal.SPINE].y -= 0.35
		"throw": var v := smoothstep(0.0, 0.35, u); g.origin = ch + pb * Vector3(.20 - .10 * v, .22 - .10 * v, .06 - .40 * v); p[Animal.SPINE].y += 0.45 * v * (1.0 - smoothstep(0.6, 1.0, u))
		"plant": g = Transform3D(Basis(), Vector3(0, .12, -.34)); 
		"defuse": g.origin = ch + Vector3(.15, -.2, .10)
		"win": g = Transform3D(Basis(Vector3.RIGHT, 0.9), ch + Vector3(.13, .22, -.10))
		"die": g = Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(.26, .36, -.12)); e2 = 1.0 - exp(-9.0 * d)
	g = ci * g; _g = Transform3D(Basis(_g.basis.get_rotation_quaternion().slerp(g.basis.get_rotation_quaternion(), e2)), _g.origin.lerp(g.origin, e2))
func _finish(a: Animal, _d: float) -> void:
	var sk := a.skel; var g0 := sk.get_bone_global_pose(Animal.SPINE); var ch := g0 * Transform3D(Basis(), Vector3(0, -0.4, 0)); for o in _parts: o.visible = shown and not fp
	for o: Node3D in _att.values(): o.visible = shown and not fp
	if not is_instance_valid(main): return
	main.visible = on and shown and not (move == "throw" and t > dur * 0.35) and move != "defuse"; Outfit.shade(main, fp)
	if not on or move == "die": main.transform = ch * _g; return
	var g := ch * _g; g.origin = _near(ch, 1.0, g.origin); g.basis = g.basis.scaled_local(Vector3.ONE * (BIG if two(arm) else 1.0 if arm == "heart" else 1.6)); main.transform = g; var u := clampf(t / dur, 0.0, 1.0); Guns2.parts(main, arm, move, t, dur); var right := g.origin
	if move == "defuse": right = ch * Vector3(.07 + .02 * sin(t * 9.0), .10, -.30)
	reach(sk, g0, Animal.ARML, Animal.FOREL, 1.0, _near(ch, 1.0, right if two(arm) or arm == "heart" or move == "defuse" else g * Vector3(0, -0.030, 0.010))); var left := ch * Vector3(-.20, .30, -.06)
	if Guns.is_gun(arm): left = Guns2.paw(g, arm, move, t, dur, ch * Vector3(-.12, .27, -.10))
	elif move in ["plant", "defuse"]: left = ch * Vector3(-.07 - .02 * sin(t * 8.0 + 1.0), .10, -.30)
	elif arm == "heart": left = g * Vector3(-.10, 0, 0)
	elif move == "cook": left = ch * Vector3(-.10, .55, -.30)
	_left_ = left; reach(sk, g0, Animal.ARMR, Animal.FORER, -1.0, _near(ch, -1.0, left)); if u >= 1.0: pass
func muzzle() -> Vector3:
	if fp and is_instance_valid(eyes) and eyes.visible: return eyes.muzzle()
	return main.global_transform * Guns.v3(Guns.pts(arm).muz) if is_instance_valid(main) and Guns.is_gun(arm) else Vector3.ZERO
func dead_piece() -> void: if is_instance_valid(main): main.queue_free(); main = null
