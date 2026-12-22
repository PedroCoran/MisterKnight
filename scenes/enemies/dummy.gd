class_name Dummy
extends CharacterBody2D
## Boneco de treino com ataque telegrafado (mini-Grunt do M2):
## aproxima → windup (pisca) → golpe (0.5 de HP) → recovery → cooldown.
## Pode ser parrilado: fica staggered (vulnerável, dano dobrado).
## Convenção de dano única do projeto: take_damage(amount, source) (docs/03).

const MAX_HEALTH := 4.0
const DAMAGE := 0.5
const ATTACK_RANGE := 170.0
const WINDUP_TIME := 0.45
const STRIKE_TIME := 0.18
const RECOVER_TIME := 0.5
const COOLDOWN := 0.5
const STAGGER_TIME := 1.2

enum Phase { IDLE, WINDUP, STRIKE, RECOVER, STAGGERED }

signal died

@onready var visual: ColorRect = $Visual
@onready var hitbox: Area2D = $Hitbox

var health := MAX_HEALTH
var alive := true
var _phase := Phase.IDLE
var _phase_timer := 0.0
var _cooldown := 0.0
var _struck := false
var _base_color := Color(0.694, 0.243, 0.325, 1.0)


func _ready() -> void:
	_base_color = visual.color
	# em rede o host simula o dummy; o cliente só vê o fantoche sincronizado
	if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
		set_physics_process(false)


func _physics_process(delta: float) -> void:
	if not alive:
		return
	_cooldown = maxf(0.0, _cooldown - delta)
	var player := get_tree().get_first_node_in_group("player") as Player

	match _phase:
		Phase.IDLE:
			visual.color = _base_color
			if _can_start(player):
				_set_phase(Phase.WINDUP)
		Phase.WINDUP:
			_phase_timer -= delta
			# telegraph: pulso branco
			visual.color = _base_color.lerp(Color.WHITE, 0.5 + 0.5 * sin(_phase_timer * 40.0))
			if _phase_timer <= 0.0:
				_set_phase(Phase.STRIKE)
		Phase.STRIKE:
			_phase_timer -= delta
			if not _struck:
				_try_hit_player(player)
			if _phase_timer <= 0.0:
				_set_phase(Phase.RECOVER)
		Phase.RECOVER:
			_phase_timer -= delta
			visual.color = _base_color
			if _phase_timer <= 0.0:
				_cooldown = COOLDOWN
				_set_phase(Phase.IDLE)
		Phase.STAGGERED:
			_phase_timer -= delta
			visual.color = _base_color.lerp(Color(0.58, 0.69, 0.76, 1.0), 0.6)
			if _phase_timer <= 0.0:
				visual.color = _base_color
				_cooldown = COOLDOWN
				_set_phase(Phase.IDLE)


func _can_start(player: Player) -> bool:
	return (
		player != null
		and player.alive
		and _cooldown <= 0.0
		and global_position.distance_to(player.global_position) < ATTACK_RANGE
	)


func _set_phase(phase: Phase) -> void:
	_phase = phase
	_struck = false
	match phase:
		Phase.WINDUP:
			_phase_timer = WINDUP_TIME
		Phase.STRIKE:
			_phase_timer = STRIKE_TIME
		Phase.RECOVER:
			_phase_timer = RECOVER_TIME
		Phase.STAGGERED:
			_phase_timer = STAGGER_TIME
		_:
			_phase_timer = 0.0


func _try_hit_player(player: Player) -> void:
	if player == null:
		_struck = true
		return
	for area in hitbox.get_overlapping_areas():
		if area.get_parent() == player:
			_struck = true
			player.request_damage(DAMAGE)
			return


func is_staggered() -> bool:
	return _phase == Phase.STAGGERED


## Chamado pelo player quando o golpe dele é parrilado.
func on_parried(perfect := false) -> void:
	if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
		_request_parried.rpc_id(1, perfect)
		return
	_apply_parried(perfect)


@rpc("any_peer", "call_remote", "reliable")
func _request_parried(perfect: bool) -> void:
	if not multiplayer.is_server():
		return
	_apply_parried(perfect)


func _apply_parried(perfect: bool) -> void:
	if not alive:
		return
	_phase = Phase.STAGGERED
	_struck = false
	_phase_timer = STAGGER_TIME * (1.5 if perfect else 1.0)
	_flash(Color(1.0, 0.8, 0.2))


func take_damage(amount: float, _source: Node = null) -> void:
	# em rede o host concentra a vida do dummy
	if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
		_request_damage.rpc_id(1, amount)
		return
	_apply_damage(amount)


@rpc("any_peer", "call_remote", "reliable")
func _request_damage(amount: float) -> void:
	if not multiplayer.is_server():
		return
	_apply_damage(amount)


func _apply_damage(amount: float) -> void:
	if not alive:
		return
	health -= amount
	_flash(Color.WHITE)
	if health <= 0.0:
		alive = false
		died.emit()
		_die.rpc()


@rpc("authority", "call_local", "reliable")
func _die() -> void:
	queue_free()


func _flash(color: Color) -> void:
	var tween := create_tween()
	visual.color = color
	tween.tween_property(visual, "color", _base_color, 0.15)
