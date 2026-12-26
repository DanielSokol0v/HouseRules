extends Node
# --auto [--host|--join] --n=2 --skip --shots=ПАПКА --port= --tag= --door=race --no=1 --every=1.0 --sec=40 --voice
var a: PackedStringArray
var last := ""
var t := 0.0
var th := 0.0
var fps: Array[float] = []
var asked := false
var log_in := {}
func arg(k: String, d := "") -> String:
	for x in a:
		if x.begins_with("--" + k + "="): return x.get_slice("=", 1)
	return d
func has(k: String) -> bool: return "--" + k in a
func _ready() -> void:
	a = OS.get_cmdline_user_args(); Net.my_name = arg("name", "Бот"); Net.solo = has("solo")
	Voice.heard.connect(func(id: int, lv: float, m: int) -> void:
		if id != Net.me() and lv > 0.0: log_in["%d/%d" % [id, m]] = log_in.get("%d/%d" % [id, m], 0) + 1)
	await get_tree().create_timer(0.5).timeout
	if has("host"): Net.host(int(arg("port", "27016")))
	elif has("join"):
		await get_tree().create_timer(float(arg("wait", "1.5"))).timeout
		Net.join("127.0.0.1", int(arg("port", "27016")))
	if has("host"):
		while Net.players.size() < int(arg("n", "1")): await get_tree().process_frame
		await get_tree().create_timer(1.0).timeout; shot("room"); print("ROOM ", snappedf(t, 0.1), " ", Net.players.values().map(func(p: Dictionary) -> String: return p.kind)); await get_tree().create_timer(0.2).timeout; Net.start()
	if has("skip"):
		while get_parent().intro == null and get_parent().play == null: await get_tree().process_frame
		await get_tree().create_timer(0.7).timeout
		if get_parent().intro: get_parent()._skip.rpc()
func shot(n: String) -> void:
	if arg("shots") != "": get_viewport().get_texture().get_image().save_png("%s/%s%s.png" % [arg("shots"), arg("tag"), n])
var _ns := 0.0
var _k := 0
func _process(d: float) -> void:
	t += d; var i: Intro = get_parent().intro; var p: PlayHall = get_parent().play
	if t > float(arg("sec", "60")): _bye(); return
	if i and i.part != last and arg("shots") != "" and not has("skip"):
		last = i.part
		for k in 3: await get_tree().create_timer(1.1).timeout; shot("i_%s_%d" % [last, k])
	if i and fmod(t, 3.0) < d: print("INTRO ", snappedf(t, 0.1), " ", i.part, " ", i.skip, " ", get_parent()._skips)
	if p == null or p.me() == null: return
	th += d; fps.append(d); var m := p.me(); m.bot = true
	if fmod(th, 1.7) < d: m.wish = Vector2(randf_range(-0.4, 0.4), -1.0) if randf() < 0.8 else Vector2.ZERO; m.yaw += randf_range(-1.4, 1.4)
	if th > 1.5 and th - d <= 1.5: m.emote(Player.EMOTES[Net.me() % 5])
	m.first = has("first"); m.lit = has("torch")
	if has("voice"):
		var x := PackedVector2Array(); x.resize(int(48000 * d)); var man := int(th / 2.0) % 3; var am: float = [0.012, 0.10, 0.55][man]; var on := fmod(th, 2.0) < 1.5
		for q in x.size(): var v := ((randf() * 2.0 - 1.0) * am if man == 0 else sin((th + q / 48000.0) * 1300.0) * am * (0.7 + 0.3 * sin(th * 20.0))) if on else randf() * 0.001; x[q] = Vector2(v, v)
		if not Voice.on: Voice.on = true
		Voice.feed(x, 48000.0)
	if has("host") and arg("door") != "" and not asked and Net.all_here() and th > float(arg("ask", "4")): asked = true; p.ask(arg("door"))
	if p.vote and not Net.me() in p.vote.votes and p.vote.left < 19.0 - fmod(Net.me(), 7) * 0.3: p.cast(arg("no") == "")
	_ns -= d
	if arg("shots") != "" and _ns < 0.0: _ns = float(arg("every", "1.0")); shot("h_%02d" % _k); _k += 1
func _bye() -> void:
	set_process(false); fps.sort(); var p: PlayHall = get_parent().play; var n := fps.size()
	print("BYE ", arg("tag"), " игроков ", Net.players.size(), " зверей разных ", _uniq(), " кадр ср ", snappedf(1000.0 * fps.reduce(func(x: float, y: float) -> float: return x + y, 0.0) / maxi(n, 1), 0.01), " мс, худшие 1% ", snappedf(1000.0 * fps[int(n * 0.99)], 0.1) if n else 0, " | все в холле ", Net.all_here(), " | сообщение ", get_parent()._msg.text, " | busy ", p.busy if p else "-", " | слышал ", log_in)
	if p: print("POS ", arg("tag"), " ", p.players.keys().map(func(k: int) -> String: var q: Vector3 = p.players[k].position; return "%d:%.1f,%.1f,%.1f" % [k % 1000, q.x, q.y, q.z]))
	get_tree().quit()
func _uniq() -> int:
	var s := {}
	for p: Dictionary in Net.players.values(): s[p.kind] = 1
	return s.size()
