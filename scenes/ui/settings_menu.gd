extends Control
## Configurações: volumes (Master/Música/SFX) e tela cheia.
## Aplica em tempo real e persiste em user://settings.cfg via GameManager
## (com debounce para não escrever o arquivo a cada pixel do slider).

@onready var master_slider: HSlider = $Center/Panel/VBox/MasterRow/Slider
@onready var music_slider: HSlider = $Center/Panel/VBox/MusicRow/Slider
@onready var sfx_slider: HSlider = $Center/Panel/VBox/SfxRow/Slider
@onready var fullscreen_check: CheckButton = $Center/Panel/VBox/FullscreenRow/Toggle
@onready var back_button: Button = $Center/Panel/VBox/BackButton
@onready var save_timer: Timer = $SaveTimer

var _initializing := true


func _ready() -> void:
	theme = UiTheme.build()
	master_slider.value = GameManager.settings["master"]
	music_slider.value = GameManager.settings["music"]
	sfx_slider.value = GameManager.settings["sfx"]
	fullscreen_check.button_pressed = GameManager.settings["fullscreen"]
	_initializing = false

	master_slider.value_changed.connect(_on_master_changed)
	music_slider.value_changed.connect(_on_music_changed)
	sfx_slider.value_changed.connect(_on_sfx_changed)
	fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	save_timer.timeout.connect(_on_save_timer_timeout)

	back_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()


func _on_master_changed(value: float) -> void:
	if _initializing:
		return
	GameManager.settings["master"] = value
	_apply_and_queue_save()


func _on_music_changed(value: float) -> void:
	if _initializing:
		return
	GameManager.settings["music"] = value
	_apply_and_queue_save()


func _on_sfx_changed(value: float) -> void:
	if _initializing:
		return
	GameManager.settings["sfx"] = value
	_apply_and_queue_save()


func _on_fullscreen_toggled(pressed: bool) -> void:
	if _initializing:
		return
	GameManager.settings["fullscreen"] = pressed
	_apply_and_queue_save()


func _apply_and_queue_save() -> void:
	GameManager.apply_settings()
	save_timer.start()


func _on_save_timer_timeout() -> void:
	GameManager.save_settings()


func _on_back_pressed() -> void:
	GameManager.save_settings()
	SceneLoader.change_to(GameManager.MAIN_MENU_SCENE, 0.3)
