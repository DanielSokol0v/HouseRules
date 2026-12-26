class_name Clown extends Node3D
# Призрак-клоун. evil 0 весёлый, 1 страшный; pose: float talk laugh bow point_l point_r scare juggle
var evil := 0.0
var target_evil := 0.0
var talk := 0.0
var pose := "float"
var show := 1.0
var look_at_pos := Vector3.ZERO
var skel: Skeleton3D
var light: OmniLight3D
var _m: Array[ShaderMaterial] = []
var _mouth: ShaderMaterial
var _p: Array[Vector3] = []
var _t := 0.0
var _bl := 2.0
var _hand := [Vector3.ZERO, Vector3.ZERO]
var _balls: Array[MeshInstance3D] = []
var _rest: Array[Vector3] = []
var horror := Horror.new()
var rage := 0.0            # бросок на жертву
var _flip := 0.0
var _was := false

func _ready() -> void:
	var bones: Array = JSON.parse_string(FileAccess.get_file_as_string("res://art/bones_clown.json")); skel = Skeleton3D.new(); add_child(skel); var at: Array[Vector3] = []
	for i in bones.size():
		var b: Dictionary = bones[i]; skel.add_bone(b.name); at.append(Vector3(b.at[0], b.at[1], b.at[2])); var par := -1
		if b.parent != null: par = skel.find_bone(b.parent); skel.set_bone_parent(i, par)
		_rest.append(at[i] - (at[par] if par >= 0 else Vector3.ZERO)); skel.set_bone_rest(i, Transform3D(Basis(), _rest[i])); _p.append(Vector3.ZERO)
	skel.reset_bone_poses()
	var mi := MeshInstance3D.new()
	mi.mesh = load("res://art/clown.res")
	skel.add_child(mi)
	mi.skeleton = NodePath("..")
	var sk := Skin.new()
	mi.layers = 4
	mi.custom_aabb = AABB(Vector3(-1, -0.6, -0.8), Vector3(2, 2.4, 1.6))
	for i in bones.size(): sk.add_bind(i, Transform3D(Basis(), -at[i]))
	mi.skin = sk
	for s in mi.mesh.get_surface_count():
		var m := ShaderMaterial.new(); var part: String = mi.mesh.surface_get_name(s)
		m.shader = load("res://shaders/ghost.gdshader" if part == "body" else "res://shaders/clown_mouth.gdshader" if part == "mouth" else "res://shaders/clown_eye.gdshader")
		if part == "mouth": _mouth = m
		if part == "eyeR": m.set_shader_parameter("side", -1.0)
		if part == "eyeL": m.set_shader_parameter("paint", Color("7a3fd0"))
		elif part == "eyeR": m.set_shader_parameter("paint", Color("f0a92c"))
		_m.append(m); mi.set_surface_override_material(s, m)
	add_child(horror); horror.scale = Vector3.ONE * 1.12; horror.position.y = -0.05; horror.visible = false
	light = OmniLight3D.new(); light.position = Vector3(0, 0.7, -0.5); light.omni_range = 7.0; light.light_energy = 1.6; light.light_cull_mask = 3; light.light_color = Color("6dffa0"); add_child(light)
	for i in 3:
		var b := MeshInstance3D.new()
		b.mesh = SphereMesh.new()
		b.mesh.radius = 0.06
		b.mesh.height = 0.12
		var bm := StandardMaterial3D.new()
		bm.albedo_color = [Color("ff3f5a"), Color("ffd23a"), Color("4fe08a")][i]
		bm.emission_enabled = true
		bm.emission = bm.albedo_color
		bm.emission_energy_multiplier = 0.8
		b.material_override = bm
		b.visible = false
		add_child(b)
		_balls.append(b)

func _process(d: float) -> void:
	_t += d
	evil = lerpf(evil, target_evil, 1.0 - exp(-6.0 * d))
	var p: Array[Vector3] = []
	p.resize(16)
	p.fill(Vector3.ZERO)
	var hl := Vector3.ZERO
	var hr := Vector3.ZERO
	var s := sin(_t * 1.7)
	var k := 9.0
	var off := Vector3(0, s * 0.045, 0)
	var to := look_at_pos - global_position; var yaw := 0.0
	if look_at_pos != Vector3.ZERO: yaw = clampf(wrapf(atan2(-to.x, -to.z) - global_rotation.y, -PI, PI), -0.9, 0.9)
	p[2] = Vector3(-0.05, yaw * 0.7, sin(_t * 1.1) * 0.05)
	p[1].y = yaw * 0.25
	p[14] = Vector3(sin(_t * 2.2) * 0.18, 0, sin(_t * 1.6) * 0.15)
	p[15] = Vector3(sin(_t * 2.2 - 1.0) * 0.4 + 0.2, 0, sin(_t * 1.6 - 1.0) * 0.35)
	p[5].z = sin(_t * 1.9) * 0.06
	hl = Vector3(0.02, sin(_t * 1.9) * 0.03, 0); hr = Vector3(-0.02, sin(_t * 1.9 + 1.4) * 0.03, 0)
	match pose:
		"talk":
			hl = Vector3(-0.04, 0.10 + 0.07 * sin(_t * 3.7), -0.16)
			hr = Vector3(0.04, 0.10 + 0.07 * sin(_t * 3.1 + 2.0), -0.16)
			p[7].z = 0.5 + 0.3 * sin(_t * 3.7)
			p[9].z = -0.5 - 0.3 * sin(_t * 3.1 + 2.0)
			p[2].z += 0.10 * sin(_t * 2.3)
		"laugh": var j := absf(sin(_t * 11.0)); off.y += j * 0.05; p[1].x = 0.18; p[2].x = 0.30 + 0.10 * j; hl = Vector3(-0.12, 0.02, -0.14); hr = Vector3(0.12, 0.02, -0.14); k = 16.0
		"bow": p[1].x = -0.75; p[2].x = -0.35; hl = Vector3(-0.30, 0.0, -0.20); hr = Vector3(-0.10, 0.18, 0.05)
		"point_l": hl = Vector3(0.24, 0.20, -0.06); p[7].z = 0.25; p[1].y += 0.25
		"point_r": hr = Vector3(-0.24, 0.20, -0.06); p[9].z = -0.25; p[1].y -= 0.25
		"scare":
			hl = Vector3(0.02, 0.42, -0.30)
			hr = Vector3(-0.02, 0.42, -0.30)
			p[7] = Vector3(0.9, 0.3, 0.9)
			p[9] = Vector3(0.9, -0.3, -0.9)
			p[1].x = -0.22
			p[2].x = 0.05
			off += Vector3(sin(_t * 45.0) * 0.008, 0, -0.08)
			k = 20.0
		"juggle": hl = Vector3(-0.06, 0.03 + 0.06 * sin(_t * 9.0), -0.18); hr = Vector3(0.06, 0.03 - 0.06 * sin(_t * 9.0), -0.18); p[7].x = 0.9; p[9].x = 0.9
	for i in 3:
		_balls[i].visible = pose == "juggle" and show > 0.5
		var u := fposmod(_t * 0.85 + i / 3.0, 1.0)
		var sd := 1.0 if int(floor(_t * 0.85 + i / 3.0)) % 2 == 0 else -1.0
		_balls[i].position = Vector3(lerpf(-0.38, 0.38, u) * sd, 0.50 + 4.0 * u * (1.0 - u) * 0.75, -0.26)
	var e := 1.0 - exp(-k * d)
	for i in 16: _p[i] = _p[i].lerp(p[i], e); skel.set_bone_pose_rotation(i, Basis.from_euler(_p[i]).get_rotation_quaternion())
	_hand[0] = _hand[0].lerp(hl, e)
	_hand[1] = _hand[1].lerp(hr, e)
	skel.set_bone_pose_position(7, _rest[7] + _hand[0])
	skel.set_bone_pose_position(9, _rest[9] + _hand[1])
	skel.position = skel.position.lerp(off, 1.0 - exp(-14.0 * d))
	skel.set_bone_pose_scale(2, Vector3.ONE * (1.0 + 0.10 * evil))
	_bl -= d
	if _bl < -0.12: _bl = randf_range(1.5, 4.0)
	for m in _m:
		m.set_shader_parameter("show", show)
		m.set_shader_parameter("evil", evil)
		m.set_shader_parameter("blink", 1.0 if _bl < 0.0 else 0.0)
		m.set_shader_parameter("look", Vector2(-yaw * 0.6, 0.1))
		m.set_shader_parameter("aura", Color("4dff8f").lerp(Color("ff3a4a"), evil))
	_mouth.set_shader_parameter("open", lerpf(0.12, 1.0, clampf(talk + (0.7 if pose == "laugh" else 0.55 if pose == "scare" else 0.0), 0, 1)))
	light.light_color = Color("6dffa0").lerp(Color("ff4a3a"), evil)
	light.light_energy = 1.6 * show
	var bad := target_evil > 0.5   # облик меняется рывками, как плохой контакт
	if bad != _was:
		_was = bad; _flip = 0.55
		if show > 0.3 and has_node("/root/Snd"): get_node("/root/Snd").at("zap", self, -4.0, 0.7)
	_flip = maxf(0.0, _flip - d)
	var scary := bad if _flip <= 0.0 else (fmod(_flip * 11.0, 1.0) < 0.5) != bad
	horror.visible = scary and show > 0.01; skel.visible = not scary; horror.talk = talk; horror.rage = rage; horror.show = show; horror.yaw = yaw
