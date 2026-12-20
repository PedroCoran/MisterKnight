class_name Dummy
extends CharacterBody2D
## Boneco de treino (M1): fica parado, toma dano, pisca e morre.
## Sem IA de perseguição — mas a Hitbox dele machuca quem encostar:
## tira 0.5 de HP do jogador (barra = 3 HP) a cada 1 s.
## Convenção de dano única do projeto: take_damage(amount, source) (docs/03).

const MAX_HEALTH := 10.0
const CONTACT_DAMAGE := 0.5
const HIT_COOLDOWN := 1.0

signal died

@onready var visual: ColorRect = $Visual
@onready var hitbox: Area2D = $Hitbox

var health := MAX_HEALTH
var alive := true
var _hit_cooldown := 0.0


func _physics_process(delta: float) -> void:
	_hit_cooldown = maxf(0.0, _hit_cooldown - delta)
	if not alive or _hit_cooldown > 0.0:
		return
	for area in hitbox.get_overlapping_areas():
		var player := area.get_parent() as Player
		if player == null or not player.alive:
			continue
		if player.invuln_timer > 0.0:
			continue
		player.take_damage(CONTACT_DAMAGE, self)
		_hit_cooldown = HIT_COOLDOWN
		_flash()
		break


func take_damage(amount: float, _source: Node = null) -> void:
	if not alive:
		return
	health -= amount
	_flash()
	if health <= 0.0:
		alive = false
		died.emit()
		queue_free()


func _flash() -> void:
	var tween := create_tween()
	visual.color = Color(1.0, 1.0, 1.0)
	tween.tween_property(visual, "color", Color(0.694, 0.243, 0.325, 1.0), 0.15)
