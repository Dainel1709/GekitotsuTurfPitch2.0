extends Control

onready var header_label: Label = $Margin/RootVBox/HeaderLabel
onready var sub_header_label: Label = $Margin/RootVBox/SubHeaderLabel
onready var body_container: Control = $Margin/RootVBox/BodyContainer
onready var bottom_buttons: HBoxContainer = $Margin/RootVBox/BottomButtons

const DISCIPLINES = [
	{"id": "fight", "format": "11v11", "label": "Torneo de Peleas 1 vs 1"},
	{"id": "football", "format": "2v2", "label": "Torneo de Futbol 2 vs 2"},
	{"id": "football", "format": "5v5", "label": "Torneo de Futbol 5 vs 5"}
]

var _discipline_idx: int = 0
var _size_value: int = 4
var _two_players: bool = false
var _coop_team: bool = false

var setup_panel: PanelContainer = null
var disc_btn: Button = null
var size_btn: Button = null
var players_btn: Button = null
var setup_cards: Array = []
var setup_warning_lbl: Label = null
var start_tournament_btn: Button = null
var back_title_btn: Button = null

var bracket_scroll: ScrollContainer = null
var bracket_hbox: HBoxContainer = null
var champion_panel: PanelContainer = null
var champion_label: Label = null
var play_next_btn: Button = null
var new_tournament_btn: Button = null

func _ready() -> void:
	var am = get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_music"):
		am.play_music("menu")
	_build_setup_ui()
	_build_bracket_ui()
	var gs = get_node_or_null("/root/GameSettings")
	if gs and gs.has_signal("local_devices_changed") and not gs.is_connected("local_devices_changed", self, "_refresh_setup_labels"):
		gs.connect("local_devices_changed", self, "_refresh_setup_labels")
	if gs and gs.has_method("refresh_local_input_devices"):
		gs.refresh_local_input_devices()
	_refresh_view()

func _input(event) -> void:
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and not event.echo and event.scancode == KEY_ESCAPE):
		get_tree().set_input_as_handled()
		_on_back_to_title_pressed()

func _make_card_style(border_col: Color, bg_col: Color = Color(0.05, 0.08, 0.14, 0.94)) -> StyleBoxFlat:
	var sb = StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.border_width_left = 4
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 2
	sb.corner_radius_top_left = 8
	sb.corner_radius_bottom_right = 8
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	return sb

func _build_setup_ui() -> void:
	setup_panel = PanelContainer.new()
	setup_panel.name = "SetupPanel"
	setup_panel.anchor_left = 0.5
	setup_panel.anchor_top = 0.5
	setup_panel.anchor_right = 0.5
	setup_panel.anchor_bottom = 0.5
	setup_panel.margin_left = -455.0
	setup_panel.margin_top = -195.0
	setup_panel.margin_right = 455.0
	setup_panel.margin_bottom = 195.0
	setup_panel.add_stylebox_override("panel", _make_card_style(Color(0.0, 0.831, 1.0, 0.92)))
	body_container.add_child(setup_panel)

	var vbox = VBoxContainer.new()
	vbox.add_constant_override("separation", 10)
	vbox.alignment = BoxContainer.ALIGN_CENTER
	setup_panel.add_child(vbox)

	var body_font = preload("res://scenes/fonts/BodyGamesFont.tres")
	var btn_font = preload("res://scenes/fonts/ButtonRussoFont.tres")

	var top_bar = HBoxContainer.new()
	top_bar.add_constant_override("separation", 10)
	vbox.add_child(top_bar)

	disc_btn = Button.new()
	disc_btn.name = "DisciplineCycleButton"
	disc_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	disc_btn.rect_min_size = Vector2(260, 38)
	disc_btn.add_font_override("font", body_font)
	disc_btn.connect("pressed", self, "_on_cycle_discipline")
	top_bar.add_child(disc_btn)

	size_btn = Button.new()
	size_btn.name = "SizeCycleButton"
	size_btn.rect_min_size = Vector2(200, 38)
	size_btn.add_font_override("font", body_font)
	size_btn.connect("pressed", self, "_on_cycle_size")
	top_bar.add_child(size_btn)

	players_btn = Button.new()
	players_btn.name = "PlayersCycleButton"
	players_btn.rect_min_size = Vector2(240, 38)
	players_btn.add_font_override("font", body_font)
	players_btn.connect("pressed", self, "_on_cycle_players")
	top_bar.add_child(players_btn)

	# 4 tarjetas de jugadores (J1-J4) para elegir dispositivo, equipo y esquema individual
	var cards_grid = GridContainer.new()
	cards_grid.name = "TournamentPlayerCardsGrid"
	cards_grid.columns = 4
	cards_grid.add_constant_override("hseparation", 10)
	cards_grid.add_constant_override("vseparation", 8)
	cards_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(cards_grid)

	setup_cards = []
	var ring_cols = [
		Color(0.0, 0.82, 1.0, 1.0),
		Color(1.0, 0.28, 0.20, 1.0),
		Color(0.20, 0.92, 0.44, 1.0),
		Color(1.0, 0.84, 0.20, 1.0)
	]
	for i in range(4):
		var slot_num: int = i + 1
		var card = PanelContainer.new()
		card.name = "TournamentCardJ%d" % slot_num
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_stylebox_override("panel", _make_card_style(ring_cols[i], Color(0.04, 0.06, 0.11, 0.94)))
		cards_grid.add_child(card)

		var cv = VBoxContainer.new()
		cv.add_constant_override("separation", 5)
		card.add_child(cv)

		var hdr = Label.new()
		hdr.text = "J%d" % slot_num
		hdr.align = Label.ALIGN_CENTER
		hdr.add_font_override("font", body_font)
		hdr.add_color_override("font_color", ring_cols[i])
		cv.add_child(hdr)

		var dev_btn = Button.new()
		dev_btn.rect_min_size = Vector2(0, 30)
		dev_btn.add_font_override("font", body_font)
		dev_btn.connect("pressed", self, "_on_tourn_card_cycle_device", [slot_num])
		cv.add_child(dev_btn)

		var team_btn = Button.new()
		team_btn.rect_min_size = Vector2(0, 28)
		team_btn.add_font_override("font", body_font)
		team_btn.connect("pressed", self, "_on_tourn_card_toggle_team", [slot_num])
		cv.add_child(team_btn)

		var scheme_btn = Button.new()
		scheme_btn.rect_min_size = Vector2(0, 28)
		scheme_btn.add_font_override("font", body_font)
		scheme_btn.connect("pressed", self, "_on_tourn_card_toggle_scheme", [slot_num])
		cv.add_child(scheme_btn)

		var hint_l = Label.new()
		hint_l.align = Label.ALIGN_CENTER
		hint_l.autowrap = true
		hint_l.add_font_override("font", body_font)
		hint_l.add_color_override("font_color", Color(0.76, 0.86, 0.96, 0.92))
		cv.add_child(hint_l)

		setup_cards.append({
			"slot": slot_num,
			"card": card,
			"dev_btn": dev_btn,
			"team_btn": team_btn,
			"scheme_btn": scheme_btn,
			"hint_lbl": hint_l
		})

	setup_warning_lbl = Label.new()
	setup_warning_lbl.name = "TournamentWarningLabel"
	setup_warning_lbl.align = Label.ALIGN_CENTER
	setup_warning_lbl.autowrap = true
	setup_warning_lbl.add_font_override("font", body_font)
	setup_warning_lbl.add_color_override("font_color", Color(1.0, 0.42, 0.32, 1.0))
	setup_warning_lbl.text = "Conecta al menos 1 mando (1 Mando + Teclado o hasta 4 Mandos)"
	setup_warning_lbl.visible = false
	vbox.add_child(setup_warning_lbl)

	var start_row = HBoxContainer.new()
	start_row.alignment = BoxContainer.ALIGN_CENTER
	start_row.add_constant_override("separation", 18)
	vbox.add_child(start_row)

	start_tournament_btn = Button.new()
	start_tournament_btn.name = "StartTournamentButton"
	start_tournament_btn.text = "Iniciar Partida"
	start_tournament_btn.rect_min_size = Vector2(220, 40)
	start_tournament_btn.add_font_override("font", btn_font)
	start_tournament_btn.connect("pressed", self, "_on_start_tournament_pressed")
	start_row.add_child(start_tournament_btn)

	_refresh_setup_labels()

func _build_bracket_ui() -> void:
	var bracket_root = VBoxContainer.new()
	bracket_root.name = "BracketRoot"
	bracket_root.anchor_right = 1.0
	bracket_root.anchor_bottom = 1.0
	bracket_root.add_constant_override("separation", 12)
	body_container.add_child(bracket_root)

	champion_panel = PanelContainer.new()
	champion_panel.name = "ChampionPanel"
	champion_panel.visible = false
	champion_panel.add_stylebox_override("panel", _make_card_style(Color(1.0, 0.82, 0.22, 1.0), Color(0.14, 0.11, 0.04, 0.95)))
	bracket_root.add_child(champion_panel)

	champion_label = Label.new()
	champion_label.name = "ChampionLabel"
	champion_label.align = Label.ALIGN_CENTER
	champion_label.add_font_override("font", preload("res://scenes/fonts/MenuSubtitleFont.tres"))
	champion_label.add_color_override("font_color", Color(1.0, 0.88, 0.32, 1.0))
	champion_panel.add_child(champion_label)

	bracket_scroll = ScrollContainer.new()
	bracket_scroll.name = "BracketScroll"
	bracket_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bracket_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bracket_root.add_child(bracket_scroll)

	bracket_hbox = HBoxContainer.new()
	bracket_hbox.name = "BracketColumns"
	bracket_hbox.add_constant_override("separation", 22)
	bracket_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bracket_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bracket_hbox.alignment = BoxContainer.ALIGN_CENTER
	bracket_scroll.add_child(bracket_hbox)

	var btn_font = preload("res://scenes/fonts/ButtonRussoFont.tres")

	play_next_btn = Button.new()
	play_next_btn.name = "PlayNextMatchButton"
	play_next_btn.text = "Jugar Siguiente Cruce"
	play_next_btn.rect_min_size = Vector2(240, 44)
	play_next_btn.add_font_override("font", btn_font)
	play_next_btn.connect("pressed", self, "play_next_match")
	bottom_buttons.add_child(play_next_btn)

	new_tournament_btn = Button.new()
	new_tournament_btn.name = "NewTournamentButton"
	new_tournament_btn.text = "Nuevo Torneo"
	new_tournament_btn.rect_min_size = Vector2(180, 44)
	new_tournament_btn.add_font_override("font", btn_font)
	new_tournament_btn.connect("pressed", self, "_on_new_tournament_pressed")
	bottom_buttons.add_child(new_tournament_btn)

	back_title_btn = Button.new()
	back_title_btn.name = "BackToTitleButton"
	back_title_btn.text = "Volver al Titulo"
	back_title_btn.rect_min_size = Vector2(200, 44)
	back_title_btn.add_font_override("font", btn_font)
	back_title_btn.connect("pressed", self, "_on_back_to_title_pressed")
	bottom_buttons.add_child(back_title_btn)

func _refresh_setup_labels() -> void:
	var cfg: Dictionary = DISCIPLINES[_discipline_idx]
	var is_fb: bool = (str(cfg["id"]) == "football")
	var max_slots: int = 4 if is_fb else 2
	var gs = get_node_or_null("/root/GameSettings")

	if disc_btn:
		disc_btn.text = "< " + str(cfg["label"]) + " >"
	if size_btn:
		size_btn.text = "< %d Participantes >" % _size_value
	if players_btn:
		if not _two_players:
			players_btn.text = "< 1 Jugador >"
		elif is_fb and _coop_team:
			players_btn.text = "< Multijugador Local (Coop) >"
		else:
			players_btn.text = "< Multijugador Local >"

	for i in range(setup_cards.size()):
		var c: Dictionary = setup_cards[i]
		var slot_num: int = int(c["slot"])
		var show_card: bool = (slot_num <= max_slots) if _two_players else (slot_num == 1)
		c["card"].visible = show_card
		if not show_card or not gs:
			continue
		var pcfg: Dictionary = gs.get_player_config(slot_num)
		var is_en: bool = bool(pcfg.get("enabled", false))
		c["dev_btn"].text = gs.get_local_device_label(pcfg)
		c["team_btn"].visible = is_fb and _two_players
		c["team_btn"].disabled = not is_en
		c["team_btn"].text = "Equipo Azul" if str(pcfg.get("team", "home")) == "home" else "Equipo Rojo"
		c["scheme_btn"].disabled = not is_en
		c["scheme_btn"].text = gs.get_local_scheme_label(pcfg)
		c["hint_lbl"].text = gs.get_local_scheme_hint(pcfg) if is_en else "IA"

	var can_go: bool = true
	if _two_players and gs and gs.has_method("can_start_local_multiplayer"):
		can_go = gs.can_start_local_multiplayer(max_slots)
	if start_tournament_btn:
		start_tournament_btn.disabled = not can_go
	if setup_warning_lbl:
		setup_warning_lbl.visible = not can_go

func _on_tourn_card_cycle_device(slot_num: int) -> void:
	var gs = get_node_or_null("/root/GameSettings")
	if gs and gs.has_method("cycle_local_player_device"):
		gs.cycle_local_player_device(slot_num)
	_refresh_setup_labels()

func _on_tourn_card_toggle_team(slot_num: int) -> void:
	var gs = get_node_or_null("/root/GameSettings")
	var fmt: String = str(DISCIPLINES[_discipline_idx]["format"])
	if gs and gs.has_method("toggle_local_player_team"):
		gs.toggle_local_player_team(slot_num, fmt)
	_refresh_setup_labels()

func _on_tourn_card_toggle_scheme(slot_num: int) -> void:
	var gs = get_node_or_null("/root/GameSettings")
	if gs and gs.has_method("toggle_local_player_scheme"):
		gs.toggle_local_player_scheme(slot_num)
	_refresh_setup_labels()

func _on_cycle_discipline() -> void:
	_discipline_idx = (_discipline_idx + 1) % DISCIPLINES.size()
	if str(DISCIPLINES[_discipline_idx]["id"]) != "football":
		_coop_team = false
	_refresh_setup_labels()

func _on_cycle_size() -> void:
	_size_value = 8 if _size_value == 4 else 4
	_refresh_setup_labels()

func _on_cycle_players() -> void:
	var is_fb: bool = str(DISCIPLINES[_discipline_idx]["id"]) == "football"
	if not _two_players:
		_two_players = true
		_coop_team = false
	elif is_fb and not _coop_team:
		_coop_team = true
	else:
		_two_players = false
		_coop_team = false
	_refresh_setup_labels()

func _on_start_tournament_pressed() -> void:
	var cfg: Dictionary = DISCIPLINES[_discipline_idx]
	create_tournament(str(cfg["id"]), _size_value, _two_players, str(cfg["format"]), _coop_team)

func create_tournament(discipline: String, size: int = 4, two_players: bool = false, football_format: String = "5v5", same_team: bool = false) -> Dictionary:
	var gs = get_node_or_null("/root/GameSettings")
	var state: Dictionary = {}
	if gs and gs.has_method("start_tournament"):
		state = gs.start_tournament(discipline, size, two_players, football_format, same_team)
	_refresh_view()
	return state

func _refresh_view() -> void:
	var gs = get_node_or_null("/root/GameSettings")
	var has_active: bool = (gs != null and "tournament_state" in gs and not gs.tournament_state.empty())
	var bracket_root = body_container.get_node_or_null("BracketRoot")

	if not has_active:
		if setup_panel:
			setup_panel.visible = true
		if bracket_root:
			bracket_root.visible = false
		if play_next_btn:
			play_next_btn.visible = false
		if new_tournament_btn:
			new_tournament_btn.visible = false
		if header_label:
			header_label.text = "MODO TORNEO"
		if sub_header_label:
			sub_header_label.text = "Elige disciplina, tamaño de llave y jugadores"
		if disc_btn:
			disc_btn.grab_focus()
		return

	if setup_panel:
		setup_panel.visible = false
	if bracket_root:
		bracket_root.visible = true

	var st: Dictionary = gs.tournament_state
	var disc_name: String = "PELEAS 1 VS 1" if str(st.get("discipline", "fight")) == "fight" else ("FUTBOL " + str(st.get("football_format", "5v5")).to_upper())
	if header_label:
		header_label.text = "TORNEO DE " + disc_name

	var finished: bool = bool(st.get("finished", false))
	var champ: String = str(st.get("champion", ""))
	if finished:
		if sub_header_label:
			sub_header_label.text = "TORNEO FINALIZADO"
		if champion_panel and champion_label:
			champion_panel.visible = true
			champion_label.text = "CAMPEON DEL TORNEO:  " + champ.to_upper()
		if play_next_btn:
			play_next_btn.visible = false
		if new_tournament_btn:
			new_tournament_btn.visible = true
	else:
		if champion_panel:
			champion_panel.visible = false
		var r_idx: int = int(st.get("current_round", 0))
		var r_name: String = gs.get_tournament_round_name(r_idx) if gs.has_method("get_tournament_round_name") else ("RONDA %d" % (r_idx + 1))
		if sub_header_label:
			sub_header_label.text = "Ronda actual: %s  (%d participantes)" % [r_name, int(st.get("size", 4))]
		var next_idx: int = gs.get_next_human_tournament_match_index() if gs.has_method("get_next_human_tournament_match_index") else -1
		if play_next_btn:
			play_next_btn.visible = (next_idx != -1)
		if new_tournament_btn:
			new_tournament_btn.visible = true

	_rebuild_bracket_columns(st, gs)

	if play_next_btn and play_next_btn.visible:
		play_next_btn.grab_focus()
	elif back_title_btn:
		back_title_btn.grab_focus()

func _rebuild_bracket_columns(st: Dictionary, gs) -> void:
	for ch in bracket_hbox.get_children():
		ch.queue_free()

	var rounds: Array = st.get("rounds", [])
	var cur_round: int = int(st.get("current_round", 0))
	var next_human_idx: int = gs.get_next_human_tournament_match_index() if (gs and gs.has_method("get_next_human_tournament_match_index")) else -1
	var body_font = preload("res://scenes/fonts/BodyGamesFont.tres")
	var sub_font = preload("res://scenes/fonts/MenuSubtitleFont.tres")

	for r_i in range(rounds.size()):
		var col = VBoxContainer.new()
		col.add_constant_override("separation", 10)
		col.rect_min_size = Vector2(260, 0)
		col.alignment = BoxContainer.ALIGN_CENTER
		bracket_hbox.add_child(col)

		var r_title = Label.new()
		r_title.align = Label.ALIGN_CENTER
		r_title.text = gs.get_tournament_round_name(r_i) if (gs and gs.has_method("get_tournament_round_name")) else ("RONDA %d" % (r_i + 1))
		r_title.add_font_override("font", sub_font)
		r_title.add_color_override("font_color", Color(1.0, 0.82, 0.36, 1.0) if r_i == cur_round else Color(0.7, 0.82, 0.94, 0.9))
		col.add_child(r_title)

		var matches: Array = rounds[r_i]
		for m_i in range(matches.size()):
			var m: Dictionary = matches[m_i]
			var is_next: bool = (r_i == cur_round and m_i == next_human_idx)
			var win: String = str(m.get("winner", ""))
			var bcol: Color = Color(1.0, 0.84, 0.24, 1.0) if is_next else (Color(0.22, 0.92, 0.48, 0.85) if win != "" else Color(0.0, 0.72, 0.95, 0.6))
			var card = PanelContainer.new()
			card.add_stylebox_override("panel", _make_card_style(bcol, Color(0.06, 0.09, 0.16, 0.94)))
			col.add_child(card)

			var cv = VBoxContainer.new()
			cv.add_constant_override("separation", 4)
			card.add_child(cv)

			var a_lbl = Label.new()
			a_lbl.text = str(m.get("a", "TBD"))
			a_lbl.add_font_override("font", body_font)
			a_lbl.add_color_override("font_color", Color(0.32, 1.0, 0.52, 1.0) if win == str(m.get("a", "")) else Color(0.92, 0.96, 1.0, 1.0))
			cv.add_child(a_lbl)

			var vs_lbl = Label.new()
			var sc: String = str(m.get("score", ""))
			vs_lbl.text = ("Resultado: " + sc) if sc != "" else ("PROXIMO CRUCE" if is_next else "vs")
			vs_lbl.add_font_override("font", body_font)
			vs_lbl.add_color_override("font_color", Color(1.0, 0.84, 0.26, 1.0) if is_next else Color(0.55, 0.72, 0.88, 0.85))
			cv.add_child(vs_lbl)

			var b_lbl = Label.new()
			b_lbl.text = str(m.get("b", "TBD"))
			b_lbl.add_font_override("font", body_font)
			b_lbl.add_color_override("font_color", Color(0.32, 1.0, 0.52, 1.0) if win == str(m.get("b", "")) else Color(0.92, 0.96, 1.0, 1.0))
			cv.add_child(b_lbl)

func play_next_match() -> void:
	var gs = get_node_or_null("/root/GameSettings")
	if not gs or gs.tournament_state.empty():
		return
	var next_idx: int = gs.get_next_human_tournament_match_index()
	if next_idx == -1:
		gs.simulate_pending_ai_tournament_matches()
		_refresh_view()
		return

	gs.prepare_tournament_match(next_idx)
	var disc: String = str(gs.tournament_state.get("discipline", "fight"))
	var target_scene: String = "res://scenes/FightArena.tscn" if disc == "fight" else "res://scenes/FootballPitch.tscn"
	if gs.has_method("transition_to_scene"):
		gs.transition_to_scene(target_scene, Color(1.0, 0.82, 0.25, 1.0))
	elif get_tree():
		get_tree().change_scene(target_scene)

func advance_match_result(left_side_won: bool, score_text: String = "") -> void:
	var gs = get_node_or_null("/root/GameSettings")
	if gs and gs.has_method("report_tournament_match_result"):
		gs.report_tournament_match_result(left_side_won, score_text)
	_refresh_view()

func _on_new_tournament_pressed() -> void:
	var gs = get_node_or_null("/root/GameSettings")
	if gs and gs.has_method("clear_tournament"):
		gs.clear_tournament()
	_refresh_view()

func _on_back_to_title_pressed() -> void:
	var gs = get_node_or_null("/root/GameSettings")
	if gs and gs.has_method("clear_tournament"):
		gs.clear_tournament()
	if gs and gs.has_method("transition_to_scene"):
		gs.transition_to_scene("res://scenes/TitleScreen.tscn", Color(0.0, 0.83, 1.0, 1.0))
	elif get_tree():
		get_tree().change_scene("res://scenes/TitleScreen.tscn")
