class_name CampPlace extends Place
# летний лагерь «Маньяка»: рельеф, озеро, дома, лес. Собирается кодом из моделей c_*, одинаково у всех (случай с постоянным зерном)
const W2 := 47.0             # докуда можно ходить: половина ширины
const Z0 := -33.0            # берег
const Z1 := 47.0             # забор у ворот
const HOLES := {   # проёмы домов: [вид, x, z, поворот] d дверь, w окно, o проём без двери
	"cabin": [["d", -1.2, 2.5, 0.0], ["d", 3.2, -1.15, PI / 2], ["w", 1.35, 2.5, 0.0], ["w", -1.3, -2.5, 0.0]],
	"lodge": [["d", -2.65, 5.0, 0.0], ["d", 2.65, 5.0, 0.0], ["d", 1.55, -5.0, 0.0], ["d", -9.0, 0.0, PI / 2], ["w", -6.3, 5.0, 0.0], ["w", 6.3, 5.0, 0.0], ["w", -3.6, -5.0, 0.0], ["w", 9.0, -2.0, PI / 2], ["o", 4.4, -3.05, PI / 2], ["o", 4.4, 2.15, PI / 2], ["o", 6.75, -0.4, 0.0]],
	"gatehouse": [["d", 0.0, 1.8, 0.0], ["d", 2.1, -0.65, PI / 2], ["w", 0.0, -1.8, 0.0], ["w", -2.1, 0.0, PI / 2]],
	"boathouse": [["d", 0.0, 3.0, 0.0], ["d", 0.0, -3.0, 0.0], ["w", -2.7, 0.0, PI / 2]],
	"shed": [["d", -0.85, 1.9, 0.0], ["d", 0.85, -1.9, 0.0], ["w", 2.2, 0.0, PI / 2]]}
const FLOOR := {"cabin": [[2.6, 2.0], [-2.7, 1.9], [0.6, -2.0]], "lodge": [[-8.3, -4.3], [-4.0, 4.2], [3.6, 0.2], [5.2, -1.2], [8.3, 0.7], [3.4, -4.3]], "gatehouse": [[1.5, 1.3]], "boathouse": [[-1.0, -2.3], [0.6, 2.3]], "shed": [[1.6, -0.4], [-0.4, 0.4]]}   # куда на полу влезет большая деталь
const TOP := {"cabin": [[0.3, 0.70, -0.62], [0.95, 0.70, -0.62]], "lodge": [[-7.2, 0.78, 1.55], [-0.6, 0.78, -2.1], [6.2, 0.88, -2.35], [5.9, 0.80, 4.2], [7.0, 0.96, -4.4]], "gatehouse": [[-1.1, 0.80, -1.05]], "shed": [[-1.4, 0.83, -1.15]], "boathouse": [[1.9, 0.77, -2.2]]}   # мелочь на столах
const PATHS := [[[0, 50], [0, 40], [0.5, 31], [1, 24], [0, 14], [0, 5]], [[0, 5], [-6, 4], [-11.5, 5]], [[1, 2], [8, -3], [15, -8], [17.6, -12]], [[1, 4], [12, 5], [24, 3.5]], [[1, 15], [10, 18], [17, 17]], [[-1, -1], [-3, -8], [-5, -14.5]], [[-4, -10], [-14, -13], [-24, -14]], [[2, -2], [5, -14], [9, -23]], [[9, -23], [4.5, -28], [3, -33]], [[15, -8], [24, -19], [33, -20]], [[1, 27], [-14, 27], [-27, 31]], [[-14, 27], [-12.5, 17]], [[3, 37], [8, 37.5]], [[24, 3.5], [34, 12]], [[-24, -14], [-34, -4], [-35, 14], [-27, 31]]]
var spots := {"floor": [], "top": []}   # где могут лежать вещи: общие координаты
var vaults: Array = []       # окна: {p, yaw}
var leaves: Array = []       # двери: {p, yaw, node, open, gone}
var hides: Array = []        # шкафы, будки: {p, yaw, kind}
var bushes: Array = []
var pals: Array = []         # заслоны: {p, yaw, node, state}
var cages: Array = []        # {p, yaw, node, leaf, fire}
var boxes: Array = []        # все твёрдые коробки: Transform3D с размером в базисе, для сетки ходов
var trunks: Array = []       # [x, z, r]
var _junk: Array[Node] = []  # щепки, убираются перед новым матчем
var _wheel: Node3D
var _oars: Node3D
var _head: Array[SpotLight3D] = []
var _tail: Array[Node3D] = []
var _home0: Transform3D
var _boat0: Transform3D
func inside(p: Vector3) -> bool:   # под крышей
	for q: Array in _homes: var s: Vector2 = SIZE[q[0]]; var v := Basis(Vector3.UP, q[3]).inverse() * Vector3(p.x - q[1], 0, p.z - q[2]); if absf(v.x) < s.x and absf(v.z) < s.y: return true
	return p.z < Z0 + 0.6 and absf(p.x - 3.0) < 2.5
func reset() -> void:   # лагерь как в начале матча
	for n in _junk: if is_instance_valid(n): n.queue_free()
	_junk.clear(); car.transform = _home0; boat.transform = _boat0; car.visible = true; boat.visible = true; gates_open(0.0); get_node("GateWall").process_mode = Node.PROCESS_MODE_INHERIT; lever.get_node("Arm").rotation.x = -0.5; beams(false); fitted({}); oared(false)
	for q: Dictionary in pals: q.state = 0; q.cs.set_deferred("disabled", true); q.node.visible = true; _pal_pose(q, 0.0)
	for q: Dictionary in leaves: q.gone = false; q.open = true; q.cs.set_deferred("disabled", true); q.node.visible = true; q.node.rotation.y = q.yaw + 1.75
	for q: Dictionary in cages: q.leaf.rotation.y = -1.9; q.fire.set_meta("e", 1.1)
func fitted(got: Dictionary) -> void: _wheel.visible = got.get("wheel", 0) > 0
func oared(v: bool) -> void: _oars.visible = v
func beams(v: bool) -> void:
	for l in _head: l.visible = v
	for m in _tail: m.visible = v
func _rig() -> void:   # что появляется на машине и лодке по ходу матча
	_home0 = car.transform; _boat0 = boat.transform; _wheel = Kit.kart("c_wheel"); _wheel.position = Vector3(0.92, 0.42, -1.45); car.add_child(_wheel); _oars = Kit.kart("c_oars"); _oars.position = Vector3(0, 0.28, -0.1); boat.add_child(_oars)
	for s in [-1, 1]:
		var l := SpotLight3D.new(); l.position = Vector3(s * 0.62, 0.86, -2.25); l.rotation.x = -0.06; l.light_color = Color("ffe6b0"); l.light_energy = 9.0; l.spot_range = 24.0; l.spot_angle = 27.0; l.light_volumetric_fog_energy = 2.5; l.shadow_enabled = Gfx.high and s > 0; car.add_child(l); _head.append(l)
		var m := MeshInstance3D.new(); var b := SphereMesh.new(); b.radius = 0.10; b.height = 0.06; m.mesh = b; m.rotation.x = PI / 2; var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.albedo_color = Color(3.0, 2.5, 1.5); m.material_override = mt; m.position = Vector3(s * 0.62, 0.86, -2.20); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; car.add_child(m); _tail.append(m)
	reset()
var car: Node3D
var boat: Node3D
var gate_l: Node3D
var gate_r: Node3D
var lever: Node3D
var lamps: Array[OmniLight3D] = []
var _bodies: StaticBody3D
var _flat: Array = []        # ровные места: [x, z, r]
var _busy: Array = []        # занято: [x, z, r]
var _sky := Sky.new()
var _sm: ShaderMaterial
var _moon: DirectionalLight3D
var _flames: Array = []
var _homes: Array = []       # [дом, x, z, поворот]
const SIZE := {"cabin": Vector2(3.2, 2.5), "lodge": Vector2(9, 5), "gatehouse": Vector2(2.1, 1.8), "boathouse": Vector2(2.7, 3), "shed": Vector2(2.2, 1.9)}
static var _cols: Dictionary
static func create() -> CampPlace: var p := CampPlace.new(); p.id = "camp"; return p
static var _wf := PackedFloat32Array()
static func way(x: float, z: float) -> float:   # расстояние до ближайшей тропы, из заранее посчитанной сетки
	if _wf.is_empty(): _wf.resize(111 * 101); for j in 101: for i in 111: _wf[j * 111 + i] = _way(i - 55.0, j - 42.0)
	var u := clampf(x + 55.0, 0.0, 109.99); var v := clampf(z + 42.0, 0.0, 99.99); var i := int(u); var j := int(v); u -= i; v -= j; var k := j * 111 + i
	return lerpf(lerpf(_wf[k], _wf[k + 1], u), lerpf(_wf[k + 111], _wf[k + 112], u), v)
static func _way(x: float, z: float) -> float:
	var b := 99.0; var p := Vector2(x, z)
	for l: Array in PATHS:
		for i in l.size() - 1: b = minf(b, p.distance_to(Geometry2D.get_closest_point_to_segment(p, Vector2(l[i][0], l[i][1]), Vector2(l[i + 1][0], l[i + 1][1]))))
	return b
func high(x: float, z: float) -> float:
	var k := 1.0
	for f: Array in _flat: k = minf(k, smoothstep(f[2], f[2] + 5.0, Vector2(x - f[0], z - f[1]).length()))
	k *= smoothstep(0.8, 4.5, way(x, z)) * 0.75 + 0.25; var y := k * (0.55 * sin(x * 0.17 + 1.3) * cos(z * 0.15) + 0.22 * sin(x * 0.43 + z * 0.2))
	var sh := z - (Z0 + 1.4 * sin(x * 0.12) + 0.8 * sin(x * 0.31 + 2.0)); y = lerpf(y, 0.0, smoothstep(6.0, 1.0, sh)); y -= 2.6 * smoothstep(0.5, -7.0, sh); var out := maxf(absf(x) - W2 - 2.0, z - Z1 - 4.0)
	if out > 0.0 and absf(x) > 4.0: y += 0.10 * out * smoothstep(0.0, 5.0, out) * smoothstep(4.0, 9.0, absf(x))
	return y
func _ready() -> void:
	info = {"doors": [], "gates": [], "rooms": [], "signs": []}; if _cols.is_empty(): _cols = JSON.parse_string(FileAccess.get_file_as_string("res://art/camp_col.json"))
	Kit.surround(Color("4a4c86"), Color("1c1a3c"), Vector3(-0.45, 0.42, -0.79)); _air(); _bodies = StaticBody3D.new(); _bodies.collision_layer = 1; add_child(_bodies)
	_flat = [[-20, 6, 11], [23, -14, 5.5], [30, 4, 5.5], [20, 21, 5.5], [-6, -20, 5.5], [-30, -17, 5.5], [36, -22, 4], [9.5, 38, 4], [10, -28, 5], [0, 0, 5], [0, 27, 7], [0, 44, 6]]
	_houses(); _yard(); _forest(); _ground(); _water(); _rig()
func _air() -> void:
	_sm = ShaderMaterial.new(); _sm.shader = load("res://shaders/race_sky.gdshader"); _sm.set_shader_parameter("noise", Gfx.noise())
	for q: Array in [["top", Color("070a24")], ["low", Color("3c4682")], ["mid", Color("151a48")], ["moon", Color("fff0cc")], ["moon_dir", Vector3(-0.45, 0.42, -0.79)], ["size", 0.986], ["stars", 1.0], ["clouds", 0.8], ["milky", 0.25], ["eye", 0.0]]: _sm.set_shader_parameter(q[0], q[1])
	_sky.sky_material = _sm; _sky.process_mode = Sky.PROCESS_MODE_QUALITY; _sky.radiance_size = Sky.RADIANCE_SIZE_64; env.background_mode = Environment.BG_SKY; env.sky = _sky; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("5a68a8"); env.ambient_light_energy = 0.48; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = 1.4; env.glow_enabled = true; env.glow_intensity = 0.75; env.glow_bloom = 0.04; env.glow_hdr_threshold = 1.0; env.fog_enabled = true; env.fog_light_color = Color("2a3468"); env.fog_density = 0.016; env.fog_sky_affect = 0.0; env.fog_height = 0.55; env.fog_height_density = 0.55; env.fog_aerial_perspective = 0.0
	env.adjustment_enabled = true; env.adjustment_saturation = 1.12; env.ssao_enabled = Gfx.high; env.ssao_radius = 0.9; env.ssao_intensity = 1.7
	if Gfx.high: Gfx.air(env, 0.012, Color("8090c0")); env.ssr_enabled = false; env.volumetric_fog_length = 38.0
	_moon = DirectionalLight3D.new(); _moon.light_color = Color("a4b6ff"); _moon.light_energy = 0.85; _moon.light_volumetric_fog_energy = 0.5; _moon.shadow_enabled = true; _moon.shadow_blur = 1.3; _moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if Gfx.high else DirectionalLight3D.SHADOW_ORTHOGONAL; _moon.directional_shadow_max_distance = 55.0 if Gfx.high else 32.0; add_child(_moon); _moon.look_at_from_position(Vector3.ZERO, -Vector3(-0.45, 0.62, -0.55))
	Snd.bed("night", -21.0, self); Snd.bed("wind", -27.0, self)
func _solid(n: String, t: Transform3D, layer: StaticBody3D = null) -> void:
	for b: Array in _cols.get(n, []): _box(t * Transform3D(Basis(Vector3(b[3], b[4], b[5]), Vector3(b[6], b[7], b[8]), Vector3(b[9], b[10], b[11])), Vector3(b[0], b[1], b[2])), layer)
func _box(t: Transform3D, layer: StaticBody3D = null, nav := true) -> void:
	var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = t.basis.get_scale(); c.shape = s; c.transform = t.orthonormalized(); (layer if layer else _bodies).add_child(c); if nav and layer == null: boxes.append(t)
func _put(n: String, x: float, z: float, yaw := 0.0, y := INF, solid := true, k := 1.0) -> MeshInstance3D:
	var o := Kit.kart("c_" + n); var t := Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * k), Vector3(x, high(x, z) if y == INF else y, z)); o.transform = t; add_child(o)
	if solid: _solid(n, t)
	return o
func _lamp(p: Vector3, e := 2.2, r := 9.0, c := Color("ffb468"), fog := 0.6) -> OmniLight3D:
	var l := OmniLight3D.new(); l.position = p; l.light_color = c; l.light_energy = e; l.omni_range = r; l.omni_attenuation = 1.2; l.light_volumetric_fog_energy = fog; l.distance_fade_enabled = true; l.distance_fade_begin = 38.0; l.distance_fade_length = 10.0; l.shadow_enabled = false; l.set_meta("e", e); add_child(l); lamps.append(l); return l
func _house(n: String, x: float, z: float, yaw: float) -> Transform3D:
	_put(n, x, z, yaw, 0.0); _homes.append([n, x, z, yaw]); var t := Transform3D(Basis(Vector3.UP, yaw), Vector3(x, 0, z))
	for h: Array in HOLES[n]:
		var p := t * Vector3(h[1], 0.05, h[2]); var a: float = yaw + h[3]
		if h[0] == "w": vaults.append({"p": p, "yaw": a})
		elif h[0] == "d":
			var hg := Node3D.new(); hg.transform = Transform3D(Basis(Vector3.UP, a), p) * Transform3D(Basis(), Vector3(-0.53, 0, 0)); add_child(hg); var o := Kit.kart("c_door"); hg.add_child(o); var b := AnimatableBody3D.new(); b.sync_to_physics = false; b.collision_layer = 1; var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = Vector3(1.04, 2.0, 0.10); c.shape = s; c.position = Vector3(0.53, 1.0, 0); b.add_child(c); hg.add_child(b); leaves.append({"p": p, "yaw": a, "node": hg, "open": true, "gone": false, "cs": c})
			hg.rotation.y = a + 1.75; c.disabled = true
	for f: Array in FLOOR[n]: spots.floor.append(t * Vector3(f[0], 0.06, f[1]))
	for f: Array in TOP[n]: spots.top.append(t * Vector3(f[0], f[1], f[2]))
	return t
func _houses() -> void:
	var t := _house("lodge", -20, 6, PI / 2); _lamp(t * Vector3(-3.9, 2.2, 0), 2.4, 9.5); _lamp(t * Vector3(6.7, 2.1, -1.0), 1.8, 7.0); _lamp(t * Vector3(-1.0, 0.7, -3.6), 2.4, 6.0, Color("ff8a3c")); _flames.append(lamps[-1]); _lamp(t * Vector3(0, 1.9, 5.8), 1.5, 7.0); _hide("locker", t, Vector3(3.9, 0.05, -1.4), -PI / 2); _hide("locker", t, Vector3(8.45, 0.05, 1.5), -PI / 2)
	for q: Array in [[23, -14, -PI / 2 + 0.10], [30, 4, -PI / 2 - 0.08], [20, 21, PI + 0.55], [-6, -20, 0.06], [-30, -17, 0.75]]: t = _house("cabin", q[0], q[1], q[2]); _lamp(t * Vector3(0.5, 1.85, -0.2), 1.7, 6.5); _lamp(t * Vector3(-0.3, 1.9, 2.95), 0.9, 5.0); _hide("locker", t, Vector3(-2.68, 0.05, 0.55), PI / 2)
	t = _house("shed", 36, -22, -0.9); _lamp(t * Vector3(0, 1.8, 0), 1.6, 6.0); _hide("locker", t, Vector3(1.65, 0.05, 0.15), -PI / 2)
	t = _house("gatehouse", 9.5, 38, -PI / 2 - 0.05); _lamp(t * Vector3(0, 1.85, 0), 1.7, 6.0); t = _house("boathouse", 10, -28, 0.05); _lamp(t * Vector3(0, 1.9, 0), 1.6, 7.0); _hide("locker", t, Vector3(-2.2, 0.05, -1.0), PI / 2) if false else null
func _hide(k: String, t: Transform3D, p: Vector3, yaw: float) -> void:
	var g := t * Transform3D(Basis(Vector3.UP, yaw), p); _solid(k, g); var o := Kit.kart("c_" + k); o.transform = g; add_child(o); var ya := g.basis.get_euler().y; hides.append({"p": g.origin, "yaw": ya, "kind": k, "node": o})
func _yard() -> void:
	var f := _put("campfire", 0, 0, 0.3, 0.0); _busy.append([0, 0, 4.5]); f.name = "Fire"; for i in 5: var a := i * TAU / 5 + 0.35; _put("seatlog", sin(a) * 2.7, cos(a) * 2.7, a, 0.0)
	var fl := _lamp(Vector3(0, 0.8, 0), 4.2, 13.0, Color("ff8c3c"), 1.2); fl.shadow_enabled = Gfx.high; fl.distance_fade_shadow = 24.0; _flames.append(fl); _blaze(Vector3(0, 0.15, 0))
	_put("totem", 3.6, -4.6, -0.5); _put("signpost", 2.3, 11.2, 0.3); _put("woodpile", 15.4, -20.5, 0.5); _put("picnic", 9.5, 10.5, 0.4); _put("picnic", -7.5, 13.0, -0.3); _put("arch", 0, 43, 0, 0.0); _put("fence", 4.6, 46.6, 0, INF, false)
	car = Node3D.new(); car.position = Vector3(0.4, 0, 26.5); car.rotation.y = PI + 0.10; add_child(car); car.add_child(Kit.kart("c_wagon")); _solid("wagon", car.transform); _busy.append([0.4, 26.5, 4.5])
	gate_l = Node3D.new(); gate_l.position = Vector3(-3.05, 0, 44.4); add_child(gate_l); gate_l.add_child(Kit.kart("c_gateleaf")); gate_r = Node3D.new(); gate_r.position = Vector3(3.05, 0, 44.4); gate_r.rotation.y = PI; add_child(gate_r); gate_r.add_child(Kit.kart("c_gateleaf")); lever = _put("lever", 4.9, 42.2, PI + 0.4, 0.0); _solid("lever", lever.transform); _box(Transform3D(Basis.from_scale(Vector3(0.34, 1.1, 0.30)), Vector3(4.9, 0.55, 42.2))); var ar := Kit.kart("c_leverarm"); ar.name = "Arm"; ar.position = Vector3(0, 0.80, 0.16); ar.rotation.x = -0.7; lever.add_child(ar)
	_put("dock", 3, -32.6, PI, 0.12); boat = Node3D.new(); boat.position = Vector3(4.95, -0.42, -37.5); boat.rotation.y = 0.12; add_child(boat); boat.add_child(Kit.kart("c_rowboat"))
	_lamp(Vector3(4.15, 1.05, -41.1), 1.6, 8.0); _lamp(Vector3(-3.0, 2.2, 43.4), 1.6, 8.0); _lamp(Vector3(3.0, 2.2, 43.4), 1.6, 8.0)
	for q: Array in [[-34, 32, 0.5], [-29, 37, -0.6], [-39, 38, 1.4], [33, 32, -0.8], [38, 27, 0.4]]: _put("tent", q[0], q[1], q[2]); _busy.append([q[0], q[1], 2.6]); spots.floor.append(Vector3(q[0], high(q[0], q[1]) + 0.03, q[1]) + Basis(Vector3.UP, q[2]) * Vector3(0.45, 0, 0.6))
	_lamp(Vector3(-34, 1.2, 35.5), 1.4, 8.0); _put("stump", -34, 35.5, 0.2)
	for q: Array in [[-37.5, 20, PI / 2], [38.5, 14, -PI / 2 - 0.2], [-14, -27.5, 0.3]]: var y := high(q[0], q[1]); _hide("outhouse", Transform3D(Basis(), Vector3(q[0], y, q[1])), Vector3.ZERO, q[2]); _busy.append([q[0], q[1], 2.0])
	for q: Array in [[3.4, 21.0], [-6.5, 6.2], [9.5, -5.4], [14.5, 7.0], [9.0, 15.5], [-5.0, -11.5], [-17, -15.2], [5.8, -20.0], [-17, 29.4], [27.5, -21.5], [-36.8, 6.0], [30.5, 10.5]]: var y := high(q[0], q[1]); var a := randf() * 0.0 + float(q[0]) * 0.7; _put("lamppost", q[0], q[1], a); _busy.append([q[0], q[1], 0.8]); _lamp(Vector3(q[0], y, q[1]) + Basis(Vector3.UP, a) * Vector3(0, 2.6, 0.5), 2.6, 10.5, Color("ffb060"), 0.9)
	for q: Array in [[-11.5, -8.5, 0.6], [15, 12.6, -0.8], [-37.5, -8, 1.4], [37.5, -9, -1.5], [-18.5, 22.5, 2.2], [14.5, 32.5, -2.4], [-20, -25.5, 0.2]]: _cage(q[0], q[1], q[2])
	for q: Array in [[6.8, -11.5, 0.3], [-13.2, -4.0, 1.0], [18.5, 2.0, -0.4], [12.8, 23.8, 1.1], [-10.5, 21.5, 0.2], [-24.5, -7.5, 0.5], [29.5, -14.0, 0.1], [-29, 22.5, -0.5], [-1.0, 35.0, 1.57], [26.0, 28.5, 0.7], [17.5, -26.0, 1.3]]: _pallet(q[0], q[1], q[2])
func _cage(x: float, z: float, yaw: float) -> void:
	var o := _put("cage", x, z, yaw); var lf := Node3D.new(); lf.position = Vector3(-0.31, 0, 0.68); o.add_child(lf); lf.add_child(Kit.kart("c_cagegate")); lf.rotation.y = -1.9; var l := _lamp(o.position + Vector3(0, 1.0, 0), 1.3, 6.0, Color("50ff90"), 1.2); var s := Gfx.sparks(16, 2.6, Vector3(0.7, 0.2, 0.7), Vector3.UP, 0.5, 0.06, Color(0.3, 1.4, 0.7)); s.position.y = 0.4; o.add_child(s); cages.append({"p": o.position, "yaw": yaw, "node": o, "leaf": lf, "fire": l}); _busy.append([x, z, 2.4])
func _pallet(x: float, z: float, yaw: float) -> void:   # заслон между двух столбов, по бокам валуны, чтобы не обойти в один шаг
	var y := high(x, z); var b := Basis(Vector3.UP, yaw); _put("palpost", x, z, yaw, y)
	for s in [-1, 1]: var p: Vector3 = Vector3(x, 0, z) + b * Vector3(s * 2.45, 0, 0.1 * s); _put("rock2" if s < 0 else "rock0", p.x, p.z, yaw + s * 0.7, high(p.x, p.z) - 0.25, true, 1.0 if s < 0 else 1.25)
	var n := Node3D.new(); n.transform = Transform3D(b, Vector3(x - 0.0, y, z)) * Transform3D(Basis(), Vector3(-1.05, 0, 0.16)); add_child(n); var h := Node3D.new(); n.add_child(h); var o := Kit.kart("c_pallet"); o.rotation = Vector3(-0.16, PI / 2, 0); o.position = Vector3(0, 0.02, 0.9); h.add_child(o); h.rotation.y = 0.0
	var bd := StaticBody3D.new(); bd.collision_layer = 1; var c := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = Vector3(2.2, 1.1, 0.25); c.shape = sh; c.disabled = true; bd.add_child(c); bd.transform = Transform3D(b, Vector3(x, y + 0.5, z)); add_child(bd); pals.append({"p": Vector3(x, y, z), "yaw": yaw, "node": o, "state": 0, "cs": c}); _busy.append([x, z, 4.0]); o.reparent(self); _pal_pose(pals[-1], 0.0)
func _pal_pose(q: Dictionary, k: float) -> void:   # 0 стоит у столба, 1 лежит поперёк прохода
	var b := Basis(Vector3.UP, q.yaw); var up := Transform3D(b * Basis(Vector3.UP, 0.25) * Basis(Vector3.RIGHT, -0.20), q.p + b * Vector3(-0.15, 0.03, -0.42)); var dn := Transform3D(b * Basis(Vector3.RIGHT, 0.0) * Basis(Vector3.BACK, PI / 2 * 0.0) * Basis(Vector3.RIGHT, -0.95), q.p + b * Vector3(0, 0.05, 0.62)); var a := up.basis.get_rotation_quaternion().slerp(dn.basis.get_rotation_quaternion(), k); q.node.transform = Transform3D(Basis(a), up.origin.lerp(dn.origin, k) + Vector3(0, 0.25 * sin(k * PI), 0))
func drop(i: int, now := false) -> void:
	var q: Dictionary = pals[i]; if q.state != 0: return
	q.state = 1; q.cs.disabled = false
	if now: _pal_pose(q, 1.0); return
	create_tween().tween_method(func(k: float) -> void: _pal_pose(q, k), 0.0, 1.0, 0.28).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD); Snd.at("slam", q.node, 2.0, 0.9)
func smash(i: int, now := false) -> void:
	var q: Dictionary = pals[i]; if q.state == 2: return
	q.state = 2; q.cs.disabled = true; q.node.visible = false; if not now: _bits(q.p, q.yaw)
func _bits(p: Vector3, yaw: float) -> void:
	var o := Kit.kart("c_doorbits"); o.position = Vector3(p.x, maxf(p.y, high(p.x, p.z)) + 0.01, p.z); o.rotation.y = yaw; add_child(o); _junk.append(o); Snd.at("wood1", o, 4.0, 0.6); Snd.at("slam", o, 2.0, 1.2); for k in [["smoke", Vector2(0.9, 0.9), Color(0.5, 0.42, 0.34, 0.5), 10], ["dot", Vector2(0.12, 0.05), Color(0.8, 0.55, 0.3), 26]]: var g := Gfx.bits(k[3], 0.9, Vector3(0.5, 0.6, 0.2), Vector3.UP, 3.0, k[1], k[2], k[0], Vector3(0, -6 if k[0] == "dot" else 0, 0), 80.0); g.position.y = 0.8; o.add_child(g); Gfx.burst(g)
func door(i: int, open: bool, now := false) -> void:
	var q: Dictionary = leaves[i]; if q.gone or q.open == open: return
	q.open = open; q.cs.disabled = open; var to: float = q.yaw + (1.75 if open else 0.0)
	if now: q.node.rotation.y = to; return
	Snd.at("creak", q.node, -4.0, 1.5); q.node.create_tween().tween_property(q.node, "rotation:y", to, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
func kick(i: int, now := false) -> void:
	var q: Dictionary = leaves[i]; if q.gone: return
	q.gone = true; q.open = true; q.cs.disabled = true; q.node.visible = false; if not now: _bits(q.p, q.yaw)
func gates_open(k: float) -> void: gate_l.rotation.y = -1.5 * k; gate_r.rotation.y = PI + 1.5 * k
func _blaze(p: Vector3) -> void:
	var n := Node3D.new(); n.position = p; add_child(n)
	for k in [["flame", 26, 0.9, Vector2(0.55, 0.75), Color(2.2, 0.85, 0.22), 1.6], ["smoke", 9, 3.2, Vector2(1.0, 1.0), Color(0.22, 0.20, 0.26, 0.28), 1.1], ["dot", 14, 1.8, Vector2(0.05, 0.05), Color(3.0, 1.2, 0.3), 2.0]]: var g := Gfx.bits(k[1], k[2], Vector3(0.22, 0.05, 0.22), Vector3.UP, k[5], k[3], k[4], k[0], Vector3(0, 0.5, 0), 14.0); g.position.y = 0.5 if k[0] == "smoke" else 0.05; n.add_child(g)
	var s := Snd.at("fire", n, -2.0, 1.0, true); s.max_distance = 22.0
func _free(x: float, z: float, r: float) -> bool:
	for b: Array in _busy: if Vector2(x - b[0], z - b[1]).length() < float(b[2]) + r: return false
	for f: Array in _flat: if Vector2(x - f[0], z - f[1]).length() < (float(f[2]) + 0.6 if f[2] < 11 else 0.0) + r: return false
	return not (absf(x + 20) < 8.2 + r and absf(z - 6) < 10.0 + r)
func _forest() -> void:
	var r := RandomNumberGenerator.new(); r.seed = 41; var by := {"pine0": [], "pine1": [], "pine2": [], "pine3": [], "fern": [], "tuft": [], "bush": []}; var k := 0
	while k < 14:   # кусты, где можно спрятаться
		var x := r.randf_range(-43, 43); var z := r.randf_range(-29, 41); if not _free(x, z, 2.0) or way(x, z) < 2.2: continue
		k += 1; _busy.append([x, z, 2.6]); bushes.append(Vector3(x, high(x, z), z)); by.bush.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(1.45, 1.35, 1.45)), Vector3(x, high(x, z) - 0.05, z)))
	k = 0
	while k < 26:   # валуны, пни, поваленные стволы
		var x := r.randf_range(-44, 44); var z := r.randf_range(-29, 42); if not _free(x, z, 2.3) or way(x, z) < 3.0: continue
		var n: String = ["rock0", "rock1", "rock2", "deadlog", "stump", "deadlog", "rock2"][k % 7]; k += 1; _busy.append([x, z, 2.4]); _put(n, x, z, r.randf() * TAU, high(x, z) - (0.22 if n[0] == "r" else 0.04))
	k = 0; var tries := 0
	while k < 175 and tries < 6000:   # деревья внутри: стволы твёрдые
		tries += 1; var x := r.randf_range(-46, 46); var z := r.randf_range(-30, 45); if not _free(x, z, 1.5) or way(x, z) < 2.3: continue
		k += 1; _busy.append([x, z, 1.35]); _tree(by, r, x, z, true)
	k = 0
	while k < 620:   # стена леса вокруг
		var x := r.randf_range(-84, 84); var z := r.randf_range(-40, 84); var out := maxf(absf(x) - W2, z - Z1); if out < 0.4 or (absf(x) < 5.5 and z > 0): continue
		if r.randf() < smoothstep(5.0, 32.0, out) * 0.85 or high(x, z) < -0.3: continue
		k += 1; _tree(by, r, x, z, false)
	k = 0
	while k < 170: var x := r.randf_range(-85, 85); var z := r.randf_range(-100, -78); k += 1; by[["pine0", "pine2", "pine1"][k % 3]].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.9, 1.4)), Vector3(x, 0.6, z)))   # тот берег
	k = 0
	while k < (3400 if Gfx.high else 1100): var x := r.randf_range(-49, 49); var z := r.randf_range(-31, 48); k += 1; if way(x, z) > 1.1 and _free(x, z, -0.6): var s := r.randf_range(0.5, 1.15); by.tuft.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(s, s * r.randf_range(0.7, 1.2), s)), Vector3(x, high(x, z) - 0.03, z)))
	k = 0
	while k < 420: var x := r.randf_range(-49, 49); var z := r.randf_range(-31, 48); k += 1; if way(x, z) > 1.8 and _free(x, z, 0.1): var s := r.randf_range(0.8, 1.7); by.fern.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * s), Vector3(x, high(x, z) - 0.02, z)))
	for n: String in by: _swarm(n, by[n])
	for s in [[Vector3(0, 5, Z1 + 0.6), Vector3(100, 20, 1)], [Vector3(-W2 - 0.5, 5, 6), Vector3(1, 20, 90)], [Vector3(W2 + 0.5, 5, 6), Vector3(1, 20, 90)]]: _box(Transform3D(Basis.from_scale(s[1]), s[0]), null, false)
	for s in [-1, 1]: _box(Transform3D(Basis.from_scale(Vector3(44, 6, 0.4)), Vector3(s * 25.2, 2, 44.4)), null, true); for i in 15: var x: float = s * (4.7 + i * 3.0); _put("fence", x, 44.4, 0.0, INF, false)
	var gw := StaticBody3D.new(); gw.name = "GateWall"; gw.collision_layer = 1; add_child(gw); _box(Transform3D(Basis.from_scale(Vector3(6.4, 4, 0.4)), Vector3(0, 2, 44.4)), gw)
	_box(Transform3D(Basis.from_scale(Vector3(48, 6, 0.5)), Vector3(-22.2, 1, Z0 - 0.6)), null, true); _box(Transform3D(Basis.from_scale(Vector3(44, 6, 0.5)), Vector3(26.2, 1, Z0 - 0.6)), null, true)
func _tree(by: Dictionary, r: RandomNumberGenerator, x: float, z: float, solid: bool) -> void:
	var n: String = ["pine0", "pine1", "pine2", "pine0", "pine3"][r.randi() % (5 if solid else 4)]; var s := r.randf_range(0.8, 1.25); var y := high(x, z); by[n].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(s, s * r.randf_range(0.9, 1.15), s)), Vector3(x, y - 0.12, z)))
	if not solid: return
	var rad: float = 0.36 * s * {"pine0": 1.0, "pine1": 0.85, "pine2": 1.1, "pine3": 0.6}[n]; var c := CollisionShape3D.new(); var sh := CylinderShape3D.new(); sh.radius = rad; sh.height = 6.0; c.shape = sh; c.position = Vector3(x, y + 2.0, z); _bodies.add_child(c); trunks.append([x, z, rad])
func _swarm(n: String, l: Array) -> void:   # участками: невидимые не рисуются, дальние рисуются проще
	var src: Mesh = load("res://art/%s.res" % ("p_tuft" if n == "tuft" else "c_" + n)).duplicate(); var cell := {}; var z := 14.0 if n in ["tuft", "fern"] else 24.0; var small := n in ["tuft", "fern"]
	for i in src.get_surface_count(): src.surface_set_material(i, Kit.kart_mat(src.surface_get_name(i).get_slice("|", 1), true))
	for t: Transform3D in l: var c := Vector2i(floori(t.origin.x / z), floori(t.origin.z / z)); if not c in cell: cell[c] = []
	for t: Transform3D in l: cell[Vector2i(floori(t.origin.x / z), floori(t.origin.z / z))].append(t)
	for c: Vector2i in cell:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = src; mm.instance_count = cell[c].size(); var at := Vector3((c.x + 0.5) * z, 0, (c.y + 0.5) * z)
		for i in cell[c].size(): mm.set_instance_transform(i, (cell[c][i] as Transform3D).translated(-at))
		var o := MultiMeshInstance3D.new(); o.multimesh = mm; o.position = at; add_child(o)
		if small: o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.visibility_range_end = 34.0; o.visibility_range_end_margin = 5.0; o.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		elif absf(at.x) > W2 + 14 or at.z > Z1 + 14 or at.z < Z0 - 20: o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func _ground() -> void:
	var x0 := -88; var z0 := -104; var nx := 176; var nz := 192; var v := PackedVector3Array(); var c := PackedColorArray(); var id := PackedInt32Array(); var hs := PackedFloat32Array(); v.resize((nx + 1) * (nz + 1)); c.resize(v.size())
	var tr := PackedVector2Array(); for t: Array in trunks: tr.append(Vector2(t[0], t[1]))
	for j in nz + 1:
		for i in nx + 1:
			var x := float(x0 + i); var z := float(z0 + j); var near := absf(x) < W2 + 6 and z > Z0 - 8 and z < Z1 + 40; var y := high(x, z) if z > -80 else 0.6; v[j * (nx + 1) + i] = Vector3(x, y, z); var w := 0.0; var nd := 0.8
			if near:
				w = 1.0 - smoothstep(1.0, 2.3, way(x, z)); for f: Array in _flat: if f[2] < 11 and Vector2(x - f[0], z - f[1]).length() < float(f[2]) - 1.0: w = maxf(w, 0.62)
				if absf(x) < W2: nd = 0.0; for t in tr: nd = maxf(nd, 1.0 - t.distance_to(Vector2(x, z)) / 3.2)
			c[j * (nx + 1) + i] = Color(w, nd, smoothstep(0.15, -0.35, y) if z < -26 else 0.0)
	for j in nz:
		for i in nx: var a := j * (nx + 1) + i; id.append_array(PackedInt32Array([a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1]))
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = v; ar[Mesh.ARRAY_COLOR] = c; ar[Mesh.ARRAY_INDEX] = id; var st := SurfaceTool.new(); st.create_from_arrays(ar); st.generate_normals(); var ms := st.commit(); var m := MeshInstance3D.new(); m.mesh = ms; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.name = "Ground"
	m.material_override = Gfx.mat("camp_ground", {"grass": load("res://art/tex/ground.res"), "grass_n": load("res://art/tex/ground_n.res"), "dirt": load("res://art/tex/plaster.res"), "dirt_n": load("res://art/tex/plaster_n.res")}); add_child(m)
	var n := 105; hs.resize(n * n); for j in n: for i in n: hs[j * n + i] = high(i - 52.0, j - 52.0 + 5.0)
	var sh := HeightMapShape3D.new(); sh.map_width = n; sh.map_depth = n; sh.map_data = hs; var cs := CollisionShape3D.new(); cs.shape = sh; cs.position = Vector3(0, 0, 5); _bodies.add_child(cs)
func _water() -> void:
	var m := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(176, 62); m.mesh = p; m.position = Vector3(0, -0.50, -62); m.material_override = Gfx.mat("lake"); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)
	for i in (3 if Gfx.high else 1): var q := QuadMesh.new(); q.size = Vector2(104, 92); var o := MeshInstance3D.new(); o.mesh = q; o.material_override = _fog(0.34); o.position = Vector3(0, 0.35 + i * 0.28, 4); o.rotation.x = -PI / 2; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.name = "Mist%d" % i; add_child(o)
	var fl := Gfx.sparks(130, 9.0, Vector3(40, 1.2, 36), Vector3(1, 0.2, 0.3), 0.35, 0.07, Color(1.1, 1.6, 0.5)); fl.position = Vector3(0, 1.4, 6); add_child(fl)   # светлячки
func _fog(k: float) -> ShaderMaterial:
	var h := PackedVector4Array(); var a := PackedFloat32Array()
	for q: Array in _homes: var s: Vector2 = SIZE[q[0]]; h.append(Vector4(q[1], q[2], s.x, s.y)); a.append(q[3])
	while h.size() < 9: h.append(Vector4(0, 500, 1, 1)); a.append(0.0)
	return Gfx.mat("camp_mist", {"amount": k, "house": h, "turn": a})
func gate(_i: int, _v: bool) -> void: pass
func flicker(s := 0.4) -> void: _flick = s
func _process(d: float) -> void:
	_t += d; _flick = maxf(0.0, _flick - d); var f := 1.0 if _flick <= 0.0 else float(sin(_t * 61.0) > 0.0) * 0.9 + 0.1
	for i in lamps.size(): lamps[i].light_energy = float(lamps[i].get_meta("e")) * (f if not lamps[i] in _flames else 1.0 + 0.13 * sin(_t * 11.0 + i) + 0.10 * sin(_t * 17.3 + i * 2.0))
	boat.position.y = -0.42 + 0.03 * sin(_t * 1.1); boat.rotation.z = 0.02 * sin(_t * 0.9)
