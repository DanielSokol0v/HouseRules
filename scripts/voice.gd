extends Node
# Голос: микрофон -> 16 кГц -> сжатие 4 бита -> всем игрокам; у каждого звучит из его зверя. Заодно понимает шёпот, речь и крик.
signal heard(id: int, level: float, manner: int)   # manner: 0 шёпот, 1 речь, 2 крик
const RATE := 16000
const FRAME := 640
var on := false: set = _set_on
var level := 0.0
var manner := 1
var _mic: AudioStreamPlayer
var _cap: AudioEffectCapture
var _acc := 0.0
var _sum := 0.0
var _cnt := 0
var _buf := PackedFloat32Array()
var _noise := 0.004
var _usual := 0.07
var _hold := 0
var _enc := [0, 0]
var out := {}               # id -> {player, play, dec, wait}
const STEP: Array[int] = [7,8,9,10,11,12,13,14,16,17,19,21,23,25,28,31,34,37,41,45,50,55,60,66,73,80,88,97,107,118,130,143,157,173,190,209,230,253,279,307,337,371,408,449,494,544,598,658,724,796,876,963,1060,1166,1282,1411,1552,1707,1878,2066,2272,2499,2749,3024,3327,3660,4026,4428,4871,5358,5894,6484,7132,7845,8630,9493,10442,11487,12635,13899,15289,16818,18500,20350,22385,24623,27086,29794,32767]
const IDX: Array[int] = [-1, -1, -1, -1, 2, 4, 6, 8]

func _ready() -> void:
	AudioServer.add_bus()
	var b := AudioServer.bus_count - 1
	AudioServer.set_bus_name(b, "Mic")
	AudioServer.set_bus_mute(b, true)
	_cap = AudioEffectCapture.new()
	_cap.buffer_length = 0.4
	AudioServer.add_bus_effect(b, _cap)
	_mic = AudioStreamPlayer.new(); _mic.stream = AudioStreamMicrophone.new(); _mic.bus = "Mic"; add_child(_mic)
func _set_on(v: bool) -> void:
	on = v
	if _mic: (_mic.play() if v else _mic.stop())
	if not v: level = 0.0
func _process(_d: float) -> void:
	if not on: return
	var n := _cap.get_frames_available()
	if n > 0: feed(_cap.get_buffer(n), AudioServer.get_mix_rate())
func feed(x: PackedVector2Array, rate: float) -> void:   # отдельно от микрофона, чтобы можно было проверить
	var st := RATE / rate
	for v in x:
		_sum += (v.x + v.y) * 0.5; _cnt += 1; _acc += st
		if _acc >= 1.0:
			_acc -= 1.0; _buf.append(_sum / _cnt); _sum = 0.0; _cnt = 0
			if _buf.size() >= FRAME: _frame(_buf); _buf = PackedFloat32Array()
func _frame(b: PackedFloat32Array) -> void:
	var e := 0.0; var z := 0; var p := 0.0; var hi := 0.0
	for v in b: e += v * v; hi += (v - p) * (v - p); z += 1 if (v > 0) != (p > 0) else 0; p = v
	var r := sqrt(e / b.size()); var airy := hi / maxf(e, 1e-9)   # шёпот шипит: много верха, мало силы
	if r < _noise * 1.5: _noise = lerpf(_noise, r, 0.10)
	else: _noise = minf(_noise * 1.004 + 0.000002, 0.03)
	var speak := r > maxf(_noise * 2.6, 0.0035); _hold = 6 if speak else maxi(0, _hold - 1)
	if speak:
		manner = 2 if r > _usual * 2.3 and r > 0.12 else 0 if (airy > 0.55 and r < _usual * 0.8) or r < _usual * 0.30 else 1
		if manner == 1: _usual = clampf(lerpf(_usual, r, 0.03), 0.02, 0.16)
		level = clampf(r / (_usual * (3.4 if manner == 2 else 1.7 if manner == 1 else 0.6)), 0.15, 1.0)
	else: level = 0.0
	if _hold > 0:
		var data := encode(b, _enc); heard.emit(multiplayer.get_unique_id(), level, manner)
		if Net.online() and Net.players.size() > 1: _say.rpc(data, int(level * 255), manner)
	elif _hold == 0: heard.emit(multiplayer.get_unique_id(), 0.0, 1)
static func _code(s: int, st: Array) -> int:
	var step := STEP[st[1]]; var d: int = s - int(st[0]); var c := 0
	if d < 0: c = 8; d = -d
	if d >= step: c |= 4; d -= step
	if d >= step >> 1: c |= 2; d -= step >> 1
	if d >= step >> 2: c |= 1
	_uncode(c, st); return c
static func _uncode(c: int, st: Array) -> int:
	var step := STEP[st[1]]; var d := step >> 3
	if c & 1: d += step >> 2
	if c & 2: d += step >> 1
	if c & 4: d += step
	st[0] = clampi(int(st[0]) + (-d if c & 8 else d), -32768, 32767); st[1] = clampi(int(st[1]) + IDX[c & 7], 0, 88); return st[0]
static func encode(b: PackedFloat32Array, st: Array) -> PackedByteArray:   # в начале состояние, чтобы потеря пакета не портила следующий
	var o := PackedByteArray(); o.resize(3 + b.size() / 2); o.encode_s16(0, st[0]); o[2] = st[1]
	for i in b.size() / 2: o[3 + i] = _code(int(clampf(b[i * 2], -1, 1) * 32767), st) | (_code(int(clampf(b[i * 2 + 1], -1, 1) * 32767), st) << 4)
	return o
static func decode(d: PackedByteArray) -> PackedVector2Array:
	var st := [d.decode_s16(0), mini(d[2], 88)]; var o := PackedVector2Array(); o.resize((d.size() - 3) * 2)
	for i in d.size() - 3: var a := _uncode(d[3 + i] & 15, st) / 32768.0; o[i * 2] = Vector2(a, a); a = _uncode(d[3 + i] >> 4, st) / 32768.0; o[i * 2 + 1] = Vector2(a, a)
	return o
@rpc("any_peer", "call_remote", "unreliable_ordered", 2) func _say(d: PackedByteArray, lv: int, mn: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if d.size() < 4 or d.size() > 700 or not id in Net.players: return
	heard.emit(id, lv / 255.0, clampi(mn, 0, 2)); var o: Dictionary = out.get(id, {})
	if o.is_empty() or not is_instance_valid(o.player): o = _flat(id)
	var f := decode(d); var pb: AudioStreamGeneratorPlayback = o.play
	if pb.get_frames_available() > int(RATE * 0.5) - 700: var gap := PackedVector2Array(); gap.resize(1280); pb.push_buffer(gap)   # запас 80 мс от рывков сети
	if pb.can_push_buffer(f.size()): pb.push_buffer(f)
func attach(id: int, node: Node3D) -> void:
	if id in out and is_instance_valid(out[id].player) and out[id].player is AudioStreamPlayer: out[id].player.queue_free()
	var p := AudioStreamPlayer3D.new()
	var g := AudioStreamGenerator.new()
	g.mix_rate = RATE
	g.buffer_length = 0.5
	p.stream = g
	p.position.y = 0.8
	p.unit_size = 7.0
	p.max_distance = 45.0
	p.volume_db = 5.0
	p.attenuation_filter_cutoff_hz = 20500
	node.add_child(p)
	p.play()
	out[id] = {"player": p, "play": p.get_stream_playback()}
func _flat(id: int) -> Dictionary:   # пока зверя рядом нет (комната ожидания, заставка), голос просто слышен
	var p := AudioStreamPlayer.new(); var g := AudioStreamGenerator.new(); g.mix_rate = RATE; g.buffer_length = 0.5; p.stream = g; add_child(p); p.play()
	out[id] = {"player": p, "play": p.get_stream_playback()}; return out[id]
