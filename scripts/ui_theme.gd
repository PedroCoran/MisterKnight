class_name UiTheme
extends RefCounted
## Tema visual compartilhado por menus e HUD (paleta em docs/04-arte-e-audio.md).
## Construído em código para não depender de arquivos .tres editados à mão:
##   root_control.theme = UiTheme.build()

const BG := Color("1a1c2c")
const INK := Color("f4f4f4")
const INK_DIM := Color("94b0c2")
const WARM := Color("ffcd75")
const DANGER := Color("b13e53")
const MID := Color("566c86")
const SHADOW := Color("333c57")

static var _cached: Theme


static func build() -> Theme:
	if _cached != null:
		return _cached

	var theme := Theme.new()
	theme.default_font_size = 28

	# --- Botão: painel escuro com barra de destaque à esquerda no hover/focus
	theme.set_stylebox("normal", "Button", _button_box(Color(0.05, 0.06, 0.10, 0.55), Color(0, 0, 0, 0)))
	theme.set_stylebox("hover", "Button", _button_box(Color(0.10, 0.12, 0.19, 0.9), WARM))
	theme.set_stylebox("pressed", "Button", _button_box(Color(0.14, 0.16, 0.25, 0.95), WARM))
	theme.set_stylebox("focus", "Button", _button_box(Color(0.10, 0.12, 0.19, 0.9), WARM))
	theme.set_stylebox("disabled", "Button", _button_box(Color(0.05, 0.06, 0.10, 0.25), Color(0, 0, 0, 0)))
	theme.set_color("font_color", "Button", INK)
	theme.set_color("font_hover_color", "Button", WARM)
	theme.set_color("font_focus_color", "Button", WARM)
	theme.set_color("font_pressed_color", "Button", WARM)
	theme.set_color("font_disabled_color", "Button", Color(INK_DIM, 0.35))
	theme.set_font_size("font_size", "Button", 38)

	# --- Rótulos
	theme.set_color("font_color", "Label", INK)

	# --- Slider de volume
	var track := StyleBoxFlat.new()
	track.bg_color = Color(SHADOW, 0.9)
	track.content_margin_top = 6
	track.content_margin_bottom = 6
	theme.set_stylebox("slider", "HSlider", track)
	var filled := StyleBoxFlat.new()
	filled.bg_color = WARM
	filled.content_margin_top = 6
	filled.content_margin_bottom = 6
	theme.set_stylebox("grabber_area", "HSlider", filled)
	theme.set_stylebox("grabber_area_highlight", "HSlider", filled)

	# --- Cartões / painéis
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0.06, 0.07, 0.11, 0.72)
	panel.border_color = Color(MID, 0.5)
	panel.set_border_width_all(2)
	panel.set_corner_radius_all(3)
	panel.set_content_margin_all(24)
	theme.set_stylebox("panel", "PanelContainer", panel)

	_cached = theme
	return theme


static func _button_box(bg: Color, accent: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = accent
	box.border_width_left = 6
	box.content_margin_left = 42
	box.content_margin_right = 32
	box.content_margin_top = 16
	box.content_margin_bottom = 16
	box.set_corner_radius_all(2)
	return box
