extends Control
## Menu multijogador: apelido, criar sala (host) ou entrar por IP na LAN.
## O host inicia a partida quando quiser; o cliente só espera.

const DEFAULT_IP := "127.0.0.1"

@onready var nickname_edit: LineEdit = $Center/Panel/VBox/NickRow/NicknameEdit
@onready var ip_edit: LineEdit = $Center/Panel/VBox/IpRow/IpEdit
@onready var host_button: Button = $Center/Panel/VBox/Buttons/HostButton
@onready var join_button: Button = $Center/Panel/VBox/Buttons/JoinButton
@onready var start_button: Button = $Center/Panel/VBox/Buttons/StartButton
@onready var status_label: Label = $Center/Panel/VBox/Status
@onready var players_label: Label = $Center/Panel/VBox/PlayerList
@onready var back_button: Button = $Center/Panel/VBox/BackButton


func _ready() -> void:
	theme = UiTheme.build()
	GameManager.set_mouse_hidden(false)
	UiSound.attach(self)

	nickname_edit.text = Network.nickname
	ip_edit.text = DEFAULT_IP
	start_button.disabled = true

	Network.players_changed.connect(_refresh)
	Network.connection_failed.connect(_on_connection_failed)
	Network.server_disconnected.connect(_on_server_disconnected)
	nickname_edit.text_changed.connect(_on_nickname_changed)

	_refresh()
	back_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()


func _on_nickname_changed(text: String) -> void:
	Network.nickname = text.strip_edges().left(16)
	GameManager.settings["nickname"] = Network.nickname


func _persist_nickname() -> void:
	if Network.nickname.is_empty():
		Network.nickname = "Cavaleiro"
	GameManager.settings["nickname"] = Network.nickname
	GameManager.save_settings()


func _on_host_pressed() -> void:
	_persist_nickname()
	var err := Network.host()
	if err != OK:
		status_label.text = "Não foi possível criar a sala (porta %d ocupada?)." % Network.DEFAULT_PORT
		return
	host_button.disabled = true
	join_button.disabled = true
	start_button.disabled = false
	_refresh()


func _on_join_pressed() -> void:
	_persist_nickname()
	var address := ip_edit.text.strip_edges()
	if address.is_empty():
		status_label.text = "Digite o IP do host."
		return
	var err := Network.join(address)
	if err != OK:
		status_label.text = "IP inválido: %s" % address
		return
	join_button.disabled = true
	host_button.disabled = true
	status_label.text = "Conectando em %s..." % address


func _on_start_pressed() -> void:
	Network.start_game()


func _on_back_pressed() -> void:
	_persist_nickname()
	Network.leave()
	SceneLoader.change_to(GameManager.MAIN_MENU_SCENE, 0.3)


func _on_connection_failed() -> void:
	host_button.disabled = false
	join_button.disabled = false
	status_label.text = "Falha na conexão. Confira o IP e se o host criou a sala."


func _on_server_disconnected() -> void:
	host_button.disabled = false
	join_button.disabled = false
	start_button.disabled = true
	status_label.text = "Conexão encerrada."
	players_label.text = ""


func _refresh() -> void:
	var lines := PackedStringArray()
	for id in Network.players:
		var nick := str(Network.players[id])
		if id == multiplayer.get_unique_id():
			nick += "  (você)"
		lines.append(nick)
	players_label.text = "\n".join(lines)

	if Network.is_host:
		var addresses := Network.local_addresses()
		var ip_hint := ", ".join(addresses) if not addresses.is_empty() else "localhost"
		if Network.players.size() < Network.MAX_PLAYERS:
			_set_status("Sala criada. Seu IP: %s\nAguardando o outro jogador..." % ip_hint)
		else:
			_set_status("Sala criada (%d/%d). Pronto para iniciar!" % [Network.players.size(), Network.MAX_PLAYERS])
	elif Network.is_online():
		_set_status("Conectado. Aguardando o host iniciar a partida...")
		start_button.disabled = true


func _set_status(text: String) -> void:
	status_label.text = text
