class_name ArenaMaps
# новые карты арены: «Жерло» и «Лунный монастырь». Модели в art_src/arena_kit.py. Всё, что двигается, считается от общего времени боя, поэтому у всех одинаково
const NAMES := ["Колизей", "Жерло", "Лунный монастырь"]
const ABOUT := ["Песок, колонны и трибуны призраков.", "Кузня над лавой: мосты, высокие мостки и гейзеры. Упавший в лаву проигрывает.", "Двор, галерея на втором этаже и две лестницы. Когда бьёт колокол, наползает туман."]
const RIM := [15.0, 19.5, 19.5]          # откуда начинает сжиматься кольцо
const BED := ["m_arena", "m_forge", "m_cloister"]
const TALL := [1.7, 5.5, 6.0]            # высота огненной стены
const VENTS := [Vector3(5.6, 0, -12.6), Vector3(-12.6, 1.6, 4.4), Vector3(-5.6, 0, 12.6), Vector3(12.6, 1.6, -4.4)]
const VENT_T := 12.0
static func face(p: Vector3) -> float: return atan2(p.x, p.z)
static func spots(m: int) -> Array:   # двенадцать мест, где можно встать
	if m == 0: return range(12).map(func(i: int) -> Vector3: var a := i * TAU / 12 + 0.2; return Vector3(sin(a) * 11.6, 0.05, cos(a) * 11.6))
	if m == 1: return [Vector3(-12.6, 0.1, -12.6), Vector3(12.6, 0.1, 12.6), Vector3(12.6, 0.1, -12.6), Vector3(-12.6, 0.1, 12.6), Vector3(0, 0.1, -12.8), Vector3(0, 0.1, 12.8), Vector3(12.8, 1.7, 0), Vector3(-12.8, 1.7, 0), Vector3(-7.4, 0.1, -12.6), Vector3(7.4, 0.1, 12.6), Vector3(12.6, 1.7, 5.2), Vector3(-12.6, 1.7, -5.2)]
	return [Vector3(-12, 3.1, -12), Vector3(8.4, 0.1, 8.4), Vector3(12, 3.1, -12), Vector3(-8.4, 0.1, 8.4), Vector3(0, 0.1, 12.4), Vector3(0, 3.1, -12), Vector3(-12, 3.1, 2), Vector3(12, 3.1, 2), Vector3(-7.5, 0.1, -7.5), Vector3(7.5, 0.1, -7.5), Vector3(-12, 0.1, -5), Vector3(12, 0.1, -5)]
static func pair(m: int) -> Array: return [Vector3(-5.2, 0.05, 0), Vector3(5.2, 0.05, 0)] if m == 0 else [Vector3(-8.5, 1.4, 0), Vector3(8.5, 1.4, 0)] if m == 1 else [Vector3(-6.4, 0.1, 0), Vector3(6.4, 0.1, 0)]
static func side(m: int, q: int, k: float) -> Vector3:   # место в строю команды; k от середины строя
	if m == 0: return Vector3([-6.4, 6.4][q], 0.05, k * 1.35)
	if m == 1: return Vector3(k * 1.5, 0.1, [-12.4, 12.4][q])
	return Vector3([-12.0, 12.0][q], 0.1, k * 1.5 - 2.0)
static func seat(m: int, i: int) -> Array:
	if m == 1: var p := Vector3((15.9 if i % 2 else -15.9), 5.15, -10.0 + (i / 2) * 4.0); return [p, (PI / 2 if i % 2 else -PI / 2)]
	return [Vector3(-11.0 + i * 2.0, 4.25, 15.4), 0.0]
static func hurt(m: int, p: Vector3) -> bool: return m == 1 and p.y < -0.7
static func vent(t: float, i: int) -> float:   # -1 молчит, 0..1 дрожит перед выбросом, больше 1: бьёт
	var u := fmod(t + VENT_T - 3.0 * i, VENT_T); return -1.0 if t < 5.0 or u > 2.0 else u / 1.4
static func fog(t: float) -> float: var u := fmod(t, 48.0); return smoothstep(30.0, 34.0, u) * (1.0 - smoothstep(43.0, 48.0, u))
# ---------- сборка ----------
static func _go(p: ArenaPlace, n: String, at: Vector3, yaw: float, b: StaticBody3D, cols: Dictionary) -> MeshInstance3D: return p._put(n, at, yaw, b, cols)
static func omni(p: Node3D, at: Vector3, c: Color, e: float, r: float) -> OmniLight3D:
	var l := OmniLight3D.new(); l.position = at; l.light_color = c; l.light_energy = e; l.omni_range = r; l.light_volumetric_fog_energy = 0.6; l.distance_fade_enabled = true; l.distance_fade_begin = 26.0; l.distance_fade_length = 6.0; p.add_child(l); return l
static func sun(p: Node3D, c: Color, e: float, dir: Vector3, sh := true) -> DirectionalLight3D:
	var s := DirectionalLight3D.new(); s.light_color = c; s.light_energy = e; s.shadow_enabled = sh; s.shadow_blur = 1.3
	if sh: s.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if Gfx.high else DirectionalLight3D.SHADOW_ORTHOGONAL; s.directional_shadow_max_distance = 44.0 if Gfx.high else 32.0; s.directional_shadow_split_1 = 0.28
	else: s.light_specular = 0.0; s.light_volumetric_fog_energy = 0.0
	p.add_child(s); s.look_at_from_position(Vector3.ZERO, dir, Vector3.UP if absf(dir.normalized().y) < 0.95 else Vector3.RIGHT); return s
static func _env(p: ArenaPlace, amb: Color, e: float, fogc: Color, thick: float, expo: float) -> void:
	var v := p.env; v.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; v.ambient_light_color = amb; v.ambient_light_energy = e; v.tonemap_mode = Environment.TONE_MAPPER_AGX; v.tonemap_exposure = expo; v.glow_enabled = true; v.glow_intensity = 0.55; v.glow_bloom = 0.0; v.glow_hdr_threshold = 1.2; v.fog_enabled = true; v.fog_light_color = fogc; v.fog_density = thick; v.fog_sky_affect = 0.0; v.fog_sun_scatter = 0.1; v.adjustment_enabled = true; v.adjustment_saturation = 1.12; v.adjustment_contrast = 1.05; v.ssao_enabled = Gfx.high; v.ssao_radius = 0.7; v.ssao_intensity = 1.7
static func forge(p: ArenaPlace, body: StaticBody3D, cols: Dictionary) -> void:
	Kit.surround(Color("8a3a20"), Color("ff7a30"), Vector3(0.2, -0.9, 0.3)); _env(p, Color("7a7498"), 0.85, Color("7a3a28"), 0.0035, 1.55)
	var ps := ProceduralSkyMaterial.new(); ps.sky_top_color = Color("170b14"); ps.sky_horizon_color = Color("6a2a1c"); ps.ground_bottom_color = Color("2a0c08"); ps.ground_horizon_color = Color("6a2a1c"); ps.sun_angle_max = 0.0; var sk := Sky.new(); sk.sky_material = ps; sk.radiance_size = Sky.RADIANCE_SIZE_64; sk.process_mode = Sky.PROCESS_MODE_QUALITY; p.env.background_mode = Environment.BG_SKY; p.env.sky = sk; p.env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	if Gfx.high: Gfx.air(p.env, 0.005, Color("d8a090")); p.env.ssr_enabled = false; p.env.volumetric_fog_length = 40.0
	sun(p, Color("b8c4ff"), 1.25, Vector3(-0.45, -1.0, -0.35)); sun(p, Color("ff5a1c"), 0.75, Vector3(0.15, 1.0, 0.1), false)
	for a in 4: var yaw := a * PI / 2; var o := Basis(Vector3.UP, yaw) * Vector3(0, 0, 1); var x := Basis(Vector3.UP, yaw) * Vector3(1, 0, 0); var hi := a % 2 == 1; _go(p, "fraise" if hi else "fside", o * 10.2, yaw, body, cols); _go(p, "fbridgi" if hi else "fbridge", o * (4.2 if hi else 10.2), yaw if hi else yaw + PI, body, cols); _go(p, "fcorn", (o + x) * 12.5, 0.0, body, cols); _forge_wall(p, a, o, x, yaw, body, cols)
	_go(p, "fcenter", Vector3.ZERO, 0.0, body, cols); _go(p, "fanvil", Vector3(0, 0.8, 0), 0.5, body, cols); _go(p, "ffurn", Vector3(0, 0, -14.6), PI, body, cols)
	for q: Array in [["fingot", -3.6, -12.2, 0.2, 0.0], ["fcrate", 3.6, -12.9, 0.0, 0.0], ["fcrate", -9.4, -11.6, 0.4, 0.0], ["fingot", 9.6, 12.2, 1.4, 0.0], ["fingot", 3.4, 12.6, -0.3, 0.0], ["fcrate", -3.4, 12.0, 0.0, 0.0], ["fingot", 12.2, 3.0, 1.2, 1.6], ["fingot", -12.4, -2.6, 1.8, 1.6], ["fcrate", 13.4, -2.4, 0.0, 1.6], ["fcrate", -13.4, 2.4, 0.0, 1.6], ["fingot", 12.8, -9.4, 0.3, 0.33], ["fingot", -12.8, 11.2, 0.5, 0.0]]: if q[4] != 0.33: _go(p, q[0], Vector3(q[1], q[4], q[2]), q[3], body, cols)
	for q: Array in [[-7.2, -7.0, 0.3], [7.4, 7.0, 2.0], [-6.6, 7.6, 4.1], [8.4, -5.2, 1.0]]: _go(p, "fspike", Vector3(q[0], -0.55, q[1]), q[2], body, cols)
	for s in [-1, 1]:
		var c := _go(p, "fcruc", Vector3(s * 6.6, 7.0, -s * 6.4), 0.6 + s, body, cols); omni(p, c.transform * Vector3(1.5, -7.2, 0), Color("ff7a28"), 2.6, 5.5); _go(p, "fchain", Vector3(s * 5.6, 9.5, s * 6.4), 0.4, body, cols)
		var pour := Gfx.bits(18, 0.7, Vector3(0.25, 0.05, 0.25), Vector3.UP, 2.2, Vector2(0.10, 0.10), Color(3.2, 1.3, 0.3), "dot", Vector3(0, -7, 0), 50.0); pour.position = c.transform * Vector3(1.54, -8.2, 0); p.add_child(pour)
		var g := _go(p, "fgear", Vector3(s * 8.4, 6.7, -14.3), PI, body, cols); g.scale = Vector3.ONE * 1.1; p.spin.append([g, 0.35 * s]); var g2 := _go(p, "fgear", Vector3(s * 8.4, 3.75 + 6.0, -14.4), PI, body, cols); g2.scale = Vector3.ONE * 0.78; p.spin.append([g2, -0.49 * s])
	for v: Vector3 in VENTS: _go(p, "fvent", v + Vector3(0, 0.01, 0), 0.0, body, cols)
	var m := MeshInstance3D.new(); var pl := PlaneMesh.new(); pl.size = Vector2(31, 31); m.mesh = pl; m.material_override = Gfx.mat("lava"); m.position.y = -1.25; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.add_child(m); p._box(body, Transform3D(Basis(), Vector3(0, -2.1, 0)), Vector3(31, 1, 31))
	for q: Array in [[6.5, 0.3, 6.5], [-6.5, 0.3, -6.5], [0, 2.2, -11.8]]: omni(p, Vector3(q[0], q[1], q[2]), Color("ff6a24"), 2.0, 8.0)
	var em := Gfx.sparks(260, 7.0, Vector3(14, 1, 14), Vector3(0.2, 1, 0.1), 0.9, 0.035, Color(3.0, 1.1, 0.25, 0.9), Vector3(0, 0.25, 0)); em.position.y = 0.4; p.add_child(em); Snd.bed("fire", -20.0, p); Snd.bed("wind", -34.0, p)
	for i in 6: var h := Gfx.bits(5, 5.5, Vector3(1.6, 0.1, 1.6), Vector3.UP, 0.7, Vector2.ONE * 2.6, Color(0.30, 0.16, 0.14, 0.16), "smoke", Vector3(0, 0.12, 0), 20.0); h.position = Vector3([7, -7, 7, -7, 8, -8][i], -0.8, [7, -7, -7, 7, 0, 0][i]); p.add_child(h)
	for v in VENTS.size(): var b := Gfx.bits(46, 0.55, Vector3(0.28, 0.02, 0.28), Vector3.UP, 7.5, Vector2(0.45, 0.60), Color(3.0, 1.2, 0.3), "flame", Vector3(0, -5, 0), 9.0); b.position = VENTS[v] + Vector3(0, 0.1, 0); b.emitting = false; p.add_child(b); var l := omni(p, VENTS[v] + Vector3(0, 0.9, 0), Color("ff7a28"), 0.0, 5.0); p.vents.append([b, l, false])
	p.clown = Clown.new(); p.clown.position = Vector3(0, 5.75, -15.9); p.clown.rotation.y = PI; p.add_child(p.clown)
static func _forge_wall(p: ArenaPlace, a: int, o: Vector3, x: Vector3, yaw: float, body: StaticBody3D, cols: Dictionary) -> void:
	for i in 6:
		var at := o * 14.6 + x * (i * 5.0 - 12.5)
		if a == 2 and i in [2, 3]: continue
		_go(p, "fwallg" if (a == 0 and i in [1, 4]) or (a % 2 == 1 and i in [0, 5]) else "fwall", at, yaw, body, cols); _go(p, "fbalc" if a % 2 == 1 else "fcliff", at, yaw, body, cols)
static func cloister(p: ArenaPlace, body: StaticBody3D, cols: Dictionary) -> void:
	var moon := Vector3(-0.42, 0.62, 0.66).normalized(); Kit.surround(Color("3a4a8a"), Color("7a90c8"), moon); _env(p, Color("8a90b8"), 0.85, Color("46548a"), 0.012, 1.30)
	var sm := Gfx.mat("night_sky", {"moon_dir": moon, "moon": moon}); var sk := Sky.new(); sk.sky_material = sm; sk.radiance_size = Sky.RADIANCE_SIZE_64; sk.process_mode = Sky.PROCESS_MODE_QUALITY; p.env.background_mode = Environment.BG_SKY; p.env.sky = sk; p.env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	if Gfx.high: Gfx.air(p.env, 0.014, Color("9ab0ff")); p.env.ssr_enabled = false; p.env.volumetric_fog_length = 40.0
	sun(p, Color("b8c8ff"), 1.35, -moon); sun(p, Color("5a60b0"), 0.22, Vector3(0.5, -0.5, -0.6), false)
	_go(p, "mground", Vector3.ZERO, 0.0, body, cols); p._box(body, Transform3D(Basis(), Vector3(0, -0.5, 0)), Vector3(40, 1, 40))
	for i in 7: _go(p, "mbayo" if i in [1, 5] else "mbayd" if i == 3 else "mbay", Vector3((i - 3) * 2.8, 0, -9.8), PI, body, cols)
	for s in [-1, 1]:
		for i in 6: _go(p, "mbayo" if i == 3 else "mbayd" if i % 2 else "mbay", Vector3(s * 9.8, 0, (i - 3) * 2.8), s * PI / 2, body, cols)
		_go(p, "mcorner", Vector3(s * 9.8, 0, -9.8), PI / 2 if s > 0 else PI, body, cols); _go(p, "mcol", Vector3(s * 9.8, 0, 7.0), s * PI / 2, body, cols)
		var st := Kit.kart("c_mstair"); var t := Transform3D(Basis.from_scale(Vector3(s, 1, 1)), Vector3(s * 11.6, 0, 7.0)); st.transform = t; p.add_child(st); p._solid(body, t, cols.get("mstair", []))
		for z in [8.75, 12.25]: _go(p, "mside", Vector3(s * 14.0, 0, z), s * PI / 2, body, cols)
		for x in [4.2, 7.0, 9.8, 12.6]: _go(p, "mwall", Vector3(s * x, 0, 14.0), 0.0, body, cols)
		_go(p, "mlamp", Vector3(s * 3.6, 0, 8.8), 0.0 if s < 0 else PI, body, cols); _go(p, "mlamp", Vector3(s * 8.7, 0, -3.8), 0.0 if s < 0 else PI, body, cols)
		omni(p, Vector3(s * 3.24, 1.9, 8.8), Color("ffb060"), 1.7, 6.0); omni(p, Vector3(s * 8.3, 1.9, -3.8), Color("ffb060"), 1.7, 6.0); omni(p, Vector3(s * 12.4, 4.4, -12.4), Color("ffa850"), 1.5, 6.5); omni(p, Vector3(s * 12.0, 4.5, 1.4), Color("ffa850"), 1.2, 5.5); omni(p, Vector3(s * 11.9, 2.1, -7.0), Color("ffb060"), 1.6, 6.5); omni(p, Vector3(s * 11.9, 2.1, 3.4), Color("ffb060"), 1.4, 6.0); omni(p, Vector3(s * 4.4, 2.1, -11.9), Color("ffb060"), 1.5, 6.5)
		for z in [4.4, 5.3, -7.8]: _go(p, "bush", Vector3(s * (4.6 + absf(z) * 0.1), 0, z), z * s, body, cols)
	_go(p, "mgate", Vector3(0, 0, 14.0), 0.0, body, cols); _go(p, "mfount", Vector3.ZERO, PI, body, cols); _go(p, "mtree", Vector3(-6.3, 0, 6.2), 0.6, body, cols); _go(p, "mbox", Vector3(0, 6.6, -11.6), 0.0, body, cols); _go(p, "mtower", Vector3(-21, 0, -21), 0.0, body, cols); _go(p, "mtower", Vector3(22, -3, -17), 0.0, body, cols)
	for q: Array in [["mtomb", -5.0, -4.6, 0.3], ["mtomb", 5.2, -4.4, -0.35], ["mtomb", 6.4, 5.4, 1.35], ["mstone", -7.6, -6.6, 0.5], ["mstone", -6.2, -7.8, 0.1], ["mstone", 7.4, -7.4, -0.4], ["mstone", 8.2, 2.4, -1.4], ["mstone", -8.4, 2.2, 1.4], ["mstone", 7.6, 7.8, 2.4], ["mtomb", -12.4, -0.8, 1.571], ["mtomb", 12.4, -9.0, 1.571]]: _go(p, q[0], Vector3(q[1], 0, q[2]), q[3], body, cols)
	for i in (3 if Gfx.high else 1): var pq := QuadMesh.new(); pq.size = Vector2(27, 27); var o := MeshInstance3D.new(); o.mesh = pq; o.material_override = Gfx.mat("mist", {"amount": 0.22}); o.position = Vector3(0, 0.16 + i * 0.20, 0); o.rotation.x = -PI / 2; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.add_child(o); p.mist.append(o.material_override)
	var fly := Gfx.sparks(70, 9.0, Vector3(9, 1.2, 9), Vector3(1, 0.3, 0.4), 0.25, 0.03, Color(0.6, 1.6, 1.0, 0.9)); fly.position.y = 1.2; p.add_child(fly); Snd.bed("wind", -22.0, p)
	var bell := Node3D.new(); bell.position = Vector3(-21, 11, -21); p.add_child(bell); p.bell = bell
	p.clown = Clown.new(); p.clown.position = Vector3(0, 6.65, -11.7); p.clown.rotation.y = PI; p.add_child(p.clown)
static func tick(p: ArenaPlace, t: float, d: float) -> void:   # живые части карты
	for q: Array in p.spin: (q[0] as Node3D).rotate_object_local(Vector3.BACK, q[1] * d)
	for i in p.vents.size():
		var q: Array = p.vents[i]; var u := vent(t, i); var on := u >= 1.0; (q[1] as OmniLight3D).light_energy = 0.0 if u < 0.0 else 5.0 if on else 1.6 * u * (0.7 + 0.3 * sin(t * 40.0))
		if on != q[2]: q[2] = on; (q[0] as GPUParticles3D).emitting = on; if on: Snd.at("d_blast", q[0], -6.0, 0.7)
		if u >= 0.0 and not on and fmod(t, 0.35) < d: Snd.at("rumble" if ResourceLoader.exists("res://audio/rumble.wav") else "d_charge", q[0], -14.0, 0.8)
	if p.map == 2:
		var f := fog(t); p.env.fog_density = 0.012 + 0.085 * f; for m: ShaderMaterial in p.mist: m.set_shader_parameter("amount", 0.22 + 0.35 * f)
		var u := fmod(t, 48.0); if t > 1.0 and u >= 29.0 and u < 36.0 and int(u / 2.2) != p.toll: p.toll = int(u / 2.2); Snd.at("s_bell", p.bell, 4.0, 0.62).max_distance = 90.0
