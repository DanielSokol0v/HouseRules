extends Node
# Сеть: комната на 2-12 игроков. Через Steam (если плагин стоит и Steam запущен) или по адресу. Сервер раздаёт зверей случайно и без повторов.
signal changed
signal failed(why: String)
signal ended(why: String)
signal begin
signal found
signal arrived(id: int)      # кто-то вошёл в холл
signal trying(what: String)  # идёт подключение, что сказать игроку
signal pinged                # пришли свежие задержки
const PORT := 27016
const MAX := 12
const MIN := 1             # пока можно и одному, посмотреть дом
const STEAM_APP := 480
const ICE := 104            # k_ESteamNetworkingConfig_P2P_Transport_ICE_Enable
var players := {}          # id -> {name, kind}
var my_name := ""
var solo := false          # только для проверок: разрешает начать одному
var playing := false
var here := {}             # кто уже в холле: только им можно слать движение
var late := false          # вошли, когда игра уже идёт
var steam: Object = null
var steam_ok := false
var lobby := 0
var room := ""             # название комнаты: латиница и цифры
var busy := false          # идёт поиск или создание комнаты
const VER := "21"
var pings := {}            # id -> [мс, потери в процентах], у хозяина и у всех гостей
var _run := 0              # номер подключения: новое отменяет старое
var _back := false         # возвращаемся после обрыва
var _goal := {}            # куда подключались: {steam} или {ip, port}
var _joined := [0, 0]      # ответ Steam на вход: лобби и код
var _no := ""              # хозяин отказал
var _told := false         # хозяин попрощался сам
var _token := "%08x%08x" % [randi(), randi()]   # по нему хозяин узнаёт вернувшегося
var _tok := {}             # у хозяина: id -> token
var _old := {}             # у хозяина: token -> зверь
var _ear: PacketPeerUDP    # хозяин слушает, не ищут ли его комнату в домашней сети
var _ask: PacketPeerUDP    # гость ищет
var _seen := {}            # что нашлось: steam -> лобби, lan -> адрес

func _ready() -> void:
	multiplayer.peer_disconnected.connect(_gone); multiplayer.connected_to_server.connect(func() -> void: _hello.rpc_id(1, my_name, _token, VER))
	multiplayer.peer_connected.connect(func(id: int) -> void:   # пока игра грузит карту, она молчит: не считать это обрывом
		var p := multiplayer.multiplayer_peer
		if p is ENetMultiplayerPeer and p.get_peer(id): p.get_peer(id).set_timeout(64, 15000, 45000))
	multiplayer.server_disconnected.connect(_cut)
	Settings.start(); my_name = OS.get_environment("USERNAME").substr(0, 16)
	if my_name == "": my_name = "Игрок"
	_steam_start()
	if Settings.v.name != "": my_name = Settings.v.name

var steam_why := ""   # почему нет Steam: files значит рядом с игрой нет её файлов, off значит Steam закрыт или ещё не вошёл
signal steam_up       # связь со Steam появилась уже после запуска игры
func _steam_start() -> void:
	if "--nosteam" in OS.get_cmdline_user_args(): return
	if not Engine.has_singleton("Steam") or not ClassDB.class_exists("SteamMultiplayerPeer"): steam_why = "files"; return
	if not _steam_try():
		steam_why = "off"; var t := Timer.new(); t.wait_time = 4.0; t.autostart = true; add_child(t)   # Steam могли открыть позже игры
		t.timeout.connect(func() -> void: if not online() and not busy and _steam_try(): steam_why = ""; t.queue_free(); steam_up.emit())
var _late := 0
func _steam_try() -> bool:
	if "--steamlate" in OS.get_cmdline_user_args() and _late < 2: _late += 1; return false   # проверка: первые попытки мимо
	steam = Engine.get_singleton("Steam"); var r: Dictionary = steam.call("steamInitEx", STEAM_APP, true); steam_ok = int(r.get("status", 1)) == 0
	if not steam_ok: print("Steam: ", r); return false
	steam.call("setGlobalConfigValueInt32", ICE, 0x7fffffff)   # сначала напрямую: ближайший сервер Steam за тысячи километров, через него 160 мс даже в одном городе
	my_name = String(steam.call("getPersonaName")).substr(0, 20)
	steam.connect("lobby_created", func(ok: int, id: int) -> void:
		if ok != 1: failed.emit("Steam не смог создать комнату."); return
		lobby = id
		for q: Array in [["room", room], ["ver", VER], ["host", str(steam.call("getSteamID"))]]: steam.call("setLobbyData", id, q[0], q[1])
		var p: MultiplayerPeer = ClassDB.instantiate("SteamMultiplayerPeer")
		if p.call("create_host", 0) != OK: failed.emit("Steam не смог открыть комнату."); return
		multiplayer.multiplayer_peer = p; busy = false; _open()
		steam.call("setLobbyData", id, "game", "houserules"))   # последним: раньше, чем комната открыта, её никто не найдёт
	steam.connect("lobby_match_list", func(l: Array) -> void: _seen.steam = l[0] if l.size() else 0; found.emit())
	steam.call("initRelayNetworkAccess")
	steam.connect("lobby_joined", func(id: int, _p: int, _l: bool, res: int) -> void:
		if int(_goal.get("steam", 0)) == id: _joined = [id, res]
		elif id != lobby and res == 1: steam.call("leaveLobby", id))   # ответ на вход, который уже отменили
	steam.connect("join_requested", func(id: int, _friend: int) -> void:
		if id == lobby and online(): return
		if online(): ended.emit("Вхожу в комнату друга...")
		join_lobby(id))
	var a := OS.get_cmdline_args()
	for i in a.size() - 1:
		if a[i] == "+connect_lobby": join_lobby.call_deferred(int(a[i + 1]))

	return true
static func clean(s: String) -> String:   # название комнаты: только латиница и цифры, большими
	var o := ""
	for c in s.to_upper(): if (c >= "A" and c <= "Z") or (c >= "0" and c <= "9"): o += c
	return o.substr(0, 12)
static func fresh() -> String:
	return ["GHOST", "CLOWN", "MANOR", "BOO", "SPOOKY", "CANDLE"].pick_random() + str(randi_range(10, 99))
func by_steam() -> bool:
	return steam_ok and not Settings.v.lan
func create(n: String) -> void:   # новая комната: через Steam, а без него в домашней сети
	if busy and not _back: return
	n = clean(n)
	if n == "": n = fresh()
	stop(); busy = true
	if await _search(n, 1.6): busy = false; failed.emit("Комната %s уже есть. Войдите в неё или придумайте другое название." % n); return
	room = n
	if by_steam(): steam.call("createLobby", 2, MAX)
	else: busy = false; host()
func enter(n: String) -> void:   # войти по названию; адрес тоже подходит, но на экране его нет
	if busy and not _back: return
	n = n.strip_edges()
	if n.count(".") == 3: join(n); return
	n = clean(n)
	if n == "": failed.emit("Впишите название комнаты."); return
	stop(); busy = true; var my := _run; var ok: bool = await _search(n, 9.0)
	if my != _run: return
	busy = false
	if not ok: failed.emit("Комнаты %s нет. Проверьте название и что друг уже её создал." % n + ("" + (" В Hamachi и Radmin впишите вместо названия адрес хозяина." if Settings.v.lan else "") if steam_ok else " Через интернет нужен запущенный Steam у обоих.")); return
	room = n
	if _seen.get("lan", "") != "": join(_seen.lan)
	else: join_lobby(_seen.steam)
func _search(n: String, sec: float) -> bool:
	_seen = {}; _ask = PacketPeerUDP.new(); _ask.set_broadcast_enabled(true); _ask.bind(0); var t := 0.0; var again := 0.0
	var more := 0.0
	while t < sec:
		if steam_ok and more <= 0.0:   # новая комната появляется в списке Steam не сразу: спрашиваем снова
			more = 2.5; _seen.erase("steam")
			for q: Array in [["game", "houserules"], ["room", n], ["ver", VER]]: steam.call("addRequestLobbyListStringFilter", q[0], q[1], 0)
			steam.call("addRequestLobbyListDistanceFilter", 3); steam.call("requestLobbyList")
		if again <= 0.0:
			again = 0.5
			for a: String in _wide(): _ask.set_dest_address(a, PORT + 1); _ask.put_packet(("HOUSE?" + VER + n).to_utf8_buffer())
		await get_tree().process_frame; var d := get_process_delta_time(); t += d; again -= d; more -= d
		while _ask.get_available_packet_count() > 0:
			var m := _ask.get_packet().get_string_from_utf8()
			if m.begins_with("HOUSE!" + VER + n + "|"): _seen.lan = _ask.get_packet_ip() + ":" + str(int(m.get_slice("|", 1)))
		if _seen.get("lan", "") != "" or int(_seen.get("steam", 0)) != 0: break
		if sec < 3.0 and t > 1.5 and "steam" in _seen: break
	_ask.close(); return _seen.get("lan", "") != "" or int(_seen.get("steam", 0)) != 0
func _wide() -> PackedStringArray:   # куда кричать «чья комната»: вся домашняя сеть и общие виртуальные сети
	var r := PackedStringArray(["255.255.255.255", "127.0.0.1"])
	for a in addresses(): var q := a.split("."); r.append(".".join([q[0], q[1], q[2], "255"])); if q[0] in ["25", "26"]: r.append(q[0] + ".255.255.255")
	return r
func _notification(w: int) -> void:
	if w == NOTIFICATION_WM_CLOSE_REQUEST and is_host(): stop()   # закрыли окно: попрощаться с гостями
var _pt := 0.0
var _got := {}             # id -> сколько ответов подряд не пришло
func _route(id: int) -> String:   # как идёт связь с гостем: напрямую или через серверы Steam
	var p := multiplayer.multiplayer_peer; if not p.is_class("SteamMultiplayerPeer"): return ""
	var q: Object = p.call("get_peer", id); if q == null: return ""
	var i: Dictionary = steam.call("getConnectionInfo", q.call("get_connection_handle")); if not "flags" in i: return ""
	return "через Steam" if int(i.flags) & 16 else "напрямую"
func _process(d: float) -> void:
	if is_host() and players.size() > 1:
		_pt -= d
		if _pt <= 0.0:
			_pt = 1.0
			for id: int in players:
				if id == 1: continue
				_got[id] = int(_got.get(id, 0)) + 1
				if int(_got[id]) > 1: pings[id] = [pings[id][0] if id in pings else 0, mini(100, int((pings[id][1] if id in pings else 0) * 0.8 + 20))]
				elif id in pings: pings[id][1] = int(pings[id][1] * 0.8)
			for id: int in pings.keys(): if not id in players: pings.erase(id)
			for id: int in pings: pings[id] = [pings[id][0], pings[id][1], _route(id)]
			_tick.rpc(Time.get_ticks_msec(), pings); pinged.emit()
	if _ear == null: return
	while _ear.get_available_packet_count() > 0:
		if _ear.get_packet().get_string_from_utf8() == "HOUSE?" + VER + room: _ear.set_dest_address(_ear.get_packet_ip(), _ear.get_packet_port()); _ear.put_packet(("HOUSE!" + VER + room + "|" + str(_port)).to_utf8_buffer())
var _port := PORT
func join_lobby(id: int) -> void:
	if not steam_ok or id == 0: return
	stop(); _reach({"steam": id}, 5)
func _wait(sec: float, my: int, ready: Callable) -> bool:   # ждать, пока не сбудется, не дольше sec
	var t := Time.get_ticks_msec() + int(sec * 1000.0)
	while my == _run and Time.get_ticks_msec() < t:
		if ready.call(): return true
		await get_tree().process_frame
	return my == _run and ready.call()
func _reach(goal: Dictionary, tries: int, back := false) -> void:   # подключаться, пока не выйдет: одна неудача ещё не отказ
	_run += 1; var my := _run; _goal = goal; busy = true; _back = back; var why := ""
	for i in tries:
		trying.emit(("Связь прервалась. Возвращаюсь в комнату" if back else "Подключаюсь к комнате") + (", попытка %d из %d..." % [i + 1, tries] if i or back else "..."))
		_drop(); await _wait(0.1 if i == 0 else 1.2, my, func() -> bool: return false)
		if my != _run: return
		why = await _once(goal, my)
		if my != _run: return
		if why == "": busy = false; _back = false; return
		print("Вход, попытка ", i + 1, ": ", why)
		if why.begins_with("!"): break
	stop(); failed.emit(why.trim_prefix("!"))
func _once(goal: Dictionary, my: int) -> String:   # пусто: мы в комнате; с «!» повторять незачем
	_no = ""; _told = false; var p: MultiplayerPeer
	if "steam" in goal:
		_joined = [0, 0]; steam.call("joinLobby", goal.steam)
		if not await _wait(10.0, my, func() -> bool: return _joined[0] != 0): return "Steam не ответил. Проверьте, что он в сети, и попробуйте ещё раз."
		if _joined[1] != 1: return {2: "!Этой комнаты уже нет.", 3: "Steam не пустил в комнату.", 4: "!Комната полная: в ней уже 12 игроков."}.get(_joined[1], "Steam не пустил в комнату (код %d)." % _joined[1])
		lobby = goal.steam; room = steam.call("getLobbyData", lobby, "room"); var ver: String = steam.call("getLobbyData", lobby, "ver")
		if ver != "" and ver != VER: return "!У вас и у друга разные версии игры. Скачайте обоим последнюю."
		var own := int(steam.call("getLobbyOwner", lobby)); var boss := int(String(steam.call("getLobbyData", lobby, "host")))
		if own == int(steam.call("getSteamID")) or (boss != 0 and own != boss): return "!Хозяин комнаты вышел, игра закончилась."
		if steam.has_method("getRelayNetworkStatus"): await _wait(4.0, my, func() -> bool: return int(steam.call("getRelayNetworkStatus")) == 100)
		if my != _run: return "отменено"
		p = ClassDB.instantiate("SteamMultiplayerPeer")
		if p.call("create_client", own, 0) != OK: return "Не удалось подключиться к другу через Steam."
	else:
		p = ENetMultiplayerPeer.new()
		if (p as ENetMultiplayerPeer).create_client(goal.ip, goal.port) != OK: return "!Неверный адрес."
	multiplayer.multiplayer_peer = p
	await _wait(14.0, my, func() -> bool: return p.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTING)
	if my != _run: return "отменено"
	if p.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED: return "Комната нашлась, но связаться с хозяином не вышло. Попробуйте ещё раз."
	await _wait(12.0, my, func() -> bool: return players.size() > 0 or _no != "" or p.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED)
	if _no != "": return "!" + _no
	return "" if players.size() > 0 else "Хозяин комнаты не ответил. Попробуйте ещё раз."
func _cut() -> void:   # связь с хозяином пропала
	if players.is_empty() or busy: return   # ещё подключаемся: этим занят _reach
	var g := _goal.duplicate(); var bye := _told; stop()
	if bye or g.is_empty(): ended.emit("Хозяин комнаты вышел, игра закончилась."); return
	ended.emit("Связь прервалась."); _reach(g, 6, true)
@rpc("authority", "call_remote", "reliable") func _bye() -> void: _told = true
@rpc("authority", "call_remote", "unreliable", 3) func _tick(ms: int, all: Dictionary) -> void: pings = all; _tock.rpc_id(1, ms); pinged.emit()
@rpc("any_peer", "call_remote", "unreliable", 3) func _tock(ms: int) -> void:
	var id := multiplayer.get_remote_sender_id(); if not id in players: return
	var v := clampi(Time.get_ticks_msec() - ms, 0, 9999); _got[id] = 0; pings[id] = [int(lerpf(pings[id][0], v, 0.4)) if id in pings else v, pings[id][1] if id in pings else 0]
func pals() -> Array:   # друзья в сети, которых ещё нет в комнате; сначала те, у кого открыта игра
	var o := []; if not steam_ok: return o
	var here := {}
	if lobby: for i in int(steam.call("getNumLobbyMembers", lobby)): here[int(steam.call("getLobbyMemberByIndex", lobby, i))] = true
	for i in int(steam.call("getFriendCount", 4)):
		var id := int(steam.call("getFriendByIndex", i, 4)); var st := int(steam.call("getFriendPersonaState", id)); if st == 0 or id in here: continue
		var g: Variant = steam.call("getFriendGamePlayed", id); var app := int(g.get("id", 0)) if g is Dictionary else 0
		o.append({"id": id, "name": String(steam.call("getFriendPersonaName", id)), "game": app == STEAM_APP, "away": st in [3, 4]})
	o.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.name.naturalnocasecmp_to(b.name) < 0 if a.game == b.game else a.game); return o
func call_pal(id: int) -> bool: return steam_ok and lobby != 0 and bool(steam.call("inviteUserToLobby", lobby, id))
func host(port := PORT) -> bool:
	stop(); var p := ENetMultiplayerPeer.new()
	if p.create_server(port, MAX + 3) != OK: failed.emit("Порт %d занят: игра уже запущена?" % port); return false
	multiplayer.multiplayer_peer = p; _port = port; _ear = PacketPeerUDP.new()
	if room == "": room = fresh()
	if _ear.bind(PORT + 1) != OK: _ear = null
	_open(); return true
func join(ip: String, port := PORT) -> bool:
	if ":" in ip: port = int(ip.get_slice(":", 1)); ip = ip.get_slice(":", 0)
	stop(); _reach({"ip": ip, "port": port}, 4); return true
func stop() -> void:
	_run += 1; busy = false; _back = false
	if is_host() and players.size() > 1: _bye.rpc(); multiplayer.poll(); OS.delay_msec(40); multiplayer.poll()   # чтобы гости не пытались вернуться
	_goal = {}; _tok.clear(); _old.clear(); _drop()
func _drop() -> void:
	if steam_ok and lobby: steam.call("leaveLobby", lobby)
	if _ear: _ear.close(); _ear = null
	lobby = 0; players.clear(); here.clear(); pings.clear(); _got.clear(); playing = false; late = false
	if multiplayer.multiplayer_peer and not multiplayer.multiplayer_peer is OfflineMultiplayerPeer: multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
func online() -> bool:
	return players.size() > 0
func me() -> int:
	return multiplayer.get_unique_id()
func is_host() -> bool:
	return online() and multiplayer.is_server()
const VPN := {"hamachi": "Hamachi", "radmin": "Radmin VPN", "zerotier": "ZeroTier", "tailscale": "Tailscale"}
func my_address() -> Array:   # [сеть, адрес], который дать друзьям: сначала общая сеть через программу, потом домашняя
	var home := []
	for i: Dictionary in IP.get_local_interfaces():
		var n := (String(i.friendly) + " " + String(i.name)).to_lower()
		for a: String in i.addresses:
			if a.count(".") != 3 or a.begins_with("127.") or a.begins_with("169.254."): continue
			for k: String in VPN: if k in n: return [VPN[k], a]
			if home.is_empty() and (a.begins_with("192.168.") or a.begins_with("10.")) and not "virtual" in n and not "vethernet" in n: home = ["домашняя сеть", a]
	return home
func addresses() -> PackedStringArray:
	var r := PackedStringArray()
	for a in IP.get_local_addresses():
		if a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169.254."): r.append(a)
	return r

func _free_kind(want := "") -> String:
	var f: Array = Animal.KINDS.duplicate()
	for p: Dictionary in players.values(): f.erase(p.kind)
	if want in f: return want
	return f.pick_random() if f.size() else ""
func _open() -> void:
	players = {1: {"name": my_name, "kind": _free_kind()}}
	changed.emit()
@rpc("any_peer", "call_remote", "reliable") func _hello(n: String, token := "", ver := "") -> void:
	if not multiplayer.is_server(): return
	var id := multiplayer.get_remote_sender_id()
	if id in players: return
	if ver != VER: _refuse.rpc_id(id, "У вас и у друга разные версии игры. Скачайте обоим последнюю."); return
	for o: int in _tok.keys():   # вернулся раньше, чем мы заметили обрыв
		if _tok[o] == token and o != id and o in players: _gone(o)
	var k := _free_kind(_old.get(token, ""))
	if k == "" or players.size() >= MAX: _refuse.rpc_id(id, "Комната полная: в ней уже 12 игроков."); return
	_tok[id] = token; _old[token] = k
	players[id] = {"name": n.strip_edges().substr(0, 20) if n.strip_edges() != "" else "Гость", "kind": k}; _share()
@rpc("authority", "call_remote", "reliable") func _refuse(why: String) -> void: _no = why
func _share() -> void:
	_list.rpc(players, playing, here)
	changed.emit()
@rpc("authority", "call_remote", "reliable") func _list(p: Dictionary, run: bool, h: Dictionary) -> void:
	if not me() in p: return   # нас ещё не записали: список придёт снова
	late = run and not playing; players = p; here = h; playing = run; changed.emit()
	if late: begin.emit()
func _gone(id: int) -> void:
	if not multiplayer.is_server(): return
	if not id in players: return
	players.erase(id); _tok.erase(id); pings.erase(id)
	here.erase(id); _share()
func can_start() -> bool:
	return is_host() and (players.size() >= MIN or solo)
func start() -> void:
	if not can_start() or playing: return
	_share(); _begin.rpc()
@rpc("authority", "call_local", "reliable") func _begin() -> void:
	if players.is_empty(): return   # подключились в эту самую секунду: войдём как опоздавшие
	playing = true
	late = false
	begin.emit()
func arrive() -> void: _here.rpc()
@rpc("any_peer", "call_local", "reliable") func _here() -> void:
	var id := multiplayer.get_remote_sender_id()
	here[id if id else me()] = true; arrived.emit(id if id else me())
func all_here() -> bool:
	for id: int in players:
		if not id in here: return false
	return true
