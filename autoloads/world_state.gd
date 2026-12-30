extends Node
## WorldState (autoload) — dados do mapa do mundo e sala atual.
## O mapa vem de `data/world_map.json` (gerado por tools/generate_world_map.py).
## Agora com 12 zonas, 82 salas e 96 conexões, cada sala com layout único,
## tipo de inimigo, chefe, dificuldade e descrição de design.

signal room_changed(room_id: String)
signal boss_defeated(boss_id: String)
signal checkpoint_reached(room_id: String)

const MAP_PATH := "res://data/world_map.json"
const CRAFTED_PATH := "res://data/crafted_rooms.json"
const ROOM_SCENE := "res://scenes/world/room.tscn"
const START_ROOM := "HUB-01"

## Cores de destaque por região (tema do documento do mapa).
const ZONE_COLORS := {
	"Refúgio": Color("d9c18b"),
	"Bosque dos Sinos": Color("9cc6a8"),
	"Minas de Vidro": Color("b0c0d0"),
	"Forja Soterrada": Color("d5ad79"),
	"Cidadela Afogada": Color("91c3dc"),
	"Arquivo das Máscaras": Color("c0a9df"),
	"Observatório Partido": Color("b7b8ec"),
	"Santuário do Eclipse": Color("d99c91"),
	"Catedral dos Espelhos": Color("e8a8d4"),
	"Jardim das Espiras": Color("a8d4a8"),
	"Necrópole dos Relógios": Color("d4c8a8"),
	"Abismo dos Sussurros": Color("6e6e8e"),
}

## Chefes do jogo e a sala onde cada um está.
const BOSS_ROOMS := {
	"guardian_bell": "B-09",
	"quartz_executioner": "M-17",
	"master_crucible": "F-24",
	"tide_lady": "C-31",
	"mask_judge": "A-39",
	"regent_eclipse": "O-47",
	"mirror_ego": "C-59",
	"spire_guardian": "J-65",
	"eternal_clockmaker": "N-72",
	"void_whisper": "A-79",
	"veil_final": "S-53",
}

## Chefes já derrotados (chave = id do chefe, valor = true).
var bosses_defeated: Dictionary = {}
## Salas com checkpoint já ativadas.
var checkpoints_activated: Dictionary = {}

var zones: Array = []
var rooms: Dictionary = {}   # id -> dados da sala
var edges: Array = []       # [{from, to, kind}]
var current_room := START_ROOM
var visited: Dictionary = {}  # id -> true
## Salas com level design manual (data/crafted_rooms.json): id -> dados.
var crafted_rooms: Dictionary = {}


func _ready() -> void:
	load_map()


func load_map() -> void:
	var text := FileAccess.get_file_as_string(MAP_PATH)
	var data: Variant = JSON.parse_string(text)
	if not (data is Dictionary):
		push_error("WorldState: não consegui ler %s" % MAP_PATH)
		return
	zones = data.get("zones", [])
	edges = data.get("edges", [])
	rooms.clear()
	for r in data.get("rooms", []):
		rooms[r.id] = r
	_load_crafted_rooms()


## Carrega as salas craftadas (level design manual) de data/crafted_rooms.json.
## Arquivo ausente ou inválido não é erro: a sala cai no layout arquetípico.
func _load_crafted_rooms() -> void:
	crafted_rooms.clear()
	if not FileAccess.file_exists(CRAFTED_PATH):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(CRAFTED_PATH))
	if data is Dictionary:
		crafted_rooms = data


## Dados de level design manual da sala (vazio = usa o layout arquetípico).
func crafted_room(id: String) -> Dictionary:
	return crafted_rooms.get(id, {})


func room(id: String) -> Dictionary:
	return rooms.get(id, {})


func zone_color(zone: String) -> Color:
	return ZONE_COLORS.get(zone, Color("94b0c2"))


## Conexões da sala (com o tipo da rota: open/locked/secret/secondary).
func connections(id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for edge in edges:
		if edge.from == id:
			result.append({"id": edge.to, "kind": edge.kind, "room": room(edge.to)})
		elif edge.to == id:
			result.append({"id": edge.from, "kind": edge.kind, "room": room(edge.from)})
	return result


## Verifica se uma rota está trancada e se o chefe necessário já foi derrotado.
## `from_id`/`to_id` permitem avaliar a mesma aresta nos dois sentidos.
func is_connection_locked(edge: Dictionary, from_id: String = "", to_id: String = "") -> bool:
	if edge.kind != "locked":
		return false
	var origin_id := from_id if from_id != "" else str(edge.from)
	var target_id := to_id if to_id != "" else str(edge.to)
	# Salas já visitadas ficam liberadas para voltar.
	if visited.has(target_id):
		return false
	var origin_room := room(origin_id)
	var target_room := room(target_id)

	# A arena do chefe deve ser acessível; a trava fica na saída para a
	# próxima zona, depois que o chefe da zona atual for derrotado.
	if str(target_room.get("type", "")) == "boss":
		return false
	if str(target_room.get("type", "")) == "gate":
		return not all_main_bosses_defeated()
	if str(origin_room.get("zone", "")) == str(target_room.get("zone", "")):
		return false

	for boss_id in BOSS_ROOMS:
		var boss_room := room(str(BOSS_ROOMS[boss_id]))
		if str(boss_room.get("zone", "")) == str(origin_room.get("zone", "")):
			return not bosses_defeated.has(boss_id)
	# Rotas sem chefe de origem são atalhos globais e só abrem no fim.
	return not all_main_bosses_defeated()


## Todas as salas que contêm um chefe ainda não derrotado.
func remaining_bosses() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for boss_id in BOSS_ROOMS.keys():
		var boss_room: String = BOSS_ROOMS[boss_id]
		if not bosses_defeated.has(boss_id):
			result.append({"boss": boss_id, "room": boss_room, "room_data": room(boss_room)})
	return result


## Verifica se todos os chefes (exceto o final) foram derrotados — libera o portão final.
func all_main_bosses_defeated() -> bool:
	for boss_id in ["guardian_bell", "quartz_executioner", "master_crucible", "tide_lady",
			"mask_judge", "regent_eclipse", "mirror_ego", "spire_guardian", "eternal_clockmaker"]:
		if not bosses_defeated.has(boss_id):
			return false
	return true


## Marca um chefe como derrotado e emite sinal.
func defeat_boss(boss_id: String) -> void:
	if bosses_defeated.has(boss_id):
		return
	bosses_defeated[boss_id] = true
	boss_defeated.emit(boss_id)
	GameManager.save_progress()


## Ativa um checkpoint (cura o jogador e registra a sala).
func activate_checkpoint(room_id: String) -> void:
	checkpoints_activated[room_id] = true
	checkpoint_reached.emit(room_id)
	GameManager.save_progress()


## Último checkpoint ativado (para renascimento após morte).
func last_checkpoint() -> String:
	var last := START_ROOM
	for rid in checkpoints_activated:
		if rooms.has(rid):
			last = rid
	return last


## Vai para outra sala (carrega a cena genérica de sala).
func travel(id: String) -> void:
	if not rooms.has(id):
		return
	var connection := _connection_between(current_room, id)
	if connection.is_empty():
		return
	if is_connection_locked(connection, current_room, id):
		push_error("WorldState: rota %s -> %s está trancada" % [current_room, id])
		return
	current_room = id
	visited[id] = true
	room_changed.emit(id)
	GameManager.save_progress()
	SceneLoader.change_to(ROOM_SCENE, 0.3)


func _connection_between(from_id: String, to_id: String) -> Dictionary:
	for edge in edges:
		if (edge.from == from_id and edge.to == to_id) or (edge.from == to_id and edge.to == from_id):
			return edge
	return {}


## Entra numa sala sem trocar de cena (usado ao carregar um save).
func enter(id: String) -> void:
	if rooms.has(id):
		current_room = id
		visited[id] = true
