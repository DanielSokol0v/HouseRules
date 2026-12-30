class_name GhostGirl extends Node3D
# девушка-призрак со стартовым флагом. Модель art_src/girls.py, кости как у маньяков лагеря
const AURA := {"luna": Color("58e8ff"), "vega": Color("ff6fb0")}
const IRIS := {"luna": Color("28b8f0"), "vega": Color("e83a9a")}
const TIPS := {"luna": Color("d4f6ff"), "vega": Color("ffb070")}
static func born(w: String) -> GhostGirl: var g := GhostGirl.new(); g.who = w; return g
var who := "luna"
var raise := 0.0             # 0 флаг у бедра, 1 над головой
var wave := 0.0              # взмах 0..1
var skel := Skeleton3D.new()
var _b := {}
var _r := {}                 # поворот каждой кости сейчас
var _at := {}                # где суставы в покое
var _arm := []               # правая рука: флаг у бедра, над головой, взмах вперёд
var _hip := {}               # левая рука на поясе
var _m: ShaderMaterial
var _f: ShaderMaterial
var _e: ShaderMaterial
var _tr: ShaderMaterial
var _h: ShaderMaterial
var _pole: MeshInstance3D
var _bl := 2.0
var _t := randf() * 9.0
var _lt := 0.0               # взгляд: когда перевести, куда, где сейчас
var _lk := Vector2.ZERO
var _ln := Vector2.ZERO
func _ready() -> void:
	var bones: Array = JSON.parse_string(FileAccess.get_file_as_string("res://art/bones_%s.json" % who)); add_child(skel); var at: Array[Vector3] = []; var sk := Skin.new()
	for i in bones.size():
		var b: Dictionary = bones[i]; skel.add_bone(b.name); _b[b.name] = i; _r[b.name] = Quaternion.IDENTITY; at.append(Vector3(b.at[0], b.at[1], b.at[2])); _at[b.name] = at[i]; var par: int = skel.find_bone(b.parent) if b.parent != null else -1
		if par >= 0: skel.set_bone_parent(i, par)
		skel.set_bone_rest(i, Transform3D(Basis(), at[i] - (at[par] if par >= 0 else Vector3.ZERO))); sk.add_bind(i, Transform3D(Basis(), -at[i]))
	skel.reset_bone_poses(); var mi := MeshInstance3D.new(); mi.mesh = load("res://art/%s.res" % who); skel.add_child(mi); mi.skeleton = NodePath(".."); mi.skin = sk; mi.custom_aabb = AABB(Vector3(-1.5, -0.2, -1.5), Vector3(3, 3.2, 3))
	_m = ShaderMaterial.new(); _m.shader = load("res://shaders/girl.gdshader"); for q: Array in [["tex", ""], ["nrm", "_n"], ["orm", "_m"]]: _m.set_shader_parameter(q[0], load("res://art/skins/%s%s.res" % [who, q[1]]))
	_m.set_shader_parameter("noise", Gfx.noise()); _m.set_shader_parameter("aura", AURA[who]); _tr = _m.duplicate(); _tr.set_shader_parameter("trim", true)
	_e = ShaderMaterial.new(); _e.shader = load("res://shaders/girl_eye.gdshader"); _e.set_shader_parameter("iris", IRIS[who])
	_h = ShaderMaterial.new(); _h.shader = load("res://shaders/girl_hair.gdshader"); _h.set_shader_parameter("noise", Gfx.noise()); _h.set_shader_parameter("aura", AURA[who]); _h.set_shader_parameter("tips", TIPS[who])
	for i in 4: mi.set_surface_override_material(i, [_m, _e, _tr, _h][i])   # тело, глаза, украшения, волосы
	_hip = _reach("L", Vector3(0.168, 1.050, 0.010), Vector3(0.8, 0.0, 0.75), Vector3(-0.22, -0.42, -0.88), Vector3(0, 0.9, -0.42))
	_arm = [_reach("R", Vector3(-0.315, 1.085, -0.150), Vector3(-0.6, -0.6, 0.8), Vector3(-0.25, 0.10, -0.96), Vector3(-0.30, 0.94, 0.18)), _reach("R", Vector3(-0.285, 1.805, -0.050), Vector3(-1, -0.2, -0.2), Vector3(-0.50, 0.25, -0.83), Vector3(-0.16, 0.97, 0.18)), _reach("R", Vector3(-0.420, 1.330, -0.330), Vector3(-0.7, -0.7, 0.3), Vector3(-0.20, -0.75, -0.50), Vector3(-0.75, 0.40, -0.55))]
	var df: Vector3 = (_at.handR - _at.foreR).normalized(); var ba := BoneAttachment3D.new(); skel.add_child(ba); ba.bone_name = "handR"; var h := Node3D.new(); ba.add_child(h); h.position = df * 0.080 + Vector3(0.0265, -0.009, -0.002); h.quaternion = Quaternion(Vector3.UP, (Vector3.FORWARD - df * df.dot(Vector3.FORWARD)).normalized())
	var pole := MeshInstance3D.new(); _pole = pole; var cy := CylinderMesh.new(); cy.top_radius = 0.009; cy.bottom_radius = 0.011; cy.height = 0.95; pole.mesh = cy; pole.position.y = 0.33; var pm := StandardMaterial3D.new(); pm.albedo_color = Color("d0a04a"); pm.metallic = 0.8; pm.roughness = 0.3; pole.material_override = pm; h.add_child(pole)
	var fl := MeshInstance3D.new(); var pl := PlaneMesh.new(); pl.size = Vector2(1, 1); pl.subdivide_width = 28; pl.subdivide_depth = 14; fl.mesh = pl; fl.position.y = 0.57; fl.rotation.y = PI; fl.custom_aabb = AABB(Vector3(-0.2, -0.6, -0.4), Vector3(1.1, 1.2, 0.8)); _f = ShaderMaterial.new(); _f.shader = load("res://shaders/flag.gdshader"); _f.set_shader_parameter("aura", AURA[who]); fl.material_override = _f; h.add_child(fl)
func fade(v: float) -> void:
	for m: ShaderMaterial in [_m, _e, _tr, _h, _f]: m.set_shader_parameter("show", v)
	_pole.transparency = 1.0 - v
func _process(d: float) -> void:
	_bl -= d; if _bl < -0.14: _bl = randf_range(1.5, 4.5)
	_e.set_shader_parameter("shut", sin(clampf(-_bl / 0.14, 0.0, 1.0) * PI))
	_t += d; var s := sin(_t * 1.6); var e := 1.0 - exp(-9.0 * d); var p := {}
	p.hips = Vector3(0, -0.10, 0.075 + 0.018 * s); p.spine = Vector3(-0.035 + 0.012 * sin(_t * 2.0), 0.10 + 0.05 * s, -0.125 - 0.025 * s); p.head = Vector3(0.03 + 0.02 * sin(_t * 0.7), -0.06 - 0.12 * sin(_t * 0.55), 0.075 + 0.03 * sin(_t * 0.9))   # вес на левой ноге, правая согнута и отставлена
	p.legL = Vector3(0.0, 0.05, -0.060 - 0.018 * s); p.footL = Vector3(-0.02, 0, 0); p.legR = Vector3(0.26, 0.34, -0.190 - 0.018 * s); p.footR = Vector3(-0.36, 0, 0.02); p.toeR = Vector3(0.12, 0, 0.08)
	p.knotL = Vector3(0.05 * sin(_t * 1.9), 0, 0.05 * sin(_t * 1.4)); p.knotR = Vector3(0.06 * sin(_t * 1.9 - 0.8), 0, 0.06 * sin(_t * 1.4 - 0.8))
	for n: String in p: p[n] = Quaternion.from_euler(p[n])
	for n: String in ["arm", "fore", "hand"]: p[n + "L"] = _hip[n]; p[n + "R"] = (_arm[0][n] as Quaternion).slerp(_arm[1][n], raise).slerp(_arm[2][n], sin(wave * PI))
	p.armR *= Quaternion(Vector3.FORWARD, 0.03 * sin(_t * 1.3))
	for n: String in p: _r[n] = (_r[n] as Quaternion).slerp(p[n], e); skel.set_bone_pose_rotation(_b[n], _r[n])
	skel.position.y = 0.03 + 0.012 * sin(_t * 1.2)
	if _t > _lt: _lt = _t + randf_range(0.7, 2.6); _lk = Vector2(randf_range(-0.12, 0.12), randf_range(-0.05, 0.05)) * float(randf() < 0.6)
	_ln = _ln.lerp(_lk, 1.0 - exp(-22.0 * d)); _e.set_shader_parameter("look", _ln)
func _reach(sd: String, to: Vector3, out: Vector3, dir: Vector3, thumb: Vector3) -> Dictionary:   # повороты плеча, локтя и кисти: запястье в точке to, локоть смотрит в out, пальцы вдоль dir, большой палец к thumb
	var a: Vector3 = _at["arm" + sd]; var u: Vector3 = _at["fore" + sd] - a; var l: Vector3 = _at["hand" + sd] - _at["fore" + sd]; var v := to - a; var c := clampf(v.length(), 0.05, (u.length() + l.length()) * 0.995); v = v.normalized(); out = (out - v * out.dot(v)).normalized()
	var k := (u.length_squared() + c * c - l.length_squared()) / (2.0 * c); var el := v * k + out * sqrt(maxf(0.0, u.length_squared() - k * k)); var qa := Quaternion(u.normalized(), el.normalized()); var qf := Quaternion((qa * l).normalized(), (v * c - el).normalized()) * qa
	var fr := func(x: Vector3, y: Vector3) -> Basis: x = x.normalized(); y = (y - x * x.dot(y)).normalized(); return Basis(x, y, x.cross(y))
	var qh := (fr.call(dir, thumb) as Basis * (fr.call(l, Vector3.FORWARD) as Basis).inverse()).get_rotation_quaternion(); var ax := (v * c - el).normalized(); var r := qh * qf.inverse(); var tw := Quaternion(ax.x * ax.dot(Vector3(r.x, r.y, r.z)), ax.y * ax.dot(Vector3(r.x, r.y, r.z)), ax.z * ax.dot(Vector3(r.x, r.y, r.z)), r.w).normalized()
	qf = Quaternion.IDENTITY.slerp(tw, 0.6) * qf; return {"arm": qa, "fore": qa.inverse() * qf, "hand": qf.inverse() * qh}
