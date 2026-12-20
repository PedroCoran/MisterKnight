extends Node
## GameManager — estado global do jogo (autoload).
## Responsabilidades: saves (3 slots em user://saves), progresso da sessão,
## configurações (user://settings.cfg), reiniciar cena e sair.
## Formato do save (JSON):
##   { "version": 1, "slot": 1, "level": "res://...", "saved_at": <unix>, "playtime": <segundos> }

const MAIN_MENU_SCENE := "res://scenes/ui/main_menu.tscn"
const SAVE_SELECT_SCENE := "res://scenes/ui/save_select.tscn"
const SETTINGS_SCENE := "res://scenes/ui/settings_menu.tscn"
const DEFAULT_LEVEL := "res://scenes/levels/level_00.tscn"

const MAX_SLOTS := 3
const SAVE_VERSION := 1
const SAVE_DIR := "user://saves"
const SETTINGS_PATH := "user://settings.cfg"

## Slot carregado na sessão atual (0 = nenhum; ex.: rodando a fase direto do editor).
var current_slot := 0
## Modo da tela de saves: "new" (Novo Jogo) ou "load" (Selecionar Jogo).
var save_select_mode := "new"
## Configurações aplicadas em runtime (0..100 para volumes).
var settings := {
	"master": 80.0,
	"music": 80.0,
	"sfx": 80.0,
	"fullscreen": false,
	"vsync": true,
}

var _session_started_ms := 0


func _ready() -> void:
	AudioManager.ensure_buses()
	load_settings()
	apply_settings()


# ---------------------------------------------------------------- cenas

func restart_scene() -> void:
	get_tree().reload_current_scene()


func quit_game() -> void:
	save_progress()
	get_tree().quit()


# ---------------------------------------------------------------- saves

func slot_path(slot: int) -> String:
	return "%s/slot_%d.json" % [SAVE_DIR, slot]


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
	var dir := DirAccess.open(SAVE_DIR)
	if dir != null:
		dir.remove(slot_path(slot).get_file())


func start_new_game(slot: int) -> void:
	current_slot = slot
	_session_started_ms = Time.get_ticks_msec()
	_write_slot(slot, {
		"version": SAVE_VERSION,
		"slot": slot,
		"level": DEFAULT_LEVEL,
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
	_write_slot(current_slot, data)


## Salva e encerra a sessão de jogo (ao voltar ao menu).
func end_session() -> void:
	save_progress()
	_session_started_ms = 0


func _write_slot(slot: int, data: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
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


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master", settings["master"])
	cfg.set_value("audio", "music", settings["music"])
	cfg.set_value("audio", "sfx", settings["sfx"])
	cfg.set_value("video", "fullscreen", settings["fullscreen"])
	cfg.set_value("video", "vsync", settings["vsync"])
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
