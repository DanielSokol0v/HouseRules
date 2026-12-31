class_name Shots extends Node3D
# снежки, ракеты и петарды. Полёт все считают одинаково, попадания решает хозяин
# g тяжесть, r размер, life живёт, chill сколько урона, push и up толчок, boom радиус взрыва, bn отскоки, sp скорость
const ALL := {
	"snow": {"m": "snowb", "sc": 0.55, "g": 9.0, "r": 0.16, "life": 3.5, "chill": 20.0, "push": 3.4, "up": 0.8, "sp": 15.0},
	"hard": {"m": "snowb", "sc": 0.85, "g": 8.0, "r": 0.24, "life": 3.5, "chill": 42.0, "push": 8.5, "up": 3.0, "sp": 22.0, "wall": 2},
	"icy": {"m": "snowb", "sc": 0.6, "g": 9.0, "r": 0.18, "life": 3.5, "chill": 24.0, "push": 2.0, "up": 0.5, "sp": 17.0, "slow": 3.0},
	"huge": {"m": "snowb", "sc": 2.0, "g": 9.0, "r": 0.5, "life": 5.0, "chill": 60.0, "push": 11.0, "up": 5.0, "sp": 19.0, "boom": 2.6, "wall": 4},
	"rk1": {"m": "rk1", "sc": 1.3, "g": 0.6, "r": 0.14, "life": 2.6, "chill": 30.0, "push": 7.0, "up": 3.4, "sp": 21.0, "boom": 2.2, "wall": 2, "fly": true},
	"rk2": {"m": "rk2", "sc": 1.5, "g": 0.0, "r": 0.16, "life": 4.2, "chill": 34.0, "push": 7.0, "up": 3.6, "sp": 12.5, "boom": 2.2, "wall": 2, "fly": true, "seek": 2.8},
	"rk3": {"m": "rk3", "sc": 1.5, "g": 5.0, "r": 0.20, "life": 5.0, "chill": 32.0, "push": 7.5, "up": 4.0, "sp": 17.0, "boom": 2.4, "wall": 2, "fly": true, "bn": 4, "el": 0.92},
	"rk4": {"m": "rk4", "sc": 1.0, "g": 1.2, "r": 0.34, "life": 4.0, "chill": 55.0, "push": 9.0, "up": 11.0, "sp": 14.0, "boom": 4.4, "wall": 4, "fly": true},
	"pet": {"m": "petard", "sc": 1.2, "g": 13.0, "r": 0.18, "life": 1.9, "chill": 36.0, "push": 11.0, "up": 5.5, "sp": 11.0, "boom": 3.0, "wall": 4, "bn": 9, "el": 0.42, "fuse": true},
	"shell": {"m": "rk1", "sc": 1.0, "g": 9.0, "r": 0.14, "life": 5.0, "chill": 22.0, "push": 5.0, "up": 4.0, "sp": 13.0, "boom": 1.9, "fly": true}}
const TINT := {"rk1": Color(2.6, 0.9, 0.5), "rk2": Color(1.8, 0.7, 2.6), "rk3": Color(0.5, 1.8, 2.6), "rk4": Color(0.6, 1.0, 3.0), "pet": Color(2.8, 2.0, 0.6), "shell": Color(2.6, 1.6, 0.5)}
var g: Winter
var all := {}
func add(n: int, k: String, p: Vector3, vel: Vector3, by: int, tgt: int) -> void:
	var a: Dictionary = ALL[k]; var o := Kit.kart("c_v_" + a.m); o.layers = 2; o.scale = Vector3.ONE * float(a.sc); var h := Node3D.new(); h.add_child(o); h.position = p; add_child(h)
	if a.get("fly", false): var t := Gfx.bits(26, 0.45, Vector3.ONE * 0.04, Vector3.ZERO, 0.6, Vector2(0.13, 0.13), TINT[k], "star", Vector3(0, -1.5, 0), 180.0); h.add_child(t); Snd.at("n_fly", h, -4.0, randf_range(0.9, 1.1))
	elif a.get("fuse", false): var t := Gfx.bits(16, 0.3, Vector3.ONE * 0.03, Vector3.UP, 1.4, Vector2(0.08, 0.08), Color(2.6, 1.8, 0.6), "star", Vector3(0, -3, 0), 70.0); t.position.y = 0.3; h.add_child(t); Snd.at("w_fuse", h, -4.0)
	elif k == "huge": var t := Gfx.bits(20, 0.5, Vector3.ONE * 0.3, Vector3.ZERO, 0.6, Vector2(0.14, 0.14), Color(0.95, 1.0, 1.1, 0.8), "dot", Vector3(0, -3, 0), 180.0); h.add_child(t)
	all[n] = {"k": k, "p": p, "v": vel, "by": by, "tgt": tgt, "t": 0.0, "n": h, "bn": int(a.get("bn", 0)), "off": false}
func wipe() -> void:
	for n: int in all: all[n].n.queue_free()
	all = {}
func pop(n: int, p: Vector3) -> void:
	if not n in all: return
	var e: Dictionary = all[n]; all.erase(n); e.n.queue_free(); WinterFx.pop(g, e.k, p)
func ray(a: Vector3, b: Vector3) -> Dictionary: return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))
func _physics_process(d: float) -> void:
	if not g.here(): return
	for n: int in all.keys():
		if not n in all: continue
		var e: Dictionary = all[n]; var a: Dictionary = ALL[e.k]; e.t += d; var srv := multiplayer.is_server()
		if e.t > float(a.life): if srv: g.burst(n); continue
		if e.t > float(a.life) + 0.5: pop(n, e.p); continue
		if e.off: continue
		var vv: Vector3 = e.v; if a.has("seek") and e.t > 0.18: var q := g.body(e.tgt); if q and q.visible: var w: Vector3 = (q.position + Vector3(0, 0.6, 0) - e.p).normalized() * float(a.sp); vv = vv.slerp(w, 1.0 - exp(-float(a.seek) * d)) if vv.length() > 0.1 else w
		vv.y -= float(a.g) * d; var to: Vector3 = e.p + vv * d; var h := ray(e.p, to + vv.normalized() * float(a.r) * 0.6)
		if srv:
			var z := g.struck(e, to, float(a.r)); if z: g.burst(n, z); continue
		if h:
			if e.bn > 0:
				e.bn -= 1; var nn: Vector3 = h.normal; vv = vv.bounce(nn) * float(a.el); to = h.position + nn * float(a.r) * 0.7; if a.has("fuse") and vv.length() < 1.2: vv = Vector3.ZERO; e.off = true
				if vv.length() > 2.0: WildFx.at(g, "n_tock", to, -8.0, randf_range(0.9, 1.2))
			elif srv: e.p = h.position + h.normal * 0.05; g.burst(n, 0, h.collider); continue
			else: e.off = true; to = h.position
		e.p = to; e.v = vv; var o: Node3D = e.n; o.position = to
		if a.get("fly", false) and vv.length() > 0.5 and absf(vv.normalized().y) < 0.99: o.look_at(to + vv)
		else: o.rotation += Vector3(7, 3, 0) * d
