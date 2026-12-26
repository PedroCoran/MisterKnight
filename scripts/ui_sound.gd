class_name UiSound
extends RefCounted
## Som de hover dos botões de UI (assets/audio/ui_hover.wav).
## Uso: UiSound.attach(self) no _ready de qualquer tela com botões.
## O pool de SFX vem do AudioManager (autoload).

const HOVER := preload("res://assets/audio/ui_hover.wav")


static func attach(root: Node) -> void:
	for node in root.find_children("*", "Button", true, false):
		var button := node as Button
		if button == null or button.has_meta("_ui_sound"):
			continue
		button.set_meta("_ui_sound", true)
		button.mouse_entered.connect(func() -> void:
			if not button.disabled:
				AudioManager.play_stream(HOVER))
