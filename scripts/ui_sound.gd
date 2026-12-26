class_name UiSound
extends RefCounted

## Áudio dos botões de UI.
##
## - Hover: MP3 suave ao passar o mouse.
## - Clique: `ui_click.wav` (round robin entre ui_click_01/ui_click_02) ao pressionar.
##
## Uso: UiSound.attach(self) no _ready de qualquer tela com botões.
## O pool de SFX vem do AudioManager (autoload).

const HOVER := preload("res://assets/audio/sfx/litupsubway-ui-close-sfx-513359.mp3")

## Tipo de SFX tocado ao clicar em qualquer botão (2 variantes via round robin).
const CLICK_SFX := "ui_click"

## Volume dos SFX de UI (0.0 a 1.0). Reduzido para não ficar alto.
const HOVER_VOLUME := 0.2
const CLICK_VOLUME := 0.25


static func attach(root: Node) -> void:
	for node in root.find_children("*", "Button", true, false):
		var button := node as Button
		if button == null or button.has_meta("_ui_sound"):
			continue
		button.set_meta("_ui_sound", true)

		# Hover: som suave ao entrar com o mouse.
		button.mouse_entered.connect(func() -> void:
			if not button.disabled:
				AudioManager.play_stream(HOVER, HOVER_VOLUME))

		# Clique: som de confirmação ao pressionar.
		button.pressed.connect(func() -> void:
			if not button.disabled:
				AudioManager.play_sfx(CLICK_SFX, -1, CLICK_VOLUME))

		# Botões de alternância (toggle_mode): toca só ao ativar,
		# para não dobrar o som ao desativar.
		if button.toggle_mode:
			button.toggled.connect(func(pressed: bool) -> void:
				if pressed and not button.disabled:
					AudioManager.play_sfx(CLICK_SFX, -1, CLICK_VOLUME))
