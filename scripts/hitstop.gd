extends Node
## HitStop — congela o jogo por uma fração de segundo para dar impacto
## em acertos e parries. Usa time_scale da árvore (não pausa, para não
## bloquear tweens de feedback visual).
## Registrado como autoload "HitStop" em project.godot.
##
## Uso:
##   HitStop.stop(0.08)  # congela 80 ms

var _stop_timer := 0.0
var _normal_time_scale := 1.0
var _last_usec := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_last_usec = Time.get_ticks_usec()

func _process(_delta: float) -> void:
	var now_usec := Time.get_ticks_usec()
	var real_delta := (now_usec - _last_usec) / 1_000_000.0
	_last_usec = now_usec
	if _stop_timer > 0.0:
		_stop_timer = maxf(0.0, _stop_timer - real_delta)
		if _stop_timer <= 0.0:
			Engine.time_scale = _normal_time_scale


## Congela o jogo por `duration` segundos. Chamadas enquanto está ativo
## estendem o tempo (não resetam).
func stop(duration: float, _label: String = "") -> void:
	if duration <= 0.0:
		return
	if _stop_timer <= 0.0:
		_normal_time_scale = Engine.time_scale
	Engine.time_scale = 0.0
	_stop_timer = maxf(_stop_timer, duration)


func is_stopped() -> bool:
	return _stop_timer > 0.0
