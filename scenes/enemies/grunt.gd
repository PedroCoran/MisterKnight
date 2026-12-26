class_name Grunt
extends EnemyBase
## Grunt — inimigo básico. Anda até o jogador, faz wind-up (telegraph) e
## golpe rápido parreável. Fica staggered se parryado.

const MAX_HEALTH := 4.0
const DAMAGE := 0.5
const ATTACK_RANGE := 170.0
const WINDUP_TIME := 0.45
const STRIKE_TIME := 0.18
const RECOVER_TIME := 0.5
const COOLDOWN := 0.8
const STAGGER_TIME := 1.2
const MOVE_SPEED := 240.0

# SFX (round robin via AudioManager).
const SFX_TELEGRAPH := "enemy_telegraph"
const SFX_STRIKE := "enemy_strike"
const SFX_PARRIED := "enemy_parried"
const SFX_DEATH := "enemy_death"

enum Phase { IDLE, WINDUP, STRIKE, RECOVER, STAGGERED }

@onready var visual: ColorRect = $Visual

var _phase := Phase.IDLE
var _phase_timer := 0.0
var _cooldown := 0.0
var _struck := false
var _facing := 1
var _base_color := Color(0.694, 0.243, 0.325, 1.0)


func _ready() -> void:
	health = MAX_HEALTH
	_base_color = visual.color
	visual.color = _base_color


func _physics_process(delta: float) -> void:
	if not alive:
		return
	_cooldown = maxf(0.0, _cooldown - delta)
	var player := get_tree().get_first_node_in_group("player") as Player

	match _phase:
		Phase.IDLE:
			visual.color = _base_color
			# Anda em direção ao player.
			if player and player.alive:
				var dir := player.global_position - global_position
				if dir.length() > 60.0:
					_facing = 1 if dir.x > 0 else -1
					# visual é ColorRect (não tem flip_h); só sprites viram
					velocity = Vector2(_facing * MOVE_SPEED, velocity.y)
					move_and_slide()
				else:
					velocity.x = move_toward(velocity.x, 0.0, 4000.0 * delta)
					move_and_slide()
			if _can_start(player):
				_set_phase(Phase.WINDUP)
		Phase.WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 4000.0 * delta)
			move_and_slide()
			_phase_timer -= delta
			# Telegraph: pulso branco + cor quente.
			visual.color = _base_color.lerp(Color("ffcd75"), 0.5 + 0.5 * sin(_phase_timer * 40.0))
			# Som de telegraph só no início do wind-up.
			if _phase_timer > WINDUP_TIME - 0.02:
				AudioManager.play_sfx(SFX_TELEGRAPH)
			if _phase_timer <= 0.0:
				_set_phase(Phase.STRIKE)
		Phase.STRIKE:
			_phase_timer -= delta
			if not _struck:
				_try_hit_player(player, DAMAGE)
				_struck = true
				AudioManager.play_sfx(SFX_STRIKE)
			if _phase_timer <= 0.0:
				_set_phase(Phase.RECOVER)
		Phase.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 4000.0 * delta)
			move_and_slide()
			_phase_timer -= delta
			visual.color = _base_color
			if _phase_timer <= 0.0:
				_cooldown = COOLDOWN
				_set_phase(Phase.IDLE)
		Phase.STAGGERED:
			velocity.x = 0.0
			move_and_slide()
			_phase_timer -= delta
			visual.color = _base_color.lerp(Color("566c86"), 0.6)
			if _phase_timer <= 0.0:
				visual.color = _base_color
				_cooldown = COOLDOWN
				_set_phase(Phase.IDLE)


func _can_start(player: Player) -> bool:
	return (
		player != null
		and player.alive
		and _cooldown <= 0.0
		and not _staggered
		and global_position.distance_to(player.global_position) < ATTACK_RANGE
	)


func _set_phase(phase: Phase) -> void:
	_phase = phase
	_struck = false
	match phase:
		Phase.WINDUP: _phase_timer = WINDUP_TIME
		Phase.STRIKE: _phase_timer = STRIKE_TIME
		Phase.RECOVER: _phase_timer = RECOVER_TIME
		Phase.STAGGERED: _phase_timer = STAGGER_TIME
		_: _phase_timer = 0.0


func _flash(color: Color) -> void:
	visual.color = color
	var tween := create_tween()
	tween.tween_property(visual, "color", _base_color, 0.15)


## Morte: som.
func _die() -> void:
	AudioManager.play_sfx(SFX_DEATH)
	alive = false
	died.emit()
	queue_free()
