class_name GhostGirl extends Node3D
# девушка-призрак со стартовым флагом. Модель art_src/girls.py, кости как у маньяков лагеря
const AURA := {"luna": Color("58e8ff"), "vega": Color("ff6fb0")}
static func born(w: String) -> GhostGirl: var g := GhostGirl.new(); g.who = w; return g
var who := "luna"
var raise := 0.0             # 0 флаг у бедра, 1 над головой
var wave := 0.0              # взмах 0..1
var skel := Skeleton3D.new()
var _b := {}
var _r := {}
var _m: ShaderMaterial
var _f: ShaderMaterial
var _e: ShaderMaterial
var _pole: MeshInstance3D
var _bl := 2.0
var _t := randf() * 9.0
func _ready() -> void:
	var bones: Array = JSON.parse_string(FileAccess.get_file_as_string("res://art/bones_%s.json" % who)); add_child(skel); var at: Array[Vector3] = []; var sk := Skin.new()
	for i in bones.size():
		var b: Dictionary = bones[i]; skel.add_bone(b.name); _b[b.name] = i; _r[b.name] = Vector3.ZERO; at.append(Vector3(b.at[0], b.at[1], b.at[2])); var par: int = skel.find_bone(b.parent) if b.parent != null else -1
		if par >= 0: skel.set_bone_parent(i, par)
		skel.set_bone_rest(i, Transform3D(Basis(), at[i] - (at[par] if par >= 0 else Vector3.ZERO))); sk.add_bind(i, Transform3D(Basis(), -at[i]))
	skel.reset_bone_poses(); skel.set_bone_pose_scale(_b.head, Vector3.ONE * 1.13); skel.set_bone_pose_position(_b.head, skel.get_bone_rest(_b.head).origin - Vector3(0, 0.014, 0)); var mi := MeshInstance3D.new(); mi.mesh = load("res://art/%s.res" % who); skel.add_child(mi); mi.skeleton = NodePath(".."); mi.skin = sk; mi.custom_aabb = AABB(Vector3(-1.5, -0.2, -1.5), Vector3(3, 3.2, 3))
	_m = ShaderMaterial.new(); _m.shader = load("res://shaders/girl.gdshader"); for q: Array in [["tex", ""], ["nrm", "_n"], ["orm", "_m"]]: _m.set_shader_parameter(q[0], load("res://art/skins/%s%s.res" % [who, q[1]]))
	_m.set_shader_parameter("noise", Gfx.noise()); _m.set_shader_parameter("aura", AURA[who]); mi.set_surface_override_material(0, _m)
	var e := ShaderMaterial.new(); e.shader = load("res://shaders/girl_eye.gdshader"); e.set_shader_parameter("iris", Color("28b8e8") if who == "luna" else Color("d83a9a")); mi.set_surface_override_material(1, e); _e = e
	var ba := BoneAttachment3D.new(); skel.add_child(ba); ba.bone_name = "handR"; var h := Node3D.new(); ba.add_child(h); h.position = Vector3(-0.015, -0.058, -0.004); h.rotation = Vector3(-PI / 2, 0, 0)
	var pole := MeshInstance3D.new(); _pole = pole; var cy := CylinderMesh.new(); cy.top_radius = 0.009; cy.bottom_radius = 0.011; cy.height = 0.95; pole.mesh = cy; pole.position.y = 0.33; var pm := StandardMaterial3D.new(); pm.albedo_color = Color("d0a04a"); pm.metallic = 0.8; pm.roughness = 0.3; pole.material_override = pm; h.add_child(pole)
	var fl := MeshInstance3D.new(); var pl := PlaneMesh.new(); pl.size = Vector2(1, 1); pl.subdivide_width = 28; pl.subdivide_depth = 14; fl.mesh = pl; fl.position.y = 0.57; fl.rotation.y = PI; fl.custom_aabb = AABB(Vector3(-0.2, -0.6, -0.4), Vector3(1.1, 1.2, 0.8)); _f = ShaderMaterial.new(); _f.shader = load("res://shaders/flag.gdshader"); _f.set_shader_parameter("aura", AURA[who]); fl.material_override = _f; h.add_child(fl)
func fade(v: float) -> void: _m.set_shader_parameter("show", v); _e.set_shader_parameter("show", v); _f.set_shader_parameter("show", v); _pole.transparency = 1.0 - v
func _process(d: float) -> void:
	_bl -= d; if _bl < -0.14: _bl = randf_range(1.5, 4.5)
	_e.set_shader_parameter("shut", sin(clampf(-_bl / 0.14, 0.0, 1.0) * PI))
	_t += d; var s := sin(_t * 1.6); var e := 1.0 - exp(-9.0 * d); var p := {}
	p.hips = Vector3(0, 0, 0.045 + 0.02 * s); p.spine = Vector3(-0.03 + 0.015 * sin(_t * 2.0), 0.06 * s, -0.075 - 0.02 * s); p.head = Vector3(0.03, -0.10 * s, 0.07 + 0.03 * sin(_t * 0.9))
	p.legL = Vector3(0.05, 0, -0.02 - 0.02 * s); p.legR = Vector3(-0.14, 0.12, -0.09 - 0.02 * s); p.footR = Vector3(0.20, 0, 0); p.footL = Vector3(0.02, 0, 0)
	p.armL = Vector3(-0.20, 0.0, 0.50); p.foreL = Vector3(0.10, 0.0, -1.75)   # рука на поясе
	p.armR = Vector3(0.10, 0, 0.25).lerp(Vector3(-0.15, 0, -2.25), raise) + Vector3(-1.5, 0, 0.6) * sin(wave * PI); p.foreR = Vector3(1.15, 0, 0).lerp(Vector3(0.10, 0, -0.25), raise); p.handR = Vector3(0.1, 0, 0).lerp(Basis(Vector3(-0.8, 0.6, 0), 1.35).get_euler(), raise)   # древко вверх и над головой
	p.knotL = Vector3(0.05 * sin(_t * 1.9), 0, 0.05 * sin(_t * 1.4)); p.knotR = Vector3(0.05 * sin(_t * 1.7 + 1.0), 0, 0.05 * sin(_t * 1.3 + 0.7))
	for n: String in p: _r[n] = (_r[n] as Vector3).lerp(p[n], e); skel.set_bone_pose_rotation(_b[n], Basis.from_euler(_r[n]).get_rotation_quaternion())
	skel.position.y = 0.06 + 0.025 * sin(_t * 1.2)
