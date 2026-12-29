extends Node
# Голос: микрофон -> 16 кГц -> сжатие 4 бита -> всем игрокам; у каждого звучит из его зверя. Заодно понимает шёпот, речь и крик.
signal heard(id: int, level: float, manner: int)   # manner: 0 шёпот, 1 речь, 2 крик
const RATE := 16000
const FRAME := 640
var on := false: set = _set_on
var testing := false: set = _set_test   # открыта проверка в настройках
var echo := false          # слушать себя
var meter := 0.0           # живой уровень для полоски
var dead := 0.0            # сколько секунд из микрофона не идёт вообще ничего
var _me: AudioStreamGeneratorPlayback
var _room_ := 0
var _open_ := false
var _mep: AudioStreamPlayer
const FAR := [7.0, 18.0, 30.0]   # докуда долетает шёпот, речь, крик
var level := 0.0
var manner := 1
var _live := false          # микрофон включён
var _acc := 0.0
var _last := 0.0
var _lp := [0.0, 0.0, 0.0, 0.0]   # память фильтра
var _buf := PackedFloat32Array()
var _noise := 0.004
var _usual := 0.07
var _hold := 0
var _enc := [0, 0]
var rule := Callable()      # режим решает, слышно ли голос и как: (id, динамик, манера) -> слышно
var ears: Array = []        # кому говорю; пусто значит всем
var out := {}               # id -> {player, play, dec, wait}
const STEP: Array[int] = [7,8,9,10,11,12,13,14,16,17,19,21,23,25,28,31,34,37,41,45,50,55,60,66,73,80,88,97,107,118,130,143,157,173,190,209,230,253,279,307,337,371,408,449,494,544,598,658,724,796,876,963,1060,1166,1282,1411,1552,1707,1878,2066,2272,2499,2749,3024,3327,3660,4026,4428,4871,5358,5894,6484,7132,7845,8630,9493,10442,11487,12635,13899,15289,16818,18500,20350,22385,24623,27086,29794,32767]
const IDX: Array[int] = [-1, -1, -1, -1, 2, 4, 6, 8]

func _ready() -> void:
	Settings.start(); Settings.apply("voice"); _open_ = true
	_mep = AudioStreamPlayer.new(); var g := AudioStreamGenerator.new(); g.mix_rate = RATE; g.buffer_length = 0.5; _mep.stream = g; add_child(_mep); if Settings.v.mic: on = true
func _set_on(v: bool) -> void:
	on = v; _run()
	if not v: level = 0.0; heard.emit(multiplayer.get_unique_id(), 0.0, 1)
	if Settings.v.get("mic", v) != v: Settings.v.mic = v; Settings.store()
func _set_test(v: bool) -> void:
	testing = v; dead = 0.0; meter = 0.0; _run()
func _run() -> void:
	if not _open_: return
	var want := on or testing
	if want == _live: return
	_live = want; AudioServer.set_input_device_active(want); if want: _drop()
func _drop() -> void: AudioServer.get_input_frames(AudioServer.get_input_frames_available())   # старые остатки не нужны
func restart() -> void:
	if _live: AudioServer.set_input_device_active(false); _live = false; dead = 0.0; await get_tree().create_timer(0.2).timeout; _run()
func pressed() -> bool:   # можно ли сейчас говорить: рация или свободный микрофон
	if not Settings.v.ptt: return true
	var f := get_viewport().gui_get_focus_owner(); return Input.is_action_pressed("talk") and not f is LineEdit
func _process(_d: float) -> void:
	meter = maxf(0.0, meter - _d * 1.6)
	if echo and not _mep.playing: _mep.play(); _me = _mep.get_stream_playback(); _room_ = _me.get_frames_available()
	elif not echo and _mep.playing: _mep.stop(); _me = null
	if not on and not testing: return
	dead += _d
	# напрямую с устройства: через шину при объёмных наушниках 7.1 звук приходит вчетверо чаще и рубится пустотой
	var n := AudioServer.get_input_frames_available(); if n > 0: feed(AudioServer.get_input_frames(n), AudioServer.get_input_mix_rate())
func feed(x: PackedVector2Array, rate: float) -> void:   # отдельно от микрофона, чтобы можно было проверить
	var st := RATE / rate; var k: float = Settings.v.gain * 0.5
	var w := tan(PI * 6600.0 / rate); var g1 := 1.0 / (1.0 + w * (w + 1.848)); var g2 := 1.0 / (1.0 + w * (w + 0.765)); var a: float = _lp[0]; var b: float = _lp[1]; var c: float = _lp[2]; var e: float = _lp[3]
	for v in x:   # срезать верх, который не помещается в 16 кГц, потом взять точку между отсчётами
		var s := (v.x + v.y) * k; var h := (s - (w + 1.848) * a - b) * g1; var m := w * h + a; var lo := w * m + b; a = w * h + m; b = w * m + lo
		h = (lo - (w + 0.765) * c - e) * g2; m = w * h + c; lo = w * m + e; c = w * h + m; e = w * m + lo; _acc += st
		if _acc >= 1.0:
			_acc -= 1.0; var o := lerpf(lo, _last, _acc / st); if absf(o) > 0.7: o = signf(o) * (0.7 + 0.3 * tanh((absf(o) - 0.7) / 0.3))   # громкий крик не трещит
			_buf.append(o)
			if _buf.size() >= FRAME: _frame(_buf); _buf = PackedFloat32Array()
		_last = lo
	_lp = [a, b, c, e]
func _frame(b: PackedFloat32Array) -> void:
	var e := 0.0; var z := 0; var p := 0.0; var hi := 0.0
	for v in b: e += v * v; hi += (v - p) * (v - p); z += 1 if (v > 0) != (p > 0) else 0; p = v
	var r := sqrt(e / b.size())
	if r > 0.00002: dead = 0.0
	meter = maxf(meter, clampf((linear_to_db(maxf(r, 0.00001)) + 56.0) / 48.0, 0.0, 1.0))
	if _me: _push(b)
	var open := pressed() or testing
	var airy := hi / maxf(e, 1e-9)   # шёпот шипит: много верха, мало силы
	if r < _noise * 1.5: _noise = lerpf(_noise, r, 0.10)
	else: _noise = minf(_noise * 1.004 + 0.000002, 0.03)
	var speak := open and r > maxf(_noise * 2.6, 0.0035); _hold = 6 if speak else maxi(0, _hold - 1) if open else mini(_hold, 1) - 1
	if speak:
		manner = 2 if r > _usual * 2.3 and r > 0.12 else 0 if (airy > 0.55 and r < _usual * 0.8) or r < _usual * 0.30 else 1
		if manner == 1: _usual = clampf(lerpf(_usual, r, 0.03), 0.02, 0.16)
		level = clampf(r / (_usual * (3.4 if manner == 2 else 1.7 if manner == 1 else 0.6)), 0.15, 1.0)
	else: level = 0.0
	if _hold > 0:
		var data := encode(b, _enc); heard.emit(multiplayer.get_unique_id(), level, manner)
		if on and Net.online() and Net.players.size() > 1: _tell(data, int(level * 255), manner)
	elif _hold == 0: heard.emit(multiplayer.get_unique_id(), 0.0, 1)
func _tell(b: PackedByteArray, lv: int, mn: int) -> void:
	if ears.is_empty(): _say.rpc(b, lv, mn); return
	for id: int in ears: if id != Net.me() and id in Net.players: _say.rpc_id(id, b, lv, mn)
func plain() -> void:   # вернуть обычную слышимость
	rule = Callable(); ears = []
	for id: int in out:
		var p: Node = out[id].player if is_instance_valid(out[id].player) else null
		if p is AudioStreamPlayer3D: p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE; p.panning_strength = 1.0; p.bus = "Voice"; p.volume_db = 5.0; p.max_distance = FAR[1]
func _push(b: PackedFloat32Array) -> void:
	var f := PackedVector2Array(); f.resize(b.size())
	for i in b.size(): f[i] = Vector2(b[i], b[i])
	_room_ = _queue(_me, f, _room_)
static func _queue(pb: AudioStreamGeneratorPlayback, f: PackedVector2Array, full: int) -> int:   # запас 100 мс, когда очередь опустела; лишнее отставание выбросить
	var free := pb.get_frames_available(); full = maxi(full, free); var q := full - free
	if q < 200: var gap := PackedVector2Array(); gap.resize(1600); pb.push_buffer(gap)
	elif q > 5200: return full
	if pb.can_push_buffer(f.size()): pb.push_buffer(f)
	return full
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
	if rule.is_valid() and not rule.call(id, out[id].player if id in out and is_instance_valid(out[id].player) else null, mn): return
	heard.emit(id, lv / 255.0, clampi(mn, 0, 2)); var o: Dictionary = out.get(id, {})
	if o.is_empty() or not is_instance_valid(o.player): o = _flat(id)
	if o.player is AudioStreamPlayer3D and not rule.is_valid(): o.player.max_distance = lerpf(o.player.max_distance, FAR[clampi(mn, 0, 2)], 0.35)
	var f := decode(d); var pb: AudioStreamGeneratorPlayback = o.play
	o.full = _queue(pb, f, o.get("full", 0))
func attach(id: int, node: Node3D) -> void:
	if id in out and is_instance_valid(out[id].player) and out[id].player is AudioStreamPlayer: out[id].player.queue_free()
	var p := AudioStreamPlayer3D.new()
	var g := AudioStreamGenerator.new()
	g.mix_rate = RATE
	g.buffer_length = 0.5
	p.stream = g
	p.position.y = 0.8
	p.unit_size = 3.5
	p.max_distance = FAR[1]   # дальше полная тишина
	p.volume_db = 5.0; p.bus = "Voice"
	p.attenuation_filter_cutoff_hz = 20500
	node.add_child(p)
	p.play()
	out[id] = {"player": p, "play": p.get_stream_playback()}
func _flat(id: int) -> Dictionary:   # пока зверя рядом нет (комната ожидания, заставка), голос просто слышен
	var p := AudioStreamPlayer.new(); var g := AudioStreamGenerator.new(); g.mix_rate = RATE; g.buffer_length = 0.5; p.stream = g; p.bus = "Voice"; add_child(p); p.play()
	out[id] = {"player": p, "play": p.get_stream_playback()}; return out[id]
