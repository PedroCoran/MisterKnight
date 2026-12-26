extends Node2D
## Sala 2 — progressão e recompensa (lado ESQUERDO da fase).
## O jogador entra pela direita (vindos da Sala 1). Área aberta com chão
## contínuo e parede no fim à esquerda. Três plataformas em escada (direita
## alta -> esquerda baixa), dois inimigos no chão e um baú no canto esquerdo.
##
## Plataformas sólidas por enquanto (one-way de verdade fica pra refinar).

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const GRUNT_SCENE := preload("res://scenes/enemies/grunt.tscn")
const CHEST_SCRIPT := preload("res://scripts/chest.gd")
const PLATFORM_TEXTURE := preload("res://assets/tilesets/platform.png")

const FLOOR_Y := 1008.0
const WIDTH := 1920.0
const HEIGHT := 1080.0
## Entrada: o jogador chega pela direita (a Sala 1 fica à direita desta).
const SPAWN := Vector2(1700.0, FLOOR_Y)

@onready var players: Node2D = $Players

var _geometry: Node2D


func _ready() -> void:
	_geometry = Node2D.new()
	_geometry.name = "Geometry"
	add_child(_geometry)

	_build_floor()
	_build_walls()
	_build_platforms()
	_build_enemies()
	_build_chest()
	_spawn_player()

	# Música de fundo: mesma faixa da Sala 1, então continua sem reiniciar
	# (o play_music ignora quando já está tocando o mesmo stream).
	var music := load("res://assets/audio/music/gravacao.mp3")
	if music:
		AudioManager.play_music(music, 0.5, 1.5)


func _spawn_player() -> void:
	var p := PLAYER_SCENE.instantiate()
	p.name = "Player"
	p.position = SPAWN
	players.add_child(p)


# ---------------------------------------------------------------- geometria

func _build_floor() -> void:
	_solid(Vector2(WIDTH / 2.0, FLOOR_Y + 36.0), Vector2(WIDTH, 72.0), true)


func _build_walls() -> void:
	# Parede à direita (atrás de quem entrou) e à esquerda (fim da fase).
	_solid(Vector2(WIDTH - 12.0, HEIGHT / 2.0), Vector2(24.0, HEIGHT), false)
	_solid(Vector2(12.0, HEIGHT / 2.0), Vector2(24.0, HEIGHT), false)


func _build_platforms() -> void:
	# Escada descendente da direita para a esquerda.
	_platform(Vector2(1380.0, 700.0), 520.0)   # alta e longa (topo direito)
	_platform(Vector2(900.0, 820.0), 380.0)    # média (centro)
	_platform(Vector2(430.0, 920.0), 260.0)    # curta (esquerda, perto do chão)


func _build_enemies() -> void:
	# Inimigo 1: piso central/direito, sob o vão entre plataformas.
	_add_grunt(Vector2(1120.0, FLOOR_Y))
	# Inimigo 2: piso, logo abaixo da plataforma one-way curta.
	_add_grunt(Vector2(430.0, FLOOR_Y))


func _add_grunt(pos: Vector2) -> void:
	var g := GRUNT_SCENE.instantiate()
	g.position = pos
	_geometry.add_child(g)


func _build_chest() -> void:
	var chest := CHEST_SCRIPT.new()
	chest.position = Vector2(170.0, FLOOR_Y - 70.0)
	chest.scale = Vector2(0.6, 0.6)
	_geometry.add_child(chest)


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
