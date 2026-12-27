extends CanvasLayer
## HUD do jogo: barra de HP (3 HP) usando os sprites full/empty/regen,
## flash de dano, shake da barra e tela de game over.
## Sprites: hp_bar_full = vida cheia (vermelho), hp_bar_empty = trecho perdido
## (cinza), hp_bar_regen = trecho em recuperação (dourado).
## O jogador é encontrado pelo grupo "player" (docs/03: sem caminho global).

# ==============================================================================
# BARRA DE VIDA — CONFIGURAÇÃO FÁCIL DE MODIFICAR
# Altere os valores abaixo para ajustar a barra rapidamente.
# ==============================================================================

# Posição da barra na tela (x, y em pixels)
const BAR_POSITION := Vector2(48, 40)

# Tamanho interno da barra (largura, altura em pixels).
# Deve bater com a área interna real do FillClip (922x126 menos borda de 6px = 910x114),
# senão a barra vermelha não enche até o fim.
const BAR_SIZE := Vector2(910, 114)

# Cores da barra (R, G, B, A)
const COLOR_FULL := Color(0.694, 0.243, 0.325, 1)      # vermelho (vida cheia)
const COLOR_EMPTY := Color(0.2, 0.235, 0.341, 1)       # cinza escuro (vida vazia)
const COLOR_REGEN := Color(1.0, 0.8, 0.2, 1)           # dourado (regenerando)
const COLOR_FLASH := Color(0.694, 0.243, 0.325, 0.22)  # flash ao tomar dano

# Área interna da barra dentro do PNG de 922x126 (borda de 6 px fica de fora).
const INNER_RECT := Rect2(6, 6, BAR_SIZE.x, BAR_SIZE.y)

# Método para alterar a cor da barra de vida rapidamente (ex: mudar para verde quando estiver regenerando)
func set_bar_color(new_color: Color) -> void:
	fill_texture.modulate = new_color

@onready var hp_bar: Control = $HpBar
@onready var fill_clip: Control = $HpBar/FillClip
@onready var fill_texture: TextureRect = $HpBar/FillClip/Full
@onready var regen_clip: Control = $HpBar/RegenClip
@onready var regen_texture: TextureRect = $HpBar/RegenClip/Regen
@onready var damage_flash: ColorRect = $DamageFlash
@onready var game_over: Control = $GameOver
@onready var retry_button: Button = $GameOver/Center/VBox/RetryButton
@onready var coin_label: Label = $CoinLabel
@onready var enemies_label: Label = $EnemiesLabel
@onready var score_label: Label = $ScoreLabel
@onready var playtime_label: Label = $PlaytimeLabel
@onready var tip_label: Label = $TipLabel

var player: Player
var _time := 0.0
var _session_start_time := 0.0
var coins := 0
var enemies_killed := 0


func _update_score_label() -> void:
	var score := coins * 10 + enemies_killed * 50
	GameManager.score = score
	score_label.text = "Pontuação: %d" % score


## Mostra uma dica de controle na tela por alguns segundos (apenas na primeira sala).
func _show_tip() -> void:
	var tips := [
		"Use as setas / WASD para mover e ESPAÇO para pular.",
		"Pressione ATAQUE para golpear e PARRY para desviar golpes inimigos.",
		"Parry perfeito (no último instante) deixa o inimigo vulnerável por mais tempo.",
		"Colete moedas e derrote inimigos para aumentar sua pontuação.",
		"Baús contêm moedas valiosas. Aproxime-se e pressione INTERAGIR para abrir.",
	]
	tip_label.text = tips[0]
	tip_label.visible = true
	var t := create_tween()
	t.tween_interval(4.0)
	t.tween_property(tip_label, "modulate:a", 0.0, 1.0)
	t.tween_callback(func(): tip_label.visible = false)


## Atualiza o tempo de jogo no HUD.
func _update_playtime() -> void:
	var elapsed := Time.get_ticks_msec() / 1000.0 - _session_start_time
	var m := int(elapsed / 60.0)
	var s := int(fmod(elapsed, 60.0))
	playtime_label.text = "Tempo: %d:%02d" % [m, s]


func add_coins(amount: int) -> void:
	coins += amount
	GameManager.coins = coins
	coin_label.text = str(coins)
	_update_score_label()


func add_enemy_killed() -> void:
	enemies_killed += 1
	GameManager.enemies_killed = enemies_killed
	enemies_label.text = "Inimigos: %d" % enemies_killed
	_update_score_label()


func _ready() -> void:
	add_to_group("hud")
	coins = GameManager.coins
	coin_label.text = str(coins)
	enemies_killed = GameManager.enemies_killed
	enemies_label.text = "Inimigos: %d" % enemies_killed
	_update_score_label()
	_session_start_time = Time.get_ticks_msec() / 1000.0
	game_over.visible = false
	# Mostra dicas só na primeira sala (sem moedas e sem inimigos mortos ainda).
	if GameManager.coins == 0 and GameManager.enemies_killed == 0:
		_show_tip()
	game_over.theme = UiTheme.build()
	damage_flash.color.a = 0.0
	UiSound.attach(self)
	GameManager.set_mouse_hidden(true)
	call_deferred("_connect_player")


func _connect_player() -> void:
	# em multiplayer cada peer tem um player: o HUD segue o local
	for node in get_tree().get_nodes_in_group("player"):
		var candidate := node as Player
		if candidate != null and candidate.is_multiplayer_authority():
			player = candidate
			break
	if player == null:
		return
	player.damaged.connect(_on_player_damaged)
	player.died.connect(_on_player_died)
	_update_bar()


func _process(delta: float) -> void:
	_time += delta
	if player != null and is_instance_valid(player):
		_update_bar()
		regen_clip.modulate.a = 0.55 + 0.3 * sin(_time * 7.0)
	var elapsed := Time.get_ticks_msec() / 1000.0 - _session_start_time
	var m := int(elapsed / 60.0)
	var s := int(fmod(elapsed, 60.0))
	playtime_label.text = "Tempo: %d:%02d" % [m, s]


func _update_bar() -> void:
	var ratio := clampf(player.health / player.MAX_HEALTH, 0.0, 1.0)
	fill_clip.size.x = INNER_RECT.size.x * ratio

	var regen_amount := player.regen_amount() if player.is_regenerating() else 0.0
	var regen_ratio := clampf(regen_amount / player.MAX_HEALTH, 0.0, 1.0 - ratio)
	regen_clip.visible = regen_ratio > 0.001
	regen_clip.position.x = INNER_RECT.position.x + INNER_RECT.size.x * ratio
	regen_clip.size.x = INNER_RECT.size.x * regen_ratio
	regen_texture.position.x = -regen_clip.position.x


func _on_player_damaged(_amount: float) -> void:
	damage_flash.color = COLOR_FLASH
	var tween := create_tween()
	tween.tween_property(damage_flash, "color:a", 0.0, 0.35)

	var shake := create_tween()
	for _i in 3:
		shake.tween_property(hp_bar, "position:x", BAR_POSITION.x + 8.0, 0.05)
		shake.tween_property(hp_bar, "position:x", BAR_POSITION.x - 8.0, 0.05)
	shake.tween_property(hp_bar, "position:x", BAR_POSITION.x, 0.05)


func _on_player_died() -> void:
	await get_tree().create_timer(0.6).timeout
	_show_game_over()


func _show_game_over() -> void:
	GameManager.set_mouse_hidden(false)
	game_over.visible = true
	game_over.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(game_over, "modulate:a", 1.0, 0.4)
	retry_button.grab_focus()


func _on_retry_pressed() -> void:
	GameManager.save_progress()
	SceneLoader.restart()


func _on_menu_pressed() -> void:
	GameManager.end_session()
	SceneLoader.change_to(GameManager.MAIN_MENU_SCENE)
