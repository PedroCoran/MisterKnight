class_name Player
extends CharacterBody2D
## Player (M1): correr, pular (coyote time + jump buffer, SEM pulo duplo) e dash.
## Visual: AnimatedSprite2D com as animações de assets/sprites/player.
## Vida: 3 HP; cada golpe de inimigo tira 0.5. Depois de 4 s sem dano,
## a vida perdida regenera lentamente (o HUD pinta o trecho em recuperação).

# Valores escalados 3x para a resolução 1920x1080 (tiles de 256x256).
# Gravidade do projeto: physics/2d/default_gravity = 3600.
const SPEED := 600.0
const ACCEL := 5400.0
const FRICTION := 6000.0
const AIR_CONTROL := 3600.0
const JUMP_VELOCITY := -820.0
const DASH_SPEED := 1320.0
const DASH_TIME := 0.15
const DASH_COOLDOWN := 0.45
const COYOTE_TIME := 0.1
const JUMP_BUFFER := 0.1

# Vida e dano (barra do HUD = 3 HP; docs/03 e docs/02).
const MAX_HEALTH := 3.0
const HURT_INVULN := 0.7      # i-frames depois de levar dano
const HURT_STUN := 0.25       # tempo sem controle (knockback)
const KNOCKBACK := Vector2(520.0, -420.0)
const REGEN_DELAY := 4.0      # segundos sem dano até começar a regenerar
const REGEN_RATE := 0.25      # HP por segundo durante a regeneração

signal health_changed(current: float, maximum: float)
signal damaged(amount: float)
signal died

@onready var state_machine: StateMachine = $StateMachine
@onready var visual: AnimatedSprite2D = $Visual

var facing := 1
var is_dashing := false
var dash_timer := 0.0
var dash_cooldown := 0.0
var coyote_timer := 0.0
var jump_buffer_timer := 0.0
var jump_consumed := false

var health := MAX_HEALTH
var alive := true
var invuln_timer := 0.0
var regen_delay_timer := 0.0
var hurt_timer := 0.0

var _blink_accum := 0.0


func _ready() -> void:
	add_to_group("player")
	state_machine.add_state(&"idle", IdleState.new())
	state_machine.add_state(&"run", RunState.new())
	state_machine.add_state(&"jump", JumpState.new())
	state_machine.add_state(&"fall", FallState.new())
	state_machine.add_state(&"dash", DashState.new())
	state_machine.add_state(&"hurt", HurtState.new())
	state_machine.add_state(&"dead", DeadState.new())
	state_machine.start(&"idle")


func _physics_process(delta: float) -> void:
	# Timers globais do corpo (os estados leem, não escrevem)
	if is_on_floor():
		coyote_timer = COYOTE_TIME
		if velocity.y >= 0.0:
			jump_consumed = false
	else:
		coyote_timer = maxf(0.0, coyote_timer - delta)

	dash_cooldown = maxf(0.0, dash_cooldown - delta)

	if Input.is_action_just_pressed("jump"):
		jump_buffer_timer = JUMP_BUFFER
	else:
		jump_buffer_timer = maxf(0.0, jump_buffer_timer - delta)

	_tick_health(delta)


func _tick_health(delta: float) -> void:
	if not alive:
		return

	# i-frames com piscada
	if invuln_timer > 0.0:
		invuln_timer = maxf(0.0, invuln_timer - delta)
		_blink_accum += delta
		visual.modulate.a = 0.3 if fmod(_blink_accum, 0.12) < 0.06 else 1.0
		if invuln_timer == 0.0:
			visual.modulate.a = 1.0
	else:
		_blink_accum = 0.0
		visual.modulate.a = 1.0

	# regeneração lenta depois de um tempo sem dano
	if health < MAX_HEALTH:
		if regen_delay_timer > 0.0:
			regen_delay_timer = maxf(0.0, regen_delay_timer - delta)
		else:
			health = minf(MAX_HEALTH, health + REGEN_RATE * delta)


## Trecho da barra que está em recuperação (o HUD pinta com o sprite de regen).
func regen_amount() -> float:
	return maxf(0.0, MAX_HEALTH - health)


## True quando a regeneração está de fato acontecendo (delay já venceu).
func is_regenerating() -> bool:
	return alive and health < MAX_HEALTH and regen_delay_timer <= 0.0


## Convenção única de dano do projeto (docs/03): take_damage(amount, source).
func take_damage(amount: float, source: Node = null) -> void:
	if not alive or invuln_timer > 0.0:
		return

	health = maxf(0.0, health - amount)
	invuln_timer = HURT_INVULN
	regen_delay_timer = REGEN_DELAY
	health_changed.emit(health, MAX_HEALTH)
	damaged.emit(amount)
	_flash_damage()

	if health <= 0.0:
		_die()
		return

	# knockback para longe da fonte do dano
	var dir := -facing
	if source is Node2D:
		dir = 1 if global_position.x >= (source as Node2D).global_position.x else -1
	facing = dir
	_update_flip()
	velocity = Vector2(dir * KNOCKBACK.x, KNOCKBACK.y)
	is_dashing = false
	state_machine.transition(&"hurt")


func _flash_damage() -> void:
	visual.self_modulate = Color(1.8, 0.55, 0.55)
	var tween := create_tween()
	tween.tween_property(visual, "self_modulate", Color.WHITE, 0.2)


func _die() -> void:
	alive = false
	velocity.x = 0.0
	visual.modulate.a = 1.0
	died.emit()
	state_machine.transition(&"dead")


func apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y += get_gravity().y * delta


func try_jump() -> bool:
	# Sem pulo duplo: só no chão (ou coyote) e nunca depois de já ter pulado.
	if jump_consumed or velocity.y < 0.0:
		return false
	if jump_buffer_timer > 0.0 and (is_on_floor() or coyote_timer > 0.0):
		jump_buffer_timer = 0.0
		coyote_timer = 0.0
		jump_consumed = true
		velocity.y = JUMP_VELOCITY
		is_dashing = false
		return true
	return false


func horizontal_input() -> float:
	return Input.get_axis("move_left", "move_right")


func set_facing_from_input(input_x: float) -> void:
	if input_x > 0.0:
		facing = 1
	elif input_x < 0.0:
		facing = -1
	_update_flip()


func _update_flip() -> void:
	visual.flip_h = facing < 0


func play_anim(anim: StringName) -> void:
	if visual.animation != anim:
		visual.play(anim)


# ---------------------------------------------------------------- estados

class IdleState extends GameState:
	func enter(_msg: Dictionary = {}) -> void:
		var p := body() as Player
		p.play_anim(&"idle")

	func physics_update(delta: float) -> void:
		var p := body() as Player
		var input_x := p.horizontal_input()
		if input_x != 0.0:
			state_machine.transition(&"run")
			return
		if Input.is_action_just_pressed("dash") and p.dash_cooldown <= 0.0:
			state_machine.transition(&"dash")
			return
		p.apply_gravity(delta)
		p.velocity.x = move_toward(p.velocity.x, 0.0, p.FRICTION * delta)
		p.move_and_slide()
		if not p.is_on_floor():
			state_machine.transition(&"fall")
		elif p.jump_buffer_timer > 0.0 and p.try_jump():
			state_machine.transition(&"jump")


class RunState extends GameState:
	func enter(_msg: Dictionary = {}) -> void:
		var p := body() as Player
		p.play_anim(&"run")

	func physics_update(delta: float) -> void:
		var p := body() as Player
		var input_x := p.horizontal_input()
		if input_x == 0.0:
			state_machine.transition(&"idle")
			return
		if Input.is_action_just_pressed("dash") and p.dash_cooldown <= 0.0:
			state_machine.transition(&"dash")
			return
		p.apply_gravity(delta)
		p.velocity.x = move_toward(p.velocity.x, input_x * p.SPEED, p.ACCEL * delta)
		p.set_facing_from_input(input_x)
		p.move_and_slide()
		if not p.is_on_floor():
			state_machine.transition(&"fall")
		elif p.jump_buffer_timer > 0.0 and p.try_jump():
			state_machine.transition(&"jump")


class JumpState extends GameState:
	func enter(_msg: Dictionary = {}) -> void:
		var p := body() as Player
		p.play_anim(&"jump")

	func physics_update(delta: float) -> void:
		var p := body() as Player
		p.apply_gravity(delta)
		var input_x := p.horizontal_input()
		if input_x != 0.0:
			p.velocity.x = move_toward(p.velocity.x, input_x * p.SPEED, p.AIR_CONTROL * delta)
			p.set_facing_from_input(input_x)
		# Pulo de altura variável: soltar o botão corta o pulo
		if Input.is_action_just_released("jump") and p.velocity.y < 0.0:
			p.velocity.y *= 0.5
		p.move_and_slide()
		if p.is_on_floor():
			state_machine.transition(&"idle")
		elif p.velocity.y >= 0.0:
			state_machine.transition(&"fall")


class FallState extends GameState:
	func enter(_msg: Dictionary = {}) -> void:
		var p := body() as Player
		p.play_anim(&"fall")

	func physics_update(delta: float) -> void:
		var p := body() as Player
		p.apply_gravity(delta)
		var input_x := p.horizontal_input()
		if input_x != 0.0:
			p.velocity.x = move_toward(p.velocity.x, input_x * p.SPEED, p.AIR_CONTROL * delta)
			p.set_facing_from_input(input_x)
		p.move_and_slide()
		if p.is_on_floor():
			state_machine.transition(&"idle")
		elif p.try_jump():
			state_machine.transition(&"jump")


class DashState extends GameState:
	func enter(_msg: Dictionary = {}) -> void:
		var p := body() as Player
		var input_x := p.horizontal_input()
		p.set_facing_from_input(input_x)
		p.is_dashing = true
		p.dash_timer = p.DASH_TIME
		p.dash_cooldown = p.DASH_COOLDOWN
		p.velocity = Vector2(p.facing * p.DASH_SPEED, 0.0)
		p.play_anim(&"dash")

	func physics_update(delta: float) -> void:
		var p := body() as Player
		p.dash_timer -= delta
		p.velocity = Vector2(p.facing * p.DASH_SPEED, 0.0)
		p.move_and_slide()
		if p.dash_timer <= 0.0:
			p.is_dashing = false
			if p.is_on_floor():
				state_machine.transition(&"idle")
			else:
				state_machine.transition(&"fall")


class HurtState extends GameState:
	## Knockback curto sem controle; i-frames cuidam do resto.
	func enter(_msg: Dictionary = {}) -> void:
		var p := body() as Player
		p.hurt_timer = p.HURT_STUN
		p.play_anim(&"hurt")

	func physics_update(delta: float) -> void:
		var p := body() as Player
		p.hurt_timer -= delta
		p.apply_gravity(delta)
		p.velocity.x = move_toward(p.velocity.x, 0.0, p.FRICTION * 0.5 * delta)
		p.move_and_slide()
		if p.hurt_timer <= 0.0:
			if p.is_on_floor():
				state_machine.transition(&"idle")
			else:
				state_machine.transition(&"fall")


class DeadState extends GameState:
	## Sem controle; o HUD mostra o game over.
	func enter(_msg: Dictionary = {}) -> void:
		var p := body() as Player
		p.velocity.x = 0.0
		p.play_anim(&"dead")

	func physics_update(delta: float) -> void:
		var p := body() as Player
		p.apply_gravity(delta)
		p.velocity.x = move_toward(p.velocity.x, 0.0, p.FRICTION * delta)
		p.move_and_slide()
