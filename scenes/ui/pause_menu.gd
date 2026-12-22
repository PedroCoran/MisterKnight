extends CanvasLayer
## Pausa (Esc): continuar, configurações, reiniciar a fase ou salvar e sair.
## PROCESS_MODE_ALWAYS para funcionar com get_tree().paused = true.

const SETTINGS_SCENE := preload("res://scenes/ui/settings_menu.tscn")

@onready var root: Control = $Root
@onready var continue_button: Button = $Root/Center/VBox/ContinueButton
@onready var restart_button: Button = $Root/Center/VBox/RestartButton

## Overlay de configurações aberto a partir da pausa (null quando fechado).
var _settings_overlay: Control


func _ready() -> void:
	root.visible = false
	root.theme = UiTheme.build()
	UiSound.attach(self)
	if Network.is_online():
		restart_button.visible = false  # reiniciar só faria efeito local


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause"):
		return
	if _settings_overlay != null:
		return  # as configurações cuidam do próprio Esc/Voltar
	if root.visible:
		_close()
	else:
		_open()
	get_viewport().set_input_as_handled()


func _open() -> void:
	var player := get_tree().get_first_node_in_group("player") as Player
	if player != null and not player.alive:
		return
	root.visible = true
	get_tree().paused = true
	GameManager.set_mouse_hidden(false)
	continue_button.grab_focus()


func _close() -> void:
	root.visible = false
	get_tree().paused = false
	GameManager.set_mouse_hidden(true)


func _on_continue_pressed() -> void:
	_close()


func _on_settings_pressed() -> void:
	if _settings_overlay != null:
		return
	_settings_overlay = SETTINGS_SCENE.instantiate()
	_settings_overlay.embedded = true
	_settings_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_settings_overlay)
	_settings_overlay.back_requested.connect(_on_settings_closed)
	root.visible = false


func _on_settings_closed() -> void:
	if _settings_overlay != null:
		_settings_overlay.queue_free()
		_settings_overlay = null
	if get_tree().paused and not root.visible:
		root.visible = true
		continue_button.grab_focus()


func _on_restart_pressed() -> void:
	_close()
	GameManager.save_progress()
	SceneLoader.restart()


func _on_save_quit_pressed() -> void:
	_close()
	GameManager.end_session()
	if Network.is_online():
		Network.leave()
	SceneLoader.change_to(GameManager.MAIN_MENU_SCENE)
