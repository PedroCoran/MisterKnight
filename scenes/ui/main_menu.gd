extends Control
## Menu principal: logo, fundo procedural e as opções do jogo.
## "Continuar" só fica ativo se existir algum save.

const PARKOUR_SCENE := "res://scenes/levels/parkour_sala1.tscn"

@onready var logo_box: VBoxContainer = $LogoBox
@onready var menu_box: VBoxContainer = $MenuBox
@onready var continue_button: Button = $MenuBox/ContinueButton
@onready var new_game_button: Button = $MenuBox/NewGameButton


func _ready() -> void:
	theme = UiTheme.build()
	GameManager.set_mouse_hidden(false)
	continue_button.disabled = not GameManager.has_any_save()
	new_game_button.grab_focus()
	UiSound.attach(self)
	_intro()


func _intro() -> void:
	var target_y := logo_box.position.y
	logo_box.modulate.a = 0.0
	logo_box.position.y -= 26.0
	var logo_tween := create_tween().set_parallel()
	logo_tween.tween_property(logo_box, "modulate:a", 1.0, 0.7)
	logo_tween.tween_property(logo_box, "position:y", target_y, 0.7)

	var delay := 0.12
	for child in menu_box.get_children():
		if child is Button:
			child.modulate.a = 0.0
			var tween := create_tween()
			tween.tween_interval(delay)
			tween.tween_property(child, "modulate:a", 1.0, 0.3)
			delay += 0.07


func _on_new_game_pressed() -> void:
	GameManager.save_select_mode = "new"
	SceneLoader.change_to(GameManager.SAVE_SELECT_SCENE, 0.3)


func _on_parkour_pressed() -> void:
	SceneLoader.change_to(PARKOUR_SCENE, 0.3)


func _on_multiplayer_pressed() -> void:
	SceneLoader.change_to(GameManager.MULTIPLAYER_MENU_SCENE, 0.3)


func _on_continue_pressed() -> void:
	GameManager.continue_game()


func _on_select_game_pressed() -> void:
	GameManager.save_select_mode = "load"
	SceneLoader.change_to(GameManager.SAVE_SELECT_SCENE, 0.3)


func _on_settings_pressed() -> void:
	SceneLoader.change_to(GameManager.SETTINGS_SCENE, 0.3)


func _on_quit_pressed() -> void:
	GameManager.quit_game()
