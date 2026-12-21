class_name ParallaxScenery
extends TextureRect
## Parallax sutil do fundo do mapa guiado pela posição do jogador.
## A fase 0 é uma tela só (sem câmera rolando), então o fundo desliza
## proporcionalmente ao movimento do jogador em vez de seguir uma câmera.
## O TextureRect é maior que a viewport para o deslocamento nunca mostrar borda.

const SHIFT := Vector2(48, 24)  # deslocamento máximo em pixels

var _origin := Vector2.ZERO
var _player: Node2D


func _ready() -> void:
	_origin = position
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	call_deferred("_find_player")


func _find_player() -> void:
	_player = get_tree().get_first_node_in_group("player") as Node2D


func _process(_delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		_find_player()
		if _player == null:
			return
	var view := get_viewport_rect().size
	# -0.5..0.5 conforme o jogador cruza a tela
	var t := Vector2(
		_player.global_position.x / view.x - 0.5,
		_player.global_position.y / view.y - 0.5,
	)
	position = _origin - t * SHIFT
