@tool
extends Node2D
## Editor de salas crafted (plugin @tool) — abra scenes/world/room_edit.tscn
## no editor do Godot (menu Projeto > Ferramentas > Editor de salas).
##
## Fluxo: escolha a sala no dropdown → "Carregar Sala" materializa o JSON
## atual como RoomPieces → desenhe com marcadores RoomPiece (grid/snap/zoom
## nativos do editor) → "Exportar" grava em data/crafted_rooms.json.
##
## O fantasma (camada de referência) mostra o piso e as portas AUTOMÁTICAS do
## mapa para a sala escolhida (tracejado cinza). Salas crafted só usam as
## portas que você posicionar — o fantasma serve de guia, não de restrição.

const MAP_PATH := "res://data/world_map.json"
const CRAFTED_PATH := "res://data/crafted_rooms.json"

@export var out_path := "res://data/crafted_rooms.json"
@export var room_id := "HUB-01":
	set(value):
		room_id = value
		queue_redraw()
@export var objective := ""
@export var show_ghosts := true

var _rooms: Dictionary = {}    # id -> {n, z, x, y}
var _edges: Array = []         # [from, to, kind]
var _option_ids: Array[String] = []
var _room_option: OptionButton = null
var _objective_input: LineEdit = null
var _status: Label = null


func _ready() -> void:
	_load_map_data()
	_room_option = get_node_or_null("UI/TopBar/Bar/RoomOption")
	_objective_input = get_node_or_null("UI/TopBar/Bar/ObjectiveInput")
	_status = get_node_or_null("UI/TopBar/Bar/StatusLabel")
	var load_btn := get_node_or_null("UI/TopBar/Bar/LoadRoomButton") as Button
	var export_btn := get_node_or_null("UI/TopBar/Bar/ExportButton") as Button
	if load_btn != null:
		load_btn.pressed.connect(_load_room)
	if export_btn != null:
		export_btn.pressed.connect(_export_room)
	if _objective_input != null:
		_objective_input.text = objective
		_objective_input.text_changed.connect(_on_objective_changed)
	if _room_option != null:
		_room_option.item_selected.connect(_on_room_selected)
	_populate_rooms()
	queue_redraw()


func _on_objective_changed(text: String) -> void:
	objective = text


# ---------------------------------------------------------------- mapa fantasma

func _load_map_data() -> void:
	_rooms.clear()
	_edges.clear()
	if not FileAccess.file_exists(MAP_PATH):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(MAP_PATH))
	if not (data is Dictionary):
		return
	for r in data.get("rooms", []):
		_rooms[r.id] = {"n": str(r.get("name", "")), "z": str(r.get("zone", "")), "x": r.get("x", 0), "y": r.get("y", 0)}
	for e in data.get("edges", []):
		_edges.append([str(e.from), str(e.to), str(e.kind)])


func _ghost_doors() -> Array:
	# Mesma conta do jogo (_build_doors): lado por dx/dy, empilhamento por índice.
	var r: Dictionary = _rooms.get(room_id, {})
	if r.is_empty():
		return []
	var stack := {"left": 0, "right": 0, "up": 0, "down": 0}
	var out: Array = []
	for e in _edges:
		var other: Dictionary = {}
		var dest := ""
		if e[0] == room_id:
			other = _rooms.get(e[1], {})
			dest = e[1]
		elif e[1] == room_id:
			other = _rooms.get(e[0], {})
			dest = e[0]
		if other.is_empty():
			continue
		var dx: float = float(other.x) - float(r.x)
		var dy: float = float(other.y) - float(r.y)
		var side := ""
		if absf(dx) >= absf(dy):
			side = "right" if dx > 0 else "left"
		else:
			side = "down" if dy > 0 else "up"
		var index: int = stack[side]
		stack[side] += 1
		var pos := Vector2.ZERO
		if side == "left":
			pos = Vector2(70, 848 - index * 220)
		elif side == "right":
			pos = Vector2(1850, 848 - index * 220)
		elif side == "up":
			pos = Vector2(740 + index * 440, 180)
		else:
			pos = Vector2(740 + index * 440, 888)
		out.append({"pos": pos, "dest": dest, "kind": e[2]})
	return out


func _draw() -> void:
	if not show_ghosts:
		return
	# Limites da sala (1920x1080) e piso (y=1008).
	draw_rect(Rect2(0, 0, 1920, 1080), Color(0.45, 0.5, 0.65, 0.45), false, 2.0)
	draw_line(Vector2(0, 1008), Vector2(1920, 1008), Color("566c86"), 4.0)
	# Portas automáticas do mapa (fantasma de referência).
	for d in _ghost_doors():
		var p: Vector2 = d.pos
		var zone := Rect2(p - Vector2(45, 120), Vector2(90, 240))
		draw_rect(zone, Color(0.62, 0.65, 0.78, 0.10))
		draw_rect(zone, Color(0.62, 0.65, 0.78, 0.55), false, 2.0)
		draw_string(ThemeDB.fallback_font, p + Vector2(-44, 142), "MAPA: " + str(d.dest), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.75, 0.78, 0.9, 0.9))
	# Título da sala sendo desenhada.
	draw_string(ThemeDB.fallback_font, Vector2(20, 1060), room_id + "  (fantasma do mapa = cinza; portas suas = RoomPiece DOOR)", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.95, 0.85, 0.55, 0.9))


# ---------------------------------------------------------------- UI

func _populate_rooms() -> void:
	if _room_option == null:
		return
	_room_option.clear()
	_option_ids.clear()
	var ids: Array = _rooms.keys()
	ids.sort()
	for id in ids:
		_option_ids.append(str(id))
		_room_option.add_item("%s — %s" % [id, str(_rooms[id].get("n", ""))])
	var idx := _option_ids.find(room_id)
	_room_option.selected = idx if idx >= 0 else -1


func _on_room_selected(index: int) -> void:
	if index >= 0 and index < _option_ids.size():
		room_id = _option_ids[index]
	_set_status("Sala %s — Carregar Sala (edita o JSON atual) ou desenhe do zero." % room_id)


func _set_status(text: String) -> void:
	if _status != null:
		_status.text = text
	print("RoomEditor: ", text)


# ---------------------------------------------------------------- carga/export

func _read_crafted() -> Dictionary:
	if not FileAccess.file_exists(out_path):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(out_path))
	return data if data is Dictionary else {}


func _write_crafted(data: Dictionary) -> void:
	var file := FileAccess.open(out_path, FileAccess.WRITE)
	if file == null:
		_set_status("⚠ Não foi possível escrever em %s" % out_path)
		push_error("RoomEditor: não foi possível escrever %s" % out_path)
		return
	file.store_string(JSON.stringify(data, "\t"))
	file.close()


func _spawn_piece(kind: RoomPiece.Kind, pos: Vector2) -> RoomPiece:
	var piece := RoomPiece.new()
	piece.kind = kind
	piece.position = pos
	add_child(piece)
	return piece


func _load_room() -> void:
	var data_all := _read_crafted()
	var c: Dictionary = data_all.get(room_id, {})
	for child in get_children():
		if child is RoomPiece:
			remove_child(child)
			child.queue_free()
	objective = str(c.get("objective", ""))
	if _objective_input != null:
		_objective_input.text = objective
	for p in c.get("platforms", []):
		var piece := _spawn_piece(RoomPiece.Kind.PLATFORM, Vector2(float(p[0]), float(p[1])))
		piece.size = Vector2(float(p[2]), float(p[3]) if p.size() > 3 else 48.0)
		piece.style = str(p[4]) if p.size() > 4 else "stone"
	for p in c.get("breakables", []):
		var bp := _spawn_piece(RoomPiece.Kind.BREAKABLE, Vector2(float(p[0]), float(p[1])))
		bp.size = Vector2(float(p[2]), float(p[3]))
		bp.hits = int(p[4]) if p.size() > 4 else 3
	for p in c.get("hazards", []):
		var hz := _spawn_piece(RoomPiece.Kind.HAZARD, Vector2(float(p[0]), float(p[1])))
		hz.width = float(p[2]) if p.size() > 2 else 180.0
	for p in c.get("enemies", []):
		var en := _spawn_piece(RoomPiece.Kind.ENEMY, Vector2(float(p[1]), float(p[2])))
		en.enemy_id = str(p[0])
	for p in c.get("chests", []):
		var ch := _spawn_piece(RoomPiece.Kind.CHEST, Vector2(float(p[0]), float(p[1])))
		ch.coins = int(p[2]) if p.size() > 2 else 6
	for p in c.get("props", []):
		var pr := _spawn_piece(RoomPiece.Kind.PROP, Vector2(float(p[1]), float(p[2])))
		pr.prop_type = str(p[0])
		pr.prop_scale = float(p[3]) if p.size() > 3 else 1.0
	for p in c.get("doors", []):
		var dr := _spawn_piece(RoomPiece.Kind.DOOR, Vector2(float(p[0]), float(p[1])))
		dr.dest = str(p[2]) if p.size() > 2 else ""
	if c.has("spawn"):
		var sp: Array = c.get("spawn")
		_spawn_piece(RoomPiece.Kind.SPAWN, Vector2(float(sp[0]), float(sp[1])))
	queue_redraw()
	_set_status("Carregado %s (%d peças). Exportar grava em %s" % [room_id, get_child_count(), out_path])


func _is_connected(a: String, b: String) -> bool:
	for e in _edges:
		if (e[0] == a and e[1] == b) or (e[0] == b and e[1] == a):
			return true
	return false


func _export_room() -> void:
	var room := {}
	if objective != "":
		room["objective"] = objective
	var platforms: Array = []
	var breakables: Array = []
	var hazards: Array = []
	var enemies: Array = []
	var chests: Array = []
	var props: Array = []
	var doors: Array = []
	var spawn: Array = []
	var warnings_list: Array[String] = []
	for child in get_children():
		var piece := child as RoomPiece
		if piece == null:
			continue
		match piece.kind:
			RoomPiece.Kind.PLATFORM:
				platforms.append([int(piece.position.x), int(piece.position.y), int(piece.size.x), int(piece.size.y), piece.style])
			RoomPiece.Kind.BREAKABLE:
				breakables.append([int(piece.position.x), int(piece.position.y), int(piece.size.x), int(piece.size.y), piece.hits])
			RoomPiece.Kind.HAZARD:
				hazards.append([int(piece.position.x), int(piece.position.y), int(piece.width)])
			RoomPiece.Kind.ENEMY:
				enemies.append([piece.enemy_id, int(piece.position.x), int(piece.position.y)])
			RoomPiece.Kind.CHEST:
				chests.append([int(piece.position.x), int(piece.position.y), piece.coins])
			RoomPiece.Kind.PROP:
				props.append([piece.prop_type, int(piece.position.x), int(piece.position.y), piece.prop_scale])
			RoomPiece.Kind.SPAWN:
				spawn = [int(piece.position.x), int(piece.position.y)]
			RoomPiece.Kind.DOOR:
				doors.append([int(piece.position.x), int(piece.position.y), piece.dest])
				if piece.dest == "" or not _rooms.has(piece.dest):
					warnings_list.append("porta \"%s\": destino inválido (será ignorada no jogo)" % piece.dest)
				elif not _is_connected(room_id, piece.dest):
					warnings_list.append("porta → %s não é conectada no mapa (travel não vai funcionar)" % piece.dest)
	if spawn.size() == 2:
		room["spawn"] = spawn
	if not platforms.is_empty():
		room["platforms"] = platforms
	if not breakables.is_empty():
		room["breakables"] = breakables
	if not hazards.is_empty():
		room["hazards"] = hazards
	if not enemies.is_empty():
		room["enemies"] = enemies
	if not chests.is_empty():
		room["chests"] = chests
	if not props.is_empty():
		room["props"] = props
	if not doors.is_empty():
		room["doors"] = doors
	var data_all := _read_crafted()
	data_all[room_id] = room
	_write_crafted(data_all)
	var msg := "Exportado %s: %d plataformas, %d quebráveis, %d inimigos, %d portas" % [
		room_id, platforms.size(), breakables.size(), enemies.size(), doors.size(),
	]
	if not warnings_list.is_empty():
		msg += " | ⚠ " + "; ".join(warnings_list)
	_set_status(msg)