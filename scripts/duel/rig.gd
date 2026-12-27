class_name FightRig extends RefCounted
# тело бойца: поза по приёму, лапы держат оружие (две кости и цель), доспехи на костях, след клинка
var w := "sword"
var armor := 1
var pre := "d"               # чьи наручи: c_dbrac или c_t_brac
var move := ""
var t := 0.0
var dir := Vector3.FORWARD   # куда катится или шагает, в осях тела
var block := false
var aim := false
var hip := false             # стреляет от бедра, без прицела
var pitch := 0.0
var charge := false          # держит замах
var hold_t := 0.0
var vel := Vector3.ZERO      # скорость в осях тела
var off := Vector3.ZERO
var k := 26.0
var on := true               # оружие в лапах
var shown := true            # не показывать себе, когда камера прижата вплотную
var stop := 0.0              # миг удара
var fp := false              # свой вид из глаз: лапы с оружием рисует FightHands, от тела только тень
var eyes: FightHands
var crouch := false          # умеет держать оружие и в приседе
var lost: Array = []         # чего уже нет: r l лапы, p q ноги, h голова, t хвост, e f уши
const LIMB := {"r": [Animal.ARML, Animal.SPINE, Vector3(1, -.55, 0), .050], "l": [Animal.ARMR, Animal.SPINE, Vector3(-1, -.55, 0), .050], "p": [Animal.LEGL, Animal.HIPS, Vector3(.1, -1, 0), .064], "q": [Animal.LEGR, Animal.HIPS, Vector3(-.1, -1, 0), .064], "h": [Animal.HEAD, Animal.SPINE, Vector3(0, 1, 0), .088], "t": [Animal.TAIL1, Animal.HIPS, Vector3(0, .1, 1), .034], "e": [Animal.EARL, Animal.HEAD, Vector3(.35, 1, 0), .050], "f": [Animal.EARR, Animal.HEAD, Vector3(-.35, 1, 0), .050]}
const KIDS := {"r": [Animal.ARML, Animal.FOREL], "l": [Animal.ARMR, Animal.FORER], "p": [Animal.LEGL, Animal.FOOTL], "q": [Animal.LEGR, Animal.FOOTR], "h": [Animal.HEAD, Animal.JAW, Animal.EARL, Animal.EARR], "t": [Animal.TAIL1, Animal.TAIL2], "e": [Animal.EARL], "f": [Animal.EARR]}
const LUMPS := {"r": [Vector3(.06, -.04, 0), Vector3(.17, -.12, 0), .052], "l": [Vector3(-.06, -.04, 0), Vector3(-.17, -.12, 0), .052], "p": [Vector3(0, -.07, 0), Vector3(.01, -.20, -.03), .060], "q": [Vector3(0, -.07, 0), Vector3(-.01, -.20, -.03), .060], "h": [Vector3(0, .24, 0), Vector3(0, .32, 0), .235], "t": [Vector3(0, .02, .08), Vector3(0, .06, .20), .045], "e": [Vector3(0, .05, 0), Vector3(0, .12, 0), .045], "f": [Vector3(0, .05, 0), Vector3(0, .12, 0), .045]}
var _wear: Array[Node3D] = []   # швы, дырки, разрезы
var _att := {}
var main: Node3D
var other: Node3D
var _g := Transform3D()      # где оружие сейчас, в осях скелета до груди
var _o := Transform3D()
var _turn := Vector3.ZERO
var _mid := 0.0
var _keys: Array = []
var _n := Vector3.RIGHT
var _parts: Array[Node3D] = []
var _trail: Trail
var _hot := false
var flash := 0.0
var draw := 0.0              # натяг лука
var skull: Node3D            # череп на посохе
var tone := Color(1.0, 0.92, 0.75)
class Trail extends MeshInstance3D:   # лента за клинком
	var pts: Array = []
	var im := ImmediateMesh.new()
	func _ready() -> void: top_level = true; mesh = im; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; material_override = Gfx.mat("trail"); extra_cull_margin = 4.0
	func add(a: Vector3, b: Vector3, live: bool) -> void:
		for q: Array in pts: q[2] += get_process_delta_time()
		pts = pts.filter(func(q: Array) -> bool: return q[2] < 0.13)
		if live: pts.append([a, b, 0.0])
		im.clear_surfaces(); if pts.size() < 3: return
		global_transform = Transform3D.IDENTITY; im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for q: Array in pts: var v: float = 1.0 - q[2] / 0.13; im.surface_set_uv(Vector2(v, 0)); im.surface_add_vertex((q[0] as Vector3).lerp(q[1], 0.25)); im.surface_set_uv(Vector2(v, 1)); im.surface_add_vertex(q[1])
		im.surface_end()
func dress(a: Animal, weapon: String, arm: int, c := Color.TRANSPARENT) -> void:   # выдать оружие и доспехи
	strip(); w = weapon; armor = arm; var one := {"hammer": "dhammer", "axes": "daxe", "bow": "darrow", "shotgun": "dshotgun", "staff": "dstaff", "sword": "dsword", "great": "dgreat", "shield": "dsword", "pistol": "ddagger", "spear": "dspear", "rifle": "drifle"}; main = Kit.kart("c_" + one[w]); a.skel.add_child(main)
	if w in ["shield", "pistol", "axes", "bow"]: other = Kit.kart({"shield": "c_dshield", "pistol": "c_dpistol", "axes": "c_daxe", "bow": "c_dbow"}[w]); a.skel.add_child(other)
	if w == "staff": skull = Kit.kart("c_dskull"); skull.name = "Skull"; skull.position = Vector3(0, .862, 0); main.add_child(skull)
	if w == "bow": string_(other, Vector3(0, 0, .092))
	for q: Array in [["dchest", Animal.SPINE], ["dskirt", Animal.HIPS], ["dpaull", Animal.ARML], ["dpaulr", Animal.ARMR], ["dbracl", Animal.FOREL], ["dbracr", Animal.FORER]]:
		var ba := BoneAttachment3D.new(); a.skel.add_child(ba); ba.bone_name = a.skel.get_bone_name(q[1]); var o := Kit.kart("c_%s%d" % [q[0], arm]); o.position = -a.skel.get_bone_global_rest(q[1]).origin; ba.add_child(o); _parts.append(ba)
	if c.a > 0.0: var ba := BoneAttachment3D.new(); a.skel.add_child(ba); ba.bone_name = a.skel.get_bone_name(Animal.SPINE); var o := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = 0.108; tm.outer_radius = 0.140; o.mesh = tm; var sm := StandardMaterial3D.new(); sm.albedo_color = c; sm.roughness = 0.8; o.material_override = sm; o.scale = Vector3(1, 1.1, 0.84); o.position = Vector3(0, 0.548 - 0.4, 0); ba.add_child(o); _parts.append(ba)   # шарф цвета команды
	_trail = Trail.new(); a.add_child(_trail); a.rig = self; for n: Node in [main, other]: if n: _lay(n, 2)
	for n in _parts: _lay(n, 2)
	_g = Moves.grip(Moves.GUARD[w], Vector3.RIGHT); _keys = Moves.GUARD[w].duplicate(); if w in Moves.OFF: _o = _side(Moves.OFF[w])
	if w == "axes": _o = Moves.mirror(_g)
static func _lay(n: Node, l: int) -> void:
	if n is VisualInstance3D: n.layers = l
	for c in n.get_children(): _lay(c, l)
func strip() -> void:
	for n: Node in [main, other, _trail, eyes]: if is_instance_valid(n): n.queue_free()
	for n in _parts: if is_instance_valid(n): n.queue_free()
	for n in _att.values(): if is_instance_valid(n): n.queue_free()
	_parts.clear(); _att.clear(); _wear.clear(); lost = []; main = null; other = null; skull = null; _trail = null; eyes = null
static func string_(bow: Node3D, nock: Vector3) -> void:   # тетива: две нитки от концов плеч к пальцам
	for i in 2:
		var o: MeshInstance3D = bow.get_node_or_null("Str%d" % i)
		if o == null: o = MeshInstance3D.new(); o.name = "Str%d" % i; var c := CylinderMesh.new(); c.top_radius = .0022; c.bottom_radius = .0022; c.height = 1.0; c.radial_segments = 5; c.rings = 0; o.mesh = c; var sm := StandardMaterial3D.new(); sm.albedo_color = Color("e8dcc0"); sm.roughness = 0.7; o.material_override = sm; o.layers = 2; bow.add_child(o)
		var e := Vector3(0, .486 * (1.0 if i == 0 else -1.0), .092); var y := e - nock; var l := y.length(); y /= l; var x := y.cross(Vector3.BACK).normalized(); o.transform = Transform3D(Basis(x, y * l, x.cross(y)), (e + nock) / 2.0)
func away() -> bool: return (w == "axes" and move == "toss" and t > 0.21 and t < 0.80) or (w == "bow" and ((move == "shot" and t < 0.20) or (move == "reload" and t < 0.62)))   # топор ещё в полёте, стрелы ещё нет
func remove(a: Animal) -> void: strip(); a.rig = null; a.skel.rotation = Vector3.ZERO; a.skel.position = Vector3.ZERO; for i in 16: a.skel.set_bone_pose_scale(i, Vector3.ONE)
func play(m: String, at := 0.0, d := Vector3.FORWARD) -> void: move = m; t = at; dir = d; charge = false; hold_t = 0.0
func spec() -> Dictionary: return Moves.get_move(w, move) if move != "" else {}
static func _side(q: Array) -> Transform3D:
	var z := -Vector3(q[3], q[4], q[5]).normalized(); var x := Vector3.UP.cross(z).normalized(); return Transform3D(Basis(x, z.cross(x), z), Vector3(q[0], q[1], q[2]))
func tick(d: float) -> void:   # время идёт в одном месте: здесь
	if stop > 0.0: stop -= d; return
	if move == "": return
	var q := spec(); if q.is_empty(): move = ""; t = 0.0; return
	if charge and "hold" in q and t >= q.hold: t = q.hold; hold_t += d; return
	t += d; if t >= q.d: move = ""; t = 0.0
func pose(a: Animal, d: float, p: Array[Vector3]) -> void:   # тело целиком; руки потом дотянутся до оружия сами
	tick(d); var q := spec(); var key: Array = Moves.key(w, move, t) if move != "" else Moves.BLOCK[w] if block else Moves.GUARD[w]; var n := Moves.plane(w, move) if "k" in q else Vector3.RIGHT; k = 34.0 if "k" in q else 24.0; var br := sin(a._t * 2.4)
	if move in ["parry", "deflect"]: key = Moves._mix(Moves.PARRY[w], Moves.BLOCK[w] if block else Moves.GUARD[w], smoothstep(0.14, 0.34, t)); k = 60.0
	key = key.duplicate(); if move == "" or not "k" in q: key[2] += br * 0.008; key[8] += br * 0.015
	if aim and w == "pistol": key[7] = -0.55; key[9] = -0.05; key[11] = -0.45; key[12] = 0.03
	var spread := 0.10; p[Animal.HEAD] = Vector3(a.look.y * 0.8 - key[8] * 0.8, clampf(-key[7] - key[9], -1.0, 1.0) + a.look.x * 0.3, -key[10]); p[Animal.TAIL1].y += key[7] * 0.4
	p[Animal.HIPS] = Vector3(key[8] * 0.35, key[7], 0); p[Animal.SPINE] = Vector3(key[8] * 0.65, key[9], key[10]); off = Vector3(0, -key[12], -key[13]); var s: float = key[11]
	p[Animal.LEGL] = Vector3(0.62 * s, -key[7] * 0.6, spread); p[Animal.LEGR] = Vector3(-0.62 * s, -key[7] * 0.6, -spread); p[Animal.FOOTL].x = -0.45 * maxf(0.0, s) - 0.30 * maxf(0.0, -s); p[Animal.FOOTR].x = -0.45 * maxf(0.0, -s) - 0.30 * maxf(0.0, s)
	var sp := Vector2(vel.x, vel.z).length()
	if sp > 0.25 and not move in ["roll", "die", "down", "step"] and not ("k" in q and t < q.a[1] + 0.1):   # шаг в сторону движения, а тело смотрит на противника
		var f := Vector2(vel.x, vel.z) / sp; a._step += d * (4.5 + sp * 2.0) * (-1.0 if f.y > 0.35 else 1.0); var c := cos(a._step); var u := sin(a._step); var am := lerpf(0.45, 0.95, clampf(sp / 5.0, 0, 1)) * clampf(sp, 0.0, 1.0); var fw := absf(f.y); var h := floorf(a._step / PI); if h != a._hs: a._hs = h; a.stepped.emit()
		p[Animal.LEGL] = Vector3(u * am * fw, 0, spread + u * am * 0.55 * f.x); p[Animal.LEGR] = Vector3(-u * am * fw, 0, -spread - u * am * 0.55 * f.x); p[Animal.FOOTL].x = -maxf(0, -c) * am * 0.9; p[Animal.FOOTR].x = -maxf(0, c) * am * 0.9; off.y += absf(c) * 0.03 * am - 0.01; p[Animal.HIPS].x -= 0.10 * f.y * -1.0 * clampf(sp / 5.0, 0, 1); p[Animal.HIPS].z -= f.x * 0.08
	var turn := Vector3.ZERO; var tk := 22.0; _mid = 0.0
	match move:
		"kick":
			var u := smoothstep(0.02, 0.15, t) * (1.0 - smoothstep(0.30, 0.55, t)); var e := smoothstep(0.10, 0.17, t) * (1.0 - smoothstep(0.28, 0.45, t)); p[Animal.LEGL] = Vector3(1.55 * u, 0, 0.05); p[Animal.FOOTL].x = -1.5 * u + 1.45 * e; p[Animal.LEGR] = Vector3(-0.25 * u, 0, -0.05); p[Animal.HIPS] = Vector3(0.30 * u, 0.25 * u, 0); p[Animal.SPINE].x = 0.12 * u; off.y = -0.02 * u; k = 34.0
		"hurt": var u := sin(clampf(t / 0.30, 0, 1) * PI); p[Animal.SPINE] += Vector3(0.35 * u, 0.30 * u, 0.12 * u); p[Animal.HEAD].x += 0.35 * u; off.z += 0.05 * u; k = 40.0
		"stag", "guardbreak":
			var u := smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(q.d - 0.25, q.d, t)); var sw := sin(t * 9.0) * 0.12; p[Animal.SPINE] = Vector3(0.30 * u, -0.45 * u, sw); p[Animal.HEAD] = Vector3(0.30 * u, 0.2, -sw * 2.0); p[Animal.HIPS] = Vector3(0.12 * u, -0.3 * u, 0); off = Vector3(sw * 0.2, -0.03, 0.06 * u); p[Animal.LEGL].x = -0.45 * u + sw; p[Animal.LEGR].x = 0.30 * u - sw
			var lo := [0, .30, .36, .02, .75, -.35, .35, 0, 0, 0, 0, 0, 0, 0]; if move == "guardbreak": lo = [0, .30, .55, .08, .55, .60, .60, 0, 0, 0, 0, 0, 0, 0]
			key = Moves._mix(key, lo, u)
		"roll":   # клубок катится по ходу
			var u := clampf(t / 0.46, 0.0, 1.0); var tuck := smoothstep(0.0, 0.07, t) * (1.0 - smoothstep(0.40, 0.56, t)); var ax := Vector3(dir.z, 0, -dir.x); turn = ax * TAU * (u * u * (3.0 - 2.0 * u)); tk = 999.0; _mid = tuck
			p[Animal.HIPS] = Vector3(-0.2 * tuck, 0, 0); p[Animal.SPINE] = Vector3(-0.75 * tuck, 0, 0); p[Animal.HEAD] = Vector3(-0.55 * tuck, 0, 0); p[Animal.LEGL] = Vector3(1.5 * tuck, 0, 0.12); p[Animal.LEGR] = Vector3(1.5 * tuck, 0, -0.12); p[Animal.FOOTL].x = -1.6 * tuck; p[Animal.FOOTR].x = -1.6 * tuck; off = Vector3(0, -0.04 * tuck, 0); key = Moves._mix(key, [0, .22, .36, -.20, .75, .0, -.66, 0, 0, 0, 0, 0, 0, 0], tuck); k = 40.0
		"step": var u := sin(clampf(t / 0.30, 0, 1) * PI); p[Animal.HIPS] = Vector3(dir.z * 0.30 * u, 0, -dir.x * 0.30 * u); p[Animal.LEGL] = Vector3(-dir.z * 0.7 * u, 0, spread + 0.45 * maxf(dir.x, 0.0) * u); p[Animal.LEGR] = Vector3(dir.z * 0.5 * u, 0, -spread + 0.45 * minf(dir.x, 0.0) * u); off.y = 0.05 * u; k = 34.0
		"down", "die":
			var u := smoothstep(0.0, 0.32, t); if move == "down": u *= 1.0 - smoothstep(0.95, 1.30, t)
			turn = Vector3(1.48 * u, 0, 0); tk = 999.0; off = Vector3(0, -0.17 * u, 0); p[Animal.HEAD] = Vector3(0.1, 0.45 * u, 0.10 * u); p[Animal.HIPS] = Vector3.ZERO; p[Animal.SPINE] = Vector3.ZERO; p[Animal.LEGL] = Vector3(0.45 * u, 0, 0.22); p[Animal.LEGR] = Vector3(0.12 * u, 0, -0.25); p[Animal.FOOTL].x = -0.6 * u; key = Moves._mix(key, [0, .36, .44, .06, .95, .25, .10, 0, 0, 0, 0, 0, 0, 0], u); k = 30.0
		"win": var j := absf(sin(t * 6.0)); off.y = j * 0.09; p[Animal.LEGL].x = 0.25 * j; p[Animal.LEGR].x = -0.2 * j; p[Animal.SPINE] = Vector3(0.10, sin(t * 3.0) * 0.15, 0); p[Animal.HEAD] = Vector3(0.22, 0, 0); key = [0, .33, .62, -.04, .10, 1.0, -.10, 0, 0, 0, 0, 0, 0, 0]
		"shout": var u := smoothstep(0.0, 0.18, t); var e := smoothstep(0.26, 0.34, t) * (1.0 - smoothstep(0.70, 0.90, t)); p[Animal.SPINE] = Vector3(-0.35 * u + 0.75 * e, 0, 0); p[Animal.HEAD] = Vector3(-0.2 * u + 0.6 * e, 0, sin(t * 45.0) * 0.04 * e); p[Animal.LEGL] = Vector3(0.1, 0, 0.25); p[Animal.LEGR] = Vector3(0.1, 0, -0.25); off.y = -0.04 * u; key = Moves._mix(key, [0, .34, .44, .0, .85, .45, -.10, 0, 0, 0, 0, 0, 0, 0], e)
		"reload": p[Animal.HEAD].x -= 0.35; p[Animal.SPINE].x -= 0.08
	draw = move_toward(draw, 1.0, d / 0.62) if w == "bow" and aim and move == "" else 0.0
	if w == "staff" and move == "reload": var u := smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(1.2, 1.5, t)); key = Moves._mix(key, [0, .10, .60 + 0.012 * sin(t * 30.0), -.20, 0, 1, -.04, 0, .10, 0, 0, .1, 0, 0], u); p[Animal.HEAD].x += 0.5 * u
	elif w == "staff" and (aim or move == "shot"): var u := smoothstep(0.0, 0.07, t) * (1.0 - smoothstep(0.14, 0.40, t)) if move == "shot" else 0.0; key = Moves._mix(key, [0, .10, .46, -.30, -.05, .55, -.80, .25, -.14, .15, 0, .5, .04, .06], 0.35 + 0.65 * u)
	if move == "" or move in ["reload", "shot", "hurt"] or w in Moves.LONG or w == "bow": n = Vector3.RIGHT
	if w == "bow" and (aim or move == "shot"): key[7] = -0.75; key[9] = -0.15; key[11] = -0.35; p[Animal.HIPS].y = -0.75; p[Animal.SPINE].y = -0.15; p[Animal.HEAD].y = 0.80
	if aim and w in Moves.LONG: key[7] = -0.30; key[9] = 0.05; key[11] = -0.35; p[Animal.HIPS].y = -0.30; p[Animal.SPINE].y = 0.05; p[Animal.HEAD].y = 0.25
	var lg := int("p" in lost) + int("q" in lost)
	if lg and not move in ["die", "down", "roll"]:   # на одной ноге прыгает, без обеих ползёт на животе... то есть на попе
		var hop := absf(sin(a._t * 7.0)) * clampf(sp, 0.0, 1.0)
		if lg == 1: off.y += hop * 0.075; p[Animal.HIPS].z += 0.10 * (1.0 if "p" in lost else -1.0); p[Animal.SPINE].z -= 0.12 * (1.0 if "p" in lost else -1.0); var st := Animal.LEGR if "p" in lost else Animal.LEGL; p[st] = Vector3(0.15 * sin(a._t * 7.0) * clampf(sp, 0.0, 1.0), 0, 0)
		else: off.y -= 0.19; p[Animal.HIPS].z += sin(a._t * 9.0) * 0.16 * clampf(sp, 0.0, 1.0); p[Animal.HIPS].x -= 0.10
	if "spin" in q: turn = Vector3(0, Moves.spin(q, t), 0); tk = 999.0
	if tk > 900.0: _turn = turn
	else: _turn = Vector3.ZERO
	a.skel.basis = (Basis(_turn.normalized(), _turn.length()) if _turn.length() > 0.001 else Basis()); var c0 := Vector3(0, 0.34, 0); a.skel.position = (c0 - a.skel.basis * c0) * _mid
	if move == "roll": a.skel.position.y -= 0.10 * _mid
	var e2 := 1.0 - exp(-k * d); var goal := Moves.grip(key, n)
	if w == "axes" and q.get("left", false): goal = Moves.grip(Moves.GUARD[w], Vector3.RIGHT)
	if w in Moves.LONG and (aim or move == "shot"): var kk := (1.0 - smoothstep(0.0, 0.12, t)) if move == "shot" else 0.0; var pa := pitch + 0.05 * kk; goal = _chest_inv(p) * Transform3D(Moves.frame(Vector3(0, sin(pa), -cos(pa)), Vector3.RIGHT), Vector3(.085, .545, -.27 + 0.045 * kk)); e2 = 1.0 - exp(-60.0 * d)
	if not w in Moves.LONG and goal.basis.z.dot(_g.basis.z) < 0.0: goal.basis = goal.basis * Basis(Vector3.UP, PI)   # клинок обоюдоострый: не проворачивать
	_g = Transform3D(Basis(_g.basis.get_rotation_quaternion().slerp(goal.basis.get_rotation_quaternion(), e2)), _g.origin.lerp(goal.origin, e2))
	if other and w == "axes":   # второй топор: зеркало первого или своя половина серии
		var ok: Array = key if q.get("left", false) or not "k" in q or q.get("both", false) or move in Moves.TRICKS else Moves.GUARD[w]; var og := mirror(Moves.grip(ok, n if "k" in q else Vector3.RIGHT)); if og.basis.z.dot(_o.basis.z) < 0.0: og.basis = og.basis * Basis(Vector3.UP, PI)
		_o = Transform3D(Basis(_o.basis.get_rotation_quaternion().slerp(og.basis.get_rotation_quaternion(), e2)), _o.origin.lerp(og.origin, e2))
	elif other:
		var so: Array = Moves.OFF[w]
		if w == "shield":
			if move == "l2": var u := smoothstep(0.02, 0.13, t) * (1.0 - smoothstep(0.32, 0.6, t)); so = Moves._mix6(Moves.OFF[w], [.02, .48, -.44, .30, .10, -.95], u)
			elif move in ["parry", "deflect"]: so = Moves.OFF_PARRY[w]
			elif block: so = Moves.OFF_BLOCK[w]
			elif move == "roll": so = [-.12, .42, -.24, -.2, 0, -1]
			elif move in ["die", "down"]: so = [-.32, .42, .0, -.7, 0, -.7]
			elif "k" in q: so = [-.24, .40, -.10, -.75, .05, -.65]
		elif w == "bow":
			if aim or move == "shot": so = [-.07, .52 + 0.12 * sin(pitch), -.37, 0.10, sin(pitch), -cos(pitch)]
			elif move == "roll": so = [-.12, .42, -.24, -.2, 0, -1]
		elif aim or move == "shot":
			var kick := smoothstep(0.0, 0.03, t) * (1.0 - smoothstep(0.08, 0.34, t)) if move == "shot" else 0.0; var pi_ := pitch + 0.55 * kick; so = [-.12, .50 + 0.10 * sin(pi_), -.36 + 0.07 * kick, 0, sin(pi_), -cos(pi_)]
		elif move == "reload": so = [-.06, .45, -.26, .55, .55, -.63]
		var og := _side(so); if aim or move == "shot" or (w == "shield" and (move in ["l2", "parry", "deflect"] or (block and move == ""))): og = _chest_inv(p) * og
		_o = Transform3D(Basis(_o.basis.get_rotation_quaternion().slerp(og.basis.get_rotation_quaternion(), e2)), _o.origin.lerp(og.origin, e2))
		if w == "bow" and (aim or move == "shot"): var nk := _o * Vector3(.010, .004, .10 + .25 * draw); var nd := (_o * Vector3(.012, .012, -.02) - nk).normalized(); _g = Transform3D(Moves.frame(nd, Vector3.RIGHT), nk) if draw > 0.04 or move == "shot" else _g.interpolate_with(Transform3D(Moves.frame(nd, Vector3.RIGHT), nk), 1.0 - exp(-30.0 * d))
func _chest_inv(p: Array[Vector3]) -> Transform3D: return (Transform3D(Basis.from_euler(p[Animal.HIPS]), Vector3(0, 0.3, 0) + off) * Transform3D(Basis.from_euler(p[Animal.SPINE]), Vector3(0, 0.1, 0)) * Transform3D(Basis(), Vector3(0, -0.4, 0))).affine_inverse()
func lefty() -> bool: return "r" in lost and not "l" in lost and w != "pistol"
static func mirror(g: Transform3D) -> Transform3D: return Moves.mirror(g)
func melee() -> bool: return not ("r" in lost and ("l" in lost or w == "pistol"))
func gun() -> bool: return Moves.GUN.has(w) and not ("l" in lost and (w in ["pistol", "bow"] or "r" in lost)) and not (w == "bow" and "r" in lost)
func finish(a: Animal, d: float) -> void:
	_finish(a, d); for q: String in lost: a.skel.set_bone_pose_scale(LIMB[q][0], Vector3.ONE * 0.001)
func _on(a: Animal, bone: int) -> BoneAttachment3D:
	if not bone in _att: var ba := BoneAttachment3D.new(); a.skel.add_child(ba); ba.bone_name = a.skel.get_bone_name(bone); _att[bone] = ba
	return _att[bone]
static func _up(n: Vector3) -> Basis: var y := n.normalized(); var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized(); return Basis(x, y, x.cross(y))
func lose(a: Animal, part: String, fly := true) -> Array:   # отрезать: шов с набивкой на теле, а сама часть падает рядом. Возвращает упавшее
	if part in lost: return []
	var out: Array = []; var l: Array = LIMB[part]; var j := a.skel.get_bone_global_rest(l[0]).origin; var had := lost.duplicate()
	if fly: out.append(_piece(a, part, j, had))
	lost.append(part); var cap := Kit.kart("c_dstump"); cap.scale = Vector3.ONE * float(l[3]); cap.basis = _up(l[2]) * cap.basis; cap.position = j - a.skel.get_bone_global_rest(l[1]).origin + (l[2] as Vector3).normalized() * 0.006; _lay(cap, 2); _on(a, l[1]).add_child(cap)
	for q: Array in [[other, part == "l" and other != null or (part == "r" and w == "shield")], [main, not melee()]]:
		if q[1] and is_instance_valid(q[0]) and q[0].visible: if fly: out.append(_loose(q[0]))
		if q[1] and is_instance_valid(q[0]): q[0].queue_free(); if q[0] == other: other = null
		if q[1] and q[0] == main: main = null
	if part in ["r", "l"] and w == "shield": w = "sword"
	if part in ["r", "l"] and w in ["axes", "bow"]: for n: Node3D in [main, other]: if is_instance_valid(n) and n.visible and fly: out.append(_loose(n))
	return out
func _loose(n: Node3D) -> RigidBody3D:   # выпавшее оружие
	var b := RigidBody3D.new(); b.collision_layer = 0; b.collision_mask = 1; b.transform = n.global_transform.orthonormalized(); var bb := AABB(); var o: Node3D = n.duplicate(); o.transform = Transform3D.IDENTITY; if o is MeshInstance3D: o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_lay(o, 1); b.add_child(o); if o is MeshInstance3D: bb = o.mesh.get_aabb()
	var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = bb.size.max(Vector3.ONE * 0.03); c.shape = s; c.position = bb.get_center(); b.add_child(c); return b
func _piece(a: Animal, part: String, j: Vector3, had: Array) -> RigidBody3D:   # та же сетка зверя, в которой все чужие кости стянуты в шов
	var b := RigidBody3D.new(); b.collision_layer = 0; b.collision_mask = 1; b.mass = 0.4; b.angular_damp = 0.7; b.transform = (a.skel.global_transform * a.skel.get_bone_global_pose(LIMB[part][0])).orthonormalized(); var sk := Skeleton3D.new(); b.add_child(sk); var own: Array = KIDS[part]
	for i in 16: sk.add_bone(a.skel.get_bone_name(i)); var mine: bool = i in own and not (i == Animal.EARL and "e" in had) and not (i == Animal.EARR and "f" in had); sk.set_bone_pose_position(i, a.skel.get_bone_global_rest(i).origin - j if i in own else Vector3.ZERO); sk.set_bone_pose_scale(i, Vector3.ONE if mine else Vector3.ONE * 0.001)
	for m: MeshInstance3D in [a.mesh, a.fur]:
		if m == null: continue
		var n := MeshInstance3D.new(); n.mesh = m.mesh; sk.add_child(n); n.skeleton = NodePath(".."); n.skin = m.skin; n.custom_aabb = AABB(Vector3.ONE * -0.7, Vector3.ONE * 1.4); n.visibility_range_end = m.visibility_range_end; for s in m.mesh.get_surface_count(): n.set_surface_override_material(s, m.get_surface_override_material(s))
		if m == a.fur: n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for q: Array in [["dpaull", "r"], ["dbracl", "r"], ["dpaulr", "l"], ["dbracr", "l"]]: if q[1] == part: var o := Kit.kart("c_%s%d" % [q[0], armor]); o.position = -j; b.add_child(o)
	var cap := Kit.kart("c_dstump"); cap.scale = Vector3.ONE * float(LIMB[part][3]); cap.basis = _up(-LIMB[part][2]) * cap.basis; b.add_child(cap)
	for i in 2: var c := CollisionShape3D.new(); var s := SphereShape3D.new(); s.radius = LUMPS[part][2]; c.shape = s; c.position = LUMPS[part][i]; b.add_child(c)
	return b
static var _tri := {}
static func soft(a: Animal) -> void: if not a.kind in _tri: _tri[a.kind] = a.mesh.mesh.generate_triangle_mesh()   # сетка для поиска места попадания
func wound(a: Animal, at: Vector3, g: Vector3, cut: bool) -> Vector3:   # дырка от пули или разрез: ищем точку на шкуре в позе покоя
	soft(a); var best := Animal.SPINE; var bl := 9.0
	for q: Array in [[Animal.HEAD, Vector3(0, .26, 0), .16], [Animal.SPINE, Vector3(0, .07, 0), .05], [Animal.HIPS, Vector3.ZERO, .05], [Animal.FOREL, Vector3(.04, -.03, 0), .0], [Animal.FORER, Vector3(-.04, -.03, 0), .0], [Animal.LEGL, Vector3(0, -.08, 0), .0], [Animal.LEGR, Vector3(0, -.08, 0), .0]]:
		var l: float = (a.skel.global_transform * (a.skel.get_bone_global_pose(q[0]) * (q[1] as Vector3))).distance_to(at) - q[2]; if l < bl and not lost.any(func(z: String) -> bool: return q[0] in KIDS[z]): bl = l; best = q[0]
	var jr := a.skel.get_bone_global_rest(best).origin; var iv := Transform3D(Basis(), jr) * (a.skel.global_transform * a.skel.get_bone_global_pose(best)).affine_inverse(); var dr := (iv.basis * g).normalized(); var fr := iv * (at - g.normalized() * 0.5); var h: Dictionary = _tri[a.kind].intersect_ray(fr, dr)
	if h.is_empty(): dr = (jr + Vector3(0, .24 if best == Animal.HEAD else .05, 0) - fr).normalized(); h = _tri[a.kind].intersect_ray(fr, dr)
	if h.is_empty(): return at
	if best == Animal.HEAD and h.normal.z < -0.25 and h.position.y < 0.92: var up: Dictionary = _tri[a.kind].intersect_ray(Vector3(randf_range(-0.13, 0.13), randf_range(0.93, 1.0), -0.9), Vector3(0, 0, 1)); if up: h = up   # лицо не портим: рана уходит на лоб
	var nr: Vector3 = h.normal.normalized(); if nr.dot(dr) > 0.0: nr = -nr
	var o := Kit.kart("c_dslash" if cut else "c_dhole"); o.basis = _up(nr) * Basis(Vector3.UP, randf_range(-0.5, 0.5) if cut else randf() * TAU) * Basis.from_scale(Vector3.ONE * randf_range(0.9, 1.25)); var out := 0.004 if best != Animal.SPINE or armor < 0 else 0.013; o.position = h.position - jr + nr * out; _lay(o, 2); _on(a, best).add_child(o); _wear.append(o)
	if _wear.size() > 16: _wear.pop_front().queue_free()
	return o.global_position
func _finish(a: Animal, d: float) -> void:   # после костей тела: лапы к рукояти, оружие на место
	if other == null and main == null: return
	var sk := a.skel; var g0 := sk.get_bone_global_pose(Animal.SPINE); var ch := g0 * Transform3D(Basis(), Vector3(0, -0.4, 0)); if main: main.visible = on and shown and not away()
	if other: other.visible = on and shown
	for o in _parts: o.visible = shown and not fp
	for o: Node3D in _att.values(): o.visible = shown and not fp
	for o: Node3D in [main, other]: if o is MeshInstance3D: o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if fp else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if not on: return
	var g := ch * _g
	if main and lefty(): g = ch * mirror(_g); g.origin = _near(ch, -1.0, g.origin); main.transform = g; reach(sk, g0, Animal.ARMR, Animal.FORER, -1.0, g.origin)
	elif main: g.origin = _near(ch, 1.0, g.origin); main.transform = g; reach(sk, g0, Animal.ARML, Animal.FOREL, 1.0, g.origin)
	if w in Moves.HOLD:
		var hp := Vector3(0, Moves.HOLD[w], 0); if move == "reload": var u := smoothstep(0.06, 0.20, t / maxf(0.01, spec().get("d", 1.0))) * (1.0 - smoothstep(0.76, 0.91, t / maxf(0.01, spec().get("d", 1.0)))); hp = hp.lerp(Vector3(0.10 + 0.10 * sin(clampf((t / maxf(0.01, spec().get("d", 1.0)) - 0.26) / 0.35, 0.0, 1.0) * PI), 0.13, 0), u if w in Moves.LONG else 0.0)
		if main and not "l" in lost and not "r" in lost: reach(sk, g0, Animal.ARMR, Animal.FORER, -1.0, _near(ch, -1.0, g * hp))
	elif other:
		var o := ch * _o; o.origin = _near(ch, -1.0, o.origin); reach(sk, g0, Animal.ARMR, Animal.FORER, -1.0, o.origin)
		if w == "pistol": var f := -o.basis.z; other.transform = Transform3D(Basis(-o.basis.y, f, o.basis.x), o.origin)
		else: other.transform = o
	if w == "bow" and other: string_(other, Vector3(.006, 0, .092 + .25 * draw) if draw > 0.0 else Vector3(0, 0, .092))
	if skull: skull.scale = Vector3.ONE * (1.0 + 0.06 * sin(t * 3.0 + a._t * 4.0)) * (0.3 + 0.7 * smoothstep(0.10, 0.34, t) if move == "shot" else 1.0); skull.rotation.y = 0.25 * sin(a._t * 1.7)
	if main == null: return
	var q := spec(); var live: bool = "k" in q and t > q.a[0] - 0.03 and t < q.a[1] + 0.03 and not q.get("bash", false); var gt: Transform3D = eyes.main.global_transform if fp and is_instance_valid(eyes) and is_instance_valid(eyes.main) else main.global_transform; if q.get("left", false) and other: gt = eyes.other.global_transform if fp and is_instance_valid(eyes) and is_instance_valid(eyes.other) else other.global_transform
	_trail.add(gt * Vector3(0, Moves.BLADE[w][0], 0), gt * Vector3(0, Moves.BLADE[w][1], 0), live)
static func _near(ch: Transform3D, s: float, p: Vector3) -> Vector3: var sh := ch * Vector3(0.135 * s, 0.5, 0); var v := p - sh; var l := v.length(); return p if l < 0.355 else sh + v * 0.355 / l
static func reach(sk: Skeleton3D, g0: Transform3D, arm: int, fore: int, s: float, to: Vector3) -> void:   # две кости до цели, при нужде лапа чуть вытягивается
	var ua := Vector3(0.10 * s, -0.07, 0); var fa := Vector3(0.090 * s, -0.064, 0); var sh := g0 * sk.get_bone_rest(arm).origin; var v := to - sh; var l := maxf(v.length(), 0.03); var z := clampf(l / 0.222, 1.14, 1.55); var a := ua.length() * z; var b := fa.length() * z; l = clampf(l, absf(a - b) + 0.004, a + b - 0.002); var f := v.normalized()
	var x := (a * a + l * l - b * b) / (2.0 * l); var h := sqrt(maxf(0.0, a * a - x * x)); var pole := g0.basis * Vector3(0.75 * s, -0.75, 0.25); pole = (pole - f * pole.dot(f)).normalized(); var el := f * x + pole * h
	var b0 := g0.basis.orthonormalized(); var r1 := Basis(Quaternion((b0 * ua).normalized(), el.normalized())) * b0; var r2 := Basis(Quaternion((r1 * fa).normalized(), (f * l - el).normalized())) * r1
	sk.set_bone_pose_rotation(arm, (b0.inverse() * r1).get_rotation_quaternion()); sk.set_bone_pose_scale(arm, Vector3.ONE * z); sk.set_bone_pose_rotation(fore, (r1.inverse() * r2).get_rotation_quaternion())
func muzzle() -> Vector3: return eyes.muzzle() if fp and is_instance_valid(eyes) and eyes.visible else barrel(w, main, other)
static func barrel(w: String, main: Node3D, other: Node3D) -> Vector3:
	if w == "staff" and main: return main.global_transform * Vector3(0, .90, 0)
	if w == "shotgun" and main: return main.global_transform * Vector3(-.03, .41, 0)
	if w == "axes" and main: return main.global_transform * Vector3(0, .38, 0)
	if w == "bow" and other: return other.global_transform * Vector3(0, .01, -.10)
	return main.global_transform * Vector3(-0.026, 0.50, 0) if w == "rifle" and main else other.global_transform * Vector3(-0.04, 0.34, 0) if other else Vector3.ZERO
func tip() -> Vector3: return main.global_transform * Vector3(0, Moves.BLADE[w][1] * 0.6, 0) if main else Vector3.ZERO
