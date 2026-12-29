class_name Player extends CharacterBody3D
# Игрок: свой управляется клавишами и мышью, чужие плавно идут за данными по сети. V меняет вид.
const WALK := 3.4
const RUN := 6.2
const EMOTES := ["wave", "cheer", "dance", "clap", "point", "laugh", "cower", "sit", "bow", "think", "flex", "robot", "spin", "sleep", "cry", "angry"]
var id := 1
var kind := "rat"
var nick := ""
var body: Animal
var mine := false
var frozen := false
var gust := Vector3.ZERO     # ветер из открытой двери
var grabbed := false
var drag := Vector3.BACK    # наружу от двери
var first := false
var yaw := 0.0
var pitch := -0.15
var cam: Camera3D
var wheel: Wheel = null     # открыто колесо эмоций: мышь выбирает, а не крутит камеру
var bot := false             # для проверок
var wish := Vector2.ZERO
var _arm: SpringArm3D
var _zoom := 3.4
var away := false          # камеру ведёт режим, а не сам игрок
var _dist := 3.4
var _emote := ""
var _send := 0.0
var _net_pos := Vector3.ZERO
var _net_yaw := 0.0
var _net_vel := Vector3.ZERO
var _age := 0.0             # сколько секунд нет вестей от этого игрока
var _air := false
var _tag: Label3D
var _dip := 0.0
var _eye := 0.86
var dash_run := false       # бот бежит
var _talk := 0.0
var _manner := 1
var _shape: CollisionShape3D
var torch: Torch
var lit := false: set = _set_lit
var low := -8.0             # ниже этого пола нет
var home := Vector3(0, 0.5, 10)
var indoors := true         # холл: не подпускать глаза к входной двери
var floor_kind := Callable()
var lock_first := false     # режим только от первого лица
var box := AABB(Vector3(-9.5, 0, -13.5), Vector3(19, 9, 27))
var _sh := 0
var fallen := false         # призрак в «Подмене»
var hush := {}              # кому не рассказывать, где я
# всё, чем управляют режимы
var pace := Vector2(WALK, RUN)   # шаг и бег
var rate := 1.0             # множитель от режима: рана, ноша, рывок
var sneak := false          # режим разрешает красться
var low_walk := false       # крадётся
var hop := true             # можно ли прыгать
var pose := ""              # поза, которую задаёт режим
var pin := Callable()       # положение задаёт режим: несут, в клетке, в шкафу
var eye := 0.86             # высота глаз
var tall := 1.0             # во сколько раз выше зверя
var push := Vector3.ZERO    # рывок
var puppet := false         # бот: ходит у хозяина, остальные видят по сети
var sim := false            # двигаем здесь
var stun := 0.0
var mute_keys := false      # цифры заняты приёмами, а не эмоциями
var strafe := false         # тело смотрит туда же, куда камера
var side := 0.0             # камера за плечом
var lock_third := false
var quiet := 0.0            # медленнее этого шагов не слышно
var leap := 6.0             # сила прыжка
var punch := Vector2.ZERO    # отдача: на сколько увело взгляд, градусы [вправо, вверх]
var tread := 0.0            # насколько громче или тише шаги, дБ
var far_step := 0.0         # докуда слышны чужие шаги, 0: как обычно
var deep := 0.0              # высота шага, 0: сама по росту
var _shk := 0.0
func shake(k: float) -> void: _shk = maxf(_shk, k)
var grip := 1.0             # как цепко стоит: на льду меньше, тяжелее разгон
var weigh := 1.0            # притяжение
var lean := 0.0             # крен взгляда: качка
var lens := 0.0             # свой угол обзора, 0: обычный
static func make(i: int, k: String, n: String) -> Player:
	var p := Player.new()
	p.id = i
	p.kind = k
	p.nick = n
	p.name = "P%d" % i
	return p
func _ready() -> void:
	set_multiplayer_authority(1 if puppet else id)
	mine = id == multiplayer.get_unique_id() and not puppet; sim = mine or (puppet and multiplayer.is_server())
	_shape = CollisionShape3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.31
	c.height = 1.05
	_shape.shape = c
	_shape.position.y = 0.53
	add_child(_shape)
	floor_max_angle = deg_to_rad(50)
	floor_snap_length = 0.35
	body = Animal.make(kind)
	add_child(body)
	body.mesh.layers = 2
	body.rotation.y = rotation.y
	yaw = rotation.y
	rotation = Vector3.ZERO
	_net_pos = position
	_net_yaw = yaw
	body.stepped.connect(_stepped)
	_tag = Label3D.new()
	_tag.text = nick
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag.position.y = 1.48
	_tag.pixel_size = 0.0032
	_tag.font_size = 40
	_tag.outline_size = 12
	_tag.modulate = Color(Animal.TINT[kind]).lightened(0.35)
	_tag.no_depth_test = false
	add_child(_tag)
	_tag.visible = not mine
	if mine: collision_layer = 2; collision_mask = 9   # восьмёрка это решётки; сам себе не стена, иначе в хозяина не попасть
	if mine:
		_arm = SpringArm3D.new()
		_arm.shape = SphereShape3D.new()
		_arm.shape.radius = 0.18
		_arm.collision_mask = 1
		_arm.add_excluded_object(get_rid())
		add_child(_arm)
		cam = Camera3D.new()
		cam.fov = 72
		cam.near = 0.04
		_arm.add_child(cam); torch = Torch.new(); torch.mine = true; cam.add_child(torch)
	else:
		collision_layer = 2; collision_mask = 1 if sim else 0; if not puppet: Voice.attach(id, self)
	if not mine: _hand_torch()
	lit = false
	Voice.heard.connect(func(i: int, lv: float, mn: int) -> void: if i == id: _talk = lv; _manner = mn)
func _hand_torch() -> void: torch = Torch.new(); var ba := BoneAttachment3D.new(); body.skel.add_child(ba); ba.bone_name = body.skel.get_bone_name(Animal.FORER); ba.add_child(torch); torch.position = Vector3(0.13, 0, -0.03); torch.rotation.y = -PI / 2
func wear(b: Animal, h: float, e: float) -> void:   # другое тело: маньяк вместо зверя
	var was := body; add_child(b); b.rotation.y = was.rotation.y; body = b; b.mesh.layers = 2; tall = h; eye = e; (_shape.shape as CapsuleShape3D).height = minf(1.05 * h, 1.85); (_shape.shape as CapsuleShape3D).radius = 0.31 * minf(h, 1.2); _shape.position.y = (_shape.shape as CapsuleShape3D).height / 2 + 0.005; b.stepped.connect(_stepped); _tag.position.y = 1.48 * h
	if not mine: _hand_torch()
	was.queue_free(); lit = lit
func _stepped() -> void:
	if low_walk or velocity.length() < quiet: return
	_sh += 1; var g := velocity.length() > WALK + 0.4; var fk := _floor(); var sn := Snd.at(fk if "_" in fk else "%s%d" % [fk, _sh % 2 + 1], self, (-9.0 if mine else -5.0) + (3.0 if tall > 1.3 else 0.0) + (1.5 if g else -3.0) + tread, randf_range(0.9, 1.1) * (deep if deep > 0.0 else 0.72 if tall > 1.3 else 1.0))
	if far_step > 0.0 and not mine: sn.max_distance = far_step; sn.unit_size = 7.0; sn.attenuation_filter_cutoff_hz = 9000.0
	trod.emit(g)
signal trod(run: bool)
func _set_lit(v: bool) -> void:
	lit = v
	if torch: torch.lit = v
	if body: body.torch = v
func _floor() -> String:   # звук шага зависит от того, что под ногами
	if floor_kind.is_valid(): return floor_kind.call(position)
	var p := position
	if p.y > 3.0 and (absf(absf(p.x) - 8.5) < 0.8 or p.z < -11.0): return "soft"   # дорожки на балконе
	if p.y > 0.12: return "soft" if absf(p.x) < 1.35 else "wood"
	return "soft" if absf(p.x) < 1.6 or (p.x > -8.4 and p.x < -3.0 and p.z > 7.0 and p.z < 13.0) else "step"
func tag(v: bool, c := Color.TRANSPARENT) -> void:
	_tag.visible = v and not mine; _tag.modulate = c if c.a > 0.0 else Color(Animal.TINT[kind]).lightened(0.35)
func set_first(v: bool) -> void:
	first = v
func emote(e: String) -> void:
	_emote = "" if e == _emote else e
func _unhandled_input(e: InputEvent) -> void:
	if not mine or frozen or bot: return
	if e is InputEventMouseMotion and wheel: wheel.move(e.relative)
	elif e is InputEventMouseButton and wheel:
		if e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: wheel.flip(1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
	elif e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: var sn: float = Settings.v.sens * (clampf(cam.fov / 76.0, 0.15, 1.0) if lens > 0.0 else 1.0); yaw = wrapf(yaw - e.relative.x * 0.0026 * sn, -PI, PI); pitch = clampf(pitch - e.relative.y * 0.0024 * sn * (-1.0 if Settings.v.invert else 1.0), -1.25, 1.0)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP: _zoom = maxf(1.8, _zoom - 0.4)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN: _zoom = minf(6.0, _zoom + 0.4)
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.is_action("view"): first = not first
		elif e.is_action("torch") and not fallen: lit = not lit; Snd.play("click", -10.0, 1.6 if lit else 1.2)
		elif not mute_keys and e.physical_keycode >= KEY_1 and e.physical_keycode <= KEY_8: emote(EMOTES[e.physical_keycode - KEY_1])
var _sd := 0.0
func _reach() -> float:   # пружина молчит, если начало упёрлось в стену: проверяем ещё и лучом от груди до глаз камеры
	var l := _arm.get_hit_length(); if _dist < 0.5: return l
	var a := global_position + Vector3(0, minf(0.9 * tall, _arm.position.y), 0); var b := _arm.global_position; var w := get_world_3d().direct_space_state; var h := w.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1)); if h: return 0.05
	var e := _arm.global_transform * Vector3(0, 0, l); h = w.intersect_ray(PhysicsRayQueryParameters3D.create(a, e, 1)); return l if h.is_empty() else maxf(0.05, l * a.distance_to(h.position) / a.distance_to(e) - 0.22)
func _free_side() -> float:   # плечо не заходит в стену: иначе камера оказывается снаружи комнаты
	if absf(side) < 0.02: _sd = 0.0; return 0.0
	var a := global_position + Vector3(0, 0.9 * tall, 0); var v := Basis(Vector3.UP, yaw) * Vector3(signf(side), 0, 0); var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, a + v * (absf(side) + 0.3), 1)); var k := absf(side) if h.is_empty() else clampf(a.distance_to(h.position) - 0.3, 0.0, absf(side))
	_sd = minf(k, move_toward(absf(_sd), k, 0.03)) * signf(side); return _sd
func _physics_process(d: float) -> void:
	stun = maxf(0.0, stun - d)
	if pin.is_valid():
		var q: Transform3D = pin.call(); global_position = q.origin; _net_pos = position; velocity = Vector3.ZERO; body.rotation.y = q.basis.get_euler().y; _air = false
	elif grabbed: velocity = Vector3.ZERO
	elif sim:
		var w := wish
		if not bot and not puppet and not frozen and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: w = Vector2(Input.get_axis("left", "right"), Input.get_axis("fwd", "back"))
		if frozen or stun > 0.0: w = Vector2.ZERO
		if sneak and not bot and not puppet: low_walk = Input.is_action_pressed("duck") and not frozen
		var dir := Basis(Vector3.UP, yaw) * Vector3(w.x, 0, w.y)
		if dir.length() > 1.0: dir = dir.normalized()
		var sp := (pace.x * 0.62 if low_walk else pace.y if (dash_run if bot or puppet else Input.is_action_pressed("run")) else pace.x) * rate
		var ac := (14.0 if is_on_floor() else 5.0) * grip
		var hv := Vector3(velocity.x, 0, velocity.z).lerp(dir * sp, 1.0 - exp(-ac * d))
		if push != Vector3.ZERO: hv = push
		if gust != Vector3.ZERO: hv = gust; gust = gust.move_toward(Vector3.ZERO, 26.0 * d)
		velocity.x = hv.x
		velocity.z = hv.z
		if not is_on_floor(): velocity.y -= (15.0 if velocity.y > 0 else 21.0) * weigh * d
		elif hop and not frozen and not bot and not puppet and Input.is_action_pressed("jump"): velocity.y = leap; Snd.at("jump", self, -10.0, randf_range(0.9, 1.15)); _emote = ""
		if dir.length() > 0.1: _emote = ""
		var was := is_on_floor()
		var vy := velocity.y
		move_and_slide()
		if indoors and absf(position.x) < 2.4: position.z = minf(position.z, 13.5)   # чтобы глаза не проходили сквозь входную дверь
		if is_on_floor() and not was and vy < -3.0: Snd.at("land", self, -8.0); _dip = 0.09
		if position.y < low: position = home; velocity = Vector3.ZERO
		_air = not is_on_floor(); var flat := Vector3(velocity.x, 0, velocity.z)
		if first or strafe or bot or puppet: body.rotation.y = lerp_angle(body.rotation.y, yaw, 1.0 - exp(-14.0 * d))
		elif flat.length() > 0.4: body.rotation.y = lerp_angle(body.rotation.y, atan2(-flat.x, -flat.z), 1.0 - exp(-12.0 * d))
		_send -= d
		if puppet:
			if _send <= 0.0: _send = 0.066; for o: int in Net.here: if o != 1: _state.rpc_id(o, position, body.rotation.y, Vector2(yaw, pitch), velocity, _air, -1, int(lit) + 2 * int(low_walk))
		elif _send <= 0.0 and Net.players.size() > 1:
			_send = 0.05 if Net.players.size() <= 5 else 0.066 if Net.players.size() <= 8 else 0.09   # чем больше гостей, тем тяжелее хозяину раздавать
			for o: int in Net.here: if o != id and not o in hush: _state.rpc_id(o, position, body.rotation.y, Vector2(yaw, pitch), velocity, _air, EMOTES.find(_emote), int(lit) + 2 * int(low_walk))
	else:
		_age += d; if _age < 0.3: _net_pos += _net_vel * d * 0.8   # недолго угадываем, куда идёт; дольше нельзя, иначе убежит сквозь стену
		elif _age < 0.6: _net_vel = _net_vel.lerp(Vector3.ZERO, 1.0 - exp(-14.0 * d))
		var g := _net_pos - position
		position = _net_pos if g.length() > 4.0 else position + g * (1.0 - exp(-14.0 * d))
		body.rotation.y = lerp_angle(body.rotation.y, _net_yaw, 1.0 - exp(-14.0 * d))
		velocity = velocity.lerp(_net_vel, 1.0 - exp(-12.0 * d))
func _process(d: float) -> void:
	body.speed = 0.0 if grabbed else Vector2(velocity.x, velocity.z).length()
	body.in_air = (_air or grabbed)
	body.rise = velocity.y
	if body.rig and body.rig.on and body.rig.move != "": _emote = ""   # удар, кувырок или падение обрывают эмоцию
	body.mood = "startle" if grabbed else pose if pose != "" else _emote if _emote != "" else "duck" if low_walk else "idle"
	body.talk = _talk
	body.manner = _manner
	body.position.y = lerpf(body.position.y, -0.22 if body.mood in ["sit", "sleep"] else 0.0, 1.0 - exp(-12.0 * d))   # сидит на полу
	body.look = Vector2(clampf(wrapf(yaw - body.rotation.y, -PI, PI), -0.9, 0.9), clampf(pitch * 0.6, -0.5, 0.5))
	if not mine: return
	if away: body.first_person = false; body.mesh.visible = true; return
	if grabbed:   # смотрим со стороны, как нас тащат
		if not cam.top_level: cam.top_level = true; body.first_person = false
		var want := global_position + drag * 3.2 + Vector3(0, 1.7, 0); want.x = clampf(want.x, box.position.x, box.end.x); want.z = clampf(want.z, box.position.z, box.end.z)
		cam.global_position = cam.global_position.lerp(want, 1.0 - exp(-4.0 * d)); var at := global_position + Vector3(0, 0.6, 0)
		if cam.global_position.distance_to(at) > 0.2: cam.global_basis = cam.global_basis.slerp(Basis.looking_at(at - cam.global_position), 1.0 - exp(-9.0 * d)).orthonormalized()
		return
	if cam.top_level: cam.top_level = false; cam.transform = Transform3D.IDENTITY
	if lock_first: first = true
	elif lock_third: first = false
	_dist = lerpf(_dist, 0.0 if first else _zoom, 1.0 - exp(-10.0 * d))
	var near := _dist < 0.45
	var rl := _reach(); body.first_person = (near and first) or (not first and rl < 1.45)
	_eye = lerpf(_eye, 0.34 if pose == "crawl" else eye * 0.62 if low_walk else eye, 1.0 - exp(-9.0 * d)); _arm.position = Vector3(0, lerpf(1.12 * tall, _eye, clampf(1.0 - _dist / 1.5, 0, 1)), 0) + Basis(Vector3.UP, yaw) * Vector3(_free_side(), 0, 0)
	_arm.rotation = Vector3(pitch + deg_to_rad(punch.y), yaw - deg_to_rad(punch.x), 0); var fp := clampf(1.0 - _dist, 0.0, 1.0) * clampf(body.speed / 4.0, 0.0, 1.0) * float(is_on_floor()); var st := body._step   # походка: взгляд покачивается, на шаге чуть проседает
	_dip = move_toward(_dip, 0.0, d * 0.45); cam.position = Vector3(sin(st) * 0.016 * fp, -absf(cos(st)) * 0.030 * fp + sin(Time.get_ticks_msec() * 0.0016) * 0.004 - _dip, minf(rl, _dist)); cam.rotation.z = sin(st) * 0.006 * fp + lean
	torch.sway(d, Vector2(yaw, pitch), st, body.speed)
	if _dist > 0.45: torch.position = Vector3(0.0, 0.0, -_dist + 0.25)   # со стороны луч идёт от зверя
	torch._b.visible = lit and near; body.mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if body.first_person and not lit else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if lit and not body.first_person else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	body.mesh.visible = not (body.first_person and lit)
	_arm.spring_length = _dist
	if _shk > 0.0: _shk = maxf(0.0, _shk - d * 0.8); cam.h_offset = sin(Time.get_ticks_msec() * 0.071) * _shk * 0.16; cam.v_offset = sin(Time.get_ticks_msec() * 0.093) * _shk * 0.16
	cam.fov = lerpf(cam.fov, (lens if lens > 0.0 else 80.0 if first else 70.0) + body.speed * 0.8, 1.0 - exp(-8.0 * d))
@rpc("authority", "call_remote", "unreliable_ordered", 1) func _state(p: Vector3, by: float, lk: Vector2, v: Vector3, air: bool, em: int, li := 0) -> void:
	if bool(li & 1) != lit: lit = bool(li & 1)
	low_walk = li & 2 != 0
	_net_pos = p
	_net_yaw = by
	yaw = lk.x
	pitch = lk.y
	_net_vel = v; _age = 0.0
	_air = air
	_emote = EMOTES[em] if em >= 0 and em < EMOTES.size() else ""
func place(p: Vector3, y: float) -> void:
	position = p
	_net_pos = p
	velocity = Vector3.ZERO
	_net_vel = Vector3.ZERO
	yaw = y
	_net_yaw = y
	body.rotation.y = y
