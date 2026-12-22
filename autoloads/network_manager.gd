extends Node
## NetworkManager (autoload "Network") — co-op LAN de 2 jogadores via ENet.
## O host cria a sala (servidor, peer 1); o outro jogador entra pelo IP.
## Nicknames ficam em `players` (peer_id -> nick) e são sincronizados pelo host.

signal players_changed
signal connection_failed
signal server_disconnected
signal game_started

const DEFAULT_PORT := 7777
const MAX_PLAYERS := 2

var nickname := "Cavaleiro"
## peer_id -> nickname (o host é sempre 1).
var players: Dictionary = {}
var is_host := false
var in_game := false


func _ready() -> void:
	nickname = str(GameManager.settings.get("nickname", nickname))
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


func is_online() -> bool:
	return multiplayer.has_multiplayer_peer() and not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer)


func host(port := DEFAULT_PORT) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(port, MAX_PLAYERS)
	if err != OK:
		return err
	multiplayer.multiplayer_peer = peer
	is_host = true
	players = {1: nickname}
	players_changed.emit()
	return OK


func join(address: String, port := DEFAULT_PORT) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(address, port)
	if err != OK:
		return err
	multiplayer.multiplayer_peer = peer
	is_host = false
	return OK


func leave() -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	players.clear()
	is_host = false
	in_game = false
	players_changed.emit()


## Endereços IPv4 locais do host (para o outro jogador digitar).
func local_addresses() -> Array[String]:
	var result: Array[String] = []
	for address in IP.get_local_addresses():
		if address.contains(".") and not address.begins_with("127."):
			result.append(address)
	return result


## O host inicia a partida para todos.
func start_game() -> void:
	if not multiplayer.is_server():
		return
	_start_game.rpc()


@rpc("authority", "call_local", "reliable")
func _start_game() -> void:
	in_game = true
	game_started.emit()
	SceneLoader.change_to(GameManager.DEFAULT_LEVEL, 0.4)


# ---------------------------------------------------------------- conexão

@rpc("any_peer", "call_remote", "reliable")
func register_player(nick: String) -> void:
	if not multiplayer.is_server():
		return
	var id := multiplayer.get_remote_sender_id()
	players[id] = nick.left(16)
	_sync_players.rpc(players)


@rpc("authority", "call_remote", "reliable")
func _sync_players(data: Dictionary) -> void:
	players = data
	players_changed.emit()


func _on_peer_connected(_id: int) -> void:
	# o cliente se apresenta com register_player assim que conecta
	pass


func _on_peer_disconnected(id: int) -> void:
	players.erase(id)
	players_changed.emit()
	if multiplayer.is_server():
		_sync_players.rpc(players)
	else:
		server_disconnected.emit()


func _on_connected_to_server() -> void:
	register_player.rpc_id(1, nickname)


func _on_connection_failed() -> void:
	connection_failed.emit()


func _on_server_disconnected() -> void:
	players.clear()
	players_changed.emit()
	server_disconnected.emit()
