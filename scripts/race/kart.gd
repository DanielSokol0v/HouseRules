class_name Kart extends Node3D
# машина. Свою (и кукол у хозяина) считаем здесь, чужие плавно идут за данными по сети
const TOP := 23.0
const SPARK := [1.05, 2.3, 3.8]      # сколько держать занос до искр
const KICK := [0.7, 1.25, 2.0]
var key := 1                 # у людей номер игрока, у кукол от -1001 и ниже
var seat := 0                # место в списке заезда: по нему машину узнают в сети
var kind := "rat"
var nick := ""
var parts := [0, 0, 0]
var mine := false
var auto := false            # едет сам
var track: Track
var race: Node
var slots: Array = []        # до двух предметов: [вид, штук]
var rollt := 0.0             # крутится барабан
var trail := ""             # что держит позади
var rank := 1
var time := 0.0
var brain: Brain
var up := Vector3.UP
var _slot_net := ""
var _orb := 0.0
var _held: Node3D
var _held_id := ""
var _eng: AudioStreamPlayer3D
var _skid: AudioStreamPlayer3D
# управление
var gas := 0.0
var steer := 0.0
var hop := false             # удерживают прыжок
var hop_now := false
# состояние
var at: Track.Spot
var yaw := 0.0
var vel := Vector3.ZERO
var speed := 0.0
var lap := 0
var prog := 0.0              # пройдено с учётом кругов
var air := 0.0               # сколько в воздухе
var grounded := true
var drift := 0
var charge := 0.0
var boost := 0.0
var power := 1.0
var stun := 0.0
var star := 0.0
var small := 0.0
var ghost := 0.0
var mad := 0.0              # сколько накопил безумия, 1 срывает крышу
var fury := 0.0             # крыша сорвана: быстрее, но руль живёт своей жизнью
var pull := 0.0              # тянет призрачная рука
var glide := false
var trick := 0.0
var trick_no := 0
var safe := 0.0              # после удара недолго не трогают
var wisps := 0
var tap := 9.0               # как давно нажали газ
var _gas_was := 0.0
var _inv := 0.0              # после удара мигает: пока не трогают
var draft := 0.0
var lost := 0.0              # упал, несёт рука
var done := false
var wrong := 0.0
var level := 0               # цвет искр
var turbo := 1.0             # класс заезда
var s_top := TOP
var s_acc := 1.0
var s_wgt := 1.0
var s_turn := 1.0
var s_drift := 1.0
var s_off := 1.0
var _hopv := 0.0
var _trick_ready := false
var _back_s := 0.0
var _back_x := 0.0
var _off := false
var _net := Vector3.ZERO
var _nvel := Vector3.ZERO
var _nyaw := 0.0
var _age := 0.0
var look: KartLook
signal landed(v: float)
signal boosted(k: int)
signal fell
signal tricked
func setup() -> void:
	var s := Parts.stats(parts); s_top = TOP * (1.0 + (s[0] - 3.0) * 0.035); s_acc = 1.0 + (s[1] - 3.0) * 0.16; s_wgt = 1.0 + (s[2] - 3.0) * 0.16; s_turn = 1.0 + (s[3] - 3.0) * 0.08; s_drift = 1.0 + (s[4] - 3.0) * 0.13; s_off = 1.0 + (s[5] - 3.0) * 0.18
func put(p: Vector3, y: float) -> void:
	position = p; yaw = y; vel = Vector3.ZERO; speed = 0.0; at = track.whole(p); _net = p; _nyaw = y; _nvel = Vector3.ZERO; grounded = true; _back_s = at.s; prog = at.s - track.length if at.s > track.length * 0.5 else at.s; lap = 0
func fwd() -> Vector3: return Vector3(-sin(yaw), 0, -cos(yaw))
func give(sec: float, k := 1.0) -> void: boost = maxf(boost, sec); power = maxf(power if boost > 0.05 else 0.0, k)
func top() -> float:
	var v := s_top * turbo * (1.0 + wisps * 0.011)
	if small > 0.0: v *= 0.72
	if star > 0.0: v *= 1.22
	if fury > 0.0: v *= 1.13
	return v
func hurt(kind_: String) -> bool:   # попали; true если подействовало
	if star > 0.0 or safe > 0.0 or pull > 0.0 or lost > 0.0 or ghost > 0.0: return false
	stun = {"spin": 1.1, "blast": 1.7, "crush": 2.0}.get(kind_, 1.1); safe = stun + 1.6; drift = 0; charge = 0.0; boost = 0.0; glide = false; level = 0
	if kind_ != "spin" and grounded: _hopv = 7.0; grounded = false; air = 0.0; vel.y = 7.0
	vel *= Vector3(0.35, 1.0, 0.35); speed *= 0.35; return true
func step(d: float) -> void:   # один шаг физики
	for q in ["boost", "stun", "star", "small", "ghost", "safe", "pull", "trick", "fury"]: set(q, maxf(0.0, get(q) - d))
	mad = maxf(0.0, mad - d * 0.025); tap = 0.0 if gas > 0.0 and _gas_was <= 0.0 else tap + d; _gas_was = gas
	if lost > 0.0: _carry(d); return
	if pull > 0.0: _towed(d); return
	var st := clampf(steer, -1, 1) if stun <= 0.0 else 0.0; if fury > 0.0 and grounded and not (at and at.flag & 3): st = clampf(st + 0.12 * sin(fury * 3.0), -1, 1)
	var g := gas if stun <= 0.0 else 0.0; var mx := top()
	at = track.find(position, at.w, at.s, at, maxf(6.0, vel.length() * d * 3.0)); at = track.fork(at, position); var base := track.bump(at); var off := absf(at.x) > at.hw + 0.3 and grounded
	_off = off; var f := fwd()
	if grounded:
		var flat := f - at.u * f.dot(at.u); flat = flat.normalized(); speed = vel.dot(flat)
		var want := mx * g if g >= 0.0 else -8.0
		if boost > 0.0: want = mx * (1.0 + 0.30 * power)
		elif off and star <= 0.0: want *= clampf(0.52 * s_off, 0.35, 0.92)
		var ac := 0.0
		if boost > 0.0: ac = 60.0
		elif g > 0.0: ac = lerpf(17.0, 4.2, clampf(speed / maxf(mx, 1.0), 0.0, 1.0)) * s_acc
		elif g < 0.0: ac = 34.0 if speed > 0.5 else 12.0
		else: ac = 9.0
		if speed > want: ac = maxf(ac if g < 0.0 else 0.0, 9.0 if not off else 26.0)
		var ice: bool = at.flag & 16; speed = move_toward(speed, want, ac * d); var grip := 1.0 - exp(-(1.5 if stun > 0.0 else 1.9 if ice else 7.0) * d)
		if stun > 0.0: speed = move_toward(speed, 0.0, 14.0 * d)
		# поворот
		var u := clampf(absf(speed) / 9.0, 0.0, 1.0); var rate := lerpf(2.3, 1.45, clampf(speed / TOP, 0.0, 1.0)) * s_turn * u * signf(speed if absf(speed) > 0.3 else 1.0)
		if drift:
			var q := st * drift; yaw -= drift * (0.92 + 0.66 * q) * s_turn * d * clampf(speed / 14.0, 0.0, 1.15); charge += d * (1.0 + 0.45 * maxf(q, 0.0)) * s_drift
			var lv := 0
			for z in 3: if charge > SPARK[z]: lv = z + 1
			level = lv
			if not hop or speed < 9.0 or g <= 0.0 and boost <= 0.0:
				if lv and speed >= 7.0: give(KICK[lv - 1] * (0.8 + 0.2 * s_drift), 0.9 + 0.12 * lv); boosted.emit(lv)
				drift = 0; charge = 0.0; level = 0
		else: yaw -= st * rate * d
		f = fwd(); flat = (f - at.u * f.dot(at.u)).normalized(); var side := flat.cross(at.u); var sv := vel.dot(side); var tgt := -drift * speed * 0.16 if drift else 0.0
		vel = flat * speed + side * lerpf(sv, tgt, grip)
		if hop_now and stun <= 0.0 and not track.on_ramp(at): grounded = false; vel += Vector3.UP * 3.6; _hopv = 1.0; air = 0.0; race.fx(self, "hop")
		elif hop_now and track.on_ramp(at): _trick_ready = true
	else:
		air += d; var gr := 20.0
		if glide:
			var sink: float = -2.6 + Parts.FLY[parts[2]] + clampf(-g, 0.0, 1.0) * 1.2 - (0.0 if at.flag & 2 else 6.0); gr = 0.0; vel.y = lerpf(vel.y, sink if g > 0.1 or auto else sink - 1.0, 1.0 - exp(-2.2 * d)); yaw -= st * 1.25 * s_turn * d; var hv := Vector3(vel.x, 0, vel.z); var sp := lerpf(hv.length(), mx * (1.05 if boost <= 0.0 else 1.3), 1.0 - exp(-1.4 * d)); hv = hv.lerp(fwd() * sp, 1.0 - exp(-3.0 * d)); vel.x = hv.x; vel.z = hv.z
		else:
			vel.y -= gr * d; yaw -= st * 0.9 * d; var hv := Vector3(vel.x, 0, vel.z); hv = hv.lerp(fwd() * hv.length(), 1.0 - exp(-1.2 * d)); vel.x = hv.x; vel.z = hv.z
			if at.flag & 2 and air > 0.22 and _hopv <= 0.0 or (at.flag & 2 and at.flag & 1): glide = true; race.fx(self, "wing")
		if hop_now and air < 0.6 and _hopv <= 0.0 and trick <= 0.0 and stun <= 0.0: _trick_ready = true
		if _trick_ready and trick <= 0.0 and air > 0.05: _trick_ready = false; trick = 0.75; trick_no = int(st * 1.9 + 4.0) % 4 if absf(st) > 0.3 else randi() % 4; _hopv = 0.0; set_meta("tr", true); tricked.emit(); race.fx(self, "trick")
		speed = Vector2(vel.x, vel.z).length()
	position += vel * d
	at = track.find(position, at.w, at.s, at, maxf(6.0, vel.length() * d * 3.0)); _blocks(d); base = track.bump(at); _walls()
	var h := at.h - base; var over := at.ground and at.x > -at.wl - 0.5 and at.x < at.wr + 0.5
	if grounded:
		if not over: grounded = false; air = 0.0; _hopv = 0.0
		elif h > 0.30 + maxf(0.0, -vel.y) * d: grounded = false; air = 0.0; _hopv = 0.0; vel.y += _kick()
		else: position -= at.u * h; vel -= at.u * vel.dot(at.u)
	elif over and h <= 0.0 and h > -2.5 and vel.dot(at.u) <= 0.5:
		position -= at.u * h; var v := -vel.dot(at.u); grounded = true; glide = false; vel -= at.u * vel.dot(at.u); landed.emit(v)
		if has_meta("tr"): remove_meta("tr"); give(0.95, 1.1); boosted.emit(4); race.fx(self, "trickland")
		_trick_ready = false
		if hop and absf(st) > 0.25 and speed > 11.0 and stun <= 0.0: drift = int(signf(st)); charge = 0.0
		_hopv = 0.0; air = 0.0
	if grounded and not track.on_ramp(at) and absf(at.x) < at.hw and not (at.flag & 3): _back_s = track.along(at); _back_x = clampf(at.x, -at.hw + 2.0, at.hw - 2.0)
	if at.h < -7.0 or position.y < float(track.info.water) - 0.6 or air > 11.0: _fall()
	if grounded and boost < 0.5 and track.pad(at):
		if race.mad and track.pad_no % 2: race.mad.eye(self)
		else: give(1.0, 1.15)
		boosted.emit(1)
	_progress(d)
func _kick() -> float:   # с трамплина машина летит туда, куда он смотрит
	for q: Array in track.info.ramps:
		var a := track.gap(at.s, float(q[0]))
		if at.w == 0 and a > -1.0 and a < 3.0 and absf(at.x - float(q[1])) < track.ramp_w(q) + 0.6: return clampf(speed * float(q[4]) / float(q[3]) * 0.8, 2.2, 5.0)
	return 0.0
func _blocks(d: float) -> void:   # бок и задняя стенка трамплина твёрдые: сквозь доски не проехать
	if at.w: return
	for q: Array in track.info.ramps:
		var a := track.gap(at.s, float(q[0])); var ln := float(q[3])
		if a < -ln or a > 0.9: continue
		var top := (1.0 + minf(a, 0.0) / ln) * float(q[4]); var dx := at.x - float(q[1]); var w := track.ramp_w(q); if at.h > top - 0.45 or absf(dx) > w + 0.7: continue
		var way := vel.dot(at.t) * d
		if a - way > 0.0 and absf(dx) < w + 0.4: position += at.t * (0.9 - a); vel -= at.t * minf(vel.dot(at.t), 0.0) * 1.3; race.fx(self, "bump")
		elif a <= 0.0:
			var sg := signf(dx) if dx != 0.0 else 1.0; var over := w + 0.7 - absf(dx); position += at.r * sg * over; at.x += sg * over; var vn := -vel.dot(at.r) * sg
			if vn > 0.0: vel += at.r * sg * vn
			if vn > 4.0: race.fx(self, "bump")
func _progress(d: float) -> void:
	var a := track.along(at); var w := fposmod(prog, track.length); var df := fposmod(a - w + track.length * 0.5, track.length) - track.length * 0.5
	if absf(df) < 60.0: prog += df
	wrong = wrong + d if fwd().dot(at.t) < -0.3 and absf(speed) > 3.0 and grounded else 0.0
func _walls() -> void:   # ограда: скользим, теряя скорость при ударе в лоб
	var w := track.ways[at.w]; var i := at.i; var pad := 0.75
	for q in 2:
		var sg := -1.0 if q == 0 else 1.0; var full := at.wl if q == 0 else at.wr; var got: float = w.sl[i] if q == 0 else w.sr[i]; var lim := minf(full, got) - pad
		if ((w.rl[i] if q == 0 else w.rr[i]) or got < full - 0.05) and at.x * sg > lim and at.x * sg < lim + 3.0 and at.h < 2.2 and at.h > -1.5:
			var over := at.x * sg - lim; position -= at.r * sg * over; at.x -= sg * over; var vn := vel.dot(at.r) * sg
			if vn > 0.0:
				vel -= at.r * sg * vn * (1.25 if vn > 5.0 else 1.0)
				if vn > 4.0: vel *= clampf(1.0 - vn * 0.018, 0.6, 1.0); race.fx(self, "bump")
				if vn > 9.0: drift = 0; charge = 0.0; level = 0
				var along := at.t * signf(vel.dot(at.t) if absf(vel.dot(at.t)) > 0.5 else fwd().dot(at.t)); yaw = lerp_angle(yaw, atan2(-along.x, -along.z), 0.10)
func _fall() -> void:
	lost = 2.2; drift = 0; charge = 0.0; level = 0; boost = 0.0; glide = false; stun = 0.0; wisps = maxi(0, wisps - 3); fell.emit(); remove_meta("tr") if has_meta("tr") else null
func _carry(d: float) -> void:   # рука дома поднимает и ставит на трассу
	lost -= d; var o := track.spot(0, _back_s); var to := o.p + o.r * _back_x + Vector3.UP * (0.0 if lost < 0.35 else 3.2); vel = Vector3.ZERO; speed = 0.0; grounded = false
	position = position.lerp(to, 1.0 - exp(-(5.0 if lost < 1.6 else 1.2) * d)) if position.distance_to(to) < 90.0 else to; yaw = lerp_angle(yaw, atan2(-o.t.x, -o.t.z), 1.0 - exp(-5.0 * d))
	if lost <= 0.0: lost = 0.0; position = o.p + o.r * _back_x; at = track.spot(0, _back_s, at); at.x = _back_x; grounded = true; safe = 1.5; air = 0.0
	if lost <= 0.0 and gas > 0.0 and tap < 0.4: give(0.9, 1.0); boosted.emit(2)   # газ ровно в миг, когда рука отпустила
func _towed(d: float) -> void:   # «Рука дома» тащит вперёд сама
	var sp := s_top * turbo * 1.65; if at.w: at = track.find(position, 0, track.along(at), at, 60.0)
	var o := track.spot(0, at.s + sp * d); var x := lerpf(at.x, 0.0, 1.0 - exp(-2.0 * d)); var to := o.p + o.r * x + o.u * 0.15; vel = o.t * sp; speed = sp; position = to; yaw = lerp_angle(yaw, atan2(-o.t.x, -o.t.z), 1.0 - exp(-10.0 * d)); at = o; at.x = x; grounded = true; glide = false; _progress(d)
	if not o.ground: pull = maxf(pull, 0.1)
	if pull <= 0.05: vel = o.t * s_top * turbo; give(0.4)
func pack() -> Array: return [float(seat), position.x, position.y, position.z, vel.x, vel.y, vel.z, yaw, prog, float((1 << 20 if fury > 0.0 else 0) | (1 if grounded else 0) | (2 if glide else 0) | (4 if boost > 0.0 else 0) | (8 if stun > 0.0 else 0) | (16 if star > 0.0 else 0) | (32 if small > 0.0 else 0) | (64 if ghost > 0.0 else 0) | (128 if pull > 0.0 else 0) | (256 if trick > 0.0 else 0) | (512 if lost > 0.0 else 0) | (1024 if done else 0) | level * 2048 | (drift + 1) * 8192 | wisps * 32768), steer, float(RaceItems.DB.keys().find(shown()) + 1 + (16 if trail != "" else 0) + 32 * (trick_no + 4 * (slots[0][1] if orbit() else 0)))]
func unpack(a: PackedFloat32Array, o: int) -> void:
	_net = Vector3(a[o + 1], a[o + 2], a[o + 3]); _nvel = Vector3(a[o + 4], a[o + 5], a[o + 6]); _nyaw = a[o + 7]; prog = a[o + 8]; var f := int(a[o + 9]); grounded = f & 1; glide = f & 2; boost = 0.2 if f & 4 else 0.0; stun = maxf(stun, 0.2) if f & 8 else 0.0; star = 0.3 if f & 16 else 0.0; small = 0.3 if f & 32 else 0.0; ghost = 0.3 if f & 64 else 0.0; pull = 0.3 if f & 128 else 0.0
	if f & 256 and trick <= 0.0: trick = 0.7
	lost = 0.3 if f & 512 else 0.0; done = done or f & 1024; level = (f >> 11) & 3; drift = ((f >> 13) & 3) - 1; wisps = (f >> 15) & 31; fury = 0.3 if f & (1 << 20) else 0.0; steer = a[o + 10]; var q := int(a[o + 11]); _slot_net = "" if q % 16 == 0 else RaceItems.DB.keys()[mini(q % 16 - 1, 14)]; trail = _slot_net if q & 16 else ""; trick_no = (q >> 5) & 3; _orbn = q >> 7; _age = 0.0
func follow(d: float) -> void:
	_age += d; trick = maxf(0.0, trick - d); var go := _nvel * d if _age < 0.6 else Vector3.ZERO; _net += go; position += go; var g := _net - position; position = _net if g.length() > 12.0 else position + g * (1.0 - exp(-10.0 * d))
	yaw = lerp_angle(yaw, _nyaw, 1.0 - exp(-12.0 * d)); vel = _nvel; speed = vel.dot(fwd()); at = track.find(position, at.w, at.s, at, 14.0); at = track.fork(at, position)
var _orbn := 0
const PACK := 12
func shown() -> String: return trail if trail != "" else slots[0][0] if orbit() else ""   # что видно соседям
func orbit() -> bool: return (slots.size() > 0 and slots[0][0] == "skull3") if mine else (_slot_net == "skull3" and trail == "")
func show_look(d: float) -> void:   # положение машины на экране
	if look == null: return
	if mine and not auto and look.beam == null: look.own()
	var f := fwd(); var on := grounded and lost <= 0.0; var nu := Vector3.UP
	if on:   # машина стоит на колёсах: передние и задние на своей высоте, поэтому на подъёме она наклоняется сама
		var ff := (f - at.u * f.dot(at.u)).normalized(); var a := _road(position + ff * AXLE, true); var b := _road(position - ff * AXLE, true); f = (a - b).normalized() if a.distance_to(b) > 0.5 else ff; nu = (at.u - f * at.u.dot(f)).normalized()
	up = up.slerp(nu, 1.0 - exp(-(24.0 if on else 3.0) * d)).normalized(); f = (f - up * f.dot(up)).normalized()
	if not grounded and lost <= 0.0 and stun <= 0.0: f = (f + Vector3.UP * clampf(vel.y * 0.022, -0.30, 0.25)).normalized()
	var r := f.cross(up).normalized(); look.basis = Basis(r, r.cross(f), -f); look.position = position; var need := 0.0; var air_h := 9.0
	if lost <= 0.0 and at.ground:   # ни одно колесо не уходит ниже дороги или досок
		for q: Vector3 in WHEELS: var h := _above(look.transform * q.rotated(Vector3.UP, look.yawn)); need = maxf(need, -h); air_h = minf(air_h, h)
	_lift = maxf(minf(need, 1.2), _lift - d * 2.5); look.position += up * _lift; look.size = lerpf(look.size, 0.5 if small > 0.0 else 1.0, 1.0 - exp(-8.0 * d))
	look.drive(d, speed, steer if stun <= 0.0 else 0.0, drift if grounded else 0, {"vel": vel, "air": not grounded, "off": _off and grounded, "glide": glide, "boost": boost > 0.0 or pull > 0.0, "trick": trick, "room": maxf(0.0, air_h + _lift), "no": trick_no, "stun": stun}); look.tint(level); look.skin(1 if star > 0.0 else 2 if ghost > 0.0 else 3 if fury > 0.0 else 0); _inv = 1.6 if stun > 0.0 else maxf(0.0, _inv - d); look.visible = (not (ghost > 0.0 and not mine) or fmod(ghost, 0.5) > 0.42) and not (_inv > 0.0 and stun <= 0.0 and fmod(_inv, 0.18) < 0.07)
	look.tracks(d, grounded and lost <= 0.0 and absf(speed) > 4.0 and (drift != 0 or stun > 0.0 or (gas < 0.0 and speed > 6.0 and mine)), level); _wear(d); _sound()
const AXLE := 0.56
const WHEELS := [Vector3(-0.6, 0, -0.62), Vector3(0.6, 0, -0.62), Vector3(-0.6, 0, 0.62), Vector3(0.6, 0, 0.62)]
var _lift := 0.0
var _sp := Track.Spot.new()
func _road(p: Vector3, over := false) -> Vector3:   # точка дороги под p вместе с трамплином
	var o := track.spot(at.w, at.s + (p - at.p).dot(at.t), _sp); if not o.ground: return p
	o.x = (p - o.p).dot(o.r); return o.p + o.r * o.x + o.u * track.bump(o, 1.2 if over and track.bump(at) > 0.0 else 0.0)
func _above(p: Vector3) -> float:   # насколько точка выше дороги
	var o := track.spot(at.w, at.s + (p - at.p).dot(at.t), _sp); if not o.ground: return 9.0
	o.x = (p - o.p).dot(o.r); if absf(o.x) > maxf(o.wl, o.wr) + 1.0: return 9.0
	return (p - o.p).dot(o.u) - track.bump(o)
func _wear(d: float) -> void:   # предмет позади и черепа вокруг
	var id := shown() if mine else _slot_net; var n: int = (slots[0][1] if slots.size() else 0) if mine else _orbn; var w := "%s%d" % [id, n if id == "skull3" else 0]
	if w != _held_id:
		_held_id = w; if _held: _held.queue_free(); _held = null
		if id == "skull3":
			_held = Node3D.new(); look.add_child(_held); for i in n: var m := Kit.kart("it_skull"); m.scale = Vector3.ONE * 1.1; m.position = Vector3(sin(i * TAU / 3), 0.25, cos(i * TAU / 3)) * 1.75; _held.add_child(m)
		elif id != "": _held = Kit.kart(RaceItems.DB[id][1]); look.add_child(_held); _held.position = Vector3(0, 0.05, 1.75)
	_orb += d * 4.0; if _held and id == "skull3": _held.rotation.y = _orb
func _sound() -> void:
	if _eng == null: _eng = Snd.at("r_sled" if Parts.sled else "r_engine", look, -9.0 if mine and not auto else -8.0, 1.0, true); _eng.bus = "Fx"; _eng.max_distance = 45.0; _skid = Snd.at("r_skid", look, -60.0, 1.0, true); _skid.bus = "Fx"; _skid.max_distance = 35.0
	_eng.pitch_scale = clampf(0.55 + absf(speed) / 23.0 * 0.95 + (0.25 if boost > 0.0 else 0.0) + (0.10 if not grounded else 0.0), 0.4, 2.2) * (0.92 + 0.04 * (Animal.KINDS.find(kind) % 5)); _skid.volume_db = move_toward(_skid.volume_db, -9.0 if drift and grounded else -60.0, 4.0); _skid.pitch_scale = 0.9 + 0.12 * level
