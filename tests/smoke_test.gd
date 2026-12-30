extends Node
## Smoke test headless: vida/dano do jogador, contato com o dummy, regeneração
## e ida-e-volta de save.
## Rodar: godot --headless --path . res://tests/smoke_test.tscn
## Sai com código 0 se tudo passar, 1 se algo falhar.

const TEST_SLOT := 3  # slot alto para não encostar em saves reais (o teste apaga depois)

var _failures: Array[String] = []


func _ready() -> void:
	GameManager.save_dir_override = "user://misterknight-smoke-saves"
	await get_tree().process_frame
	await _test_player_damage()
	await _test_parry()
	await _test_attack()
	await _test_enemy_strike_damage()
	_test_world_map_locks()
	await _test_crafted_rooms()
	await _test_crafted_extras()
	await _test_room_editor_export()
	await _test_saves()
	AudioManager.stop_music(0.0)
	# O decoder MP3 encerra o playback de forma assíncrona; drena alguns frames
	# antes de sair para que o teste também valide o shutdown sem órfãos.
	await get_tree().create_timer(0.2).timeout
	GameManager.delete_slot(TEST_SLOT)
	GameManager.save_dir_override = ""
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

	# O parry também precisa comunicar a consequência no alvo e diferenciar
	# timing perfeito de timing normal pelo tempo de stagger.
	var level: Node = preload("res://scenes/levels/level_00.tscn").instantiate()
	add_child(level)
	await get_tree().physics_frame
	var combat_player: Player = get_tree().get_first_node_in_group("player") as Player
	var dummy: Dummy = level.get_node("Dummy")
	dummy.set_physics_process(false)

	combat_player.state_machine.transition(&"parry")
	combat_player.parry_timer = 0.0
	combat_player.take_damage(0.5, dummy)
	var perfect_stagger := dummy._phase_timer
	_check(dummy.is_staggered(), "parry perfeito deveria colocar o dummy em stagger")
	_check(combat_player.parry_timer > combat_player.PARRY_WINDOW,
		"parry bem-sucedido deveria entrar em recovery")

	dummy._set_phase(Dummy.Phase.IDLE)
	combat_player.state_machine.transition(&"idle")
	combat_player.state_machine.transition(&"parry")
	combat_player.parry_timer = combat_player.PARRY_WINDOW
	combat_player.take_damage(0.5, dummy)
	var normal_stagger := dummy._phase_timer
	_check(perfect_stagger > normal_stagger,
		"parry perfeito deveria manter stagger maior que parry normal")

	level.queue_free()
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
	_check(player.visual.scale.is_equal_approx(Vector2.ONE * player.ATTACK_VISUAL_SCALE),
		"ataque deveria normalizar a escala dos frames grandes")
	for _i in 50:
		await get_tree().physics_frame

	_check(dummy.health < dummy_health,
		"ataque deveria tirar vida do dummy (antes %.1f, depois %.1f)" % [dummy_health, dummy.health])
	_check(player.visual.scale.is_equal_approx(Vector2.ONE),
		"escala do player deveria voltar ao normal após o ataque")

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
	# O mapa real tem apenas uma sala (trabalho uma sala por vez): a lógica de
	# travas é validada com salas sintéticas semeadas, não com dados do mapa.
	var seed_rooms := {
		"F-26": {"id": "F-26", "zone": "Forja Soterrada", "type": "room"},
		"C-29": {"id": "C-29", "zone": "Cidadela Afogada", "type": "room"},
		"F-23": {"id": "F-23", "zone": "Forja Soterrada", "type": "room"},
		"F-24": {"id": "F-24", "zone": "Forja Soterrada", "type": "boss"},
	}
	for rid in seed_rooms:
		WorldState.rooms[rid] = seed_rooms[rid]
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
	for rid in seed_rooms:
		WorldState.rooms.erase(rid)


func _test_crafted_rooms() -> void:
	# Round-trip: toda sala craftada em data/crafted_rooms.json precisa montar
	# com exatamente a contagem de elementos declarada nos dados. Sem salas
	# craftadas o teste passa vazio (o sistema é coberto por _test_crafted_extras).
	var room_scene: PackedScene = preload("res://scenes/world/room.tscn")
	var ids: Array[String] = []
	for key in WorldState.crafted_rooms:
		if not str(key).begins_with("_"):
			ids.append(str(key))
	ids.sort()
	for room_id in ids:
		var data: Dictionary = WorldState.crafted_rooms[room_id]
		var original := WorldState.current_room
		WorldState.current_room = room_id
		var room: Node = room_scene.instantiate()
		add_child(room)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var n_platforms: int = (data.get("platforms", []) as Array).size()
		var n_breakables: int = (data.get("breakables", []) as Array).size()
		var n_props: int = (data.get("props", []) as Array).size()
		var n_enemies: int = (data.get("enemies", []) as Array).size()
		var n_hazards: int = (data.get("hazards", []) as Array).size()
		var n_chests: int = (data.get("chests", []) as Array).size()
		var statics := room.find_children("*", "StaticBody2D", true, false).size()
		_check(statics == 3 + n_platforms + n_breakables,
			"%s: %d corpos estáticos esperados (piso+paredes+plataformas+quebráveis), vieram %d" % [room_id, 3 + n_platforms + n_breakables, statics])
		_check(room.find_children("*", "RoomProp", true, false).size() == n_props,
			"%s: contagem de props errada" % room_id)
		_check(room.find_children("*", "RoomChallenge", true, false).size() == n_hazards,
			"%s: contagem de hazards errada" % room_id)
		_check(room.find_children("*", "Chest", true, false).size() == n_chests,
			"%s: contagem de baús errada" % room_id)
		var enemies := room.find_children("*", "EnemyBase", true, false).size()
		enemies += room.find_children("*", "Dummy", true, false).size()
		_check(enemies == n_enemies, "%s: contagem de inimigos errada (esperados %d)" % [room_id, n_enemies])
		# Salas crafted só têm as portas do JSON (sem portas automáticas do mapa).
		var doors_node := room.get_node_or_null("Doors") as Node
		var expected_doors := 0
		if data.has("doors"):
			for d in data.get("doors", []):
				var darr: Array = d
				if darr.size() >= 3 and str(darr[2]) != "" and not WorldState.room(str(darr[2])).is_empty():
					expected_doors += 1
		var actual_doors := doors_node.get_child_count() if doors_node != null else -1
		_check(actual_doors == expected_doors,
			"%s: %d portas esperadas (JSON), vieram %d" % [room_id, expected_doors, actual_doors])
		if data.has("objective"):
			_check(room.find_child("ObjectivePanel", true, false) != null,
				"%s: painel de objetivo ausente" % room_id)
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
		"breakables": [[1400, 908, 120, 200, 2]],
		"chests": [[500, 940, 4]],
		"spawn": [700, 1008],
		"doors": [[1850, 848, "HUB-01"]],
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
	_check(room.find_child("Door_HUB-01", true, false) != null,
		"TEST-99 deveria ter a porta crafted para HUB-01")
	# Parede quebradiça: golpes do jogador (AttackHitbox mask 32 -> Hurtbox da
	# parede na layer 32) devem quebrá-la em exatamente `hits` golpes.
	var walls := room.find_children("*", "BreakableWall", true, false)
	_check(walls.size() == 1, "TEST-99 deveria ter 1 parede quebradiça")
	if walls.size() == 1 and player != null:
		var wall: BreakableWall = walls[0]
		player.global_position = Vector2(1290, 1008)
		player.facing = 1
		player._update_flip()
		for _hit in range(2):
			player.state_machine.transition(&"attack")
			for _i in 60:
				await get_tree().physics_frame
		for _i in 4:
			await get_tree().physics_frame
		_check(not is_instance_valid(wall), "parede deveria desmoronar após 2 golpes")
	room.queue_free()
	await get_tree().process_frame
	WorldState.rooms.erase("TEST-99")
	WorldState.crafted_rooms.erase("TEST-99")
	WorldState.current_room = original


func _test_room_editor_export() -> void:
	# Plugin @tool: a cena RoomEdit exporta RoomPieces para o JSON crafted
	# (usa um caminho temporário para não tocar nos dados reais).
	var test_path := "user://test_crafted_export.json"
	var dir := DirAccess.open("user://")
	if dir != null and dir.file_exists("test_crafted_export.json"):
		dir.remove("test_crafted_export.json")
	# Pré-semeia o arquivo de teste: o export precisa MERGEAR em out_path,
	# preservando _doc e as outras salas.
	var seed_file := FileAccess.open(test_path, FileAccess.WRITE)
	if seed_file != null:
		seed_file.store_string(JSON.stringify({"_doc": "seed", "HUB-01": {"platforms": [[1, 2, 3, 4, "stone"]]}}))
		seed_file.close()
	var editor: Node = preload("res://scenes/world/room_edit.tscn").instantiate()
	editor.set("out_path", test_path)
	add_child(editor)
	await get_tree().process_frame
	editor.set("room_id", "TEST-EXP")
	editor.set("objective", "Teste de exportação")
	var p1 := RoomPiece.new()
	p1.kind = RoomPiece.Kind.PLATFORM
	p1.position = Vector2(500, 880)
	p1.size = Vector2(160, 48)
	p1.style = "root"
	editor.add_child(p1)
	var p2 := RoomPiece.new()
	p2.kind = RoomPiece.Kind.DOOR
	p2.position = Vector2(1850, 848)
	p2.dest = "HUB-01"
	editor.add_child(p2)
	var p3 := RoomPiece.new()
	p3.kind = RoomPiece.Kind.SPAWN
	p3.position = Vector2(300, 1008)
	editor.add_child(p3)
	editor.call("_export_room")
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(test_path))
	_check(data is Dictionary, "editor: export deveria gerar um Dictionary")
	if data is Dictionary:
		_check(data.has("_doc"), "editor: _doc deveria ser preservado")
		_check(data.has("HUB-01"), "editor: outras salas deveriam ser preservadas")
		var room: Dictionary = data.get("TEST-EXP", {})
		var plats: Array = room.get("platforms", [])
		_check(plats.size() == 1, "editor: 1 plataforma esperada, vieram %d" % plats.size())
		if plats.size() == 1:
			var p: Array = plats[0]
			_check(int(p[0]) == 500 and int(p[1]) == 880 and int(p[2]) == 160 and int(p[3]) == 48 and str(p[4]) == "root",
				"editor: plataforma gravada errada: %s" % str(p))
		var drs: Array = room.get("doors", [])
		_check(drs.size() == 1 and str(drs[0][2]) == "HUB-01", "editor: porta não gravada corretamente")
		var sp: Array = room.get("spawn", [])
		_check(sp.size() == 2 and int(sp[0]) == 300 and int(sp[1]) == 1008, "editor: spawn não gravado corretamente")
		_check(str(room.get("objective", "")) == "Teste de exportação", "editor: objective não gravado")
	editor.queue_free()
	await get_tree().process_frame
	var dir2 := DirAccess.open("user://")
	if dir2 != null:
		dir2.remove("test_crafted_export.json")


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
