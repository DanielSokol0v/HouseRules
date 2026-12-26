class_name Madness extends Node3D
# карта «Безумие»: Хохотун закручивает, тянет и гнёт мир. Всё считается от времени заезда, поэтому у всех одинаково. Формула та же, что в shaders/warp.gdshaderinc
const WAVE := 11.0
const FROM := 21.0
static var skip := 0.0        # для проверок: начать с этой секунды
# закрутка, изгиб вбок, изгиб вверх, растяжение, волна, дыхание
const HOW := [[1.5, 0.0, 0.10, 0.10, 0.2, 0.05], [0.5, 0.34, 0.05, 0.0, 0.5, 0.05], [0.3, 0.0, 0.42, 0.25, 0.3, 0.10], [-1.9, -0.12, 0.0, 0.0, 0.4, 0.08], [0.4, -0.36, -0.10, 0.45, 0.8, 0.04], [2.6, 0.15, 0.22, 0.2, 0.3, 0.16], [-0.8, 0.0, -0.22, 0.6, 1.2, 0.10]]
const WORDS := ["СТЕНЫ ДЫШАТ", "ПРЯМО - ЭТО КУДА?", "ДОРОГА СМОТРИТ НА ВАС", "ХА-ХА-ХА-ХА", "ЭТОГО ПОВОРОТА НЕ БЫЛО", "НЕ МОРГАЙТЕ", "ВЫ ТУТ УЖЕ ПРОЕЗЖАЛИ"]
var race: Race
var big := Clown.new()
var lv := 0.0
var c := Vector3.ZERO
var f := Vector3.FORWARD
var tw := 0.0
var bd := Vector4.ZERO
var br := 0.0
var _ov := ColorRect.new()
var _om := ShaderMaterial.new()
var _said := -1
var _p := Vector3.ZERO
var _in := 0.0
var _lamps: Array = []
var _own := 0.0
func _ready() -> void:
	add_child(big); big.visible = false; big.scale = Vector3.ONE * 5.0; big.light.omni_range = 30.0
	_om.shader = load("res://shaders/mad.gdshader"); _om.set_shader_parameter("noise", Gfx.noise()); _ov.material = _om; _ov.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _ov.mouse_filter = Control.MOUSE_FILTER_IGNORE; race.ui.add_child(_ov); race.ui.move_child(_ov, 0)
	for o in race.place.find_children("*", "OmniLight3D", true, false): _lamps.append([o, (o as Node3D).global_position])
	for o in race.place._world.find_children("*", "GeometryInstance3D", true, false): (o as GeometryInstance3D).set_instance_shader_parameter("warped", 1.0); o.extra_cull_margin = 120.0
func _exit_tree() -> void:
	off(); if is_instance_valid(_ov): _ov.queue_free()
static func off() -> void: for n: String in ["mad_c", "mad_f", "mad_b", "mad_t"]: RenderingServer.global_shader_parameter_set(n, Vector4.ZERO)
static func level(t: float) -> float: return 0.0 if t < 17.0 else smoothstep(17.0, FROM, t) * lerpf(0.6, 1.0, clampf((t - FROM) / 70.0, 0.0, 1.0))
func warp(p: Vector3) -> Vector4:   # новое место и угол закрутки
	var r := f.cross(Vector3.UP).normalized(); var u := r.cross(f); var d := p - c; var z := d.dot(f); var x := d.dot(r); var y := d.dot(u); var q := maxf(0.0, absf(z) - 9.0); var a := tw * q * q / (24.0 * (q + 30.0)); var t := race.clock
	var g := 1.0 + br * sin(z * 0.16 - t * 3.0) * minf(q / 20.0, 1.0); var vx := (x * cos(a) - y * sin(a)) * g; var vy := (x * sin(a) + y * cos(a)) * g; var k := q * q / (q + 50.0)
	vx += bd.x * k; vy += bd.y * k + bd.w * sin(z * 0.09 - t * 2.2) * minf(q / 25.0, 1.0) * 3.0; z += signf(z) * q * bd.z; var o := c + r * vx + u * vy + f * z; return Vector4(o.x, o.y, o.z, a)
func shift(n: Node3D) -> void:   # поставить вещь туда, куда уехала дорога
	if lv <= 0.0: return
	var w := warp(n.global_position); n.global_position = Vector3(w.x, w.y, w.z); if absf(w.w) > 0.001: n.global_basis = Basis(f, w.w) * n.global_basis
func tick(d: float) -> void:
	var t := race.clock + skip if race.phase in ["run", "end"] else 0.0; lv = level(t); if race.phase == "end": lv *= 0.35
	var k: Kart = race.my if race.my else (race.order()[0] if race.karts.size() else null); if k == null: return
	c = k.position; var o := race.place.track.spot(k.at.w, k.at.s + 3.0); f = f.lerp(o.t, 1.0 - exp(-5.0 * d)).normalized() if f.dot(o.t) > -0.5 else o.t
	var h: Array = [0, 0, 0, 0, 0, 0]
	if t > FROM:
		var u := (t - FROM) / WAVE; var i := int(u); var b := smoothstep(0.0, 0.22, u - i); var A: Array = HOW[(i - 1 + HOW.size() * 9) % HOW.size()] if i > 0 else h; var B: Array = HOW[i % HOW.size()]; h = []; for q in 6: h.append(lerpf(A[q], B[q], b) * lv * (0.85 + 0.15 * sin(t * 0.9 + q)))
		if i != _said and race.phase == "run":
			_said = i; if i > 0: Snd.play("r_mad", -5.0, randf_range(0.8, 1.1)); race.ui.banner(WORDS[i % WORDS.size()], Color("ff4a4a"))
			if i in [1, 4, 8]: race.say("d%d" % {1: 3, 4: 4, 8: 5}[i])
	tw = h[0]; bd = Vector4(h[1], h[2], h[3], h[4]); br = h[5]; if k.at.flag & 2: bd.y *= 0.4
	_own = lerpf(_own, 1.0 if k.fury > 0.0 else k.mad * 0.7, 1.0 - exp(-5.0 * d)); RenderingServer.global_shader_parameter_set("mad_c", Vector4(c.x, c.y, c.z, 1.0)); RenderingServer.global_shader_parameter_set("mad_f", Vector4(f.x, f.y, f.z, tw)); RenderingServer.global_shader_parameter_set("mad_b", bd); RenderingServer.global_shader_parameter_set("mad_t", Vector4(race.clock, lv, br, _own))
	_om.set_shader_parameter("own", _own); _om.set_shader_parameter("lv", lv); _ov.visible = lv + _own > 0.02 and race.phase in ["run", "end"]
	for q: Array in _lamps: if (q[1] as Vector3).distance_squared_to(c) < 4900.0: var w := warp(q[1]); q[0].global_position = Vector3(w.x, w.y, w.z)
	for q: Kart in race.karts.values(): if q != k and q.look: shift(q.look)
	_giant(d, t, k)
func _giant(d: float, t: float, k: Kart) -> void:   # великан: выходит в начале, потом через волну лезет крутить мир руками
	var u := fposmod(t - FROM, WAVE * 2.0); var first := t > 13.0 and t < FROM + 2.0; var on := race.phase == "run" and (first or t > FROM + WAVE and u < 4.2) and k.lost <= 0.0; _in = move_toward(_in, 1.0 if on else 0.0, d * 1.1); big.visible = _in > 0.01; big.show = smoothstep(0.0, 0.5, _in); if not big.visible: _p = Vector3.ZERO; return
	var o := race.place.track.spot(0, race.place.track.along(k.at) + 27.0 + 26.0 * (1.0 - smoothstep(0.0, 1.0, _in))); var to := o.p + Vector3(0, 1.4 + 0.5 * sin(t * 1.7), 0); _p = to if _p == Vector3.ZERO or _p.distance_to(to) > 60.0 else _p.lerp(to, 1.0 - exp(-7.0 * d)); var w := warp(_p); big.position = Vector3(w.x, w.y, w.z)
	var g := race.cam.position - big.position; big.rotation = Vector3(0, atan2(-g.x, -g.z), 0); if t > FROM: big.rotate(f, w.w * 0.5)
	big.look_at_pos = race.cam.global_position; big.target_evil = 0.0 if t < 19.0 else 1.0; big.pose = "bow" if t < 15.0 else "laugh" if t < 19.0 else "scare" if fposmod(t, 2.0) < 1.2 else "laugh"; big.talk = race.ref.talk; big.vow = race.ref.vow
	if first and t > 13.4: race._once("d1", "d1")
	if first and t > 19.0: race._once("d2", "d2")
	if race._line and (first or on): big.target_evil = big.target_evil if t > 19.0 else 0.0
func eye(k: Kart) -> void:   # проехал по красному глазу: быстрее, но голова кругом
	k.give(1.5, 1.45); add(k, 0.34)
func add(k: Kart, v: float) -> void:
	if k.fury > 0.0 or k.done or k.star > 0.0: return
	k.mad += v; if k == race.my: Snd.play("r_mad", -8.0, 1.0 + k.mad * 0.5)
	if k.mad >= 1.0:
		k.mad = 0.0; k.fury = 6.0; race._snd("v_laugh2", k, 0.0); race.boom("laugh", k.position); if k == race.my: race.ui.banner("БЕЗУМИЕ!", Color("ff2030"))
