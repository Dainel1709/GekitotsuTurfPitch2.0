extends SceneTree

func get_tree():
	return self

func _init():
	print("==========================================================")
	print("[TEST] Multijugador Local (1v1, 2v2, 5v5) y Modo Torneo")
	print("==========================================================")

	var gs = root.get_node_or_null("GameSettings")
	assert(gs != null, "Autoload GameSettings debe estar disponible")

	# ------------------------------------------------------------------
	# 1. TitleScreen.tscn: botones Multijugador Local y Torneo conectados
	# ------------------------------------------------------------------
	print("\n--- 1. Verificando TitleScreen.tscn (botones y submenú local) ---")
	var title_scene = load("res://scenes/TitleScreen.tscn")
	assert(title_scene != null, "scenes/TitleScreen.tscn debe cargar sin errores")
	var title_inst = title_scene.instance()
	root.add_child(title_inst)

	var mp_btn = title_inst.get_node_or_null("MainLayout/ContentVBox/ButtonsVBox/LocalMultiplayerButton")
	var tourn_btn = title_inst.get_node_or_null("MainLayout/ContentVBox/ButtonsVBox/TournamentButton")
	assert(mp_btn != null, "LocalMultiplayerButton debe existir en TitleScreen.tscn")
	assert(tourn_btn != null, "TournamentButton debe existir en TitleScreen.tscn")
	assert(mp_btn.text == "Multijugador Local", "Texto debe ser 'Multijugador Local'")
	assert(tourn_btn.text == "Torneo", "Texto debe ser 'Torneo'")
	assert(mp_btn.is_connected("pressed", title_inst, "_on_LocalMultiplayerButton_pressed"), "Multijugador Local debe estar conectado")
	assert(tourn_btn.is_connected("pressed", title_inst, "_on_TournamentButton_pressed"), "Torneo debe estar conectado")

	# Abrir submenú local y ciclar modos (Pelea 1v1 -> Futbol 2v2 -> Futbol 5v5)
	title_inst._on_LocalMultiplayerButton_pressed()
	assert(title_inst.local_mp_panel != null and title_inst.local_mp_panel.visible, "Submenú Multijugador Local debe abrirse")
	assert(title_inst.local_mp_side_row.visible == false, "Selector de bando J2 oculto en Pelea 1v1")
	title_inst._on_local_mp_cycle_mode()
	assert(title_inst.local_mp_side_row.visible == true, "Selector de bando J2 visible en Futbol 2v2")
	title_inst._on_local_mp_cycle_side()
	assert(title_inst._local_mp_coop == true, "Debe alternar a Cooperativo")
	title_inst._hide_local_mp_panel()
	assert(title_inst.local_mp_panel.visible == false, "Submenú Multijugador Local debe cerrarse")
	title_inst.free()
	print("  -> TitleScreen botones y submenú local: OK")

	# ------------------------------------------------------------------
	# 2. FightArena.tscn con p2_enabled = true -> J1 y J2 humanos
	# ------------------------------------------------------------------
	print("\n--- 2. Verificando FightArena.tscn con Multijugador Local (1v1) ---")
	gs.configure_local_multiplayer("11v11", false)
	assert(gs.game_mode == "local_multiplayer", "game_mode debe ser local_multiplayer")
	assert(gs.p2_enabled == true, "p2_enabled debe ser true")

	var arena_scene = load("res://scenes/FightArena.tscn")
	assert(arena_scene != null, "scenes/FightArena.tscn debe cargar")
	var arena = arena_scene.instance()
	root.add_child(arena)

	assert(arena.player.is_player == true and arena.player.is_ai == false, "Player debe ser humano")
	assert(arena.player.player_slot == 1 and arena.player.joy_device_id == 0, "Player debe ser slot 1 / joy 0")
	assert(arena.rival.is_player == true and arena.rival.is_ai == false, "Rival debe ser humano cuando p2_enabled=true")
	assert(arena.rival.player_slot == 2 and arena.rival.joy_device_id == 1, "Rival debe ser slot 2 / joy 1")
	arena.free()
	print("  -> FightArena J1 (slot=1) vs J2 (slot=2) humanos: OK")

	# ------------------------------------------------------------------
	# 3. FootballPitch.tscn: rosters 2v2 y 5v5 con J2 activo
	# ------------------------------------------------------------------
	print("\n--- 3. Verificando FootballPitch.tscn 2v2 y 5v5 con J2 ---")
	var pitch_scene = load("res://scenes/FootballPitch.tscn")
	assert(pitch_scene != null, "scenes/FootballPitch.tscn debe cargar")

	# 3a. 2v2 (J1 vs J2)
	gs.configure_local_multiplayer("2v2", false)
	var pitch_2v2 = pitch_scene.instance()
	root.add_child(pitch_2v2)
	var players_2v2 = get_nodes_in_group("player")
	var gks_2v2 = get_nodes_in_group("goalkeepers")
	assert(players_2v2.size() == 2, "2v2 J1 vs J2 debe tener 2 jugadores humanos (actual: %d)" % players_2v2.size())
	assert(pitch_2v2.player2_node != null and pitch_2v2.player2_node.player_slot == 2, "Player2 debe existir con slot=2")
	assert(pitch_2v2.player2_node.is_player_team == false, "En J1 vs J2, Player2 debe estar en equipo rival")
	assert(gks_2v2.size() == 2, "2v2 J1 vs J2 debe tener 2 porteros (actual: %d)" % gks_2v2.size())
	assert(pitch_2v2._get_field_actors("teammates").size() == 0, "2v2 J1 vs J2 no debe tener aliados IA de campo extra")
	assert(pitch_2v2._get_field_actors("opponents").size() == 0, "2v2 J1 vs J2 no debe tener rivales IA de campo extra")
	pitch_2v2.free()
	print("  -> FootballPitch 2v2 (J1 vs J2): 2 humanos + 2 porteros = 4 jugadores OK")

	# 3b. 5v5 (Cooperativo J1 + J2 vs IA)
	gs.configure_local_multiplayer("5v5", true)
	var pitch_5v5 = pitch_scene.instance()
	root.add_child(pitch_5v5)
	var players_5v5 = get_nodes_in_group("player")
	var gks_5v5 = get_nodes_in_group("goalkeepers")
	var ally_ai_5v5 = pitch_5v5._get_field_actors("teammates")
	var opp_ai_5v5 = pitch_5v5._get_field_actors("opponents")
	assert(players_5v5.size() == 2, "5v5 Coop debe tener 2 jugadores humanos (actual: %d)" % players_5v5.size())
	assert(pitch_5v5.player2_node != null and pitch_5v5.player2_node.is_player_team == true, "En Coop, Player2 debe estar en equipo aliado")
	assert(gks_5v5.size() == 2, "5v5 debe tener 2 porteros (actual: %d)" % gks_5v5.size())
	assert(ally_ai_5v5.size() == 2, "5v5 Coop debe tener 2 aliados IA (J1+J2+2 IA+1 GK = 5) (actual: %d)" % ally_ai_5v5.size())
	assert(opp_ai_5v5.size() == 4, "5v5 Coop debe tener 4 rivales IA (4 IA+1 GK = 5) (actual: %d)" % opp_ai_5v5.size())
	pitch_5v5.free()
	print("  -> FootballPitch 5v5 (Coop): 5 aliados + 5 rivales = 10 jugadores OK")

	# ------------------------------------------------------------------
	# 4. TournamentBracket.tscn: llaves de 4 y 8 participantes hasta campeón
	# ------------------------------------------------------------------
	print("\n--- 4. Verificando TournamentBracket.tscn (4 y 8 participantes) ---")
	var tourn_scene = load("res://scenes/TournamentBracket.tscn")
	assert(tourn_scene != null, "scenes/TournamentBracket.tscn debe cargar")
	var tourn = tourn_scene.instance()
	root.add_child(tourn)

	# 4a. Torneo de 4 participantes (Peleas 1v1, 1 Jugador)
	var st4 = tourn.create_tournament("fight", 4, false)
	assert(st4.get("participants", []).size() == 4, "Llave de 4 debe tener 4 participantes")
	assert(st4.get("rounds", []).size() == 1 and st4["rounds"][0].size() == 2, "Ronda inicial de 4 debe tener 2 cruces (Semifinales)")
	assert(st4.get("finished", false) == false, "Torneo recién creado no debe estar finalizado")

	# Ganar semifinal y final
	var next_m = gs.get_next_human_tournament_match_index()
	assert(next_m != -1, "Debe existir cruce humano en semifinales")
	gs.prepare_tournament_match(next_m)
	tourn.advance_match_result(true, "2 - 0")
	assert(gs.tournament_state.get("current_round", 0) == 1, "Debe avanzar a la Final (ronda 1)")
	assert(gs.tournament_state["rounds"][1].size() == 1, "Final debe tener 1 cruce")

	var final_m = gs.get_next_human_tournament_match_index()
	assert(final_m == 0, "Debe existir cruce humano en la Final")
	gs.prepare_tournament_match(final_m)
	tourn.advance_match_result(true, "2 - 1")
	assert(gs.tournament_state.get("finished", false) == true, "Torneo de 4 debe finalizar tras la Final")
	assert(gs.tournament_state.get("champion", "") == gs.tournament_state.get("p1_label", ""), "J1 debe ser declarado CAMPEON DEL TORNEO")
	assert(tourn.champion_panel.visible == true and "CAMPEON DEL TORNEO" in tourn.champion_label.text, "Banner CAMPEON DEL TORNEO debe mostrarse")
	print("  -> Torneo de 4 participantes (Semifinal -> Final -> Campeón): OK")

	# 4b. Torneo de 8 participantes (Futbol 5v5, 2 Jugadores Local)
	var st8 = tourn.create_tournament("football", 8, true, "5v5", false)
	assert(st8.get("participants", []).size() == 8, "Llave de 8 debe tener 8 participantes")
	assert(st8["rounds"][0].size() == 4, "Cuartos de final debe tener 4 cruces")
	assert(gs.get_tournament_round_name(0) == "CUARTOS DE FINAL", "Ronda 0 de 8 debe llamarse CUARTOS DE FINAL")

	var guard: int = 0
	while not bool(gs.tournament_state.get("finished", false)) and guard < 12:
		var m_idx = gs.get_next_human_tournament_match_index()
		assert(m_idx != -1, "Debe haber cruce humano pendiente antes de terminar")
		gs.prepare_tournament_match(m_idx)
		tourn.advance_match_result(true, "2 - 0")
		guard += 1

	assert(gs.tournament_state.get("finished", false) == true, "Torneo de 8 debe completarse hasta declarar campeón")
	assert(str(gs.tournament_state.get("champion", "")) != "", "Debe existir un campeón declarado en torneo de 8")
	tourn.free()
	print("  -> Torneo de 8 participantes (Cuartos -> Semifinales -> Final -> Campeón): OK")

	# Limpiar estado a Carrera por defecto
	gs.clear_tournament()
	assert(gs.game_mode == "career" and gs.p2_enabled == false and gs.match_format == "11v11", "reset_to_career_mode debe restaurar estado Carrera")

	print("\n==========================================================")
	print("TODAS LAS PRUEBAS DE MULTIJUGADOR LOCAL Y TORNEO OK.")
	print("==========================================================")
	get_tree().quit(0)
