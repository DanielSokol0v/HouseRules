class_name CasinoPlace extends WildPlace
# лайнер «Большой куш»: море под штормом, дождь, молнии, качка, люстры, столы. Качка и погода считаются от общих часов
const ROOM := {"hall": Rect2(-12, -9, 24, 18), "bar": Rect2(12, -9, 10, 18), "vip": Rect2(-22, -9, 10, 9), "back": Rect2(-22, 0, 10, 9)}
var views: Array[CasinoView] = []
var chands: Array[Node3D] = []
var lamps: Array[OmniLight3D] = []
var red: Array[OmniLight3D] = []
var neon: CasinoNeon
var _in: AudioStreamPlayer
var _wet: AudioStreamPlayer
var gale := 0.0              # 0..1: корабль ложится на борт
var out_ := 0.0              # 0..1: свет погас
var _gale := 0.0
var _drk := 0.0
var _bolt := 0.0
var _next := 6.0
var _sea: ShaderMaterial
var _balls: Array[OmniLight3D] = []
static func create(m := "liner") -> CasinoPlace: var p := CasinoPlace.new(); p.id = "casino"; p.map = m; return p
static func room(p: Vector3) -> String:
	for k: String in ROOM: if ROOM[k].has_point(Vector2(p.x, p.z)): return k
	return "deck"
func build(m: String) -> void:
	views = []; chands = []; lamps = []; red = []; _balls = []; super(m)
	for c in get_children():
		if c is OmniLight3D:
			lamps.append(c); var top: bool = c.position.y > 3.2; if top: c.omni_range = 11.0; c.omni_attenuation = 0.7
			c.set_meta("e", c.light_energy * (0.62 if top else 1.0))
	for q: Array in info.swing: var o := Kit.kart("c_z_chand"); o.layers = 2; o.position = v(q); o.scale = Vector3(q[3], 1.0 + (float(q[3]) - 1.0) * 0.6, q[3]); add_child(o); chands.append(o)
	for i in info.tab.size(): var t := CasinoView.make(i, info.tab[i]); add_child(t); views.append(t)
	var gm := Gfx.mat("rainpane"); for q: Array in info.win: var o := MeshInstance3D.new(); var z := QuadMesh.new(); z.size = Vector2(q[4], q[5]); o.mesh = z; o.material_override = gm; o.position = v(q); o.rotation.y = q[3]; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o)
	for p: Vector3 in [Vector3(-8, 3.2, 0), Vector3(8, 3.2, 0), Vector3(17, 3.2, 0), Vector3(-17, 3.0, -4.5), Vector3(-17, 3.0, 4.5)]: var l := OmniLight3D.new(); l.position = p; l.light_color = Color("ff3020"); l.light_energy = 0.0; l.omni_range = 11.0; add_child(l); red.append(l)
	for i in 4: var l := OmniLight3D.new(); l.light_color = [Color("ff4a90"), Color("4a90ff"), Color("ffb040"), Color("a050ff")][i]; l.light_energy = 1.6; l.omni_range = 4.0; l.position = v(info.floor); add_child(l); _balls.append(l)
	_bits.queue_free(); _bits = null; neon = CasinoNeon.new(); add_child(neon); _carpet(self)
	for q: Array in [[Vector3(29, 6, 2), Vector3(8, 1, 12)], [Vector3(0, 6, 11.4), Vector3(22, 1, 2.2)], [Vector3(-2, 6, -11), Vector3(20, 1, 1.6)]]: var r := Gfx.bits(int(q[1].x * q[1].z * 3.2) + 40, 0.75, q[1], Vector3(-0.35, -1, 0.1), 15.0, Vector2(0.018, 0.62), Color(0.75, 0.85, 1.0, 0.42), "streak", Vector3(0, -8, 0), 2.0); r.position = q[0]; add_child(r)
	for q: Array in info.tip: var s := Gfx.bits(14, 5.0, Vector3(0.6, 0.1, 0.6), Vector3(-0.9, 0.7, 0.1), 2.6, Vector2(2.6, 2.6), Color(0.10, 0.11, 0.14, 0.55), "smoke", Vector3(-0.6, 0.2, 0), 10.0); s.position = v(q); add_child(s)
func _low() -> void:
	tide = Node3D.new(); add_child(tide); base = float(info.sea); _sea = Gfx.mat("sea"); var o := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(300, 300); p.subdivide_width = 149; p.subdivide_depth = 149; o.mesh = p; o.material_override = _sea; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.position.x = 7; o.extra_cull_margin = 8.0; tide.add_child(o); tide.position.y = base
func turn(c: float, d: float) -> void:
	super(c, d); _gale = move_toward(_gale, gale, d * 0.35); _drk = move_toward(_drk, out_, d * (6.0 if out_ > 0.5 else 1.4)); var k := 0.012 + 0.085 * _gale
	roll = Vector2(sin(c * 0.55), sin(c * 0.37 + 1.0) * 0.35) * k; var see := roll * 1.6; env.sky_rotation = Vector3(see.x, 0, see.y); tide.rotation = Vector3(see.x, 0, see.y) * 0.55; tide.position.y = base + sin(c * 0.55 + 0.7) * (0.25 + 0.7 * _gale)
	for i in chands.size(): var u := c * 1.7 + i * 0.9; chands[i].rotation = Vector3(-roll.x * 2.6 + sin(u) * 0.02 * (1.0 + 5.0 * _gale), i * 0.7, -roll.y * 2.6 + cos(u * 0.9) * 0.02 * (1.0 + 5.0 * _gale))
	_next -= d; _bolt = maxf(0.0, _bolt - d * 2.6)
	if _next < 0.0: _next = randf_range(7.0, 19.0) if gale < 0.5 else randf_range(3.0, 7.0); strike()
	var f := _bolt * (0.6 + 0.4 * sin(_bolt * 40.0)); RenderingServer.global_shader_parameter_set("flash", f); RenderingServer.global_shader_parameter_set("power", 1.0 - _drk); env.ambient_light_energy = float(info.air.amb[1]) * (1.0 - 0.72 * _drk) + f * 0.5
	neon.step(c, d, _drk); if _in: var o := float(room(_ear()) == "deck"); _in.volume_db = move_toward(_in.volume_db, lerpf(-20.0, -36.0, o), d * 14.0); _wet.volume_db = move_toward(_wet.volume_db, lerpf(-34.0, -15.0, o), d * 14.0)
	for l in lamps: l.light_energy = float(l.get_meta("e")) * (1.0 - _drk)
	for l in red: l.light_energy = _drk * (0.9 + 0.7 * sin(c * 5.0)); l.visible = _drk > 0.02
	var o := v(info.floor); for i in _balls.size(): var a := c * 0.9 + i * TAU / 4.0; _balls[i].position = o + Vector3(cos(a) * 2.4, -0.4 + 0.5 * sin(c * 2.0 + i), sin(a) * 2.4); _balls[i].light_energy = 1.6 * (0.6 + 0.4 * sin(c * 7.5 + i * 1.6)) * (1.0 - _drk)
func strike() -> void: _bolt = 1.0; await get_tree().create_timer(randf_range(0.25, 1.4)).timeout; if is_inside_tree(): Snd.play("z_thun%d" % (randi() % 3), -9.0 if room(_ear()) != "deck" else -2.0, randf_range(0.85, 1.1))
func _ear() -> Vector3: var c := get_viewport().get_camera_3d(); return c.global_position if c else Vector3.ZERO
func slick() -> bool: return false
func sole(p: Vector3) -> String: return {"hall": "o_snow", "vip": "o_snow", "back": "step", "bar": "wood", "deck": "wood"}[room(p)] if p.y < 2.0 else "wood"
func bed() -> void: _in = Snd.bed("b_z_in", -21.0, self); _wet = Snd.bed("b_z_out", -30.0, self)
# ---------- где гости: считается от общих часов, у всех одинаково. -1 вор
var _way := {}
func guest(i: int, c: float) -> Array:   # [место, куда смотрит, идёт ли]
	var sp := 0.75 if i >= 0 else 4.3
	if not i in _way:
		var P: Array = info.path[i].map(func(q: Array) -> Vector3: return v(q)) if i >= 0 else [Vector3(-10.6, 0, 4.2), Vector3(-2.2, 0, 4.1), Vector3(0, 0, 7.2), Vector3(2.2, 0, 4.1), Vector3(9.8, 0, 3.6), Vector3(17, 0, -3.4), Vector3(9.8, 0, -2.4), Vector3(0, 0, -2.2), Vector3(-9.8, 0, -2.0)]; var L := []; var t := 0.0
		for j in P.size(): var a: Vector3 = P[j]; var b: Vector3 = P[(j + 1) % P.size()]; var w := (5.0 + fposmod(i * 3.7 + j * 5.3, 7.0)) if i >= 0 else 0.0; var g := a.distance_to(b) / sp; L.append([t, w, g, a, b]); t += w + g
		_way[i] = [L, t]
	var u := fposmod(c + i * 13.0, _way[i][1]); for q: Array in _way[i][0]:
		if u > q[0] + q[1] + q[2]: continue
		var e: Vector3 = q[4] - q[3]; var w: float = u - q[0] - q[1]; return [q[3] + e * clampf(w / q[2], 0.0, 1.0), atan2(-e.x, -e.z), w > 0.0]
	return [_way[i][0][0][3], 0.0, false]
func _carpet(n: Node) -> void:   # вместо домашнего ковра яркий вегасский
	for c in n.get_children(): _carpet(c)
	if n is MeshInstance3D and n.mesh is ArrayMesh: for i in n.mesh.get_surface_count(): if n.mesh.surface_get_name(i).get_slice("|", 1) == "carpet": var m := (n.get_surface_override_material(i) as ShaderMaterial).duplicate(); m.set_shader_parameter("tex", load("res://art/casino/vegas.png")); m.set_shader_parameter("tint", Color(1.25, 1.2, 1.2)); n.set_surface_override_material(i, m)
