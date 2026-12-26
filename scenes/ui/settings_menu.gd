extends Control
## Configurações em categorias: Gráficos, Áudio e Controles.
## Aplica em tempo real e persiste em user://settings.cfg via GameManager
## (com debounce para não escrever o arquivo a cada pixel do slider).
## Quando `embedded = true` (aberto pela pausa), o Voltar emite back_requested
## em vez de trocar de cena.

signal back_requested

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
@onready var fullscreen_toggle: Button = $Center/Panel/VBox/Pages/GraphicsPage/FullscreenRow/Toggle
@onready var vsync_toggle: Button = $Center/Panel/VBox/Pages/GraphicsPage/VSyncRow/Toggle
@onready var master_slider: HSlider = $Center/Panel/VBox/Pages/AudioPage/MasterRow/Slider
@onready var music_slider: HSlider = $Center/Panel/VBox/Pages/AudioPage/MusicRow/Slider
@onready var sfx_slider: HSlider = $Center/Panel/VBox/Pages/AudioPage/SfxRow/Slider
@onready var master_value_label: Label = $Center/Panel/VBox/Pages/AudioPage/MasterRow/ValueLabel
@onready var music_value_label: Label = $Center/Panel/VBox/Pages/AudioPage/MusicRow/ValueLabel
@onready var sfx_value_label: Label = $Center/Panel/VBox/Pages/AudioPage/SfxRow/ValueLabel
@onready var controls_grid: GridContainer = $Center/Panel/VBox/Pages/ControlsPage/ControlsGrid
@onready var reset_bindings_button: Button = $Center/Panel/VBox/BottomRow/ResetButton
@onready var back_button: Button = $Center/Panel/VBox/BottomRow/BackButton
@onready var save_timer: Timer = $SaveTimer

var _initializing := true
var _binding_rows: Dictionary = {}
var _capturing_action: StringName = &""
var _capturing_button: Button

## Quando true, "Voltar" volta para a pausa em vez do menu principal.
var embedded := false


func _ready() -> void:
	theme = UiTheme.build()
	GameManager.set_mouse_hidden(false)
	_setup_tabs()
	_setup_values()
	_fill_controls()

	master_slider.value_changed.connect(_on_master_changed)
	music_slider.value_changed.connect(_on_music_changed)
	sfx_slider.value_changed.connect(_on_sfx_changed)
	fullscreen_toggle.toggled.connect(_on_fullscreen_toggled)
	vsync_toggle.toggled.connect(_on_vsync_toggled)
	reset_bindings_button.pressed.connect(_on_reset_bindings_pressed)
	save_timer.timeout.connect(_on_save_timer_timeout)
	_initializing = false

	UiSound.attach(self)
	back_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _capturing_action == &"":
		get_viewport().set_input_as_handled()
		_on_back_pressed()


# ---------------------------------------------------------------- categorias

func _setup_tabs() -> void:
	for i in tabs.size():
		tabs[i].pressed.connect(_show_page.bind(i))
	_show_page(0)


func _show_page(index: int) -> void:
	for i in pages.size():
		pages[i].visible = i == index
	reset_bindings_button.visible = index == 2  # só na aba Controles


func _setup_values() -> void:
	master_slider.value = GameManager.settings["master"]
	music_slider.value = GameManager.settings["music"]
	sfx_slider.value = GameManager.settings["sfx"]
	fullscreen_toggle.button_pressed = GameManager.settings["fullscreen"]
	vsync_toggle.button_pressed = GameManager.settings["vsync"]
	_update_toggle_text(fullscreen_toggle)
	_update_toggle_text(vsync_toggle)
	_update_volume_label(master_value_label, master_slider.value)
	_update_volume_label(music_value_label, music_slider.value)
	_update_volume_label(sfx_value_label, sfx_slider.value)


## Atualiza o rótulo "X%" ao lado de um slider de volume.
func _update_volume_label(label: Label, value: float) -> void:
	label.text = "%d%%" % roundi(value)


func _update_toggle_text(button: Button) -> void:
	button.text = "Ativado" if button.button_pressed else "Desativado"


func _fill_controls() -> void:
	for action in GameManager.REBINDABLE_ACTIONS:
		var name_label := Label.new()
		name_label.text = ACTION_NAMES.get(action, action)
		name_label.add_theme_font_size_override("font_size", 28)
		var key_button := Button.new()
		key_button.custom_minimum_size = Vector2(360, 52)
		key_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		key_button.add_theme_font_size_override("font_size", 26)
		key_button.pressed.connect(_start_capture.bind(action, key_button))
		controls_grid.add_child(name_label)
		controls_grid.add_child(key_button)
		_binding_rows[action] = key_button
	_refresh_binding_buttons()


func _refresh_binding_buttons() -> void:
	for action in _binding_rows:
		_binding_rows[action].text = GameManager.action_binding_text(action)


func _start_capture(action: StringName, button: Button) -> void:
	_capturing_action = action
	_capturing_button = button
	button.text = "Pressione uma tecla ou botão..."


func _input(event: InputEvent) -> void:
	if _capturing_action == &"":
		return
	if event is InputEventKey:
		if not event.pressed or event.echo:
			return
		if event.physical_keycode == KEY_ESCAPE:
			_cancel_capture()
		else:
			_apply_capture(event)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		_apply_capture(event)
		get_viewport().set_input_as_handled()


func _apply_capture(event: InputEvent) -> void:
	GameManager.rebind_action(_capturing_action, event)
	_capturing_action = &""
	_capturing_button = null
	_refresh_binding_buttons()


func _cancel_capture() -> void:
	_capturing_action = &""
	_capturing_button = null
	_refresh_binding_buttons()


func _on_reset_bindings_pressed() -> void:
	GameManager.reset_input_bindings()
	_refresh_binding_buttons()


# ---------------------------------------------------------------- valores

func _on_master_changed(value: float) -> void:
	_update_volume_label(master_value_label, value)
	if _initializing:
		return
	GameManager.settings["master"] = value
	_apply_and_queue_save()


func _on_music_changed(value: float) -> void:
	_update_volume_label(music_value_label, value)
	if _initializing:
		return
	GameManager.settings["music"] = value
	_apply_and_queue_save()


func _on_sfx_changed(value: float) -> void:
	_update_volume_label(sfx_value_label, value)
	if _initializing:
		return
	GameManager.settings["sfx"] = value
	_apply_and_queue_save()


func _on_fullscreen_toggled(pressed: bool) -> void:
	if _initializing:
		return
	GameManager.settings["fullscreen"] = pressed
	_update_toggle_text(fullscreen_toggle)
	_apply_and_queue_save()


func _on_vsync_toggled(pressed: bool) -> void:
	if _initializing:
		return
	GameManager.settings["vsync"] = pressed
	_update_toggle_text(vsync_toggle)
	_apply_and_queue_save()


func _apply_and_queue_save() -> void:
	GameManager.apply_settings()
	save_timer.start()


func _on_save_timer_timeout() -> void:
	GameManager.save_settings()


func _on_back_pressed() -> void:
	GameManager.save_settings()
	if embedded:
		back_requested.emit()
	else:
		SceneLoader.change_to(GameManager.MAIN_MENU_SCENE, 0.3)
