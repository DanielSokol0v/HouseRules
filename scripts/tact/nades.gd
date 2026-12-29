class_name Nades extends Node
# гранаты: летят у всех по одним правилам, срабатывают по слову хозяина. Туман, вспышка, огонь, осколки
var g: Tact
var _fly := {}               # n -> {k, by, p, v, t, o}
var smokes: Array = []       # [точка, осталось, узел]
var fires: Array = []        # [точка, осталось, узел, чей, радиус]
const R := 0.055
const FUSE := {"frag": 1.55, "flash": 1.35, "smoke": 1.6, "fire": 9.0}
const SMOKE_R := 2.3
@rpc("authority", "call_local", "reliable") func wipe() -> void:
	for n: int in _fly: if is_instance_valid(_fly[n].o): _fly[n].o.queue_free()
	for q: Array in smokes + fires: if is_instance_valid(q[2]): q[2].queue_free()
	_fly = {}; smokes = []; fires = []
func throw_(n: int, k: String, by: int, from: Vector3, v: Vector3) -> void: var o := Guns.model(k); g.fx.root().add_child(o); o.position = from; _fly[n] = {"k": k, "by": by, "p": from, "v": v, "t": 0.0, "o": o, "still": 0.0}; if g.body(by): Snd.at("whoosh", g.body(by), -12.0, 1.5)
func _step(p: Vector3, v: Vector3, d: float) -> Array:   # отскок от мира: [место, скорость, удар]
	v.y -= 13.0 * d; var sp := g.play.get_world_3d().direct_space_state; var to := p + v * d; var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(p, to + v.normalized() * R, 1)); if h.is_empty(): return [to, v, 0.0, Vector3.ZERO]
	var nr: Vector3 = h.normal; var hit := absf(v.dot(nr)); v = v.bounce(nr); v = v.slide(nr) * 0.80 + nr * v.dot(nr) * (0.56 if hit > 2.0 else 0.35)   # звонкий отскок от стен, у самого пола быстро затихает
	return [h.position + nr * (R + 0.002), v, hit, nr]
func trail(p: Vector3, v: Vector3) -> PackedVector3Array:   # путь брошенной вещи с отскоками, по точке каждую 1/40 с
	var o := PackedVector3Array([p])
	for i in 90:
		var q := _step(p, v, 1.0 / 40); p = q[0]; v = q[1]; o.append(p); if q[2] > 0.0 and (q[3] as Vector3).y > 0.7 and v.length() < 1.2: break
	return o
func settle(p: Vector3, v: Vector3) -> Vector3:   # где вещь ляжет на пол
	var tr := trail(p, v); p = tr[-1]
	var h := g.play.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, .1, 0), p - Vector3(0, 6, 0), 1)); return h.position if h else p
func sees(a: Vector3, b: Vector3) -> bool: return g.play.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1)).is_empty()
func fogged(a: Vector3, b: Vector3) -> bool:   # между ними дым
	for q: Array in smokes: if q[1] < 13.4 and Geometry3D.get_closest_point_to_segment(q[0] + Vector3(0, .8, 0), a, b).distance_to(q[0] + Vector3(0, .8, 0)) < SMOKE_R * 0.8: return true
	return false
func _physics_process(d: float) -> void:
	if not g.here(): return
	for n: int in _fly.keys():
		var q: Dictionary = _fly[n]; q.t += d; if not is_instance_valid(q.o): _fly.erase(n); continue
		if q.still < 0.2:
			var s := _step(q.p, q.v, d); q.p = s[0]; q.v = s[1]; q.o.position = q.p; q.o.rotate(Vector3(q.v.z, 0.3, -q.v.x).normalized(), minf(q.v.length(), 9.0) * 1.8 * d); if s[2] > 1.0: Snd.at("t_clink" if q.k != "fire" else "t_glass", q.o, clampf(-14.0 + s[2] * 1.6, -14.0, 0.0), randf_range(0.9, 1.15))
			if s[2] > 0.0 and (s[3] as Vector3).y > 0.6: if q.k == "fire" and _boss(n): _burst(n, q); continue
			q.still = q.still + d if q.v.length() < 0.35 else 0.0
		if q.t > FUSE[q.k] and _boss(n) and (q.k != "smoke" or q.still > 0.05 or q.t > 3.0): _burst(n, q)
	for q: Array in smokes.duplicate(): q[1] -= d; if q[1] <= 0.0: smokes.erase(q); _rid(q[2])
	for q: Array in fires.duplicate():
		q[1] -= d; if q[1] > 0.6 and multiplayer.is_server() and g.phase == "live": g.burn(q[3], q[0], q[4], d)
		if smokes.any(func(s: Array) -> bool: return (s[0] as Vector3).distance_to(q[0]) < 2.6) and q[1] > 0.8: q[1] = 0.8; Snd.at("t_hiss", q[2], 0.0)
		if q[1] <= 0.8 and is_instance_valid(q[2]) and not q[2].has_meta("off"): _douse(q[2])
		if q[1] <= 0.0: fires.erase(q); _rid(q[2])
static func _rid(o: Variant) -> void: if is_instance_valid(o): (o as Node).queue_free()
func _douse(o: Node) -> void:
	o.set_meta("off", 1)
	for c in o.get_children():
		if c is GPUParticles3D: c.emitting = false
		elif c is Light3D: c.create_tween().tween_property(c, "light_energy", 0.0, 0.7)
func _boss(n: int) -> bool: return multiplayer.is_server() or n < 0   # свои гранаты в тире каждый взрывает сам
func _burst(n: int, q: Dictionary) -> void:
	if n < 0: pop(n, q.k, q.by, q.p); return
	var a := [n, q.k, q.by, q.p]; g._all(&"_pop", a); if g.phase == "live": g.popped(q.k, q.by, q.p)
func pop(n: int, k: String, by: int, at: Vector3) -> void:
	if n in _fly: if is_instance_valid(_fly[n].o): _fly[n].o.queue_free()
	_fly.erase(n); var s := g.fx.spot(at, {"frag": 3.5, "flash": 2.0, "smoke": 16.0, "fire": 9.0}[k]); var m := g.play.me(); var l := m.cam.global_position.distance_to(at)
	match k:
		"frag":
			var a := Snd.at("t_boom", s, 9.0, randf_range(0.95, 1.05)); a.max_distance = 110.0; a.unit_size = 14.0; Gfx.flash(s, Color("ffb050"), 8.0, 9.0, 0.35, 0.3); Gfx.ring(s, 4.2, Color(2.2, 1.4, 0.7), 0.4, 0.15); s.add_child(Gfx.burst(Gfx.bits(26, 0.5, Vector3.ONE * 0.2, Vector3.UP, 6.0, Vector2.ONE * 1.2, Color(3.0, 1.5, 0.5), "flame", Vector3.ZERO, 85.0))); s.add_child(Gfx.burst(Gfx.bits(24, 2.4, Vector3.ONE * 0.4, Vector3.UP, 3.4, Vector2.ONE * 1.7, Color(0.36, 0.32, 0.30, 0.6), "smoke", Vector3(0, 0.6, 0), 80.0))); s.add_child(Gfx.burst(Gfx.bits(40, 0.7, Vector3.ONE * 0.1, Vector3.UP, 11.0, Vector2(0.03, 0.34), Color(3.6, 2.2, 0.9), "streak", Vector3(0, -9, 0), 90.0))); if l < 12.0: g.me_.shake = maxf(g.me_.shake, 1.2 * (1.0 - l / 12.0))
		"flash":
			var a := Snd.at("t_pop", s, 7.0); a.max_distance = 90.0; Gfx.flash(s, Color.WHITE, 16.0, 14.0, 0.25, 0.2); s.add_child(Gfx.burst(Gfx.bits(30, 0.6, Vector3.ONE * 0.05, Vector3.UP, 7.0, Vector2(0.03, 0.3), Color(4, 4, 4), "streak", Vector3(0, -6, 0), 90.0)))
			var c := m.cam.global_position; if g.live_or_wait() and l < 26.0 and sees(at + Vector3(0, .12, 0), c) and not fogged(at, c): var f := (-m.cam.global_basis.z).dot((at - c).normalized()); var v := clampf(remap(f, -0.3, 0.6, 0.22, 1.0), 0.18, 1.0) * clampf(1.25 - l / 26.0, 0.25, 1.0); g.ui.dazzle(v); if v > 0.4: Snd.play("t_ring", -10.0 + v * 6.0)
		"smoke": Snd.at("t_hiss", s, 2.0); _smoke(s, at); smokes.append([at, 14.5, s])
		"fire": Snd.at("t_glass", s, 4.0); Snd.at("t_ignite", s, 4.0); _fire(s); fires.append([at, 7.5, s, by, 2.0]); Snd.at("fire", s, 2.0, 1.3, true).max_distance = 25.0
func _smoke(s: Node3D, _at: Vector3) -> void:   # один шар дыма, который считает шейдер: одинаково густой при любых настройках
	var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(2, 1.7, 2) * SMOKE_R * 1.15; m.mesh = b; m.material_override = Gfx.mat("t_smoke"); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.position.y = SMOKE_R * 0.62; s.add_child(m); m.set_instance_shader_parameter("grow", 0.0); m.set_instance_shader_parameter("seed", randf() * 9.0)
	var w := m.create_tween(); w.tween_method(func(v: float) -> void: m.set_instance_shader_parameter("grow", v), 0.0, 1.0, 1.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC); w.tween_interval(11.4); w.tween_method(func(v: float) -> void: m.set_instance_shader_parameter("fade", v), 0.0, 1.0, 2.0)
func _fire(s: Node3D) -> void:
	var a := Gfx.bits(80, 0.75, Vector3(1.35, 0.03, 1.35), Vector3.UP, 1.5, Vector2(0.55, 0.75), Color(2.6, 1.1, 0.35), "flame", Vector3(0, 0.8, 0), 12.0); a.position.y = 0.1; s.add_child(a); var b := Gfx.bits(18, 1.8, Vector3(1.2, 0.05, 1.2), Vector3.UP, 1.3, Vector2.ONE * 0.9, Color(0.16, 0.13, 0.12, 0.30), "smoke", Vector3(0, 0.7, 0), 15.0); b.position.y = 0.6; s.add_child(b)
	var c := Gfx.sparks(40, 1.4, Vector3(1.3, 0.1, 1.3), Vector3.UP, 1.8, 0.035, Color(3.0, 1.5, 0.5)); s.add_child(c); var l := OmniLight3D.new(); l.light_color = Color("ff8a3a"); l.light_energy = 3.0; l.omni_range = 5.5; l.position.y = 0.7; s.add_child(l); var w := l.create_tween().set_loops(60); w.tween_property(l, "light_energy", 2.3, 0.07); w.tween_property(l, "light_energy", 3.2, 0.09)
