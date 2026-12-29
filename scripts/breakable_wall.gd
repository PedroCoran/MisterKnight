class_name BreakableWall
extends StaticBody2D
## Parede/destravamento quebradiça (salas crafted).
## Golpes do jogador removem 1 hit cada (convenção única take_damage);
## em 0 hits a parede esborata (partículas + som) e some.
## O Hurtbox interno (layer 32) é detectado pelo AttackHitbox do player (mask 32).

@export var wall_size := Vector2(120, 240)
@export var hits := 3

var _health := 3
var _flash := 0.0


func _ready() -> void:
	_health = hits
	collision_layer = 1
	collision_mask = 1
	# Colisão sólida (bloqueia movimento até quebrar).
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = wall_size
	shape.shape = rect
	add_child(shape)
	# Hurtbox: alvo dos golpes (layer 32 = o que o AttackHitbox procura).
	var hurt := Area2D.new()
	hurt.name = "Hurtbox"
	hurt.collision_layer = 32
	hurt.collision_mask = 0
	var hurt_shape := CollisionShape2D.new()
	var hurt_rect := RectangleShape2D.new()
	hurt_rect.size = wall_size
	hurt_shape.shape = hurt_rect
	hurt.add_child(hurt_shape)
	add_child(hurt)
	queue_redraw()


func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta)
		queue_redraw()


## Convenção única de dano do projeto: cada golpe tira 1 hit (amount >= 1).
func take_damage(amount: float, _source: Node = null) -> void:
	_health -= int(maxf(1.0, amount))
	_flash = 0.12
	if _health > 0:
		queue_redraw()
		return
	# Desmorona: desliga colisão, partículas, som e remove.
	collision_layer = 0
	collision_mask = 0
	var fx := get_tree().get_first_node_in_group("fx_particles")
	if fx != null:
		fx.burst(global_position, Color("8b93b8"), 16, 200.0, 0.8, 8.0)
	AudioManager.play_sfx("enemy_death")
	queue_free()


func _draw() -> void:
	var hw := wall_size.x * 0.5
	var hh := wall_size.y * 0.5
	# Base de pedra + realce no topo e sombra na base.
	draw_rect(Rect2(-hw, -hh, wall_size.x, wall_size.y), Color("6b7691"))
	draw_rect(Rect2(-hw, -hh, wall_size.x, 7.0), Color("8b93b8"))
	draw_rect(Rect2(-hw, hh - 7.0, wall_size.x, 7.0), Color("4a536e"))
	draw_rect(Rect2(-hw, -hh, wall_size.x, wall_size.y), Color(0.0, 0.0, 0.0, 0.4), false, 3.0)
	# Juntas de blocos.
	draw_line(Vector2(-hw, 0.0), Vector2(hw, 0.0), Color(0.0, 0.0, 0.0, 0.18), 2.0)
	draw_line(Vector2(0.0, -hh), Vector2(0.0, 0.0), Color(0.0, 0.0, 0.0, 0.18), 2.0)
	# Trincas conforme o dano.
	var dmg := 1.0 - float(_health) / float(maxi(1, hits))
	var ink := Color("2a2f45")
	if dmg >= 0.3:
		draw_polyline(PackedVector2Array([
			Vector2(-hw * 0.5, -hh), Vector2(-hw * 0.3, -hh * 0.4), Vector2(-hw * 0.55, 0.0),
		]), ink, 3.0)
	if dmg >= 0.6:
		draw_polyline(PackedVector2Array([
			Vector2(hw * 0.4, -hh * 0.7), Vector2(hw * 0.2, -hh * 0.2), Vector2(hw * 0.5, hh * 0.3),
		]), ink, 3.0)
		draw_polyline(PackedVector2Array([
			Vector2(-hw * 0.2, hh), Vector2(0.0, hh * 0.4), Vector2(hw * 0.25, hh * 0.6),
		]), ink, 3.0)
	# Flash branco ao receber golpe.
	if _flash > 0.0:
		draw_rect(Rect2(-hw, -hh, wall_size.x, wall_size.y), Color(1.0, 1.0, 1.0, _flash * 3.0), true)