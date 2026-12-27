class_name ArenaPlace extends Place
# Колизей: 24 клина трибун, песок, руины, ложа Хохотуна и призраки-зрители. Собирается кодом из моделей c_a*, у всех одинаково
const N := 24
const R := 15.0              # радиус песка
const WALK_Y := 2.40         # дорожка зрителей
const SUN := Vector3(0.62, 0.50, 0.60)
const KIND := {0: "abox", 6: "agate", 18: "agate", 3: "atierb", 4: "atierb", 10: "atierb", 15: "atierb", 21: "atierb"}
const COVER := [["acolumn", 7.6, 45], ["acolb", 7.8, 135], ["acolumn", 7.6, 225], ["astatue", 7.9, 315], ["adrum", 9.6, 92], ["adrum", 9.8, 272], ["ahead", 9.0, 332]]   # укрытия: вид, радиус, угол
var clown: Clown
var solids: Array = []       # твёрдое на песке: [Vector2, радиус], для ботов
var fire_r := 99.0           # радиус огненного кольца
var _ring: MeshInstance3D
var _rm: ShaderMaterial
var _crowd: Array[ShaderMaterial] = []
var _joy := 0.0
var _hype := 0.12            # к чему стремится ликование
var _hot: Array = []
var _sun: DirectionalLight3D
var map := 0                 # какая арена построена, см. ArenaMaps
var spin: Array = []         # крутится: [узел, скорость]
var vents: Array = []        # гейзеры: [пламя, свет, бьёт ли]
var mist: Array = []
var bell: Node3D
var toll := -1
var clock := -1.0            # время боя, по нему живёт карта
var hill: MeshInstance3D     # круг «Царя горы»
var _nav := RID()
var _nreg: NavigationRegion3D
static func create() -> ArenaPlace: var p := ArenaPlace.new(); p.id = "arena"; return p
static func wedge(i: int) -> Basis: return Basis(Vector3.UP, -i * TAU / N)
static func seat(i: int) -> Array:   # место зрителя на дорожке: [точка, куда смотреть]
	var a := -(i * 2 + 1.5 + (0.0 if i < 5 else 3.0)) * TAU / 30.0; var b := Basis(Vector3.UP, a); return [b * Vector3(0, WALK_Y + 0.05, -16.3), a + PI]
func _ready() -> void: info = {"doors": [], "gates": [], "rooms": [], "signs": []}; build(map)
func _exit_tree() -> void: _unnav()
func _unnav() -> void:
	if _nreg: _nreg.queue_free(); _nreg = null
	if _nav.is_valid(): NavigationServer3D.free_rid(_nav); _nav = RID()
func build(m: int) -> void:   # поставить другую карту на том же месте
	_unnav(); for c in get_children(): remove_child(c); c.queue_free()
	map = m; solids = []; spin = []; vents = []; mist = []; bell = null; toll = -1; _crowd = []; _hot = []; fire_r = 99.0; clock = -1.0; var cols: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/camp_col.json"))
	if m == 0: _colosseum(cols)
	else:
		var body := StaticBody3D.new(); body.collision_layer = 1; add_child(body)
		if m == 1: ArenaMaps.forge(self, body, cols)
		else: ArenaMaps.cloister(self, body, cols)
		var veil := StaticBody3D.new(); veil.collision_layer = 8; veil.collision_mask = 0; add_child(veil); var w := 14.75 if m == 1 else 14.1   # за стену никто не вылетит
		for a in 4: var b := Basis(Vector3.UP, a * PI / 2); _box(veil, Transform3D(b, b * Vector3(0, 8.5, w)), Vector3(31, 7.0, 0.3))
		_flame_ring()
	hill = MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = 1.0; cy.bottom_radius = 1.0; cy.height = 1.0; cy.cap_top = false; cy.cap_bottom = false; cy.radial_segments = 48; cy.rings = 1; hill.mesh = cy; hill.material_override = Gfx.mat("ringwall"); hill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; hill.visible = false; hill.scale = Vector3(3.6, 0.55, 3.6); hill.position.y = hill_y() + 0.28; add_child(hill)
func hill_y() -> float: return [0.10, 0.80, 0.03][map]
func path(a: Vector3, b: Vector3) -> PackedVector3Array:   # дорога для бота; сетка печётся один раз
	if not _nav.is_valid(): _bake_nav()
	if NavigationServer3D.map_get_iteration_id(_nav) == 0: return PackedVector3Array()
	return NavigationServer3D.map_get_path(_nav, a, b, true)
func near(p: Vector3) -> Vector3:
	if not _nav.is_valid(): _bake_nav()
	if NavigationServer3D.map_get_iteration_id(_nav) == 0: return p
	return NavigationServer3D.map_get_closest_point(_nav, p)
func _bake_nav() -> void:
	_nav = NavigationServer3D.map_create(); NavigationServer3D.map_set_use_async_iterations(_nav, false); NavigationServer3D.map_set_cell_size(_nav, 0.15); NavigationServer3D.map_set_cell_height(_nav, 0.1); NavigationServer3D.map_set_active(_nav, true)
	var n := NavigationMesh.new(); n.cell_size = 0.15; n.cell_height = 0.1; n.agent_radius = 0.45; n.agent_height = 1.2; n.agent_max_climb = 0.3; n.agent_max_slope = 42.0; n.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS; n.geometry_collision_mask = 1; n.filter_baking_aabb = AABB(Vector3(-15, -0.9, -15), Vector3(30, 5.2, 30)); n.region_min_size = 12.0
	var src := NavigationMeshSourceGeometryData3D.new(); NavigationServer3D.parse_source_geometry_data(n, src, self); NavigationServer3D.bake_from_source_geometry_data(n, src)
	_nreg = NavigationRegion3D.new(); NavigationServer3D.region_set_use_async_iterations(_nreg.get_rid(), false); _nreg.navigation_mesh = n; add_child(_nreg); _nreg.set_navigation_map(_nav); NavigationServer3D.map_force_update(_nav)
func _colosseum(cols: Dictionary) -> void:
	_air(); Kit.surround(Color("7a78c0"), Color("e0905a"), SUN.normalized()); var body := StaticBody3D.new(); body.collision_layer = 1; add_child(body); _floor = body; var veil := StaticBody3D.new(); veil.collision_layer = 8; veil.collision_mask = 0; add_child(veil)
	for i in N:
		var b := wedge(i); var k: String = KIND.get(i, "atier"); var o := Kit.kart("c_" + k); o.basis = b; add_child(o); var hw := TAU / N / 2.0
		_box(body, Transform3D(b, b * Vector3(0, 1.45, -R - 0.33)), Vector3(2.0 * (R + 0.7) * tan(hw), 3.36, 0.72)); _box(body, Transform3D(b, b * Vector3(0, 1.15, -16.4)), Vector3(2.0 * 17.3 * tan(hw), 2.5, 1.9)); _box(body, Transform3D(b, b * Vector3(0, 3.6, -18.0)), Vector3(2.0 * 18.0 * tan(hw), 3.0, 1.6)); _box(veil, Transform3D(b, b * Vector3(0, 5.0, -R - 0.2)), Vector3(2.0 * (R + 0.5) * tan(hw), 4.0, 0.3))
		if k == "agate": var g := Kit.kart("c_agrate"); g.transform = Transform3D(b, b * Vector3(0, 0, -R - 0.12)); add_child(g)
		if not k in ["atierb", "abox"] and i in [1, 2, 5, 7, 8, 11, 12, 13, 14, 19, 20, 22, 23]: var s := Kit.kart("c_asail"); s.basis = b; s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON; add_child(s)
		if k == "atier" and i % 2 == 0: var s := Kit.kart("c_abanner"); s.transform = Transform3D(b, b * Vector3(0, 9.3, -21.0)).scaled_local(Vector3.ONE * 0.9); add_child(s)
	for i in [1, 5, 7, 11, 13, 17, 19, 23]: _brazier(wedge(i) * Vector3(0, 0, -13.9), cols)
	_put("adisc", Vector3.ZERO, 0.0, body, cols)
	var cs := CylinderShape3D.new(); cs.radius = 4.75; cs.height = 0.2; _shape(body, cs, Vector3.ZERO); var f := BoxShape3D.new(); f.size = Vector3(34, 1, 34); _shape(body, f, Vector3(0, -0.5, 0))
	for q: Array in COVER: var a := deg_to_rad(q[2]); var p := Vector3(sin(a), 0, -cos(a)) * float(q[1]); _put(q[0], p, -a + (0.0 if q[0] != "adrum" else 0.25), body, cols); solids.append([Vector2(p.x, p.z), 0.95 if q[0] == "adrum" else 0.8 if q[0] == "astatue" else 0.55])
	for q: Array in [[8.9, 128], [9.0, 232], [8.8, 300], [12.8, 60], [12.6, 240]]: var a := deg_to_rad(q[1]); _put("arubble", Vector3(sin(a), 0, -cos(a)) * float(q[0]), a, body, cols)
	for q: Array in [[13.7, 30], [13.7, 210], [13.7, 150]]: var a := deg_to_rad(q[1]); _put("arack", Vector3(sin(a), 0, -cos(a)) * float(q[0]), -a, body, cols)
	_sand(); _people(); _flame_ring()
	clown = Clown.new(); clown.position = Vector3(0, 4.35, -19.55); clown.rotation.y = PI; add_child(clown)
	var dust := Gfx.sparks(180, 9.0, Vector3(13, 2.5, 13), Vector3(1, 0.15, 0.3), 0.22, 0.022, Color(1.0, 0.8, 0.5, 0.45)); dust.position.y = 2.4; add_child(dust); Snd.bed("d_crowd", -17.0, self); Snd.bed("wind", -30.0, self)
func _air() -> void:
	var sm := Gfx.mat("day_sky", {"sun_dir": SUN.normalized()}); var sk := Sky.new(); sk.sky_material = sm; sk.radiance_size = Sky.RADIANCE_SIZE_64; sk.process_mode = Sky.PROCESS_MODE_QUALITY; env.background_mode = Environment.BG_SKY; env.sky = sk; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("8c84c4"); env.ambient_light_energy = 0.62; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = 1.08; env.glow_enabled = true; env.glow_intensity = 0.45; env.glow_bloom = 0.0; env.glow_hdr_threshold = 1.35; env.fog_enabled = true; env.fog_light_color = Color("e8a878"); env.fog_density = 0.0045; env.fog_sky_affect = 0.0; env.fog_sun_scatter = 0.25; env.adjustment_enabled = true; env.adjustment_saturation = 1.14; env.adjustment_contrast = 1.04; env.ssao_enabled = Gfx.high; env.ssao_radius = 0.8; env.ssao_intensity = 1.6
	if Gfx.high: Gfx.air(env, 0.006, Color("ffd8b0")); env.ssr_enabled = false; env.volumetric_fog_length = 40.0
	_sun = DirectionalLight3D.new(); _sun.light_color = Color("ffd09a"); _sun.light_energy = 1.65; _sun.shadow_enabled = true; _sun.shadow_blur = 1.2; _sun.light_volumetric_fog_energy = 1.4; _sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if Gfx.high else DirectionalLight3D.SHADOW_ORTHOGONAL; _sun.directional_shadow_max_distance = 46.0 if Gfx.high else 34.0; _sun.directional_shadow_split_1 = 0.28; add_child(_sun); _sun.look_at_from_position(Vector3.ZERO, -SUN)
	var fill := DirectionalLight3D.new(); fill.light_color = Color("a8a0ff"); fill.light_energy = 0.28; fill.light_specular = 0.0; add_child(fill); fill.look_at_from_position(Vector3.ZERO, Vector3(0.6, -0.5, 0.7))
func _shape(b: StaticBody3D, s: Shape3D, p: Vector3) -> void: var c := CollisionShape3D.new(); c.shape = s; c.position = p; b.add_child(c)
func _box(b: StaticBody3D, t: Transform3D, z: Vector3) -> void: var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = z; c.shape = s; c.transform = t; b.add_child(c)
func _put(n: String, p: Vector3, yaw: float, b: StaticBody3D, cols: Dictionary) -> MeshInstance3D:
	var o := Kit.kart("c_" + n); var t := Transform3D(Basis(Vector3.UP, yaw), p); o.transform = t; add_child(o)
	_solid(b, t, cols.get(n, [])); return o
func _solid(b: StaticBody3D, t: Transform3D, l: Array) -> void:
	for q: Array in l:
		var g := t * Transform3D(Basis(Vector3(q[3], q[4], q[5]), Vector3(q[6], q[7], q[8]), Vector3(q[9], q[10], q[11])), Vector3(q[0], q[1], q[2])); var z := Vector3(g.basis.x.length(), g.basis.y.length(), g.basis.z.length())
		if g.basis.determinant() < 0.0: g.basis.x = -g.basis.x
		_box(b, g.orthonormalized(), z)
func _brazier(p: Vector3, cols: Dictionary) -> void:
	_put("abrazier", p, 0.0, _floor, cols); var fl := Gfx.bits(16, 0.7, Vector3(0.2, 0.03, 0.2), Vector3.UP, 1.1, Vector2(0.42, 0.55), Color(2.4, 1.1, 0.35), "flame", Vector3(0, 1.4, 0), 12.0); fl.position = p + Vector3(0, 1.30, 0); add_child(fl)
	var l := OmniLight3D.new(); l.position = p + Vector3(0, 1.75, 0) - p.normalized() * 0.3; l.light_color = Color("ff9040"); l.light_energy = 1.4; l.omni_range = 5.0; l.light_volumetric_fog_energy = 0.5; add_child(l); _hot.append(l)
func _sand() -> void:
	var m := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(31.2, 31.2); m.mesh = p; m.material_override = Gfx.mat("sand", {"tex": load("res://art/tex/sand.res"), "nrm": load("res://art/tex/sand_n.res")}); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)
func _people() -> void:
	var r := RandomNumberGenerator.new(); r.seed = 77; var at: Array[Transform3D] = []
	for i in N:
		if KIND.get(i, "") == "abox": continue
		for row in 5:
			for j in 6 + row / 2:
				if r.randf() > (0.16 if i in KIND and KIND[i] == "atierb" else 0.52): continue
				var t := -i * TAU / N + (j + 0.5 + r.randf_range(-0.2, 0.2)) / (6 + row / 2) * TAU / N * 0.92 - TAU / N * 0.46; at.append(Transform3D(Basis(Vector3.UP, t + PI + r.randf_range(-0.25, 0.25)).scaled(Vector3.ONE * r.randf_range(0.85, 1.12)), Basis(Vector3.UP, t) * Vector3(0, 2.92 + row * 0.5, -17.75 - row * 0.92)))
	if not Gfx.high: at = at.slice(0, at.size()).filter(func(_q: Transform3D) -> bool: return r.randf() < 0.5)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; var mesh: Mesh = (load("res://art/c_aghost.res") as Mesh).duplicate()
	for s in mesh.get_surface_count(): var m := ShaderMaterial.new(); m.shader = load("res://shaders/crowd.gdshader"); m.set_shader_parameter("eyes", 1.0 if mesh.surface_get_name(s).contains("dark") else 0.0); mesh.surface_set_material(s, m); _crowd.append(m)
	mm.mesh = mesh; mm.instance_count = at.size()
	for i in at.size(): mm.set_instance_transform(i, at[i]); mm.set_instance_custom_data(i, Color(r.randf(), r.randf(), r.randf(), 0))
	var o := MultiMeshInstance3D.new(); o.multimesh = mm; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o)
func _flame_ring() -> void:
	_ring = MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 1.0; c.bottom_radius = 1.0; c.height = 1.0; c.cap_top = false; c.cap_bottom = false; c.radial_segments = 64; c.rings = 1; _ring.mesh = c; _rm = Gfx.mat("ringwall"); _ring.material_override = _rm; _ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _ring.visible = false; _ring.custom_aabb = AABB(Vector3(-1, -0.5, -1), Vector3(2, 1, 2)); add_child(_ring)
func roar(k := 1.0, keep := 2.5) -> void:   # трибуны ликуют
	_joy = maxf(_joy, k); _hold = maxf(_hold, keep)
var _hold := 0.0
var _floor: StaticBody3D
var _cv := 0.0
func _process(d: float) -> void:
	ArenaMaps.tick(self, clock if clock >= 0.0 else _t, d); _t += d; _hold = maxf(0.0, _hold - d); if _hold <= 0.0: _joy = move_toward(_joy, _hype, d * 0.6)
	_cv = lerpf(_cv, _joy, 1.0 - exp(-6.0 * d)); for m in _crowd: m.set_shader_parameter("cheer", _cv)
	for i in _hot.size(): (_hot[i] as OmniLight3D).light_energy = 1.3 + 0.35 * sin(_t * 9.0 + i * 2.0) * sin(_t * 5.3 + i)
	_ring.visible = fire_r < float(ArenaMaps.RIM[map]) - 0.1; var tall: float = ArenaMaps.TALL[map]; if _ring.visible: _ring.scale = Vector3(fire_r, tall, fire_r); _ring.position.y = tall / 2.0; _rm.set_shader_parameter("power", 1.0 + 0.15 * sin(_t * 7.0))
func _apply() -> void: pass
func flicker(_s := 0.7) -> void: pass
