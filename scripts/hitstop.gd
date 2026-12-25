class_name HitStop
extends Node
## HitStop — congela o jogo por uma fração de segundo para dar impacto
## em acertos e parries. Usa time_scale da árvore (não pausa, para não
## bloquear tweens de feedback visual).
##
## Uso:
##   HitStop.stop(0.08)  # congela 80 ms
##   HitStop.stop(0.06, "parry")  # hitstop maior para parry

var _stop_timer := 0.0
var _normal_time_scale := 1.0


func _process(delta: float) -> void:
	if _stop_timer > 0.0:
		_stop_timer = maxf(0.0, _stop_timer - delta)
		if _stop_timer <= 0.0:
			get_tree().time_scale = _normal_time_scale


## Congela o jogo por `duration` segundos. Chamadas enquanto está ativo
## estendem o tempo (não resetam).
func stop(duration: float, _label: String = "") -> void:
	if duration <= 0.0:
		return
	_normal_time_scale = get_tree().time_scale
	get_tree().time_scale = 0.0
	_stop_timer = maxf(_stop_timer, duration)


func is_stopped() -> bool:
	return _stop_timer > 0.0
