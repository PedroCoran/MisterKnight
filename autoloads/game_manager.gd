extends Node
## GameManager — estado global do jogo (autoload).
## M1: reiniciar cena e sair. Cresce com HUD, save e progresso nos próximos marcos.


func restart_scene() -> void:
	get_tree().reload_current_scene()


func quit_game() -> void:
	get_tree().quit()
