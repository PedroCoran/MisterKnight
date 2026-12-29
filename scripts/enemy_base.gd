class_name EnemyBase
extends CharacterBody2D
## Classe base para todos os inimigos. Fornece:
##  - vida, take_damage(amount, source) (convenção única do projeto)
##  - stagger quando parryado
##  - hitbox/hurtbox nas camadas de física corretas
##  - sinais died, staggered, parried
##  - suporte a multiplayer (host simula, clientes veem fantasma)

signal died
signal staggered
signal parried(perfect: bool)

const DEFAULT_MAX_HEALTH := 4.0
const DEFAULT_STAGGER_TIME := 1.2
const FX_PARTICLES := preload("res://scripts/fx_particles.gd")
const COIN_SCRIPT := preload("res://scripts/coin.gd")

var health := DEFAULT_MAX_HEALTH
var alive := true
var _staggered := false
var _stagger_timer := 0.0
var _flash_accum := 0.0
## Moedas derrubadas na morte (o jogo só coleta moedas de inimigos mortos e baús).
@export var coin_drop := 2

@onready var hurtbox: Area2D
@onready var hitbox: Area2D


func _ready() -> void:
	add_to_group("enemy")
	# Em rede só o host simula o inimigo.
	if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
		set_physics_process(false)
		if hitbox:
			hitbox.monitoring = false


func _physics_process(delta: float) -> void:
	if not alive:
		return
	if _staggered:
		_stagger_timer -= delta
		if _stagger_timer <= 0.0:
			_staggered = false
			_stagger_timer = 0.0


## True enquanto o inimigo está staggered (pós-parry).
func is_staggered() -> bool:
	return _staggered


## Convenção única de dano: take_damage(amount, source).
func take_damage(amount: float, source: Node = null) -> void:
	if not alive:
		return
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
		AudioManager.play_sfx("enemy_death")
		var fx := get_tree().get_first_node_in_group("fx_particles")
		if fx != null:
			fx.burst(global_position, Color("f4f4f4"), 12, 160.0, 0.8, 8.0)
			fx.float_text(global_position + Vector2(0, -20), "+10", Color("f4f4f4"), 24.0)
		# Avisa o HUD para incrementar o contador de inimigos derrotados.
		var huds := get_tree().get_nodes_in_group("hud")
		for hud in huds:
			if hud.has_method("add_enemy_killed"):
				hud.add_enemy_killed()
		_spawn_coin_drops()
		died.emit()


## Derruba moedas em arco ao redor do ponto de morte (coleta por contato).
func _spawn_coin_drops() -> void:
	if coin_drop <= 0:
		return
	var parent := get_parent()
	if parent == null:
		return
	for i in coin_drop:
		var coin := COIN_SCRIPT.new()
		var spread := float(i) - float(coin_drop - 1) * 0.5
		coin.position = global_position + Vector2(spread * 36.0, -24.0 - absf(spread) * 10.0)
		parent.add_child(coin)


## Chamado pelo player quando o golpe é parryado.
func on_parried(perfect := false) -> void:
	if not alive:
		return
	if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
		_request_parried.rpc_id(1, perfect)
		return
	_apply_parried(perfect)
	AudioManager.play_sfx("enemy_parried")


@rpc("any_peer", "call_remote", "reliable")
func _request_parried(perfect: bool) -> void:
	if not multiplayer.is_server():
		return
	_apply_parried(perfect)


func _apply_parried(perfect: bool) -> void:
	if not alive:
		return
	_staggered = true
	_stagger_timer = DEFAULT_STAGGER_TIME * (1.5 if perfect else 1.0)
	_flash(Color(1.0, 0.8, 0.2))
	staggered.emit()
	parried.emit(perfect)


func _flash(color: Color) -> void:
	_flash_accum = 0.15
	# Subclasses podem sobrescrever para piscar o visual.


## Morre e emite died.
func _die() -> void:
	alive = false
	died.emit()
	queue_free()


## Dano de contato ao player (chamado por subclasses).
func _try_hit_player(player: Player, damage: float) -> void:
	if player == null:
		return
	for area in hitbox.get_overlapping_areas():
		if area.get_parent() == player:
			player.request_damage(damage)
			return
