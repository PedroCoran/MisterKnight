class_name RoomProp
extends Node2D
## Props procedurais para salas crafted (data/crafted_rooms.json).
## A arte é desenhada em tempo real (_draw) com a paleta do jogo — sinos,
## cristais, lâmpadas e fontes dão identidade visual a cada zona sem sprites.
## O position é a base do prop (sino = ponto de suspensão; crystal/lamp/
## fountain = apoio no chão/plataforma).

const BELL_BODY := Color("cd8c52")
const BELL_RIM := Color("ffcd75")
const CRYSTAL_MAIN := Color("73eff7")
const CRYSTAL_DARK := Color("41a6f6")
const LAMP_GLOW := Color("ffcd75")
const STONE := Color("566c86")
const STONE_DARK := Color("333c57")
const INK := Color("1a1c2c")
const ROPE := Color("6e5a40")

@export var prop_type := "crystal"
@export var prop_scale := 1.0
@export var accent := Color("73eff7")

var _time := 0.0


func _ready() -> void:
	z_index = -1
	set_process(true)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	match prop_type:
		"bell":
			_draw_bell()
		"crystal":
			_draw_crystal()
		"lamp":
			_draw_lamp()
		"fountain":
			_draw_fountain()
		_:
			pass


func _draw_bell() -> void:
	# Sino pendurado: balança suavemente em torno do ponto de suspensão.
	var sway := sin(_time * 1.7) * 0.05
	draw_set_transform(Vector2.ZERO, sway, Vector2.ONE * prop_scale)
	draw_line(Vector2.ZERO, Vector2(0.0, 26.0), ROPE, 4.0)
	var body := PackedVector2Array([
		Vector2(-20.0, 52.0), Vector2(-16.0, 34.0), Vector2(-7.0, 26.0),
		Vector2(7.0, 26.0), Vector2(16.0, 34.0), Vector2(20.0, 52.0),
	])
	draw_colored_polygon(body, BELL_BODY)
	draw_polyline(body, BELL_RIM, 2.0)
	draw_rect(Rect2(-22.0, 50.0, 44.0, 7.0), BELL_RIM)
	draw_circle(Vector2(0.0, 61.0), 5.0, INK)
	draw_circle(Vector2(0.0, 42.0), 26.0, Color(BELL_RIM, 0.07))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_crystal() -> void:
	#Cluster de estilhaços com brilho pulsante (glow na cor de destaque).
	var pulse := 0.5 + 0.5 * sin(_time * 2.6 + position.x * 0.05)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * prop_scale)
	draw_circle(Vector2(0.0, -30.0), 36.0, Color(accent, 0.10 + 0.06 * pulse))
	var main := PackedVector2Array([
		Vector2(-11.0, 0.0), Vector2(-5.0, -46.0), Vector2(1.0, -58.0),
		Vector2(7.0, -44.0), Vector2(11.0, 0.0),
	])
	draw_colored_polygon(main, Color(CRYSTAL_MAIN, 0.92))
	draw_polyline(main, Color("f4f4f4", 0.5), 2.0)
	var left := PackedVector2Array([
		Vector2(-22.0, 0.0), Vector2(-17.0, -28.0), Vector2(-10.0, -20.0), Vector2(-9.0, 0.0),
	])
	draw_colored_polygon(left, Color(CRYSTAL_DARK, 0.85))
	var right := PackedVector2Array([
		Vector2(9.0, 0.0), Vector2(15.0, -34.0), Vector2(21.0, -18.0), Vector2(19.0, 0.0),
	])
	draw_colored_polygon(right, Color(CRYSTAL_DARK, 0.85))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_lamp() -> void:
	# Lampada de poste com orbe quente pulsante (Refúgio / jardins).
	var pulse := 0.5 + 0.5 * sin(_time * 3.1)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * prop_scale)
	draw_rect(Rect2(-9.0, -6.0, 18.0, 6.0), STONE_DARK)
	draw_rect(Rect2(-3.0, -92.0, 6.0, 88.0), STONE_DARK)
	draw_circle(Vector2(0.0, -100.0), 20.0 + 3.0 * pulse, Color(LAMP_GLOW, 0.14))
	draw_circle(Vector2(0.0, -100.0), 9.0, LAMP_GLOW)
	draw_circle(Vector2(-3.0, -103.0), 3.0, Color("fff6d8"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_fountain() -> void:
	# Fonte quebrada com a lâmpada eterna: marco visual do pátio (HUB-02).
	var pulse := 0.5 + 0.5 * sin(_time * 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * prop_scale)
	# Tanque inferior + água.
	draw_rect(Rect2(-90.0, -26.0, 180.0, 26.0), STONE)
	draw_rect(Rect2(-96.0, -32.0, 192.0, 8.0), STONE_DARK)
	draw_rect(Rect2(-78.0, -38.0, 156.0, 10.0), Color("41a6f6", 0.7 + 0.12 * pulse))
	# Pedestal + tanque superior.
	draw_rect(Rect2(-16.0, -68.0, 32.0, 32.0), STONE)
	draw_rect(Rect2(-42.0, -78.0, 84.0, 12.0), STONE_DARK)
	draw_rect(Rect2(-34.0, -84.0, 68.0, 7.0), Color("41a6f6", 0.65))
	# Lâmpada eterna no topo.
	draw_circle(Vector2(0.0, -100.0), 16.0 + 2.5 * pulse, Color(LAMP_GLOW, 0.18))
	draw_circle(Vector2(0.0, -98.0), 7.0, LAMP_GLOW)
	# Coluna quebrada ao lado (ruína).
	draw_rect(Rect2(58.0, -58.0, 14.0, 58.0), STONE)
	draw_line(Vector2(58.0, -40.0), Vector2(72.0, -46.0), INK, 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)