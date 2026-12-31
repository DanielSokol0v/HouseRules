extends Node
# где видно изнанку моделей или пустоту под картой: go.gd -- holes OUT.jpg race|tact карта сколько [с какого места]
# красное: изнанка; лиловое: небо ниже горизонта. Слева кадр, справа разметка, худшие места первыми
const PAINT := "shader_type spatial; render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled; void fragment() { ALBEDO = FRONT_FACING ? vec3(0.0, 0.25 + 0.4 * abs(NORMAL.y), 0.0) : vec3(1.0, 0.0, 0.0); }"
const DOWN := "shader_type sky; void sky() { COLOR = EYEDIR.y < -0.03 ? vec3(1.0, 0.0, 1.0) : vec3(0.0, 0.0, 1.0); }"
func run() -> void:
	var a := OS.get_cmdline_user_args(); var race := a[2] == "race"; var p: Node3D; var eyes: Array = []; var n := int(a[4]); var void_ := a.size() > 6 and a[6] == "void"; # void: только щели под карту, взгляд круче вниз
	get_window().size = Vector2i(640, 360); Gfx.high = true; DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0
	if race:
		p = RacePlace.create(); add_child(p); p.load_map(a[3])
		for wi in p.track.ways.size():
			var L: float = p.track.ways[wi].length; var c := maxi(2, int(n * L / p.track.length))
			for i in c: var s := L * (i + 0.5) / c; var o: Track.Spot = p.track.spot(wi, s); var x: float = (o.hw - 1.0) * [0.0, 0.8, -0.8][i % 3]; if o.ground: for q: float in [0.0, 1.0, -1.0, PI]: eyes.append([o.p + o.r * x + o.u * 2.1, o.t.rotated(Vector3.UP, q) - Vector3(0, 0.45 if void_ else 0.08, 0), "путь %d s %.0f x %.1f" % [wi, s, x]])
	else:
		p = TactPlace.create(a[3]); add_child(p); var g: AStar3D = p.graph(); var ids := g.get_point_ids(); seed(7)
		for i in n: var c := g.get_point_position(ids[randi() % ids.size()]) + Vector3(0, 1.6, 0); for q in 4: eyes.append([c, Vector3(0, -0.55 if void_ else -0.06, -1).rotated(Vector3.UP, q * PI / 2 + i), "%.1f %.1f %.1f" % [c.x, c.y, c.z]])
	var we := WorldEnvironment.new(); we.environment = p.env; add_child(we); var cam := Camera3D.new(); cam.fov = 80; cam.far = 700; add_child(cam); cam.make_current()
	var sh := Shader.new(); sh.code = PAINT; var mt := ShaderMaterial.new(); mt.shader = sh; var sk := Shader.new(); sk.code = DOWN; var sm := ShaderMaterial.new(); sm.shader = sk; var sky := Sky.new(); sky.sky_material = sm; var env := Environment.new(); env.background_mode = Environment.BG_SKY; env.sky = sky; env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	for i in 10: await get_tree().process_frame
	var soft: Array = []; var all: Array = p.find_children("*", "GeometryInstance3D", true, false); var keep := {}
	for g: GeometryInstance3D in all:   # полупрозрачное и частицы не считаем
		keep[g] = g.material_override; var m: Material = g.material_override; var me: Mesh = g.mesh if g is MeshInstance3D else g.multimesh.mesh if g is MultiMeshInstance3D and g.multimesh else null
		if m == null and me and me.get_surface_count(): m = g.get_active_material(0) if g is MeshInstance3D else me.surface_get_material(0)
		if g is GPUParticles3D or g is CPUParticles3D or me == null or (m is ShaderMaterial and m.shader and ("blend_" in m.shader.code or "depth_draw_never" in m.shader.code)): soft.append(g)
	var bad: Array = []; var paint := func(on: bool) -> void:
		for g: GeometryInstance3D in all:
			if not is_instance_valid(g): continue
			if g in soft: g.visible = not on
			else: g.material_override = mt if on else keep[g]
		we.environment = env if on else p.env
	paint.call(true); for i in 3: await get_tree().process_frame
	for e: Array in eyes:
		cam.position = e[0]; cam.look_at(e[0] + e[1]); await get_tree().process_frame; await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); var small := im.duplicate(); small.resize(320 if void_ else 160, 180 if void_ else 90, Image.INTERPOLATE_NEAREST); var r := 0; var v := 0; var b: PackedByteArray = small.get_data()
		for i in range(0, b.size(), 3):
			if b[i] < 200: continue
			if b[i + 2] > 200: v += 1
			elif b[i + 1] < 60: r += 1
		if void_: r = 0
		if r + v > (3 if void_ else 20): bad.append([r + v, r, v, e, im])
	paint.call(false); for i in 4: await get_tree().process_frame
	bad.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0]); print("ДЫРЫ ", a[3], " видов ", eyes.size(), " плохих ", bad.size(), " изнанка ", bad.reduce(func(s: int, q: Array) -> int: return s + q[1], 0), " пустота ", bad.reduce(func(s: int, q: Array) -> int: return s + q[2], 0))
	var k0 := int(a[5]) if a.size() > 5 else 0; var out := Image.create(1920, 1440, false, Image.FORMAT_RGB8); var done := 0
	for i in range(k0, bad.size()):
		var q: Array = bad[i]; if done >= 12: break
		if done and bad.slice(k0, i).any(func(w: Array) -> bool: return w.size() > 5 and (w[3][0] as Vector3).distance_to(q[3][0]) < 9.0): continue
		q.append(1); cam.position = q[3][0]; cam.look_at(q[3][0] + q[3][1]); for z in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8)
		for z in 2: var t: Image = [im, q[4]][z]; t.resize(480, 270); out.blit_rect(t, Rect2i(0, 0, 480, 270), Vector2i(done % 2 * 960 + z * 480, done / 2 * 240))
		print("  ", done, ": изнанка ", q[1], " пустота ", q[2], " ", q[3][2], " взгляд ", (q[3][1] as Vector3).snappedf(0.01)); done += 1
	out.save_jpg(a[1], 0.88)
