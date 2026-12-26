extends CanvasLayer
## Tela de mapa do mundo. Mostra todas as salas do mapa com:
##  - cores por zona
##  - salas visitadas (brilhantes) vs não visitadas (escuras)
##  - rotas abertas / trancadas / secretas
##  - chefes (ícone de caveira) e checkpoints (ícone de lanterna)
##  - sala atual destacada
##
## Aberto com a tecla M durante o gameplay.

@onready var container: Control = $Container
@onready var scroll: ScrollContainer = $Container/ScrollContainer
@onready var map_area: Control = $Container/ScrollContainer/MapArea
@onready var zone_label: Label = $Container/ZoneLabel
@onready var close_hint: Label = $Container/CloseHint

var _room_nodes: Dictionary = {}  # room_id -> Button


func _ready() -> void:
	container.theme = UiTheme.build()
	container.visible = false
	WorldState.room_changed.connect(_on_room_changed)
	WorldState.boss_defeated.connect(_on_boss_defeated)
	WorldState.checkpoint_reached.connect(_on_checkpoint_reached)
	_build_map()


func _unhandled_input(event: InputEvent) -> void:
	if not container.visible:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("interact"):
		_close()
		get_viewport().set_input_as_handled()


func _build_map() -> void:
	# Limpa nós antigos.
	for child in map_area.get_children():
		if child is Button:
			child.queue_free()
	_room_nodes.clear()

	var zones := WorldState.zones
	var rooms := WorldState.rooms
	var edges := WorldState.edges

	# Calcula limites do mapa para centralizar.
	var min_x := 1e9
	var min_y := 1e9
	var max_x := -1e9
	var max_y := -1e9
	for r in rooms.values():
		var values: Dictionary = r
		var rx := float(values.get("x", 0))
		var ry := float(values.get("y", 0))
		min_x = min(min_x, rx)
		min_y = min(min_y, ry)
		max_x = max(max_x, rx)
		max_y = max(max_y, ry)

	var map_w := max_x - min_x + 400
	var map_h := max_y - min_y + 400
	map_area.size = Vector2(map_w, map_h)

	var offset_x := 200.0 - min_x
	var offset_y := 200.0 - min_y

	# Desenha conexões primeiro (fundo).
	for edge in edges:
		var from_room: Dictionary = rooms.get(edge.from, {})
		var to_room: Dictionary = rooms.get(edge.to, {})
		if from_room.is_empty() or to_room.is_empty():
			continue
		var p1 := Vector2(float(from_room.get("x", 0)) + offset_x, float(from_room.get("y", 0)) + offset_y)
		var p2 := Vector2(float(to_room.get("x", 0)) + offset_x, float(to_room.get("y", 0)) + offset_y)
		var line := _draw_line(p1, p2, edge.kind)
		map_area.add_child(line)

	# Cria botões de sala.
	for r in rooms.values():
		var rid := str(r.get("id", ""))
		var zone := str(r.get("zone", ""))
		var kind := str(r.get("kind", ""))
		var x := float(r.get("x", 0)) + offset_x
		var y := float(r.get("y", 0)) + offset_y

		var btn := Button.new()
		btn.name = "Room_%s" % rid
		btn.position = Vector2(x, y) - Vector2(34, 34)
		btn.size = Vector2(68, 68)
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_filter = Control.MOUSE_FILTER_STOP

		# Cor da zona como fundo do botão.
		var zone_color := WorldState.zone_color(zone)
		btn.add_theme_color_override("font_color", Color("f4f4f4"))
		btn.add_theme_font_size_override("font_size", 14)
		btn.add_theme_constant_override("outline_size", 4)
		btn.add_theme_color_override("font_outline_color", Color("000000"))

		# Estilo conforme estado.
		var visited := WorldState.visited.has(rid)
		var is_current := rid == WorldState.current_room
		var is_checkpoint: bool = bool(r.get("has_checkpoint", false))
		var is_boss: bool = bool(r.get("has_enemy", false)) and r.get("boss") != null

		btn.text = str(r.get("short", rid))
		if is_boss:
			btn.text = "⚔ " + btn.text
		if is_checkpoint and not is_boss:
			btn.text = "⚑ " + btn.text

		if is_current:
			btn.modulate = Color("ffcd75")
			btn.add_theme_stylebox_override("normal", _style_box(zone_color, true))
		elif visited:
			btn.modulate = Color("f4f4f4")
			btn.add_theme_stylebox_override("normal", _style_box(zone_color, false))
		else:
			btn.modulate = Color("333c57")
			btn.add_theme_stylebox_override("normal", _style_box(Color("333c57"), false))

		btn.tooltip_text = "%s (%s)\n%s" % [str(r.get("name", "")), zone, str(r.get("description", ""))]

		btn.pressed.connect(func():
			if visited:
				AudioManager.play_sfx("ui_click")
				_center_on(rid)
		)

		_room_nodes[rid] = btn
		map_area.add_child(btn)

	# Destaca a sala atual.
	_on_room_changed(WorldState.current_room)


func _style_box(color: Color, highlighted: bool) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(color, 0.9 if highlighted else 0.5)
	box.border_color = Color("ffcd75") if highlighted else Color("566c86")
	box.set_border_width_all(2 if highlighted else 1)
	box.set_corner_radius_all(8 if highlighted else 6)
	return box


func _draw_line(p1: Vector2, p2: Vector2, kind: String) -> Node2D:
	var line := Node2D.new()
	# Desenha uma linha simples usando um ColorRect fino.
	var dx := p2.x - p1.x
	var dy := p2.y - p1.y
	var length := sqrt(dx * dx + dy * dy)
	var angle := atan2(dy, dx)

	var bar := ColorRect.new()
	bar.size = Vector2(length, 3)
	bar.position = Vector2(-length / 2, -1.5)
	bar.rotation = angle
	var color := Color("566c86")
	match kind:
		"open": color = Color("94b0c2")
		"locked": color = Color("b13e53")
		"secret": color = Color("38b764")
		"secondary": color = Color("c0a9df")
	bar.color = color
	line.add_child(bar)
	line.position = p1
	return line


func _center_on(rid: String) -> void:
	var btn: Button = _room_nodes.get(rid) as Button
	if btn:
		map_area.scroll_horizontal = btn.position.x - map_area.size.x / 2 + 34
		map_area.scroll_vertical = btn.position.y - map_area.size.y / 2 + 34


func _on_room_changed(rid: String) -> void:
	for id in _room_nodes:
		var btn: Button = _room_nodes[id]
		var room_id := str(id)
		var is_current: bool = room_id == rid
		btn.add_theme_stylebox_override("normal", _style_box(
			WorldState.zone_color(WorldState.room(room_id).get("zone", "")), is_current))
		btn.modulate = Color("ffcd75") if is_current else (
			Color("f4f4f4") if WorldState.visited.has(room_id) else Color("333c57"))
	zone_label.text = "MAPA — %s" % str(WorldState.room(rid).get("zone", ""))


func _on_boss_defeated(boss_id: String) -> void:
	_build_map()  # reconstrói para atualizar ícones de chefe


func _on_checkpoint_reached(room_id: String) -> void:
	_build_map()


func _open() -> void:
	container.visible = true
	get_viewport().set_input_as_handled()
	_build_map()


func _close() -> void:
	container.visible = false
