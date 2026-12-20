extends CanvasLayer
## Pausa (Esc): continuar, reiniciar a fase ou salvar e voltar ao menu.
## PROCESS_MODE_ALWAYS para funcionar com get_tree().paused = true.

@onready var root: Control = $Root
@onready var continue_button: Button = $Root/Center/VBox/ContinueButton


func _ready() -> void:
	root.visible = false
	root.theme = UiTheme.build()
	UiSound.attach(self)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause"):
		return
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
	continue_button.grab_focus()


func _close() -> void:
	root.visible = false
	get_tree().paused = false


func _on_continue_pressed() -> void:
	_close()


func _on_restart_pressed() -> void:
	_close()
	GameManager.save_progress()
	SceneLoader.restart()


func _on_save_quit_pressed() -> void:
	_close()
	GameManager.end_session()
	SceneLoader.change_to(GameManager.MAIN_MENU_SCENE)
