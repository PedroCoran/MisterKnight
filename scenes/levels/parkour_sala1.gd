extends Node2D
## Sala 1 — início do parkour (lado DIREITO da fase).
## O jogador nasce à direita; uma parede sólida bloqueia o avanço para a
## direita. Há uma plataforma elevada (atravessável por baixo) para o parkour
## e uma saída à esquerda que troca para a Sala 2.
##
## Geometria construída em código (ver _build_*). Plataformas sólidas por
## enquanto; a passagem "por baixo" é a plataforma elevada (dá pra passar
## embaixo dela andando).

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const SALA2_SCENE := "res://scenes/levels/parkour_sala2.tscn"
const PLATFORM_TEXTURE := preload("res://assets/tilesets/platform.png")

const FLOOR_Y := 1008.0
const WIDTH := 1920.0
const HEIGHT := 1080.0
## Spawn do jogador (lado direito da sala).
const SPAWN := Vector2(1560.0, FLOOR_Y)

@onready var players: Node2D = $Players

var _geometry: Node2D


func _ready() -> void:
	_geometry = Node2D.new()
	_geometry.name = "Geometry"
	add_child(_geometry)

	_build_floor()
	_build_walls()
	_build_platforms()
	_build_exit()
	_spawn_player()

	# Música de fundo (fade in). force=true garante a entrada mesmo dentro do
	# cooldown de troca de música (vindo do menu).
	var music := load("res://assets/audio/music/gravacao.mp3")
	if music:
		AudioManager.play_music(music, 0.5, 1.5, true)


func _spawn_player() -> void:
	var p := PLAYER_SCENE.instantiate()
	p.name = "Player"
	p.position = SPAWN
	players.add_child(p)


# ---------------------------------------------------------------- geometria

func _build_floor() -> void:
	# Chão contínuo.
	_solid(Vector2(WIDTH / 2.0, FLOOR_Y + 36.0), Vector2(WIDTH, 72.0), true)


func _build_walls() -> void:
	# Parede à direita: bloqueia o avanço (limite atrás do jogador).
	_solid(Vector2(WIDTH - 12.0, HEIGHT / 2.0), Vector2(24.0, HEIGHT), false)
	# Parede à esquerda fecha o limite, mas deixa a boca da saída no chão.
	_solid(Vector2(12.0, (FLOOR_Y - 260.0) / 2.0), Vector2(24.0, FLOOR_Y - 260.0), false)


func _build_platforms() -> void:
	# Plataforma elevada atravessável (passa embaixo andando / pula em cima).
	_platform(Vector2(1180.0, 830.0), 460.0)
	# Degrau de cenário antes da saída (canto inferior esquerdo).
	_solid(Vector2(150.0, FLOOR_Y - 40.0), Vector2(220.0, 80.0), true)


func _build_exit() -> void:
	# Área de saída na borda esquerda: entrar aqui troca para a Sala 2.
	var area := Area2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(60, 240)
	shape.shape = rect
	area.add_child(shape)
	area.position = Vector2(30, FLOOR_Y - 120)
	area.body_entered.connect(_on_exit_entered)
	_geometry.add_child(area)


func _on_exit_entered(body: Node2D) -> void:
	if body is Player:
		SceneLoader.change_to(SALA2_SCENE, 0.3)


# ---------------------------------------------------------------- helpers

func _platform(center: Vector2, width: float, thickness: float = 40.0) -> void:
	var body := StaticBody2D.new()
	body.position = center
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width, thickness)
	shape.shape = rect
	body.add_child(shape)
	var vis := TextureRect.new()
	vis.texture = PLATFORM_TEXTURE
	vis.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vis.stretch_mode = TextureRect.STRETCH_TILE
	vis.size = Vector2(width, thickness)
	vis.position = Vector2(-width / 2.0, -thickness / 2.0)
	body.add_child(vis)
	_geometry.add_child(body)


func _solid(center: Vector2, size: Vector2, visual: bool) -> void:
	var body := StaticBody2D.new()
	body.position = center
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	body.add_child(shape)
	if visual:
		var vis := TextureRect.new()
		vis.texture = PLATFORM_TEXTURE
		vis.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		vis.stretch_mode = TextureRect.STRETCH_TILE
		vis.size = size
		vis.position = -size / 2.0
		body.add_child(vis)
	_geometry.add_child(body)
