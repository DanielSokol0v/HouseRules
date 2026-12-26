extends Node
# Сеть: комната на 2-12 игроков. Через Steam (если плагин стоит и Steam запущен) или по адресу. Сервер раздаёт зверей случайно и без повторов.
signal changed
signal failed(why: String)
signal ended(why: String)
signal begin
const PORT := 27016
const MAX := 12
const MIN := 2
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

func _ready() -> void:
	multiplayer.peer_disconnected.connect(_gone); multiplayer.connected_to_server.connect(func() -> void: _hello.rpc_id(1, my_name))
	multiplayer.connection_failed.connect(func() -> void: stop(); failed.emit("Не получилось подключиться. Проверьте адрес и что игра создана."))
	multiplayer.server_disconnected.connect(func() -> void: stop(); ended.emit("Хозяин комнаты вышел, игра закончилась."))
	my_name = OS.get_environment("USERNAME").substr(0, 16)
	if my_name == "": my_name = "Игрок"
	_steam_start()

func _steam_start() -> void:
	if not Engine.has_singleton("Steam") or not ClassDB.class_exists("SteamMultiplayerPeer") or "--nosteam" in OS.get_cmdline_user_args(): return
	steam = Engine.get_singleton("Steam"); var r: Dictionary = steam.call("steamInitEx", STEAM_APP, true); steam_ok = int(r.get("status", 1)) == 0
	if not steam_ok: print("Steam: ", r); return
	my_name = String(steam.call("getPersonaName")).substr(0, 20)
	steam.connect("lobby_created", func(ok: int, id: int) -> void:
		if ok != 1: failed.emit("Steam не смог создать комнату."); return
		lobby = id
		steam.call("setLobbyData", id, "game", "funhouse")
		var p: MultiplayerPeer = ClassDB.instantiate("SteamMultiplayerPeer")
		if p.call("create_host", 0) != OK: failed.emit("Steam не смог открыть комнату."); return
		p.set("server_relay", true); multiplayer.multiplayer_peer = p; _open())
	steam.connect("lobby_joined", func(id: int, _p: int, _l: bool, res: int) -> void:
		var owner_id: int = steam.call("getLobbyOwner", id)
		if owner_id == int(steam.call("getSteamID")): return
		if res != 1: failed.emit("Не удалось войти в комнату друга."); return
		lobby = id
		var p: MultiplayerPeer = ClassDB.instantiate("SteamMultiplayerPeer")
		if p.call("create_client", owner_id, 0) != OK: failed.emit("Не удалось подключиться к другу."); return
		p.set("server_relay", true); multiplayer.multiplayer_peer = p)
	steam.connect("join_requested", func(id: int, _friend: int) -> void: join_lobby(id))
	var a := OS.get_cmdline_args()
	for i in a.size() - 1:
		if a[i] == "+connect_lobby": join_lobby.call_deferred(int(a[i + 1]))

func host_steam() -> void:
	stop()
	steam.call("createLobby", 1, MAX)
func join_lobby(id: int) -> void:
	stop()
	steam.call("joinLobby", id)
func invite() -> void:
	if steam_ok and lobby: steam.call("activateGameOverlayInviteDialog", lobby)
func host(port := PORT) -> bool:
	stop(); var p := ENetMultiplayerPeer.new()
	if p.create_server(port, MAX + 3) != OK: failed.emit("Порт %d занят: игра уже запущена?" % port); return false
	multiplayer.multiplayer_peer = p; _open(); return true
func join(ip: String, port := PORT) -> bool:
	stop()
	var p := ENetMultiplayerPeer.new()
	if ":" in ip: port = int(ip.get_slice(":", 1)); ip = ip.get_slice(":", 0)
	if p.create_client(ip, port) != OK: failed.emit("Неверный адрес."); return false
	multiplayer.multiplayer_peer = p; return true
func stop() -> void:
	if steam_ok and lobby: steam.call("leaveLobby", lobby)
	lobby = 0; players.clear(); here.clear(); playing = false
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
	here[id if id else me()] = true
func all_here() -> bool:
	for id: int in players:
		if not id in here: return false
	return true
