class_name Chest
extends Area2D
## Baú: com o jogador por perto, aperte Interagir (E) para abrir.
## Ao abrir toca um som, faz uma animação simples e solta moedas.
##
## Visual: usa o frame inicial de assets/sprites/items/bau.png (palpite de
## 6 quadros em linha, 256x251 cada). A animação de abrir de verdade exige o
## layout dos frames — por enquanto é um "scale" curto.

const COIN_SCRIPT := preload("res://scripts/coin.gd")
const BAU_TEXTURE := preload("res://assets/sprites/items/bau.png")

@export var coins_to_spawn := 6

var _opened := false
var _player_near := false
var _sprite: Sprite2D
var chest_id := ""


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1  # detecta o corpo do jogador

	_sprite = Sprite2D.new()
	var atlas := AtlasTexture.new()
	atlas.atlas = BAU_TEXTURE
	atlas.region = Rect2(0, 0, 256, 251)  # frame 0 (baú fechado) — palpite
	_sprite.texture = atlas
	add_child(_sprite)

	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(150, 140)
	shape.shape = rect
	add_child(shape)

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _unhandled_input(event: InputEvent) -> void:
	if _opened or not _player_near:
		return
	if event.is_action_pressed("interact"):
		_open()


func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		_player_near = true


func _on_body_exited(body: Node2D) -> void:
	if body is Player:
		_player_near = false


func _open() -> void:
	_opened = true
	AudioManager.play_sfx("ui_confirm")
	var fx := get_tree().get_first_node_in_group("fx_particles")
	if fx != null:
		fx.burst(global_position, Color("ffcd75"), 12, 140.0, 0.8, 8.0)
	if chest_id != "":
		GameManager.mark_chest_opened_from_id(chest_id)

	# Solta moedas por cima do baú (coordenada do nível).
	var parent := get_parent()
	for _i in coins_to_spawn:
		var coin := COIN_SCRIPT.new()
		coin.position = global_position + Vector2(randf_range(-70.0, 70.0), randf_range(-120.0, -40.0))
		if parent != null:
			parent.add_child(coin)

	# Animação simples: "encolhe e abre".
	var t := create_tween()
	t.tween_property(_sprite, "scale", Vector2(1.15, 0.85), 0.08)
	t.tween_property(_sprite, "scale", Vector2.ONE, 0.12)
