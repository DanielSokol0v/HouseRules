class_name Settings
# все настройки игрока: звук, графика, микрофон, клавиши. Хранятся в user://settings.cfg
const DEF := {"master": 0.9, "music": 0.7, "fx": 0.9, "voice": 1.0, "high": true, "scale": 1.0, "auto": true, "full": false, "vsync": true, "fps": false, "bright": 1.0,
	"mic": false, "ptt": false, "device": "Default", "gain": 1.0, "sens": 1.0, "invert": false, "ready": "", "name": "", "room": "", "lan": false}
const ACTS := [["fwd", "Вперёд", KEY_W], ["back", "Назад", KEY_S], ["left", "Влево", KEY_A], ["right", "Вправо", KEY_D], ["jump", "Прыжок", KEY_SPACE], ["run", "Бег", KEY_SHIFT], ["use", "Действие, открыть дверь", KEY_E], ["view", "Вид от лица или сзади", KEY_V],
	["torch", "Фонарик", KEY_F], ["wheel", "Колесо эмоций", KEY_T], ["talk", "Говорить (рация)", KEY_K], ["mic", "Включить микрофон", KEY_M], ["yes", "Голос «за»", KEY_Y], ["no", "Голос «против»", KEY_N],
	["map", "План здания", KEY_TAB], ["report", "Сообщить о находке", KEY_R], ["hit", "Удар, применить вещь", -1], ["sab", "Саботаж, способность", KEY_Q], ["duck", "Красться", KEY_CTRL], ["drop", "Бросить ношу, арсенал", KEY_G], ["block", "Блок, парирование, прицел", -2], ["shop", "Лавка в «Тактике»", KEY_B]]
static var v := {}
static var binds := {}
static var _path := "user://settings.cfg"
static func start() -> void:
	if v: return
	v = DEF.duplicate(); var c := ConfigFile.new()
	for a: Array in ACTS: binds[a[0]] = a[2]
	for a: String in OS.get_cmdline_user_args():
		if a == "--auto": _path = "user://settings_test.cfg"   # проверки не трогают настройки игрока
	if c.load(_path) == OK:
		for k: String in DEF: if typeof(c.get_value("set", k, DEF[k])) == typeof(DEF[k]): v[k] = c.get_value("set", k, DEF[k])
		for k: String in binds: binds[k] = int(c.get_value("keys", k, binds[k]))
		if int(c.get_value("keys", "ver", 0)) < 1 and binds.shop == KEY_C and binds.talk == KEY_B: binds.shop = KEY_B; binds.talk = KEY_K   # лавка теперь на B, как все привыкли
	for k: String in binds: _bind(k)
static func put(k: String, x: Variant) -> void:
	v[k] = x; apply(k); store()
static func store() -> void:
	var c := ConfigFile.new()
	for k: String in v: c.set_value("set", k, v[k])
	for k: String in binds: c.set_value("keys", k, binds[k])
	c.set_value("keys", "ver", 1)
	c.save(_path)
static func bus(n: String) -> int:   # громкости: музыка, звуки, голоса друзей
	var i := AudioServer.get_bus_index(n)
	if i < 0: AudioServer.add_bus(); i = AudioServer.bus_count - 1; AudioServer.set_bus_name(i, n); AudioServer.set_bus_send(i, "Master")
	return i
static func apply(k := "") -> void:
	for q: Array in [["master", "Master"], ["music", "Music"], ["fx", "Fx"], ["voice", "Voice"]]:
		if k in ["", q[0]]: var i := bus(q[1]); AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.0001, float(v[q[0]]) ** 1.6))); AudioServer.set_bus_mute(i, float(v[q[0]]) < 0.01)
	var r: Window = (Engine.get_main_loop() as SceneTree).root; var test := "--auto" in OS.get_cmdline_user_args() or DisplayServer.get_name() == "headless"
	if k in ["", "high", "scale"]: Gfx.high = v.high; Gfx.apply(); r.scaling_3d_scale = float(v.scale) * (1.0 if v.high else 0.75)
	if k in ["", "full"] and not test and (v.full or k != ""): r.mode = Window.MODE_FULLSCREEN if v.full else Window.MODE_WINDOWED
	if k in ["", "vsync"] and not test: DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if v.vsync else DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0 if v.vsync else 240
	if k in ["", "device"] and String(v.device) in AudioServer.get_input_device_list(): AudioServer.input_device = v.device
static func _bind(k: String) -> void:
	if InputMap.has_action(k): InputMap.action_erase_events(k)
	else: InputMap.add_action(k)
	var c: int = binds[k]
	if c < 0: var m := InputEventMouseButton.new(); m.button_index = -c; InputMap.action_add_event(k, m)
	else: var e := InputEventKey.new(); e.physical_keycode = c; InputMap.action_add_event(k, e)
static func rebind(k: String, code: int) -> void:   # если клавиша занята, действия меняются клавишами
	for o: String in binds:
		if binds[o] == code and o != k: binds[o] = binds[k]; _bind(o)
	binds[k] = code; _bind(k); store()
static func reset_keys() -> void:
	for a: Array in ACTS: binds[a[0]] = a[2]; _bind(a[0])
	store()
static func key(k: String) -> String:
	var c: int = binds.get(k, 0)
	if c < 0: return {1: "ЛКМ", 2: "ПКМ", 3: "СКМ"}.get(-c, "Мышь %d" % -c)
	return {KEY_SPACE: "Пробел", KEY_SHIFT: "Shift", KEY_CTRL: "Ctrl", KEY_ALT: "Alt", KEY_CAPSLOCK: "Caps", KEY_TAB: "Tab", KEY_ENTER: "Enter"}.get(c, OS.get_keycode_string(c))
