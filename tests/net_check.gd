extends Node
## Teste de rede LAN em 2 processos (conexão + início de partida):
##   godot --headless --path . res://tests/net_check.tscn -- host
##   godot --headless --path . res://tests/net_check.tscn -- client


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.has("host"):
		_add_checker(7.0)
		Network.nickname = "HostTeste"
		print("HOST criou sala: ", error_string(Network.host()))
		await get_tree().create_timer(2.0).timeout
		print("HOST iniciando partida com players=", Network.players)
		Network.start_game()
	elif args.has("client"):
		_add_checker(5.0)
		Network.nickname = "ClienteTeste"
		await get_tree().create_timer(0.5).timeout
		print("CLIENT entrou: ", error_string(Network.join("127.0.0.1")))
	else:
		print("use -- host ou -- client")
		get_tree().quit(1)


func _add_checker(wait: float) -> void:
	var checker := Node.new()
	checker.name = "NetChecker"
	checker.set_script(preload("res://tests/net_checker.gd"))
	checker.set_meta("wait", wait)
	get_tree().root.add_child.call_deferred(checker)
