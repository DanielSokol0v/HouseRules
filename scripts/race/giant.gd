class_name GiantCook extends Node3D
# великан за столом: рубит овощи поперёк дороги, поглядывает на гонщиков, моргает, хмыкает. Куда рубить, решает помеха "chop"
const S := 35.0
enum {HIPS, SPINE, HEAD, CAPT, BEARD, JAW, ARML, FOREL, ARMR, FORER, LEGL, FOOTL, LEGR, FOOTR, TAIL1, TAIL2, HANDL, HANDR, BROWL, BROWR}
var skel: Skeleton3D
var spots: Array = []        # помехи, по которым рубит
var eyes_to := Vector3.INF   # на кого смотрит
var _at: Array[Vector3] = []
var _eye: Array[ShaderMaterial] = []
var _t := 0.0
var _x := 0.0
var _blink := 2.0
var _head := Vector2.ZERO
var _joy := 0.0
var _food: Node3D
static var _bn: Array
func _ready() -> void:
	if _bn.is_empty(): _bn = JSON.parse_string(FileAccess.get_file_as_string("res://art/bones_giant.json"))
	scale = Vector3.ONE * S; rotation.y = PI; skel = Skeleton3D.new(); add_child(skel)
	for i in _bn.size():
		var b: Dictionary = _bn[i]; skel.add_bone(b.name); _at.append(Vector3(b.at[0], b.at[1], b.at[2])); var par := -1
		if b.parent != null: par = skel.find_bone(b.parent); skel.set_bone_parent(i, par)
		skel.set_bone_rest(i, Transform3D(Basis(), _at[i] - (_at[par] if par >= 0 else Vector3.ZERO)))
	skel.reset_bone_poses(); var m := MeshInstance3D.new(); m.mesh = load("res://art/giant.res"); skel.add_child(m); m.skeleton = NodePath(".."); var sk := Skin.new()
	for i in _bn.size(): sk.add_bind(i, Transform3D(Basis(), -_at[i]))
	m.skin = sk; m.custom_aabb = AABB(Vector3(-1.6, -0.2, -1.6), Vector3(3.2, 2.8, 3.2)); m.set_surface_override_material(0, Kit.plush("giant")); m.layers = 512; var li := OmniLight3D.new(); li.light_color = Color("ffc890"); li.light_energy = 1.5; li.omni_range = 95.0; li.omni_attenuation = 0.7; li.light_cull_mask = 512; li.light_specular = 0.3; li.position = Vector3(0.55, 2.2, -1.25); add_child(li)
	var hb := BoneAttachment3D.new(); skel.add_child(hb); hb.bone_name = "head"
	for q in [-1, 1]:
		var e := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = 0.0475; sp.height = 0.095; sp.radial_segments = 28; sp.rings = 16; e.mesh = sp; e.scale = Vector3(1, 0.82, 1); e.position = Vector3(q * 0.070, 1.722, -0.1965) - _at[HEAD]; e.material_override = Gfx.mat("giant_eye"); _eye.append(e.material_override); hb.add_child(e)
	var ha := BoneAttachment3D.new(); skel.add_child(ha); ha.bone_name = "handR"; var k := Kit.kart("p_cleaver"); ha.add_child(k); k.basis = Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)).scaled(Vector3.ONE / S); k.position = Vector3(-0.055, -0.115, -0.01) - k.basis * Vector3(14.5, 7.2, 0)
	var hl := BoneAttachment3D.new(); skel.add_child(hl); hl.bone_name = "handL"; _food = Kit.kart("p_carrot"); hl.add_child(_food); _food.scale = Vector3.ONE / S * 1.2; _food.visible = false
static func phase(h: Dictionary, clock: float) -> float: return fposmod(clock + h.ph, h.per) / float(h.per)
static func blade(u: float) -> float:   # 1 нож поднят, 0 на доске
	if u < 0.40: return smoothstep(0.12, 0.34, u)
	if u < 0.425: return 1.0 - (u - 0.40) / 0.025
	return 0.0 if u < 0.66 else smoothstep(0.66, 0.74, u) * 0.35 * (1.0 - smoothstep(0.80, 0.95, u))
static func down(u: float) -> bool: return u > 0.412 and u < 0.665
func joy() -> void: _joy = 1.6
func _tw(i: int, g: Basis, p: Array[Basis]) -> void:   # поза кости по мировому повороту внутри скелета
	var par := skel.get_bone_parent(i); p[i] = g; skel.set_bone_pose_rotation(i, ((p[par].inverse() * g) if par >= 0 else g).get_rotation_quaternion())
func _arm(a: int, f: int, h: int, sh: Vector3, to: Vector3, hand: Basis, pole: Vector3, p: Array[Basis]) -> void:   # две кости дотягиваются до точки
	var l1 := _at[a].distance_to(_at[f]); var l2 := _at[f].distance_to(_at[h]); var v := to - sh; var d := clampf(v.length(), 0.12, l1 + l2 - 0.004); var n := v.normalized(); var c := (l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d); var side := (pole - n * pole.dot(n)).normalized(); var el := sh + n * l1 * c + side * l1 * sqrt(maxf(0.0, 1.0 - c * c)); var e2 := sh + n * d
	_tw(a, _aim(_at[f] - _at[a], el - sh), p); _tw(f, _aim(_at[h] - _at[f], e2 - el), p); _tw(h, hand, p)
static func _aim(a: Vector3, b: Vector3) -> Basis: return Basis(Quaternion(a.normalized(), b.normalized()))
func tick(d: float, clock: float) -> void:
	_t += d; _joy = maxf(0.0, _joy - d); var act: Dictionary = {}; var best := 9.0; var u := 0.0
	for h: Dictionary in spots:
		var q := phase(h, clock); var w := absf(q - 0.45)
		if w < best: best = w; act = h; u = q
	if act.is_empty(): return
	var to: Vector3 = act.at; var up := blade(u); var hit := 1.0 - smoothstep(0.0, 0.05, absf(u - 0.43)); var br := sin(_t * 1.5)
	_x = lerpf(_x, to.x - 8.0, 1.0 - exp(-4.5 * d)); position.x = _x; var p: Array[Basis] = []; p.resize(_bn.size()); p.fill(Basis())
	var shift := (to.x - 8.0 - _x) / S; _tw(HIPS, Basis.from_euler(Vector3(-0.06, 0, clampf(shift, -0.3, 0.3) * 0.2)), p); skel.set_bone_pose_position(HIPS, _at[HIPS] + Vector3(0, 0.008 * br - 0.02 * hit, -0.02))
	_tw(SPINE, Basis.from_euler(Vector3(-0.30 + 0.18 * up - 0.07 * hit + 0.02 * br, 0.10 - 0.16 * up, -clampf(shift, -0.4, 0.4) * 0.3)), p); var sp := skel.get_bone_global_pose(SPINE)
	var inv := global_transform.affine_inverse(); var grip := inv * Vector3(to.x, to.y + 7.6, to.z - 14.5); grip += Vector3(0.05, 0.56, 0.20) * up; var hb := Basis.from_euler(Vector3(1.05 * up, 0, 0.12 * up)); var ofs := Vector3(-0.055, -0.115, -0.01)
	_arm(ARMR, FORER, HANDR, sp * (_at[ARMR] - _at[SPINE]), grip - hb * ofs, hb, Vector3(-0.8, -0.35, 0.5), p)
	var lh := inv * Vector3(to.x - 21.0 - 2.0 * up, to.y + 3.6 + 1.5 * hit, to.z - 13.0); _arm(ARML, FOREL, HANDL, sp * (_at[ARML] - _at[SPINE]), lh, Basis.from_euler(Vector3(-0.35, 0.5, 0.35)), Vector3(0.8, -0.25, 0.5), p)
	var watch := Vector2(-0.12, -0.42 + 0.2 * up)   # голова: обычно на нож, иногда на гонщика
	if eyes_to != Vector3.INF and (fmod(_t, 9.0) > 4.5 or _joy > 0.0): var v := inv * eyes_to - Vector3(0, 1.6, -0.1); watch = Vector2(clampf(atan2(-v.x, -v.z), -1.0, 1.0), clampf(atan2(v.y, Vector2(v.x, v.z).length()), -0.75, 0.4))
	_head = _head.lerp(watch, 1.0 - exp(-3.5 * d)); _tw(HEAD, Basis.from_euler(Vector3(_head.y * 0.7 + 0.06 * sin(_t * 9.0) * minf(_joy, 1.0), _head.x * 0.8, 0.05 * sin(_t * 0.6))), p)
	_tw(CAPT, p[HEAD] * Basis.from_euler(Vector3(0.10 * sin(_t * 1.8) - 0.25 * hit, 0, 0.12 * sin(_t * 1.3))), p); _tw(BEARD, p[HEAD] * Basis.from_euler(Vector3(0.25 - _head.y * 0.3 + 0.10 * hit, 0, 0.05 * sin(_t * 1.1))), p); _tw(JAW, p[HEAD] * Basis.from_euler(Vector3(-0.10 * absf(sin(_t * 9.0)) * minf(_joy, 1.0) - 0.02, 0, 0)), p)
	skel.set_bone_pose_position(BROWL, _at[BROWL] - _at[HEAD] + Vector3(0, 0.012 * up + 0.016 * minf(_joy, 1.0), 0)); skel.set_bone_pose_position(BROWR, _at[BROWR] - _at[HEAD] + Vector3(0, 0.004 * up + 0.016 * minf(_joy, 1.0), 0))
	_tw(LEGL, Basis(), p); _tw(LEGR, Basis(), p); _tw(TAIL1, Basis.from_euler(Vector3(0.10, 0, 0)), p); _blink -= d; if _blink < -0.18: _blink = randf_range(1.6, 5.0)
	for e in _eye: e.set_shader_parameter("lid", 1.0 if _blink < 0.0 else 0.20 + 0.20 * minf(_joy, 1.0) - 0.08 * up); e.set_shader_parameter("look", Vector2(sin(_t * 0.7) * 0.08 - _head.x * 0.25, clampf(watch.y - _head.y * 0.7, -0.5, 0.2)))
