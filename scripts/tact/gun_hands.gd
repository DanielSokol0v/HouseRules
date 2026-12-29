class_name GunHands extends FightHands
# лапы и оружие из глаз: доставание, прицел, отдача на пружине, перезарядка, осмотр, бросок
var _k := ""
var _sp := Vector3.ZERO      # пружина отдачи: назад, вверх, вбок
var _sv := Vector3.ZERO
var _bob := 0.0
var _seen := -1.0
var hidden := false          # смотрит в оптику
func gr() -> GunRig: return r as GunRig
func _build() -> void:
	super()   # он копирует оружие с тела: здесь рисуем своё, копию убираем, иначе второй ствол висит сверху
	for o: Node3D in [main, other]: if is_instance_valid(o): remove_child(o); o.queue_free()
	main = null; other = null
	_k = gr().arm; if _k != "": main = Guns.model(_k); add_child(main); FightRig._lay(main, 2); _calm(main)
func bang(k: String) -> void:
	var c: String = Guns.ALL[k].cat; var s: float = {"pistol": 1.7, "smg": 1.0, "rifle": 1.4, "shotgun": 3.0, "sniper": 3.2, "heavy": 1.2}.get(c, 1.0); _sv += Vector3(1.9 * s, 1.4 * s, randf_range(-0.8, 0.8) * s)
static func hip(k: String) -> Vector3: return {"pistol": Vector3(.098, -.128, -.345), "smg": Vector3(.112, -.138, -.245), "": Vector3(.13, -.13, -.30), "nade": Vector3(.13, -.13, -.28), "heavy": Vector3(.135, -.185, -.25)}.get(Guns.ALL[k].cat, Vector3(.116, -.142, -.225))   # справа внизу, стволом к перекрестию: середина экрана всегда свободна
func _process(d: float) -> void:
	if not is_instance_valid(a) or a.rig != r: visible = false; return
	visible = r.fp and r.on and not r.move in ["die"] and not hidden; var R := gr()
	_sv += (-_sp * 260.0 - _sv * 21.0) * minf(d, 0.02); _sp += _sv * minf(d, 0.02)
	if not visible: return
	var sig := str(R.arm, R.side, R.look, r.lost); if sig != _sig: _sig = sig; _build()
	_aim = move_toward(_aim, 1.0 if r.aim and not r.move in ["reload", "draw"] else 0.0, d * 7.5); var u := smoothstep(0.0, 1.0, _aim); var cam: Node3D = get_parent(); var now := Vector2(cam.global_rotation.y, cam.global_rotation.x); var dv := Vector2(angle_difference(_was.x, now.x), now.y - _was.y); _was = now
	_sway = _sway.lerp((dv / maxf(d, 0.001)).limit_length(6.0) * 0.006, 1.0 - exp(-10.0 * d)); var wk := clampf(a.speed / 3.0, 0.0, 1.0) * (1.0 - 0.8 * u); var st := a._step
	position = (Vector3(_sway.x + sin(st) * 0.008 * wk, -_sway.y - absf(cos(st)) * 0.011 * wk + sin(a._t * 1.7) * 0.0025, 0) + Vector3(0, 0, 0)) * 0.4; rotation = Vector3(-_sway.y, _sway.x, sin(st) * 0.010 * wk) * 0.8
	var k := R.arm; if k == "" or main == null: _reach("r", Vector3(0.18, -0.30, -0.26)); _reach("l", Vector3(-0.18, -0.30, -0.26)); return
	var q := clampf(r.t / R.dur, 0.0, 1.0) if r.move != "" else 1.0; var h := Transform3D(Basis(Vector3.RIGHT, 0.03) * Basis(Vector3.UP, 0.05), hip(k)); var g := h
	if Guns.is_gun(k): g = h.interpolate_with(Transform3D(Basis(Vector3.UP, 0.03), hip(k) + Vector3(-0.022, -0.012, 0.045)), u)   # прицеливание приближает взгляд, а ствол остаётся сбоку и не закрывает цель
	match r.move:
		"draw": var v := 1.0 - smoothstep(0.0, 0.75, q); g = Transform3D(Basis(Vector3.RIGHT, -0.95 * v) * Basis(Vector3.BACK, 0.5 * v) * g.basis, g.origin + Vector3(0.02, -0.22, 0.05) * v)
		"reload":
			var v := smoothstep(0.0, 0.14, q) * (1.0 - smoothstep(0.88, 1.0, q)); var j := 0.03 * sin(clampf((q - 0.56) / 0.08, 0.0, 1.0) * PI) - 0.04 * sin(clampf((q - 0.70) / 0.14, 0.0, 1.0) * PI); if Guns.ALL[k].get("shells", false): v = 1.0; j = 0.025 * sin(q * PI)
			g = Transform3D(Basis(Vector3.BACK, 0.42 * v) * Basis(Vector3.RIGHT, 0.34 * v + j) * g.basis, g.origin + Vector3(-0.045, -0.005 + j * 0.3, 0.0) * v)
		"look": var v := smoothstep(0.0, 0.2, q) * (1.0 - smoothstep(0.82, 1.0, q)); var w := sin(clampf((q - 0.2) / 0.6, 0.0, 1.0) * PI); g = Transform3D(Basis(Vector3.UP, 0.95 * v - 1.5 * w * v) * Basis(Vector3.BACK, -0.75 * v + 1.2 * w) * Basis(Vector3.RIGHT, 0.25 * v) * g.basis, g.origin + Vector3(-0.07, 0.06, -0.04) * v)
		"knife": var v := sin(clampf(q * 1.7, 0.0, 1.0) * PI); g = Transform3D(Basis(Vector3.UP, 1.1 * v) * Basis(Vector3.BACK, 0.9 * v) * g.basis, g.origin + Vector3(-0.22, 0.05, -0.10) * v)
		"stab": var v := sin(clampf(q * 1.5, 0.0, 1.0) * PI); g = Transform3D(Basis(Vector3.RIGHT, 0.2 * v) * g.basis, g.origin + Vector3(-0.10, 0.06, -0.22) * v)
		"cook": g.origin = g.origin.lerp(Vector3(.17, -.05, -.20), smoothstep(0.0, 0.5, q)); g.basis = Basis(Vector3.RIGHT, 0.5 * q) * g.basis
		"throw": var v := smoothstep(0.0, 0.35, q); g.origin = Vector3(.17, -.05, -.20).lerp(Vector3(.03, .0, -.50), v) + Vector3(0, -0.3, 0) * smoothstep(0.4, 0.9, q)
		"plant": g = Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0, -.24, -.34) + Vector3(0, 0.006 * sin(r.t * 9.0), 0))
		"defuse": g.origin = Vector3(.3, -.5, 0)
	g.origin += Vector3(_sp.z * 0.010, _sp.y * 0.05 * (1.0 - 0.5 * u), _sp.x * 0.22) * 0.5; g.basis = Basis(Vector3.RIGHT, _sp.y * 0.55 * (1.0 - 0.75 * u)) * Basis(Vector3.BACK, _sp.z * 0.10) * g.basis
	var sm: float = {"pistol": 1.45, "": 1.5, "nade": 1.5}.get(Guns.ALL[k].cat, 1.0) if k != "heart" else 1.0; var held := g; if sm > 1.0: g.basis = g.basis.scaled_local(Vector3.ONE * sm); held = g * Transform3D(Basis(), Vector3(0, -0.040, 0.016) if Guns.is_gun(k) else Vector3(0, 0, 0.02) if k == "knife" else Vector3(0, -0.055, 0.02))
	main.transform = g; main.visible = not (r.move == "throw" and q > 0.35) and r.move != "defuse"; Guns2.parts(main, k, r.move, r.t, R.dur)
	if r.move == "defuse": _reach("r", Vector3(.07 + .02 * sin(r.t * 9.0), -.20 + .01 * sin(r.t * 13.0), -.36)); _reach("l", Vector3(-.07, -.20 + .01 * sin(r.t * 11.0), -.36)); return
	var right := held.origin; if k in ["hush", "verdict"] and r.move == "shot": right = right.lerp(g * (Guns.v3(Guns.pts(k).eject) + Vector3(0.03, 0, 0.05)), Guns2._bump(q, 0.18, 0.30, 0.80, 0.92))
	_reach("r", right)
	var at := Vector3.ZERO
	if Guns.is_gun(k): at = Guns2.paw(g, k, r.move, r.t, R.dur, Vector3(-0.14, -0.38, -0.14)); if r.move == "reload" and at.y > -0.30: at.z = minf(at.z, -0.29); at.y = minf(at.y, -0.135); at.x = minf(at.x, 0.05)   # лапа у затвора не лезет в глаза
	if Guns.is_gun(k): _reach("l", at)
	elif k == "heart": _reach("l", g * Vector3(-.11, 0, 0))
	elif r.move == "cook": _reach("l", Vector3(-.10, -.10, -.40))
	else: _reach("l", Vector3(-0.20, -0.36, -0.22))
func muzzle() -> Vector3: return main.global_transform * Guns.v3(Guns.pts(_k).muz) if main and Guns.is_gun(_k) else global_position
