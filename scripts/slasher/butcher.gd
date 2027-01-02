class_name Butcher extends Animal
# маньяк: своя модель, своё оружие и свои движения, а разговаривает с игрой как обычный зверь. Начинался с Мясника, остальные четверо живут на тех же костях
const LOOK := {
	"butcher": {"blade": "c_cleaver", "arm": "c_killarm", "eye": Color(4.0, 1.3, 0.3), "glow": Color("ff4a24"), "sh": 1.18, "lap": 1.42, "head": 1.55},
	"hunter": {"blade": "c_machete", "arm": "c_killarmh", "eye": Color(0.75, 1.7, 0.5), "glow": Color("9aff5a"), "sh": 1.12, "lap": 1.30, "head": 1.50},
	"wraith": {"blade": "", "arm": "c_killarmw", "eye": Color(1.0, 2.2, 5.0), "glow": Color("5a90ff"), "sh": 1.36, "lap": 1.80, "head": 1.80},
	"brute": {"blade": "", "arm": "c_killarmb", "eye": Color(4.6, 0.7, 0.25), "glow": Color("ff3a1a"), "sh": 1.36, "lap": 1.70, "head": 1.62},
	"ranger": {"blade": "c_xbow", "arm": "c_killarmr", "eye": Color(3.6, 2.6, 0.7), "glow": Color("ffd06a"), "sh": 1.30, "lap": 1.62, "head": 1.72}}
static func born(k: String) -> Butcher: var b := Butcher.new(); b.sort = k; return b
var sort := "butcher"
var L_: Dictionary
var veil := 0.0              # 0 виден, 1 растаял (призрачный)
var aim := 0.0               # 0..1 целится (следопыт)
var _aim := 0.0
var _side := 1.0             # каким боком прошлый удар
var loaded := true
var _bolt: Node3D
const HANDL := 16
const HANDR := 17
const TOEL := 18
const TOER := 19
var carry := false           # несёт жертву на левом плече
var rage := 0.0              # 0..1 погоня: глаза ярче, наклон сильнее
var _do := ""
var _dt := 0.0
var _dn := 1.0
var _ct := -1.0              # сколько идёт удар
var _cw := 0.26              # замах
var _eye: StandardMaterial3D
var _glow: SpotLight3D
var _vm: Node3D              # рука с тесаком от первого лица
var _blade: MeshInstance3D
static var _bns := {}
var _bn: Array
func _ready() -> void:
	if not sort in _bns: _bns[sort] = JSON.parse_string(FileAccess.get_file_as_string("res://art/bones_%s.json" % sort))
	_bn = _bns[sort]; L_ = LOOK[sort]; kind = sort; skel = Skeleton3D.new(); add_child(skel); var at: Array[Vector3] = []
	for i in _bn.size():
		var b: Dictionary = _bn[i]; skel.add_bone(b.name); at.append(Vector3(b.at[0], b.at[1], b.at[2])); var par := -1
		if b.parent != null: par = skel.find_bone(b.parent); skel.set_bone_parent(i, par)
		skel.set_bone_rest(i, Transform3D(Basis(), at[i] - (at[par] if par >= 0 else Vector3.ZERO))); _pose.append(Vector3.ZERO)
	skel.reset_bone_poses(); mesh = MeshInstance3D.new(); mesh.mesh = load("res://art/%s.res" % sort); skel.add_child(mesh); mesh.skeleton = NodePath(".."); var sk := Skin.new()
	for i in _bn.size(): sk.add_bind(i, Transform3D(Basis(), -at[i]))
	mesh.skin = sk; mesh.custom_aabb = AABB(Vector3(-1.5, -0.2, -1.5), Vector3(3.0, 3.2, 3.0)); var m := ShaderMaterial.new(); _coat(m, "plush"); mesh.set_surface_override_material(0, m)
	_eye = StandardMaterial3D.new(); _eye.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _eye.albedo_color = L_.eye; mesh.set_surface_override_material(1, _eye)
	var ba := BoneAttachment3D.new(); skel.add_child(ba); ba.bone_name = "handR"; _blade = Kit.kart(L_.blade) if L_.blade else MeshInstance3D.new(); ba.add_child(_blade); _blade.position = Vector3(-0.012, -0.050, -0.015)
	if sort == "ranger": _bolt = Kit.kart("c_bolt"); _bolt.position = Vector3(0, 0.034, -0.36); _blade.add_child(_bolt); _blade.position = Vector3(-0.012, 0.045, 0.02)
	if sort == "wraith": _wisps()
	var hb := BoneAttachment3D.new(); skel.add_child(hb); hb.bone_name = "head"; _glow = SpotLight3D.new(); _glow.light_color = L_.glow; _glow.light_energy = 3.0; _glow.spot_range = 9.0; _glow.spot_angle = 34.0; _glow.light_volumetric_fog_energy = 2.0; _glow.position = Vector3(0, 0.12, -0.20); _glow.rotation.x = -0.10; hb.add_child(_glow)
	_blob = MeshInstance3D.new(); var bq := QuadMesh.new(); bq.size = Vector2(1.3, 1.3); _blob.mesh = bq; _blob.rotation.x = -PI / 2; _blob.position.y = 0.02; _blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _blob.material_override = Gfx.mat("blob"); add_child(_blob)
	_t = randf() * 10.0
	if solo: _blob.visible = false; _glow.visible = false
func view(cam: Camera3D) -> void:   # от первого лица видно руку и тесак
	_vm = Node3D.new(); cam.add_child(_vm); var l: Array[MeshInstance3D] = [Kit.kart(L_.arm)]; _vm.add_child(l[0]); _vm.scale = Vector3.ONE * 0.62
	if L_.blade: var b := Kit.kart(L_.blade); _vm.add_child(b); l.append(b); if sort == "ranger": b.position = Vector3(0, 0.095, 0); _vb = Kit.kart("c_bolt"); _vb.position = Vector3(0, 0.034, -0.36); b.add_child(_vb); l.append(_vb)
	if sort == "wraith": _v2 = Kit.kart(L_.arm); _v2.scale.x = -1.0; _v2.position.x = -0.92; _vm.add_child(_v2); l.append(_v2)
	for o in l: o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.layers = 1024
	_glow.light_cull_mask &= ~1024   # свои глаза не слепят собственное оружие
	_vl = l
	tree_exiting.connect(func() -> void: if is_instance_valid(_vm): _vm.queue_free())
var _vb: Node3D
var _v2: Node3D
var _vl: Array[MeshInstance3D] = []
var _wsp: GPUParticles3D
func _wisps() -> void:   # холодный дым из-под савана
	_wsp = Gfx.bits(26, 1.8, Vector3(0.28, 0.05, 0.28), Vector3.UP, 0.35, Vector2(0.55, 0.55), Color(0.35, 0.45, 0.9, 0.16), "dot"); _wsp.position.y = 0.10; add_child(_wsp); if solo: _wsp.visible = false
func _fade() -> void:   # тает и проявляется
	var t := veil * (0.93 if not first_person else 0.6); if absf(mesh.transparency - t) < 0.004: return
	mesh.transparency = t; _blade.transparency = t; mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if t < 0.3 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _blob.transparency = t; for o in _vl: o.transparency = veil * 0.75
func chop(wind: float) -> void: _side = -_side; _ct = 0.0; _cw = maxf(0.05, wind)
func act(d: String, sec: float) -> void: _do = d; _dt = 0.0; _dn = maxf(0.1, sec)
func head_height() -> float: return LOOK[sort].head
func _process(d: float) -> void:
	_t += d; var p: Array[Vector3] = []; p.resize(20); p.fill(Vector3.ZERO); var off := Vector3.ZERO; var k := 12.0; var mv := clampf(speed / 1.4, 0.0, 1.0); var run := clampf((speed - 2.6) / 2.6, 0.0, 1.0); var br := sin(_t * 1.7)
	# стоит: тяжело дышит, плечи ходят
	p[SPINE] = Vector3(-0.07 + br * 0.025, look.x * 0.25, 0); p[HEAD] = Vector3(look.y * 0.7 - 0.02 - br * 0.02, look.x * 0.7, sin(_t * 0.7) * 0.05); p[ARML] = Vector3(0.06, 0, -0.20 + br * 0.02); p[ARMR] = Vector3(0.10, 0, 0.20 - br * 0.02); p[FOREL] = Vector3(0.30, 0, -0.08); p[FORER] = Vector3(0.28, 0, 0.08); p[KL].z = sin(_t * 2.0) * 0.1; p[KR].z = sin(_t * 2.0 + 1.0) * 0.1
	var sway := 0.0
	if speed > 0.15:
		var L := lerpf(0.72, L_.lap, clampf(speed / 5.0, 0.0, 1.0)); var was := _step; _step += d * PI * speed / L; var s := sin(_step); var c := cos(_step); var a := lerpf(0.42, 0.78, run) * mv; k = 20.0; sway = s
		p[LEGL].x = s * a; p[LEGR].x = -s * a; p[FOOTL].x = -(maxf(0.0, c) * lerpf(0.75, 1.35, run) + 0.10) * mv; p[FOOTR].x = -(maxf(0.0, -c) * lerpf(0.75, 1.35, run) + 0.10) * mv; p[TOEL].x = -(p[LEGL].x + p[FOOTL].x) * 0.55; p[TOER].x = -(p[LEGR].x + p[FOOTR].x) * 0.55
		off = Vector3(-s * 0.03 * mv, absf(s) * -0.045 * mv + 0.02, 0); p[HIPS] = Vector3(-0.08 - 0.10 * run, s * 0.14 * mv, c * 0.05 * mv); p[SPINE] += Vector3(-0.10 - 0.14 * run - rage * 0.05, -s * 0.24 * mv, -c * 0.07 * mv); p[HEAD] += Vector3(0.14 + 0.18 * run, s * 0.10, 0)
		p[ARML] = Vector3(-s * a * 0.95, 0, -0.16); p[ARMR] = Vector3(s * a * 0.60 + 0.15, 0, 0.16); p[FOREL].x = 0.45 + 0.55 * run; p[FORER].x = 0.40 + 0.35 * run
		if signf(sin(was)) != signf(s): stepped.emit()
	p[TAIL1].x = maxf(0.0, maxf(p[LEGL].x, p[LEGR].x)) * 0.80 + 0.02 * br - p[HIPS].x * 0.8; p[TAIL2].x = -p[TAIL1].x * 0.35 + 0.06 * sin(_step * 2.0) * mv; p[TAIL1].z = sway * 0.05 * mv
	_gait(p, br, mv, run, d)
	if in_air: p[LEGL].x = 0.6; p[FOOTL].x = -0.9; p[LEGR].x = -0.1; p[FOOTR].x = -0.6; p[ARML].z = 0.3
	if carry: p[ARML] = Vector3(0.9, 0.5, 0.75); p[FOREL] = Vector3(1.5, 0.3, 0.3); p[SPINE].z = 0.08; p[HEAD].z -= 0.12
	if torch and not carry and _do == "": p[ARML] = Vector3(1.05 + look.y * 0.5, 0, -0.35); p[FOREL].x = 0.35
	if _do != "":
		_dt += d; var u := _dt / _dn; k = 14.0
		match _do:
			"lift", "take": var q := sin(minf(u, 1.0) * PI); off.y -= 0.34 * q * (0.0 if sort == "wraith" else 1.0); p[LEGL].x = 0.95 * q; p[LEGR].x = 0.95 * q; p[FOOTL].x = -1.45 * q; p[FOOTR].x = -1.45 * q; p[TOEL].x = 0.5 * q; p[TOER].x = 0.5 * q; p[SPINE].x = -0.55 * q; p[ARML] = Vector3(1.5 * q, 0, -0.1); p[FOREL].x = 0.5; p[ARMR].x = 0.9 * q; p[TAIL1].x = 0.75 * q
			"cage": p[ARML] = Vector3(1.6, 0, 0.1 - 0.3 * u); p[SPINE].x = -0.25; p[SPINE].y = 0.5 * sin(u * PI); p[ARMR].x = 0.7
			"smash": var q := fposmod(_dt * 1.55, 1.0); k = 26.0; _hack(p, q)
			"kick": var q := fposmod(_dt * 2.2, 1.0); var f := smoothstep(0.1, 0.45, q) - smoothstep(0.6, 0.95, q); k = 24.0; p[LEGR].x = 1.35 * f; p[FOOTR].x = -1.2 * (1.0 - absf(f * 2.0 - 1.0)) - 0.1; p[SPINE].x = 0.18 * f; p[ARML].z = 0.4 * f
			"peek": p[ARML] = Vector3(1.45, 0, 0.35 * sin(u * PI)); p[SPINE].x = -0.30 * smoothstep(0.2, 0.8, u); p[HEAD].x = 0.1
			"stun": var w := sin(_t * 9.0); p[SPINE] = Vector3(0.12 + 0.08 * w, 0.15 * sin(_t * 5.0), 0.12 * sin(_t * 4.0)); p[HEAD] = Vector3(-0.35, 0.3 * sin(_t * 6.0), 0.3 * sin(_t * 4.4)); p[ARML] = Vector3(2.2, 0.5, 0.3); p[FOREL] = Vector3(1.5, 0.4, 0); p[ARMR].z = -0.3; p[LEGL].x = 0.15; p[LEGR].x = -0.25
			"dash": k = 24.0; p[HIPS].x = -0.30; p[SPINE].x = -0.42; p[HEAD].x = 0.55; p[ARMR] = Vector3(-1.0, 0, -0.35); p[FORER].x = 0.5; p[ARML] = Vector3(1.3, 0, -0.25); p[FOREL].x = 0.7
			_: k = _power(p, u, k)
		if u >= 1.0: _do = ""
	if sort == "wraith": off.y += 0.05 + 0.035 * sin(_t * 1.9)   # не касается земли
	if _ct >= 0.0 and sort != "butcher": k = _blow(p, k, d)
	elif _ct >= 0.0:
		_ct += d; k = 34.0; var u := _ct / _cw
		if u < 1.0: var q := smoothstep(0.0, 0.8, u); p[ARMR] = Vector3(lerpf(0.4, 2.75, q), 0, -0.15); p[FORER] = Vector3(lerpf(0.3, 1.0, q), 0, 0); p[SPINE] = Vector3(0.14 * q, -0.45 * q, 0); p[ARML] = Vector3(0.9 * q, 0, -0.3); p[HEAD].y = 0.35 * q
		else:
			var h := (_ct - _cw) / 0.13; var q := clampf(h, 0.0, 1.0); var r := smoothstep(3.0, 5.6, h); k = 40.0 if r <= 0.0 else 12.0
			if r < 0.98: p[ARMR] = Vector3(lerpf(2.75, 0.45, q), 0, 0.42 * q); p[FORER] = Vector3(lerpf(1.0, 0.1, q), 0, 0); p[SPINE] = Vector3(-0.46 * q, 0.55 * q, 0); p[ARML] = Vector3(-0.6 * q, 0, -0.4); p[HEAD] = Vector3(0.36 * q, -0.4 * q, 0)
			else: _ct = -1.0
	var e := 1.0 - exp(-k * d)
	for i in 20: _pose[i] = _pose[i].lerp(p[i], e); skel.set_bone_pose_rotation(i, Basis.from_euler(_pose[i]).get_rotation_quaternion())
	if sort == "ranger": _bow(d)
	_off = _off.lerp(off, e); skel.set_bone_pose_position(HIPS, skel.get_bone_rest(HIPS).origin + _off)
	rage = clampf(rage, 0.0, 1.0); _fade(); _eye.albedo_color = (L_.eye as Color) * (1.0 - 0.9 * veil) * (0.8 + 1.4 * rage + 0.25 * sin(_t * 7.0)); _glow.light_energy = (1.2 if _vm else 2.6) + 3.5 * rage; _glow.visible = not solo and veil < 0.4
	if _bolt: _bolt.visible = loaded; if _vb: _vb.visible = loaded
	_blade.visible = not first_person
	if first_person: skel.set_bone_pose_scale(HEAD, Vector3.ONE * 0.001)
	else: skel.set_bone_pose_scale(HEAD, Vector3.ONE)
	if _vm: _hold(d)
# --- походка каждого
func _gait(p: Array[Vector3], br: float, mv: float, run: float, d: float) -> void:
	_aim = move_toward(_aim, aim, d * 5.0); var s := sin(_step); var c := cos(_step)
	match sort:
		"hunter":   # крадётся: согнут, колени мягкие, голова водит по сторонам
			var q := 1.0 - 0.45 * run; p[SPINE].x -= 0.26 * q; p[HEAD].x += 0.24 * q; p[HEAD].y += 0.38 * sin(_t * 0.6) * (1.0 - mv) + 0.14 * sin(_t * 1.1); p[HEAD].z += 0.12 * sin(_t * 0.43); p[LEGL].x += 0.22 * q; p[LEGR].x += 0.22 * q; p[FOOTL].x -= 0.42 * q; p[FOOTR].x -= 0.42 * q; p[TOEL].x += 0.18 * q; p[TOER].x += 0.18 * q
			p[ARMR] = p[ARMR].lerp(Vector3(-0.35 + 0.2 * s * mv, 0, 0.42), 0.7); p[FORER].x = 0.75; p[ARML].z -= 0.14; p[ARML].x += 0.2
		"wraith":   # плывёт: ног не видно, руки отстают, голова дёргается, как плёнка
			for i: int in [LEGL, LEGR, FOOTL, FOOTR]: p[i] = Vector3(-0.10 * mv, 0, 0)
			var j := floorf(_t * 7.0); var tw := 1.0 if fmod(j * 0.618, 1.0) > 0.86 else 0.0; p[HIPS] = Vector3(-0.10 * mv - 0.14 * run, 0, 0.04 * sin(_t * 1.3)); p[SPINE] = Vector3(-0.12 - 0.12 * run + br * 0.03, 0.10 * sin(_t * 0.8), 0.06 * sin(_t * 1.1)); p[HEAD] = Vector3(0.10 + look.y * 0.6 + 0.1 * tw, look.x * 0.7 + 0.5 * tw * sin(j), 0.20 * sin(_t * 0.5) + 0.45 * tw * cos(j * 1.7))
			p[ARML] = Vector3(-0.35 * run + 0.10 * sin(_t * 1.2), 0, -0.26 - 0.18 * run); p[ARMR] = Vector3(-0.35 * run + 0.10 * sin(_t * 1.2 + 2.0), 0, 0.26 + 0.18 * run); p[FOREL].x = 0.35 + 0.15 * sin(_t * 1.6); p[FORER].x = 0.35 + 0.15 * sin(_t * 1.6 + 1.0); p[HANDL].x = 0.25; p[HANDR].x = 0.25; p[KL].x = 0.25 * run + 0.06 * sin(_t * 2.1); p[KR].x = 0.25 * run + 0.06 * sin(_t * 2.1 + 1.0)
			p[TAIL1].x = -0.10 * mv - 0.16 * run + 0.04 * sin(_t * 1.7); p[TAIL2].x = -0.18 * mv - 0.26 * run + 0.10 * sin(_t * 1.7 - 0.9); p[TAIL1].z = 0.05 * sin(_t * 1.2); p[TAIL2].z = 0.10 * sin(_t * 1.2 - 0.8)
		"brute":   # переваливается, каменный кулак тянет плечо вниз
			p[SPINE].x -= 0.16; p[SPINE].z += 0.07 + 0.10 * c * mv; p[HIPS].z += 0.07 * c * mv; p[HEAD].x += 0.16; p[HEAD].z -= 0.07 + 0.08 * c * mv; p[ARML] = Vector3(-s * 0.55 * mv + 0.12, 0, -0.10 + br * 0.03); p[FOREL].x = 0.45 + 0.2 * run; p[ARMR] = Vector3(s * 0.35 * mv + 0.05, 0, 0.02); p[FORER].x = 0.12 + 0.15 * run; p[LEGL].z += 0.06; p[LEGR].z -= 0.06
		"ranger":   # прямой, шаг длинный, арбалет наперевес; целится с плеча
			var a := smoothstep(0.0, 1.0, _aim); p[SPINE].x += 0.05; p[HEAD].x += 0.05 * sin(_t * 0.5); p[HEAD].y += 0.30 * sin(_t * 0.37) * (1.0 - mv) * (1.0 - a)
			p[SPINE].y = lerpf(p[SPINE].y, -0.25, a); p[HEAD].y += 0.25 * a; p[HEAD].x -= 0.10 * a; p[HEAD].z -= 0.16 * a
			p[TAIL1].x += 0.05 * sin(_t * 1.4); p[TAIL2].x += 0.10 * sin(_t * 1.4 - 0.7) - 0.25 * run
# арбалет висит в воздухе перед грудью, а руки дотягиваются до него сами
var _bp := Vector3(-0.10, 0.06, -0.34)
var _br := Vector3(-0.35, 0.55, 0.0)
func _bow(d: float) -> void:
	var a := smoothstep(0.0, 1.0, _aim); var s := sin(_step) * clampf(speed / 5.0, 0.0, 1.0); var p := Vector3(-0.10 + s * 0.02, 0.10, -0.30).lerp(Vector3(-0.065, 0.475 + look.y * 0.10, -0.24), a); var r := Vector3(-0.32, 0.50 + s * 0.06, 0.05).lerp(Vector3(look.y * 0.9 + 0.06, 0.25, 0), a); var k := 14.0; var left := 0.0; var u := _dt / _dn
	if _ct >= 0.0:
		if _ct < _cw: p = Vector3(-0.22, 0.22, -0.16); r = Vector3(0.5, 0.2, 0.4)
		else: p = Vector3(-0.06, 0.26, -0.52); r = Vector3(-0.25, 0.30, 0.0); k = 38.0
	else:
		match _do:
			"mark": left = sin(minf(u, 1.0) * PI)
			"load": p = Vector3(-0.08, 0.08, -0.30); r = Vector3(0.55, 0.45, 0.35); left = -1.0
			"lift", "take", "cage", "kick", "smash", "peek", "stun": left = 0.6 if _do != "stun" else 0.0; r.x = -0.8; p = Vector3(-0.22, 0.0, -0.22)
	if carry: left = 1.0; p = Vector3(-0.24, 0.05, -0.24); r = Vector3(-0.5, 0.1, 0)
	_bp = _bp.lerp(p, 1.0 - exp(-k * d)); _br = _br.lerp(r, 1.0 - exp(-k * d)); var B := Basis.from_euler(_br); var sp := skel.get_bone_global_pose(SPINE); var w := sp * Transform3D(B, _bp);
	var g := w * Vector3(0, -0.03, 0.05); _reach(ARMR, FORER, HANDR, g, w.basis * Vector3(0, 0, -1), Vector3(-0.8, -1.0, 0.3)); _blade.transform = (skel.get_bone_global_pose(HANDR)).affine_inverse() * Transform3D(w.basis, w.origin); _blade.visible = not first_person
	if left < 0.9 and not carry:
		var fz := -0.36 if left >= 0.0 else lerpf(-0.10, -0.44, 0.5 + 0.5 * sin(_t * 9.0)); var to := w * Vector3(0.0, -0.05 if left >= 0.0 else 0.05, fz); if left > 0.0: to = to.lerp(sp * Vector3(0.20, 0.42, -0.70), left)
		_reach(ARML, FOREL, HANDL, to, w.basis * Vector3(1, 0, 0) if left <= 0.0 else sp.basis * Vector3(0, 1, 0), Vector3(0.8, -1.0, 0.2))
	elif not carry: _reach(ARML, FOREL, HANDL, sp * Vector3(0.20, 0.42, -0.70), sp.basis * Vector3(0, 1, 0), Vector3(0.8, -1.0, 0.2))
func _reach(a: int, f: int, h: int, to: Vector3, grip: Vector3, pole: Vector3) -> void:   # две кости до точки; grip: куда смотрит кулак
	var ra := skel.get_bone_rest(f).origin; var rf := skel.get_bone_rest(h).origin; var par := skel.get_bone_global_pose(SPINE); var o := par * skel.get_bone_rest(a).origin; var v := to - o; var l1 := ra.length(); var l2 := rf.length() + 0.05; var l := clampf(v.length(), 0.05, (l1 + l2) * 0.995); var n := v.normalized(); var x := (l1 * l1 - l2 * l2 + l * l) / (2.0 * l); var y := sqrt(maxf(0.0, l1 * l1 - x * x)); var q := par.basis * pole; q = (q - n * q.dot(n)).normalized(); var el := o + n * x + q * y
	var ba := Basis(Quaternion((par.basis * ra).normalized(), (el - o).normalized())) * par.basis; skel.set_bone_pose_rotation(a, (par.basis.inverse() * ba).get_rotation_quaternion())
	var bf := Basis(Quaternion((ba * rf).normalized(), (o + n * l - el).normalized())) * ba; skel.set_bone_pose_rotation(f, (ba.inverse() * bf).get_rotation_quaternion())
	var ax := (bf * rf).normalized(); var g := (grip - ax * grip.dot(ax)); var z := bf * Vector3(0, 0, -1); z = (z - ax * z.dot(ax)); if g.length() > 0.05 and z.length() > 0.05: var bh := Basis(Quaternion(z.normalized(), g.normalized())) * bf; skel.set_bone_pose_rotation(h, (bf.inverse() * bh).get_rotation_quaternion())
# --- способности каждого: u 0..1 по длине действия
func _power(p: Array[Vector3], u: float, k: float) -> float:
	var q := sin(minf(u, 1.0) * PI)
	match _do:
		"rampage": p[SPINE] = Vector3(0.30 * q, 0, 0); p[HEAD].x = 0.45 * q; p[ARML] = Vector3(0.5, 0, -1.25 * q); p[ARMR] = Vector3(0.5, 0, 1.25 * q); p[FOREL].x = 1.1 * q; p[FORER].x = 1.1 * q; p[HEAD].y = 0.14 * sin(_t * 26.0) * q
		"trap": p[LEGL].x = 1.05 * q; p[LEGR].x = 0.35 * q; p[FOOTL].x = -1.55 * q; p[FOOTR].x = -1.30 * q; p[HIPS].x = -0.30 * q; p[SPINE].x = -0.75 * q; p[HEAD].x = 0.35 * q; p[ARML] = Vector3(1.55 * q, 0, 0.10); p[ARMR] = Vector3(1.45 * q, 0, -0.10); p[FOREL].x = 0.3 + 0.2 * sin(_t * 14.0) * q; p[FORER].x = 0.3
		"sniff": var w := sin(_t * 5.0); p[SPINE].x = -0.70 * q; p[HEAD] = Vector3(0.30 * q, 0.55 * w * q, 0.15 * w); p[LEGL].x = 0.7 * q; p[FOOTL].x = -1.1 * q; p[LEGR].x = 0.2 * q; p[FOOTR].x = -0.9 * q; p[ARML] = Vector3(1.35 * q, 0, -0.2); p[FOREL].x = 0.2
		"vanish": p[SPINE] = Vector3(0.40 * q, 0, 0); p[HEAD] = Vector3(0.6 * q, 0, 0.3 * sin(_t * 22.0) * q); p[ARML] = Vector3(0.8 * q, 0, -1.7 * q); p[ARMR] = Vector3(0.8 * q, 0, 1.7 * q); p[FOREL].x = 0.2; p[FORER].x = 0.2; k = 9.0
		"phantom": p[ARMR] = Vector3(1.75 * q, 0, 0.1); p[FORER].x = 0.1; p[HANDR].x = 0.5 * sin(_t * 9.0) * q; p[SPINE].y = 0.35 * q; p[HEAD] = Vector3(0, -0.2 * q, 0.5 * q)
		"slam":   # долгий замах каменным кулаком и удар в землю
			k = 13.0; var v := smoothstep(0.0, 0.66, u); var h := smoothstep(0.72, 0.80, u); var r := smoothstep(0.88, 1.0, u); if h > 0.0: k = 36.0
			p[ARMR] = Vector3(lerpf(2.95 * v, 0.75, h) * (1.0 - r), 0, 0.12 * v); p[FORER].x = lerpf(0.75 * v, 0.05, h); p[ARML] = Vector3(lerpf(2.6 * v, 0.6, h) * (1.0 - r), 0, -0.1); p[FOREL].x = 0.7 * v; p[SPINE] = Vector3((lerpf(0.42 * v, -0.95, h)) * (1.0 - r), lerpf(-0.35 * v, 0.25, h) * (1.0 - r), 0); p[HEAD].x = lerpf(0.1, 0.55, h); p[LEGL].x = 0.55 * h * (1.0 - r); p[LEGR].x = 0.35 * h * (1.0 - r); p[FOOTL].x = -0.9 * h * (1.0 - r); p[FOOTR].x = -0.9 * h * (1.0 - r)
		"wall": var h := smoothstep(0.0, 0.5, u) - smoothstep(0.75, 1.0, u); var g := smoothstep(0.35, 0.6, u) - smoothstep(0.8, 1.0, u); p[SPINE].x = lerpf(-0.85, 0.15, g) * h; p[ARML] = Vector3(lerpf(0.8, 2.3, g) * h, 0, -0.25); p[ARMR] = Vector3(lerpf(0.8, 2.3, g) * h, 0, 0.25); p[FOREL].x = 0.5; p[FORER].x = 0.4; p[LEGL].x = 0.6 * h * (1.0 - g); p[LEGR].x = 0.6 * h * (1.0 - g); p[FOOTL].x = -1.1 * h * (1.0 - g); p[FOOTR].x = -1.1 * h * (1.0 - g)
		"mark": p[ARML] = Vector3(1.60 * q, 0, -0.12); p[FOREL].x = 0.1; p[HANDL].x = 0.2; p[SPINE].y = -0.25 * q; p[HEAD].x = 0.05
		"load": p[HEAD].x = -0.40 * q; p[SPINE].x -= 0.12 * q
	return k
# --- удары
func _blow(p: Array[Vector3], k: float, d: float) -> float:
	_ct += d; var u := _ct / _cw; var h := (_ct - _cw) / 0.13; var q := clampf(h, 0.0, 1.0); var r := smoothstep(3.0, 5.6, h); if r >= 0.98: _ct = -1.0; return 12.0
	var z := smoothstep(0.0, 0.8, u) if u < 1.0 else 1.0; k = 34.0 if u < 1.0 else 42.0 if r <= 0.0 else 12.0; var w := 0.0 if u < 1.0 else q
	match sort:
		"hunter": p[ARMR] = Vector3(lerpf(1.2, 1.35, w), lerpf(-0.9 * z, 0.9, w), lerpf(0.9 * z, -0.35, w)); p[FORER] = Vector3(lerpf(0.9, 0.15, w), 0, 0); p[SPINE] = Vector3(-0.20, lerpf(-0.75 * z, 0.70, w), 0); p[HEAD].y = lerpf(0.6 * z, -0.5, w); p[LEGL].x += 0.35 * w; p[ARML] = Vector3(0.5, 0, -0.6); p[HANDR].x = -1.25 * w
		"wraith": var a := ARML if _side > 0.0 else ARMR; var f := FOREL if _side > 0.0 else FORER; var o := ARMR if _side > 0.0 else ARML; p[a] = Vector3(lerpf(2.5 * z, 0.7, w), 0, -_side * lerpf(0.7 * z, -0.55, w)); p[f] = Vector3(lerpf(1.1, 0.15, w), 0, 0); p[o] = Vector3(1.0 * z, 0, _side * 0.5); p[SPINE] = Vector3(lerpf(0.22 * z, -0.50, w), _side * lerpf(0.5 * z, -0.6, w), 0); p[HEAD] = Vector3(0.4, 0, 0.4 * _side)
		"brute": p[ARMR] = Vector3(lerpf(0.3 + 0.6 * z, 1.45, w), 0, lerpf(1.25 * z, -0.45, w)); p[FORER] = Vector3(lerpf(1.0 * z, 0.25, w), 0, 0); p[SPINE] = Vector3(lerpf(0.0, -0.30, w), lerpf(-0.85 * z, 0.85, w), 0); p[HEAD].y = lerpf(0.6 * z, -0.6, w); p[ARML] = Vector3(0.6 * z, 0, -0.5); p[LEGL].x += 0.4 * w
		"ranger": p[SPINE] = Vector3(lerpf(0.10 * z, -0.35, w), lerpf(-0.6 * z, 0.45, w), 0); p[LEGL].x += 0.45 * w; p[FOOTL].x -= 0.2 * w
	return k
const KL := EARL
const KR := EARR
func _hack(p: Array[Vector3], q: float) -> void: var u := smoothstep(0.0, 0.5, q); var v := smoothstep(0.55, 0.72, q); p[ARMR] = Vector3(lerpf(0.5 + 2.2 * u, 0.5, v), 0, 0.0); p[FORER].x = lerpf(0.3 + 0.7 * u, 0.1, v); p[SPINE].x = lerpf(0.12 * u, -0.45, v); p[SPINE].y = lerpf(-0.3 * u, 0.3, v); p[ARML].x = 0.7
var _vp := Vector3(0.27, -0.24, -0.46)
var _vr := Vector3(0.35, 0.12, 0.10)
func _hold(d: float) -> void:   # оружие перед глазами
	if sort != "butcher": _hold2(d); return
	_vm.visible = first_person; var s := sin(_step); var m := clampf(speed / 5.0, 0.0, 1.0); var p := Vector3(0.27 + s * 0.014 * m, -0.24 - absf(cos(_step)) * 0.018 * m + sin(_t * 1.7) * 0.003, -0.46); var r := Vector3(0.45, 0.14, 0.10); var k := 14.0
	if carry: p.y -= 0.10
	if _ct >= 0.0:
		var u := _ct / _cw; k = 30.0
		if u < 1.0: p = Vector3(0.34, 0.02, -0.40); r = Vector3(1.35, -0.25, -0.35)
		else: var h := (_ct - _cw) / 0.13; k = 38.0 if h < 3.0 else 9.0; if h < 3.0: p = Vector3(-0.10, -0.26, -0.58); r = Vector3(-0.55, 0.75, 0.75)
	elif _do in ["smash", "kick"]:
		var q := fposmod(_dt * 1.55, 1.0); k = 26.0; if q < 0.5: p = Vector3(0.32, 0.03, -0.40); r = Vector3(1.3, -0.1, -0.2)
		else: p = Vector3(0.08, -0.24, -0.60); r = Vector3(-0.35, 0.2, 0.2)
	elif _do == "stun": p.y -= 0.22; r.z = 0.5 + sin(_t * 8.0) * 0.1
	elif _do == "dash": p = Vector3(0.36, -0.14, -0.36); r = Vector3(0.9, -0.1, -0.5)
	_vp = _vp.lerp(p, 1.0 - exp(-k * d)); _vr = _vr.lerp(r, 1.0 - exp(-k * d)); _vm.position = _vp; _vm.rotation = _vr
func _hold2(d: float) -> void:   # руки остальных: то же место, свои движения
	_vm.visible = first_person; var s := sin(_step); var m := clampf(speed / 5.0, 0.0, 1.0); var idle := sin(_t * 1.7) * 0.003; var p := Vector3(0.27 + s * 0.014 * m, -0.24 - absf(cos(_step)) * 0.018 * m + idle, -0.46); var r := Vector3(0.45, 0.14, 0.10); var k := 14.0; var u := _ct / _cw if _ct >= 0.0 else -1.0; var h := (_ct - _cw) / 0.13
	match sort:
		"hunter":
			p.y -= 0.02; r = Vector3(0.75, 0.35, 0.25)
			if u >= 0.0 and u < 1.0: p = Vector3(0.44, -0.10, -0.40); r = Vector3(0.5, -0.9, -1.1); k = 30.0
			elif u >= 1.0:
				k = 40.0 if h < 3.0 else 9.0; if h < 3.0: p = Vector3(-0.20, -0.20, -0.56); r = Vector3(0.1, 1.15, -1.2)
			elif _do == "trap": p = Vector3(0.20, -0.42, -0.50); r = Vector3(-0.6, 0.2, 0.1)
			elif _do == "sniff": p = Vector3(0.34, -0.40, -0.42); r = Vector3(0.2, 0.6, 0.5)
		"wraith":
			var fl := sin(_t * 1.3) * 0.012; p = Vector3(0.285, -0.30 + fl, -0.44 - 0.03 * m); r = Vector3(0.35 + 0.05 * sin(_t * 1.1), 0.12, 0.05)
			if u >= 0.0 and u < 1.0: p += Vector3(0.0, 0.17, 0.08); r = Vector3(1.05, 0, -0.35 * _side); k = 30.0
			elif u >= 1.0:
				k = 40.0 if h < 3.0 else 9.0; if h < 3.0: p += Vector3(-0.16 * _side, -0.04, -0.16); r = Vector3(-0.45, 0.35 * _side, 0.55 * _side)
			elif _do == "vanish": p += Vector3(0, 0.10, 0.04); r.x = 1.0
			elif _do == "phantom": p += Vector3(0, 0.08, -0.14); r.x = 0.1
		"brute":
			p = Vector3(0.33 + s * 0.02 * m, -0.33 - absf(cos(_step)) * 0.030 * m + idle, -0.50); r = Vector3(0.10, 0.10, 0.0)
			if u >= 0.0 and u < 1.0: p = Vector3(0.52, -0.22, -0.30); r = Vector3(0.2, -0.6, 0); k = 26.0
			elif u >= 1.0:
				k = 34.0 if h < 3.2 else 8.0; if h < 3.2: p = Vector3(-0.06, -0.20, -0.74); r = Vector3(0.1, 0.8, 0.2)
			elif _do in ["slam", "smash", "kick"]:
				var q := _dt / _dn if _do == "slam" else fposmod(_dt * 1.4, 1.0); var a := 0.70 if _do == "slam" else 0.5; k = 12.0 if q < a else 34.0; p = Vector3(0.26, 0.10, -0.40) if q < a else Vector3(0.10, -0.42, -0.72); r = Vector3(1.1, 0, 0) if q < a else Vector3(-0.6, 0.1, 0)
			elif _do == "wall": p = Vector3(0.24, -0.12, -0.62); r.x = 0.9
		"ranger":
			p = Vector3(0.20 + s * 0.010 * m, -0.23 - absf(cos(_step)) * 0.014 * m + idle, -0.34).lerp(Vector3(0.0, -0.198, -0.22), _aim); r = Vector3(0.03, 0.05, 0.02).lerp(Vector3.ZERO, _aim); k = 16.0
			if u >= 0.0 and u < 1.0: p = Vector3(0.28, -0.18, -0.14); r = Vector3(0.3, 0.7, 0.4); k = 30.0
			elif u >= 1.0:
				k = 40.0 if h < 3.0 else 9.0; if h < 3.0: p = Vector3(0.02, -0.18, -0.62); r = Vector3(0.05, 0.25, 0.2)
			elif _do == "load": p += Vector3(-0.03, -0.09, 0.02 + 0.025 * sin(_t * 11.0)); r = Vector3(0.45, 0.35, 0.35)
			elif _do == "mark": p.y -= 0.12
	if carry: p.y -= 0.12
	if _do == "stun": p.y -= 0.22; r.z = 0.5 + sin(_t * 8.0) * 0.1
	elif sort != "brute" and _do in ["smash", "kick"]: var q := fposmod(_dt * 1.55, 1.0); k = 26.0; p = Vector3(0.32, 0.0, -0.40) if q < 0.5 else Vector3(0.06, -0.24, -0.60); r = Vector3(1.2, -0.1, -0.2) if q < 0.5 else Vector3(-0.35, 0.2, 0.2)
	_vp = _vp.lerp(p, 1.0 - exp(-k * d)); _vr = _vr.lerp(r, 1.0 - exp(-k * d)); _vm.position = _vp; _vm.rotation = _vr
func kick() -> void: _vp += Vector3(0, 0.02, 0.10); _vr.x += 0.16   # отдача
