class_name Guns2
# механика оружия в кадре: затвор, магазин, барабан и левая лапа. Одно и то же для вида из глаз и со стороны
static func _bump(u: float, a: float, b: float, c: float, e: float) -> float: return smoothstep(a, b, u) * (1.0 - smoothstep(c, e, u))
static func parts(n: Node3D, k: String, move: String, t: float, dur: float) -> void:
	var mag := n.get_node_or_null("mag") as Node3D; var bolt := n.get_node_or_null("bolt") as Node3D; var part := n.get_node_or_null("part") as Node3D; var u := clampf(t / dur, 0.0, 1.0); var q: Dictionary = Guns.ALL[k]; var back := 0.0; var pump: bool = k == "grump"; var slow: bool = k in ["hush", "verdict"]
	match move:
		"shot": back = _bump(t, 0.10, 0.28, 0.34, 0.55) if pump else _bump(u, 0.30, 0.48, 0.60, 0.80) if slow else 1.0 - smoothstep(0.02, 0.09, t)
		"reload": back = 0.0 if q.get("shells", false) else _bump(u, 0.70, 0.78, 0.80, 0.85)
		"draw": back = 0.0 if pump or slow else _bump(u, 0.45, 0.65, 0.68, 0.80)
	if bolt: bolt.position = bolt.get_meta("at", Vector3.ZERO) + Vector3(0, 0, (0.075 if pump or slow else 0.034) * back); if slow: bolt.rotation.z = 1.1 * (_bump(u, 0.22, 0.32, 0.78, 0.88) if move == "shot" else _bump(u, 0.62, 0.70, 0.86, 0.92) if move == "reload" else 0.0)
	if part:
		if move == "shot" and t < part.get_meta("t", 9.0): part.set_meta("n", part.get_meta("n", 0) + 1)   # новый выстрел
		part.set_meta("t", t if move == "shot" else 9.0); var i: int = part.get_meta("n", 0)
		if k == "baron": part.position = part.get_meta("at") + Vector3(-0.030 * (_bump(u, 0.08, 0.18, 0.80, 0.90) if move == "reload" else 0.0), 0, 0); part.rotation.z = (i - 1 + smoothstep(0.0, 0.12, t if move == "shot" else 9.0)) * TAU / 6.0
		elif k == "organ": part.rotation.x -= 0.5 if move == "shot" else 0.0   # ручка крутится
		elif k == "grinder": part.rotation.z += 0.6 if move == "shot" else 0.0
	if mag:
		if move == "reload" and not q.get("shells", false): var out := smoothstep(0.16, 0.32, u) * (1.0 - smoothstep(0.42, 0.60, u)); var dn: Vector3 = Vector3(-0.02, -0.20, 0.03) if Guns.slot(k) == 1 else Vector3(0, -0.16, 0.04); mag.position = dn * out; mag.visible = not (u > 0.30 and u < 0.42)
		else: mag.position = Vector3.ZERO; mag.visible = true
static func paw(g: Transform3D, k: String, move: String, t: float, dur: float, belt: Vector3) -> Vector3:   # где левая лапа
	var P := Guns.pts(k); var fore := Guns.v3(P.fore); var mg := Guns.v3(P.mag); var u := clampf(t / dur, 0.0, 1.0); var q: Dictionary = Guns.ALL[k]
	if k == "grump" and move == "shot": fore.z += 0.075 * _bump(t, 0.10, 0.28, 0.34, 0.55)
	if move != "reload": return g * fore
	if q.get("shells", false): var v := _bump(u, 0.30, 0.55, 0.75, 1.0); var a := belt.lerp(g * mg, v); return a
	var to := g * mg; var o := (g * fore).lerp(to, smoothstep(0.03, 0.15, u)); var dn := g * (mg + (Vector3(-0.02, -0.20, 0.03) if Guns.slot(k) == 1 else Vector3(0, -0.16, 0.04)))
	o = o.lerp(dn, smoothstep(0.16, 0.30, u)).lerp(belt, _bump(u, 0.28, 0.36, 0.38, 0.46)); o = o.lerp(to, smoothstep(0.44, 0.60, u)); var bz := g * (Guns.v3(P.eject) + Vector3(-0.02, 0.02, 0.04)); o = o.lerp(bz, _bump(u, 0.64, 0.70, 0.84, 0.88) if Guns.slot(k) == 1 else 0.0); return o.lerp(g * fore, smoothstep(0.86, 0.97, u))
