extends Node
## GameManager — estado global do jogo (autoload).
## Responsabilidades: saves (3 slots em user://saves), progresso da sessão,
## configurações (user://settings.cfg), reiniciar cena e sair.
## Formato do save (JSON):
##   { "version": 1, "slot": 1, "level": "res://...", "saved_at": <unix>, "playtime": <segundos> }

const MAIN_MENU_SCENE := "res://scenes/ui/main_menu.tscn"
const SAVE_SELECT_SCENE := "res://scenes/ui/save_select.tscn"
const SETTINGS_SCENE := "res://scenes/ui/settings_menu.tscn"
const MULTIPLAYER_MENU_SCENE := "res://scenes/ui/multiplayer_menu.tscn"
const DEFAULT_LEVEL := "res://scenes/world/room.tscn"

const MAX_SLOTS := 3
const SAVE_VERSION := 1
const SAVE_DIR := "user://saves"
const SETTINGS_PATH := "user://settings.cfg"
const INPUT_CONFIG_PATH := "user://input.cfg"

## Diretório temporário usado pelos testes automatizados.
## Em runtime normal permanece vazio e os saves continuam em SAVE_DIR.
var save_dir_override := ""

func save_root() -> String:
	return save_dir_override if not save_dir_override.is_empty() else SAVE_DIR

## Ações que o jogador pode remapear em Configurações → Controles.
const REBINDABLE_ACTIONS := [
	"move_left", "move_right", "jump", "dash", "attack", "parry", "interact", "pause",
]

## Slot carregado na sessão atual (0 = nenhum; ex.: rodando a fase direto do editor).
var current_slot := 0
## Total de moedas coletadas na sessão (persistido no save).
var coins := 0
## Total de inimigos derrotados na sessão (persistido no save).
var enemies_killed := 0
## Pontuação total da sessão (moedas + inimigos, persistido no save).
var score := 0
## IDs de baus ja abertos (para nao reaparecerem ao voltar na sala).
var opened_chests: Array[String] = []

## Gera um ID unico para um baú com base na sala e posicao.
func chest_id(room_id: String, position: Vector2) -> String:
	return "%s:%d:%d" % [room_id, int(position.x), int(position.y)]

## Verifica se um baú ja foi aberto.
func is_chest_opened(room_id: String, position: Vector2) -> bool:
	return opened_chests.has(chest_id(room_id, position))

## Marca um baú como aberto.
func mark_chest_opened(room_id: String, position: Vector2) -> void:
	var id := chest_id(room_id, position)
	if not opened_chests.has(id):
		opened_chests.append(id)

## Marca um baú como aberto usando o ID direto.
func mark_chest_opened_from_id(id: String) -> void:
	if not opened_chests.has(id):
		opened_chests.append(id)
## Modo da tela de saves: "new" (Novo Jogo) ou "load" (Selecionar Jogo).
var save_select_mode := "new"
## Configurações aplicadas em runtime (0..100 para volumes).
var settings := {
	"master": 80.0,
	"music": 80.0,
	"sfx": 80.0,
	"fullscreen": false,
	"vsync": true,
	"nickname": "Cavaleiro",
}

var _session_started_ms := 0


func _ready() -> void:
	AudioManager.ensure_buses()
	load_settings()
	apply_settings()
	load_input_bindings()


# ---------------------------------------------------------------- cenas

func restart_scene() -> void:
	get_tree().reload_current_scene()


func quit_game() -> void:
	save_progress()
	get_tree().quit()


## Esconde/mostra o cursor do mouse (no gameplay fica escondido).
func set_mouse_hidden(hidden: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN if hidden else Input.MOUSE_MODE_VISIBLE)


# ---------------------------------------------------------------- saves

func slot_path(slot: int) -> String:
	return "%s/slot_%d.json" % [save_root(), slot]


func slot_exists(slot: int) -> bool:
	return FileAccess.file_exists(slot_path(slot))


func load_slot_data(slot: int) -> Dictionary:
	if not slot_exists(slot):
		return {}
	var text := FileAccess.get_file_as_string(slot_path(slot))
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		return parsed
	return {}


func has_any_save() -> bool:
	for slot in range(1, MAX_SLOTS + 1):
		if slot_exists(slot):
			return true
	return false


## Slot salvo mais recentemente (para o botão "Continuar").
func latest_slot() -> int:
	var best := 0
	var best_time := -1.0
	for slot in range(1, MAX_SLOTS + 1):
		var data := load_slot_data(slot)
		if data.is_empty():
			continue
		var saved_at := float(data.get("saved_at", 0.0))
		if saved_at > best_time:
			best_time = saved_at
			best = slot
	return best


func delete_slot(slot: int) -> void:
	var dir := DirAccess.open(save_root())
	if dir != null:
		dir.remove(slot_path(slot).get_file())


func start_new_game(slot: int) -> void:
	current_slot = slot
	_session_started_ms = Time.get_ticks_msec()
	WorldState.enter(WorldState.START_ROOM)
	_write_slot(slot, {
		"version": SAVE_VERSION,
		"slot": slot,
		"level": DEFAULT_LEVEL,
		"room": WorldState.current_room,
		"coins": 0,
		"enemies_killed": 0,
		"score": 0,
		"opened_chests": [],
		"saved_at": Time.get_unix_time_from_system(),
		"playtime": 0.0,
	})
	SceneLoader.change_to(DEFAULT_LEVEL, 0.4)


func play_slot(slot: int) -> void:
	var data := load_slot_data(slot)
	if data.is_empty():
		return
	current_slot = slot
	_session_started_ms = Time.get_ticks_msec()
	coins = int(data.get("coins", 0))
	enemies_killed = int(data.get("enemies_killed", 0))
	score = int(data.get("score", 0))
	# O JSON devolve um Array genérico; convert para Array[String] (evita
	# erro de tipo ao atribuir a opened_chests: Array[String]).
	var raw_chests: Array = data.get("opened_chests", [])
	opened_chests.clear()
	for raw_id in raw_chests:
		opened_chests.append(str(raw_id))
	WorldState.enter(String(data.get("room", WorldState.START_ROOM)))
	SceneLoader.change_to(String(data.get("level", DEFAULT_LEVEL)), 0.4)


func continue_game() -> void:
	var slot := latest_slot()
	if slot > 0:
		play_slot(slot)


## Atualiza o save do slot atual com o tempo jogado nesta sessão.
func save_progress() -> void:
	if current_slot <= 0:
		return
	var data := load_slot_data(current_slot)
	if data.is_empty():
		data = {
			"version": SAVE_VERSION,
			"slot": current_slot,
			"level": DEFAULT_LEVEL,
			"playtime": 0.0,
		}
	if _session_started_ms > 0:
		data["playtime"] = float(data.get("playtime", 0.0)) + (Time.get_ticks_msec() - _session_started_ms) / 1000.0
		_session_started_ms = Time.get_ticks_msec()
	data["saved_at"] = Time.get_unix_time_from_system()
	data["room"] = WorldState.current_room
	data["coins"] = coins
	data["enemies_killed"] = enemies_killed
	data["score"] = score
	data["opened_chests"] = opened_chests
	_write_slot(current_slot, data)


## Salva e encerra a sessão de jogo (ao voltar ao menu).
func end_session() -> void:
	save_progress()
	_session_started_ms = 0


func _write_slot(slot: int, data: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(save_root())
	var file := FileAccess.open(slot_path(slot), FileAccess.WRITE)
	if file == null:
		push_error("GameManager: não foi possível escrever o save do slot %d" % slot)
		return
	file.store_string(JSON.stringify(data, "\t"))


## Texto amigável do save para a tela de seleção.
func slot_summary(slot: int) -> String:
	var data := load_slot_data(slot)
	if data.is_empty():
		return ""
	var saved_at := int(data.get("saved_at", 0))
	var dt := Time.get_datetime_dict_from_unix_time(saved_at)
	var date := "%02d/%02d/%04d  %02d:%02d" % [dt.day, dt.month, dt.year, dt.hour, dt.minute]
	var playtime := int(data.get("playtime", 0.0))
	var hours := playtime / 3600
	var minutes := (playtime % 3600) / 60
	return "%s\nTempo jogado: %02d:%02d" % [date, hours, minutes]


# ---------------------------------------------------------------- configurações

func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	settings["master"] = float(cfg.get_value("audio", "master", settings["master"]))
	settings["music"] = float(cfg.get_value("audio", "music", settings["music"]))
	settings["sfx"] = float(cfg.get_value("audio", "sfx", settings["sfx"]))
	settings["fullscreen"] = bool(cfg.get_value("video", "fullscreen", settings["fullscreen"]))
	settings["vsync"] = bool(cfg.get_value("video", "vsync", settings["vsync"]))
	settings["nickname"] = str(cfg.get_value("player", "nickname", settings["nickname"]))


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master", settings["master"])
	cfg.set_value("audio", "music", settings["music"])
	cfg.set_value("audio", "sfx", settings["sfx"])
	cfg.set_value("video", "fullscreen", settings["fullscreen"])
	cfg.set_value("video", "vsync", settings["vsync"])
	cfg.set_value("player", "nickname", settings["nickname"])
	cfg.save(SETTINGS_PATH)


func apply_settings() -> void:
	_set_bus_volume("Master", settings["master"])
	_set_bus_volume("Music", settings["music"])
	_set_bus_volume("SFX", settings["sfx"])

	if DisplayServer.get_name() == "headless":
		return
	var desired := DisplayServer.WINDOW_MODE_FULLSCREEN if settings["fullscreen"] else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != desired:
		DisplayServer.window_set_mode(desired)
	DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_ENABLED if settings["vsync"] else DisplayServer.VSYNC_DISABLED)


func _set_bus_volume(bus_name: String, value: float) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index < 0:
		return
	if value <= 0.0:
		AudioServer.set_bus_mute(index, true)
	else:
		AudioServer.set_bus_mute(index, false)
		AudioServer.set_bus_volume_db(index, linear_to_db(value / 100.0))


# ---------------------------------------------------------------- controles

## Aplica os binds salvos em user://input.cfg (se existirem).
func load_input_bindings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(INPUT_CONFIG_PATH) != OK:
		return
	var saved: Variant = cfg.get_value("input", "bindings", {})
	if saved is Dictionary:
		_apply_bindings(saved)


func save_input_bindings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("input", "bindings", _current_bindings())
	cfg.save(INPUT_CONFIG_PATH)


## Volta aos padrões do project.godot e apaga o arquivo de binds.
func reset_input_bindings() -> void:
	InputMap.load_from_project_settings()
	var dir := DirAccess.open("user://")
	if dir != null:
		dir.remove("input.cfg")


## Remapeia uma ação para um único evento. Se o evento já pertencia a outra
## ação remapeável, as duas trocam de bind (nenhuma fica sem controle).
func rebind_action(action: StringName, event: InputEvent) -> void:
	var previous := InputMap.action_get_events(action)
	for other in REBINDABLE_ACTIONS:
		if other == action:
			continue
		for other_event in InputMap.action_get_events(other):
			if not _events_match(other_event, event):
				continue
			InputMap.action_erase_event(other, other_event)
			if InputMap.action_get_events(other).is_empty() and not previous.is_empty():
				InputMap.action_add_event(other, previous[0])
			break
	InputMap.action_erase_events(action)
	InputMap.action_add_event(action, event)
	save_input_bindings()


## Texto amigável do bind atual (ex.: "A / ←" ou "Mouse esquerdo").
func action_binding_text(action: StringName) -> String:
	var parts := PackedStringArray()
	for event in InputMap.action_get_events(action):
		parts.append(event.as_text())
	return " / ".join(parts)


func _current_bindings() -> Dictionary:
	var bindings := {}
	for action in REBINDABLE_ACTIONS:
		var events := []
		for event in InputMap.action_get_events(action):
			var data := _event_to_data(event)
			if not data.is_empty():
				events.append(data)
		bindings[action] = events
	return bindings


func _apply_bindings(bindings: Dictionary) -> void:
	for action in bindings:
		if not InputMap.has_action(action):
			continue
		var events := []
		for data in bindings[action]:
			var event := _data_to_event(data)
			if event != null:
				events.append(event)
		if events.is_empty():
			continue  # nunca deixa uma ação sem controle
		InputMap.action_erase_events(action)
		for event in events:
			InputMap.action_add_event(action, event)


## Comparação tolerante: eventos recém-criados não têm device/modificadores.
func _events_match(a: InputEvent, b: InputEvent) -> bool:
	if a is InputEventKey and b is InputEventKey:
		return a.physical_keycode == b.physical_keycode
	if a is InputEventMouseButton and b is InputEventMouseButton:
		return a.button_index == b.button_index
	return a.is_match(b)


func _event_to_data(event: InputEvent) -> Dictionary:
	if event is InputEventKey:
		return {"kind": "key", "code": int(event.physical_keycode)}
	if event is InputEventMouseButton:
		return {"kind": "mouse", "code": int(event.button_index)}
	return {}


func _data_to_event(data: Dictionary) -> InputEvent:
	match String(data.get("kind", "")):
		"key":
			var key := InputEventKey.new()
			key.physical_keycode = int(data.get("code", 0))
			return key
		"mouse":
			var mouse := InputEventMouseButton.new()
			mouse.button_index = int(data.get("code", 0))
			return mouse
	return null
