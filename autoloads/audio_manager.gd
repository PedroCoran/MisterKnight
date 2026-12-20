extends Node
## AudioManager — SFX com pool de players (autoload).
## M1: sem assets de áudio ainda; a interface já está pronta para uso.
## Também garante os buses Music/SFX usados pelas configurações de volume.

const SFX_POOL_SIZE := 8

var _pool: Array[AudioStreamPlayer] = []


func _ready() -> void:
	ensure_buses()
	for _i in SFX_POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.bus = "SFX"
		add_child(player)
		_pool.append(player)


## Cria os buses Music/SFX se não existirem (idempotente; o layout padrão só tem Master).
func ensure_buses() -> void:
	for bus_name in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus_name) >= 0:
			continue
		AudioServer.add_bus()
		var index := AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, bus_name)
		AudioServer.set_bus_send(index, "Master")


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
