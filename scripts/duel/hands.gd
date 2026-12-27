class_name FightHands extends Node3D
# свои лапы и оружие, как их видит боец из глаз: висят на камере, приём берут у FightRig
var a: Animal
var r: FightRig
var _sig := ""
var _sk := {}                # "r", "l": скелет одной лапы, остальное тело стянуто в плечо
var _brace := {}
var main: Node3D
var other: Node3D
var _aim := 0.0
var _bowup := 0.0
var _kick := 0.0
var _last := 0.0
var _sway := Vector2.ZERO
var _was := Vector2.ZERO
const SHOULDER := Vector3(.20, -.31, -.10)
func _init(an: Animal, rig: FightRig) -> void: a = an; r = rig; process_priority = 100; scale = Vector3.ONE * 0.4   # ближе и мельче: на экране так же, а в стены не лезет
func _build() -> void:
	for c in get_children(): c.queue_free()
	_sk.clear(); _brace.clear(); main = null; other = null
	for q: String in ["r", "l"]: if not q in r.lost: _arm(q)
	if r.main: main = _copy(r.main)
	var l := OmniLight3D.new(); l.light_cull_mask = 2; l.omni_range = 1.6; l.omni_attenuation = 0.35; l.light_energy = 0.10; l.light_color = Color("ffe6cc"); l.light_specular = 0.2; l.shadow_enabled = false; l.position = Vector3(0, 0.12, 0.15); add_child(l)   # подсветка: экранные тени у самой камеры глухие
	if r.other: other = _copy(r.other)
func _copy(n: Node3D) -> Node3D: var o: Node3D = n.duplicate(); add_child(o); o.visible = true; _calm(o); return o
static func _calm(n: Node) -> void:
	if n is GeometryInstance3D: n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children(): _calm(c)
func _arm(q: String) -> void:
	var sk := Skeleton3D.new(); add_child(sk); var own: Array = FightRig.KIDS[q]
	for i in 16: sk.add_bone(a.skel.get_bone_name(i)); sk.set_bone_pose_scale(i, Vector3.ONE * (1.0 if i in own else 0.001))
	for m: MeshInstance3D in [a.mesh, a.fur]:
		if m == null or (m == a.fur and not (Animal.fluffy and a.fluff)): continue
		var n := MeshInstance3D.new(); n.mesh = m.mesh; sk.add_child(n); n.skeleton = NodePath(".."); n.skin = m.skin; n.layers = m.layers; n.custom_aabb = AABB(Vector3.ONE * -1.5, Vector3.ONE * 3.0)
		for s in m.mesh.get_surface_count(): n.set_surface_override_material(s, m.get_surface_override_material(s))
	_sk[q] = sk; var ba := BoneAttachment3D.new(); sk.add_child(ba); ba.bone_name = sk.get_bone_name(own[1]); var o := Kit.kart("c_%sbrac%s%d" % [r.pre, "l" if q == "r" else "r", r.armor]); o.position = -a.skel.get_bone_global_rest(own[1]).origin; ba.add_child(o); FightRig._lay(o, 2); _calm(sk)
func _reach(q: String, to: Vector3) -> void:   # две кости от плеча за кадром до рукояти
	if not q in _sk: return
	var s := 1.0 if q == "r" else -1.0; var sh := SHOULDER * Vector3(s, 1, 1); var sk: Skeleton3D = _sk[q]; var ua := Vector3(0.10 * s, -0.07, 0); var fa := Vector3(0.090 * s, -0.064, 0); var v := to - sh; var f := v.normalized(); var z := clampf(v.length() / 0.222, 0.86, 1.3)
	if v.length() > 0.285: sh = to - f * 0.285; v = to - sh   # далеко тянется: плечо идёт следом
	var x := ua.length() * z; var y := fa.length() * z; var l := clampf(v.length(), absf(x - y) + 0.004, x + y - 0.002); var e := (x * x + l * l - y * y) / (2.0 * l); var h := sqrt(maxf(0.0, x * x - e * e)); var pole := Vector3(0.8 * s, -0.7, 0.2); pole = (pole - f * pole.dot(f)).normalized(); var el := f * e + pole * h
	var b1 := Basis(Quaternion(ua.normalized(), el.normalized())); var b2 := Basis(Quaternion((b1 * fa).normalized(), (f * l - el).normalized())) * b1; var own: Array = FightRig.KIDS[q]
	for i in 16: if not i in own: sk.set_bone_pose_position(i, sh)
	sk.set_bone_pose_position(own[0], sh); sk.set_bone_pose_rotation(own[0], b1.get_rotation_quaternion()); sk.set_bone_pose_scale(own[0], Vector3.ONE * z)
	sk.set_bone_pose_position(own[1], sh + el); sk.set_bone_pose_rotation(own[1], b2.get_rotation_quaternion()); sk.set_bone_pose_scale(own[1], Vector3.ONE * z)
static func view(g: Transform3D) -> Transform3D: return Transform3D(g.basis, Vector3(g.origin.x, -0.20 + (g.origin.y - 0.40) * 0.75, g.origin.z - 0.13))   # из осей зверя в оси взгляда
func _process(d: float) -> void:
	if not is_instance_valid(a) or a.rig != r: visible = false; return
	visible = r.fp and r.on and not r.move in ["die", "down"]; if not visible: return
	var sig := str(r.w, r.armor, r.lost, r.main != null, r.other != null); if sig != _sig: _sig = sig; _build()
	_aim = move_toward(_aim, 1.0 if r.aim and not r.hip else 0.0, d * 7.0); if r.move == "shot" and (_last > r.t or _last == 0.0): _kick = 1.0
	_last = r.t if r.move == "shot" else 0.0; _kick *= exp(-14.0 * d); var u := smoothstep(0.0, 1.0, _aim); var cam: Node3D = get_parent(); var now := Vector2(cam.global_rotation.y, cam.global_rotation.x); var dv := Vector2(angle_difference(_was.x, now.x), now.y - _was.y); _was = now
	_sway = _sway.lerp((dv / maxf(d, 0.001)).limit_length(6.0) * 0.006, 1.0 - exp(-10.0 * d)); position = Vector3(_sway.x, -_sway.y - absf(sin(a._step)) * 0.010 * clampf(a.speed / 3.0, 0.0, 1.0), 0) * 0.4; rotation = Vector3(-_sway.y, _sway.x, 0) * 0.8
	var ch := a.skel.get_bone_global_pose(Animal.SPINE).orthonormalized() * Transform3D(Basis(), Vector3(0, -0.4, 0)); var side := "l" if r.lefty() else "r"; var gun := Basis(Vector3.DOWN, Vector3.FORWARD, Vector3.RIGHT)   # ствол вперёд, прицел вверх
	if main:
		var g := view(ch * (FightRig.mirror(r._g) if side == "l" else r._g))
		if r.w in Moves.LONG and r.move in ["", "shot", "reload"]:
			var hip := Transform3D(Basis(Vector3.RIGHT, 0.06) * Basis(Vector3.UP, 0.10) * gun, Vector3(0.115, -0.165, -0.30))
			if r.move == "reload": var v := smoothstep(0.0, 0.13, r.t / r.spec().d) * (1.0 - smoothstep(0.83, 0.98, r.t / r.spec().d)); hip = Transform3D(Basis(Vector3.FORWARD, -0.5 * v) * Basis(Vector3.RIGHT, 0.28 * v) * hip.basis, hip.origin + Vector3(-0.02, -0.02, 0.03) * v)
			g = hip.interpolate_with(Transform3D(gun, Vector3(0, -0.074 if r.w == "rifle" else -0.064, -0.33)), u); var kk := _kick * (1.0 if r.w == "rifle" else 3.2); g.origin += Vector3(0, 0.006, 0.030) * kk; g.basis = Basis(Vector3.RIGHT, 0.05 * kk * (1.0 - 0.6 * u)) * g.basis
		if r.w == "staff" and r.move in ["", "shot", "reload"]:   # череп на виду, при выстреле посох клюёт вперёд
			var ch_ := smoothstep(0.0, 0.2, r.t / r.spec().d) * (1.0 - smoothstep(0.8, 1.0, r.t / r.spec().d)) if r.move == "reload" else 0.0
			g = Transform3D(Moves.frame(Vector3(-0.10, lerpf(0.80, 0.62, u) - 0.42 * _kick + 0.15 * ch_, -0.62), Vector3.RIGHT), Vector3(0.20 - 0.03 * u, -0.27 + 0.05 * ch_, -0.36 - 0.10 * _kick))
		if r.w == "bow":   # лук в левой лапе чуть накрест, стрела ложится на тетиву
			var up_ := smoothstep(0.0, 0.25, r.draw) if r.aim else 0.0; var rest := Transform3D(Basis(Vector3.BACK, 0.75) * Basis(Vector3.UP, 0.25), Vector3(-0.15, -0.20, -0.36)); var o := rest.interpolate_with(Transform3D(Basis(Vector3.BACK, 0.30), Vector3(-0.045, -0.075, -0.40)), maxf(up_, _bowup)); _bowup = move_toward(_bowup, 1.0 if r.aim or r.move == "shot" else 0.0, d * 6.0)
			o.origin += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.0012 * smoothstep(0.9, 1.0, r.draw) + Vector3(0, 0, -0.03) * _kick; if other: other.transform = o; FightRig.string_(other, Vector3(.006, 0, .092 + .20 * r.draw))
			var nk := o * Vector3(.012, .006, .10 + .20 * r.draw); var nd := (o * Vector3(.014, .014, -.02) - nk).normalized(); var held := Transform3D(Moves.frame(nd, Vector3.RIGHT), nk); var low_ := Transform3D(Moves.frame(Vector3(-0.35, 0.30, -0.9), Vector3.RIGHT), Vector3(0.17, -0.24, -0.24)); g = low_.interpolate_with(held, _bowup); if r.move == "reload": g.origin += Vector3(0.05, 0.05, 0.25) * sin(clampf(r.t / 0.9, 0.0, 1.0) * PI)
			_reach("l", o.origin)
		main.visible = not r.away(); main.transform = g; _reach(side, g.origin)
		if r.w in Moves.HOLD and not "l" in r.lost and not "r" in r.lost:
			var hp := Vector3(0, Moves.HOLD[r.w], 0); if r.move == "reload": var v := (smoothstep(0.06, 0.20, r.t / r.spec().d) * (1.0 - smoothstep(0.76, 0.91, r.t / r.spec().d)) if r.w in Moves.LONG else 0.0); hp = hp.lerp(Vector3(0.10 + 0.10 * sin(clampf((r.t / r.spec().d - 0.26) / 0.35, 0.0, 1.0) * PI), 0.13, 0), v)
			_reach("l", g * hp)
		elif not other: _reach("l" if side == "r" else "r", Vector3(-0.22 if side == "r" else 0.22, -0.34, -0.26))
	elif not other: _reach("r", Vector3(0.16, -0.24, -0.30)); _reach("l", Vector3(-0.16, -0.24, -0.30))
	if other:
		if r.w == "bow": pass
		elif r.w == "axes": var o := view(ch * r._o); other.transform = o; _reach("l", o.origin)
		elif r.w == "pistol":
			var rel := smoothstep(0.0, 0.2, r.t) * (1.0 - smoothstep(r.spec().d - 0.3, r.spec().d, r.t)) if r.move == "reload" else 0.0; var hip := Transform3D(Basis(Vector3.RIGHT, 0.05 + 0.7 * rel) * Basis(Vector3.UP, -0.08), Vector3(-0.14, -0.15 - 0.05 * rel, -0.36)); var o := hip.interpolate_with(Transform3D(Basis(), Vector3(0.005, -0.112, -0.47)), u)
			o.basis = Basis(Vector3.RIGHT, 0.35 * _kick) * o.basis; o.origin.z += 0.05 * _kick; other.transform = Transform3D(Basis(-o.basis.y, -o.basis.z, o.basis.x), o.origin); _reach("l", o.origin)
		else: var o := view(ch * r._o); o.origin += Vector3(-0.08, -0.13 if not r.block else -0.10, -0.06); other.transform = o; _reach("l", o.origin)
func muzzle() -> Vector3:
	if r.w in ["staff", "shotgun", "axes", "bow"]: return FightRig.barrel(r.w, main, other)
	return main.global_transform * Vector3(-0.026, 0.50, 0) if r.w == "rifle" and main else other.global_transform * Vector3(-0.04, 0.34, 0) if other else global_position
