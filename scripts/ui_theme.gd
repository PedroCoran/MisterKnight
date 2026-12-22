class_name UiTheme
extends RefCounted
## Tema visual compartilhado por menus e HUD (paleta em docs/04-arte-e-audio.md).
## Construído em código para não depender de arquivos .tres editados à mão:
##   root_control.theme = UiTheme.build()
##
## Fontes (assets/fonts, OFL — ver assets/CREDITS.md):
##   TITLE_FONT = Silkscreen Bold (títulos marcantes)
##   BODY_FONT  = Pixelify Sans (diálogos/opções)
## Labels marcantes usam a variação de tipo "TitleLabel".

const TITLE_FONT: Font = preload("res://assets/fonts/silkscreen_bold.ttf")
const BODY_FONT: Font = preload("res://assets/fonts/pixelify_sans.ttf")
const SLIDER_GRABBER: Texture2D = preload("res://assets/sprites/ui/slider_grabber.png")
const SLIDER_GRABBER_HIGHLIGHT: Texture2D = preload("res://assets/sprites/ui/slider_grabber_highlight.png")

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
	theme.default_font = BODY_FONT
	theme.default_font_size = 28

	# --- Variação de título (fonte de destaque)
	theme.set_type_variation("TitleLabel", "Label")
	theme.set_font("font", "TitleLabel", TITLE_FONT)
	theme.set_font_size("font_size", "TitleLabel", 64)
	theme.set_color("font_color", "TitleLabel", INK)

	# --- Botão: painel escuro, hover só clareia o fundo levemente
	theme.set_stylebox("normal", "Button", _button_box(Color(0.05, 0.06, 0.10, 0.55)))
	theme.set_stylebox("hover", "Button", _button_box(Color(0.12, 0.14, 0.21, 0.8)))
	theme.set_stylebox("pressed", "Button", _button_box(Color(0.16, 0.19, 0.28, 0.9)))
	theme.set_stylebox("focus", "Button", _button_box(Color(0.12, 0.14, 0.21, 0.8)))
	theme.set_stylebox("disabled", "Button", _button_box(Color(0.05, 0.06, 0.10, 0.25)))
	theme.set_color("font_color", "Button", INK)
	theme.set_color("font_hover_color", "Button", INK)
	theme.set_color("font_focus_color", "Button", INK)
	theme.set_color("font_pressed_color", "Button", WARM)
	theme.set_color("font_disabled_color", "Button", Color(INK_DIM, 0.35))
	theme.set_font_size("font_size", "Button", 38)

	# --- Rótulos
	theme.set_color("font_color", "Label", INK)

	# --- Slider de volume
	var track := StyleBoxFlat.new()
	track.bg_color = Color(SHADOW, 0.9)
	track.content_margin_top = 10
	track.content_margin_bottom = 10
	theme.set_stylebox("slider", "HSlider", track)
	var filled := StyleBoxFlat.new()
	filled.bg_color = WARM
	filled.content_margin_top = 10
	filled.content_margin_bottom = 10
	theme.set_stylebox("grabber_area", "HSlider", filled)
	theme.set_stylebox("grabber_area_highlight", "HSlider", filled)
	# bolinha do slider: maior (32 px) e azul
	theme.set_icon("grabber", "HSlider", SLIDER_GRABBER)
	theme.set_icon("grabber_highlight", "HSlider", SLIDER_GRABBER_HIGHLIGHT)
	theme.set_icon("grabber_disabled", "HSlider", SLIDER_GRABBER)

	# --- Campo de texto
	var field := StyleBoxFlat.new()
	field.bg_color = Color(0.05, 0.06, 0.10, 0.8)
	field.border_color = Color(MID, 0.6)
	field.set_border_width_all(2)
	field.set_corner_radius_all(4)
	field.content_margin_left = 16
	field.content_margin_right = 16
	field.content_margin_top = 10
	field.content_margin_bottom = 10
	theme.set_stylebox("normal", "LineEdit", field)
	theme.set_stylebox("focus", "LineEdit", field)
	theme.set_color("font_color", "LineEdit", INK)
	theme.set_color("font_placeholder_color", "LineEdit", Color(INK_DIM, 0.5))
	theme.set_font_size("font_size", "LineEdit", 30)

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


static func _button_box(bg: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.content_margin_left = 32
	box.content_margin_right = 32
	box.content_margin_top = 16
	box.content_margin_bottom = 16
	box.set_corner_radius_all(6)
	return box
