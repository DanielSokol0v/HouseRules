class_name Folk extends Node3D
# житель дома: тело, голова, руки, глаза. Моргает, оглядывается на гостей, говорит и машет
const SETS := {"porter": [0.735, Vector3(0.175, 0.655, 0)], "maid": [0.735, Vector3(0.150, 0.655, 0)], "pian": [0.735, Vector3(0.170, 0.655, 0)], "bone": [0.700, Vector3(0.125, 0.585, 0)], "deal": [0.735, Vector3(0.165, 0.655, 0)], "barm": [0.735, Vector3(0.185, 0.655, 0)], "capt": [0.735, Vector3(0.180, 0.655, 0)], "mask": [0.735, Vector3(0.190, 0.655, 0)], "lady": [0.735, Vector3(0.140, 0.655, 0)], "madam": [0.735, Vector3(0.140, 0.655, 0)], "miss": [0.735, Vector3(0.140, 0.655, 0)], "gent": [0.735, Vector3(0.170, 0.655, 0)], "dandy": [0.735, Vector3(0.170, 0.655, 0)], "sir": [0.735, Vector3(0.170, 0.655, 0)]}
var kind := "porter"
var who := ""
var pitch := 1.0
var act := "idle"          # idle, dust, play, sad
var glide := 0.0           # как быстро плывёт: подол и руки отстают
var watch: Variant = null  # точка, куда смотрит
var turn := false          # разворачивается к гостю всем телом
var home_yaw := 0.0
var hush := 0.0            # испуг после крика
var _b: MeshInstance3D
var _h: Node3D
var _e: Node3D
var _j: Node3D
var _a: Array[Node3D] = []
var _t := randf() * 40.0
var _blink := 2.0
var _wave := 0.0
var _say := 0.0
var _len := 0.0
var _l: Label3D
var _peek := Vector2.ZERO
var _next := 0.0
static func part(n: String, under: Node3D, at := Vector3.ZERO) -> MeshInstance3D:
	var o := Kit.kart("c_l" + n); o.layers = 2; under.add_child(o); o.position = at; return o
func _ready() -> void:
	var s: Array = SETS[kind]; _b = part(kind, self); _h = Node3D.new(); _h.position = Vector3(0, s[0], 0); _b.add_child(_h); part(kind + "_h", _h)
	if kind == "bone": _j = part("bone_j", _h, Vector3(0, 0.035, 0.0))
	elif kind != "mask": _e = part("eyes", _h, Vector3(0, 0.150, -0.150))
	for k in 2: var p := Node3D.new(); p.position = s[1] * Vector3([-1, 1][k], 1, 1); _b.add_child(p); part(kind + ["_l", "_r"][k], p); _a.append(p)
	_l = Label3D.new(); _l.font = UI.bold(700); _l.font_size = 44; _l.pixel_size = 0.0026; _l.outline_size = 16; _l.outline_modulate = Color(0.05, 0.02, 0.08, 0.95); _l.modulate = Color("fff2d8"); _l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; _l.shaded = false; _l.width = 720; _l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM; _l.position.y = 1.28; _l.visible = false; add_child(_l)
func talking() -> bool: return _say < _len
func wave() -> void: _wave = 1.6
func startle() -> void: hush = 1.4; _blink = 0.6
func speak(t: String) -> void:
	_l.text = (who + "\n" if who != "" else "") + t; _l.visible = true; _len = 1.6 + t.length() * 0.062; _say = 0.0
	for i in clampi(t.length() / 7, 2, 14):
		if not is_inside_tree() or not is_visible_in_tree(): return
		Snd.at("wood1" if kind == "bone" and i % 2 else "talk%d" % (randi() % 8), self, -4.0, pitch * randf_range(0.92, 1.12)); await get_tree().create_timer(randf_range(0.11, 0.19)).timeout
func _process(d: float) -> void:
	_t += d; _wave = maxf(0.0, _wave - d); hush = maxf(0.0, hush - d); var talk := talking(); _say += d
	if _l.visible: _l.modulate.a = minf(1.0, (_len - _say) * 2.5); _l.outline_modulate.a = _l.modulate.a; _l.visible = _say < _len
	var float_ := 0.0 if kind == "bone" else 0.035 * sin(_t * 1.7) + 0.03; _b.position.y = float_ + (0.10 * sin(minf(1.0, hush) * PI) if hush > 0.4 else 0.0)
	_b.rotation = _b.rotation.lerp(Vector3(-0.16 * glide + 0.02 * sin(_t * 1.1), 0, 0.03 * sin(_t * 0.9)), 1.0 - exp(-5.0 * d)); _b.scale = Vector3.ONE * (1.0 + 0.010 * sin(_t * 2.1))
	# взгляд: гость, а если никого, то просто по сторонам
	var want := _peek; _next -= d
	if _next < 0.0: _next = randf_range(1.6, 5.0); _peek = Vector2(randf_range(-0.7, 0.7), randf_range(-0.12, 0.18))
	if watch is Vector3:
		var g: Vector3 = (watch as Vector3) - _h.global_position; var yw := wrapf(atan2(-g.x, -g.z) - global_rotation.y, -PI, PI); want = Vector2(clampf(yw, -1.15, 1.15), clampf(atan2(g.y, Vector2(g.x, g.z).length()), -0.6, 0.6))
		if turn: rotation.y = lerp_angle(rotation.y, rotation.y + yw, 1.0 - exp(-2.2 * d))
	elif turn: rotation.y = lerp_angle(rotation.y, home_yaw, 1.0 - exp(-1.5 * d))
	if act == "play" and watch == null: want = Vector2(0.10 * sin(_t * 0.9), -0.22)
	var k := 1.0 - exp(-6.0 * d); _h.rotation = Vector3(lerpf(_h.rotation.x, want.y + (0.07 * sin(_t * 13.0) if talk else 0.0), k), lerpf(_h.rotation.y, want.x, k), lerpf(_h.rotation.z, 0.05 * sin(_t * 0.7) + (0.10 * sin(_t * 5.0) if talk else 0.0), k))
	if _e: _blink -= d; _e.scale.y = 1.35 if hush > 0.3 else 0.08 if _blink < 0.10 else 1.0; _e.scale.x = 1.2 if hush > 0.3 else 1.0
	if _blink < 0.0: _blink = randf_range(1.8, 5.5) if randf() > 0.2 else 0.28
	if _j: _j.rotation.x = -0.32 * absf(sin(_say * 15.0)) if talk else -0.03
	for i in 2:
		var s := -1.0 if i == 0 else 1.0; var r := Vector3(0.10 * sin(_t * 1.4 + i), 0, s * (0.16 + 0.04 * sin(_t * 1.3 + i * 2)))
		if act == "play": r = Vector3(1.05 + 0.10 * sin(_t * 7.0 + i * 2.1), s * -0.12 + 0.22 * sin(_t * (1.3 + i * 0.4)), s * 0.12)
		elif act == "deal": r = Vector3(0.95 + 0.18 * sin(_t * 2.2 + i * 2.6), s * -0.30 + 0.25 * sin(_t * 1.1 + i), s * 0.10)
		elif act == "dust" and i == 1: r = Vector3(1.9 + 0.30 * sin(_t * 9.0), 0.35 * sin(_t * 4.5), 0.2)
		elif talk: r = Vector3(0.75 + 0.35 * sin(_t * 4.0 + i * 2.4), 0, s * (0.35 + 0.2 * sin(_t * 3.1 + i)))
		if _wave > 0.0 and i == 0: r = Vector3(0.25, 0, -2.45 + 0.35 * sin(_t * 12.0))
		if hush > 0.3: r = Vector3(0.6, 0, s * 2.1)
		r.x -= glide * 0.5; _a[i].rotation = _a[i].rotation.lerp(r, 1.0 - exp(-11.0 * d))
