class_name Player
extends CharacterBody2D
## Player cinza (M1): correr, pular (coyote time + jump buffer) e dash.
## Sem sprite ainda — o nó Visual é um ColorRect placeholder.
## Ataque/parry/hurt/dead entram nos próximos passos do M1/M2.

# Valores escalados 3x para a resolução 1920x1080 (tiles de 256x256).
# Gravidade vem do projeto (physics/2d/default_gravity = 2940).
const SPEED := 600.0
const ACCEL := 5400.0
const FRICTION := 6000.0
const AIR_CONTROL := 3600.0
const JUMP_VELOCITY := -990.0
const DASH_SPEED := 1320.0
const DASH_TIME := 0.15
const DASH_COOLDOWN := 0.45
const COYOTE_TIME := 0.1
const JUMP_BUFFER := 0.1

@onready var state_machine: StateMachine = $StateMachine
@onready var visual: ColorRect = $Visual

var facing := 1
var is_dashing := false
var dash_timer := 0.0
var dash_cooldown := 0.0
var coyote_timer := 0.0
var jump_buffer_timer := 0.0


func _ready() -> void:
	add_to_group("player")
	state_machine.add_state(&"idle", IdleState.new())
	state_machine.add_state(&"run", RunState.new())
	state_machine.add_state(&"jump", JumpState.new())
	state_machine.add_state(&"fall", FallState.new())
	state_machine.add_state(&"dash", DashState.new())
	state_machine.start(&"idle")


func _physics_process(delta: float) -> void:
	# Timers globais do corpo (os estados leem, não escrevem)
	if is_on_floor():
		coyote_timer = COYOTE_TIME
	else:
		coyote_timer = maxf(0.0, coyote_timer - delta)

	dash_cooldown = maxf(0.0, dash_cooldown - delta)

	if Input.is_action_just_pressed("jump"):
		jump_buffer_timer = JUMP_BUFFER
	else:
		jump_buffer_timer = maxf(0.0, jump_buffer_timer - delta)


func apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y += get_gravity().y * delta


func try_jump() -> bool:
	if jump_buffer_timer > 0.0 and (is_on_floor() or coyote_timer > 0.0):
		jump_buffer_timer = 0.0
		coyote_timer = 0.0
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


# ---------------------------------------------------------------- estados

class IdleState extends GameState:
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
		if not p.try_jump():
			state_machine.transition(&"fall")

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
