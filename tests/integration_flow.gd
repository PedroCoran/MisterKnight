extends Node
## Teste headless do fluxo principal de cenas.
## Valida splash -> menu -> seleção de save -> sala jogável, sem depender de
## input físico ou de saves existentes na máquina.

const BOOT_SPLASH := "res://scenes/ui/boot_splash.tscn"
const MAIN_MENU := "res://scenes/ui/main_menu.tscn"
const SAVE_SELECT := "res://scenes/ui/save_select.tscn"
const ROOM := "res://scenes/world/room.tscn"
const TIMEOUT_FRAMES := 240

var _failures: Array[String] = []


func _ready() -> void:
	# O harness é a cena inicial, mas precisa sobreviver às trocas que valida.
	call_deferred("_detach_and_run")


func _detach_and_run() -> void:
	var tree := get_tree()
	var parent := get_parent()
	if parent != null:
		parent.remove_child(self)
	tree.root.add_child(self)
	tree.current_scene = null
	await _run_flow()
	if _failures.is_empty():
		print("INTEGRATION FLOW: OK")
		get_tree().quit(0)
	else:
		for failure in _failures:
			printerr("INTEGRATION FLOW FALHOU: ", failure)
		get_tree().quit(1)


func _run_flow() -> void:
	# O teste inicia durante _ready da cena de harness; adiar a troca evita
	# remover o harness enquanto o SceneTree ainda o está adicionando.
	get_tree().call_deferred("change_scene_to_file", BOOT_SPLASH)
	await _wait_for_scene(BOOT_SPLASH)
	_check(get_tree().current_scene != null, "splash deveria instanciar")

	# Pula a duração audiovisual no teste; o runtime real continua com a
	# sequência temporizada e com o skip por tecla/clique.
	get_tree().current_scene.call("_finish")
	await SceneLoader.transition_finished
	await _wait_for_scene(MAIN_MENU)
	_check(get_tree().current_scene.find_child("NewGameButton", true, false) != null,
		"menu principal deveria expor Novo Jogo")

	get_tree().current_scene.call("_on_new_game_pressed")
	await SceneLoader.transition_finished
	await _wait_for_scene(SAVE_SELECT)
	_check(GameManager.save_select_mode == "new",
		"Novo Jogo deveria abrir seleção no modo new")

	# A criação do save já é coberta pelo smoke test. Aqui usamos a mesma
	# transição de cena sem escrever em user://, para que este teste seja seguro
	# quando alguém o executar fora do runner automatizado.
	SceneLoader.change_to(GameManager.DEFAULT_LEVEL, 0.0)
	await SceneLoader.transition_finished
	await _wait_for_scene(ROOM)
	_check(get_tree().get_first_node_in_group("player") != null,
		"sala jogável deveria instanciar o jogador")
	_check(not WorldState.current_room.is_empty(),
		"sala jogável deveria carregar uma sala atual")


func _wait_for_scene(expected_path: String) -> void:
	for _i in TIMEOUT_FRAMES:
		await get_tree().process_frame
		var current := get_tree().current_scene
		if current != null and current.scene_file_path == expected_path:
			return
	_failures.append("timeout esperando %s (atual: %s)" % [expected_path, _current_scene_path()])


func _current_scene_path() -> String:
	var current := get_tree().current_scene
	return current.scene_file_path if current != null else "<null>"


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
