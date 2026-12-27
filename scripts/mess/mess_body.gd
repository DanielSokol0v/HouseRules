class_name MessBody extends RigidBody3D
# одна склеенная куча: сколько бы ни было деталей, это одно тело. Считает её хозяин комнаты, у остальных она едет по снимкам
var g: Mess
var bid := 0
var parts := {}              # номер детали -> {k, x: где сидит, on: включена, t: сколько ещё}
var links: Array = []        # [a, b, точка]: чем склеено; b = 0 значит скала
var axle := 0                # для колеса: к какому телу на оси
var ax := Transform3D()      # и где оно на нём
var joint: HingeJoint3D
var views := {}
var hits := {}               # деталь -> удар за этот шаг
var age := 0.0
var ttl := 0.0               # камни и подарки не вечны
var idle := 0.0
var load_ := 0.0             # кто на куче стоит, кило
var _from: Transform3D
var _to: Transform3D
var _k := 1.0
var _ref := 0.0
var _low := 0                 # какая деталь касается
var _own: Array[int] = []    # форма -> деталь
static var _gum: StandardMaterial3D
func _init() -> void:
	collision_layer = 32; collision_mask = 1 | 32; continuous_cd = true; can_sleep = true; center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM; freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC; linear_damp = 0.12; angular_damp = 0.9
	var pm := PhysicsMaterial.new(); pm.friction = 0.95; pm.bounce = 0.04; physics_material_override = pm
func data() -> Array: return [bid, global_transform, parts, links, axle, ax, ttl > 0.0]
func anchored() -> bool: return links.any(func(l: Array) -> bool: return l[1] == 0)
func build() -> void:   # пересобрать твёрдое и вид после склейки или поломки
	for c in get_children(): remove_child(c); c.queue_free()
	views = {}; _own = []; var m := 0.0; var cm := Vector3.ZERO
	for pid: int in parts:
		var q: Dictionary = parts[pid]; var a: Dictionary = MessParts.ALL[q.k]; m += a.m; cm += (q.x as Transform3D).origin * float(a.m); var v := MessParts.view(q.k); v.transform = q.x; add_child(v); views[pid] = v
		for s: Array in a.sh: var c := CollisionShape3D.new(); c.shape = MessParts.shape(s); c.transform = (q.x as Transform3D) * MessParts.tilt(s); add_child(c); _own.append(pid)
	for l: Array in links: _blob(l[2])
	mass = maxf(1.0, m); center_of_mass = cm / maxf(1.0, m); var one := parts.size() == 1; var k0: String = parts[parts.keys()[0]].k if parts else ""
	if physics_material_override: physics_material_override.friction = 1.4 if k0 == "wheel" and one else 0.95
	var host: bool = g.multiplayer.is_server(); freeze = not host or anchored(); contact_monitor = host; max_contacts_reported = 6 if host else 0; sleeping = false; idle = 0.0
	if not host: _from = global_transform; _to = global_transform; _k = 1.0
func _blob(p: Vector3) -> void:   # жвачка на стыке
	if _gum == null: _gum = StandardMaterial3D.new(); _gum.albedo_color = Color("ff5aa8"); _gum.roughness = 0.16; _gum.clearcoat_enabled = true; _gum.clearcoat = 0.8; _gum.rim_enabled = true; _gum.rim = 0.4
	for i in 3: var o := MeshInstance3D.new(); var s := SphereMesh.new(); s.radial_segments = 14; s.rings = 7; s.radius = 0.12 - i * 0.03; s.height = s.radius * 1.5; o.mesh = s; o.material_override = _gum; o.layers = 2; o.position = p + Vector3(sin(i * 2.4 + p.x * 9.0), cos(i * 1.7) * 0.4, cos(i * 2.4 + p.z * 9.0)) * 0.085 * minf(i, 1.0); add_child(o)
func part_at(shape: int) -> int: return _own[shape] if shape >= 0 and shape < _own.size() else 0
func where(pid: int) -> Transform3D: return global_transform * (parts[pid].x as Transform3D)
func has(k: String) -> int:
	for pid: int in parts: if parts[pid].k == k: return pid
	return 0
func _integrate_forces(s: PhysicsDirectBodyState3D) -> void:
	var sum := {}
	for i in s.get_contact_count():
		var pid := part_at(s.get_contact_local_shape(i)); _low = pid; var j := s.get_contact_impulse(i).length(); if j < 15.0: continue
		sum[pid] = sum.get(pid, 0.0) + j
	for pid: int in sum: hits[pid] = maxf(hits.get(pid, 0.0), sum[pid])
func crash() -> void:   # куча резко встала: удар достаётся той детали, что коснулась
	var v := linear_velocity.length(); _ref = maxf(v, _ref - 0.7); var j := (_ref - v) * mass * 1.5   # удар растянут на несколько шагов
	if j > 60.0: var pid: int = _low if _low in parts else parts.keys()[0]; hits[pid] = maxf(hits.get(pid, 0.0), j)
	if v < 0.5: _ref = v
func snap(x: Transform3D, first: bool) -> void:   # пришёл снимок от хозяина
	if first or global_position.distance_to(x.origin) > 5.0: _from = x; _to = x; _k = 1.0; global_transform = x; return
	_from = global_transform; _to = x; _k = 0.0
func glide(d: float) -> void:   # у гостя: плавно к последнему снимку
	if _k >= 1.0: return
	_k = minf(1.0, _k + d / 0.085); global_transform = _from.interpolate_with(_to, _k)
func lively(d: float, near: bool) -> void:   # лопасти, огонь, дым
	if not near: return
	for pid: int in parts:
		var q: Dictionary = parts[pid]; var v: Node3D = views.get(pid); if v == null: continue
		match q.k:
			"fan": if q.on: v.get_node("Spin").rotation.z -= d * 28.0
			"spring": var u: float = v.get_meta("u", 0.0); u = move_toward(u, 0.0, d * 2.5); v.set_meta("u", u); var e := u * sin(u * 22.0); v.get_node("Plate").position.y = 0.13 + 0.30 * maxf(0, u) * absf(cos(u * 9.0)); v.get_node("Coil").scale.y = 1.0 + 1.0 * maxf(0, u) * absf(cos(u * 9.0)) + e * 0.0
			"engine": if q.on: v.position = (q.x as Transform3D).origin + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.006
		_smoke(pid, q, v)
func _smoke(pid: int, q: Dictionary, v: Node3D) -> void:
	var want: bool = q.on and q.k in ["engine", "rocket", "bomb"]; var has_ := v.has_node("Fx"); if want == has_: return
	if not want: var f := v.get_node("Fx"); f.name = "Old"; f.queue_free(); return
	var h := Node3D.new(); h.name = "Fx"; v.add_child(h); var p: GPUParticles3D
	match q.k:
		"engine": p = Gfx.bits(10, 1.1, Vector3.ONE * 0.03, Vector3.UP, 1.3, Vector2(0.30, 0.30), Color(0.35, 0.34, 0.36, 0.5), "smoke"); p.position = Vector3(-0.48, 0.36, 0.12); Snd.at("o_motor", v, -9.0, 1.0, true)
		"rocket":
			p = Gfx.bits(34, 0.42, Vector3(0.06, 0.02, 0.06), Vector3.DOWN, 7.0, Vector2(0.42, 0.62), Color(3.0, 1.3, 0.4), "flame", Vector3.ZERO, 9.0); p.position = Vector3(0, -0.5, 0); var s := Gfx.bits(26, 1.3, Vector3.ONE * 0.08, Vector3.DOWN, 3.0, Vector2(0.7, 0.7), Color(0.85, 0.82, 0.80, 0.45), "smoke", Vector3.ZERO, 24.0); s.position = Vector3(0, -0.8, 0); h.add_child(s); Snd.at("o_rocket", v, -2.0)
		_: p = Gfx.bits(16, 0.35, Vector3.ONE * 0.01, Vector3.UP, 1.6, Vector2(0.04, 0.14), Color(3.0, 1.8, 0.6), "streak", Vector3(0, -4, 0), 60.0); p.position = Vector3(0.14, 0.38, 0.03); Snd.at("o_fuse", v, -4.0)
	h.add_child(p)
func part_near(lp: Vector3) -> int:   # деталь, к которой точка ближе всего
	var b := 0; var bd := 1e9; for pid: int in parts: var d: float = Mess._gap(parts[pid], lp); if d < bd: bd = d; b = pid
	return b
