class_name Horror extends Node3D
# страшный облик клоуна: дёргается, тянет шею, челюсть отвисает от голоса. rage 0..1: бросок
var talk := 0.0
var rage := 0.0
var show := 1.0
var yaw := 0.0
var skel := Skeleton3D.new()
var _p: Array[Vector3] = []
var _t := 0.0
var _tw := Vector3.ZERO
var _tn := 0.6
var _m: Array[ShaderMaterial] = []
var _jaw := 0.3
var hair: Hair

func _ready() -> void:
	var bones: Array = JSON.parse_string(FileAccess.get_file_as_string("res://art/bones_horror.json")); add_child(skel); var at: Array[Vector3] = []; var sk := Skin.new()
	for i in bones.size():
		var b: Dictionary = bones[i]; skel.add_bone(b.name); at.append(Vector3(b.at[0], b.at[1], b.at[2])); var par := -1
		if b.parent != null:
			par = skel.find_bone(b.parent)
			skel.set_bone_parent(i, par)
		skel.set_bone_rest(i, Transform3D(Basis(), at[i] - (at[par] if par >= 0 else Vector3.ZERO))); sk.add_bind(i, Transform3D(Basis(), -at[i])); _p.append(Vector3.ZERO)
	skel.reset_bone_poses()
	var mi := MeshInstance3D.new(); mi.mesh = load("res://art/horror.res"); mi.layers = 4; mi.custom_aabb = AABB(Vector3(-1.2, -0.6, -1.2), Vector3(2.4, 2.6, 2.0)); skel.add_child(mi); mi.skeleton = NodePath(".."); mi.skin = sk
	for s in mi.mesh.get_surface_count():
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/horror.gdshader" if s == 0 else "res://shaders/horror_eye.gdshader"); mi.set_surface_override_material(s, m); _m.append(m)
	var l := OmniLight3D.new(); l.position = Vector3(0.10, 0.45, -0.75); l.light_color = Color("ffc09a"); l.light_energy = 0.95; l.omni_range = 3.2; l.light_cull_mask = 4; add_child(l)   # снизу, как фонарик под лицом
	var gd: Array[PackedVector3Array] = []; var g := RandomNumberGenerator.new(); g.seed = 31
	for sd: float in [1.0, -1.0]:   # клочья от висков к затылку: торчат в стороны и вверх, местами вырваны, лицо открыто
		for i in 21:
			var u := (i % 7) / 6.0; var row := i / 7; if (i + (1 if sd > 0.0 else 3)) % 8 == 0: continue
			var a := lerpf(0.02, 1.50, u) + g.randf_range(-0.07, 0.07); var y: float = [0.165, 0.255, 0.085][row] + g.randf_range(-0.02, 0.02); var k := sqrt(maxf(0.1, 1.0 - pow((y - 0.19) / 0.235, 2.0))); var n := Vector3(sd * cos(a), 0.0, sin(a)); var o := Vector3(n.x * 0.172 * k, y, -0.01 + n.z * 0.186 * k)
			var L: float = g.randf_range(0.20, 0.34) * [1.0, 1.1, 0.8][row] * (1.0 - 0.25 * u); var dir := (n + Vector3(0, [0.25, 0.75, -0.25][row] + g.randf_range(-0.25, 0.3), 0.18) + Vector3(g.randf_range(-0.25, 0.25), 0, g.randf_range(-0.1, 0.3))).normalized(); var c := PackedVector3Array(); var p := o; var bend := g.randf_range(-0.16, 0.05)
			for q in Hair.N: c.append(p); dir = (dir + Vector3(0, bend, 0) + Vector3(g.randf_range(-0.16, 0.16), 0, g.randf_range(-0.10, 0.18))).normalized(); p += dir * L / (Hair.N - 1)
			gd.append(c)
	hair = Hair.new(); hair.layers = 4; hair.stiff = 9.0; add_child(hair); hair.setup(gd, 4 if Gfx.high else 3, true)

func _process(d: float) -> void:
	_t += d; _tn -= d
	if _tn < 0.0: _tn = randf_range(0.08, 0.9); _tw = Vector3(randf_range(-0.15, 0.2), randf_range(-0.25, 0.25), randf_range(-0.55, 0.55)) if randf() < 0.6 else Vector3.ZERO   # судорога головы
	var p: Array[Vector3] = []; p.resize(16); p.fill(Vector3.ZERO); var br := sin(_t * 2.3)
	p[1] = Vector3(-0.28 - 0.25 * rage, yaw * 0.3, 0.05 * sin(_t * 0.9)); p[2] = Vector3(-0.30 - 0.2 * rage + 0.04 * br, yaw * 0.2, -_tw.z * 0.4); p[3] = Vector3(0.42 + 0.62 * rage, yaw * 0.5, 0.0) + _tw
	_jaw = lerpf(_jaw, clampf(0.10 + talk * 0.55 + rage * 0.75, 0.0, 0.85), 1.0 - exp(-22.0 * d)); p[4].x = -_jaw + 0.22
	p[5].z = 0.08 * sin(_t * 1.9) - _tw.z * 0.4; p[6].z = 0.06 * sin(_t * 2.1); p[7].z = -0.06 * sin(_t * 2.4)
	var up := lerpf(0.55, 0.25, rage)
	for q in 2:
		var s := 1.0 if q == 0 else -1.0; var o := q * 1.9; var a := 8 + q * 3
		p[a] = Vector3(0.0, s * (0.55 + 0.05 * rage), s * (up + 0.05 * sin(_t * 1.7 + o))); p[a + 1] = Vector3(0.35, s * (0.55 - 0.15 * rage), s * (0.95 + 0.06 * sin(_t * 2.3 + o))); p[a + 2] = Vector3(0.5 - 0.6 * rage, 0.0, s * (1.15 + 0.12 * sin(_t * 3.1 + o)))
	p[14] = Vector3(sin(_t * 2.6) * 0.15, 0, sin(_t * 1.9) * 0.15); p[15] = Vector3(sin(_t * 2.6 - 1.0) * 0.35 + 0.2, 0, sin(_t * 1.9 - 1.0) * 0.3)
	var e := 1.0 - exp(-(26.0) * d)
	for i in 16: _p[i] = _p[i].lerp(p[i], e if i in [3, 5] else e * 0.45); skel.set_bone_pose_rotation(i, Basis.from_euler(_p[i]).get_rotation_quaternion())
	skel.set_bone_pose_scale(2, Vector3(1, 1.0 + 0.22 * rage, 1)); skel.position = Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.006 * (0.4 + rage) + Vector3(0, 0.03 * br, 0)
	hair.head = skel.transform * skel.get_bone_global_pose(3); hair.fade(show); hair.gust = 0.25 + rage * 0.6
	_m[0].set_shader_parameter("show", show); var burn := (0.0 if fmod(_t, 3.1) < 0.09 else 1.0) * show; _m[1].set_shader_parameter("burn", burn); _m[2].set_shader_parameter("burn", burn)
