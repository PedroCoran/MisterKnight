class_name Dummy
extends CharacterBody2D
## Boneco de treino (M1): fica parado, toma dano, pisca e morre.
## Sem IA — o Grunt com telegraph/investida vem no M2.
## Convenção de dano única do projeto: take_damage(amount, source) (docs/03).

const MAX_HEALTH := 10

signal died

@onready var visual: ColorRect = $Visual

var health := MAX_HEALTH
var alive := true


func take_damage(amount: int, _source: Node = null) -> void:
	if not alive:
		return
	health -= amount
	_flash()
	if health <= 0:
		alive = false
		died.emit()
		queue_free()


func _flash() -> void:
	var tween := create_tween()
	visual.color = Color(1.0, 1.0, 1.0)
	tween.tween_property(visual, "color", Color(0.694, 0.243, 0.325, 1.0), 0.15)
