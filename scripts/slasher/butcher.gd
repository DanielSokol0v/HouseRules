class_name Butcher extends Animal
# Мясник: своя модель и свои движения, а разговаривает с игрой как обычный зверь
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
static var _bn: Array
func _ready() -> void:
	if _bn.is_empty(): _bn = JSON.parse_string(FileAccess.get_file_as_string("res://art/bones_butcher.json"))
	kind = "butcher"; skel = Skeleton3D.new(); add_child(skel); var at: Array[Vector3] = []
	for i in _bn.size():
		var b: Dictionary = _bn[i]; skel.add_bone(b.name); at.append(Vector3(b.at[0], b.at[1], b.at[2])); var par := -1
		if b.parent != null: par = skel.find_bone(b.parent); skel.set_bone_parent(i, par)
		skel.set_bone_rest(i, Transform3D(Basis(), at[i] - (at[par] if par >= 0 else Vector3.ZERO))); _pose.append(Vector3.ZERO)
	skel.reset_bone_poses(); mesh = MeshInstance3D.new(); mesh.mesh = load("res://art/butcher.res"); skel.add_child(mesh); mesh.skeleton = NodePath(".."); var sk := Skin.new()
	for i in _bn.size(): sk.add_bind(i, Transform3D(Basis(), -at[i]))
	mesh.skin = sk; mesh.custom_aabb = AABB(Vector3(-1.2, -0.2, -1.2), Vector3(2.4, 2.8, 2.4)); var m := ShaderMaterial.new(); _coat(m, "plush"); mesh.set_surface_override_material(0, m)
	_eye = StandardMaterial3D.new(); _eye.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _eye.albedo_color = Color(4.0, 1.3, 0.3); mesh.set_surface_override_material(1, _eye)
	var ba := BoneAttachment3D.new(); skel.add_child(ba); ba.bone_name = "handR"; _blade = Kit.kart("c_cleaver"); ba.add_child(_blade); _blade.position = Vector3(-0.012, -0.050, -0.015); _blade.rotation.y = 0.0
	var hb := BoneAttachment3D.new(); skel.add_child(hb); hb.bone_name = "head"; _glow = SpotLight3D.new(); _glow.light_color = Color("ff4a24"); _glow.light_energy = 3.0; _glow.spot_range = 9.0; _glow.spot_angle = 34.0; _glow.light_volumetric_fog_energy = 2.0; _glow.position = Vector3(0, 0.12, -0.20); _glow.rotation.x = -0.10; hb.add_child(_glow)
	_blob = MeshInstance3D.new(); var bq := QuadMesh.new(); bq.size = Vector2(1.3, 1.3); _blob.mesh = bq; _blob.rotation.x = -PI / 2; _blob.position.y = 0.02; _blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _blob.material_override = Gfx.mat("blob"); add_child(_blob)
	_t = randf() * 10.0
	if solo: _blob.visible = false; _glow.visible = false
func view(cam: Camera3D) -> void:   # от первого лица видно руку и тесак
	_vm = Node3D.new(); cam.add_child(_vm); var a := Kit.kart("c_killarm"); _vm.add_child(a); var b := Kit.kart("c_cleaver"); _vm.add_child(b); _vm.scale = Vector3.ONE * 0.62; for o: MeshInstance3D in [a, b]: o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tree_exiting.connect(func() -> void: if is_instance_valid(_vm): _vm.queue_free())
func chop(wind: float) -> void: _ct = 0.0; _cw = maxf(0.05, wind)
func act(d: String, sec: float) -> void: _do = d; _dt = 0.0; _dn = maxf(0.1, sec)
func head_height() -> float: return 1.55
func _process(d: float) -> void:
	_t += d; var p: Array[Vector3] = []; p.resize(20); p.fill(Vector3.ZERO); var off := Vector3.ZERO; var k := 12.0; var mv := clampf(speed / 1.4, 0.0, 1.0); var run := clampf((speed - 2.6) / 2.6, 0.0, 1.0); var br := sin(_t * 1.7)
	# стоит: тяжело дышит, плечи ходят
	p[SPINE] = Vector3(-0.07 + br * 0.025, look.x * 0.25, 0); p[HEAD] = Vector3(look.y * 0.7 - 0.02 - br * 0.02, look.x * 0.7, sin(_t * 0.7) * 0.05); p[ARML] = Vector3(0.06, 0, -0.20 + br * 0.02); p[ARMR] = Vector3(0.10, 0, 0.20 - br * 0.02); p[FOREL] = Vector3(0.30, 0, -0.08); p[FORER] = Vector3(0.28, 0, 0.08); p[KL].z = sin(_t * 2.0) * 0.1; p[KR].z = sin(_t * 2.0 + 1.0) * 0.1
	var sway := 0.0
	if speed > 0.15:
		var L := lerpf(0.72, 1.42, clampf(speed / 5.0, 0.0, 1.0)); var was := _step; _step += d * PI * speed / L; var s := sin(_step); var c := cos(_step); var a := lerpf(0.42, 0.78, run) * mv; k = 20.0; sway = s
		p[LEGL].x = s * a; p[LEGR].x = -s * a; p[FOOTL].x = -(maxf(0.0, c) * lerpf(0.75, 1.35, run) + 0.10) * mv; p[FOOTR].x = -(maxf(0.0, -c) * lerpf(0.75, 1.35, run) + 0.10) * mv; p[TOEL].x = -(p[LEGL].x + p[FOOTL].x) * 0.55; p[TOER].x = -(p[LEGR].x + p[FOOTR].x) * 0.55
		off = Vector3(-s * 0.03 * mv, absf(s) * -0.045 * mv + 0.02, 0); p[HIPS] = Vector3(-0.08 - 0.10 * run, s * 0.14 * mv, c * 0.05 * mv); p[SPINE] += Vector3(-0.10 - 0.14 * run - rage * 0.05, -s * 0.24 * mv, -c * 0.07 * mv); p[HEAD] += Vector3(0.14 + 0.18 * run, s * 0.10, 0)
		p[ARML] = Vector3(-s * a * 0.95, 0, -0.16); p[ARMR] = Vector3(s * a * 0.60 + 0.15, 0, 0.16); p[FOREL].x = 0.45 + 0.55 * run; p[FORER].x = 0.40 + 0.35 * run
		if signf(sin(was)) != signf(s): stepped.emit()
	p[TAIL1].x = maxf(0.0, maxf(p[LEGL].x, p[LEGR].x)) * 0.80 + 0.02 * br - p[HIPS].x * 0.8; p[TAIL2].x = -p[TAIL1].x * 0.35 + 0.06 * sin(_step * 2.0) * mv; p[TAIL1].z = sway * 0.05 * mv
	if in_air: p[LEGL].x = 0.6; p[FOOTL].x = -0.9; p[LEGR].x = -0.1; p[FOOTR].x = -0.6; p[ARML].z = 0.3
	if carry: p[ARML] = Vector3(0.9, 0.5, 0.75); p[FOREL] = Vector3(1.5, 0.3, 0.3); p[SPINE].z = 0.08; p[HEAD].z -= 0.12
	if torch and not carry and _do == "": p[ARML] = Vector3(1.05 + look.y * 0.5, 0, -0.35); p[FOREL].x = 0.35
	if _do != "":
		_dt += d; var u := _dt / _dn; k = 14.0
		match _do:
			"lift", "take": var q := sin(minf(u, 1.0) * PI); off.y -= 0.34 * q; p[LEGL].x = 0.95 * q; p[LEGR].x = 0.95 * q; p[FOOTL].x = -1.45 * q; p[FOOTR].x = -1.45 * q; p[TOEL].x = 0.5 * q; p[TOER].x = 0.5 * q; p[SPINE].x = -0.55 * q; p[ARML] = Vector3(1.5 * q, 0, -0.1); p[FOREL].x = 0.5; p[ARMR].x = 0.9 * q; p[TAIL1].x = 0.75 * q
			"cage": p[ARML] = Vector3(1.6, 0, 0.1 - 0.3 * u); p[SPINE].x = -0.25; p[SPINE].y = 0.5 * sin(u * PI); p[ARMR].x = 0.7
			"smash": var q := fposmod(_dt * 1.55, 1.0); k = 26.0; _hack(p, q)
			"kick": var q := fposmod(_dt * 2.2, 1.0); var f := smoothstep(0.1, 0.45, q) - smoothstep(0.6, 0.95, q); k = 24.0; p[LEGR].x = 1.35 * f; p[FOOTR].x = -1.2 * (1.0 - absf(f * 2.0 - 1.0)) - 0.1; p[SPINE].x = 0.18 * f; p[ARML].z = 0.4 * f
			"peek": p[ARML] = Vector3(1.45, 0, 0.35 * sin(u * PI)); p[SPINE].x = -0.30 * smoothstep(0.2, 0.8, u); p[HEAD].x = 0.1
			"stun": var w := sin(_t * 9.0); p[SPINE] = Vector3(0.12 + 0.08 * w, 0.15 * sin(_t * 5.0), 0.12 * sin(_t * 4.0)); p[HEAD] = Vector3(-0.35, 0.3 * sin(_t * 6.0), 0.3 * sin(_t * 4.4)); p[ARML] = Vector3(2.2, 0.5, 0.3); p[FOREL] = Vector3(1.5, 0.4, 0); p[ARMR].z = -0.3; p[LEGL].x = 0.15; p[LEGR].x = -0.25
			"dash": k = 24.0; p[HIPS].x = -0.30; p[SPINE].x = -0.42; p[HEAD].x = 0.55; p[ARMR] = Vector3(-1.0, 0, -0.35); p[FORER].x = 0.5; p[ARML] = Vector3(1.3, 0, -0.25); p[FOREL].x = 0.7
		if u >= 1.0: _do = ""
	if _ct >= 0.0:
		_ct += d; k = 34.0; var u := _ct / _cw
		if u < 1.0: var q := smoothstep(0.0, 0.8, u); p[ARMR] = Vector3(lerpf(0.4, 2.75, q), 0, -0.15); p[FORER] = Vector3(lerpf(0.3, 1.0, q), 0, 0); p[SPINE] = Vector3(0.14 * q, -0.45 * q, 0); p[ARML] = Vector3(0.9 * q, 0, -0.3); p[HEAD].y = 0.35 * q
		else:
			var h := (_ct - _cw) / 0.13; var q := clampf(h, 0.0, 1.0); var r := smoothstep(3.0, 5.6, h); k = 40.0 if r <= 0.0 else 12.0
			if r < 0.98: p[ARMR] = Vector3(lerpf(2.75, 0.45, q), 0, 0.42 * q); p[FORER] = Vector3(lerpf(1.0, 0.1, q), 0, 0); p[SPINE] = Vector3(-0.46 * q, 0.55 * q, 0); p[ARML] = Vector3(-0.6 * q, 0, -0.4); p[HEAD] = Vector3(0.36 * q, -0.4 * q, 0)
			else: _ct = -1.0
	var e := 1.0 - exp(-k * d)
	for i in 20: _pose[i] = _pose[i].lerp(p[i], e); skel.set_bone_pose_rotation(i, Basis.from_euler(_pose[i]).get_rotation_quaternion())
	_off = _off.lerp(off, e); skel.set_bone_pose_position(HIPS, skel.get_bone_rest(HIPS).origin + _off)
	rage = clampf(rage, 0.0, 1.0); _eye.albedo_color = Color(4.0, 1.3, 0.3) * (0.8 + 1.4 * rage + 0.25 * sin(_t * 7.0)); _glow.light_energy = (1.2 if _vm else 2.6) + 3.5 * rage; _glow.visible = not solo
	_blade.visible = not first_person
	if first_person: skel.set_bone_pose_scale(HEAD, Vector3.ONE * 0.001)
	else: skel.set_bone_pose_scale(HEAD, Vector3.ONE)
	if _vm: _hold(d)
const KL := EARL
const KR := EARR
func _hack(p: Array[Vector3], q: float) -> void: var u := smoothstep(0.0, 0.5, q); var v := smoothstep(0.55, 0.72, q); p[ARMR] = Vector3(lerpf(0.5 + 2.2 * u, 0.5, v), 0, 0.0); p[FORER].x = lerpf(0.3 + 0.7 * u, 0.1, v); p[SPINE].x = lerpf(0.12 * u, -0.45, v); p[SPINE].y = lerpf(-0.3 * u, 0.3, v); p[ARML].x = 0.7
var _vp := Vector3(0.27, -0.24, -0.46)
var _vr := Vector3(0.35, 0.12, 0.10)
func _hold(d: float) -> void:   # тесак перед глазами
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
