extends Control

onready var start_button = $MainLayout/ContentVBox/ButtonsVBox/StartButton
onready var continue_button = $MainLayout/ContentVBox/ButtonsVBox/ContinueButton
onready var local_mp_button = $MainLayout/ContentVBox/ButtonsVBox/LocalMultiplayerButton if has_node("MainLayout/ContentVBox/ButtonsVBox/LocalMultiplayerButton") else null
onready var tournament_button = $MainLayout/ContentVBox/ButtonsVBox/TournamentButton if has_node("MainLayout/ContentVBox/ButtonsVBox/TournamentButton") else null
onready var admin_button = $MainLayout/ContentVBox/ButtonsVBox/AdminButton
onready var config_button = $MainLayout/ContentVBox/ButtonsVBox/ConfigButton if has_node("MainLayout/ContentVBox/ButtonsVBox/ConfigButton") else ($ConfigButton if has_node("ConfigButton") else null)
onready var bg_texture = $Background/TextureRect if has_node("Background/TextureRect") else null

var admin_overlay = null
var _btn_base_x: Dictionary = {}
var _bg_tween = null
var _bg_base_pos: Vector2 = Vector2(-24.0, -16.0)
var _bg_focus_offset: Vector2 = Vector2.ZERO
var _bg_mouse_offset: Vector2 = Vector2.ZERO
var _bg_cur_offset: Vector2 = Vector2.ZERO
var _bg_target_scale: float = 1.04
var _bg_drift_time: float = 0.0
var _footer_legend: HBoxContainer = null
var quit_confirm_panel = null
var quit_confirm_no_btn = null
var quit_confirm_yes_btn = null
var local_mp_panel = null
var local_mp_mode_btn = null
var local_mp_cards: Array = []
var local_mp_warning_lbl = null
var local_mp_play_btn = null
var local_mp_back_btn = null
var _local_mp_mode_idx: int = 0 # 0=Pelea 1v1, 1=Futbol 2v2, 2=Futbol 5v5

const LOCAL_MP_MODES = [
	{"id": "fight_1v1", "label": "Pelea 1 vs 1", "format": "11v11", "scene": "res://scenes/FightArena.tscn", "is_football": false},
	{"id": "football_2v2", "label": "Futbol 2 vs 2", "format": "2v2", "scene": "res://scenes/FootballPitch.tscn", "is_football": true},
	{"id": "football_5v5", "label": "Futbol 5 vs 5", "format": "5v5", "scene": "res://scenes/FootballPitch.tscn", "is_football": true}
]

func _ready() -> void:
	var am = get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_music"):
		am.play_music("menu")
	if start_button:
		start_button.connect("pressed", self, "_on_StartButton_pressed")
	if continue_button:
		continue_button.connect("pressed", self, "_on_ContinueButton_pressed")
	if local_mp_button:
		local_mp_button.connect("pressed", self, "_on_LocalMultiplayerButton_pressed")
	if tournament_button:
		tournament_button.connect("pressed", self, "_on_TournamentButton_pressed")
	if admin_button:
		admin_button.visible = false
		admin_button.connect("pressed", self, "_on_AdminButton_pressed")
	if config_button:
		config_button.connect("pressed", self, "_on_ConfigButton_pressed")

	if bg_texture:
		_bg_base_pos = bg_texture.rect_position

	_connect_tekken_button_fx()
	_refresh_continue_state()
	_setup_admin_overlay()
	_setup_local_mp_panel()
	_setup_quit_confirm_panel()
	_setup_footer_legend()
	_setup_focus()

	var so = get_node_or_null("/root/SettingsOverlay")
	if so and so.has_signal("settings_closed") and not so.is_connected("settings_closed", self, "_setup_focus"):
		so.connect("settings_closed", self, "_setup_focus")
	var gs = get_node_or_null("/root/GameSettings")
	if gs and gs.has_signal("input_device_changed") and not gs.is_connected("input_device_changed", self, "_on_input_device_changed"):
		gs.connect("input_device_changed", self, "_on_input_device_changed")
	if gs and gs.has_signal("local_devices_changed") and not gs.is_connected("local_devices_changed", self, "_refresh_local_mp_ui"):
		gs.connect("local_devices_changed", self, "_refresh_local_mp_ui")

func _on_input_device_changed(_dev: String) -> void:
	_refresh_footer_legend_items()

func _process(delta: float) -> void:
	if bg_texture:
		_bg_drift_time += delta
		var drift := Vector2(sin(_bg_drift_time * 0.35) * 4.5, cos(_bg_drift_time * 0.28) * 3.0)
		var target_off := _bg_focus_offset + _bg_mouse_offset + drift
		_bg_cur_offset = _bg_cur_offset.linear_interpolate(target_off, clamp(delta * 5.0, 0.0, 1.0))
		bg_texture.rect_position = _bg_base_pos + _bg_cur_offset
		bg_texture.rect_scale = Vector2(_bg_target_scale, _bg_target_scale)

func _setup_footer_legend() -> void:
	if _footer_legend:
		return
	var gs = get_node_or_null("/root/GameSettings")
	var using_pad: bool = gs.is_using_gamepad() if (gs and gs.has_method("is_using_gamepad")) else false
	var is_ps: bool = gs.is_playstation_controller(0) if (gs and gs.has_method("is_playstation_controller")) else false

	var bar = PanelContainer.new()
	bar.name = "FooterLegendBar"
	bar.anchor_left = 0.0
	bar.anchor_top = 1.0
	bar.anchor_right = 1.0
	bar.anchor_bottom = 1.0
	bar.margin_left = 56.0
	bar.margin_top = -46.0
	bar.margin_right = -56.0
	bar.margin_bottom = -12.0
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.06, 0.11, 0.78)
	sb.border_color = Color(0.0, 0.831, 1.0, 0.45)
	sb.border_width_left = 3
	sb.corner_radius_top_left = 8
	sb.corner_radius_bottom_right = 8
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 4.0
	sb.content_margin_bottom = 4.0
	bar.add_stylebox_override("panel", sb)
	add_child(bar)

	_footer_legend = HBoxContainer.new()
	_footer_legend.alignment = BoxContainer.ALIGN_BEGIN
	_footer_legend.add_constant_override("separation", 20)
	bar.add_child(_footer_legend)
	_refresh_footer_legend_items()

func _refresh_footer_legend_items() -> void:
	if not _footer_legend:
		return
	for ch in _footer_legend.get_children():
		ch.queue_free()
	var gs = get_node_or_null("/root/GameSettings")
	var using_pad: bool = gs.is_using_gamepad() if (gs and gs.has_method("is_using_gamepad")) else false
	var is_ps: bool = gs.is_playstation_controller(0) if (gs and gs.has_method("is_playstation_controller")) else false

	var accept_ic = "playstation_button_color_cross.png" if (using_pad and is_ps) else ("xbox_button_color_a.png" if using_pad else "keyboard_z.png")
	var cancel_ic = "playstation_button_color_circle.png" if (using_pad and is_ps) else ("xbox_button_color_b.png" if using_pad else "keyboard_escape.png")
	var nav_ic = "playstation_stick_l.png" if (using_pad and is_ps) else ("xbox_stick_l.png" if using_pad else "keyboard_arrow_up.png")

	_add_prompt_chip(_footer_legend, nav_ic, "NAVEGAR")
	_add_prompt_chip(_footer_legend, accept_ic, "SELECCIONAR")
	_add_prompt_chip(_footer_legend, cancel_ic, "SALIR")

func _add_prompt_chip(parent: HBoxContainer, icon_file: String, label_txt: String) -> void:
	var row = HBoxContainer.new()
	row.add_constant_override("separation", 6)
	var path = "res://assets/textures/ui/prompts/" + icon_file
	if ResourceLoader.exists(path):
		var tr = TextureRect.new()
		tr.rect_min_size = Vector2(20, 20)
		tr.expand = true
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture = load(path)
		row.add_child(tr)
	var lbl = Label.new()
	lbl.text = label_txt
	lbl.add_font_override("font", preload("res://scenes/fonts/BodyGamesFont.tres"))
	lbl.add_color_override("font_color", Color(0.88, 0.93, 0.98))
	row.add_child(lbl)
	parent.add_child(row)

func _input(event) -> void:
	var so = get_node_or_null("/root/SettingsOverlay")
	if so and so.has_method("is_open") and so.is_open():
		return

	if event is InputEventMouseMotion and bg_texture:
		var vp_size = get_viewport_rect().size
		if vp_size.x > 0.0 and vp_size.y > 0.0:
			var nx = (event.position.x / vp_size.x - 0.5) * 2.0
			var ny = (event.position.y / vp_size.y - 0.5) * 2.0
			_bg_mouse_offset = Vector2(-nx * 5.0, -ny * 3.5)

	if quit_confirm_panel and quit_confirm_panel.visible:
		if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and not event.echo and event.scancode == KEY_ESCAPE):
			get_tree().set_input_as_handled()
			_hide_quit_confirm()
		return

	if local_mp_panel and local_mp_panel.visible:
		if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and not event.echo and event.scancode == KEY_ESCAPE):
			get_tree().set_input_as_handled()
			_hide_local_mp_panel()
		return

	if admin_overlay and admin_overlay.visible:
		if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and not event.echo and event.scancode == KEY_ESCAPE):
			admin_overlay.visible = false
			get_tree().set_input_as_handled()
			_setup_focus()
		return

	var is_esc = (event is InputEventKey and event.pressed and not event.echo and event.scancode == KEY_ESCAPE)
	var is_joy_start = (event is InputEventJoypadButton and event.pressed and (event.button_index == JOY_BUTTON_11 or event.button_index == JOY_BUTTON_9))
	if is_joy_start:
		get_tree().set_input_as_handled()
		_on_ConfigButton_pressed()
	elif event.is_action_pressed("ui_cancel") or is_esc:
		get_tree().set_input_as_handled()
		_show_quit_confirm()

func _setup_quit_confirm_panel() -> void:
	if quit_confirm_panel:
		return
	var layer = CanvasLayer.new()
	layer.name = "QuitConfirmLayer"
	layer.layer = 40
	add_child(layer)

	quit_confirm_panel = PanelContainer.new()
	quit_confirm_panel.name = "QuitConfirmPanel"
	quit_confirm_panel.theme = preload("res://scenes/fonts/MenuTheme.tres")
	quit_confirm_panel.anchor_left = 0.5
	quit_confirm_panel.anchor_top = 0.5
	quit_confirm_panel.anchor_right = 0.5
	quit_confirm_panel.anchor_bottom = 0.5
	quit_confirm_panel.margin_left = -225.0
	quit_confirm_panel.margin_top = -88.0
	quit_confirm_panel.margin_right = 225.0
	quit_confirm_panel.margin_bottom = 88.0
	quit_confirm_panel.visible = false
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.055, 0.071, 0.114, 0.96)
	sb.border_color = Color(0.0, 0.831, 1.0, 0.92)
	sb.border_width_left = 6
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 2
	sb.corner_radius_top_left = 14
	sb.corner_radius_bottom_right = 14
	sb.content_margin_left = 20.0
	sb.content_margin_right = 20.0
	sb.content_margin_top = 16.0
	sb.content_margin_bottom = 16.0
	quit_confirm_panel.add_stylebox_override("panel", sb)
	layer.add_child(quit_confirm_panel)

	var vbox = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGN_CENTER
	vbox.add_constant_override("separation", 18)
	quit_confirm_panel.add_child(vbox)

	var lbl = Label.new()
	lbl.text = "Cerrar Gekitotsu Turf Pitch?"
	lbl.align = Label.ALIGN_CENTER
	lbl.add_font_override("font", preload("res://scenes/fonts/MenuSubtitleFont.tres"))
	lbl.add_color_override("font_color", Color(1.0, 0.82, 0.4, 1.0))
	lbl.add_color_override("font_color_shadow", Color(0, 0, 0, 0.9))
	lbl.add_constant_override("shadow_offset_x", 1)
	lbl.add_constant_override("shadow_offset_y", 2)
	vbox.add_child(lbl)

	var hbox = HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGN_CENTER
	hbox.add_constant_override("separation", 18)
	vbox.add_child(hbox)

	quit_confirm_no_btn = Button.new()
	quit_confirm_no_btn.name = "QuitNoButton"
	quit_confirm_no_btn.text = "No"
	quit_confirm_no_btn.rect_min_size = Vector2(120, 38)
	quit_confirm_no_btn.connect("pressed", self, "_hide_quit_confirm")
	hbox.add_child(quit_confirm_no_btn)

	quit_confirm_yes_btn = Button.new()
	quit_confirm_yes_btn.name = "QuitYesButton"
	quit_confirm_yes_btn.text = "Si, Salir"
	quit_confirm_yes_btn.rect_min_size = Vector2(120, 38)
	quit_confirm_yes_btn.connect("pressed", self, "_on_confirm_quit_game")
	hbox.add_child(quit_confirm_yes_btn)

	quit_confirm_no_btn.focus_neighbour_right = quit_confirm_yes_btn.get_path()
	quit_confirm_no_btn.focus_neighbour_left = quit_confirm_yes_btn.get_path()
	quit_confirm_yes_btn.focus_neighbour_left = quit_confirm_no_btn.get_path()
	quit_confirm_yes_btn.focus_neighbour_right = quit_confirm_no_btn.get_path()

func _show_quit_confirm() -> void:
	_setup_quit_confirm_panel()
	if quit_confirm_panel:
		quit_confirm_panel.visible = true
	if quit_confirm_no_btn:
		quit_confirm_no_btn.grab_focus()

func _hide_quit_confirm() -> void:
	if quit_confirm_panel:
		quit_confirm_panel.visible = false
	_setup_focus()

func _on_confirm_quit_game() -> void:
	get_tree().quit(0)

func _setup_local_mp_panel() -> void:
	if local_mp_panel:
		return
	var layer = CanvasLayer.new()
	layer.name = "LocalMultiplayerLayer"
	layer.layer = 35
	add_child(layer)

	local_mp_panel = PanelContainer.new()
	local_mp_panel.name = "LocalMultiplayerPanel"
	local_mp_panel.theme = preload("res://scenes/fonts/MenuTheme.tres")
	local_mp_panel.anchor_left = 0.5
	local_mp_panel.anchor_top = 0.5
	local_mp_panel.anchor_right = 0.5
	local_mp_panel.anchor_bottom = 0.5
	local_mp_panel.margin_left = -450.0
	local_mp_panel.margin_top = -255.0
	local_mp_panel.margin_right = 450.0
	local_mp_panel.margin_bottom = 255.0
	local_mp_panel.visible = false
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.07, 0.12, 0.97)
	sb.border_color = Color(0.0, 0.831, 1.0, 0.95)
	sb.border_width_left = 6
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 2
	sb.corner_radius_top_left = 14
	sb.corner_radius_bottom_right = 14
	sb.content_margin_left = 20.0
	sb.content_margin_right = 20.0
	sb.content_margin_top = 16.0
	sb.content_margin_bottom = 16.0
	local_mp_panel.add_stylebox_override("panel", sb)
	layer.add_child(local_mp_panel)

	var vbox = VBoxContainer.new()
	vbox.add_constant_override("separation", 10)
	local_mp_panel.add_child(vbox)

	var body_font = preload("res://scenes/fonts/BodyGamesFont.tres")
	var btn_font = preload("res://scenes/fonts/ButtonRussoFont.tres")
	var sub_font = preload("res://scenes/fonts/MenuSubtitleFont.tres")

	var title_lbl = Label.new()
	title_lbl.text = "MULTIJUGADOR LOCAL (HASTA 4 MANDOS)"
	title_lbl.align = Label.ALIGN_CENTER
	title_lbl.add_font_override("font", sub_font)
	title_lbl.add_color_override("font_color", Color(1.0, 0.82, 0.4, 1.0))
	vbox.add_child(title_lbl)

	var mode_row = HBoxContainer.new()
	mode_row.alignment = BoxContainer.ALIGN_CENTER
	mode_row.add_constant_override("separation", 12)
	vbox.add_child(mode_row)
	var mode_lbl = Label.new()
	mode_lbl.text = "Modo:"
	mode_lbl.rect_min_size = Vector2(90, 34)
	mode_lbl.valign = Label.VALIGN_CENTER
	mode_lbl.add_font_override("font", body_font)
	mode_row.add_child(mode_lbl)
	local_mp_mode_btn = Button.new()
	local_mp_mode_btn.name = "LocalModeCycleButton"
	local_mp_mode_btn.rect_min_size = Vector2(300, 36)
	local_mp_mode_btn.add_font_override("font", btn_font)
	local_mp_mode_btn.connect("pressed", self, "_on_local_mp_cycle_mode")
	mode_row.add_child(local_mp_mode_btn)

	# 4 tarjetas de configuracion por jugador (J1-J4)
	var cards_grid = GridContainer.new()
	cards_grid.name = "LocalPlayerCardsGrid"
	cards_grid.columns = 4
	cards_grid.add_constant_override("hseparation", 10)
	cards_grid.add_constant_override("vseparation", 10)
	cards_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(cards_grid)

	local_mp_cards = []
	var ring_cols = [
		Color(0.0, 0.82, 1.0, 1.0),
		Color(1.0, 0.28, 0.20, 1.0),
		Color(0.20, 0.92, 0.44, 1.0),
		Color(1.0, 0.84, 0.20, 1.0)
	]
	for i in range(4):
		var slot_num: int = i + 1
		var card = PanelContainer.new()
		card.name = "PlayerCardJ%d" % slot_num
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var csb = StyleBoxFlat.new()
		csb.bg_color = Color(0.04, 0.06, 0.11, 0.94)
		csb.border_color = ring_cols[i]
		csb.border_width_top = 4
		csb.border_width_left = 1
		csb.border_width_right = 1
		csb.border_width_bottom = 2
		csb.corner_radius_top_left = 8
		csb.corner_radius_bottom_right = 8
		csb.content_margin_left = 8.0
		csb.content_margin_right = 8.0
		csb.content_margin_top = 8.0
		csb.content_margin_bottom = 8.0
		card.add_stylebox_override("panel", csb)
		cards_grid.add_child(card)

		var cv = VBoxContainer.new()
		cv.add_constant_override("separation", 6)
		card.add_child(cv)

		var hdr = Label.new()
		hdr.text = "JUGADOR %d (J%d)" % [slot_num, slot_num]
		hdr.align = Label.ALIGN_CENTER
		hdr.add_font_override("font", body_font)
		hdr.add_color_override("font_color", ring_cols[i])
		cv.add_child(hdr)

		var dev_btn = Button.new()
		dev_btn.name = "DeviceBtnJ%d" % slot_num
		dev_btn.rect_min_size = Vector2(0, 34)
		dev_btn.add_font_override("font", body_font)
		dev_btn.connect("pressed", self, "_on_local_card_cycle_device", [slot_num])
		cv.add_child(dev_btn)

		var team_btn = Button.new()
		team_btn.name = "TeamBtnJ%d" % slot_num
		team_btn.rect_min_size = Vector2(0, 32)
		team_btn.add_font_override("font", body_font)
		team_btn.connect("pressed", self, "_on_local_card_toggle_team", [slot_num])
		cv.add_child(team_btn)

		var scheme_btn = Button.new()
		scheme_btn.name = "SchemeBtnJ%d" % slot_num
		scheme_btn.rect_min_size = Vector2(0, 32)
		scheme_btn.add_font_override("font", body_font)
		scheme_btn.connect("pressed", self, "_on_local_card_toggle_scheme", [slot_num])
		cv.add_child(scheme_btn)

		var hint_lbl = Label.new()
		hint_lbl.name = "SchemeHintJ%d" % slot_num
		hint_lbl.align = Label.ALIGN_CENTER
		hint_lbl.autowrap = true
		hint_lbl.add_font_override("font", body_font)
		hint_lbl.add_color_override("font_color", Color(0.76, 0.86, 0.96, 0.92))
		cv.add_child(hint_lbl)

		local_mp_cards.append({
			"slot": slot_num,
			"card": card,
			"dev_btn": dev_btn,
			"team_btn": team_btn,
			"scheme_btn": scheme_btn,
			"hint_lbl": hint_lbl
		})

	var kb_note = Label.new()
	kb_note.name = "LocalControlsSummaryLabel"
	kb_note.align = Label.ALIGN_CENTER
	kb_note.autowrap = true
	kb_note.add_font_override("font", body_font)
	kb_note.add_color_override("font_color", Color(0.84, 0.92, 1.0, 0.95))
	kb_note.text = "Teclado (max. 1 jugador): Flechas + Z/X/A/S/Q/W  |  Mandos: hasta 4 simultaneos (Mando 0..3)"
	vbox.add_child(kb_note)

	local_mp_warning_lbl = Label.new()
	local_mp_warning_lbl.name = "LocalWarningLabel"
	local_mp_warning_lbl.align = Label.ALIGN_CENTER
	local_mp_warning_lbl.autowrap = true
	local_mp_warning_lbl.add_font_override("font", body_font)
	local_mp_warning_lbl.add_color_override("font_color", Color(1.0, 0.42, 0.32, 1.0))
	local_mp_warning_lbl.text = "Conecta al menos 1 mando (1 Mando + Teclado o hasta 4 Mandos)"
	local_mp_warning_lbl.visible = false
	vbox.add_child(local_mp_warning_lbl)

	var actions_row = HBoxContainer.new()
	actions_row.alignment = BoxContainer.ALIGN_CENTER
	actions_row.add_constant_override("separation", 18)
	vbox.add_child(actions_row)

	local_mp_play_btn = Button.new()
	local_mp_play_btn.name = "LocalPlayButton"
	local_mp_play_btn.text = "Iniciar Partida"
	local_mp_play_btn.rect_min_size = Vector2(210, 42)
	local_mp_play_btn.add_font_override("font", btn_font)
	local_mp_play_btn.connect("pressed", self, "_on_local_mp_play_pressed")
	actions_row.add_child(local_mp_play_btn)

	local_mp_back_btn = Button.new()
	local_mp_back_btn.name = "LocalBackButton"
	local_mp_back_btn.text = "Volver"
	local_mp_back_btn.rect_min_size = Vector2(180, 42)
	local_mp_back_btn.add_font_override("font", btn_font)
	local_mp_back_btn.connect("pressed", self, "_hide_local_mp_panel")
	actions_row.add_child(local_mp_back_btn)

	_refresh_local_mp_ui()

func _refresh_local_mp_ui() -> void:
	if not local_mp_panel:
		return
	var gs = get_node_or_null("/root/GameSettings")
	var mode_cfg: Dictionary = LOCAL_MP_MODES[_local_mp_mode_idx]
	var is_fb: bool = bool(mode_cfg["is_football"])
	var max_slots: int = 4 if is_fb else 2

	if local_mp_mode_btn:
		local_mp_mode_btn.text = "< " + str(mode_cfg["label"]) + " >"

	for i in range(local_mp_cards.size()):
		var c: Dictionary = local_mp_cards[i]
		var slot_num: int = int(c["slot"])
		var card_allowed: bool = (slot_num <= max_slots)
		c["card"].visible = card_allowed
		if not card_allowed or not gs:
			continue
		var cfg: Dictionary = gs.get_player_config(slot_num)
		var is_enabled: bool = bool(cfg.get("enabled", false))
		c["dev_btn"].text = "Disp: " + gs.get_local_device_label(cfg)
		c["team_btn"].visible = is_fb
		c["team_btn"].disabled = not is_enabled
		var is_home: bool = (str(cfg.get("team", "home")) == "home")
		c["team_btn"].text = "Equipo Azul" if is_home else "Equipo Rojo"
		c["scheme_btn"].disabled = not is_enabled
		c["scheme_btn"].text = gs.get_local_scheme_label(cfg)
		c["hint_lbl"].text = gs.get_local_scheme_hint(cfg) if is_enabled else "Controlado por IA"

	var can_start: bool = gs.can_start_local_multiplayer(max_slots) if (gs and gs.has_method("can_start_local_multiplayer")) else false
	if local_mp_play_btn:
		local_mp_play_btn.disabled = not can_start
	if local_mp_warning_lbl:
		local_mp_warning_lbl.visible = not can_start

func _on_LocalMultiplayerButton_pressed() -> void:
	_setup_local_mp_panel()
	var gs = get_node_or_null("/root/GameSettings")
	if gs and gs.has_method("refresh_local_input_devices"):
		gs.refresh_local_input_devices()
	_refresh_local_mp_ui()
	if local_mp_panel:
		local_mp_panel.visible = true
	if local_mp_mode_btn:
		local_mp_mode_btn.grab_focus()

func _hide_local_mp_panel() -> void:
	if local_mp_panel:
		local_mp_panel.visible = false
	_setup_focus()

func _on_local_mp_cycle_mode() -> void:
	_local_mp_mode_idx = (_local_mp_mode_idx + 1) % LOCAL_MP_MODES.size()
	_refresh_local_mp_ui()

func _on_local_card_cycle_device(slot_num: int) -> void:
	var gs = get_node_or_null("/root/GameSettings")
	if gs and gs.has_method("cycle_local_player_device"):
		gs.cycle_local_player_device(slot_num)
	_refresh_local_mp_ui()

func _on_local_card_toggle_team(slot_num: int) -> void:
	var gs = get_node_or_null("/root/GameSettings")
	var fmt: String = str(LOCAL_MP_MODES[_local_mp_mode_idx]["format"])
	if gs and gs.has_method("toggle_local_player_team"):
		gs.toggle_local_player_team(slot_num, fmt)
	_refresh_local_mp_ui()

func _on_local_card_toggle_scheme(slot_num: int) -> void:
	var gs = get_node_or_null("/root/GameSettings")
	if gs and gs.has_method("toggle_local_player_scheme"):
		gs.toggle_local_player_scheme(slot_num)
	_refresh_local_mp_ui()

func _on_local_mp_play_pressed() -> void:
	var mode_cfg: Dictionary = LOCAL_MP_MODES[_local_mp_mode_idx]
	var is_fb: bool = bool(mode_cfg["is_football"])
	var max_slots: int = 4 if is_fb else 2
	var gs = get_node_or_null("/root/GameSettings")
	if gs and gs.has_method("configure_local_multiplayer_slots"):
		if not gs.configure_local_multiplayer_slots(str(mode_cfg["format"]), max_slots):
			_refresh_local_mp_ui()
			return
	var target_scene: String = str(mode_cfg["scene"])
	if gs and gs.has_method("transition_to_scene"):
		gs.transition_to_scene(target_scene, Color(0.0, 0.83, 1.0, 1.0))
	elif get_tree():
		get_tree().change_scene(target_scene)

func _on_TournamentButton_pressed() -> void:
	var gs = get_node_or_null("/root/GameSettings")
	if gs and gs.has_method("clear_tournament"):
		gs.clear_tournament()
	if gs and gs.has_method("transition_to_scene"):
		gs.transition_to_scene("res://scenes/TournamentBracket.tscn", Color(1.0, 0.82, 0.25, 1.0))
	elif get_tree():
		get_tree().change_scene("res://scenes/TournamentBracket.tscn")

func _refresh_continue_state() -> void:
	var gs = get_node_or_null("/root/GameSettings")
	var save_exists = gs.has_save() if (gs and gs.has_method("has_save")) else false
	if continue_button:
		continue_button.visible = save_exists
		continue_button.disabled = not save_exists

func _setup_admin_overlay() -> void:
	var host = get_node_or_null("/root/AdminConsole")
	if host and host.get("panel") != null and is_instance_valid(host.panel):
		admin_overlay = host.panel
		return
	var admin_script = load("res://scripts/AdminStoryTree.gd")
	if admin_script:
		admin_overlay = Control.new()
		admin_overlay.set_script(admin_script)
		admin_overlay.name = "AdminOverlay"
		admin_overlay.visible = false
		add_child(admin_overlay)

func _toggle_admin_overlay() -> void:
	if admin_overlay:
		admin_overlay.visible = not admin_overlay.visible
		if admin_overlay.visible and admin_overlay.has_method("refresh_tree"):
			admin_overlay.refresh_tree()

func _on_StartButton_pressed() -> void:
	var gs = get_node_or_null("/root/GameSettings")
	if gs:
		if gs.has_method("reset_to_career_mode"):
			gs.reset_to_career_mode()
		if gs.has_method("reset_save"):
			gs.reset_save()
		gs.story_phase = "CREATE_PLAYER"
		gs.ending_id = ""
		if gs.has_method("save_progress"):
			gs.save_progress({})
	get_tree().root.set_meta("gtp_stats", {
		"discipline": 0,
		"combat": 0,
		"money": 0,
		"reputation": 0,
		"matchday": 1,
		"league_wins": 0,
		"league_losses": 0,
		"day": 1
	})
	var gs_new = get_node_or_null("/root/GameSettings")
	if gs_new and gs_new.has_method("transition_to_scene"):
		gs_new.transition_to_scene("res://scenes/MainGame.tscn", Color(0.0, 0.83, 1.0, 1.0))
	else:
		get_tree().change_scene("res://scenes/MainGame.tscn")

func _on_ContinueButton_pressed() -> void:
	var gs = get_node_or_null("/root/GameSettings")
	if gs and gs.has_method("reset_to_career_mode"):
		gs.reset_to_career_mode()
	if gs and gs.has_method("load_progress"):
		gs.load_progress()
	if gs and gs.has_method("transition_to_scene"):
		gs.transition_to_scene("res://scenes/MainGame.tscn", Color(1.0, 0.78, 0.24, 1.0))
	else:
		get_tree().change_scene("res://scenes/MainGame.tscn")

func _on_AdminButton_pressed() -> void:
	_toggle_admin_overlay()

func _on_ConfigButton_pressed() -> void:
	var so = get_node_or_null("/root/SettingsOverlay")
	if so and so.has_method("open_menu"):
		so.open_menu()

func update_ui() -> void:
	_refresh_continue_state()

func _setup_focus() -> void:
	var btns = []
	if start_button and start_button.visible:
		btns.append(start_button)
	if continue_button and continue_button.visible and not continue_button.disabled:
		btns.append(continue_button)
	if local_mp_button and local_mp_button.visible:
		btns.append(local_mp_button)
	if tournament_button and tournament_button.visible:
		btns.append(tournament_button)
	if admin_button and admin_button.visible:
		btns.append(admin_button)
	if config_button and config_button.visible:
		btns.append(config_button)

	var count = btns.size()
	for i in range(count):
		var b = btns[i]
		b.focus_neighbour_top = btns[(i - 1 + count) % count].get_path()
		b.focus_neighbour_bottom = btns[(i + 1) % count].get_path()

	if count > 0:
		btns[0].grab_focus()

func _connect_tekken_button_fx() -> void:
	var all_btns = [start_button, continue_button, local_mp_button, tournament_button, admin_button, config_button]
	for i in range(all_btns.size()):
		var b = all_btns[i]
		if not b:
			continue
		if not b.is_connected("focus_entered", self, "_on_btn_focus_entered"):
			b.connect("focus_entered", self, "_on_btn_focus_entered", [b, i])
		if not b.is_connected("focus_exited", self, "_on_btn_focus_exited"):
			b.connect("focus_exited", self, "_on_btn_focus_exited", [b])
		if not b.is_connected("mouse_entered", self, "_on_btn_mouse_entered"):
			b.connect("mouse_entered", self, "_on_btn_mouse_entered", [b])
		if not b.is_connected("mouse_exited", self, "_on_btn_mouse_exited"):
			b.connect("mouse_exited", self, "_on_btn_mouse_exited", [b])

func _on_btn_mouse_entered(btn) -> void:
	if btn and btn.visible and not btn.disabled:
		btn.grab_focus()

func _on_btn_mouse_exited(btn) -> void:
	if not btn or not is_inside_tree():
		return
	if not btn.has_focus():
		_reset_btn_x(btn)

func _on_btn_focus_entered(btn, idx: int) -> void:
	if not btn or not is_inside_tree():
		return
	var bid = btn.get_instance_id()
	if not _btn_base_x.has(bid):
		_btn_base_x[bid] = btn.rect_position.x
	var base_x: float = float(_btn_base_x[bid])
	var tw = get_tree().create_tween()
	tw.tween_property(btn, "rect_position:x", base_x + 8.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_animate_bg_camera_shift(idx)

func _on_btn_focus_exited(btn) -> void:
	_reset_btn_x(btn)

func _reset_btn_x(btn) -> void:
	if not btn or not is_inside_tree():
		return
	var bid = btn.get_instance_id()
	if not _btn_base_x.has(bid):
		return
	var base_x: float = float(_btn_base_x[bid])
	var tw = get_tree().create_tween()
	tw.tween_property(btn, "rect_position:x", base_x, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _animate_bg_camera_shift(idx: int) -> void:
	if not bg_texture or not is_inside_tree():
		return
	_bg_focus_offset = Vector2(clamp((float(idx) - 1.0) * -2.5, -3.5, 3.5), float(idx % 2) * -1.5)

func _apply_bg_transform(_duration: float) -> void:
	pass
