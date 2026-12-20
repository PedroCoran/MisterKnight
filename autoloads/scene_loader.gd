extends Node
## SceneLoader — transição de cenas com fade (autoload).
## Funciona com a árvore pausada (menus abertos durante o jogo).

signal transition_started
signal transition_finished

var _layer: CanvasLayer
var _fade: ColorRect
var _busy := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	_layer = CanvasLayer.new()
	_layer.layer = 100
	add_child(_layer)

	_fade = ColorRect.new()
	_fade.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_fade)


func change_to(path: String, fade_time: float = 0.25) -> void:
	if _busy:
		return
	_busy = true
	transition_started.emit()

	var tween := create_tween()
	tween.tween_property(_fade, "color:a", 1.0, fade_time)
	await tween.finished

	get_tree().change_scene_to_file(path)

	tween = create_tween()
	tween.tween_property(_fade, "color:a", 0.0, fade_time)
	await tween.finished

	_busy = false
	transition_finished.emit()


func restart(fade_time: float = 0.25) -> void:
	if _busy:
		return
	_busy = true
	transition_started.emit()

	var tween := create_tween()
	tween.tween_property(_fade, "color:a", 1.0, fade_time)
	await tween.finished

	get_tree().reload_current_scene()

	tween = create_tween()
	tween.tween_property(_fade, "color:a", 0.0, fade_time)
	await tween.finished

	_busy = false
	transition_finished.emit()
