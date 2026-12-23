extends Node
## WorldState (autoload) — dados do mapa do mundo e sala atual.
## O mapa vem de `data/world_map.json` (extraído do documento de level design).

signal room_changed(room_id: String)

const MAP_PATH := "res://data/world_map.json"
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
}

var zones: Array = []
var rooms: Dictionary = {}   # id -> dados da sala
var edges: Array = []       # [{from, to, kind}]
var current_room := START_ROOM
var visited: Dictionary = {}  # id -> true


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
	for room in data.get("rooms", []):
		rooms[room.id] = room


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


## Vai para outra sala (carrega a cena genérica de sala).
func travel(id: String) -> void:
	if not rooms.has(id):
		return
	current_room = id
	visited[id] = true
	room_changed.emit(id)
	GameManager.save_progress()
	SceneLoader.change_to(ROOM_SCENE, 0.3)


## Entra numa sala sem trocar de cena (usado ao carregar um save).
func enter(id: String) -> void:
	if rooms.has(id):
		current_room = id
		visited[id] = true
