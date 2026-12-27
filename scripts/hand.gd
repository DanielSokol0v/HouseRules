class_name GhostHand extends Node3D
# призрачная рука: летит за игроком всё быстрее, за ней тянется рукав до самой двери
var home := Vector3.ZERO
var speed := 4.5
var closed := false: set = _close
var trail: Array[Vector3] = []
var root := Vector3.INF       # рука растёт из дыры в этом месте пола и никуда не летит
var bulge := 1.0
var _open: MeshInstance3D
var _grab: MeshInstance3D
var _arm := MeshInstance3D.new()
var _mesh := ImmediateMesh.new()
var _t := randf() * 9.0
static var _mt: ShaderMaterial
static func skin() -> ShaderMaterial:
	if _mt == null:
		_mt = ShaderMaterial.new()
		_mt.shader = load("res://shaders/ghost.gdshader")
		_mt.set_shader_parameter("fade_lo", -5.0)
		_mt.set_shader_parameter("fade_hi", -4.0)
		_mt.set_shader_parameter("body", 0.72)
		_mt.set_shader_parameter("glow", 0.75)
	return _mt
func _ready() -> void:
	skin()
	for n in ["hand_open", "hand_grab"]:
		var m := MeshInstance3D.new()
		var src: ArrayMesh = load("res://art/%s.res" % n)
		m.mesh = src
		m.scale = Vector3.ONE * 2.1
		m.set_surface_override_material(0, _mt)
		m.layers = 4
		add_child(m)
		if n == "hand_open": _open = m
		else: _grab = m
	_grab.visible = false
	_arm.mesh = _mesh
	_arm.top_level = true
	_arm.layers = 4
	_arm.custom_aabb = AABB(Vector3(-15, -3, -20), Vector3(30, 16, 40))
	add_child(_arm)
	home = global_position
	trail = [home]
	var l := OmniLight3D.new()
	l.light_color = Color("5dff95")
	l.light_energy = 1.2 if root == Vector3.INF else 0.28
	l.omni_range = 3.5
	l.light_cull_mask = 3
	add_child(l)
func _close(v: bool) -> void:
	closed = v
	_open.visible = not v
	_grab.visible = v
func fly(to: Vector3, d: float) -> float:   # -> сколько осталось
	speed += 3.0 * d; var g := to - global_position; var l := g.length(); var dir := g / maxf(l, 0.001); global_position += dir * minf(l, speed * d); aim(dir); return l
func aim(dir: Vector3) -> void:
	if dir.length() > 0.1 and absf(dir.y) < 0.98: global_basis = global_basis.orthonormalized().slerp(Basis.looking_at(dir), 0.25)
func grip(p: Vector3, to: Vector3, out: Vector3, d: float) -> void:   # встать в точку, пальцами к to, ладонью внутрь (out смотрит наружу)
	global_position = p; var f := to - p; if f.length() < 0.01: return
	f = f.normalized(); var u := (out.normalized() * (absf(f.y) + 0.15) + Vector3.UP * (1.0 - absf(f.y))).normalized(); if absf(u.dot(f)) > 0.97: u = out.normalized()
	var s := global_basis.x.length(); global_basis = Basis(global_basis.orthonormalized().get_rotation_quaternion().slerp(Basis.looking_at(f, u).get_rotation_quaternion(), 1.0 - exp(-16.0 * d))).scaled(Vector3.ONE * s)
func _limb() -> void:   # предплечье и плечо одной плавной дугой от дыры до запястья: внизу толще, у локтя утолщение
	var bz := global_basis.z; var sz := bz.length(); var w := global_position + bz * 0.45; var l := root.distance_to(w); var a := root; var b := root + Vector3.UP * maxf(0.35, l * 0.55); var c := w + bz.normalized() * clampf(l * 0.42, 0.1, 0.7); var pts: Array[Vector3] = []; var n := 26
	for i in n + 1: var u := i / float(n); pts.append(a.bezier_interpolate(b, c, w, u))
	_mesh.clear_surfaces(); _mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _mt); var x := Vector3.ZERO; var ring: Array = []
	for i in n + 1:
		var u := i / float(n); var f := (pts[mini(i + 1, n)] - pts[maxi(i - 1, 0)]).normalized(); if x == Vector3.ZERO: x = f.cross(Vector3.FORWARD).normalized() if absf(f.z) < 0.9 else Vector3.RIGHT
		x = (x - f * x.dot(f)).normalized(); var y := x.cross(f); var r := sz * (0.108 + 0.085 * pow(1.0 - u, 1.4) + 0.040 * exp(-pow((u - 0.52) / 0.16, 2.0)) * bulge) * (1.0 + 0.03 * sin(_t * 7.0 - u * 9.0)); var q: Array = []
		for j in 15: var an := TAU * j / 14.0; var nn := x * cos(an) + y * sin(an); q.append([pts[i] + nn * r, nn])
		ring.append(q)
	for i in n: for j in 14: for v: Array in [ring[i][j], ring[i][j + 1], ring[i + 1][j], ring[i][j + 1], ring[i + 1][j + 1], ring[i + 1][j]]: _mesh.surface_set_color(Color("b4ffc6")); _mesh.surface_set_normal(v[1]); _mesh.surface_add_vertex(v[0])
	_mesh.surface_end()
func _process(d: float) -> void:
	_t += d
	if root != Vector3.INF: _limb(); return
	if trail[-1].distance_to(global_position) > 0.35 * global_basis.z.length(): trail.append(global_position)
	if closed:   # втягивается по своему же следу
		while trail.size() > 1 and trail[-1].distance_to(home) > global_position.distance_to(home): trail.pop_back()
	var bz := global_basis.z; var sz := bz.length(); var wrist := global_position + bz * 0.60; var p: Array[Vector3] = []   # рукав входит точно в запястье и продолжает его направление
	for q in trail: if q.distance_to(global_position) > 1.5 * sz or p.is_empty(): p.append(q)
	_mesh.clear_surfaces()
	if p[0].distance_to(wrist) < 0.3: return
	for n in 6: for i in range(1, p.size() - 1): p[i] = (p[i - 1] + p[i] * 2.0 + p[i + 1]) * 0.25
	p.append(global_position + global_basis.z * 1.0); p.append(wrist); p.append(global_position + global_basis.z * 0.45)
	var c: Array[Vector3] = []   # гладкая кривая через эти точки
	for i in p.size() - 1:
		var a0 := p[maxi(i - 1, 0)]; var a3 := p[mini(i + 2, p.size() - 1)]
		for u in 4: c.append(p[i].cubic_interpolate(p[i + 1], a0, a3, u / 4.0))
	c.append(p[-1]); var last := c.size() - 1
	for n in 8: for i in range(1, last - 3): c[i] = (c[i - 1] + c[i] * 2.0 + c[i + 1]) * 0.25   # локоть скругляется
	for i in range(1, last - 6): c[i] += Vector3(0, sin(_t * 4.0 + i * 0.35) * 0.05, 0)
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _mt); var ring: Array = []; var a := Vector3.ZERO
	for i in c.size():
		var f := (c[mini(i + 1, last)] - c[maxi(i - 1, 0)]).normalized()
		if a == Vector3.ZERO: a = f.cross(Vector3.UP).normalized() if absf(f.y) < 0.95 else Vector3.RIGHT
		a = (a - f * a.dot(f)).normalized(); var b := a.cross(f); var w := sz * 0.108 + (0.022 * sin(_t * 9.0 - i * 0.45) if i < last - 6 else 0.0); var r: Array = []
		for j in 13: var an := TAU * j / 12.0; var n := a * cos(an) + b * sin(an); r.append([c[i] + n * w, n])
		ring.append(r)
	for i in ring.size() - 1:
		for j in 12:
			for v: Array in [ring[i][j], ring[i][j + 1], ring[i + 1][j], ring[i][j + 1], ring[i + 1][j + 1], ring[i + 1][j]]: _mesh.surface_set_color(Color("b4ffc6")); _mesh.surface_set_normal(v[1]); _mesh.surface_add_vertex(v[0])
	_mesh.surface_end()
