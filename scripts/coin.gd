class_name Coin
extends Area2D
## Moeda coletável: some ao encostar no jogador (toca um som).
##
## PLACEHOLDER visual: círculo dourado gerado em código. O sprite real
## (assets/sprites/items/moedas.png) será usado quando o layout dos frames
## (grade/colunas) for confirmado — não dá pra adivinhar olhando o arquivo.

static var _coin_texture: ImageTexture


func _ready() -> void:
	# Detecta o corpo do jogador (layer 1).
	collision_layer = 0
	collision_mask = 1

	var sprite := Sprite2D.new()
	if _coin_texture == null:
		_coin_texture = _make_coin_texture()
	sprite.texture = _coin_texture
	add_child(sprite)

	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 22.0
	shape.shape = circle
	add_child(shape)

	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		AudioManager.play_sfx("ui_confirm")
		var fx := get_tree().get_first_node_in_group("fx_particles")
		if fx != null:
			fx.burst(global_position, Color("ffcd75"), 6, 100.0, 0.5, 6.0)
			fx.float_text(global_position, "+1 MOEDA", Color("ffcd75"), 26.0)
		# Avisa o HUD para incrementar o contador de moedas.
		var huds := get_tree().get_nodes_in_group("hud")
		for hud in huds:
			if hud.has_method("add_coins"):
				hud.add_coins(1)
		queue_free()


## Gera um círculo dourado simples (placeholder da moeda).
static func _make_coin_texture() -> ImageTexture:
	var img := Image.create(44, 44, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var center := Vector2(22, 22)
	for y in range(44):
		for x in range(44):
			var d := Vector2(x, y).distance_to(center)
			if d <= 20.0:
				# borda mais escura, miolo dourado
				var col := Color(1.0, 0.80, 0.25) if d <= 15.0 else Color(0.85, 0.62, 0.15)
				img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)
