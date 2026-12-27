class_name Animal extends Node3D
# Чиби-зверь: модель, лицо и все движения (считаются кодом, поэтому легко смешиваются и ничего не весят по сети)

const KINDS: Array[String] = ["rat", "ox", "tiger", "rabbit", "dragon", "snake", "horse", "goat", "monkey", "rooster", "dog", "pig"]
const RU := {"rat": "Крыса", "ox": "Бык", "tiger": "Тигр", "rabbit": "Кролик", "dragon": "Дракон", "snake": "Змея", "horse": "Лошадь", "goat": "Коза", "monkey": "Обезьяна", "rooster": "Петух", "dog": "Собака", "pig": "Свинья"}
const TINT := {"rat": "9aa3b5", "ox": "8a5a3c", "tiger": "f59a3c", "rabbit": "f7a8c4", "dragon": "3fae7a", "snake": "8fcf4e", "horse": "c98a52", "goat": "e8c88a", "monkey": "b06a42", "rooster": "e2604a", "dog": "e7b36a", "pig": "f7a9b4"}
const FUR := {"rat": "9aa3b5", "ox": "8a5a3c", "tiger": "f59a3c", "rabbit": "fbf3ee", "dragon": "3fae7a", "snake": "8fcf4e", "horse": "c98a52", "goat": "f1ece2", "monkey": "f3cfa6", "rooster": "fff8ec", "dog": "e7b36a", "pig": "f7a9b4"}
const IRIS := {"rat": "3a2418", "ox": "3a2418", "tiger": "4f8a2f", "rabbit": "a8324a", "dragon": "c8791a", "snake": "d8a015", "horse": "3a2418", "goat": "b8862c", "monkey": "3a2418", "rooster": "6b3a18", "dog": "3a2418", "pig": "2f4f8a"}
enum {HIPS, SPINE, HEAD, EARL, EARR, JAW, ARML, FOREL, ARMR, FORER, LEGL, FOOTL, LEGR, FOOTR, TAIL1, TAIL2}
static var _bones: Array
static var _dolls := {}
var doll := {}               # кукла «Приключения»: свои суставы и лицо
var mean := 0.0              # злой прищур, 0..1

var kind := "rat"
var speed := 0.0            # м/с по земле
var side := 0.0             # -1..1, шаг вбок
var g := Vector2.ZERO        # перегрузка за рулём: вбок и вперёд-назад, -1..1
var lift := 0.0              # невесомость в прыжке
var in_air := false
var rise := 0.0
var look := Vector2.ZERO    # поворот головы: x вбок, y вверх, радианы
var mood := "idle"          # idle sit fear cower wave dance point cheer lean
var talk := 0.0             # громкость голоса 0..1
var manner := 1             # как говорит: 0 шёпот, 1 обычно, 2 крик
var _tk := 0.0
var _shout := 0.0
var _hush := 0.0
var torch := false          # лапа с фонариком вытянута вперёд
var pull := 0.0             # растягивают за лапы и голову, 0..1
var force := ""             # поза, которую нельзя перебить снаружи
var rig: FightRig           # боец: позы с оружием считает он
var fluff := true           # у призраков ворса нет
var extra := Callable()       # чужая добавка к позе: (кости) -> сдвиг тела
var solo := false           # для картинок: без тени и ворса
var _fx: Node3D             # слёзы, храп, пар
var _fxm := ""
var first_person := false: set = _set_first
var skel: Skeleton3D
var mesh: MeshInstance3D
var fur: MeshInstance3D
var _blob: MeshInstance3D
static var fluffy := true   # ворс: выключается в настройках графики
var _eyes: Array[ShaderMaterial] = []
var _mouth: ShaderMaterial
var _pose: Array[Vector3] = []
var _off := Vector3.ZERO
var _t := 0.0
var _step := 0.0
var _pulled := false
var _blink := 2.0
var _fear := 0.0
var _happy := 0.0
var _open := 0.0
var _squash := 1.0
var _was_air := false
var _tail := Vector2.ZERO
var _yaw := 0.0
signal stepped

static func make(k: String) -> Animal:
	var a := Animal.new(); a.kind = k; return a

func _ready() -> void:
	if _bones.is_empty(): _bones = JSON.parse_string(FileAccess.get_file_as_string("res://art/bones.json"))
	if not kind in KINDS and kind != "":
		if _dolls.is_empty(): _dolls = JSON.parse_string(FileAccess.get_file_as_string("res://art/dolls.json"))
		doll = _dolls.get(kind, {}); mean = float(doll.get("mean", 0.0))
	skel = Skeleton3D.new(); add_child(skel); var at: Array[Vector3] = []
	for i in _bones.size():
		var b: Dictionary = _bones[i]; skel.add_bone(b.name); var q: Array = doll.get("bones", {}).get(b.name, b.at); at.append(Vector3(q[0], q[1], q[2])); var par := -1
		if b.parent != null: par = skel.find_bone(b.parent); skel.set_bone_parent(i, par)
		skel.set_bone_rest(i, Transform3D(Basis(), at[i] - (at[par] if par >= 0 else Vector3.ZERO))); _pose.append(Vector3.ZERO)
	skel.reset_bone_poses(); mesh = MeshInstance3D.new(); mesh.mesh = load("res://art/%s.res" % kind); skel.add_child(mesh); mesh.skeleton = NodePath(".."); var sk := Skin.new()
	for i in _bones.size(): sk.add_bind(i, Transform3D(Basis(), -at[i]))
	mesh.skin = sk; mesh.custom_aabb = AABB(Vector3(-0.8, -0.2, -0.9), Vector3(1.6, 1.8, 1.8))
	for s in mesh.mesh.get_surface_count():
		var m := ShaderMaterial.new(); var part: String = mesh.mesh.surface_get_name(s)
		if part == "body": _coat(m, "plush")
		elif part.begins_with("eye"):
			m.shader = load("res://shaders/eye.gdshader")
			m.set_shader_parameter("iris", Color(doll.get("iris", IRIS.get(kind, "3a2418"))))
			m.set_shader_parameter("lid", Color(doll.get("lid", FUR.get(kind, "888888"))))
			m.set_shader_parameter("slit", 1.0 if kind == "snake" or doll.has("slit") else 0.0)
			m.set_shader_parameter("bar", 1.0 if kind == "goat" or doll.has("bar") else 0.0)
			m.set_shader_parameter("side", 1.0 if part == "eyeL" else -1.0)
			_eyes.append(m)
		elif part == "mouth": m.shader = load("res://shaders/mouth.gdshader"); _mouth = m
		mesh.set_surface_override_material(s, m)
	if ResourceLoader.exists("res://art/%s_fur.res" % kind):   # ворс отдельной сеткой: вдали и на слабых настройках не рисуется
		fur = MeshInstance3D.new(); fur.mesh = load("res://art/%s_fur.res" % kind); skel.add_child(fur); fur.skeleton = NodePath(".."); fur.skin = sk; fur.custom_aabb = mesh.custom_aabb; fur.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var fm := ShaderMaterial.new(); _coat(fm, "fur"); fm.set_shader_parameter("dots", load("res://art/skins/dots.res")); fur.set_surface_override_material(0, fm); fur.visibility_range_end = 11.0
	_blob = MeshInstance3D.new(); var bq := QuadMesh.new(); bq.size = Vector2(0.85, 0.85); _blob.mesh = bq; _blob.rotation.x = -PI / 2; _blob.position.y = 0.02; _blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var bm := ShaderMaterial.new(); bm.shader = load("res://shaders/blob.gdshader"); _blob.material_override = bm; add_child(_blob)
	_t = randf() * 10.0
	if solo: _blob.queue_free(); _blob = null; if fur: fur.queue_free(); fur = null

var _lo := Vector3.ZERO
func _low(p: Array[Vector3], d: float, mv: float) -> void:   # пригнувшись, хромая, ползком
	_step += d * (3.0 + speed * 2.6) * (mv if mood != "hurt" else 1.0); var s := sin(_step); var c := cos(_step)
	if mood == "crawl":
		_lo = Vector3(0, -0.20, 0); p[HIPS] = Vector3(-1.32, s * 0.10 * mv, c * 0.08 * mv); p[SPINE].x = 0.22; p[HEAD] = Vector3(0.95 + 0.05 * sin(_t * 2.0), sin(_t * 1.3) * 0.2, 0); p[ARML] = Vector3(2.3 + s * 0.5 * mv, 0, -0.35); p[ARMR] = Vector3(2.3 - s * 0.5 * mv, 0, 0.35); p[LEGL].x = -0.10 - s * 0.35 * mv; p[LEGR].x = -0.10 + s * 0.35 * mv; p[TAIL1].x = -0.3
	elif mood == "duck":
		_lo = Vector3(0, -0.085 + absf(c) * 0.012 * mv, 0); p[HIPS] = Vector3(-0.42, s * 0.08 * mv, 0); p[SPINE].x = -0.28; p[HEAD].x += 0.55; p[LEGL] = Vector3(0.85 + s * 0.45 * mv, 0, 0.05); p[LEGR] = Vector3(0.85 - s * 0.45 * mv, 0, -0.05); p[FOOTL].x = -0.75; p[FOOTR].x = -0.75; p[ARML] = Vector3(0.55 - s * 0.3 * mv, 0, -0.55); p[ARMR] = Vector3(0.55 + s * 0.3 * mv, 0, 0.55); p[EARL].z = -0.35; p[EARR].z = 0.35
	else:   # хромает и держится за бок
		var a := lerpf(0.5, 0.85, clampf(speed / 5.0, 0, 1)); _lo = Vector3(0, absf(c) * 0.03 - 0.03 * maxf(0.0, s), 0); p[LEGL].x = s * a; p[LEGR].x = -s * a * 0.45; p[FOOTL].x = -maxf(0, -c) * a * 0.8; p[HIPS] = Vector3(-0.24, s * 0.08, 0.10 * s - 0.06); p[SPINE] = Vector3(-0.18, 0, -0.10); p[ARML] = Vector3(-s * 0.7, 0, -0.7); p[ARMR] = Vector3(0.75, -0.9, 0.25); p[FORER].y = -1.2; p[HEAD].x += 0.18
	var h := floorf(_step / PI); if h != _hs: _hs = h; if mv > 0.4 and mood != "crawl": stepped.emit()
var _hs := 0.0
func _coat(m: ShaderMaterial, sh: String) -> void:
	m.shader = load("res://shaders/%s.gdshader" % sh)
	for q: Array in [["tex", ""], ["nrm", "_n"], ["orm", "_m"]]: m.set_shader_parameter(q[0], load("res://art/skins/%s%s.res" % [kind, q[1]]))

var hang := 0.0   # хвост опущен: за спиной щит или плащ
func wear(top := Color(0, 0, 0, 0), legs := Color(0, 0, 0, 0)) -> void:   # костюм поверх: своя рубаха и штаны перекрашиваются под него
	for s in mesh.mesh.get_surface_count(): if mesh.mesh.surface_get_name(s) == "body": var m: ShaderMaterial = mesh.get_surface_override_material(s) if mesh.get_surface_override_material(s) else mesh.mesh.surface_get_material(s); m.set_shader_parameter("wear_a", top); m.set_shader_parameter("wear_b", legs)
func _set_first(v: bool) -> void:
	first_person = v
	if mesh: mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if v else GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func head_height() -> float:
	return 0.80

func _process(d: float) -> void:
	if force != "": mood = force
	if fur: fur.layers = mesh.layers; fur.visible = fluffy and fluff and not first_person
	if _blob:   # тень остаётся на полу, когда зверь прыгает
		var gap := 0.0
		if in_air: var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.3, 0), global_position - Vector3(0, 6, 0), 1); var hit := get_world_3d().direct_space_state.intersect_ray(q); gap = global_position.y - hit.position.y if hit else 6.0
		_blob.position.y = 0.02 - gap; (_blob.material_override as ShaderMaterial).set_shader_parameter("power", 0.75 / (1.0 + gap * 1.5)); _blob.visible = not mood in ["sit", "sleep", "dead"] and not mood.begins_with("drive") and not mood.begins_with("trick") and gap < 5.0
	_t += d; var p: Array[Vector3] = []; p.resize(16); p.fill(Vector3.ZERO); var off := Vector3.ZERO; var br := sin(_t * 2.1); var k := 12.0
	var run := clampf(speed / 5.0, 0.0, 1.0); var mv := clampf(speed / 1.2, 0.0, 1.0)
	p[SPINE].x = br * 0.02; p[ARML].z = -0.45 + br * 0.03; p[ARMR].z = 0.45 - br * 0.03; p[HEAD] = Vector3(look.y, look.x, 0) * 0.8; p[SPINE].y = look.x * 0.2
	p[TAIL1].y = sin(_t * 2.6) * 0.25; p[TAIL2].y = sin(_t * 2.6 - 0.9) * 0.35; p[EARL].z = -0.05 + maxf(0, sin(_t * 0.9 + 1.0) - 0.96) * 6.0 * sin(_t * 30.0) * 0.4; p[EARR].z = 0.05
	if mood == "duck" or (mood in ["hurt", "tote"] and speed > 0.15) or mood == "crawl": _low(p, d, mv); k = 14.0; off = _lo
	if mood in ["idle", "wave", "fear"] and speed > 0.15 and not in_air:   # шаг: ноги, встречные руки, подскок, покачивание головы
		_step += d * (5.5 + speed * 1.75); var s := sin(_step); var c := cos(_step); var a := lerpf(0.55, 1.05, run) * mv; k = 22.0
		p[LEGL].x = s * a; p[LEGR].x = -s * a; p[FOOTL].x = -maxf(0, -c) * a * 0.9; p[FOOTR].x = -maxf(0, c) * a * 0.9
		p[ARML] = Vector3(-s * a * 0.9, 0, -0.75); p[ARMR] = Vector3(s * a * 0.9, 0, 0.75); p[FOREL].y = 0.9 * run; p[FORER].y = -0.9 * run
		off.y = absf(c) * lerpf(0.018, 0.055, run) * mv
		p[HIPS] = Vector3(-0.10 - 0.16 * run, s * 0.12, c * 0.05 - side * 0.10)
		p[SPINE] += Vector3(0, -s * 0.18, -c * 0.03)
		p[HEAD] += Vector3(0.08 + 0.12 * run + absf(s) * 0.05, -s * 0.05, c * 0.05)
		p[EARL].x = absf(c) * 0.35; p[EARR].x = p[EARL].x; p[TAIL1].x = 0.35 * run + c * 0.12
		if (s > 0.0) != (sin(_step - d * (5.5 + speed * 1.75)) > 0.0): stepped.emit()
	if in_air:
		k = 14.0
		var u := clampf(rise / 4.0, -1, 1)
		p[LEGL].x = 0.7 * u + 0.35
		p[LEGR].x = -0.5 * u
		p[FOOTL].x = -0.7
		p[FOOTR].x = -0.6
		p[ARML] = Vector3(0, 0, 0.55 - u * 0.5)
		p[ARMR] = -p[ARML]
		p[EARL].x = u * 0.5
		p[EARR].x = u * 0.5
		p[HIPS].x = -0.12 * u
	match mood:
		"sit":
			off = Vector3(0, -0.02, 0)
			p[LEGL] = Vector3(1.35, -0.12, 0)
			p[LEGR] = Vector3(1.35, 0.12, 0)
			p[FOOTL].x = -0.75 + sin(_t * 3.1) * 0.12
			p[FOOTR].x = -0.75 - sin(_t * 2.7) * 0.12
			p[ARML] = Vector3(0.35, 0.3, -0.85)
			p[ARMR] = Vector3(0.35, -0.3, 0.85)
			p[TAIL1].x = 0.5
		"drive", "drivewin", "drivehit", "trick0", "trick1", "trick2", "trick3":   # за рулём: руки крутят, тело качает от разгона, тормозов и поворотов
			k = 18.0; var tk := mood.begins_with("trick"); off = Vector3(g.x * 0.05, -0.02 + maxf(0.0, lift) * 0.10, g.y * 0.05); p[LEGL] = Vector3(1.40 - lift * 0.3, -0.16, 0); p[LEGR] = Vector3(1.40 - lift * 0.3, 0.16, 0); p[FOOTL].x = -0.5; p[FOOTR].x = -0.5
			p[ARML] = Vector3(0.10 + side * 0.34, 1.25, -0.18 + lift * 0.25); p[ARMR] = Vector3(0.10 - side * 0.34, -1.25, 0.18 - lift * 0.25); p[FOREL].y = 0.15 + maxf(0.0, side) * 0.35; p[FORER].y = -0.15 + minf(0.0, side) * 0.35
			p[HIPS].z = -side * 0.08 - g.x * 0.10; p[SPINE] = Vector3(-0.04 + br * 0.015 + g.y * 0.24, -side * 0.10, -side * 0.12 - g.x * 0.22); p[HEAD] = Vector3(look.y + 0.05 + g.y * 0.20, look.x - side * 0.30, side * 0.08 - g.x * 0.26); p[TAIL1].x = 0.6 + g.y * 0.3; p[TAIL1].y += g.x * 0.5; p[EARL] = Vector3(-0.25 * minf(speed / 20.0, 1.0) - lift * 0.4, 0, g.x * 0.25); p[EARR] = p[EARL]
			if mood == "drivewin": var j := absf(sin(_t * 8.0)); off.y += 0.07 * j; p[ARML] = Vector3(0, 0, 1.0 + 0.3 * j); p[ARMR] = -p[ARML]; p[HEAD].x += 0.2; p[SPINE].y = sin(_t * 4.0) * 0.25
			elif mood == "drivehit": p[ARML] = Vector3(0, 0, 0.8 + sin(_t * 40.0) * 0.15); p[ARMR] = -p[ARML]; p[HEAD].z = sin(_t * 22.0) * 0.3; p[HEAD].y = sin(_t * 13.0) * 0.3
			elif tk:
				k = 26.0
				match mood:
					"trick0": off.y += 0.26; p[ARML] = Vector3(0, 0, 1.3); p[ARMR] = Vector3(0, 0, -1.3); p[LEGL] = Vector3(0.3, 0, -0.7); p[LEGR] = Vector3(0.3, 0, 0.7); p[HEAD].x = 0.3
					"trick1": off.y += 0.10; p[ARML] = Vector3(-0.4, 0, 1.7); p[ARMR] = Vector3(-0.4, 0, -1.7); p[SPINE].x = 0.35; p[HEAD].x = 0.45
					"trick2": off.y += 0.20; p[ARML] = Vector3(0, 0, 1.5); p[ARMR] = Vector3(0.4, -1.5, 0.4); p[SPINE].z = 0.35; p[LEGR] = Vector3(0.2, 0, 0.9); p[HEAD].z = -0.25
					"trick3": off.y += 0.24 + 0.04 * sin(_t * 20.0); p[ARML] = Vector3(0, 0, 0.4 + 1.1 * absf(sin(_t * 12.0))); p[ARMR] = -p[ARML]; p[LEGL].x = 0.2; p[LEGR].x = 0.9; p[SPINE].y = sin(_t * 12.0) * 0.4
		"wave": p[ARMR] = Vector3(0, 0, -0.95); p[FORER] = Vector3(0, 0, -0.55 + sin(_t * 11.0) * 0.45); p[HEAD].z += 0.10
		"cheer": var j := absf(sin(_t * 7.0)); off.y = j * 0.10; p[ARML] = Vector3(0, 0, 1.0 + 0.2 * j); p[ARMR] = -p[ARML]; p[LEGL].x = 0.25 * j; p[LEGR].x = -0.2 * j; p[HEAD].x += 0.15
		"point": p[ARMR] = Vector3(0.1, -1.35, 0.25); p[FORER].y = -0.2; p[HIPS].y = -0.15
		"dance":
			var b := _t * 7.4
			k = 18.0
			p[HIPS] = Vector3(0, sin(b * 0.5) * 0.5, sin(b * 0.5) * 0.12)
			off = Vector3(sin(b * 0.5) * 0.06, absf(sin(b)) * 0.05, 0)
			p[SPINE].z = -sin(b * 0.5) * 0.2
			p[ARML] = Vector3(sin(b) * 0.5, 0, 0.7 * sin(b * 0.5))
			p[ARMR] = Vector3(-sin(b) * 0.5, 0, 0.7 * sin(b * 0.5))
			p[HEAD].z = sin(b * 0.5) * 0.22
			p[LEGL] = Vector3(maxf(0, sin(b * 0.5)) * 0.7, 0, 0)
			p[LEGR] = Vector3(maxf(0, -sin(b * 0.5)) * 0.7, 0, 0)
			p[FOOTL].x = -p[LEGL].x
			p[FOOTR].x = -p[LEGR].x
		"cower":
			var sh := sin(_t * 47.0) * 0.025
			off = Vector3(sh, -0.045, 0)
			p[LEGL] = Vector3(0.75, 0, 0)
			p[LEGR] = p[LEGL]
			p[FOOTL].x = -0.95
			p[FOOTR].x = -0.95
			p[HIPS].x = -0.15
			p[ARML] = Vector3(0.9, 1.0, 0.35)
			p[ARMR] = Vector3(0.9, -1.0, -0.35)
			p[FOREL].y = 1.1
			p[FORER].y = -1.1
			p[HEAD] = Vector3(-0.12, look.x, sh * 2.0)
			p[EARL] = Vector3(-0.7, 0, -0.5)
			p[EARR] = Vector3(-0.7, 0, 0.5)
			p[TAIL1].x = -0.8
		"clap": var u := 0.5 + 0.5 * sin(_t * 15.0); k = 30.0; p[ARML] = Vector3(0.2, 1.15 + 0.30 * u, -0.25); p[ARMR] = Vector3(0.2, -1.15 - 0.30 * u, 0.25); p[FOREL].y = 0.75; p[FORER].y = -0.75; off.y = 0.015 * u; p[HEAD].z = sin(_t * 3.6) * 0.12; p[HEAD].x += 0.06
		"laugh": var u := absf(sin(_t * 9.0)); k = 24.0; p[HIPS].x = 0.16; p[SPINE].x = 0.16 + 0.06 * u; p[HEAD].x = 0.30 + 0.12 * u; p[HEAD].z = sin(_t * 2.2) * 0.12; off.y = 0.022 * u; p[ARML] = Vector3(0.2, 1.1, -0.50); p[ARMR] = Vector3(0.2, -1.1, 0.50); p[FOREL].y = 1.2; p[FORER].y = -1.2; p[EARL].x = -0.25; p[EARR].x = -0.25
		"bow": var u := smoothstep(0.0, 0.35, fmod(_t, 2.6) / 2.6) * (1.0 - smoothstep(0.62, 0.85, fmod(_t, 2.6) / 2.6)); p[HIPS].x = -0.45 * u; p[SPINE].x = -0.45 * u; p[HEAD].x = -0.25 * u; off.z = 0.05 * u; p[LEGL].x = 0.42 * u; p[LEGR].x = 0.42 * u; p[ARMR] = Vector3(0.1, -1.2 * u, 0.45 - 0.1 * u); p[FORER].y = -1.35 * u; p[ARML] = Vector3(-0.5 * u, -0.4 * u, -0.45 + 0.35 * u)
		"think": p[ARMR] = Vector3(0.75, -0.85, -0.30); p[FORER].y = -1.55; p[ARML] = Vector3(0.25, 1.0, -0.62); p[FOREL].y = 1.1; p[HEAD] += Vector3(0.16, 0.18 * sin(_t * 0.9), 0.17); p[FOOTL].x = maxf(0.0, sin(_t * 6.0)) * 0.25; p[HIPS].z = 0.05
		"flex": var u := 0.5 + 0.5 * sin(_t * 4.4); p[ARML] = Vector3(0, 0, 0.18 + 0.08 * u); p[ARMR] = -p[ARML]; p[FOREL].z = 1.25 + 0.35 * u; p[FORER].z = -p[FOREL].z; p[HIPS].y = sin(_t * 1.1) * 0.35; p[SPINE].x = 0.08; p[HEAD].x += 0.08; off.y = 0.012 * u; p[LEGL].z = -0.14; p[LEGR].z = 0.14
		"robot": var q := floorf(_t * 2.6); var u := fmod(q, 2.0) * 2.0 - 1.0; k = 30.0; p[HIPS].y = 0.35 * u; p[SPINE].y = -0.15 * u; p[HEAD] = Vector3(0, -0.45 * (fmod(q, 4.0) - 1.5) * 0.6, 0); p[ARML] = Vector3(0, 0, 0.0); p[ARMR] = Vector3.ZERO; p[FOREL] = Vector3(0, 0, 1.45 * u); p[FORER] = Vector3(0, 0, 1.45 * u); off.y = -0.012 * maxf(u, 0.0)
		"spin": k = 30.0; p[HIPS].y = wrapf(_t * 9.0, -PI, PI); p[ARML] = Vector3(0, 0, 0.12); p[ARMR] = Vector3(0, 0, -0.12); p[LEGR].x = 0.55; p[FOOTR].x = -0.9; off.y = 0.02 + 0.015 * sin(_t * 9.0); p[HEAD].z = 0.10; _pose[HIPS].y = p[HIPS].y
		"sleep": var u := sin(_t * 1.5); off = Vector3(0, -0.02, 0); p[LEGL] = Vector3(1.35, -0.18, 0); p[LEGR] = Vector3(1.35, 0.18, 0); p[SPINE].x = -0.20 + 0.05 * u; p[HEAD] = Vector3(-0.38 + 0.07 * u, 0, 0.22); p[ARML] = Vector3(0.3, 0.35, -1.0); p[ARMR] = Vector3(0.3, -0.35, 1.0); p[EARL].x = -0.4; p[EARR].x = -0.4; k = 5.0
		"cry": var u := absf(sin(_t * 6.5)); p[HIPS].x = -0.10; p[SPINE].x = -0.16 - 0.05 * u; p[HEAD].x = -0.16 + 0.10 * u; p[ARML] = Vector3(0.95, 1.15, 0.10); p[ARMR] = Vector3(0.95, -1.15, -0.10); p[FOREL].y = 1.25; p[FORER].y = -1.25; p[EARL] = Vector3(-0.6, 0, -0.45); p[EARR] = Vector3(-0.6, 0, 0.45); off.y = -0.01 * u; p[TAIL1].x = -0.7
		"angry": var u := maxf(0.0, sin(_t * 8.0)); p[HIPS].x = -0.10; p[HEAD].x = -0.12; p[HEAD].z = sin(_t * 36.0) * 0.02; p[ARML] = Vector3(-0.35, 0, -0.55); p[ARMR] = Vector3(-0.35, 0, 0.55); p[FOREL].y = 0.6; p[FORER].y = -0.6; p[LEGR].x = 0.65 * u; p[FOOTR].x = -0.4 * u; p[EARL] = Vector3(-0.5, 0, 0.1); p[EARR] = Vector3(-0.5, 0, -0.1); p[TAIL1].y = sin(_t * 12.0) * 0.4
		"dead": p.fill(Vector3.ZERO); p[ARML] = Vector3(0, 0, 0.15); p[ARMR] = Vector3(0, 0, -0.55); p[FORER].z = -0.5; p[LEGL] = Vector3(-0.05, 0, -0.22); p[LEGR] = Vector3(0.25, 0, 0.18); p[HEAD] = Vector3(0, 0.55, 0.12); p[EARL].z = 0.3; p[EARR].z = -0.2; k = 30.0
		"fear": p[HEAD].z += sin(_t * 40.0) * 0.02; p[EARL].x = -0.5; p[EARR].x = -0.5
		"work": p[HIPS].x = -0.30; p[SPINE].x = -0.25; p[ARML] = Vector3(1.15 + sin(_t * 11.0) * 0.18, 0, -0.35); p[ARMR] = Vector3(1.15 + cos(_t * 13.0) * 0.18, 0, 0.35); p[FOREL].y = 0.5; p[FORER].y = -0.5; p[HEAD] = Vector3(-0.12, sin(_t * 1.7) * 0.25, 0)
		"slung": off = Vector3(0, 0, 0); p[HIPS].x = 0.10; p[SPINE].x = -0.55; p[HEAD] = Vector3(-0.35 + sin(_t * 3.0) * 0.1, sin(_t * 2.0) * 0.3, 0); p[ARML] = Vector3(1.9 + sin(_t * 9.0) * 0.35, 0, -0.2); p[ARMR] = Vector3(1.9 + cos(_t * 8.0) * 0.35, 0, 0.2); p[LEGL].x = 0.7 + sin(_t * 10.0) * 0.4; p[LEGR].x = 0.7 - sin(_t * 10.0) * 0.4
		"hands": off.y = 0.02; p[ARML] = Vector3(0, 0, 0.95 + sin(_t * 2.0) * 0.05); p[ARMR] = Vector3(0, 0, -0.95 + sin(_t * 2.0) * 0.05); p[LEGL].x = sin(_t * 2.2) * 0.12; p[LEGR].x = -sin(_t * 2.2) * 0.12; p[HEAD] = Vector3(-0.25, sin(_t * 0.9) * 0.45, 0)
		"torn": var j := sin(_t * 43.0) * 0.04 * (0.3 + pull); k = 20.0; p[ARML] = Vector3(0, 0, 0.12 + j); p[ARMR] = Vector3(0, 0, -0.12 + j); p[LEGL] = Vector3(0.15, 0, 0.55 + j); p[LEGR] = Vector3(0.15, 0, -0.55 + j); p[HEAD] = Vector3(0.10 + j, sin(_t * 3.0) * 0.25 * (1.0 - pull), sin(_t * 21.0) * 0.05); p[TAIL1].x = 0.6; p[EARL].z = 0.4; p[EARR].z = -0.4
		"startle": off.y = 0.02; p[ARML] = Vector3(0, 0, 0.75 + sin(_t * 50.0) * 0.05); p[ARMR] = -p[ARML]; p[HIPS].x = 0.12; p[HEAD].x += 0.12; p[EARL].z = 0.35; p[EARR].z = -0.35; k = 26.0
	if torch and mood in ["idle", "fear"]: p[ARMR] = Vector3(0.05 + look.y * 0.5, -1.30, 0.30 + absf(sin(_step)) * 0.05); p[FORER] = Vector3(0, -0.1, 0)
	if rig and (mood == "idle" or (mood == "duck" and rig.crouch)) and rig.on: rig.pose(self, d, p); off = rig.off; k = rig.k
	if extra.is_valid(): off += extra.call(p) as Vector3; k = maxf(k, 16.0)
	_tk = lerpf(_tk, talk, 1.0 - exp(-(30.0 if talk > _tk else 14.0) * d))
	_shout = lerpf(_shout, 1.0 if talk > 0.05 and manner == 2 else 0.0, 1.0 - exp(-(16.0 if manner == 2 else 5.0) * d))
	_hush = lerpf(_hush, 1.0 if talk > 0.02 and manner == 0 else 0.0, 1.0 - exp(-7.0 * d))
	if _tk > 0.05: p[HEAD].x += sin(_t * 13.0) * 0.05 * _tk
	if _shout > 0.05:
		p[HEAD].x += 0.28 * _shout
		p[HEAD].z += sin(_t * 38.0) * 0.03 * _shout
		p[EARL] += Vector3(0.0, 0, 0.45) * _shout
		p[EARR] += Vector3(0.0, 0, -0.45) * _shout
		if mood == "idle" and speed < 0.3: p[ARML] = Vector3(0, 0.3, 0.15); p[ARMR] = Vector3(0, -0.3, -0.15); off.y += 0.02 * _tk
	if _hush > 0.05:
		p[HEAD].x -= 0.12 * _hush
		p[SPINE].x -= 0.12 * _hush
		if mood == "idle" and speed < 0.3: p[ARMR] = p[ARMR].lerp(Vector3(0.9, -0.75, -0.55), _hush); p[FORER].y = -1.5 * _hush
	if _fxm != mood: _effects()
	if mood != "spin": _pose[HIPS].y = wrapf(_pose[HIPS].y, -PI, PI)
	var e := 1.0 - exp(-k * d)
	if hang > 0.0: p[TAIL1].x += hang; p[TAIL2].x += hang * 0.7
	for i in 16: _pose[i] = _pose[i].lerp(p[i], e); skel.set_bone_pose_rotation(i, Basis.from_euler(_pose[i]).get_rotation_quaternion())
	_off = _off.lerp(off, e); skel.set_bone_pose_position(HIPS, skel.get_bone_rest(HIPS).origin + _off)
	if rig: rig.finish(self, d)
	if _was_air and not in_air: _squash = 0.72
	_was_air = in_air
	_squash = lerpf(_squash, 1.0 + (clampf(rise * 0.02, -0.06, 0.08) if in_air else 0.0), 1.0 - exp(-13.0 * d))
	skel.scale = Vector3(1.0 / sqrt(_squash), _squash, 1.0 / sqrt(_squash))
	if first_person: skel.set_bone_pose_scale(HEAD, Vector3.ONE * 0.001)
	else: skel.set_bone_pose_scale(HEAD, Vector3.ONE)
	if pull > 0.0 or _pulled:   # резиновые лапы
		_pulled = pull > 0.0; for i: int in [ARML, ARMR]: skel.set_bone_pose_scale(i, Vector3(1.0 + pull * 0.95, 1.0 - pull * 0.22, 1.0 - pull * 0.22))
		for i: int in [LEGL, LEGR]: skel.set_bone_pose_scale(i, Vector3(1.0 - pull * 0.18, 1.0 + pull * 0.90, 1.0 - pull * 0.18))
		skel.set_bone_pose_scale(TAIL1, Vector3.ONE + Vector3(-0.1, -0.1, 0.7) * pull); skel.set_bone_pose_position(HEAD, skel.get_bone_rest(HEAD).origin + Vector3(0, 0.13 * pull, 0)); skel.set_bone_pose_scale(SPINE, Vector3(1.0 + 0.12 * pull, 1.0 + 0.22 * pull, 1.0))
	_blink -= d
	if _blink < -0.13: _blink = randf_range(1.4, 4.5)
	var scared := mood in ["cower", "fear", "startle", "drivehit", "torn", "slung", "hands", "crawl"]
	_fear = lerpf(_fear, 1.0 if scared else 0.0, 1.0 - exp(-14.0 * d))
	_happy = lerpf(_happy, 1.0 if mood in ["cheer", "dance", "wave", "clap", "laugh", "flex", "spin", "bow", "drivewin"] or mood.begins_with("trick") else 0.0, 1.0 - exp(-10.0 * d))
	_open = lerpf(_open, maxf(clampf(_tk * (1.35 if manner == 2 else 0.85 if manner == 1 else 0.35) * (0.75 + 0.25 * sin(_t * 27.0)), 0, 1), 0.9 if mood in ["cheer", "startle", "laugh", "drivewin", "drivehit", "torn"] else 0.7 if mood == "cry" else 0.30 + 0.12 * sin(_t * 1.5) if mood == "sleep" else 0.45 if scared else 0.0), 1.0 - exp(-25.0 * d))
	for m in _eyes:
		m.set_shader_parameter("blink", 1.0 if mood in ["sleep", "dead"] or (_blink < 0.0 and not scared) else 0.0)
		m.set_shader_parameter("fear", maxf(_fear, _shout * 0.55))
		m.set_shader_parameter("angry", maxf(maxf(_shout, mean), 1.0 if mood == "angry" else 0.0))
		m.set_shader_parameter("happy", _happy * 0.8)
		m.set_shader_parameter("squint", maxf(_hush, float(doll.get("sly", 0.0))))
		m.set_shader_parameter("look", Vector2(-look.x, -look.y) * 0.8)
	if _mouth == null: skel.set_bone_pose_rotation(JAW, Quaternion(Vector3.RIGHT, -0.50 * _open))   # клюв, шлем, картонная челюсть
	else:
		_mouth.set_shader_parameter("open", _open)
		_mouth.set_shader_parameter("smile", 1.0 - 1.8 * maxf(maxf(_fear, _shout * 0.6), 1.0 if mood in ["cry", "angry", "dead"] else 0.0))
		_mouth.set_shader_parameter("big", _shout)
		_mouth.set_shader_parameter("hush", _hush)

func _effects() -> void:   # слёзы ручьём, «Zzz» над головой, пар из ушей
	_fxm = mood
	if _fx: _fx.queue_free(); _fx = null
	if not mood in ["cry", "sleep", "angry"] or first_person or (solo and mood != "sleep"): return
	_fx = Node3D.new(); add_child(_fx)
	if mood == "sleep":
		for i in 3:
			var l := Label3D.new(); l.text = "Z"; l.font = UI.bold(850); l.font_size = 60; l.outline_size = 14; l.pixel_size = 0.0018 + 0.0006 * i; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.modulate = Color("bfe0ff"); l.layers = mesh.layers; _fx.add_child(l)
			var t := l.create_tween().set_loops(); t.tween_interval(0.01 + 0.55 * i); t.tween_callback(func() -> void: l.position = Vector3(0.18, 0.95, -0.1); l.modulate.a = 1.0); t.tween_property(l, "position", Vector3(0.42, 1.36, -0.1), 1.5); t.parallel().tween_property(l, "modulate:a", 0.0, 1.5).set_ease(Tween.EASE_IN); t.tween_interval(1.1 - 0.55 * i)
	else:
		for q in [-1, 1]:
			var g := Gfx.sparks(16 if mood == "cry" else 12, 0.55 if mood == "cry" else 0.7, Vector3.ONE * 0.012, Vector3(q * 0.9, 0.55, -0.6) if mood == "cry" else Vector3(q, 0.35, 0), 1.1, 0.055 if mood == "cry" else 0.13, Color(0.45, 0.8, 1.0, 0.9) if mood == "cry" else Color(1, 0.9, 0.85, 0.35), Vector3(0, -5.0, 0) if mood == "cry" else Vector3(0, 0.8, 0))
			g.amount = 16; g.preprocess = 0.0; g.layers = mesh.layers; g.position = Vector3(q * 0.13, 0.80, -0.24) if mood == "cry" else Vector3(q * 0.24, 0.88, 0.0); _fx.add_child(g)
