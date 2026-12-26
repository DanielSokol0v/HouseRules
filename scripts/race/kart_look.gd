class_name KartLook extends Node3D
# вид машины: кузов, колёса, крыло, зверь за рулём, искры и огонь
const SEAT := {"coffin": Vector3(0, 0.46, 0.155), "tub": Vector3(0, 0.54, 0.10), "chair": Vector3(0, 0.50, 0.285), "bus": Vector3(0, 0.525, 0.175), "van": Vector3(0, 0.55, 0.175), "hunt": Vector3(0, 0.47, 0.175), "ship": Vector3(0, 0.47, 0.175), "clown": Vector3(0, 0.47, 0.235), "melon": Vector3(0, 0.48, 0.225)}
const SIT := 0.163   # на столько тело в позе водителя выше своего нуля
const R := {"cart": 0.29, "pump": 0.26, "spool": 0.25, "tire": 0.28, "helm": 0.29, "ball": 0.27, "melon": 0.285}
const HALF := {"cart": 0.10, "pump": 0.13, "spool": 0.13, "tire": 0.085, "helm": 0.08, "ball": 0.20, "melon": 0.09}   # половина толщины колеса
const TURN := 0.24   # наибольший поворот передних колёс
const SPARKS := [Color(0.35, 1.0, 0.6), Color(1.0, 0.75, 0.2), Color(0.85, 0.35, 1.0)]
static var _soul: ShaderMaterial
var parts := [0, 0, 0]
var kind := "rat"
var rider: Animal
var car := Node3D.new()      # всё, что кренится
var wheels: Array[Node3D] = []
var wing: Node3D
var lean := 0.0
var spin := 0.0
var yawn := 0.0              # на сколько корпус повёрнут в заносе
var _pivots: Array[Node3D] = []
const EXTRA := {"clown": ["ka_key", Vector3(0, 0.55, 1.16)], "hunt": ["ka_dish", Vector3(0.05, 0.93, 0.84)]}   # то, что крутится само
var rim := Node3D.new()
var _sway: Array[MeshInstance3D] = []
var _turn: MeshInstance3D
var _pl := Vector3.ZERO       # куда тянет висячее, пружина
var _pv := Vector3.ZERO
var _bob := 0.0
var _w := 0.0
var sparks: Array[GPUParticles3D] = []
var flames: Array[GPUParticles3D] = []
var dust: GPUParticles3D
var _sig := -1
static func make(k: String, p: Array) -> KartLook: var o := KartLook.new(); o.kind = k; o.parts = p; return o
func _ready() -> void:
	add_child(car); dress(parts); rider = Animal.make(kind); car.add_child(rider); rider.mood = "drive"; rider.mesh.layers = 1; _seat()
func _seat() -> void: rider.position = SEAT[Parts.BODY[parts[0]][0]] - Vector3(0, SIT, 0); rider.scale = Vector3.ONE * 0.92
func dress(p: Array) -> void:
	parts = p; for c in car.get_children(): if c != rider: c.queue_free()
	wheels.clear(); _pivots.clear(); sparks.clear(); flames.clear(); var b: String = Parts.BODY[p[0]][0]; var wn: String = Parts.WHEEL[p[1]][0]; _sway.clear(); _turn = null; var bm := Kit.kart("kb_" + b); car.add_child(bm); _sway.append(bm)
	if b in EXTRA: _turn = Kit.kart(EXTRA[b][0]); _turn.position = EXTRA[b][1]; car.add_child(_turn)
	rim = Node3D.new(); rim.position = SEAT[b] + Vector3(0, 0.235, -0.185); var ps := Kit.kart("ka_post"); ps.position = rim.position; car.add_child(ps); if b == "ship": _ghost(ps)
	rim.rotation.x = -0.55; rim.scale = Vector3.ONE * 0.84; var rm := Kit.kart("kb_helm" if b == "ship" else "kb_rim"); rm.rotation.x = 0.0; rim.add_child(rm); if b == "ship": _ghost(rm)
	car.add_child(rim)
	var gh := b == "ship"
	for z in [-0.55, 0.55]:
		var wx: float = KartFit.X[b][wn][0 if z < 0 else 1]   # вплотную к кузову, числа считает tests/kart_fit.gd
		var ax := Kit.kart("ka_axle"); ax.scale.x = wx; ax.position = Vector3(0, R[wn], z); car.add_child(ax); if gh: _ghost(ax)
		for x in [-1, 1]: var br := Kit.kart("ka_brk"); br.position = Vector3(x * minf(0.40, wx - HALF[wn] - 0.06), R[wn], z); car.add_child(br); if gh: _ghost(br)
		for x in [-1, 1]:
			var pv := Node3D.new(); pv.position = Vector3(x * wx, R[wn], z); car.add_child(pv); var sp := Node3D.new(); pv.add_child(sp); var m := Kit.kart("kw_" + wn); m.rotation.y = 0.0 if x > 0 else PI; sp.add_child(m); wheels.append(sp); if gh: _ghost(m)
			if z < 0: _pivots.append(pv)
	wing = Node3D.new(); wing.position = Vector3(0, 1.15, 0.62); var wm := Kit.kart("kg_" + Parts.WING[p[2]][0]); wing.add_child(wm); _sway.append(wm); wing.scale = Vector3.ONE * 0.01; wing.visible = false; car.add_child(wing)
	for x in [-1, 1]:
		var g := Gfx.sparks(26, 0.32, Vector3(0.05, 0.02, 0.05), Vector3(x * 0.6, 0.7, 1.0), 4.5, 0.17, Color.WHITE, Vector3(0, -7, 0)); g.position = Vector3(x * 0.62, 0.07, 0.66); g.emitting = false; g.preprocess = 0.0; car.add_child(g); sparks.append(g)
		var f := Gfx.sparks(26, 0.20, Vector3(0.03, 0.03, 0.03), Vector3(0, 0.25, 1.0), 5.0, 0.30, Color(1.0, 0.55, 0.15) * 1.6); f.position = Vector3(x * 0.26, 0.55, 1.10); f.emitting = false; f.preprocess = 0.0; car.add_child(f); flames.append(f)
	if rider: _seat()
static func _ghost(m: MeshInstance3D) -> void: for i in m.mesh.get_surface_count(): m.set_surface_override_material(i, Kit.phantom(Color("38ff9a"), 1.5))
func tint(l: int) -> void:   # цвет искр
	if l == _sig: return
	_sig = l; for g in sparks: g.emitting = l > 0; (g.process_material as ParticleProcessMaterial).color = SPARKS[clampi(l - 1, 0, 2)] * 1.3
static var _rage: ShaderMaterial
func skin(mode: int) -> void:   # 0 обычный, 1 полнолуние, 2 плащ призрака, 3 безумие
	if mode == _skin: return
	_skin = mode; if _soul == null: _soul = ShaderMaterial.new(); _soul.shader = load("res://shaders/race_aura.gdshader")
	if _rage == null: _rage = ShaderMaterial.new(); _rage.shader = load("res://shaders/race_rage.gdshader")
	for n in car.find_children("*", "MeshInstance3D", true, false):
		if n == rider._blob: continue
		n.material_overlay = _soul if mode == 1 else _rage if mode == 3 else null; n.transparency = 0.78 if mode == 2 else 0.0
var _skin := 0
var _vel := Vector3.ZERO
var _g := Vector2.ZERO
var _gv := Vector2.ZERO
var _lf := 0.0
var _flip := 0.0
var _pop := 0.0              # сжатие после приземления
var _popv := 0.0
var size := 1.0
var win := false
func bounce(v: float) -> void: _popv -= v
func drive(d: float, speed: float, steer: float, drift: int, k: Dictionary) -> void:
	_w += speed * d / 0.27; for w in wheels: w.rotation.x = -_w
	var st: float = clampf(steer, -1, 1)
	for p in _pivots: p.rotation.y = lerp_angle(p.rotation.y, -st * TURN if drift == 0 else clampf(drift * 0.3 - st * 0.16, -TURN, TURN), 1.0 - exp(-14.0 * d))
	rim.rotation.z = lerpf(rim.rotation.z, -(st * 1.5 + drift * 0.5), 1.0 - exp(-12.0 * d))
	# перегрузка: ускорение машины в её осях, водитель на пружине
	var v: Vector3 = k.get("vel", Vector3.ZERO); var a := (v - _vel) / maxf(d, 0.004); _vel = v; var la := global_basis.inverse() * a if is_inside_tree() else a; var tg := Vector2(clampf(la.x / 26.0 * -1.0, -1.2, 1.2), clampf(la.z / 22.0 * -1.0, -1.2, 1.2)); _gv += ((tg - _g) * 150.0 - _gv * 15.0) * minf(d, 0.03); _g += _gv * minf(d, 0.03); _g = _g.clamp(Vector2(-1.3, -1.3), Vector2(1.3, 1.3))
	var pt := Vector3(clampf(-la.x / 20.0, -1.3, 1.3), clampf(-la.y / 40.0, -0.6, 0.6), clampf(-la.z / 20.0, -1.3, 1.3) + clampf(speed / 24.0, -0.4, 1.4) * 0.55); _pv += ((pt - _pl) * 70.0 - _pv * 3.6) * minf(d, 0.03); _pl = (_pl + _pv * minf(d, 0.03)).limit_length(2.0); for w in _sway: w.set_instance_shader_parameter("pull", _pl)
	if _turn: _turn.rotate_object_local(Vector3.BACK if _turn.name == "ka_key" else Vector3.UP, d * (2.0 + absf(speed) * 0.35 if _turn.name == "ka_key" else 2.2))
	_lf = lerpf(_lf, clampf(-v.y / 9.0, -0.5, 1.0) if k.get("air", false) else 0.0, 1.0 - exp(-10.0 * d)); _popv += (-_pop * 320.0 - _popv * 17.0) * minf(d, 0.03); _pop = clampf(_pop + _popv * minf(d, 0.03), -0.35, 0.3)
	yawn = lerpf(yawn, -drift * (0.42 + 0.14 * st * drift), 1.0 - exp(-9.0 * d)); lean = lerpf(lean, clampf(st * speed / 24.0, -1, 1) * 0.07 + drift * 0.06, 1.0 - exp(-8.0 * d)); _bob += d * speed * 1.3
	car.rotation = Vector3(_g.y * 0.07, yawn + spin, lean); var shake: float = (0.022 if k.get("off", false) else 0.004) * clampf(speed / 10.0, 0.0, 1.0); car.position.y = absf(sin(_bob)) * shake; if k.get("off", false): car.rotation.z += sin(_bob * 0.7) * 0.02
	car.scale = Vector3(1.0 - _pop * 0.5, 1.0 + _pop, 1.0 - _pop * 0.5) * size
	var tk: float = k.get("trick", 0.0); var no: int = k.get("no", 0)
	if tk > 0.0:   # трюк: машина делает оборот
		var u := smoothstep(0.0, 1.0, 1.0 - tk / 0.75) * TAU
		match no:
			0: car.rotation.y += u
			1: car.rotation.x += u; car.position.y += 0.5 * sin(u * 0.5)
			2: car.rotation.z += u; car.position.y += 0.6 * sin(u * 0.5)
			3: car.rotation.y += sin(u) * 0.7; car.rotation.x += 0.35 * sin(u * 0.5)
	var hit: float = k.get("stun", 0.0); spin = spin + d * 15.0 if hit > 0.0 else lerpf(wrapf(spin, -PI, PI), 0.0, 1.0 - exp(-9.0 * d))
	rider.side = lerpf(rider.side, clampf(st * 0.9 + drift * 0.45, -1.2, 1.2), 1.0 - exp(-11.0 * d)); rider.speed = 0.0; rider.g = _g; rider.lift = _lf; rider.look.x = lerpf(rider.look.x, k.get("glance", 0.0), 1.0 - exp(-8.0 * d))
	rider.mood = "drivehit" if hit > 0.0 else "trick%d" % no if tk > 0.08 else "drivewin" if win else "drive"
	var gl: bool = k.get("glide", false); wing.visible = gl or wing.scale.x > 0.05; wing.scale = Vector3.ONE * lerpf(wing.scale.x, 1.0 if gl else 0.01, 1.0 - exp(-13.0 * d)); wing.rotation.z = -st * 0.22; car.rotation.z += st * 0.25 if gl else 0.0
	var fire: bool = k.get("boost", false); for f in flames: f.emitting = fire
