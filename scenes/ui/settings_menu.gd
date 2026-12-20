extends Control
## Configurações em categorias: Gráficos, Áudio e Controles.
## Aplica em tempo real e persiste em user://settings.cfg via GameManager
## (com debounce para não escrever o arquivo a cada pixel do slider).

const ACTION_NAMES := {
	"move_left": "Mover à esquerda",
	"move_right": "Mover à direita",
	"jump": "Pular",
	"dash": "Dash",
	"attack": "Atacar",
	"parry": "Parry",
	"interact": "Interagir",
	"pause": "Pausa",
}

@onready var tabs: Array[Button] = [
	$Center/Panel/VBox/Tabs/GraphicsTab,
	$Center/Panel/VBox/Tabs/AudioTab,
	$Center/Panel/VBox/Tabs/ControlsTab,
]
@onready var pages: Array[Control] = [
	$Center/Panel/VBox/Pages/GraphicsPage,
	$Center/Panel/VBox/Pages/AudioPage,
	$Center/Panel/VBox/Pages/ControlsPage,
]
@onready var fullscreen_toggle: CheckButton = $Center/Panel/VBox/Pages/GraphicsPage/FullscreenRow/Toggle
@onready var vsync_toggle: CheckButton = $Center/Panel/VBox/Pages/GraphicsPage/VSyncRow/Toggle
@onready var master_slider: HSlider = $Center/Panel/VBox/Pages/AudioPage/MasterRow/Slider
@onready var music_slider: HSlider = $Center/Panel/VBox/Pages/AudioPage/MusicRow/Slider
@onready var sfx_slider: HSlider = $Center/Panel/VBox/Pages/AudioPage/SfxRow/Slider
@onready var controls_grid: GridContainer = $Center/Panel/VBox/Pages/ControlsPage/ControlsGrid
@onready var back_button: Button = $Center/Panel/VBox/BackButton
@onready var save_timer: Timer = $SaveTimer

var _initializing := true


func _ready() -> void:
	theme = UiTheme.build()
	_setup_tabs()
	_setup_values()
	_fill_controls()

	master_slider.value_changed.connect(_on_master_changed)
	music_slider.value_changed.connect(_on_music_changed)
	sfx_slider.value_changed.connect(_on_sfx_changed)
	fullscreen_toggle.toggled.connect(_on_fullscreen_toggled)
	vsync_toggle.toggled.connect(_on_vsync_toggled)
	save_timer.timeout.connect(_on_save_timer_timeout)
	_initializing = false

	UiSound.attach(self)
	back_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()


# ---------------------------------------------------------------- categorias

func _setup_tabs() -> void:
	for i in tabs.size():
		tabs[i].pressed.connect(_show_page.bind(i))
	_show_page(0)


func _show_page(index: int) -> void:
	for i in pages.size():
		pages[i].visible = i == index


func _setup_values() -> void:
	master_slider.value = GameManager.settings["master"]
	music_slider.value = GameManager.settings["music"]
	sfx_slider.value = GameManager.settings["sfx"]
	fullscreen_toggle.button_pressed = GameManager.settings["fullscreen"]
	vsync_toggle.button_pressed = GameManager.settings["vsync"]


func _fill_controls() -> void:
	for action in ACTION_NAMES:
		var name_label := Label.new()
		name_label.text = ACTION_NAMES[action]
		name_label.add_theme_font_size_override("font_size", 28)
		var key_label := Label.new()
		key_label.text = _keys_text(action)
		key_label.add_theme_font_size_override("font_size", 28)
		key_label.add_theme_color_override("font_color", UiTheme.WARM)
		key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		key_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		controls_grid.add_child(name_label)
		controls_grid.add_child(key_label)


func _keys_text(action: String) -> String:
	var parts := PackedStringArray()
	for event in InputMap.action_get_events(action):
		parts.append(event.as_text())
	return " / ".join(parts)


# ---------------------------------------------------------------- valores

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


func _on_vsync_toggled(pressed: bool) -> void:
	if _initializing:
		return
	GameManager.settings["vsync"] = pressed
	_apply_and_queue_save()


func _apply_and_queue_save() -> void:
	GameManager.apply_settings()
	save_timer.start()


func _on_save_timer_timeout() -> void:
	GameManager.save_settings()


func _on_back_pressed() -> void:
	GameManager.save_settings()
	SceneLoader.change_to(GameManager.MAIN_MENU_SCENE, 0.3)
