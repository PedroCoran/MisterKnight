extends Node2D
## Fase 0 (graybox). Spawna o(s) jogador(es) conforme o modo:
## offline = 1 jogador local; LAN = 1 player por peer (cada um com autoridade).
## Em rede o host espera todos os clientes carregarem a cena antes de spawnar.

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const SPAWN_POINTS := [Vector2(540, 1008), Vector2(780, 1008)]

@onready var players: Node2D = $Players
@onready var spawner: MultiplayerSpawner = $PlayerSpawner
@onready var dummy_sync: MultiplayerSynchronizer = $Dummy/MultiplayerSynchronizer

var _pending_peers: Array[int] = []


func _ready() -> void:
	spawner.add_spawnable_scene(PLAYER_SCENE.resource_path)
	Network.server_disconnected.connect(_on_server_disconnected)

	if multiplayer.is_server() and dummy_sync != null:
		# só replica o dummy quando todos carregaram (evita caminho inexistente)
		dummy_sync.public_visibility = false

	if not Network.is_online():
		_spawn_player(1)
		return

	if multiplayer.is_server():
		_pending_peers.assign(Network.players.keys())
		_pending_peers.erase(1)  # o host já está pronto
		_maybe_spawn()
	else:
		_client_ready.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func _client_ready() -> void:
	if not multiplayer.is_server():
		return
	_pending_peers.erase(multiplayer.get_remote_sender_id())
	_maybe_spawn()


func _maybe_spawn() -> void:
	if not _pending_peers.is_empty():
		return
	if dummy_sync != null:
		dummy_sync.public_visibility = true
	for id in Network.players:
		_spawn_player(id)


func _spawn_player(peer_id: int) -> void:
	if players.has_node(str(peer_id)):
		return
	var player := PLAYER_SCENE.instantiate()
	player.name = str(peer_id)
	player.set_multiplayer_authority(peer_id)
	player.position = SPAWN_POINTS[(peer_id - 1) % SPAWN_POINTS.size()]
	players.add_child(player)


func _on_server_disconnected() -> void:
	if not Network.is_online():
		return
	Network.leave()
	SceneLoader.change_to(GameManager.MAIN_MENU_SCENE)
