extends Node
## Nó persistente do teste de rede: confere a cena do jogo depois do início.


func _ready() -> void:
	var wait := float(get_meta("wait", 5.0))
	await get_tree().create_timer(wait).timeout
	var scene := get_tree().current_scene
	if scene == null or scene.name != "Level00":
		print("CHECKER: cena inesperada: ", scene.name if scene != null else "null")
	else:
		var players := scene.get_node_or_null("Players")
		print("CHECKER: jogadores na cena = ", players.get_child_count() if players != null else -1)
		if players != null:
			for child in players.get_children():
				print("  player ", child.name, " autoridade=", child.get_multiplayer_authority(),
					" dono_local=", child.is_multiplayer_authority())
	get_tree().quit()
