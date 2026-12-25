extends Control
## Sequência de abertura: tela preta com o título (1.5 s), depois os créditos
## (1.5 s) e então o menu principal. Qualquer tecla/clique pula a sequência.

const HOLD := 1.5

@onready var title: Label = $TitleCenter/Title
@onready var credits: Label = $CreditsCenter/Credits

var _done := false


func _ready() -> void:
	theme = UiTheme.build()
	GameManager.set_mouse_hidden(false)
	title.modulate.a = 0.0
	credits.modulate.a = 0.0
	# Música de abertura / menu (loopável).
	var music := load("res://assets/audio/music/menu_music.wav")
	if music:
		AudioManager.play_music(music, 0.6)
	_run()


func _unhandled_input(event: InputEvent) -> void:
	if _done:
		return
	if (event is InputEventKey or event is InputEventMouseButton) and event.pressed:
		_finish()


func _run() -> void:
	await get_tree().create_timer(0.2).timeout
	await _fade(title, 1.0, 0.35)
	await get_tree().create_timer(HOLD).timeout
	await _fade(title, 0.0, 0.25)
	await _fade(credits, 1.0, 0.35)
	await get_tree().create_timer(HOLD).timeout
	await _fade(credits, 0.0, 0.25)
	_finish()


func _fade(node: CanvasItem, target: float, time: float) -> void:
	var tween := create_tween()
	tween.tween_property(node, "modulate:a", target, time)
	await tween.finished


func _finish() -> void:
	if _done:
		return
	_done = true
	SceneLoader.change_to(GameManager.MAIN_MENU_SCENE, 0.5)
