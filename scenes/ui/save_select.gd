extends Control
## Tela de saves: 3 slots. Modo "new" (Novo Jogo) ou "load" (Selecionar Jogo).
## Slot ocupado pede confirmação antes de sobrescrever ou apagar.

@onready var slots_box: HBoxContainer = $Margin/VBox/Slots
@onready var title_label: Label = $Margin/VBox/Header/Title
@onready var hint_label: Label = $Margin/VBox/Hint
@onready var back_button: Button = $Margin/VBox/Header/BackButton

var _mode := "new"
var _cards: Array[Dictionary] = []
var _confirm: ConfirmationDialog
var _pending: Callable


func _ready() -> void:
	theme = UiTheme.build()
	GameManager.set_mouse_hidden(false)
	_mode = GameManager.save_select_mode
	title_label.text = "NOVO JOGO" if _mode == "new" else "SELECIONAR JOGO"
	hint_label.text = "Escolha um slot para começar uma nova jornada." if _mode == "new" else "Escolha um save para continuar."
	_build_cards()
	_refresh_cards()
	UiSound.attach(self)
	back_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not (_confirm != null and _confirm.visible):
		_on_back_pressed()


func _on_back_pressed() -> void:
	SceneLoader.change_to(GameManager.MAIN_MENU_SCENE, 0.3)


# ---------------------------------------------------------------- cards

func _build_cards() -> void:
	for slot in range(1, GameManager.MAX_SLOTS + 1):
		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(0, 430)
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL

		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 14)
		panel.add_child(vbox)

		var slot_title := Label.new()
		slot_title.text = "SLOT %d" % slot
		slot_title.theme_type_variation = "TitleLabel"
		slot_title.add_theme_font_size_override("font_size", 40)
		slot_title.add_theme_color_override("font_color", UiTheme.WARM)
		vbox.add_child(slot_title)

		var info := Label.new()
		info.add_theme_font_size_override("font_size", 24)
		info.add_theme_color_override("font_color", UiTheme.INK_DIM)
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.custom_minimum_size = Vector2(0, 110)
		vbox.add_child(info)

		var spacer := Control.new()
		spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vbox.add_child(spacer)

		var play := Button.new()
		play.custom_minimum_size = Vector2(0, 64)
		play.alignment = HORIZONTAL_ALIGNMENT_CENTER
		play.pressed.connect(_on_play_pressed.bind(slot))
		vbox.add_child(play)

		var erase := Button.new()
		erase.custom_minimum_size = Vector2(0, 54)
		erase.alignment = HORIZONTAL_ALIGNMENT_CENTER
		erase.text = "Apagar"
		erase.add_theme_font_size_override("font_size", 28)
		erase.pressed.connect(_on_erase_pressed.bind(slot))
		vbox.add_child(erase)

		slots_box.add_child(panel)
		_cards.append({"info": info, "play": play, "erase": erase})


func _refresh_cards() -> void:
	for i in _cards.size():
		var slot := i + 1
		var card := _cards[i]
		var occupied := GameManager.slot_exists(slot)
		card.info.text = GameManager.slot_summary(slot) if occupied else "Vazio"
		if _mode == "new":
			card.play.text = "Sobrescrever" if occupied else "Começar"
		else:
			card.play.text = "Carregar"
		card.play.disabled = _mode == "load" and not occupied
		card.erase.visible = occupied


func _on_play_pressed(slot: int) -> void:
	if _mode == "new":
		if GameManager.slot_exists(slot):
			_confirm_action("Sobrescrever o save do slot %d?" % slot, func() -> void:
				GameManager.start_new_game(slot))
		else:
			GameManager.start_new_game(slot)
	elif GameManager.slot_exists(slot):
		GameManager.play_slot(slot)


func _on_erase_pressed(slot: int) -> void:
	_confirm_action("Apagar o save do slot %d? Isso não pode ser desfeito." % slot, func() -> void:
		GameManager.delete_slot(slot)
		_refresh_cards())


func _confirm_action(text: String, action: Callable) -> void:
	if _confirm == null:
		_confirm = ConfirmationDialog.new()
		_confirm.title = "Confirmar"
		_confirm.ok_button_text = "Sim"
		_confirm.cancel_button_text = "Cancelar"
		_confirm.theme = UiTheme.build()
		_confirm.confirmed.connect(func() -> void:
			if _pending.is_valid():
				_pending.call())
		add_child(_confirm)
	_pending = action
	_confirm.dialog_text = text
	_confirm.popup_centered(Vector2i(560, 200))
