extends Node
## ScreenShake — treme a câmera em acertos, parries e dano.
## Requer uma Camera2D alvo (definida em `target_camera` ou encontrada
## automaticamente no grupo "camera").
## Registrado como autoload "ScreenShake" em project.godot.

var _shake_timer := 0.0
var _shake_magnitude := 0.0
var target_camera: Camera2D


func _ready() -> void:
	if target_camera == null:
		target_camera = get_tree().get_first_node_in_group("camera") as Camera2D


func _process(delta: float) -> void:
	if _shake_timer > 0.0 and target_camera:
		_shake_timer = maxf(0.0, _shake_timer - delta)
		target_camera.offset = Vector2(
			randf_range(-_shake_magnitude, _shake_magnitude),
			randf_range(-_shake_magnitude, _shake_magnitude),
		)
		if _shake_timer <= 0.0:
			target_camera.offset = Vector2.ZERO


## Treme por `duration` segundos com intensidade `magnitude` (pixels).
func shake(duration: float, magnitude: float) -> void:
	_shake_timer = maxf(_shake_timer, duration)
	_shake_magnitude = maxf(_shake_magnitude, magnitude)
