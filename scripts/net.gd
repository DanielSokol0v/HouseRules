extends Node
# Сеть: комната на 2-12 игроков. Через Steam (если плагин стоит и Steam запущен) или по адресу. Сервер раздаёт зверей случайно и без повторов.
signal changed
signal failed(why: String)
signal ended(why: String)
signal begin
signal found
signal arrived(id: int)      # кто-то вошёл в холл
const PORT := 27016
const MAX := 12
const MIN := 1             # пока можно и одному, посмотреть дом
const STEAM_APP := 480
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
const VER := "4"
var _ear: PacketPeerUDP    # хозяин слушает, не ищут ли его комнату в домашней сети
var _ask: PacketPeerUDP    # гость ищет
var _seen := {}            # что нашлось: steam -> лобби, lan -> адрес

func _ready() -> void:
	multiplayer.peer_disconnected.connect(_gone); multiplayer.connected_to_server.connect(func() -> void: _hello.rpc_id(1, my_name))
	multiplayer.connection_failed.connect(func() -> void: stop(); failed.emit("Не получилось подключиться к комнате. Попробуйте ещё раз."))
	multiplayer.server_disconnected.connect(func() -> void: stop(); ended.emit("Хозяин комнаты вышел, игра закончилась."))
	Settings.start(); my_name = OS.get_environment("USERNAME").substr(0, 16)
	if my_name == "": my_name = "Игрок"
	_steam_start()
	if Settings.v.name != "": my_name = Settings.v.name

func _steam_start() -> void:
	if not Engine.has_singleton("Steam") or not ClassDB.class_exists("SteamMultiplayerPeer") or "--nosteam" in OS.get_cmdline_user_args(): return
	steam = Engine.get_singleton("Steam"); var r: Dictionary = steam.call("steamInitEx", STEAM_APP, true); steam_ok = int(r.get("status", 1)) == 0
	if not steam_ok: print("Steam: ", r); return
	my_name = String(steam.call("getPersonaName")).substr(0, 20)
	steam.connect("lobby_created", func(ok: int, id: int) -> void:
		if ok != 1: failed.emit("Steam не смог создать комнату."); return
		lobby = id
		for q: Array in [["game", "houserules"], ["room", room], ["ver", VER]]: steam.call("setLobbyData", id, q[0], q[1])
		var p: MultiplayerPeer = ClassDB.instantiate("SteamMultiplayerPeer")
		if p.call("create_host", 0) != OK: failed.emit("Steam не смог открыть комнату."); return
		multiplayer.multiplayer_peer = p; busy = false; _open())
	steam.connect("lobby_match_list", func(l: Array) -> void: _seen.steam = l[0] if l.size() else 0; found.emit())
	steam.call("initRelayNetworkAccess")
	steam.connect("lobby_joined", func(id: int, _p: int, _l: bool, res: int) -> void:
		var owner_id: int = steam.call("getLobbyOwner", id); busy = false
		if owner_id == int(steam.call("getSteamID")): return
		if res != 1: failed.emit("Не удалось войти в комнату друга."); return
		lobby = id; room = steam.call("getLobbyData", id, "room")
		var p: MultiplayerPeer = ClassDB.instantiate("SteamMultiplayerPeer")
		if p.call("create_client", owner_id, 0) != OK: failed.emit("Не удалось подключиться к другу."); return
		multiplayer.multiplayer_peer = p)
	steam.connect("join_requested", func(id: int, _friend: int) -> void: join_lobby(id))
	var a := OS.get_cmdline_args()
	for i in a.size() - 1:
		if a[i] == "+connect_lobby": join_lobby.call_deferred(int(a[i + 1]))

static func clean(s: String) -> String:   # название комнаты: только латиница и цифры, большими
	var o := ""
	for c in s.to_upper(): if (c >= "A" and c <= "Z") or (c >= "0" and c <= "9"): o += c
	return o.substr(0, 12)
static func fresh() -> String:
	return ["GHOST", "CLOWN", "MANOR", "BOO", "SPOOKY", "CANDLE"].pick_random() + str(randi_range(10, 99))
func by_steam() -> bool:
	return steam_ok and not Settings.v.lan
func create(n: String) -> void:   # новая комната: через Steam, а без него в домашней сети
	if busy: return
	n = clean(n)
	if n == "": n = fresh()
	stop(); busy = true
	if await _search(n, 1.6): busy = false; failed.emit("Комната %s уже есть. Войдите в неё или придумайте другое название." % n); return
	room = n
	if by_steam(): steam.call("createLobby", 2, MAX)
	else: busy = false; host()
func enter(n: String) -> void:   # войти по названию; адрес тоже подходит, но на экране его нет
	if busy: return
	n = n.strip_edges()
	if n.count(".") == 3: join(n); return
	n = clean(n)
	if n == "": failed.emit("Впишите название комнаты."); return
	stop(); busy = true; var ok: bool = await _search(n, 5.0); busy = false
	if not ok: failed.emit("Комнаты %s нет. Проверьте название и что друг уже её создал." % n + ("" if steam_ok else " Через интернет нужен запущенный Steam у обоих.")); return
	room = n
	if _seen.get("lan", "") != "": join(_seen.lan)
	else: busy = true; join_lobby(_seen.steam)
func _search(n: String, sec: float) -> bool:
	_seen = {}; _ask = PacketPeerUDP.new(); _ask.set_broadcast_enabled(true); _ask.bind(0); var t := 0.0; var again := 0.0
	if steam_ok:
		for q: Array in [["game", "houserules"], ["room", n], ["ver", VER]]: steam.call("addRequestLobbyListStringFilter", q[0], q[1], 0)
		steam.call("addRequestLobbyListDistanceFilter", 3); steam.call("requestLobbyList")
	while t < sec:
		if again <= 0.0:
			again = 0.5
			for a: String in _wide(): _ask.set_dest_address(a, PORT + 1); _ask.put_packet(("HOUSE?" + VER + n).to_utf8_buffer())
		await get_tree().process_frame; var d := get_process_delta_time(); t += d; again -= d
		while _ask.get_available_packet_count() > 0:
			var m := _ask.get_packet().get_string_from_utf8()
			if m.begins_with("HOUSE!" + VER + n + "|"): _seen.lan = _ask.get_packet_ip() + ":" + str(int(m.get_slice("|", 1)))
		if _seen.get("lan", "") != "" or int(_seen.get("steam", 0)) != 0: break
		if t > 1.5 and "steam" in _seen: break
	_ask.close(); return _seen.get("lan", "") != "" or int(_seen.get("steam", 0)) != 0
func _wide() -> PackedStringArray:   # куда кричать «чья комната»: вся домашняя сеть и общие виртуальные сети
	var r := PackedStringArray(["255.255.255.255", "127.0.0.1"])
	for a in addresses(): var q := a.split("."); r.append(".".join([q[0], q[1], q[2], "255"])); if q[0] in ["25", "26"]: r.append(q[0] + ".255.255.255")
	return r
func _process(_d: float) -> void:
	if _ear == null: return
	while _ear.get_available_packet_count() > 0:
		if _ear.get_packet().get_string_from_utf8() == "HOUSE?" + VER + room: _ear.set_dest_address(_ear.get_packet_ip(), _ear.get_packet_port()); _ear.put_packet(("HOUSE!" + VER + room + "|" + str(_port)).to_utf8_buffer())
var _port := PORT
func join_lobby(id: int) -> void:
	stop(); busy = true; steam.call("joinLobby", id)
func invite() -> void:
	if steam_ok and lobby: steam.call("activateGameOverlayInviteDialog", lobby)
func host(port := PORT) -> bool:
	stop(); var p := ENetMultiplayerPeer.new()
	if p.create_server(port, MAX + 3) != OK: failed.emit("Порт %d занят: игра уже запущена?" % port); return false
	multiplayer.multiplayer_peer = p; _port = port; _ear = PacketPeerUDP.new()
	if room == "": room = fresh()
	if _ear.bind(PORT + 1) != OK: _ear = null
	_open(); return true
func join(ip: String, port := PORT) -> bool:
	stop()
	var p := ENetMultiplayerPeer.new()
	if ":" in ip: port = int(ip.get_slice(":", 1)); ip = ip.get_slice(":", 0)
	if p.create_client(ip, port) != OK: failed.emit("Неверный адрес."); return false
	multiplayer.multiplayer_peer = p; return true
func stop() -> void:
	if steam_ok and lobby: steam.call("leaveLobby", lobby)
	if _ear: _ear.close(); _ear = null
	lobby = 0; busy = false; players.clear(); here.clear(); playing = false
	if multiplayer.multiplayer_peer and not multiplayer.multiplayer_peer is OfflineMultiplayerPeer: multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
func online() -> bool:
	return players.size() > 0
func me() -> int:
	return multiplayer.get_unique_id()
func is_host() -> bool:
	return online() and multiplayer.is_server()
func addresses() -> PackedStringArray:
	var r := PackedStringArray()
	for a in IP.get_local_addresses():
		if a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169.254."): r.append(a)
	return r

func _free_kind() -> String:
	var f: Array = Animal.KINDS.duplicate()
	for p: Dictionary in players.values(): f.erase(p.kind)
	return f.pick_random() if f.size() else ""
func _open() -> void:
	players = {1: {"name": my_name, "kind": _free_kind()}}
	changed.emit()
@rpc("any_peer", "call_remote", "reliable") func _hello(n: String) -> void:
	if not multiplayer.is_server(): return
	var id := multiplayer.get_remote_sender_id()
	if id in players: return
	var k := _free_kind()
	if k == "" or players.size() >= MAX: _refuse.rpc_id(id); return
	players[id] = {"name": n.strip_edges().substr(0, 20) if n.strip_edges() != "" else "Гость", "kind": k}; _share()
@rpc("authority", "call_remote", "reliable") func _refuse() -> void:
	stop()
	failed.emit("Комната полная: в ней уже 12 игроков.")
func _share() -> void:
	_list.rpc(players, playing, here)
	changed.emit()
@rpc("authority", "call_remote", "reliable") func _list(p: Dictionary, run: bool, h: Dictionary) -> void:
	late = run and not playing and players.is_empty(); players = p; here = h; playing = run; changed.emit()
	if late: begin.emit()
func _gone(id: int) -> void:
	if not multiplayer.is_server(): return
	players.erase(id)
	here.erase(id); _share()
func can_start() -> bool:
	return is_host() and (players.size() >= MIN or solo)
func start() -> void:
	if not can_start() or playing: return
	_share(); _begin.rpc()
@rpc("authority", "call_local", "reliable") func _begin() -> void:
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
