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
var _at := {}                # где суставы в покое
var _arm := []               # правая рука: флаг у бедра, над головой, взмах вперёд
var _sp := {}                # пружины: имя -> (значение, скорость)
var _wt := 1.0               # на какой ноге вес: 1 левая, -1 правая
var _wn := 4.0               # когда перенести вес
var _gs := -1                # жест: 0 поправить волосы, 1 помахать, 2 переступать под музыку
var _gt := 3.0               # до жеста, а во время жеста сколько прошло
var _m: ShaderMaterial
var _f: ShaderMaterial
var _e: ShaderMaterial
var _tr: ShaderMaterial
var _h: ShaderMaterial
var _pole: MeshInstance3D
var _bl := 2.0
var _t := randf() * 9.0
var _wk := randf_range(3.0, 9.0)   # до подмигивания, меньше нуля: подмигивает
var _wv := 0.0
var _lt := 0.0               # взгляд: когда перевести, куда, где сейчас
var _lk := Vector2.ZERO
var _ln := Vector2.ZERO
func _ready() -> void:
	var bones: Array = JSON.parse_string(FileAccess.get_file_as_string("res://art/bones_%s.json" % who)); add_child(skel); var at: Array[Vector3] = []; var sk := Skin.new()
	for i in bones.size():
		var b: Dictionary = bones[i]; skel.add_bone(b.name); _b[b.name] = i; at.append(Vector3(b.at[0], b.at[1], b.at[2])); _at[b.name] = at[i]; var par: int = skel.find_bone(b.parent) if b.parent != null else -1
		if par >= 0: skel.set_bone_parent(i, par)
		skel.set_bone_rest(i, Transform3D(Basis(), at[i] - (at[par] if par >= 0 else Vector3.ZERO))); sk.add_bind(i, Transform3D(Basis(), -at[i]))
	skel.reset_bone_poses(); var mi := MeshInstance3D.new(); mi.mesh = load("res://art/%s.res" % who); skel.add_child(mi); mi.skeleton = NodePath(".."); mi.skin = sk; mi.custom_aabb = AABB(Vector3(-1.5, -0.2, -1.5), Vector3(3, 3.2, 3))
	_m = ShaderMaterial.new(); _m.shader = load("res://shaders/girl.gdshader"); for q: Array in [["tex", ""], ["nrm", "_n"], ["orm", "_m"]]: _m.set_shader_parameter(q[0], load("res://art/skins/%s%s.res" % [who, q[1]]))
	_m.set_shader_parameter("noise", Gfx.noise()); _m.set_shader_parameter("aura", AURA[who]); _tr = _m.duplicate(); _tr.set_shader_parameter("trim", true)
	_e = ShaderMaterial.new(); _e.shader = load("res://shaders/girl_eye.gdshader"); _e.set_shader_parameter("iris", IRIS[who])
	_h = ShaderMaterial.new(); _h.shader = load("res://shaders/girl_hair.gdshader"); _h.set_shader_parameter("noise", Gfx.noise()); _h.set_shader_parameter("aura", AURA[who]); _h.set_shader_parameter("tips", TIPS[who])
	for i in 4: mi.set_surface_override_material(i, [_m, _e, _tr, _h][i])   # тело, глаза, украшения, волосы
	_arm = [_reach("R", Vector3(-0.315, 1.085, -0.150), Vector3(-0.6, -0.6, 0.8), Vector3(-0.25, 0.10, -0.96), Vector3(-0.30, 0.94, 0.18)), _reach("R", Vector3(-0.285, 1.805, -0.050), Vector3(-1, -0.2, -0.2), Vector3(-0.50, 0.25, -0.83), Vector3(-0.16, 0.97, 0.18)), _reach("R", Vector3(-0.420, 1.330, -0.330), Vector3(-0.7, -0.7, 0.3), Vector3(-0.20, -0.75, -0.50), Vector3(-0.75, 0.40, -0.55))]
	var df: Vector3 = (_at.handR - _at.foreR).normalized(); var ba := BoneAttachment3D.new(); skel.add_child(ba); ba.bone_name = "handR"; var h := Node3D.new(); ba.add_child(h); h.position = df * 0.080 + Vector3(0.0265, -0.009, -0.002); h.quaternion = Quaternion(Vector3.UP, (Vector3.FORWARD - df * df.dot(Vector3.FORWARD)).normalized())
	var pole := MeshInstance3D.new(); _pole = pole; var cy := CylinderMesh.new(); cy.top_radius = 0.009; cy.bottom_radius = 0.011; cy.height = 0.95; pole.mesh = cy; pole.position.y = 0.33; var pm := StandardMaterial3D.new(); pm.albedo_color = Color("d0a04a"); pm.metallic = 0.8; pm.roughness = 0.3; pole.material_override = pm; h.add_child(pole)
	var fl := MeshInstance3D.new(); var pl := PlaneMesh.new(); pl.size = Vector2(1, 1); pl.subdivide_width = 28; pl.subdivide_depth = 14; fl.mesh = pl; fl.position.y = 0.57; fl.rotation.y = PI; fl.custom_aabb = AABB(Vector3(-0.2, -0.6, -0.4), Vector3(1.1, 1.2, 0.8)); _f = ShaderMaterial.new(); _f.shader = load("res://shaders/flag.gdshader"); _f.set_shader_parameter("aura", AURA[who]); fl.material_override = _f; h.add_child(fl)
func fade(v: float) -> void:
	for m: ShaderMaterial in [_m, _e, _tr, _h, _f]: m.set_shader_parameter("show", v)
	_pole.transparency = 1.0 - v
func _process(d: float) -> void:
	_bl -= d; if _bl < -0.14: _bl = randf_range(1.5, 4.5)
	var bl := sin(clampf(-_bl / 0.14, 0.0, 1.0) * PI); _wk -= d; if _wk < -0.55: _wk = randf_range(8.0, 15.0)
	if wave > 0.05 and _wv <= 0.05 and _wk > 0.0: _wk = 0.0   # взмах флагом: подмигнуть
	_wv = wave; var wk := smoothstep(0.0, 0.12, -_wk) * smoothstep(-0.55, -0.40, _wk); var sh := Vector2(maxf(bl, wk), bl) if who == "luna" else Vector2(bl, maxf(bl, wk)); _e.set_shader_parameter("shut2", sh)
	skel.set_bone_pose_rotation(_b.tail1, Quaternion(Vector3.LEFT, 0.70 * sh.x)); skel.set_bone_pose_rotation(_b.tail2, Quaternion(Vector3.LEFT, 0.70 * sh.y))   # ресницы вместе с веком
	d = minf(d, 0.05); _t += d; var calm := raise < 0.1 and wave < 0.05; var lu := who == "luna"; var kw := 0.78 if lu else 1.12; var z := 0.92 if lu else 0.52   # Луна тягучая, Вега пружинит
	_wn -= d; if _wn < 0.0: _wt = -_wt; _wn = randf_range(3.5, 6.5)
	var u := 0.0; var u2 := 0.0
	if _gs < 0:
		if calm: _gt -= d
		if _gt < 0.0: _gs = randi() % 3; _gt = 0.0
	else:
		_gt += d; var len: float = [2.8, 3.2, 4.8][_gs]; if not calm: _gt = maxf(_gt, len - 0.7)
		u = smoothstep(0.0, 0.8, _gt) * smoothstep(len, len - 0.7, _gt); u2 = smoothstep(0.15, 0.95, _gt) * smoothstep(len + 0.1, len - 0.55, _gt); if _gt > len + 0.1: _gs = -1; _gt = randf_range(2.5, 6.0)
	# перенос веса: таз ведёт, спина и голова догоняют противоходом
	var bt := u if _gs == 2 else 0.0; var hw := _s("w", lerpf(_wt, sin(_t * 4.4), bt), 4.2 * kw + 5.0 * bt, z, d); var sw := _s("ws", hw, 7.0 * kw, z, d); var dw := _s("wd", sw, 6.0 * kw, z, d)
	# взмах: сперва замах назад, потом вперёд, каждое следующее звено позже
	var c := -0.30 * sin(PI * wave / 0.22) if wave < 0.22 else sin(PI * (wave - 0.22) / 0.78); var ch := _s("ch", c, 22.0, 0.8, d); var cs := _s("cs", ch, 20.0 * kw, z, d); var ca := _s("ca", cs, 24.0 * kw, z, d); var cf := _s("cf", ca, 24.0 * kw, z, d); var cn := _s("cn", cf, 24.0 * kw, z * 0.8, d)
	var rs := _s("rs", raise, 10.0 * kw, z, d); var ra := _s("ra", rs, 15.0 * kw, z, d); var rf := _s("rf", ra, 15.0 * kw, z, d); var rn := _s("rn", rf, 16.0 * kw, z * 0.8, d); var br := sin(_t * 1.9)
	var hp := Vector3(0.028 * hw - 0.012 * ch, -0.024 - 0.012 * absf(ch) - 0.010 * bt * absf(sin(_t * 4.4)), 0.010 * ch); var eh := Vector3(0.02 * ch, -0.07 * hw + 0.10 * ch, 0.085 * hw)
	var es := Vector3(-0.035 + 0.012 * br + 0.03 * rs - 0.15 * cs, 0.09 * sw - 0.24 * cs + 0.05 * sin(_t * 0.8), -0.145 * sw - 0.07 * rs - 0.02 * u2); var ed := Vector3(0.03 + 0.02 * sin(_t * 0.7) + 0.10 * cs, -0.04 * dw - 0.10 * sin(_t * 0.55) + 0.12 * cs - 0.10 * u2 * float(_gs == 0), 0.095 * dw + 0.03 * sin(_t * 0.9) + (0.11 if lu else -0.13) * wk)
	var qh := Quaternion.from_euler(eh); var qs := Quaternion.from_euler(es); var ho: Vector3 = _at.hips; _put("hips", qh); skel.set_bone_pose_position(_b.hips, ho + hp); _put("spine", qs); _put("head", Quaternion.from_euler(ed))
	# ноги: ступни стоят на месте, у свободной приподнята пятка
	for sd: String in ["L", "R"]:
		var k := 1.0 if sd == "L" else -1.0; var fr := smoothstep(0.15, 0.95, -k * hw); var yw := Quaternion(Vector3.UP, -0.14 if k > 0.0 else 0.30); var qt := yw * Quaternion(Vector3.LEFT, 0.34 * fr); var ball := Vector3(0, -0.095, -0.095); var to: Vector3 = (Vector3(0.106, 0.125, 0.016) if k > 0.0 else Vector3(-0.128, 0.125, -0.022)) + yw * ball - qt * ball
		var j: Vector3 = ho + hp + qh * (_at["leg" + sd] - ho); var q := _two(j, _at["foot" + sd] - _at["leg" + sd], _at["toe" + sd] - _at["foot" + sd], to, yw * Vector3(k * (0.05 - 0.22 * fr), 0, -1)); _put("leg" + sd, qh.inverse() * q[0]); _put("foot" + sd, q[0].inverse() * q[1]); _put("toe" + sd, q[1].inverse() * qt)
	# левая рука: на поясе едет вместе с тазом, жесты по дуге в обход тела
	var qg := qh * qs; var os: Vector3 = ho + hp + qh * (_at.spine - ho); var loc := func(v: Vector3) -> Vector3: return _at.spine + qg.inverse() * (ho + hp + qh * (v - ho) - os)
	var to_: Vector3 = loc.call(Vector3(0.172, 1.050, 0.008)); var out := Vector3(0.8, 0.0, 0.75); var dr := Vector3(-0.22, -0.42, -0.88); var th := Vector3(0, 0.9, -0.42)
	if _gs in [0, 1]:
		var hi := sin(_t * 6.5); var g: Array = [Vector3(0.172, 1.535 - 0.05 * smoothstep(1.0, 2.0, _gt), -0.060), Vector3(1, -0.5, -0.1), Vector3(-0.42, 0.90, 0.10), Vector3(-0.2, -0.1, -0.95)] if _gs == 0 else [Vector3(0.335 + 0.035 * hi, 1.640, -0.090), Vector3(0.8, -0.8, 0.2), Vector3(0.12 + 0.30 * sin(_t * 6.5 - 0.7), 0.96, -0.08), Vector3(-1, 0, 0.1)]
		to_ = to_.lerp(g[0], u) + Vector3(0.13, 0, -0.07) * sin(PI * u); out = out.lerp(g[1], u); dr = dr.normalized().slerp((g[2] as Vector3).normalized(), u2); th = th.normalized().slerp((g[3] as Vector3).normalized(), u2)
	var al := _reach("L", to_, out, dr, th); for n: String in al: _put(n + "L", al[n])
	for v: Array in [["arm", ra, ca], ["fore", rf, cf], ["hand", rn, cn]]: _put(v[0] + "R", (_arm[0][v[0]] as Quaternion).slerp(_arm[1][v[0]], v[1]).slerp(_arm[2][v[0]], v[2]))
	# волосы и серьги отстают от головы и догоняют
	var hr := eh.z + es.z + ed.z + hp.x * 2.0; var hx := es.x + ed.x + skel.position.y * 2.0; var hy := eh.y + es.y + ed.y; var l1 := _s("hr", hr, 7.5, 0.24, d); var l2 := _s("hr2", l1, 6.5, 0.24, d); var x1 := _s("hx", hx + 0.4 * absf(_s("hy", hy, 7.0, 0.3, d) - hy), 7.5, 0.24, d); var x2 := _s("hx2", x1, 6.5, 0.24, d)
	var kz := clampf(l1 - hr - 0.35 * (eh.z + es.z + ed.z), -0.35, 0.35); var kx := clampf(x1 - hx, -0.3, 0.3)
	if lu: _put("knotL", Quaternion.from_euler(Vector3(kx, 0, kz))); _put("knotR", Quaternion.from_euler(Vector3(clampf(x2 - x1, -0.3, 0.3), 0, clampf(l2 - l1, -0.35, 0.35) + 0.04 * sin(_t * 1.5)))); _put("jaw", Quaternion(Vector3.RIGHT, clampf(_s("er", hx + hy, 13.0, 0.12, d) - hx - hy, -0.7, 0.7)))
	else: _put("knotL", Quaternion.from_euler(Vector3(0.5 * kx, 0, 0.6 * kz + 0.02 * sin(_t * 1.7)))); _put("knotR", Quaternion.from_euler(Vector3(0.5 * kx, 0, 0.6 * kz + 0.02 * sin(_t * 1.4 + 1.0))))
	skel.position.y = 0.020 + 0.006 * sin(_t * 1.2)
	if _t > _lt: _lt = _t + randf_range(0.7, 2.6); _lk = Vector2(randf_range(-0.12, 0.12), randf_range(-0.05, 0.05)) * float(randf() < 0.6)
	_ln = _ln.lerp(_lk, 1.0 - exp(-22.0 * d)); _e.set_shader_parameter("look", _ln)
func _put(n: String, q: Quaternion) -> void: skel.set_bone_pose_rotation(_b[n], q)
func _s(n: String, to: float, w: float, z: float, d: float) -> float:   # пружина: w жёсткость, z затухание (меньше 1 проскакивает цель и возвращается)
	var q: Vector2 = _sp.get(n, Vector2(to, 0)); for i in 2: q.y += (w * w * (to - q.x) - 2.0 * z * w * q.y) * d * 0.5; q.x += q.y * d * 0.5
	_sp[n] = q; return q.x
func _two(a: Vector3, u: Vector3, l: Vector3, to: Vector3, out: Vector3) -> Array[Quaternion]:   # два звена от сустава a до точки to, сгиб смотрит в out
	var v := to - a; var c := clampf(v.length(), 0.05, (u.length() + l.length()) * 0.999); v = v.normalized(); out = (out - v * out.dot(v)).normalized(); var k := (u.length_squared() + c * c - l.length_squared()) / (2.0 * c); var el := v * k + out * sqrt(maxf(0.0, u.length_squared() - k * k))
	var qa := Quaternion(u.normalized(), el.normalized()); return [qa, Quaternion((qa * l).normalized(), (v * c - el).normalized()) * qa]
func _reach(sd: String, to: Vector3, out: Vector3, dir: Vector3, thumb: Vector3) -> Dictionary:   # повороты плеча, локтя и кисти: запястье в точке to, локоть смотрит в out, пальцы вдоль dir, большой палец к thumb
	var l: Vector3 = _at["hand" + sd] - _at["fore" + sd]; var q := _two(_at["arm" + sd], _at["fore" + sd] - _at["arm" + sd], l, to, out); var qa := q[0]; var qf := q[1]; var ax := (qf * l).normalized()
	var fr := func(x: Vector3, y: Vector3) -> Basis: x = x.normalized(); y = (y - x * x.dot(y)).normalized(); return Basis(x, y, x.cross(y))
	var qh := (fr.call(dir, thumb) as Basis * (fr.call(l, Vector3.FORWARD) as Basis).inverse()).get_rotation_quaternion(); var r := qh * qf.inverse(); var p := ax * ax.dot(Vector3(r.x, r.y, r.z)); var tw := Quaternion(p.x, p.y, p.z, r.w).normalized()
	qf = Quaternion.IDENTITY.slerp(tw, 0.6) * qf; return {"arm": qa, "fore": qa.inverse() * qf, "hand": qf.inverse() * qh}
