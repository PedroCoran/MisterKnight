extends Node
## Smoke test headless: vida/dano do jogador, contato com o dummy, regeneração
## e ida-e-volta de save.
## Rodar: godot --headless --path . res://tests/smoke_test.tscn
## Sai com código 0 se tudo passar, 1 se algo falhar.

const TEST_SLOT := 3  # slot alto para não encostar em saves reais (o teste apaga depois)

var _failures: Array[String] = []


func _ready() -> void:
	await get_tree().process_frame
	await _test_player_damage()
	await _test_parry()
	await _test_attack()
	await _test_enemy_strike_damage()
	_test_world_map_locks()
	await _test_crafted_rooms()
	await _test_crafted_extras()
	await _test_saves()
	if _failures.is_empty():
		print("SMOKE TEST: OK")
		get_tree().quit(0)
	else:
		for failure in _failures:
			printerr("SMOKE TEST FALHOU: ", failure)
		get_tree().quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _test_player_damage() -> void:
	var player: Player = preload("res://scenes/player/player.tscn").instantiate()
	add_child(player)
	await get_tree().physics_frame

	_check(is_equal_approx(player.health, 3.0), "vida inicial deveria ser 3.0, veio %.2f" % player.health)

	player.take_damage(0.5, null)
	_check(is_equal_approx(player.health, 2.5), "após 0.5 de dano a vida deveria ser 2.5, veio %.2f" % player.health)
	_check(player.invuln_timer > 0.0, "i-frames deveriam estar ativos após o dano")

	player.take_damage(0.5, null)
	_check(is_equal_approx(player.health, 2.5), "dano durante i-frames deveria ser ignorado")

	# sem pulo duplo: o primeiro pulo funciona, o segundo (no ar) não
	player.velocity = Vector2.ZERO
	player.coyote_timer = 0.1
	player.jump_buffer_timer = 0.1
	_check(player.try_jump(), "primeiro pulo deveria funcionar")
	player.jump_buffer_timer = 0.1
	_check(not player.try_jump(), "segundo pulo no ar deveria ser negado")

	# regeneração: sem dano e sem espera, a vida deve voltar
	player.invuln_timer = 0.0
	player.regen_delay_timer = 0.0
	var before_regen := player.health
	for _i in 30:
		await get_tree().physics_frame
	_check(player.health > before_regen, "regeneração deveria recuperar vida (antes %.2f, depois %.2f)" % [before_regen, player.health])

	# zera a invulnerabilidade e mata
	for _i in 6:
		player.invuln_timer = 0.0
		player.take_damage(0.5, null)
	_check(is_equal_approx(player.health, 0.0), "vida deveria chegar a 0, veio %.2f" % player.health)
	_check(not player.alive, "jogador deveria estar morto com 0 de vida")

	player.queue_free()


func _test_parry() -> void:
	var player: Player = preload("res://scenes/player/player.tscn").instantiate()
	add_child(player)
	await get_tree().physics_frame

	player.state_machine.transition(&"parry")
	var health_before := player.health
	player.take_damage(0.5, null)
	_check(is_equal_approx(player.health, health_before), "parry deveria anular o dano")

	player.queue_free()
	await get_tree().process_frame


func _test_attack() -> void:
	var level: Node = preload("res://scenes/levels/level_00.tscn").instantiate()
	add_child(level)
	await get_tree().physics_frame

	var player: Player = get_tree().get_first_node_in_group("player") as Player
	var dummy: Dummy = level.get_node("Dummy")
	dummy.set_physics_process(false)  # sem contra-ataque durante o teste
	player.global_position = dummy.global_position + Vector2(-90, 0)
	player.facing = 1
	player._update_flip()
	var dummy_health := dummy.health

	player.state_machine.transition(&"attack")
	for _i in 50:
		await get_tree().physics_frame

	_check(dummy.health < dummy_health,
		"ataque deveria tirar vida do dummy (antes %.1f, depois %.1f)" % [dummy_health, dummy.health])

	level.queue_free()
	await get_tree().process_frame


func _test_enemy_strike_damage() -> void:
	var level: Node = preload("res://scenes/levels/level_00.tscn").instantiate()
	add_child(level)
	await get_tree().physics_frame

	var player: Player = get_tree().get_first_node_in_group("player") as Player
	var dummy: Node2D = level.get_node("Dummy")
	player.global_position = dummy.global_position + Vector2(0, -10)
	var health_before := player.health

	for _i in 60:
		await get_tree().physics_frame

	_check(player.health < health_before,
		"golpe do dummy deveria tirar vida (antes %.2f, depois %.2f)" % [health_before, player.health])

	level.queue_free()
	await get_tree().process_frame


func _test_world_map_locks() -> void:
	var original := WorldState.bosses_defeated.duplicate()
	WorldState.bosses_defeated.clear()
	var zone_exit := {"from": "F-26", "to": "C-29", "kind": "locked"}
	_check(WorldState.is_connection_locked(zone_exit, "F-26", "C-29"),
		"saída de zona deveria exigir o chefe da zona de origem")
	WorldState.bosses_defeated["master_crucible"] = true
	_check(not WorldState.is_connection_locked(zone_exit, "F-26", "C-29"),
		"saída deveria liberar após derrotar o chefe da zona")
	var boss_entry := {"from": "F-23", "to": "F-24", "kind": "locked"}
	_check(not WorldState.is_connection_locked(boss_entry, "F-23", "F-24"),
		"entrada da arena do chefe não deveria ficar permanentemente bloqueada")
	WorldState.bosses_defeated = original


func _test_crafted_rooms() -> void:
	# Cada sala crafted (data/crafted_rooms.json) precisa montar sem erro e
	# com a quantidade certa de elementos (geometria, moedas, props, luta).
	var room_scene: PackedScene = preload("res://scenes/world/room.tscn")
	for room_id in ["HUB-02", "B-06", "M-14"]:
		var original := WorldState.current_room
		WorldState.current_room = room_id
		_check(not WorldState.crafted_room(room_id).is_empty(),
			"dados crafts deveriam existir para %s" % room_id)
		var room: Node = room_scene.instantiate()
		add_child(room)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var statics := room.find_children("*", "StaticBody2D", true, false).size()
		var coins := room.find_children("*", "Coin", true, false).size()
		var props := room.find_children("*", "RoomProp", true, false).size()
		match room_id:
			"HUB-02":
				_check(room.find_child("ObjectivePanel", true, false) != null,
					"HUB-02 deveria ter painel de objetivo")
				_check(statics == 16, "HUB-02: 16 corpos estáticos (piso+paredes+13 plataformas), vieram %d" % statics)
				_check(coins == 13, "HUB-02: 13 moedas esperadas, vieram %d" % coins)
				_check(props == 8, "HUB-02: 8 props esperados, vieram %d" % props)
			"B-06":
				_check(statics == 11, "B-06: 11 corpos estáticos (piso+paredes+8 plataformas), vieram %d" % statics)
				_check(coins == 9, "B-06: 9 moedas esperadas, vieram %d" % coins)
				_check(props == 4, "B-06: 4 sinos esperados, vieram %d" % props)
				_check(room.find_children("*", "EnemyBase", true, false).is_empty(),
					"B-06 é travessia pura: não deveria ter inimigos")
			"M-14":
				_check(statics == 11, "M-14: 11 corpos estáticos (piso+paredes+8 plataformas), vieram %d" % statics)
				_check(coins == 9, "M-14: 9 moedas esperadas, vieram %d" % coins)
				_check(room.find_children("*", "EnemyBase", true, false).size() == 3,
					"M-14: 3 inimigos esperados (2 grunts + 1 sentinela)")
				_check(room.find_children("*", "RoomChallenge", true, false).size() == 1,
					"M-14: 1 perigo ambiental esperado")
				_check(props == 8, "M-14: 8 cristais esperados, vieram %d" % props)
		room.queue_free()
		await get_tree().process_frame
		WorldState.current_room = original


func _test_crafted_extras() -> void:
	# Campos crafted extras: baús (persistem via chest_id), spawn override
	# e plataforma estilo "wall" — validados com uma sala sintética.
	WorldState.rooms["TEST-99"] = {
		"id": "TEST-99", "name": "Sala de Teste", "zone": "Refúgio",
		"layout": "standard", "type": "room", "x": 0, "y": 0, "description": "",
	}
	WorldState.crafted_rooms["TEST-99"] = {
		# Parede longe do spawn (700) e do baú (500): sobreposição os empurraria.
		"platforms": [[1200, 800, 200, 240, "wall"]],
		"chests": [[500, 940, 4]],
		"spawn": [700, 1008],
	}
	var original := WorldState.current_room
	WorldState.current_room = "TEST-99"
	var room_scene: PackedScene = preload("res://scenes/world/room.tscn")
	var room: Node = room_scene.instantiate()
	add_child(room)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var player := get_tree().get_first_node_in_group("player") as Player
	_check(player != null and player.global_position.distance_to(Vector2(700, 1008)) < 5.0,
		"spawn crafted deveria posicionar o jogador em (700,1008), veio %s" % str(player.global_position if player != null else "null"))
	_check(room.find_children("*", "Chest", true, false).size() == 1,
		"TEST-99 deveria ter 1 baú crafted")
	room.queue_free()
	await get_tree().process_frame
	WorldState.rooms.erase("TEST-99")
	WorldState.crafted_rooms.erase("TEST-99")
	WorldState.current_room = original


func _test_saves() -> void:
	GameManager.delete_slot(TEST_SLOT)
	_check(not GameManager.slot_exists(TEST_SLOT), "slot de teste deveria estar vazio")

	GameManager.current_slot = TEST_SLOT
	GameManager._session_started_ms = Time.get_ticks_msec()
	GameManager.save_progress()
	_check(GameManager.slot_exists(TEST_SLOT), "save deveria existir após save_progress")
	_check(not GameManager.slot_summary(TEST_SLOT).is_empty(), "resumo do save não deveria ser vazio")

	var data := GameManager.load_slot_data(TEST_SLOT)
	_check(data.get("slot", 0) == TEST_SLOT, "slot gravado errado: %s" % str(data.get("slot")))
	_check(data.has("saved_at"), "save deveria ter saved_at")

	GameManager.delete_slot(TEST_SLOT)
	_check(not GameManager.slot_exists(TEST_SLOT), "slot deveria sumir após delete")
	GameManager.current_slot = 0
