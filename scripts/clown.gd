class_name Clown extends Node3D
# Призрак-клоун Хохотун. evil 0 весёлый, 1 страшный (другая модель, Horror).
# pose: float talk laugh bow point_l point_r scare juggle six7. Рот: формы open/close/wide/round, их ведёт речь.
const SHAPES := ["open", "close", "wide", "round"]
var evil := 0.0
var target_evil := 0.0
var talk := 0.0            # громкость речи 0..1
var vow := 0.0             # форма губ: -1 трубочкой (о, у), 1 растянуты (и, э)
var pose := "float"
var show := 1.0
var look_at_pos := Vector3.ZERO
var skel := Skeleton3D.new()
var light: OmniLight3D = null
var horror: Horror = null
var plain := false          # только сам клоун, без страшного облика, света и огоньков
var rage := 0.0            # бросок на жертву
var _b := {}
var _at: Array[Vector3] = []
var _par: Array[int] = []
var _mesh := MeshInstance3D.new()
var _m: Array[ShaderMaterial] = []
var _rot := {}
var _hand := [Vector3(0.36, 0.30, -0.16), Vector3(-0.36, 0.30, -0.16)]
var _w := [0.0, 1.0, 0.5, 0.0]
var _t := randf() * 10.0
var _bl := 2.0
var _balls: Array[MeshInstance3D] = []
var _nums: Array[MeshInstance3D] = []
var _jt := 0.0             # время жонглирования: руки и мячи считаются от одних часов
const JC := 0.66           # рука делает полный круг
const JD := 0.36           # из него столько держит мяч
const JF := JC * 1.5 - JD  # столько мяч летит
static func _palm(s: int, t: float) -> Vector3:   # рука жонглёра: бросает изнутри, ловит снаружи, несёт снизу
	var u := fposmod(t - s * JC * 0.5, JC); var sd := 1.0 if s == 0 else -1.0; var a := Vector3(0.17, 0.43, -0.33); var b := Vector3(0.37, 0.41, -0.29); var e := JC - JD
	if u < e: var q := u / e; q = q * q * (3.0 - 2.0 * q); var p := a.lerp(b, q); p.y += 0.035 * sin(q * PI); return p * Vector3(sd, 1, 1)
	var q := (u - e) / JD; var p := b.lerp(a, q * q * (3.0 - 2.0 * q)); p.y -= 0.115 * sin(q * PI) * (1.0 - 0.35 * q); return p * Vector3(sd, 1, 1)
func _ball(i: int, t: float) -> Vector3:
	var n := floori((t / (JC * 0.5) - i) / 3.0) * 3 + i; var u := t - n * JC * 0.5; var s := posmod(n, 2); var up := Vector3(0, 0.075, -0.045)
	if u >= JF: return _palm(1 - s, t) + up
	var t0 := n * JC * 0.5; var a := _palm(s, t0 + 0.0001 - 0.0002) + up; var b := _palm(1 - s, t0 + JF) + up; var q := u / JF; var p := a.lerp(b, q); p.y += 4.0 * 0.46 * q * (1.0 - q); return p
var _flip := 0.0
var _was := false
var _gest := 0             # жест во время речи и время до следующего
var _gt := 0.0
var _beat := 0.0
var _env := 0.0
var _brow := 0.0
var _last := Vector3.ZERO
var _drag := Vector3.ZERO
var _off := Vector3.ZERO
var _yaw := 0.0
var _wisp: GPUParticles3D

func _ready() -> void:
	add_child(skel); var sk := Skin.new()
	for d: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://art/bones_clown.json")):
		var i := skel.add_bone(d.name); _b[d.name] = i; _at.append(Vector3(d.at[0], d.at[1], d.at[2])); _par.append(-1); _rot[d.name] = Vector3.ZERO
		if d.parent != null: _par[i] = _b[d.parent]; skel.set_bone_parent(i, _par[i])
		skel.set_bone_rest(i, Transform3D(Basis(), _at[i] - (_at[_par[i]] if _par[i] >= 0 else Vector3.ZERO))); sk.add_bind(i, Transform3D(Basis(), -_at[i]))
	skel.reset_bone_poses(); _mesh.mesh = load("res://art/clown.res"); _mesh.layers = 4; _mesh.custom_aabb = AABB(Vector3(-1, -0.7, -0.8), Vector3(2, 2.6, 1.6)); skel.add_child(_mesh); _mesh.skeleton = NodePath(".."); _mesh.skin = sk
	for s in _mesh.mesh.get_surface_count():
		var m := ShaderMaterial.new(); var part: String = _mesh.mesh.surface_get_name(s)
		if part == "body":
			m.shader = load("res://shaders/clown.gdshader")
			for q: Array in [["tex", ""], ["nrm", "_n"], ["orm", "_m"]]: m.set_shader_parameter(q[0], load("res://art/skins/clown%s.res" % q[1]))
		elif part in ["teeth", "tongue"]: m.shader = load("res://shaders/clown_in.gdshader")
		else:
			m.shader = load("res://shaders/clown_eye.gdshader"); m.set_shader_parameter("side", 1.0 if part == "eyeL" else -1.0); m.set_shader_parameter("paint", Color("6a35d9") if part == "eyeL" else Color("14b3ae"))
		_m.append(m); _mesh.set_surface_override_material(s, m)
	if plain: _last = global_position; return
	horror = Horror.new(); add_child(horror); horror.scale = Vector3.ONE * 1.12; horror.position.y = -0.05; horror.visible = false
	light = OmniLight3D.new(); light.position = Vector3(0, 0.7, -0.5); light.omni_range = 7.0; light.light_cull_mask = 3; add_child(light)
	var face := OmniLight3D.new(); face.position = Vector3(0.35, 1.25, -0.95); face.light_color = Color("ffe6c4"); face.light_energy = 1.4; face.omni_range = 2.6; face.light_cull_mask = 4; skel.add_child(face)   # тёплый свет на лицо, чтобы была видна мимика
	for i in 3:
		var b := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.06; sm.height = 0.12; b.mesh = sm
		var bm := StandardMaterial3D.new(); bm.albedo_color = [Color("ff3f5a"), Color("ffd23a"), Color("4fe08a")][i]; bm.roughness = 0.25; bm.emission_enabled = true; bm.emission = bm.albedo_color; bm.emission_energy_multiplier = 0.5
		b.material_override = bm; b.visible = false; b.layers = 4; add_child(b); _balls.append(b)
	for i in 2:
		var b := Kit.kart(["c_lsix", "c_lseven"][i]); b.layers = 4; b.visible = false; add_child(b); _nums.append(b)
	_wisp = Gfx.sparks(34, 1.6, Vector3(0.10, 0.12, 0.10), Vector3(0, -1, 0.3), 0.35, 0.05, Color(0.35, 1.0, 0.62, 0.9) * 1.6); _wisp.position = Vector3(0, 0.0, 0.08); _wisp.local_coords = false; _wisp.preprocess = 0.0; add_child(_wisp)   # след из огоньков
	_last = global_position

var _own: Array = []
var _aura := Color("5dffa0")
func _more(_p: Dictionary) -> void: pass   # наследник добавляет свои позы
func voice(l: Dictionary, t: float) -> void:   # речь: l из lines.json, t секунд от начала
	var x := t / float(l.get("step", 0.05)); var i := int(x); var e: Array = l.env; var s: Array = l.get("shape", [])
	talk = lerpf(e[i], e[mini(i + 1, e.size() - 1)], x - i) if i < e.size() else 0.0
	vow = lerpf(s[i], s[mini(i + 1, s.size() - 1)], x - i) if i < s.size() else 0.0

func _arm(n: String, sd: float, target: Vector3, d: float) -> Basis:   # рука тянется к точке: плечо и локоть считаются сами, ничего не отрывается
	var a: int = _b["arm" + n]; var f: int = _b["fore" + n]; var h: int = _b["hand" + n]; var sp := skel.get_bone_global_pose(_b.spine); var S := sp * (_at[a] - _at[_b.spine]); var u := _at[f] - _at[a]; var v := _at[h] - _at[f]
	var l1 := u.length(); var l2 := v.length(); var to := target - S; var len := clampf(to.length(), absf(l1 - l2) + 0.02, (l1 + l2) * 0.985); var dir := to.normalized(); var x := (l1 * l1 - l2 * l2 + len * len) / (2.0 * len)
	var pole := Vector3(sd * 0.7, -0.8, 0.45); pole = (pole - dir * pole.dot(dir)).normalized(); var E := S + dir * x + pole * sqrt(maxf(0.0, l1 * l1 - x * x)); var H := S + dir * len
	var ga := Basis(Quaternion(u.normalized(), (E - S).normalized())); var gf := Basis(Quaternion(v.normalized(), (H - E).normalized())); var k := 1.0 - exp(-30.0 * d)
	skel.set_bone_pose_rotation(a, skel.get_bone_pose_rotation(a).slerp((sp.basis.inverse() * ga).get_rotation_quaternion(), k)); skel.set_bone_pose_rotation(f, skel.get_bone_pose_rotation(f).slerp((ga.inverse() * gf).get_rotation_quaternion(), k)); return gf

func _process(d: float) -> void:
	_t += d; evil = lerpf(evil, target_evil, 1.0 - exp(-6.0 * d)); d = maxf(d, 0.0001)
	var bad := target_evil > 0.5   # облик меняется рывками, как плохой контакт
	if bad != _was:
		_was = bad; _flip = 0.55
		if show > 0.3 and has_node("/root/Snd"): get_node("/root/Snd").at("zap", self, -4.0, 0.7)
	_flip = maxf(0.0, _flip - d); var scary := bad if _flip <= 0.0 else (fmod(_flip * 11.0, 1.0) < 0.5) != bad
	var to := look_at_pos - global_position; var yaw := 0.0
	if look_at_pos != Vector3.ZERO: yaw = clampf(wrapf(atan2(-to.x, -to.z) - global_rotation.y, -PI, PI), -0.9, 0.9)
	_yaw = lerpf(_yaw, yaw, 1.0 - exp(-5.0 * d))
	if not plain: horror.visible = scary and show > 0.01; skel.visible = not scary; horror.talk = talk; horror.rage = rage; horror.show = show; horror.yaw = _yaw
	if not plain: light.light_color = Color("7dffb0").lerp(Color("ff4a3a"), evil); light.light_energy = 1.5 * show * (1.0 + 0.10 * sin(_t * 9.0) * sin(_t * 5.3))
	for i in 3 if not plain else 0:
		_balls[i].visible = pose == "juggle" and show > 0.5 and not scary and _jt > 0.35; _balls[i].position = _ball(i, _jt) + _off; _balls[i].rotation = Vector3(_jt * 7.0 + i, _jt * 3.0, 0); _balls[i].scale = Vector3.ONE * smoothstep(0.35, 0.6, _jt)
	_jt = _jt + d if pose in ["juggle", "six7"] else 0.0
	for i in _nums.size():
		_nums[i].visible = pose == "six7" and show > 0.5 and not scary and _jt > 0.2; var sd := 1.0 if i == 0 else -1.0; var hop := absf(sin(_jt * 5.2 + i * PI / 2)); _nums[i].position = _hand[i] + _off + Vector3(sd * 0.03, 0.07 + 0.05 * hop, -0.06); _nums[i].rotation = Vector3(0, 0.25 * sin(_jt * 2.6 + i), sd * -0.10 + 0.10 * sin(_jt * 5.2)); _nums[i].scale = Vector3.ONE * smoothstep(0.2, 0.5, _jt) * (1.0 + 0.10 * hop)
	if not plain: _wisp.emitting = show > 0.4 and not scary
	if scary: return
	# речь: ударный слог даёт кивок, вскинутую бровь и новый жест
	var rise := talk - _env; _env = lerpf(_env, talk, 1.0 - exp(-9.0 * d)); _gt -= d
	if rise > 0.35 and _beat < 0.25: _beat = 1.0; _brow = maxf(_brow, randf_range(0.4, 1.0))
	if pose == "talk" and _gt < 0.0 and rise > 0.2: _gest = (_gest + 1 + randi() % 5) % 6; _gt = randf_range(0.8, 1.7)
	_beat *= exp(-7.0 * d); _brow *= exp(-2.4 * d)
	var p := {}; for n: String in _b: p[n] = Vector3.ZERO
	var hl := Vector3(0.37 + 0.02 * sin(_t * 1.3), 0.27 + 0.03 * sin(_t * 1.9), -0.17); var hr := Vector3(-0.37 - 0.02 * sin(_t * 1.5), 0.27 + 0.03 * sin(_t * 1.9 + 1.4), -0.17); var k := 9.0; var off := Vector3(0, sin(_t * 1.7) * 0.04, 0); var happy := 0.15; var mouth := 0.0; var smile := 0.55; var wl := Vector3(0, 0.25, 0.2); var wr := Vector3(0, -0.25, -0.2); var curl := 0.25 + 0.08 * sin(_t * 2.0)
	p.head = Vector3(-0.03 - _beat * 0.10, _yaw * 0.75, sin(_t * 1.1) * 0.05); p.spine = Vector3(0.03 * sin(_t * 1.7), _yaw * 0.25, 0.03 * sin(_t * 0.8))
	match pose:
		"talk":
			var s2 := 0.02 * sin(_t * 5.0) + 0.05 * _beat; k = 11.0; curl = 0.05
			match _gest:
				0: hl = Vector3(0.42, 0.44 + s2, -0.26); hr = Vector3(-0.42, 0.44 + s2, -0.26); wl = Vector3(0.9, 0.3, 0.3); wr = Vector3(0.9, -0.3, -0.3)          # ладони вверх
				1: hr = Vector3(-0.33, 0.74 + s2, -0.24); wr = Vector3(0, 0, -0.9); p.head.z += 0.10                                                  # рука вверх
				2: hl = Vector3(0.10, 0.44 + s2, -0.27); wl = Vector3(0, 1.0, 0); p.head.z -= 0.12; p.head.x += 0.06                                 # к груди
				3: hl = Vector3(0.52, 0.56 + s2, -0.10); hr = Vector3(-0.52, 0.56 + s2, -0.10); wl = Vector3(0.2, 0, 0.5); wr = Vector3(0.2, 0, -0.5); p.spine.x += 0.10   # широко
				4: hl = Vector3(0.26, 0.60 + s2, -0.32); wl = Vector3(0, 0.9, 0.6); p.spine.y += 0.18; p.head.z += 0.06                               # к зрителю
				5: hl = Vector3(0.17, 0.42 + s2, -0.33); hr = Vector3(-0.17, 0.42 - s2, -0.33); curl = 0.7; wl = Vector3(0, 0.6, 0); wr = Vector3(0, -0.6, 0); p.spine.x -= 0.08; p.head.x += 0.10   # заговорщик
			p.head.z += 0.05 * sin(_t * 2.3)
		"laugh":
			var j := absf(sin(_t * 11.0)); off.y += j * 0.045; p.spine.x = 0.12 - 0.10 * j; p.head.x = 0.22 + 0.08 * j; p.head.z += 0.08 * sin(_t * 2.7); hl = Vector3(0.13, 0.34 + 0.02 * j, -0.24); hr = Vector3(-0.13, 0.31 - 0.02 * j, -0.25); wl = Vector3(0, 0.9, 0); wr = Vector3(0, -0.9, 0); k = 16.0; happy = 0.95; mouth = 0.62 + 0.30 * j; smile = 1.0; _brow = 0.7
		"bow": p.spine.x = -0.55; p.head.x = -0.10; hl = Vector3(0.12, 0.25, -0.26); hr = Vector3(-0.50, 0.52, 0.02); wl = Vector3(0, 0.9, 0); happy = 0.7; smile = 0.8
		"point_l": hl = Vector3(0.62, 0.62, -0.14); wl = Vector3.ZERO; curl = 0.0; p.spine.y += 0.22; p.head.z -= 0.06
		"point_r": hr = Vector3(-0.62, 0.62, -0.14); wr = Vector3.ZERO; curl = 0.0; p.spine.y -= 0.22; p.head.z += 0.06
		"scare": hl = Vector3(0.36, 0.78, -0.28); hr = Vector3(-0.36, 0.78, -0.28); wl = Vector3(0, 0, 0.9); wr = Vector3(0, 0, -0.9); mouth = 0.9; smile = 0.2; _brow = 1.0
		"juggle": hl = _palm(0, _jt); hr = _palm(1, _jt); k = 40.0; curl = 0.12; wl = Vector3(1.15, 0, 0.15); wr = Vector3(1.15, 0, -0.15); p.head.x += 0.20 + 0.03 * sin(_jt * TAU / JC * 2.0); p.head.y = 0.10 * sin(_jt * TAU / JC); p.spine.z += 0.03 * sin(_jt * TAU / JC); off.y += 0.012 * sin(_jt * TAU / JC * 2.0); happy = 0.4; smile = 0.9
		"six7": var w7 := sin(_jt * 5.2); hl = Vector3(0.36, 0.44 + 0.13 * w7, -0.31); hr = Vector3(-0.36, 0.44 - 0.13 * w7, -0.31); k = 24.0; curl = 0.05; wl = Vector3(1.2, 0, 0.1); wr = Vector3(1.2, 0, -0.1); p.head.z = 0.16 * w7; p.spine.z += 0.07 * w7; off.y += 0.02 * absf(w7); happy = 0.8; smile = 1.0; _brow = maxf(_brow, 0.5)
	_more(p); if _own.size(): hl = _own[0]; hr = _own[1]; wl = _own[2]; wr = _own[3]; curl = _own[4]; k = _own[5]; off = _own[6]; happy = _own[7]; mouth = _own[8]; smile = 0.8
	# колпак, волосы и хвост отстают от движения
	var v := (global_position - _last) / d; _last = global_position; if v.length() > 12.0: v = Vector3.ZERO
	_drag = _drag.lerp(global_basis.orthonormalized().inverse() * v, 1.0 - exp(-4.0 * d)); var lag := _drag.limit_length(3.0)
	p.hat.z = sin(_t * 1.9) * 0.05 + lag.x * 0.06; p.hat2 = Vector3(lag.z * 0.10, 0, sin(_t * 1.9 - 0.8) * 0.12 + lag.x * 0.12 + (0.14 * sin(_t * 22.0) if pose == "laugh" else 0.0))
	p.hairL.z = -0.03 + 0.03 * sin(_t * 2.6) - _beat * 0.05; p.hairR.z = 0.03 - 0.03 * sin(_t * 2.6 + 0.6) + _beat * 0.05
	for q: Array in [["tail1", 0.0, 0.10], ["tail2", 0.9, 0.20], ["tail3", 1.8, 0.34]]: p[q[0]] = Vector3(sin(_t * 2.1 - q[1]) * q[2] - lag.z * q[2] * 0.9, 0, sin(_t * 1.6 - q[1]) * q[2] - lag.x * q[2] * 0.9)
	p.finL.z = curl; p.finR.z = -curl; var e := 1.0 - exp(-k * d)
	for n: String in ["hips", "spine", "head", "hat", "hat2", "hairL", "hairR", "tail1", "tail2", "tail3", "finL", "finR"]: _rot[n] = _rot[n].lerp(p[n], e); skel.set_bone_pose_rotation(_b[n], Basis.from_euler(_rot[n]).get_rotation_quaternion())
	_hand[0] = _hand[0].lerp(hl, e); _hand[1] = _hand[1].lerp(hr, e); _arm("L", 1.0, _hand[0], d); _arm("R", -1.0, _hand[1], d)
	_rot.handL = _rot.handL.lerp(wl, e); _rot.handR = _rot.handR.lerp(wr, e); skel.set_bone_pose_rotation(_b.handL, Basis.from_euler(_rot.handL).get_rotation_quaternion()); skel.set_bone_pose_rotation(_b.handR, Basis.from_euler(_rot.handR).get_rotation_quaternion())
	for q: Array in [["browL", 1.0], ["browR", -1.0]]:
		var i: int = _b[q[0]]; skel.set_bone_pose_position(i, skel.get_bone_rest(i).origin + Vector3(0, 0.022 * _brow - 0.006 * happy, 0.004 * _brow)); skel.set_bone_pose_rotation(i, Quaternion(Vector3(0, 0, 1), q[1] * (0.10 * _brow + (0.16 * sin(_t * 0.7) if pose == "talk" else 0.0))))
	_off = _off.lerp(off, 1.0 - exp(-14.0 * d)); skel.position = _off
	# рот: сомкнут в улыбке, открывается от громкости, губы вытягиваются или растягиваются по звуку
	mouth = maxf(mouth, clampf(talk * 1.05, 0.0, 1.0)); var sp := clampf(talk * 3.0, 0.0, 1.0); var want := [clampf((mouth - 0.30) / 0.70, 0, 1), clampf(1.0 - mouth / 0.30, 0, 1), lerpf(smile, maxf(vow, 0.0) * 0.8 + 0.15, sp), clampf(-vow, 0, 1) * sp * 0.9]
	for i in 4: _w[i] = lerpf(_w[i], want[i], 1.0 - exp(-(26.0 if i < 2 else 15.0) * d)); _mesh.set_blend_shape_value(_mesh.find_blend_shape_by_name(SHAPES[i]), _w[i])
	_bl -= d
	if _bl < -0.12: _bl = randf_range(1.2, 3.8)
	for m in _m:
		m.set_shader_parameter("show", show); m.set_shader_parameter("aura", _aura.lerp(Color("ff3a4a"), evil)); m.set_shader_parameter("blink", 1.0 if _bl < 0.0 else 0.0); m.set_shader_parameter("happy", happy); m.set_shader_parameter("wide", _brow)
		m.set_shader_parameter("look", Vector2(-(yaw - _yaw * 0.6) * 0.9 if pose != "juggle" else 0.35 * sin(_jt * TAU / JC), 0.12 if pose != "juggle" else -0.55))
