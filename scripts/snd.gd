extends Node
# звук: эффекты, музыка с плавной сменой, речь призрака
var lines: Dictionary
const CALM := ["m_hall", "m_hall2", "m_quest", "m_qvillage", "m_qforest", "m_qswamp", "m_qgrave", "m_qpalace", "m_qrock", "m_qshroom", "m_qsnow", "m_qnight", "m_qstorm", "m_qcave", "m_qcastle", "m_qcrypt", "m_camp", "m_camp2", "m_hunter", "m_manor", "m_manor2", "m_crew", "m_crew2"]
var _mus: AudioStreamPlayer
var _name := ""
var _c := {}
var open_air := false         # под открытым небом без эха зала: направление слышно точнее
var _left := {}               # где прервалась тема: вернётся с того же места
func _ready() -> void:
	Settings.start(); Settings.apply("fx"); Settings.apply("music"); Settings.apply("master")
	AudioServer.add_bus(); var b := AudioServer.bus_count - 1; AudioServer.set_bus_name(b, "Hall"); AudioServer.set_bus_send(b, "Fx")   # эхо большого зала
	var rv := AudioEffectReverb.new(); rv.room_size = 0.72; rv.damping = 0.55; rv.wet = 0.20; rv.dry = 1.0; rv.hipass = 0.15; AudioServer.add_bus_effect(b, rv)
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	lines = JSON.parse_string(FileAccess.get_file_as_string("res://audio/lines.json"))
func get_s(n: String, loop := false) -> AudioStream:
	if n in _c: return _c[n]
	var f := "res://audio/%s.wav" % n; var s: AudioStreamWAV = load(f) if ResourceLoader.exists(f) else null
	if s == null: push_warning("нет звука " + n); s = AudioStreamWAV.new(); s.data = PackedByteArray([0, 0, 0, 0]); s.format = AudioStreamWAV.FORMAT_16_BITS; loop = false   # без одного звука игра живёт дальше
	if loop: s = s.duplicate(); s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_begin = 0; s.loop_end = int(s.get_length() * s.mix_rate)
	_c[n] = s; return s
func forget() -> void:   # музыка и фон мест, где нас уже нет
	var probe := {0: RefCounted.new()}; var idle := Warm._refs(probe, 0)   # короткие звуки оставляем, чтобы не дёргалось
	for k: String in _c.keys(): if Warm._refs(_c, k) <= idle and (_c[k] as AudioStream).get_length() > 8.0: _c.erase(k)
func play(n: String, db := 0.0, pitch := 1.0) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = get_s(n); p.bus = "Fx"
	p.volume_db = db
	p.pitch_scale = pitch
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
	return p
var _cnt := {}
func count(key: String, left: float, top := 10, marks := true) -> void:   # диктор считает вслух: одна минута, тридцать секунд, последние top секунд
	var c := ceili(left); var o: int = _cnt.get(key, c); _cnt[key] = c
	if c >= o or o - c > 2: return
	if c <= top and c >= 1 and c <= 10: play("v_n%d" % c, -1.0)
	elif marks and c in [60, 30]: play("v_n%d" % c, -1.0)
func at(n: String, node: Node3D, db := 0.0, pitch := 1.0, loop := false) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new(); p.stream = get_s(n, loop); p.volume_db = db; p.pitch_scale = pitch; p.unit_size = 6.0; p.bus = "Fx" if open_air else "Hall"; p.max_distance = 50; p.panning_strength = 1.5 if open_air else 1.0; node.add_child(p); p.play()
	if not loop: p.finished.connect(p.queue_free)
	return p
func bed(n: String, db: float, under: Node) -> AudioStreamPlayer:   # ровный фон, живёт вместе со сценой
	var p := AudioStreamPlayer.new(); p.stream = get_s(n, true); p.bus = "Fx"; p.volume_db = -50.0; under.add_child(p); p.play(); p.create_tween().tween_property(p, "volume_db", db, 2.0); return p
func music(n: String, db := -10.0, fade := 1.5) -> void:
	if n == _name: return
	if _mus and is_instance_valid(_mus): _left[_name] = _mus.get_playback_position()
	_name = n
	if _mus: var o := _mus; var t := create_tween(); t.tween_property(o, "volume_db", -50.0, fade); t.tween_callback(o.queue_free); _mus = null
	if n == "": return
	_mus = AudioStreamPlayer.new(); _mus.bus = "Music"; _mus.stream = get_s(n, n != "m_arrive"); _mus.volume_db = -40.0; add_child(_mus); _mus.play(_left.get(n, 0.0) if n in CALM and n in _left else 0.0); create_tween().tween_property(_mus, "volume_db", db, fade)
func duck(v: bool) -> void:
	if _mus: create_tween().tween_property(_mus, "volume_db", -22.0 if v else -10.0, 0.4)
func babble(node: Node3D, kind: String, syl: int) -> void:   # лепет зверя
	var base: float = 0.85 + 0.09 * (Animal.KINDS.find(kind) * 5 % 12)
	for i in syl:
		if not is_instance_valid(node) or not node.is_inside_tree(): return
		at("talk%d" % (randi() % 8), node, -2.0, base * randf_range(0.92, 1.12)); await get_tree().create_timer(randf_range(0.10, 0.17)).timeout
