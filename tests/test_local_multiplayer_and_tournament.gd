extends SceneTree

func get_tree():
	return self

func _init():
	print("==========================================================")
	print("[TEST] Multijugador Local (4 Mandos, Sin Doble Teclado) y Torneo")
	print("==========================================================")

	var gs = root.get_node_or_null("GameSettings")
	assert(gs != null, "Autoload GameSettings debe estar disponible")

	# ------------------------------------------------------------------
	# 1. Con 0 mandos: prohibido iniciar Multijugador Local ni doble teclado
	# ------------------------------------------------------------------
	print("\n--- 1. Verificando bloqueo con 0 mandos y prohibicion de doble teclado ---")
	gs.set_simulated_connected_joypads([])
	assert(gs.can_start_local_multiplayer(2) == false, "Con 0 mandos NO debe permitir iniciar Pelea 1v1")
	assert(gs.can_start_local_multiplayer(4) == false, "Con 0 mandos NO debe permitir iniciar Futbol Local")
	assert(gs.set_local_player_device(1, "keyboard") == true, "J1 debe poder usar teclado")
	assert(gs.set_local_player_device(2, "keyboard") == false, "J2 NO puede duplicar teclado")

	var title_scene = load("res://scenes/TitleScreen.tscn")
	assert(title_scene != null, "scenes/TitleScreen.tscn debe cargar")
	var title_inst = title_scene.instance()
	root.add_child(title_inst)

	var mp_btn = title_inst.get_node_or_null("MainLayout/ContentVBox/ButtonsVBox/LocalMultiplayerButton")
	var tourn_btn = title_inst.get_node_or_null("MainLayout/ContentVBox/ButtonsVBox/TournamentButton")
	assert(mp_btn != null and tourn_btn != null, "Botones Multijugador Local y Torneo deben existir")

	title_inst._on_LocalMultiplayerButton_pressed()
	assert(title_inst.local_mp_panel.visible == true, "Panel pre-partida debe abrirse")
	assert(title_inst.local_mp_cards.size() == 4, "Panel debe tener 4 tarjetas J1-J4")
	# En Pelea 1v1 solo J1 y J2 visibles
	assert(title_inst.local_mp_cards[0]["card"].visible == true, "J1 visible en Pelea 1v1")
	assert(title_inst.local_mp_cards[1]["card"].visible == true, "J2 visible en Pelea 1v1")
	assert(title_inst.local_mp_cards[2]["card"].visible == false, "J3 oculto en Pelea 1v1")
	assert(title_inst.local_mp_cards[3]["card"].visible == false, "J4 oculto en Pelea 1v1")
	assert(title_inst.local_mp_play_btn.disabled == true, "Iniciar Partida debe estar deshabilitado con 0 mandos")
	assert(title_inst.local_mp_warning_lbl.visible == true, "Aviso de conectar mando debe mostrarse con 0 mandos")
	assert("Conecta al menos 1 mando" in title_inst.local_mp_warning_lbl.text, "Texto de aviso correcto")

	# Cambiar a Futbol 2v2 -> las 4 tarjetas deben mostrarse
	title_inst._on_local_mp_cycle_mode()
	for ci in range(4):
		assert(title_inst.local_mp_cards[ci]["card"].visible == true, "Tarjeta J%d debe ser visible en Futbol 2v2" % (ci + 1))
	print("  -> Bloqueo 0 mandos, sin doble teclado y tarjetas J1-J4: OK")

	# ------------------------------------------------------------------
	# 2. Con 1 mando + teclado -> sin colision y FightArena 1v1 funcional
	# ------------------------------------------------------------------
	print("\n--- 2. Verificando 1 Mando + Teclado y FightArena 1v1 ---")
	gs.set_simulated_connected_joypads([0])
	assert(gs.can_start_local_multiplayer(2) == true, "Con 1 mando + teclado debe permitir iniciar")
	var c1 = gs.get_player_config(1)
	var c2 = gs.get_player_config(2)
	assert(c1["input_type"] == "keyboard" and c2["input_type"] == "joypad" and c2["joy_id"] == 0, "J1 teclado y J2 Mando 0 sin colision")
	assert(gs.set_local_player_device(3, "joypad", 0) == false, "J3 no puede duplicar Mando 0")
	title_inst._refresh_local_mp_ui()
	assert(title_inst.local_mp_play_btn.disabled == false, "Iniciar Partida habilitado con 1 mando + teclado")
	assert(title_inst.local_mp_warning_lbl.visible == false, "Aviso oculto cuando hay >=2 humanos")
	title_inst.free()

	assert(gs.configure_local_multiplayer_slots("11v11", 2) == true, "configure_local_multiplayer_slots debe aprobar 1v1")
	var arena_scene = load("res://scenes/FightArena.tscn")
	var arena = arena_scene.instance()
	root.add_child(arena)
	assert(arena.player.is_player == true and arena.player.player_slot == 1, "J1 humano en FightArena")
	assert(arena.rival.is_player == true and arena.rival.is_ai == false and arena.rival.player_slot == 2, "J2 humano en FightArena")
	arena.free()
	print("  -> 1 Mando + Teclado y FightArena 1v1 aislado: OK")

	# ------------------------------------------------------------------
	# 3. Con 4 mandos simulados: sin colisiones + esquemas individuales J1-J4
	# ------------------------------------------------------------------
	print("\n--- 3. Verificando 4 Mandos simultaneos, esquemas individuales y rosters 2v2 / 5v5 ---")
	gs.set_simulated_connected_joypads([0, 1, 2, 3])
	for s_clr in range(1, 5):
		gs.set_local_player_device(s_clr, "none")
	assert(gs.set_local_player_device(1, "joypad", 0) == true, "J1 -> Mando 0")
	assert(gs.set_local_player_device(2, "joypad", 1) == true, "J2 -> Mando 1")
	assert(gs.set_local_player_device(3, "joypad", 2) == true, "J3 -> Mando 2")
	assert(gs.set_local_player_device(4, "joypad", 3) == true, "J4 -> Mando 3")
	assert(gs.set_local_player_device(4, "joypad", 0) == false, "J4 no puede duplicar Mando 0 de J1")

	# Verificar unicidad estricta de joy_id y ausencia de doble teclado
	var seen_joys = {}
	var kb_count = 0
	for s in range(1, 5):
		var scfg = gs.get_player_config(s)
		assert(scfg["enabled"] == true, "Slot %d debe estar habilitado" % s)
		if scfg["input_type"] == "keyboard":
			kb_count += 1
		elif scfg["input_type"] == "joypad":
			var jid = int(scfg["joy_id"])
			assert(not seen_joys.has(jid), "joy_id %d no debe repetirse" % jid)
			seen_joys[jid] = true
	assert(kb_count <= 1 and seen_joys.size() == 4, "4 mandos unicos y max 1 teclado")

	# Asignar esquemas individuales distintos: J1 classic, J2 alternative, J3 classic, J4 alternative
	gs.set_local_player_scheme(1, "classic")
	gs.set_local_player_scheme(2, "alternative")
	gs.set_local_player_scheme(3, "classic")
	gs.set_local_player_scheme(4, "alternative")
	assert(gs.current_control_scheme == gs.ControlScheme.FIFA_CLASSIC, "Global sincronizado con J1 (classic)")

	# Equipos 2v2: J1 y J3 Azul (home), J2 y J4 Rojo (away)
	gs.local_players[0]["team"] = "home"
	gs.local_players[1]["team"] = "away"
	gs.local_players[2]["team"] = "home"
	gs.local_players[3]["team"] = "away"
	# En 2v2 no debe permitir 3er humano en el mismo equipo
	assert(gs.toggle_local_player_team(2, "2v2") == "away", "En 2v2 max 2 humanos por equipo")

	var pitch_scene = load("res://scenes/FootballPitch.tscn")
	assert(gs.configure_local_multiplayer_slots("2v2", 4) == true, "Debe configurar 2v2 con 4 humanos")
	var pitch_2v2 = pitch_scene.instance()
	root.add_child(pitch_2v2)
	assert(pitch_2v2.human_players.size() == 4, "2v2 con 4 mandos debe instanciar 4 humanos (actual: %d)" % pitch_2v2.human_players.size())
	assert(pitch_2v2.human_players[0]._get_control_scheme() == 0, "J1 debe leer esquema Clasico (0)")
	assert(pitch_2v2.human_players[1]._get_control_scheme() == 1, "J2 debe leer esquema Alternativo (1)")
	assert(pitch_2v2.human_players[2]._get_control_scheme() == 0, "J3 debe leer esquema Clasico (0)")
	assert(pitch_2v2.human_players[3]._get_control_scheme() == 1, "J4 debe leer esquema Alternativo (1)")
	pitch_2v2.free()
	print("  -> 4 Mandos en 2v2 con esquemas individuales (J1-J4): OK")

	# 5v5 con 4 humanos (2 Azul + 2 Rojo) + 2 AI Azul + 2 AI Rojo + 2 GK = 10 total
	assert(gs.configure_local_multiplayer_slots("5v5", 4) == true, "Debe configurar 5v5 con 4 humanos")
	var pitch_5v5 = pitch_scene.instance()
	root.add_child(pitch_5v5)
	assert(pitch_5v5.human_players.size() == 4, "5v5 con 4 mandos debe instanciar 4 humanos")
	assert(get_nodes_in_group("goalkeepers").size() == 2, "5v5 debe tener 2 porteros")
	assert(pitch_5v5._get_field_actors("teammates").size() == 2, "5v5 debe rellenar 2 aliados IA (2 humanos + 2 IA + 1 GK = 5)")
	assert(pitch_5v5._get_field_actors("opponents").size() == 2, "5v5 debe rellenar 2 rivales IA (2 humanos + 2 IA + 1 GK = 5)")
	pitch_5v5.free()
	print("  -> 4 Mandos en 5v5 con relleno IA exacto (5 vs 5): OK")

	# ------------------------------------------------------------------
	# 4. TournamentBracket.tscn: llaves de 4 y 8 participantes hasta campeon
	# ------------------------------------------------------------------
	print("\n--- 4. Verificando TournamentBracket.tscn (4 y 8 participantes) ---")
	var tourn_scene = load("res://scenes/TournamentBracket.tscn")
	var tourn = tourn_scene.instance()
	root.add_child(tourn)

	var st4 = tourn.create_tournament("fight", 4, false)
	assert(st4.get("participants", []).size() == 4 and st4["rounds"][0].size() == 2, "Llave de 4 valida")
	for _r in range(2):
		var m_i = gs.get_next_human_tournament_match_index()
		assert(m_i != -1, "Debe existir cruce humano pendiente")
		gs.prepare_tournament_match(m_i)
		tourn.advance_match_result(true, "2 - 0")
	assert(gs.tournament_state.get("finished", false) == true, "Torneo de 4 finalizado")
	assert(tourn.champion_panel.visible == true and "CAMPEON DEL TORNEO" in tourn.champion_label.text, "Banner CAMPEON visible")

	var st8 = tourn.create_tournament("football", 8, true, "5v5", false)
	assert(st8.get("participants", []).size() == 8 and st8["rounds"][0].size() == 4, "Llave de 8 valida")
	var guard: int = 0
	while not bool(gs.tournament_state.get("finished", false)) and guard < 12:
		var m_idx = gs.get_next_human_tournament_match_index()
		assert(m_idx != -1, "Cruce humano pendiente en torneo de 8")
		gs.prepare_tournament_match(m_idx)
		tourn.advance_match_result(true, "2 - 0")
		guard += 1
	assert(gs.tournament_state.get("finished", false) == true, "Torneo de 8 completado")
	tourn.free()
	print("  -> Torneo de 4 y 8 participantes hasta campeon: OK")

	# Limpiar simulacion y restaurar Carrera
	gs.clear_simulated_connected_joypads()
	gs.clear_tournament()
	assert(gs.game_mode == "career" and gs.p2_enabled == false and gs.match_format == "11v11", "Estado restaurado a Carrera")

	print("\n==========================================================")
	print("TODAS LAS PRUEBAS DE 4 MANDOS, ESQUEMAS Y TORNEO OK.")
	print("==========================================================")
	get_tree().quit(0)
