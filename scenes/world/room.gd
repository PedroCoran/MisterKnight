extends Node2D
## Sala genérica do mapa do mundo. Constrói chão, plataformas, portas,
## decoração com as peças do atlas e encontros a partir dos dados de
## `data/world_map.json` (WorldState.current_room).

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const DUMMY_SCENE := preload("res://scenes/enemies/dummy.tscn")
const PLATFORM_TEXTURE := preload("res://assets/tilesets/platform.png")
const SPAWN_POINTS := [Vector2(300, 1008), Vector2(520, 1008)]
const FLOOR_Y := 1008.0
const WIDTH := 1920.0
const HEIGHT := 1080.0

@onready var geometry: Node2D = $Geometry
@onready var decor: Node2D = $Decor
@onready var doors: Node2D = $Doors
@onready var players: Node2D = $Players
@onready var spawner: MultiplayerSpawner = $PlayerSpawner
@onready var zone_label: Label = $UI/Labels/ZoneLabel
@onready var room_label: Label = $UI/Labels/RoomLabel

var _info: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _pending_peers: Array[int] = []


func _ready() -> void:
	_info = WorldState.room(WorldState.current_room)
	if _info.is_empty():
		WorldState.enter(WorldState.START_ROOM)
		_info = WorldState.room(WorldState.START_ROOM)
	_rng.seed = hash(WorldState.current_room)

	spawner.add_spawnable_scene(PLAYER_SCENE.resource_path)
	Network.server_disconnected.connect(_on_server_disconnected)
	$UI/Labels.theme = UiTheme.build()

	zone_label.text = str(_info.get("zone", "")).to_upper()
	zone_label.add_theme_color_override("font_color", WorldState.zone_color(str(_info.get("zone", ""))))
	room_label.text = str(_info.get("name", ""))
	$ZoneTint.color = Color(WorldState.zone_color(str(_info.get("zone", ""))), 0.14)

	_build_geometry()
	_build_decor()
	_build_doors()
	_build_encounters()
	_spawn_players()


# ---------------------------------------------------------------- cenário

func _build_geometry() -> void:
	# chão
	var floor_body := StaticBody2D.new()
	floor_body.position = Vector2(WIDTH / 2, FLOOR_Y + 36)
	var floor_shape := CollisionShape2D.new()
	var floor_rect := RectangleShape2D.new()
	floor_rect.size = Vector2(WIDTH, 72)
	floor_shape.shape = floor_rect
	floor_body.add_child(floor_shape)
	var floor_visual := TextureRect.new()
	floor_visual.texture = PLATFORM_TEXTURE
	floor_visual.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	floor_visual.stretch_mode = TextureRect.STRETCH_TILE
	floor_visual.size = Vector2(WIDTH, 72)
	floor_visual.position = Vector2(-WIDTH / 2, -36)
	floor_body.add_child(floor_visual)
	geometry.add_child(floor_body)

	# paredes invisíveis nas laterais
	for x in [12.0, WIDTH - 12.0]:
		var wall := StaticBody2D.new()
		wall.position = Vector2(x, HEIGHT / 2)
		var wall_shape := CollisionShape2D.new()
		var wall_rect := RectangleShape2D.new()
		wall_rect.size = Vector2(24, HEIGHT)
		wall_shape.shape = wall_rect
		wall.add_child(wall_shape)
		geometry.add_child(wall)

	# plataformas flutuantes
	var count := _rng.randi_range(2, 3)
	for i in count:
		var width := _rng.randf_range(360.0, 560.0)
		var x := _rng.randf_range(420.0, WIDTH - 420.0)
		var y := FLOOR_Y - 220.0 - i * 200.0 - _rng.randf_range(0.0, 60.0)
		_add_platform(x, y, width)


func _add_platform(x: float, y: float, width: float) -> void:
	var body := StaticBody2D.new()
	body.position = Vector2(x, y)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width, 48)
	shape.shape = rect
	body.add_child(shape)
	var visual := TextureRect.new()
	visual.texture = PLATFORM_TEXTURE
	visual.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	visual.stretch_mode = TextureRect.STRETCH_TILE
	visual.size = Vector2(width, 48)
	visual.position = Vector2(-width / 2, -24)
	body.add_child(visual)
	geometry.add_child(body)


func _build_decor() -> void:
	var piece_names: Array[String] = []
	var dir := DirAccess.open("res://assets/sprites/environment/ruins")
	if dir != null:
		for name in dir.get_files():
			if name.begins_with("ruins_") and name.ends_with(".png"):
				piece_names.append(name)
	piece_names.sort()
	if piece_names.is_empty():
		return

	for i in 8:
		var texture: Texture2D = load("res://assets/sprites/environment/ruins/%s" % piece_names[_rng.randi_range(0, piece_names.size() - 1)])
		var sprite := Sprite2D.new()
		sprite.texture = texture
		sprite.position = Vector2(_rng.randf_range(80.0, WIDTH - 80.0), FLOOR_Y - _rng.randf_range(0.0, 30.0))
		sprite.scale = Vector2.ONE * _rng.randf_range(0.35, 0.9)
		sprite.scale.x *= -1.0 if _rng.randf() < 0.5 else 1.0
		sprite.modulate = Color(0.45, 0.5, 0.65, _rng.randf_range(0.5, 0.85))
		sprite.z_index = -1
		decor.add_child(sprite)


# ---------------------------------------------------------------- portas

func _build_doors() -> void:
	var stack := {"left": 0, "right": 0, "up": 0, "down": 0}
	for connection in WorldState.connections(WorldState.current_room):
		var other: Dictionary = connection.room
		if other.is_empty():
			continue
		var dx: float = float(other.x) - float(_info.x)
		var dy: float = float(other.y) - float(_info.y)
		var side := "right"
		if absf(dx) >= absf(dy):
			side = "right" if dx > 0 else "left"
		else:
			side = "down" if dy > 0 else "up"
		_add_door(connection, side, stack[side])
		stack[side] += 1


func _add_door(connection: Dictionary, side: String, index: int) -> void:
	var kind := str(connection.kind)
	var target := str(connection.id)
	var target_name := str(connection.room.get("short", target))

	var door := Area2D.new()
	door.name = "Door_%s" % target
	match side:
		"left":
			door.position = Vector2(70, FLOOR_Y - 160 - index * 220)
		"right":
			door.position = Vector2(WIDTH - 70, FLOOR_Y - 160 - index * 220)
		"up":
			door.position = Vector2(WIDTH / 2 - 220 + index * 440, 180)
		_:
			door.position = Vector2(WIDTH / 2 - 220 + index * 440, FLOOR_Y - 120)

	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(90, 240)
	shape.shape = rect
	door.add_child(shape)

	var color := Color("ffcd75")
	match kind:
		"locked":
			color = Color("b13e53")
		"secret":
			color = Color("38b764")
		"secondary":
			color = Color("94b0c2")

	var glow := ColorRect.new()
	glow.color = Color(color, 0.35)
	glow.size = Vector2(70, 220)
	glow.position = Vector2(-35, -110)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	door.add_child(glow)

	var label := Label.new()
	label.text = target_name
	label.position = Vector2(-140, -150)
	label.size = Vector2(280, 40)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color("1a1c2c"))
	label.add_theme_constant_override("outline_size", 8)
	label.add_theme_font_size_override("font_size", 24)
	door.add_child(label)

	door.body_entered.connect(_on_door_entered.bind(target))
	doors.add_child(door)


func _on_door_entered(body: Node2D, target: String) -> void:
	if body is Player and body.is_multiplayer_authority():
		WorldState.travel(target)


func _on_altar_entered(body: Node2D) -> void:
	if body is Player and body.is_multiplayer_authority():
		body.heal_full()


# ---------------------------------------------------------------- encontros

func _build_encounters() -> void:
	var kind_type := str(_info.get("type", "room"))
	if kind_type == "checkpoint":
		var altar := ColorRect.new()
		altar.color = Color("ffcd75")
		altar.size = Vector2(18, 140)
		altar.position = Vector2(240, FLOOR_Y - 140)
		geometry.add_child(altar)
		var glow := ColorRect.new()
		glow.color = Color(1.0, 0.8, 0.45, 0.25)
		glow.size = Vector2(70, 180)
		glow.position = Vector2(214, FLOOR_Y - 180)
		geometry.add_child(glow)

		var altar_area := Area2D.new()
		altar_area.position = Vector2(250, FLOOR_Y - 90)
		var altar_shape := CollisionShape2D.new()
		var altar_rect := RectangleShape2D.new()
		altar_rect.size = Vector2(140, 220)
		altar_shape.shape = altar_rect
		altar_area.add_child(altar_shape)
		altar_area.body_entered.connect(_on_altar_entered)
		geometry.add_child(altar_area)
	elif kind_type == "boss":
		var dummy := DUMMY_SCENE.instantiate()
		dummy.position = Vector2(1450, FLOOR_Y)
		dummy.scale = Vector2(1.3, 1.3)
		dummy.health = 12.0
		add_child(dummy)


# ---------------------------------------------------------------- jogadores

func _spawn_players() -> void:
	if not Network.is_online():
		_spawn_player(1)
		return
	if multiplayer.is_server():
		_pending_peers.assign(Network.players.keys())
		_pending_peers.erase(1)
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
