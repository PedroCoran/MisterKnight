extends Node2D
## Sala do mundo do mapa. Constrói cenário, geometria, decoração rica,
## portas e encontros únicos a partir dos dados de `data/world_map.json`.
## Cada zona tem identidade visual própria: cores, elementos de cenário,
## iluminação e atmosfera. Cada sala tem layout feito à mão.
##
## 12 zonas, 82 salas, 96 conexões. Mapa gigantesco e interligado.

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const DUMMY_SCENE := preload("res://scenes/enemies/dummy.tscn")
const GRUNT_SCENE := preload("res://scenes/enemies/grunt.tscn")
const SENTINELA_SCENE := preload("res://scenes/enemies/sentinela.tscn")
const WORLD_MAP_SCENE := preload("res://scenes/ui/world_map.tscn")
const PLATFORM_TEXTURE := preload("res://assets/tilesets/platform.png")
const RUIN_ATLAS := preload("res://assets/sprites/environment/ruins/gothic_ruins_atlas.png")
const RUINS_DIR := "res://assets/sprites/environment/ruins/"
const COIN_SCRIPT := preload("res://scripts/coin.gd")
const CHEST_SCRIPT := preload("res://scripts/chest.gd")
const FX_PARTICLES_SCRIPT := preload("res://scripts/fx_particles.gd")
const ROOM_CHALLENGE_SCRIPT := preload("res://scripts/room_challenge.gd")
const ROOM_PROP_SCRIPT := preload("res://scripts/room_props.gd")
## Tons por estilo de plataforma nas salas crafted (data/crafted_rooms.json).
const STYLE_TINTS := {
	"stone": Color.WHITE,
	"warm": Color(1.0, 0.90, 0.72),
	"root": Color(0.72, 0.85, 0.60),
	"crystal": Color(0.60, 0.85, 1.00),
	"wall": Color(0.78, 0.81, 0.92),
}
const SPAWN_POINTS := [Vector2(600, 1008), Vector2(820, 1008), Vector2(1040, 1008), Vector2(1260, 1008)]
const FLOOR_Y := 1008.0
const WIDTH := 1920.0
const HEIGHT := 1080.0

@onready var geometry: Node2D = $Geometry
@onready var decor: Node2D = $Decor
@onready var doors: Node2D = $Doors
@onready var players: Node2D = $Players
@onready var spawner: MultiplayerSpawner = $PlayerSpawner
@onready var camera: Camera2D = $Camera2D
@onready var zone_label: Label = $UI/Labels/ZoneLabel
@onready var room_label: Label = $UI/Labels/RoomLabel
@onready var area_label: Label = $UI/AreaLabel
@onready var lighting: Node2D = $Lighting

var _info: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _pending_peers: Array[int] = []
var _pieces: Array[String] = []
var _map_ui: CanvasLayer
var _ambient_color: Color = Color("1a1c2c")

## Nome da área (zona) exibido atualmente no topo com animação.
var _current_area: String = ""
## Tween da animação de entrada/saída do nome da área (para cancelar/reiniciar).
var _area_tween: Tween = null

## Alvo da câmera (jogador com autoridade) para suave follow.
var _camera_target: Node2D
## Suavização da câmera (maior = mais rápido, menor = mais suave).
const CAMERA_LERP := 0.15
## Timer de partículas de ambiente (poeira flutuante para atmosfera).
var _ambient_timer := 0.0
## Referência ao nó de partículas (criado em _ready).
var fx
var _objective_panel: PanelContainer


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

	# Nome da área (sala) no topo, com animação de entrada e saída.
	_show_area_name(str(_info.get("name", "")))

	# Carrega peças de decoração.
	_load_pieces()

	# Constrói cenário completo: fundo, iluminação, geometria, decoração, portas, encontros.
	_build_background()
	_build_lighting()
	_build_geometry()
	_build_decor()
	_build_challenges()
	_build_doors()
	_build_encounters()
	_build_objective_panel()
	_spawn_players()

	# Sistema de particulas para feedback visual (poeira do pulo, moeda, baú).
	fx = FX_PARTICLES_SCRIPT.new()
	fx.name = "FXParticles"
	fx.add_to_group("fx_particles")
	add_child(fx)

	# Música de fundo do jogo (loopável), com entrada suave (fade 1.5 s).
	var music := load("res://assets/audio/music/gravacao.mp3")
	if music:
		AudioManager.play_music(music, 0.5, 1.5)

	# Tela de mapa (aberto com E durante o gameplay).
	_map_ui = WORLD_MAP_SCENE.instantiate()
	add_child(_map_ui)
	_map_ui.visible = false


## Mostra o nome da área (sala) centralizado no topo por 1.5 s com animação
## de entrada e saída fluida (fade). Não reanima se for a mesma área já exibida.
func _show_area_name(name: String) -> void:
	if name == _current_area:
		return
	_current_area = name
	if _area_tween != null and is_instance_valid(_area_tween):
		_area_tween.kill()
	area_label.text = name
	area_label.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(area_label, "modulate:a", 1.0, 0.4)  # entrada (fade in)
	t.tween_interval(1.5)                                 # permanece 1.5 s
	t.tween_property(area_label, "modulate:a", 0.0, 0.4)  # saída (fade out)
	_area_tween = t


## Segue o jogador com suavidade (lerp), sem travar grudado nele.
func _process(delta: float) -> void:
	if _camera_target == null:
		# Procura o jogador com autoridade na sala.
		for p in players.get_children():
			if p is Player and p.is_multiplayer_authority():
				_camera_target = p
				break
	if _camera_target != null and is_instance_valid(_camera_target):
		var target_pos := _camera_target.global_position
		# Limita a câmera pelo tamanho real da viewport. O clamp antigo usava
		# margens fixas e revelava o exterior da sala em janelas menores.
		var half_view := get_viewport_rect().size / camera.zoom * 0.5
		var min_camera := half_view
		var max_camera := Vector2(WIDTH, HEIGHT) - half_view
		if max_camera.x < min_camera.x:
			min_camera.x = WIDTH * 0.5
			max_camera.x = WIDTH * 0.5
		if max_camera.y < min_camera.y:
			min_camera.y = HEIGHT * 0.5
			max_camera.y = HEIGHT * 0.5
		var clamped := target_pos.clamp(min_camera, max_camera)
		camera.global_position = camera.global_position.lerp(clamped, CAMERA_LERP)

	# Partículas de ambiente (poeira flutuante para atmosfera).
	_ambient_timer -= delta
	if _ambient_timer <= 0.0 and fx != null:
		_ambient_timer = _rng.randf_range(1.0, 2.5)
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		var x := rng.randf_range(100.0, WIDTH - 100.0)
		var y := rng.randf_range(100.0, HEIGHT - 200.0)
		fx.burst(Vector2(x, y), Color("566c86", 0.4), 2, 20.0, 2.0, 2.0)


func _unhandled_input(event: InputEvent) -> void:
	if _map_ui == null or not is_instance_valid(_map_ui):
		return
	if _map_ui.visible:
		if event.is_action_pressed("pause") or event.is_action_pressed("interact"):
			_map_ui.visible = false
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("interact"):
		_map_ui.visible = true
		get_viewport().set_input_as_handled()


# --------------------------------------------------------------------------- carregamento de peças

func _load_pieces() -> void:
	_pieces.clear()
	var dir := DirAccess.open(RUINS_DIR)
	if dir == null:
		return
	for name in dir.get_files():
		if name.begins_with("ruins_") and name.ends_with(".png"):
			_pieces.append(name)
	_pieces.sort()


# --------------------------------------------------------------------------- fundo por zona (detalhado)

func _build_background() -> void:
	var zone := str(_info.get("zone", ""))
	# Cor de fundo base por zona (paleta escura com contraste).
	var bg := Color("1a1c2c")
	match zone:
		"Refúgio": bg = Color("1a1c2c")
		"Bosque dos Sinos": bg = Color("1c2c24")
		"Minas de Vidro": bg = Color("1c242c")
		"Forja Soterrada": bg = Color("2c1c1a")
		"Cidadela Afogada": bg = Color("1c242c")
		"Arquivo das Máscaras": bg = Color("241c2c")
		"Observatório Partido": bg = Color("1c1c2c")
		"Santuário do Eclipse": bg = Color("2c1a1c")
		"Catedral dos Espelhos": bg = Color("2c1a24")
		"Jardim das Espiras": bg = Color("1c2c24")
		"Necrópole dos Relógios": bg = Color("2c2c24")
		"Abismo dos Sussurros": bg = Color("1a1a2c")
	$Background.color = bg
	_ambient_color = bg
	$ZoneTint.color = Color(WorldState.zone_color(zone), 0.18)

	# Desenha elementos de fundo estáticos por zona (texturas de ruínas como cenário distante).
	var count := 6
	match zone:
		"Refúgio": count = 8
		"Bosque dos Sinos": count = 10
		"Minas de Vidro": count = 8
		"Forja Soterrada": count = 6
		"Cidadela Afogada": count = 10
		"Arquivo das Máscaras": count = 12
		"Observatório Partido": count = 8
		"Santuário do Eclipse": count = 4
		"Catedral dos Espelhos": count = 10
		"Jardim das Espiras": count = 14
		"Necrópole dos Relógios": count = 8
		"Abismo dos Sussurros": count = 4

	for i in count:
		if _pieces.is_empty():
			break
		var texture := load("%s%s" % [RUINS_DIR, _pieces[_rng.randi_range(0, _pieces.size() - 1)]])
		if texture == null:
			continue
		var sprite := Sprite2D.new()
		sprite.texture = texture
		# Posiciona nas laterais e topo como cenário distante.
		var sx := _rng.randf_range(-100.0, WIDTH + 100.0)
		var sy := _rng.randf_range(-200.0, 200.0)
		sprite.position = Vector2(sx, sy)
		sprite.scale = Vector2.ONE * _rng.randf_range(0.6, 1.4)
		sprite.modulate = Color("566c86", _rng.randf_range(0.15, 0.35))
		sprite.z_index = -2
		decor.add_child(sprite)


# --------------------------------------------------------------------------- iluminação atmosférica

func _build_lighting() -> void:
	var zone := str(_info.get("zone", ""))
	# Luz ambiente suave por zona.
	var light_color := Color("94b0c2", 0.08)
	match zone:
		"Refúgio": light_color = Color("ffcd75", 0.10)
		"Bosque dos Sinos": light_color = Color("9cc6a8", 0.08)
		"Minas de Vidro": light_color = Color("b0c0d0", 0.06)
		"Forja Soterrada": light_color = Color("d5ad79", 0.12)
		"Cidadela Afogada": light_color = Color("91c3dc", 0.08)
		"Arquivo das Máscaras": light_color = Color("c0a9df", 0.08)
		"Observatório Partido": light_color = Color("b7b8ec", 0.08)
		"Santuário do Eclipse": light_color = Color("d99c91", 0.10)
		"Catedral dos Espelhos": light_color = Color("e8a8d4", 0.10)
		"Jardim das Espiras": light_color = Color("a8d4a8", 0.08)
		"Necrópole dos Relógios": light_color = Color("d4c8a8", 0.06)
		"Abismo dos Sussurros": light_color = Color("6e6e8e", 0.04)

	var glow := ColorRect.new()
	glow.color = light_color
	glow.size = Vector2(WIDTH * 1.2, HEIGHT * 1.2)
	glow.position = Vector2(-WIDTH * 0.1, -HEIGHT * 0.1)
	glow.z_index = -1
	lighting.add_child(glow)

	# Luzes pontuais decorativas (ligueiras, cristais, brasas).
	var light_count := 4
	match zone:
		"Refúgio": light_count = 6
		"Bosque dos Sinos": light_count = 8
		"Minas de Vidro": light_count = 6
		"Forja Soterrada": light_count = 10
		"Cidadela Afogada": light_count = 6
		"Arquivo das Máscaras": light_count = 4
		"Observatório Partido": light_count = 12
		"Santuário do Eclipse": light_count = 2
		"Catedral dos Espelhos": light_count = 8
		"Jardim das Espiras": light_count = 10
		"Necrópole dos Relógios": light_count = 6
		"Abismo dos Sussurros": light_count = 2

	for i in light_count:
		var l := ColorRect.new()
		var lx := _rng.randf_range(50.0, WIDTH - 50.0)
		var ly := _rng.randf_range(50.0, HEIGHT - 200.0)
		var lsize := _rng.randf_range(40.0, 120.0)
		l.color = light_color
		l.size = Vector2(lsize, lsize)
		l.position = Vector2(lx, ly)
		l.z_index = -1
		lighting.add_child(l)


# --------------------------------------------------------------------------- geometria por layout

func _build_geometry() -> void:
	var crafted := WorldState.crafted_room(str(_info.get("id", "")))
	if not crafted.is_empty():
		_build_geometry_crafted(crafted)
	else:
		var layout := str(_info.get("layout", "standard"))
		match layout:
			"checkpoint": _build_geometry_checkpoint()
			"platforming": _build_geometry_platforming()
			"traversal": _build_geometry_traversal()
			"traversal_risk": _build_geometry_traversal_risk()
			"combat": _build_geometry_combat()
			"combat_env": _build_geometry_combat_env()
			"water": _build_geometry_water()
			"stealth": _build_geometry_stealth()
			"puzzle": _build_geometry_puzzle()
			"secret": _build_geometry_secret()
			"boss": _build_geometry_boss()
			"gate": _build_geometry_gate()
			_: _build_geometry_standard()

	# Paredes invisíveis nas laterais.
	for x in [12.0, WIDTH - 12.0]:
		var wall := StaticBody2D.new()
		wall.position = Vector2(x, HEIGHT / 2)
		var wall_shape := CollisionShape2D.new()
		var wall_rect := RectangleShape2D.new()
		wall_rect.size = Vector2(24, HEIGHT)
		wall_shape.shape = wall_rect
		wall.add_child(wall_shape)
		geometry.add_child(wall)

	# Colunas góticas nas laterais (cenário, não colidem).
	_build_gothic_pillars()


## Piso + plataformas vindos do level design manual (data/crafted_rooms.json).
func _build_geometry_crafted(crafted: Dictionary) -> void:
	var floor := StaticBody2D.new()
	floor.position = Vector2(WIDTH / 2, FLOOR_Y + 36)
	var floor_shape := CollisionShape2D.new()
	var floor_rect := RectangleShape2D.new()
	floor_rect.size = Vector2(WIDTH, 72)
	floor_shape.shape = floor_rect
	floor.add_child(floor_shape)
	var floor_vis := TextureRect.new()
	floor_vis.texture = PLATFORM_TEXTURE
	floor_vis.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	floor_vis.stretch_mode = TextureRect.STRETCH_TILE
	floor_vis.size = Vector2(WIDTH, 72)
	floor_vis.position = Vector2(-WIDTH / 2, -36)
	floor.add_child(floor_vis)
	geometry.add_child(floor)
	for entry in crafted.get("platforms", []):
		var p_w := float(entry[2])
		var p_h := float(entry[3]) if entry.size() > 3 else 48.0
		var style := str(entry[4]) if entry.size() > 4 else "stone"
		_add_platform_body(float(entry[0]), float(entry[1]), p_w, p_h, null, STYLE_TINTS.get(style, Color.WHITE))


func _build_gothic_pillars() -> void:
	var pillar_h := 320.0
	var pillar_w := 60.0
	var margin_y := 120.0
	var count := 4
	var step := (HEIGHT - 2 * margin_y) / (count - 1) if count > 1 else 0.0
	for side in [-1.0, 1.0]:
		for i in count:
			var y := margin_y + i * step
			var pillar := Sprite2D.new()
			pillar.texture = RUIN_ATLAS
			pillar.position = Vector2(side * 80.0, y)
			pillar.scale = Vector2(pillar_w / 128.0, pillar_h / 128.0)
			pillar.z_index = -2
			decor.add_child(pillar)


func _add_platform_body(x: float, y: float, width: float, height: float = 48.0, texture: Texture2D = null, tint: Color = Color.WHITE) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = Vector2(x, y)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width, height)
	shape.shape = rect
	body.add_child(shape)
	var visual := TextureRect.new()
	# Usa textura gótica de ruínas por padrão (cenário gótico ao invés de plataforma genérica).
	visual.texture = texture if texture else RUIN_ATLAS
	visual.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	visual.stretch_mode = TextureRect.STRETCH_TILE
	visual.size = Vector2(width, height)
	visual.position = Vector2(-width / 2, -height / 2)
	visual.modulate = tint
	body.add_child(visual)
	var trim := Line2D.new()
	trim.points = PackedVector2Array([Vector2(-width * 0.5, -height * 0.5 + 2.0), Vector2(width * 0.5, -height * 0.5 + 2.0)])
	trim.width = 5.0
	trim.default_color = Color(WorldState.zone_color(str(_info.get("zone", ""))), 0.75)
	trim.z_index = 2
	body.add_child(trim)
	geometry.add_child(body)
	return body


## Plataforma gótica com decoração visual de ruínas (pedra, pilares, detalhamento).
func _add_gothic_platform(x: float, y: float, width: float, height: float = 48.0) -> StaticBody2D:
	var body := _add_platform_body(x, y, width, height, RUIN_ATLAS)
	# Adiciona um elemento de decoração gótica sobre a plataforma (pilar/estalactite).
	var dec := Sprite2D.new()
	dec.texture = RUIN_ATLAS
	dec.position = Vector2(0, -height / 2 - 24)
	dec.scale = Vector2.ONE * 0.6
	dec.z_index = 1
	body.add_child(dec)
	return body


func _build_geometry_standard() -> void:
	var floor := StaticBody2D.new()
	floor.position = Vector2(WIDTH / 2, FLOOR_Y + 36)
	var floor_shape := CollisionShape2D.new()
	var floor_rect := RectangleShape2D.new()
	floor_rect.size = Vector2(WIDTH, 72)
	floor_shape.shape = floor_rect
	floor.add_child(floor_shape)
	var floor_vis := TextureRect.new()
	floor_vis.texture = PLATFORM_TEXTURE
	floor_vis.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	floor_vis.stretch_mode = TextureRect.STRETCH_TILE
	floor_vis.size = Vector2(WIDTH, 72)
	floor_vis.position = Vector2(-WIDTH / 2, -36)
	floor.add_child(floor_vis)
	geometry.add_child(floor)
	_add_platform_body(520, 820, 400)
	_add_platform_body(1000, 700, 360)
	_add_platform_body(760, 640, 320)   # plataforma intermediária (parkour)
	_add_platform_body(1240, 560, 260)  # plataforma alta à direita


func _build_geometry_checkpoint() -> void:
	var floor := StaticBody2D.new()
	floor.position = Vector2(WIDTH / 2, FLOOR_Y + 36)
	var floor_shape := CollisionShape2D.new()
	var floor_rect := RectangleShape2D.new()
	floor_rect.size = Vector2(WIDTH, 72)
	floor_shape.shape = floor_rect
	floor.add_child(floor_shape)
	var floor_vis := TextureRect.new()
	floor_vis.texture = PLATFORM_TEXTURE
	floor_vis.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	floor_vis.stretch_mode = TextureRect.STRETCH_TILE
	floor_vis.size = Vector2(WIDTH, 72)
	floor_vis.position = Vector2(-WIDTH / 2, -36)
	floor.add_child(floor_vis)
	geometry.add_child(floor)
	_add_platform_body(300, 880, 500)
	_add_platform_body(1120, 860, 500)
	_add_platform_body(700, 720, 300)   # plataforma intermediária
	_add_platform_body(450, 620, 240)   # plataforma alta à esquerda


func _build_geometry_platforming() -> void:
	var floor := StaticBody2D.new()
	floor.position = Vector2(WIDTH / 2, FLOOR_Y + 36)
	var floor_shape := CollisionShape2D.new()
	var floor_rect := RectangleShape2D.new()
	floor_rect.size = Vector2(WIDTH, 72)
	floor_shape.shape = floor_rect
	floor.add_child(floor_shape)
	var floor_vis := TextureRect.new()
	floor_vis.texture = PLATFORM_TEXTURE
	floor_vis.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	floor_vis.stretch_mode = TextureRect.STRETCH_TILE
	floor_vis.size = Vector2(WIDTH, 72)
	floor_vis.position = Vector2(-WIDTH / 2, -36)
	floor.add_child(floor_vis)
	geometry.add_child(floor)
	var px := 300.0
	var py := 900.0
	for i in 6:
		_add_platform_body(px, py, 260)
		px += 320.0
		py -= 90.0


func _build_geometry_traversal() -> void:
	var floor := StaticBody2D.new()
	floor.position = Vector2(WIDTH / 2, FLOOR_Y + 36)
	var floor_shape := CollisionShape2D.new()
	var floor_rect := RectangleShape2D.new()
	floor_rect.size = Vector2(WIDTH, 72)
	floor_shape.shape = floor_rect
	floor.add_child(floor_shape)
	var floor_vis := TextureRect.new()
	floor_vis.texture = PLATFORM_TEXTURE
	floor_vis.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	floor_vis.stretch_mode = TextureRect.STRETCH_TILE
	floor_vis.size = Vector2(WIDTH, 72)
	floor_vis.position = Vector2(-WIDTH / 2, -36)
	floor.add_child(floor_vis)
	geometry.add_child(floor)
	_add_platform_body(400, 760, 560)
	_add_platform_body(1080, 620, 480)
	_add_platform_body(740, 520, 300)   # plataforma intermediária alta
	_add_platform_body(1320, 700, 260)  # plataforma à direita


func _build_geometry_traversal_risk() -> void:
	var floor := StaticBody2D.new()
	floor.position = Vector2(WIDTH / 2, FLOOR_Y + 36)
	var floor_shape := CollisionShape2D.new()
	var floor_rect := RectangleShape2D.new()
	floor_rect.size = Vector2(WIDTH, 72)
	floor_shape.shape = floor_rect
	floor.add_child(floor_shape)
	var floor_vis := TextureRect.new()
	floor_vis.texture = PLATFORM_TEXTURE
	floor_vis.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	floor_vis.stretch_mode = TextureRect.STRETCH_TILE
	floor_vis.size = Vector2(WIDTH, 72)
	floor_vis.position = Vector2(-WIDTH / 2, -36)
	floor.add_child(floor_vis)
	geometry.add_child(floor)
	_add_platform_body(420, 840, 200)
	_add_platform_body(720, 720, 180)
	_add_platform_body(1040, 600, 200)
	_add_platform_body(1360, 480, 220)


func _build_geometry_combat() -> void:
	var floor := StaticBody2D.new()
	floor.position = Vector2(WIDTH / 2, FLOOR_Y + 36)
	var floor_shape := CollisionShape2D.new()
	var floor_rect := RectangleShape2D.new()
	floor_rect.size = Vector2(WIDTH, 72)
	floor_shape.shape = floor_rect
	floor.add_child(floor_shape)
	var floor_vis := TextureRect.new()
	floor_vis.texture = PLATFORM_TEXTURE
	floor_vis.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	floor_vis.stretch_mode = TextureRect.STRETCH_TILE
	floor_vis.size = Vector2(WIDTH, 72)
	floor_vis.position = Vector2(-WIDTH / 2, -36)
	floor.add_child(floor_vis)
	geometry.add_child(floor)
	_add_platform_body(500, 900, 420)
	_add_platform_body(1000, 880, 420)
	_add_platform_body(750, 780, 300)   # plataforma intermediária
	_add_platform_body(1250, 720, 260)  # plataforma à direita


func _build_geometry_combat_env() -> void:
	var floor := StaticBody2D.new()
	floor.position = Vector2(WIDTH / 2, FLOOR_Y + 36)
	var floor_shape := CollisionShape2D.new()
	var floor_rect := RectangleShape2D.new()
	floor_rect.size = Vector2(WIDTH, 72)
	floor_shape.shape = floor_rect
	floor.add_child(floor_shape)
	var floor_vis := TextureRect.new()
	floor_vis.texture = PLATFORM_TEXTURE
	floor_vis.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	floor_vis.stretch_mode = TextureRect.STRETCH_TILE
	floor_vis.size = Vector2(WIDTH, 72)
	floor_vis.position = Vector2(-WIDTH / 2, -36)
	floor.add_child(floor_vis)
	geometry.add_child(floor)
	_add_platform_body(380, 860, 360)
	_add_platform_body(820, 740, 400)
	_add_platform_body(1260, 820, 340)


func _build_geometry_water() -> void:
	var floor := StaticBody2D.new()
	floor.position = Vector2(WIDTH / 2, FLOOR_Y + 36)
	var floor_shape := CollisionShape2D.new()
	var floor_rect := RectangleShape2D.new()
	floor_rect.size = Vector2(WIDTH, 72)
	floor_shape.shape = floor_rect
	floor.add_child(floor_shape)
	var floor_vis := TextureRect.new()
	floor_vis.texture = PLATFORM_TEXTURE
	floor_vis.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	floor_vis.stretch_mode = TextureRect.STRETCH_TILE
	floor_vis.size = Vector2(WIDTH, 72)
	floor_vis.position = Vector2(-WIDTH / 2, -36)
	floor.add_child(floor_vis)
	geometry.add_child(floor)
	_add_platform_body(450, 780, 400)
	_add_platform_body(950, 700, 400)
	_add_platform_body(1450, 780, 360)
	_add_platform_body(1100, 620, 260)   # plataforma intermediária
	_add_platform_body(700, 700, 240)    # plataforma à esquerda


func _build_geometry_stealth() -> void:
	var floor := StaticBody2D.new()
	floor.position = Vector2(WIDTH / 2, FLOOR_Y + 36)
	var floor_shape := CollisionShape2D.new()
	var floor_rect := RectangleShape2D.new()
	floor_rect.size = Vector2(WIDTH, 72)
	floor_shape.shape = floor_rect
	floor.add_child(floor_shape)
	var floor_vis := TextureRect.new()
	floor_vis.texture = PLATFORM_TEXTURE
	floor_vis.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	floor_vis.stretch_mode = TextureRect.STRETCH_TILE
	floor_vis.size = Vector2(WIDTH, 72)
	floor_vis.position = Vector2(-WIDTH / 2, -36)
	floor.add_child(floor_vis)
	geometry.add_child(floor)
	_add_platform_body(400, 880, 300)
	_add_platform_body(900, 860, 300)
	_add_platform_body(1400, 880, 300)
	_add_platform_body(1100, 720, 260)   # plataforma intermediária
	_add_platform_body(600, 620, 240)    # plataforma alta


func _build_geometry_puzzle() -> void:
	var floor := StaticBody2D.new()
	floor.position = Vector2(WIDTH / 2, FLOOR_Y + 36)
	var floor_shape := CollisionShape2D.new()
	var floor_rect := RectangleShape2D.new()
	floor_rect.size = Vector2(WIDTH, 72)
	floor_shape.shape = floor_rect
	floor.add_child(floor_shape)
	var floor_vis := TextureRect.new()
	floor_vis.texture = PLATFORM_TEXTURE
	floor_vis.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	floor_vis.stretch_mode = TextureRect.STRETCH_TILE
	floor_vis.size = Vector2(WIDTH, 72)
	floor_vis.position = Vector2(-WIDTH / 2, -36)
	floor.add_child(floor_vis)
	geometry.add_child(floor)
	_add_platform_body(480, 840, 280)
	_add_platform_body(860, 760, 280)
	_add_platform_body(1240, 840, 280)
	_add_platform_body(1040, 660, 260)


func _build_geometry_secret() -> void:
	var floor := StaticBody2D.new()
	floor.position = Vector2(WIDTH / 2, FLOOR_Y + 36)
	var floor_shape := CollisionShape2D.new()
	var floor_rect := RectangleShape2D.new()
	floor_rect.size = Vector2(WIDTH, 72)
	floor_shape.shape = floor_rect
	floor.add_child(floor_shape)
	var floor_vis := TextureRect.new()
	floor_vis.texture = PLATFORM_TEXTURE
	floor_vis.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	floor_vis.stretch_mode = TextureRect.STRETCH_TILE
	floor_vis.size = Vector2(WIDTH, 72)
	floor_vis.position = Vector2(-WIDTH / 2, -36)
	floor.add_child(floor_vis)
	geometry.add_child(floor)
	_add_platform_body(800, 820, 320)
	_add_platform_body(800, 620, 200)
	_add_platform_body(500, 720, 240)   # plataforma à esquerda
	_add_platform_body(1100, 720, 240)  # plataforma à direita


func _build_geometry_boss() -> void:
	var floor := StaticBody2D.new()
	floor.position = Vector2(WIDTH / 2, FLOOR_Y + 36)
	var floor_shape := CollisionShape2D.new()
	var floor_rect := RectangleShape2D.new()
	floor_rect.size = Vector2(WIDTH, 72)
	floor_shape.shape = floor_rect
	floor.add_child(floor_shape)
	var floor_vis := TextureRect.new()
	floor_vis.texture = PLATFORM_TEXTURE
	floor_vis.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	floor_vis.stretch_mode = TextureRect.STRETCH_TILE
	floor_vis.size = Vector2(WIDTH, 72)
	floor_vis.position = Vector2(-WIDTH / 2, -36)
	floor.add_child(floor_vis)
	geometry.add_child(floor)
	_add_platform_body(300, 920, 400)
	_add_platform_body(1220, 920, 400)
	_add_platform_body(760, 780, 300)   # plataforma intermediária


func _build_geometry_gate() -> void:
	var floor := StaticBody2D.new()
	floor.position = Vector2(WIDTH / 2, FLOOR_Y + 36)
	var floor_shape := CollisionShape2D.new()
	var floor_rect := RectangleShape2D.new()
	floor_rect.size = Vector2(WIDTH, 72)
	floor_shape.shape = floor_rect
	floor.add_child(floor_shape)
	var floor_vis := TextureRect.new()
	floor_vis.texture = PLATFORM_TEXTURE
	floor_vis.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	floor_vis.stretch_mode = TextureRect.STRETCH_TILE
	floor_vis.size = Vector2(WIDTH, 72)
	floor_vis.position = Vector2(-WIDTH / 2, -36)
	floor.add_child(floor_vis)
	geometry.add_child(floor)
	_add_platform_body(640, 900, 640)
	_add_platform_body(300, 720, 260)   # plataforma à esquerda
	_add_platform_body(1360, 720, 260)  # plataforma à direita


# --------------------------------------------------------------------------- decoração temática por zona

func _build_decor() -> void:
	var zone := str(_info.get("zone", ""))
	var count := 10
	match zone:
		"Refúgio": count = 12
		"Bosque dos Sinos": count = 14
		"Minas de Vidro": count = 10
		"Forja Soterrada": count = 8
		"Cidadela Afogada": count = 12
		"Arquivo das Máscaras": count = 14
		"Observatório Partido": count = 10
		"Santuário do Eclipse": count = 6
		"Catedral dos Espelhos": count = 12
		"Jardim das Espiras": count = 16
		"Necrópole dos Relógios": count = 10
		"Abismo dos Sussurros": count = 6

	for i in count:
		var texture: Texture2D = null
		if not _pieces.is_empty():
			texture = load("%s%s" % [RUINS_DIR, _pieces[_rng.randi_range(0, _pieces.size() - 1)]])
		if texture == null:
			continue
		var sprite := Sprite2D.new()
		sprite.texture = texture
		var sx := _rng.randf_range(60.0, WIDTH - 60.0)
		var sy := FLOOR_Y - _rng.randf_range(0.0, 80.0)
		sprite.position = Vector2(sx, sy)
		sprite.scale = Vector2.ONE * _rng.randf_range(0.3, 0.9)
		sprite.scale.x *= -1.0 if _rng.randf() < 0.5 else 1.0
		var mod := Color("566c86")
		match zone:
			"Forja Soterrada": mod = Color("d5ad79")
			"Catedral dos Espelhos": mod = Color("e8a8d4")
			"Jardim das Espiras": mod = Color("a8d4a8")
			"Necrópole dos Relógios": mod = Color("d4c8a8")
			"Abismo dos Sussurros": mod = Color("6e6e8e")
		sprite.modulate = Color(mod, _rng.randf_range(0.5, 0.9))
		sprite.z_index = -1
		decor.add_child(sprite)

	# Estalactites no teto (cenário gótico, sem colisão).
	_build_stalactites()


func _build_stalactites() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var count := _rng.randi_range(6, 12)
	for _i in count:
		var stal := Sprite2D.new()
		stal.texture = RUIN_ATLAS
		stal.position = Vector2(_rng.randf_range(40.0, WIDTH - 40.0), _rng.randf_range(20.0, 120.0))
		stal.scale = Vector2.ONE * _rng.randf_range(0.4, 0.8)
		stal.scale.y *= -1.0  # inverte para apontar para baixo
		var zone_tint := WorldState.zone_color(str(_info.get("zone", ""))).lerp(Color("566c86"), 0.45)
		stal.modulate = Color(zone_tint, _rng.randf_range(0.55, 0.85))
		stal.z_index = -2
		decor.add_child(stal)


# --------------------------------------------------------------------------- desafios legíveis por layout

func _build_challenges() -> void:
	var crafted := WorldState.crafted_room(str(_info.get("id", "")))
	if not crafted.is_empty():
		for entry in crafted.get("hazards", []):
			var hazard_w := float(entry[2]) if entry.size() > 2 else 180.0
			_spawn_challenge(Vector2(float(entry[0]), float(entry[1])), hazard_w, Color("b13e53"))
		return
	var layout := str(_info.get("layout", "standard"))
	var positions: Array[Vector2] = []
	var challenge_color := WorldState.zone_color(str(_info.get("zone", "")))
	var challenge_size := Vector2(180.0, 52.0)
	match layout:
		"traversal_risk":
			positions = [Vector2(560, FLOOR_Y - 4), Vector2(940, FLOOR_Y - 4), Vector2(1320, FLOOR_Y - 4)]
			challenge_color = Color("b13e53")
		"combat_env":
			positions = [Vector2(620, FLOOR_Y - 4), Vector2(1280, FLOOR_Y - 4)]
			challenge_color = Color("d9774f")
		"water":
			positions = [Vector2(920, FLOOR_Y - 4)]
			challenge_color = Color("4f9dbd")
			challenge_size = Vector2(220.0, 52.0)
		_:
			return
	for position in positions:
		_spawn_challenge(position, challenge_size.x, challenge_color)


func _spawn_challenge(pos: Vector2, width: float, color: Color) -> void:
	var challenge: RoomChallenge = ROOM_CHALLENGE_SCRIPT.new()
	challenge.position = pos
	challenge.challenge_size = Vector2(width, 52.0)
	challenge.accent = color
	challenge.label = "PERIGO"
	challenge.z_index = 3
	decor.add_child(challenge)


func _build_objective_panel() -> void:
	var layout := str(_info.get("layout", "standard"))
	var crafted := WorldState.crafted_room(str(_info.get("id", "")))
	var objective := "Explore a ruína e siga a luz."
	if not crafted.is_empty() and crafted.has("objective"):
		objective = str(crafted.get("objective"))
	else:
		match layout:
			"checkpoint": objective = "Reacenda o checkpoint e escolha a próxima saída."
			"traversal", "platforming": objective = "Atravesse as plataformas e leia o próximo caminho."
			"traversal_risk": objective = "Atravesse as lâminas sem perder o ritmo."
			"combat": objective = "Derrote a ameaça para abrir a rota."
			"combat_env": objective = "O terreno também ataca: use parry e posicionamento."
			"water": objective = "Use as plataformas; a maré não perdoa erros."
			"stealth": objective = "Avance com calma e encontre a janela segura."
			"puzzle": objective = "Observe os símbolos e encontre a sequência."
			"secret": objective = "Procure a passagem que não aparece no caminho principal."
			"boss": objective = "Sobreviva ao guardião desta área."
			"gate": objective = "Alcance o selo e atravesse a barreira."
	var panel := PanelContainer.new()
	panel.name = "ObjectivePanel"
	panel.position = Vector2(48.0, 148.0)
	panel.size = Vector2(680.0, 76.0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("0b0e1b", 0.82)
	style.border_color = Color(WorldState.zone_color(str(_info.get("zone", ""))), 0.8)
	style.set_border_width_all(2)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	style.content_margin_top = 9.0
	style.content_margin_bottom = 9.0
	panel.add_theme_stylebox_override("panel", style)
	var text := Label.new()
	text.text = "%s\n%s" % [objective, str(_info.get("description", ""))]
	text.add_theme_font_size_override("font_size", 20)
	text.add_theme_color_override("font_color", Color("f7d27c"))
	text.add_theme_color_override("font_outline_color", Color("0b0e1b"))
	text.add_theme_constant_override("outline_size", 5)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(text)
	$UI.add_child(panel)
	_objective_panel = panel


# --------------------------------------------------------------------------- portas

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
	var target := str(connection.id)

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

	# Porta sem placa visual (sem retangulo colorido nem nome da sala);
	# continua funcional (Area2D + colisao) e visivel no mapa (tecla E).
	door.body_entered.connect(_on_door_entered.bind(target))
	doors.add_child(door)


func _on_door_entered(body: Node2D, target: String) -> void:
	if body is Player and body.is_multiplayer_authority():
		# Fade out da musica antes de trocar de sala (cria tensao entre areas).
		AudioManager.stop_music(0.4)
		await get_tree().create_timer(0.4).timeout
		WorldState.travel(target)


func _on_altar_entered(body: Node2D) -> void:
	if body is Player and body.is_multiplayer_authority():
		body.heal_full()
		WorldState.activate_checkpoint(WorldState.current_room)


# --------------------------------------------------------------------------- encontros por layout

func _build_encounters() -> void:
	var kind_type := str(_info.get("type", "room"))
	var layout := str(_info.get("layout", "standard"))
	var crafted := WorldState.crafted_room(str(_info.get("id", "")))

	if not crafted.is_empty():
		if kind_type == "checkpoint":
			_build_checkpoint_altar()
		_build_crafted_content(crafted)
		return

	if kind_type == "checkpoint":
		_build_checkpoint_altar()
		_build_chest_and_coins()
		if str(_info.get("id", "")) == "HUB-01":
			_build_hub_tutorial()
	elif kind_type == "boss":
		_build_boss_encounter()
	elif kind_type == "gate":
		_build_gate_encounter()
	elif kind_type == "secret":
		_build_chest_and_coins()
	elif _info.has_enemy and _info.enemy:
		_build_enemy_encounter(_info.enemy)


## Inimigos, moedas e props definidos em data/crafted_rooms.json.
func _build_crafted_content(crafted: Dictionary) -> void:
	for entry in crafted.get("enemies", []):
		var scene := _load_encounter_scene("res://scenes/enemies/%s.tscn" % str(entry[0]))
		var enemy: Node2D = scene.instantiate() as Node2D
		if enemy == null:
			continue
		enemy.position = Vector2(float(entry[1]), float(entry[2]))
		add_child(enemy)
	for entry in crafted.get("coins", []):
		var coin := COIN_SCRIPT.new()
		coin.position = Vector2(float(entry[0]), float(entry[1]))
		coin.scale = Vector2.ONE * 0.4
		geometry.add_child(coin)
	for entry in crafted.get("chests", []):
		var chest_pos := Vector2(float(entry[0]), float(entry[1]))
		if GameManager.is_chest_opened(WorldState.current_room, chest_pos):
			continue
		var chest := CHEST_SCRIPT.new()
		chest.coins_to_spawn = int(entry[2]) if entry.size() > 2 else 6
		chest.position = chest_pos
		chest.scale = Vector2(0.6, 0.6)
		chest.chest_id = GameManager.chest_id(WorldState.current_room, chest_pos)
		geometry.add_child(chest)
	for entry in crafted.get("props", []):
		var prop: RoomProp = ROOM_PROP_SCRIPT.new()
		prop.prop_type = str(entry[0])
		prop.position = Vector2(float(entry[1]), float(entry[2]))
		if entry.size() > 3:
			prop.prop_scale = float(entry[3])
		decor.add_child(prop)


func _build_checkpoint_altar() -> void:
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


## Baú gótico com moedas ao redor (recompensa visual em salas de checkpoint/secret).
func _build_chest_and_coins() -> void:
	var chest_pos := Vector2(200.0, FLOOR_Y - 70.0)
	if GameManager.is_chest_opened(WorldState.current_room, chest_pos):
		return
	var chest := CHEST_SCRIPT.new()
	chest.coins_to_spawn = 6
	chest.position = chest_pos
	chest.scale = Vector2(0.6, 0.6)
	chest.chest_id = GameManager.chest_id(WorldState.current_room, chest_pos)
	geometry.add_child(chest)

	# Moedas flutuantes acima do baú (decoração + colecionáveis).
	var coin_y := FLOOR_Y - 180.0
	for i in 5:
		var coin := COIN_SCRIPT.new()
		coin.position = Vector2(120.0 + i * 40.0, coin_y + sin(i) * 20.0)
		coin.scale = Vector2.ONE * 0.4
		geometry.add_child(coin)


## Tutorial curto da primeira fase (HUB-01): ataque, parry e travessia.
## Reaproveita o Dummy (ataque telegrafado, parrilável) e as plataformas.
## As estações ficam fora das zonas de colisão das portas (esquerda/direita).
func _build_hub_tutorial() -> void:
	_spawn_training_dummy(Vector2(880, FLOOR_Y))
	_add_tutorial_sign(Vector2(880, 742), "1. ATAQUE", "Golpeie o boneco de treino")
	_spawn_training_dummy(Vector2(1350, FLOOR_Y))
	_add_tutorial_sign(Vector2(1350, 742), "2. PARRY", "Segure PARRY quando ele piscar")
	# Travessia: duas plataformas e trilha de moedas à direita.
	_add_platform_body(1500, 880, 200)
	_add_platform_body(1660, 770, 160)
	_add_tutorial_sign(Vector2(1560, 615), "3. TRAVERSIA", "Pule e use DASH ate as moedas")
	for coin_pos in [Vector2(1470, 795), Vector2(1600, 715), Vector2(1700, 685)]:
		var coin := COIN_SCRIPT.new()
		coin.position = coin_pos
		coin.scale = Vector2.ONE * 0.4
		geometry.add_child(coin)


func _spawn_training_dummy(pos: Vector2) -> void:
	var dummy: Node2D = DUMMY_SCENE.instantiate() as Node2D
	if dummy == null:
		return
	dummy.position = pos
	add_child(dummy)


func _add_tutorial_sign(pos: Vector2, title: String, subtitle: String) -> void:
	var sign_label := Label.new()
	sign_label.text = "%s\n%s" % [title, subtitle]
	sign_label.position = pos - Vector2(150, 0)
	sign_label.size = Vector2(300, 90)
	sign_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sign_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sign_label.add_theme_font_size_override("font_size", 22)
	sign_label.add_theme_color_override("font_color", Color("f7d27c"))
	sign_label.add_theme_color_override("font_outline_color", Color("1a1c2c"))
	sign_label.add_theme_constant_override("outline_size", 8)
	sign_label.z_index = 2
	decor.add_child(sign_label)


func _build_enemy_encounter(enemy_id: String) -> void:
	# Salas de dificuldade alta recebem o Sentinela (golpe carregado impossível de parry).
	var scene: PackedScene
	if int(_info.get("difficulty", 0)) >= 2:
		scene = SENTINELA_SCENE
	else:
		var scene_path := "res://scenes/enemies/%s.tscn" % enemy_id
		scene = _load_encounter_scene(scene_path)
	var enemy: Node2D = scene.instantiate() as Node2D
	if enemy == null:
		return
	var layout := str(_info.get("layout", "standard"))
	match layout:
		"combat": enemy.position = Vector2(1400, FLOOR_Y)
		"combat_env": enemy.position = Vector2(1300, FLOOR_Y)
		"water": enemy.position = Vector2(1200, FLOOR_Y)
		"stealth": enemy.position = Vector2(1100, FLOOR_Y)
		"platforming": enemy.position = Vector2(1000, FLOOR_Y)
		"traversal": enemy.position = Vector2(1200, FLOOR_Y)
		"traversal_risk": enemy.position = Vector2(1300, FLOOR_Y)
		_: enemy.position = Vector2(1350, FLOOR_Y)
	if _info.get("type", "") == "boss":
		enemy.scale = Vector2(1.5, 1.5)
	add_child(enemy)


func _build_boss_encounter() -> void:
	var boss_id := str(_info.get("boss", ""))
	if boss_id:
		var scene_path := "res://scenes/enemies/boss_%s.tscn" % boss_id
		var scene := _load_encounter_scene(scene_path)
		var boss: Node2D = scene.instantiate() as Node2D
		if boss == null:
			return
		boss.position = Vector2(1450, FLOOR_Y)
		boss.scale = Vector2(1.8, 1.8)
		add_child(boss)
	else:
		var dummy := DUMMY_SCENE.instantiate()
		dummy.position = Vector2(1450, FLOOR_Y)
		dummy.scale = Vector2(1.6, 1.6)
		dummy.health = 16.0
		add_child(dummy)


func _load_encounter_scene(scene_path: String) -> PackedScene:
	if not ResourceLoader.exists(scene_path, "PackedScene"):
		push_warning("Room: cena não encontrada (%s); usando Dummy." % scene_path)
		return DUMMY_SCENE
	var scene: PackedScene = ResourceLoader.load(scene_path, "PackedScene") as PackedScene
	if scene == null:
		push_warning("Room: cena inválida (%s); usando Dummy." % scene_path)
		return DUMMY_SCENE
	return scene


func _build_gate_encounter() -> void:
	var portal := ColorRect.new()
	portal.color = Color("b7b8ec")
	portal.size = Vector2(60, 200)
	portal.position = Vector2(WIDTH / 2 - 30, FLOOR_Y - 200)
	geometry.add_child(portal)
	var glow := ColorRect.new()
	glow.color = Color(1.0, 0.8, 1.0, 0.3)
	glow.size = Vector2(100, 240)
	glow.position = Vector2(WIDTH / 2 - 50, FLOOR_Y - 220)
	geometry.add_child(glow)
	if not WorldState.all_main_bosses_defeated():
		var lock_label := Label.new()
		lock_label.text = "O PORTÃO AINDA ESTÁ TRANCADO"
		lock_label.position = Vector2(WIDTH / 2 - 240, FLOOR_Y - 260)
		lock_label.size = Vector2(480, 40)
		lock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lock_label.add_theme_color_override("font_color", Color("b13e53"))
		lock_label.add_theme_color_override("font_outline_color", Color("1a1c2c"))
		lock_label.add_theme_constant_override("outline_size", 8)
		lock_label.add_theme_font_size_override("font_size", 28)
		geometry.add_child(lock_label)


# --------------------------------------------------------------------------- jogadores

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
	player.position = _spawn_point_for(peer_id)
	players.add_child(player)


## Ponto de spawn: salas crafted definem "spawn"; o padrão usa SPAWN_POINTS.
func _spawn_point_for(peer_id: int) -> Vector2:
	var crafted := WorldState.crafted_room(str(_info.get("id", "")))
	if crafted.has("spawn"):
		var s: Array = crafted.get("spawn")
		if s.size() >= 2:
			return Vector2(float(s[0]), float(s[1]))
	return SPAWN_POINTS[(peer_id - 1) % SPAWN_POINTS.size()]


func _on_server_disconnected() -> void:
	if not Network.is_online():
		return
	Network.leave()
	SceneLoader.change_to(GameManager.MAIN_MENU_SCENE)
