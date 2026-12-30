extends Node
## AudioManager — SFX com pool de players + PADRÃO ROUND ROBIN (autoload).
##
## ROUND ROBIN: todo tipo de SFX (ex.: "parry", "attack", "hurt") pode ter
## várias variantes (parry_01, parry_02, parry_03 ...). O AudioManager mantém
## um índice por tipo e avança a cada chamada, tocando uma variante diferente
## a cada vez. Isso evita o efeito "metralhadora" de o mesmo som se repetir
## idêntico em sequência (golpes rápidos, passos, parries).
##
## Uso:
##   AudioManager.play_sfx("parry")           -> toca parry_01, depois parry_02, depois parry_03, volta ao 01...
##   AudioManager.play_sfx("parry", force=2)  -> força a variante 2 (índice baseado em 1)
##   AudioManager.play_sfx_random("parry")    -> variante aleatória (ignora o round robin)
##
## M2: assets de áudio em assets/audio/sfx/ (nome padrão: <tipo>_NN.wav, ex.: parry_01.wav).
## Os .import devem ser commitados junto com os assets.

const SFX_POOL_SIZE := 12

## Cooldown mínimo (segundos) entre trocas de música, para não ficar
## repetitivo/chato. Ignorado com force=true.
const MUSIC_COOLDOWN := 12.0

## Diretório base dos SFX.
const SFX_DIR := "res://assets/audio/sfx/"
## Extensão dos arquivos de áudio.
const SFX_EXT := ".wav"
## Número máximo de variantes por tipo (busca _01 .. _NN até não encontrar mais).
const MAX_VARIANTS := 8

var _pool: Array[AudioStreamPlayer] = []
## Índice atual de round robin por tipo de SFX (ex.: {"parry": 0, "attack": 1}).
var _rr_index: Dictionary = {}
## Cache de streams já carregados por tipo (ex.: {"parry": [stream01, stream02, ...]}).
var _streams_cache: Dictionary = {}
## Stream de música atualmente tocando (para não reencaminhar o mesmo).
var _current_music_stream: AudioStream = null
## Momento (segundos) da última troca de música (controla o MUSIC_COOLDOWN).
var _last_music_time: float = 0.0

signal sfx_played(type: String, variant: int)


func _ready() -> void:
	ensure_buses()
	for _i in SFX_POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.bus = "SFX"
		add_child(player)
		_pool.append(player)


## Libera playback e referências de áudio antes do encerramento do processo.
## Sem isso, a música em MP3 mantinha um AudioStreamPlayback órfão no smoke test.
func _exit_tree() -> void:
	for child in get_children():
		if child is AudioStreamPlayer:
			var player := child as AudioStreamPlayer
			player.stop()
			player.stream = null
			player.free()
	_pool.clear()
	_streams_cache.clear()
	_current_music_stream = null


## Cria os buses Music/SFX se não existirem (idempotente).
func ensure_buses() -> void:
	for bus_name in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus_name) >= 0:
			continue
		AudioServer.add_bus()
		var index := AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, bus_name)
		AudioServer.set_bus_send(index, "Master")


## Retorna a lista de streams de um tipo de SFX, carregando do disco na primeira vez.
func _variants(type: String) -> Array[AudioStream]:
	if _streams_cache.has(type):
		return _streams_cache[type]

	var variants: Array[AudioStream] = []
	for n in range(1, MAX_VARIANTS + 1):
		var path := "%s%s_%02d%s" % [SFX_DIR, type, n, SFX_EXT]
		if not FileAccess.file_exists(path):
			break
		var stream: AudioStream = load(path)
		if stream != null:
			variants.append(stream)

	# Se não encontrou nenhuma variante, tenta o arquivo sem número (<type>.wav) como fallback.
	if variants.is_empty():
		var fallback := "%s%s%s" % [SFX_DIR, type, SFX_EXT]
		if FileAccess.file_exists(fallback):
			var stream := load(fallback)
			if stream != null:
				variants.append(stream)

	_streams_cache[type] = variants
	return variants


## Toca um SFX usando round robin. Avança o índice do tipo para a próxima variante.
## Se `force` for informado (1-based), toca aquela variante específica e define o índice.
func play_sfx(type: String, force: int = -1, volume_scale: float = 1.0, pitch_scale: float = 1.0) -> void:
	var variants := _variants(type)
	if variants.is_empty():
		push_warning("AudioManager: sem variantes de SFX para '%s' em %s" % [type, SFX_DIR])
		return

	var idx: int
	if force > 0:
		idx = clamp(force - 1, 0, variants.size() - 1)
		_rr_index[type] = idx  # define o índice para a próxima chamada normal continuar daqui
	else:
		var current: int = _rr_index.get(type, 0)
		idx = clamp(current, 0, variants.size() - 1)
		# avança para a próxima (round robin)
		_rr_index[type] = (idx + 1) % variants.size()

	_play_stream(variants[idx], volume_scale, pitch_scale)
	sfx_played.emit(type, idx + 1)


## Toca uma variante aleatória do tipo (ignora o round robin).
func play_sfx_random(type: String, volume_scale: float = 1.0, pitch_scale: float = 1.0) -> void:
	var variants := _variants(type)
	if variants.is_empty():
		push_warning("AudioManager: sem variantes de SFX para '%s'" % type)
		return
	var idx := randi_range(0, variants.size() - 1)
	_play_stream(variants[idx], volume_scale, pitch_scale)
	sfx_played.emit(type, idx + 1)


## Toca um stream direto (usado internamente e por outros sistemas).
func play_stream(stream: AudioStream, volume_scale: float = 1.0, pitch_scale: float = 1.0) -> void:
	if stream == null:
		return
	_play_stream(stream, volume_scale, pitch_scale)


func _play_stream(stream: AudioStream, volume_scale: float, pitch_scale: float) -> void:
	var volume_db := -80.0 if volume_scale <= 0.0 else linear_to_db(clampf(volume_scale, 0.0, 1.0))
	for player in _pool:
		if not player.playing:
			player.stream = stream
			player.volume_db = volume_db
			player.pitch_scale = pitch_scale
			player.play()
			return
	# Pool cheio: reaproveita o player mais antigo (menos importante).
	var player: AudioStreamPlayer = _pool[0]
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch_scale
	player.play()


## Reinicia o índice de round robin de um tipo (ou de todos, se omitido).
func reset_rr(type: String = "") -> void:
	if type == "":
		_rr_index.clear()
	elif _rr_index.has(type):
		_rr_index.erase(type)


## Toca música no bus Music (loopável).
## - `fade_in`: segundos de entrada suave (volume sobe do silêncio). 0 = sem fade.
## - `force`: ignora o MUSIC_COOLDOWN e troca mesmo se já estiver tocando.
## Respeita o MUSIC_COOLDOWN para não trocar de música o tempo todo.
func play_music(stream: AudioStream, volume_scale: float = 1.0, fade_in: float = 1.0, force: bool = false) -> void:
	if stream == null:
		return
	if not force and stream == _current_music_stream:
		return  # já está tocando esta música
	var now := Time.get_ticks_msec() / 1000.0
	if not force and _last_music_time > 0.0 and now - _last_music_time < MUSIC_COOLDOWN:
		return  # cooldown: evita trocas de música muito frequentes
	_current_music_stream = stream
	_last_music_time = now
	var index := AudioServer.get_bus_index("Music")
	if index < 0:
		ensure_buses()
		index = AudioServer.get_bus_index("Music")
	var player: AudioStreamPlayer
	for child in get_children():
		if child is AudioStreamPlayer and child.bus == "Music" and child.has_meta("_music_player"):
			player = child
			break
	if player == null:
		player = AudioStreamPlayer.new()
		player.bus = "Music"
		player.set_meta("_music_player", true)
		add_child(player)
	player.stream = stream
	_set_stream_loop(stream)
	var target_db := -80.0 if volume_scale <= 0.0 else linear_to_db(clampf(volume_scale, 0.0, 1.0))
	if fade_in > 0.0:
		player.volume_db = -80.0
		player.play()
		var t := create_tween()
		t.tween_property(player, "volume_db", target_db, fade_in).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	else:
		player.volume_db = target_db
		player.play()


## Para a música com saída suave (fade out).
## - `fade_out`: segundos de saída suave (volume desce até silenciar e para). 0 = para imediatamente.
func stop_music(fade_out: float = 1.0) -> void:
	for child in get_children():
		if child is AudioStreamPlayer and child.has_meta("_music_player"):
			var player: AudioStreamPlayer = child
			if not player.playing:
				continue
			if fade_out > 0.0:
				var t := create_tween()
				t.tween_property(player, "volume_db", -80.0, fade_out)
				t.tween_callback(func(): player.stop())
				t.tween_callback(func(): _current_music_stream = null)
			else:
				player.stop()
				player.stream = null
				_current_music_stream = null
			break


## Habilita o loop no próprio stream (o AudioStreamPlayer não tem `loop`;
## quem faz o loop é o stream: WAV usa loop_mode, MP3 usa `loop`).
func _set_stream_loop(stream: AudioStream) -> void:
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true


## Aplica o volume salvo do bus SFX (chamado pelo GameManager).
func set_sfx_volume(value: float) -> void:
	_set_bus_volume("SFX", value)


func set_music_volume(value: float) -> void:
	_set_bus_volume("Music", value)


func _set_bus_volume(bus_name: String, value: float) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index < 0:
		return
	if value <= 0.0:
		AudioServer.set_bus_mute(index, true)
	else:
		AudioServer.set_bus_mute(index, false)
		AudioServer.set_bus_volume_db(index, linear_to_db(clampf(value, 0.0, 100.0) / 100.0))


## Quantas variantes estão carregadas para um tipo (útil para UI/depuracao).
func variant_count(type: String) -> int:
	return _variants(type).size()
