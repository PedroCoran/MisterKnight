class_name Player
extends CharacterBody2D
## Player (M1): correr, pular (coyote time + jump buffer, SEM pulo duplo) e dash.
## Visual: AnimatedSprite2D com as animações de assets/sprites/player.
## Vida: 3 HP; cada golpe de inimigo tira 0.5. Depois de 4 s sem dano,
## a vida perdida regenera lentamente (o HUD pinta o trecho em recuperação).

# Valores escalados 3x para a resolução 1920x1080 (tiles de 256x256).
# Gravidade do projeto: physics/2d/default_gravity = 4800 (pesada, queda rápida).
const SPEED := 900.0
const ACCEL := 5400.0
const FRICTION := 6000.0
const AIR_CONTROL := 5400.0   # Controle aereo responsivo (parkour).
# Pulo snappy: mesma altura (~200px) de antes, mas ~2.3x mais rápido. Com a
# gravidade em 4800 o JV precisa ser maior para manter a altura (altura ∝ JV²/g).
const JUMP_VELOCITY := -1430.0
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
const REGEN_DELAY := 2.5      # segundos sem dano até começar a regenerar
const REGEN_RATE := 0.6       # HP por segundo durante a regeneração

# Combate (docs/02: parry é o coração do jogo)
const ATTACK_DAMAGE := 1.0
const ATTACK_TIME := 0.28       # duração total do golpe (hit rápido)
const ATTACK_LUNGE := 320.0     # avanço ao iniciar o golpe
const ATTACK_HIT_START := 0.06  # janela em que a hitbox fica ativa
const ATTACK_HIT_END := 0.15
const ATTACK_VISUAL_SCALE := 0.28 # frames de ataque são 650x900; gameplay usa 256px
const PARRY_WINDOW := 0.15      # janela de parry (~150 ms)
const PARRY_PERFECT := 0.05     # últimos 50 ms = parry perfeito
const PARRY_TOTAL := 0.4        # janela + recovery
const LAND_TIME := 0.12        # pouso antes de voltar ao idle

signal health_changed(current: float, maximum: float)
signal damaged(amount: float)
signal died

# FX de particulas para feedback visual (nó adicionado na cena da sala).
var fx

# SFX (round robin via AudioManager — variantes em assets/audio/sfx/<tipo>_NN.wav).
const SFX_JUMP := "player_jump"
const SFX_DASH := "player_dash"
const SFX_ATTACK_SWING := "player_attack_swing"
const SFX_ATTACK_HIT := "player_attack_hit"
const SFX_HURT := "player_hurt"
const SFX_PARRY := "player_parry"
const SFX_PARRY_PERFECT := "player_parry_perfect"
const SFX_DEATH := "player_death"

@onready var state_machine: StateMachine = $StateMachine
@onready var visual: AnimatedSprite2D = $Visual
@onready var name_label: Label = $NameLabel
@onready var attack_hitbox: Area2D = $AttackHitbox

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

var attack_timer := 0.0
var attack_cooldown := 0.0
var parry_timer := 0.0
var parry_cooldown := 0.0
var land_timer := 0.0

var _blink_accum := 0.0
var _attack_hits := {}
var sword_drawn := false
var just_jumped_timer := 0.0


func _enter_tree() -> void:
	# O nome do nó é o peer id (replicado pelo MultiplayerSpawner). Define a
	# autoridade aqui, antes do MultiplayerSynchronizer registrar o network id.
	if name.is_valid_int():
		set_multiplayer_authority(int(name))


func _ready() -> void:
	add_to_group("player")
	# Sistema de particulas: adicionado na cena da sala (room.tscn).
	fx = get_tree().get_first_node_in_group("fx_particles")
	state_machine.add_state(&"idle", IdleState.new())
	state_machine.add_state(&"run", RunState.new())
	state_machine.add_state(&"jump", JumpState.new())
	state_machine.add_state(&"fall", FallState.new())
	state_machine.add_state(&"land", LandState.new())
	state_machine.add_state(&"dash", DashState.new())
	state_machine.add_state(&"attack", AttackState.new())
	state_machine.add_state(&"parry", ParryState.new())
	state_machine.add_state(&"hurt", HurtState.new())
	state_machine.add_state(&"dead", DeadState.new())
	state_machine.start(&"idle")
	_setup_multiplayer()


## Em rede só o dono do player simula; os outros veem um fantoche sincronizado.
## A nametag acima da cabeça só aparece em multiplayer (escondida por padrão).
func _setup_multiplayer() -> void:
	# Usa Network.is_online() (não has_multiplayer_peer): o Godot cria um
	# OfflineMultiplayerPeer até no singleplayer, que daria falso-positivo.
	if not Network.is_online():
		# Singleplayer: não exibe o nome acima da cabeça do jogador.
		name_label.visible = false
		return
	name_label.text = str(Network.players.get(get_multiplayer_authority(), "Jogador"))
	name_label.visible = true
	if not is_multiplayer_authority():
		set_physics_process(false)
		state_machine.set_physics_process(false)


func _physics_process(delta: float) -> void:
	# Timers globais do corpo (os estados leem, não escrevem)
	if is_on_floor():
		coyote_timer = COYOTE_TIME
		if velocity.y >= 0.0:
			jump_consumed = false
	else:
		coyote_timer = maxf(0.0, coyote_timer - delta)

	dash_cooldown = maxf(0.0, dash_cooldown - delta)
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	parry_cooldown = maxf(0.0, parry_cooldown - delta)
	just_jumped_timer = maxf(0.0, just_jumped_timer - delta)

	if alive and _can_act():
		if Input.is_action_just_pressed("attack") and attack_cooldown <= 0.0:
			state_machine.transition(&"attack")
		elif Input.is_action_just_pressed("parry") and parry_cooldown <= 0.0:
			state_machine.transition(&"parry")

	if Input.is_action_just_pressed("jump"):
		jump_buffer_timer = JUMP_BUFFER
	else:
		jump_buffer_timer = maxf(0.0, jump_buffer_timer - delta)

	_tick_health(delta)

	# Guarda de animacao: nunca deixa o jogador com animacao de pulo/queda no chao.
	if alive and is_on_floor():
		var state := state_machine.current_state
		var is_action := state is AttackState or state is ParryState or \
			state is HurtState or state is DashState or state is DeadState
		if not is_action and (state is JumpState or state is FallState) and just_jumped_timer <= 0.0:
			state_machine.transition(&"land")
		elif not is_action and state is IdleState:
			var input_x := horizontal_input()
			var speed := absf(velocity.x)
			if speed > 60.0 and input_x != 0.0:
				state_machine.transition(&"run")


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


## Cura total (checkpoints).
func heal_full() -> void:
	if not alive:
		return
	health = MAX_HEALTH
	regen_delay_timer = 0.0
	health_changed.emit(health, MAX_HEALTH)


## Convenção única de dano do projeto (docs/03): take_damage(amount, source).
func take_damage(amount: float, source: Node = null) -> void:
	if not alive:
		return
	# Parry é checado ANTES do dano (docs/03)
	if is_parrying():
		_parry_success(source)
		return
	if invuln_timer > 0.0:
		return

	health = maxf(0.0, health - amount)
	invuln_timer = HURT_INVULN
	regen_delay_timer = REGEN_DELAY
	health_changed.emit(health, MAX_HEALTH)
	damaged.emit(amount)
	_flash_damage()
	if is_multiplayer_authority():
		AudioManager.play_sfx(SFX_HURT)
		HitStop.stop(0.08)
		ScreenShake.shake(0.15, 8.0)
		if fx != null:
			fx.burst(global_position, Color("b13e53"), 10, 140.0, 0.6, 7.0)

	if health <= 0.0:
		_die()
		return

	# knockback para longe da fonte do dano (sem virar o personagem)
	var dir := -facing
	if source is Node2D:
		dir = 1 if global_position.x >= (source as Node2D).global_position.x else -1
	velocity = Vector2(dir * KNOCKBACK.x, KNOCKBACK.y)
	is_dashing = false
	state_machine.transition(&"hurt")


## Em rede o host decide o dano; o dono do player aplica (parry fica no dono).
func request_damage(amount: float) -> void:
	if multiplayer.has_multiplayer_peer():
		if not multiplayer.is_server():
			return
		if multiplayer.get_unique_id() != get_multiplayer_authority():
			_receive_damage.rpc_id(get_multiplayer_authority(), amount)
			return
	take_damage(amount)


@rpc("any_peer", "call_remote", "reliable")
func _receive_damage(amount: float) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	take_damage(amount)


func _flash_damage() -> void:
	visual.self_modulate = Color(1.8, 0.55, 0.55)
	var tween := create_tween()
	tween.tween_property(visual, "self_modulate", Color.WHITE, 0.2)


func _die() -> void:
	alive = false
	velocity.x = 0.0
	visual.modulate.a = 1.0
	died.emit()
	if is_multiplayer_authority():
		AudioManager.play_sfx(SFX_DEATH)
		if fx != null:
			fx.burst(global_position, Color("f4f4f4"), 16, 200.0, 1.0, 8.0)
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
		just_jumped_timer = 0.06
		velocity.y = JUMP_VELOCITY
		is_dashing = false
		if is_multiplayer_authority():
			AudioManager.play_sfx(SFX_JUMP)
			if fx != null:
				fx.burst(global_position + Vector2(0, 40), Color("94b0c2"), 6, 60.0, 0.4, 4.0)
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
	attack_hitbox.position = Vector2(facing * 95.0, -54.0)


func play_anim(anim: StringName) -> void:
	visual.speed_scale = 1.0
	# Os assets de ataque têm resolução maior que os demais frames. Normalize a
	# escala no ponto único de troca de animação para não alterar o collider nem
	# deixar o player crescer visualmente ao atacar.
	visual.scale = Vector2.ONE * ATTACK_VISUAL_SCALE if anim == &"attack" else Vector2.ONE
	if anim == &"attack":
		# acelera a animação (18 frames: 6 simples + 6 duplicados) para caber no ATTACK_TIME
		var length := visual.sprite_frames.get_frame_count("attack") / visual.sprite_frames.get_animation_speed("attack")
		visual.speed_scale = maxf(1.0, length / ATTACK_TIME)
	if visual.animation != anim:
		visual.play(anim)


## Estados em que o jogador pode iniciar ataque/parry.
func _can_act() -> bool:
	var state := state_machine.current_state
	return state is IdleState or state is RunState or state is JumpState or state is FallState or state is LandState


## Parry válido só dentro da janela inicial do estado de parry.
func is_parrying() -> bool:
	return state_machine.current_state is ParryState and parry_timer <= PARRY_WINDOW


func _parry_success(source: Node) -> void:
	var perfect := parry_timer <= PARRY_PERFECT
	if source != null and source.has_method("on_parried"):
		source.on_parried(perfect)
	# faísca + recoil da arte de parry; segura o estado para mostrar
	play_anim(&"parry_hit")
	parry_timer = maxf(parry_timer, PARRY_TOTAL - 0.17)
	if is_multiplayer_authority():
		AudioManager.play_sfx(SFX_PARRY_PERFECT if perfect else SFX_PARRY)
		HitStop.stop(0.10 if perfect else 0.06)
		ScreenShake.shake(0.12, 6.0 if perfect else 4.0)
		if fx != null:
			var hit_color := Color("ffcd75") if perfect else Color("f4f4f4")
			fx.burst(global_position, hit_color, 10, 140.0, 0.5, 7.0)


## Durante a janela ativa do golpe, aplica dano uma vez por alvo.
func _process_attack_hitbox() -> void:
	for area in attack_hitbox.get_overlapping_areas():
		var target := area.get_parent()
		if target == null or not target.has_method("take_damage"):
			continue
		var id := target.get_instance_id()
		if _attack_hits.has(id):
			continue
		_attack_hits[id] = true
		var multiplier := 1.0
		if target.has_method("is_staggered") and target.is_staggered():
			multiplier = 2.0  # punição no stagger (docs/02)
		target.take_damage(ATTACK_DAMAGE * multiplier, self)
		if is_multiplayer_authority():
			AudioManager.play_sfx(SFX_ATTACK_HIT)
			HitStop.stop(0.05)
			ScreenShake.shake(0.08, 3.0)
			if fx != null:
				fx.burst(target.global_position, Color("f4f4f4"), 5, 80.0, 0.3, 4.0)


# ---------------------------------------------------------------- estados

class IdleState extends GameState:
	func enter(_msg: Dictionary = {}) -> void:
		var p := body() as Player
		if p.sword_drawn:
			p.sword_drawn = false
			p.play_anim(&"idle_sheath")  # espada aparece e dissolve
		else:
			p.play_anim(&"idle")        # parado, espada já guardada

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
	var _step_timer := 0.0

	func enter(_msg: Dictionary = {}) -> void:
		var p := body() as Player
		p.play_anim(&"run")
		_step_timer = 0.0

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
		p.play_anim(&"run" if absf(p.velocity.x) > p.SPEED * 0.6 else &"walk")
		p.move_and_slide()

		# Partículas de passo (poeira) quando caminha no chão.
		if p.is_on_floor() and p.fx != null:
			_step_timer -= delta
			if _step_timer <= 0.0:
				_step_timer = 0.25
				var step_y := p.global_position.y + 45.0
				p.fx.burst(Vector2(p.global_position.x, step_y), Color("566c86"), 2, 40.0, 0.2, 3.0)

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
		if p.velocity.y >= 0.0:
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
			state_machine.transition(&"land")
		elif p.try_jump():
			state_machine.transition(&"jump")


class LandState extends GameState:
	## Pouso curto (frame de aterrissagem) antes de voltar ao idle.
	func enter(_msg: Dictionary = {}) -> void:
		var p := body() as Player
		p.land_timer = p.LAND_TIME
		p.play_anim(&"land")
		if p.is_multiplayer_authority() and p.fx != null:
			p.fx.burst(p.global_position + Vector2(0, 40), Color("566c86"), 8, 80.0, 0.5, 5.0)

	func physics_update(delta: float) -> void:
		var p := body() as Player
		p.land_timer -= delta
		p.apply_gravity(delta)
		# Nao mata o momento no pouso (parkour): com direcao segurada, continua
		# acelerando; solto, aplica fricao. Permite encadear pulo no pouso.
		var input_x := p.horizontal_input()
		if input_x != 0.0:
			p.velocity.x = move_toward(p.velocity.x, input_x * p.SPEED, p.ACCEL * delta)
			p.set_facing_from_input(input_x)
		else:
			p.velocity.x = move_toward(p.velocity.x, 0.0, p.FRICTION * delta)
		p.move_and_slide()
		if p.jump_buffer_timer > 0.0 and p.try_jump():
			state_machine.transition(&"jump")
		elif p.land_timer <= 0.0:
			state_machine.transition(&"idle")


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
		if p.is_multiplayer_authority():
			AudioManager.play_sfx(SFX_DASH)
			if p.fx != null:
				var offset := Vector2(-p.facing * 60.0, 0.0)
				p.fx.burst(p.global_position + offset, Color("94b0c2"), 8, 120.0, 0.3, 6.0)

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


class AttackState extends GameState:
	## Golpe curto: trava o movimento, hitbox ativa só na janela do swing.
	func enter(_msg: Dictionary = {}) -> void:
		var p := body() as Player
		p.attack_timer = p.ATTACK_TIME
		p.attack_cooldown = p.ATTACK_TIME + 0.05
		p.velocity.x = p.facing * p.ATTACK_LUNGE
		p._attack_hits.clear()
		p.sword_drawn = true
		p.attack_hitbox.monitoring = false
		p.play_anim(&"attack")
		if p.is_multiplayer_authority():
			AudioManager.play_sfx(SFX_ATTACK_SWING)
			if p.fx != null:
				var offset := Vector2(p.facing * 70.0, -10.0)
				p.fx.burst(p.global_position + offset, Color("ffcd75"), 6, 100.0, 0.3, 5.0)

	func physics_update(delta: float) -> void:
		var p := body() as Player
		p.attack_timer -= delta
		p.apply_gravity(delta)
		p.velocity.x = move_toward(p.velocity.x, 0.0, p.FRICTION * delta)
		p.move_and_slide()

		var elapsed := p.ATTACK_TIME - p.attack_timer
		p.attack_hitbox.monitoring = elapsed >= p.ATTACK_HIT_START and elapsed <= p.ATTACK_HIT_END
		if p.attack_hitbox.monitoring:
			p._process_attack_hitbox()

		if p.attack_timer <= 0.0:
			p.attack_hitbox.monitoring = false
			if p.is_on_floor():
				state_machine.transition(&"idle")
			else:
				state_machine.transition(&"fall")


class ParryState extends GameState:
	## Guarda curta: janela de parry no início, recovery no resto.
	## Segurar o botão mantém a pose de bloqueio em loop (animação "block")
	## até soltar; ao soltar, sai após o recovery (PARRY_TOTAL).
	func enter(_msg: Dictionary = {}) -> void:
		var p := body() as Player
		p.parry_timer = 0.0
		p.parry_cooldown = p.PARRY_TOTAL
		p.sword_drawn = true
		p.play_anim(&"parry")

	func physics_update(delta: float) -> void:
		var p := body() as Player
		p.parry_timer += delta
		p.apply_gravity(delta)
		p.velocity.x = move_toward(p.velocity.x, 0.0, p.FRICTION * delta)
		p.move_and_slide()
		# Segurando o botão de bloqueio: após a janela de parry, mantém a animação de bloqueio em loop.
		if Input.is_action_pressed("parry") and p.parry_timer > p.PARRY_WINDOW:
			p.play_anim(&"block")
		elif p.parry_timer >= p.PARRY_TOTAL:
			if p.is_on_floor():
				state_machine.transition(&"idle")
			else:
				state_machine.transition(&"fall")


class HurtState extends GameState:
	## Knockback curto sem controle; i-frames cuidam do resto.
	func enter(_msg: Dictionary = {}) -> void:
		var p := body() as Player
		p.hurt_timer = p.HURT_STUN
		p.attack_hitbox.monitoring = false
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
		p.attack_hitbox.monitoring = false
		p.play_anim(&"dead")

	func physics_update(delta: float) -> void:
		var p := body() as Player
		p.apply_gravity(delta)
		p.velocity.x = move_toward(p.velocity.x, 0.0, p.FRICTION * delta)
		p.move_and_slide()
