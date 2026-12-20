extends Node
## AudioManager — SFX com pool de players (autoload).
## M1: sem assets de áudio ainda; a interface já está pronta para uso.

const SFX_POOL_SIZE := 8

var _pool: Array[AudioStreamPlayer] = []


func _ready() -> void:
	for _i in SFX_POOL_SIZE:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_pool.append(player)


func play_sfx(stream: AudioStream) -> void:
	if stream == null:
		return
	for player in _pool:
		if not player.playing:
			player.stream = stream
			player.play()
			return
	# Pool cheio: reaproveita o primeiro (SFX mais antigos são os menos importantes)
	_pool[0].stream = stream
	_pool[0].play()
