class_name FXParticles
extends Node2D

## Sistema simples de particulas para feedback visual.
##
## Uso: adicionar um nó FXParticles na cena principal (grupo "fx_particles") e
## chamar get_tree().get_first_node_in_group("fx_particles").burst(pos, cor, ...).

## Emite uma rajada de particulas a partir de uma posicao.
func burst(position: Vector2, color: Color = Color.WHITE, count: int = 8,
           speed: float = 120.0, life: float = 0.5, size: float = 6.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for _i in count:
		var p := _Particle.new()
		p.setup(color, speed, life, size, rng)
		p.position = position
		p.position += Vector2(rng.randf_range(-8.0, 8.0), rng.randf_range(-8.0, 8.0))
		add_child(p)


## Particula individual: move, encolhe e desbota.
class _Particle extends Node2D:
	var velocity := Vector2.ZERO
	var life := 0.5
	var _age := 0.0
	var _sprite: Sprite2D


	func setup(color: Color, speed: float, p_life: float, size: float,
               rng: RandomNumberGenerator) -> void:
		var angle := rng.randf_range(0.0, TAU)
		var spd := rng.randf_range(speed * 0.5, speed * 1.5)
		velocity = Vector2(cos(angle), sin(angle)) * spd
		life = rng.randf_range(p_life * 0.6, p_life * 1.0)

		_sprite = Sprite2D.new()
		var img := Image.create(int(size), int(size), false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		var center := Vector2(size / 2.0, size / 2.0)
		var radius := size / 2.0
		for y in range(int(size)):
			for x in range(int(size)):
				var d := Vector2(x, y).distance_to(center)
				if d <= radius:
					var a := clampf(1.0 - d / radius, 0.0, 1.0)
					img.set_pixel(x, y, Color(color.r, color.g, color.b, a * color.a))
		_sprite.texture = ImageTexture.create_from_image(img)
		_sprite.offset = Vector2(size / 2.0, size / 2.0)
		add_child(_sprite)


	func _physics_process(delta: float) -> void:
		_age += delta
		if _age >= life:
			queue_free()
			return
		var t := 1.0 - (_age / life)
		position += velocity * delta
		_sprite.modulate.a = t
		_sprite.scale = Vector2.ONE * t
