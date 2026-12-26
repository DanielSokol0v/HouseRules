class_name Outside extends Node3D
# улица: дорога через лес, ворота, двор и дом. Дом в нуле, лицом в +Z, дорога уходит в +Z
var env: Environment
var sky: ShaderMaterial
var moon: DirectionalLight3D
var house: MeshInstance3D
var doors: Array[Node3D] = []
var gates: Array[Node3D] = []
var _flash := 0.0
var _rain: GPUParticles3D
static func road_x(z: float) -> float:
	return 9.0 * sin((z - 48.0) / 26.0) * smoothstep(48.0, 80.0, z)
static func ground_y(x: float, z: float) -> float:
	var d := absf(x - road_x(z))
	var away := smoothstep(5.0, 16.0, d) if z > 30.0 else smoothstep(20.0, 40.0, maxf(absf(x), -z))
	return away * (1.6 * sin(x * 0.11 + 1.0) * cos(z * 0.09) + 0.7 * sin(x * 0.31) * sin(z * 0.27) + 0.9)
func _ready() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	we.environment = env
	add_child(we)
	var s := Sky.new()
	sky = ShaderMaterial.new()
	sky.shader = load("res://shaders/night_sky.gdshader")
	var n := FastNoiseLite.new()
	n.frequency = 0.012
	n.fractal_octaves = 4
	var im := n.get_seamless_image(256, 256)
	im.generate_mipmaps()
	sky.set_shader_parameter("noise", ImageTexture.create_from_image(im))
	s.sky_material = sky
	s.radiance_size = Sky.RADIANCE_SIZE_64
	s.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.background_mode = Environment.BG_SKY
	env.sky = s
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("5560a8")
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.25
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_hdr_threshold = 1.0
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_density = 0.011
	env.fog_light_color = Color("343a78")
	env.fog_sky_affect = 0.0
	env.fog_height = 1.2
	env.fog_height_density = 0.10
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.15
	moon = DirectionalLight3D.new()
	moon.light_color = Color("93a8ff")
	moon.light_energy = 1.1
	moon.rotation = Vector3(-0.75, 0.65, 0)
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 70.0
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(moon)
	house = Kit.model("house", false, false); add_child(house); var gt := Kit.model("gate", false, false); gt.position.z = 34; add_child(gt)
	for q in [-1, 1]:
		var p := Node3D.new()
		p.position = Vector3(q * 1.74, 1.0, 1.35)
		add_child(p)
		var l := Kit.model("out_leaf" if q < 0 else "out_leaf2", false, false)   # правая створка зеркальная, обе лицом к гостям
		p.add_child(l)
		doors.append(p)
		var g := Node3D.new(); g.position = Vector3(q * 3.35, 0, 34); add_child(g); var gl := Kit.model("gate_leaf", false, false); gl.rotation.y = 0.0 if q < 0 else PI; g.add_child(gl); gates.append(g)
	_ground(); _trees()
	for q in [Vector3(-1.75, 5.6, 5.2), Vector3(1.75, 5.6, 5.2), Vector3(-4, 5.4, 35.2), Vector3(4, 5.4, 35.2)]:
		var o := OmniLight3D.new()
		o.position = q
		o.light_color = Color("ffb060")
		o.light_energy = 2.2
		o.omni_range = 11
		add_child(o)
	var up := SpotLight3D.new()
	up.position = Vector3(0, 0.6, 20)
	up.look_at_from_position(up.position, Vector3(0, 9, 0))
	up.spot_range = 40
	up.spot_angle = 55
	up.light_color = Color("7a6aff")
	up.light_energy = 5.0; up.light_cull_mask = 0xFFFFF & ~8
	add_child(up)
	_rain = GPUParticles3D.new(); _rain.amount = 1400 if Gfx.high else 500; _rain.lifetime = 0.75; _rain.preprocess = 0.75; _rain.local_coords = false; _rain.visibility_aabb = AABB(Vector3(-20, -15, -20), Vector3(40, 30, 40))
	var pm := ParticleProcessMaterial.new(); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents = Vector3(13, 1, 13); pm.direction = Vector3(0.12, -1, 0.05); pm.spread = 1.5; pm.initial_velocity_min = 14.0; pm.initial_velocity_max = 18.0; pm.gravity = Vector3.ZERO; pm.particle_flag_align_y = true; _rain.process_material = pm
	var rq := QuadMesh.new(); rq.size = Vector2(0.010, 0.42); var rm := StandardMaterial3D.new(); rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; rm.albedo_color = Color(0.62, 0.72, 1.0, 0.20); rm.cull_mode = BaseMaterial3D.CULL_DISABLED; rm.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y; rm.billboard_keep_scale = true; rm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA; rm.distance_fade_min_distance = 0.5; rm.distance_fade_max_distance = 2.0; rq.material = rm; _rain.draw_pass_1 = rq; add_child(_rain)
	if has_node("/root/Snd"): get_node("/root/Snd").bed("rain", -21.0, self); get_node("/root/Snd").bed("wind", -20.0, self); get_node("/root/Snd").bed("night", -30.0, self)
func _ground() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var x0 := -70; var z0 := -50; var nx := 70; var nz := 130
	for j in nz + 1:
		for i in nx + 1: var x := x0 + i * 2.0; var z := z0 + j * 2.0; st.set_uv(Vector2(x, z) / 6.0); st.add_vertex(Vector3(x, ground_y(x, z) - 0.03, z))
	for j in nz:
		for i in nx:
			var a := j * (nx + 1) + i
			for q in [a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1]: st.add_index(q)
	st.generate_normals(); var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = Kit.mat("ground", false, false); add_child(m)
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array[Vector3] = []
	for j in 110: var z := 14.0 + j * 2.0; pts.append(Vector3(road_x(z), 0.02, z))
	for j in pts.size():
		for q in [-1, 1]: st.set_uv(Vector2(q * 1.45, pts[j].z / 2.0)); st.add_vertex(pts[j] + Vector3(q * 2.9, 0, 0))
	for j in pts.size() - 1:
		for q in [0, 1, 2, 1, 3, 2]: st.add_index(j * 2 + q)
	st.generate_normals(); m = MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = Kit.mat("road", false, false); add_child(m)
	st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_uv(Vector2(0, 15.5) / 2.0); st.add_vertex(Vector3(0, 0.02, 15.5))   # круглая площадка у крыльца
	for i in 49: var p := Vector3(sin(i * TAU / 48.0) * 11.5, 0.02, 15.5 + cos(i * TAU / 48.0) * 11.5); st.set_uv(Vector2(p.x, p.z) / 2.0); st.add_vertex(p)
	for i in 48:
		for q in [0, i + 2, i + 1]: st.add_index(q)
	st.generate_normals(); var disk := MeshInstance3D.new(); disk.mesh = st.commit(); disk.material_override = Kit.mat("road", false, false)
	add_child(disk)
func _trees() -> void:
	var r := RandomNumberGenerator.new(); r.seed = 5; var by := {"tree0": [], "tree1": [], "tree2": [], "fir": []}; var k := 0
	while k < 620:
		var z := r.randf_range(-45, 200)
		var x := r.randf_range(-62, 62)
		if z > 28.0 and absf(x - road_x(z)) < 5.6 + r.randf() * 2.0: continue
		if z <= 33.0 and Vector2(x * 0.8, z - 4.0).length() < 27.0: continue
		if absf(z - 34.0) < 1.6: continue
		if z > 28.0 and absf(x - road_x(z)) > 14.0 and r.randf() < 0.35: continue
		k += 1
		var n: String = ["tree0", "tree1", "tree2", "fir", "fir", "fir"][r.randi() % 6]
		var sc := r.randf_range(0.8, 1.5)
		by[n].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(sc, sc * r.randf_range(0.9, 1.25), sc)), Vector3(x, ground_y(x, z) - 0.1, z)))
	for n: String in by:
		var src: ArrayMesh = load("res://art/%s.res" % n); var cell := {}
		for i in src.get_surface_count(): src.surface_set_material(i, Kit.mat(src.surface_get_name(i).get_slice("|", 1), false, false))
		for t: Transform3D in by[n]:   # участками по 22 метра: невидимые не рисуются, дальние рисуются проще
			var c := Vector2i(floori(t.origin.x / 22.0), floori(t.origin.z / 22.0)); if not c in cell: cell[c] = []
			cell[c].append(t)
		for c: Vector2i in cell:
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = src; mm.instance_count = cell[c].size(); var at := Vector3(c.x * 22.0 + 11.0, 0, c.y * 22.0 + 11.0)
			for i in cell[c].size(): mm.set_instance_transform(i, (cell[c][i] as Transform3D).translated(-at))
			var o := MultiMeshInstance3D.new(); o.multimesh = mm; o.position = at; add_child(o)
func lightning() -> void:
	_flash = 1.0
func lit(v: float, dead := 0.0) -> void:
	var g: ShaderMaterial = Kit.mat("glass", false, false)
	g.set_shader_parameter("lit", v)
	g.set_shader_parameter("dead", dead)
func _process(d: float) -> void:
	var vc := get_viewport().get_camera_3d()
	if vc: _rain.global_position = vc.global_position + Vector3(0, 6.5, 0) - vc.global_basis.z * 5.0
	_flash = maxf(0.0, _flash - d * 1.6); var f := _flash * (1.0 if fmod(_flash * 9.0, 1.0) > 0.35 else 0.2); sky.set_shader_parameter("flash", f); moon.light_energy = 1.1 + f * 5.0
