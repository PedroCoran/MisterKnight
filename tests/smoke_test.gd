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
