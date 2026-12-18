class_name DebugScreen
extends CanvasLayer

## Écran de debug interactif pour UniverCity (ouvert / fermé avec F3 ou Ctrl+Maj+D).
## Reste flottant et déplaçable pour pouvoir inspecter et manipuler le jeu en direct.

const FONT_BALOO_PATH := "res://Fonts/Baloo2-VariableFont_wght.ttf"
const FONT_FREDOKA_PATH := "res://Fonts/Fredoka-VariableFont_wdth,wght.ttf"

# Palette cohérente avec UniverCity (forêt sombre + accents or, orange, violet, menthe)
const COL_BG_PANEL := Color(0.07, 0.14, 0.09, 0.94)
const COL_BG_HEADER := Color(0.11, 0.24, 0.14, 0.98)
const COL_BG_SECTION := Color(0.10, 0.20, 0.13, 0.88)
const COL_BORDER_MAIN := Color("#3B7F48")
const COL_BORDER_SUBTLE := Color(0.28, 0.54, 0.34, 0.55)
const COL_GOLD := Color("#FFD152")
const COL_CREAM := Color("#FFEAA2")
const COL_ORANGE := Color("#FCA31A")
const COL_PURPLE := Color("#8775D0")
const COL_MINT := Color("#D6EED9")
const COL_WHITE := Color("#FFFBF0")
const COL_MUTED := Color(0.76, 0.86, 0.78, 0.82)
const COL_BTN_NORMAL := Color(0.16, 0.33, 0.20, 1.0)
const COL_BTN_ACCENT := Color(0.86, 0.58, 0.12, 1.0)
const COL_BTN_DANGER := Color(0.68, 0.19, 0.18, 1.0)
const COL_BTN_ACTIVE := Color("#3B7F48")
const COL_AGRI := Color(0.91, 0.47, 0.31, 1.0)
const COL_PILL := Color(0.53, 0.46, 0.82, 1.0)

const PANEL_WIDTH: float = 510.0
const PANEL_MAX_HEIGHT: float = 550.0
const VIEWPORT_MARGIN: float = 14.0
const REFRESH_INTERVAL_MSEC: int = 100
const CLEAR_CONFIRM_TIMEOUT_MSEC: int = 3000

const SPEED_PRESETS: Array[Dictionary] = [
	{"label": "Pause", "scale": 0.0},
	{"label": "x0.5", "scale": 0.5},
	{"label": "x1", "scale": 1.0},
	{"label": "x2", "scale": 2.0},
	{"label": "x5", "scale": 5.0},
	{"label": "x10", "scale": 10.0}
]

var _game_manager: Node2D = null
var _ui_built: bool = false
var _is_open: bool = false
var _is_collapsed: bool = false
var _is_dragging: bool = false
var _drag_offset: Vector2 = Vector2.ZERO
var _has_custom_position: bool = false
var _active_tab: int = 0
var _last_refresh_msec: int = 0
var _debug_paused_by_speed: bool = false
var _clear_confirm_until_msec: int = 0
var _status_toast_until_msec: int = 0
var _world_overlay: _WorldDebugOverlay = null

# Polices
var _font_title: Font
var _font_bold: Font
var _font_body: Font

# Nœuds UI principaux
var _panel: PanelContainer
var _header_panel: PanelContainer
var _header_status_label: Label
var _collapse_btn: Button
var _body_vbox: VBoxContainer
var _quick_strip_label: Label
var _quick_skip_tuto_btn: Button
var _tab_buttons: Array[Button] = []
var _tab_pages: Array[VBoxContainer] = []
var _scroll: ScrollContainer
var _toast_label: Label

# Onglet 1 : Économie & Paliers
var _money_value_label: Label
var _money_spin: SpinBox
var _science_value_label: Label
var _chk_free_build: CheckBox
var _chk_instant_build: CheckBox
var _chk_skip_popups: CheckBox
var _speed_buttons: Array[Button] = []
var _date_value_label: Label

# Onglet 2 : Survie (Agricole & Pilules)
var _agri_bar: ProgressBar
var _agri_fill_style: StyleBoxFlat
var _agri_info_label: Label
var _pill_bar: ProgressBar
var _pill_fill_style: StyleBoxFlat
var _pill_info_label: Label
var _pill_unlock_btn: Button
var _chk_freeze_resources: CheckBox

# Onglet 3 : Population & Bâtiments
var _pop_summary_label: Label
var _buildings_summary_label: Label
var _clear_all_btn: Button

# Onglet 4 : Monde & Fins
var _perf_info_label: Label
var _cursor_info_label: Label
var _chk_show_island: CheckBox
var _chk_show_blockers: CheckBox
var _chk_show_occupied: CheckBox
var _chk_show_sol: CheckBox
var _tuto_toggle_btn: Button


func _init() -> void:
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false


func setup(gm: Node2D) -> void:
	_game_manager = gm
	_ensure_world_overlay()


func _ready() -> void:
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_ui_built()
	_ensure_world_overlay()

	var vp: Viewport = get_viewport()
	if vp and not vp.size_changed.is_connected(_on_viewport_size_changed):
		vp.size_changed.connect(_on_viewport_size_changed)

	visible = _is_open


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	if is_instance_valid(_world_overlay) and not _world_overlay.is_queued_for_deletion():
		_world_overlay.queue_free()
	_world_overlay = null

	var vp: Viewport = get_viewport()
	if vp and vp.size_changed.is_connected(_on_viewport_size_changed):
		vp.size_changed.disconnect(_on_viewport_size_changed)


func is_open() -> bool:
	return _is_open


func toggle_debug() -> void:
	if _is_open:
		hide_debug()
	else:
		show_debug()


func show_debug() -> void:
	_ensure_ui_built()
	_is_open = true
	visible = true
	_sync_toggle_controls_from_game()
	refresh_now()
	if not _has_custom_position:
		call_deferred("_position_panel_default")
	else:
		call_deferred("_clamp_panel_to_viewport")


func hide_debug() -> void:
	_is_open = false
	_is_dragging = false
	visible = false
	var vp: Viewport = get_viewport()
	if vp:
		var focused: Control = vp.gui_get_focus_owner()
		if is_instance_valid(focused) and is_instance_valid(_panel) and (_panel == focused or _panel.is_ancestor_of(focused)):
			focused.release_focus()


func reset_time_scale() -> void:
	Engine.time_scale = 1.0
	if _debug_paused_by_speed:
		_debug_paused_by_speed = false
		if is_inside_tree():
			get_tree().paused = false
	_update_speed_button_highlights()


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_ev: InputEventKey = event as InputEventKey
		if key_ev.pressed and not key_ev.echo:
			var is_f3: bool = key_ev.keycode == KEY_F3
			var is_ctrl_shift_d: bool = (
				key_ev.keycode == KEY_D
				and key_ev.ctrl_pressed
				and key_ev.shift_pressed
				and not key_ev.alt_pressed
			)
			if is_f3 or is_ctrl_shift_d:
				toggle_debug()
				get_viewport().set_input_as_handled()
				return
			if _is_open and key_ev.keycode == KEY_ESCAPE and not key_ev.ctrl_pressed and not key_ev.shift_pressed and not key_ev.alt_pressed:
				var placing_or_deleting: bool = (
					is_instance_valid(_game_manager)
					and (bool(_game_manager.get("is_placing")) or bool(_game_manager.get("is_deleting")))
				)
				if not placing_or_deleting:
					hide_debug()
					get_viewport().set_input_as_handled()
					return


func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_msec()

	if _clear_confirm_until_msec > 0 and now >= _clear_confirm_until_msec:
		_clear_confirm_until_msec = 0
		if is_instance_valid(_clear_all_btn):
			_clear_all_btn.text = "Tout détruire"

	if _status_toast_until_msec > 0 and now >= _status_toast_until_msec:
		_status_toast_until_msec = 0
		if is_instance_valid(_toast_label):
			_toast_label.visible = false

	if is_instance_valid(_world_overlay) and _world_overlay.has_any_layer_enabled():
		_world_overlay.queue_redraw()

	if not _is_open:
		return

	if now - _last_refresh_msec >= REFRESH_INTERVAL_MSEC:
		_last_refresh_msec = now
		refresh_now()


func refresh_now() -> void:
	if not _ui_built or not is_instance_valid(_game_manager):
		return

	var fps: int = int(Engine.get_frames_per_second())
	var paused: bool = is_inside_tree() and get_tree().paused
	var speed_txt: String = "PAUSE" if paused else ("x%.1f" % Engine.time_scale if fmod(Engine.time_scale, 1.0) != 0.0 else "x%d" % roundi(Engine.time_scale))
	var wt: GameTimer = _get_world_timer()
	var date_txt: String = wt.get_formatted_date() if is_instance_valid(wt) else "--/--/--"

	if is_instance_valid(_header_status_label):
		_header_status_label.text = "%d FPS  |  %s  |  %s" % [fps, speed_txt, date_txt]

	var score_money_val: int = int(_game_manager.get("score_money"))
	var income_sec: int = int(_game_manager.call("debug_get_income_per_second")) if _game_manager.has_method("debug_get_income_per_second") else 0
	var score_sci: int = int(_game_manager.get("score_science"))
	var max_sci: int = int(_game_manager.get("max_science"))
	var palier: int = int(_game_manager.get("palier_science"))
	var palier_max: int = 5
	var pop_mgr: PopulationManager = _get_population_manager()
	var total_pop: int = pop_mgr.get_total_population() if is_instance_valid(pop_mgr) else 0
	var res_mgr: ResourceManager = _get_resource_manager()

	var agri_snap: Dictionary = res_mgr.get_resource_snapshot(Building.ProducedResourceType.AGRICULTURAL) if is_instance_valid(res_mgr) else {}
	var pill_snap: Dictionary = res_mgr.get_resource_snapshot(Building.ProducedResourceType.PILL) if is_instance_valid(res_mgr) else {}

	if is_instance_valid(_quick_strip_label):
		var agri_pct: int = roundi(float(agri_snap.get("ratio", 0.0)) * 100.0)
		var pill_txt: String = "%d%%" % roundi(float(pill_snap.get("ratio", 0.0)) * 100.0) if bool(pill_snap.get("unlocked", false)) else "Lock"
		_quick_strip_label.text = "%d $ (+%d/s)  •  Sci %d/%d (P%d)  •  Pop %d  •  Agri %d%%  •  Pil %s" % [
			score_money_val,
			income_sec,
			score_sci,
			max_sci,
			palier,
			total_pop,
			agri_pct,
			pill_txt
		]

	if is_instance_valid(_quick_skip_tuto_btn):
		var tuto_quick: TutorielManager = _get_tutoriel_manager()
		var tuto_is_active: bool = is_instance_valid(tuto_quick) and tuto_quick.est_actif()
		if _quick_skip_tuto_btn.visible != tuto_is_active:
			_quick_skip_tuto_btn.visible = tuto_is_active
			if is_instance_valid(_panel):
				_panel.reset_size()

	# Onglet 1 : Économie
	if is_instance_valid(_money_value_label):
		_money_value_label.text = "Argent : %d $   (revenu : +%d $/s)" % [score_money_val, income_sec]

	if is_instance_valid(_science_value_label):
		var inno_names: Variant = _game_manager.get("noms_innovations")
		var inno_name: String = ""
		if inno_names is Array and palier >= 0 and palier < (inno_names as Array).size():
			inno_name = " — " + str((inno_names as Array)[palier])
		_science_value_label.text = "Science : %d / %d   |   Palier : %d / %d%s" % [
			score_sci,
			max_sci,
			palier,
			palier_max,
			inno_name
		]

	if is_instance_valid(_date_value_label):
		var secs: int = wt.game_seconds if is_instance_valid(wt) else 0
		_date_value_label.text = "Date : %s   (Jours écoulés : %d)   |   Vitesse : %s" % [date_txt, secs, speed_txt]

	_update_speed_button_highlights()

	# Onglet 2 : Survie
	_refresh_survival_tab(agri_snap, pill_snap, res_mgr)

	# Onglet 3 : Population & Bâtiments
	_refresh_pop_and_buildings_tab(pop_mgr)

	# Onglet 4 : Monde & Fins
	_refresh_inspector_tab(fps)


func _refresh_survival_tab(agri_snap: Dictionary, pill_snap: Dictionary, res_mgr: ResourceManager) -> void:
	if is_instance_valid(_agri_bar) and is_instance_valid(_agri_info_label):
		var amt: float = float(agri_snap.get("amount", 0.0))
		var max_v: float = maxf(float(agri_snap.get("max", 100.0)), 1.0)
		var prod: float = float(agri_snap.get("production_rate", 0.0))
		var prod_i: float = float(agri_snap.get("production_interval", 6.0))
		var need: float = float(agri_snap.get("need_amount", 0.0))
		var need_i: float = float(agri_snap.get("need_interval", 6.0))
		var shortage: bool = bool(agri_snap.get("in_shortage", false))
		var active: bool = bool(agri_snap.get("consumption_active", false))
		var grace: float = float(agri_snap.get("grace_remaining", 0.0))

		_agri_bar.max_value = max_v
		_agri_bar.value = amt
		if is_instance_valid(_agri_fill_style):
			_agri_fill_style.bg_color = COL_BTN_DANGER if shortage else COL_AGRI

		var state_str: String = "PÉNURIE (%.1fs)" % grace if shortage else ("Actif" if active else "En attente")
		if is_instance_valid(res_mgr) and res_mgr.is_paused_external:
			state_str += " [GELÉ]"
		_agri_info_label.text = "%.0f / %.0f  |  +%.0f/%.0fs  |  -%.0f/%.0fs  |  %s" % [
			amt, max_v, prod, prod_i, need, need_i, state_str
		]

	if is_instance_valid(_pill_bar) and is_instance_valid(_pill_info_label):
		var unlocked: bool = bool(pill_snap.get("unlocked", false))
		if is_instance_valid(_pill_unlock_btn):
			_pill_unlock_btn.disabled = unlocked
			_pill_unlock_btn.text = "Ère Pilules active" if unlocked else "Activer ère Pilules"

		if not unlocked:
			_pill_bar.max_value = 100.0
			_pill_bar.value = 0.0
			if is_instance_valid(_pill_fill_style):
				_pill_fill_style.bg_color = Color(0.45, 0.48, 0.45, 0.7)
			_pill_info_label.text = "Verrouillé (débloqué au Palier 3 — Labo sans saveur)"
		else:
			var amt_p: float = float(pill_snap.get("amount", 0.0))
			var max_p: float = maxf(float(pill_snap.get("max", 100.0)), 1.0)
			var prod_p: float = float(pill_snap.get("production_rate", 0.0))
			var prod_ip: float = float(pill_snap.get("production_interval", 7.0))
			var need_p: float = float(pill_snap.get("need_amount", 0.0))
			var need_ip: float = float(pill_snap.get("need_interval", 7.0))
			var shortage_p: bool = bool(pill_snap.get("in_shortage", false))
			var grace_p: float = float(pill_snap.get("grace_remaining", 0.0))

			_pill_bar.max_value = max_p
			_pill_bar.value = amt_p
			if is_instance_valid(_pill_fill_style):
				_pill_fill_style.bg_color = COL_BTN_DANGER if shortage_p else COL_PILL

			var p_state: String = "PÉNURIE (%.1fs)" % grace_p if shortage_p else "Actif"
			if is_instance_valid(res_mgr) and res_mgr.is_paused_external:
				p_state += " [GELÉ]"
			_pill_info_label.text = "%.0f / %.0f  |  +%.0f/%.0fs  |  -%.0f/%.0fs  |  %s" % [
				amt_p, max_p, prod_p, prod_ip, need_p, need_ip, p_state
			]


func _refresh_pop_and_buildings_tab(pop_mgr: PopulationManager) -> void:
	if is_instance_valid(_pop_summary_label):
		if is_instance_valid(pop_mgr):
			var none_st: Dictionary = pop_mgr.get_employment_ratios(Citizen.EducationLevel.NONE)
			var ouv_st: Dictionary = pop_mgr.get_employment_ratios(Citizen.EducationLevel.OUVRIER)
			var tech_st: Dictionary = pop_mgr.get_employment_ratios(Citizen.EducationLevel.TECHNICIEN)
			var ing_st: Dictionary = pop_mgr.get_employment_ratios(Citizen.EducationLevel.INGENIEUR)

			_pop_summary_label.text = (
				"Total : %d hab.   |   Diplômés cumulés : %d\n"
				+ "• Sans diplôme : %d  (Chôm : %d, Form : %d)\n"
				+ "• Ouvriers     : %d  (Poste : %d, Chôm : %d, Form : %d)\n"
				+ "• Techniciens  : %d  (Poste : %d, Chôm : %d, Form : %d)\n"
				+ "• Ingénieurs   : %d  (Poste : %d, Chôm : %d, Form : %d)"
			) % [
				pop_mgr.get_total_population(),
				pop_mgr.get_total_graduations(),
				int(none_st["total"]), int(none_st["unemployed"]), int(none_st["studying"]),
				int(ouv_st["total"]), int(ouv_st["working"]), int(ouv_st["unemployed"]), int(ouv_st["studying"]),
				int(tech_st["total"]), int(tech_st["working"]), int(tech_st["unemployed"]), int(tech_st["studying"]),
				int(ing_st["total"]), int(ing_st["working"]), int(ing_st["unemployed"]), int(ing_st["studying"])
			]
		else:
			_pop_summary_label.text = "PopulationManager introuvable."

	if is_instance_valid(_buildings_summary_label):
		var counts: Dictionary = _game_manager.call("debug_get_building_counts") if _game_manager.has_method("debug_get_building_counts") else {}
		var occ_cells: Variant = _game_manager.get("occupied_cells")
		var occ_count: int = (occ_cells as Dictionary).size() if occ_cells is Dictionary else 0
		_buildings_summary_label.text = (
			"Bâtiments : %d   (Prod : %d  |  Écoles : %d  |  Chantiers : %d)\n"
			+ "Écoles actives : %d   |   Cases occupées : %d"
		) % [
			int(counts.get("total", 0)),
			int(counts.get("production", 0)),
			int(counts.get("schools", 0)),
			int(counts.get("constructing", 0)),
			int(counts.get("active_schools", 0)),
			occ_count
		]


func _refresh_inspector_tab(fps: int) -> void:
	if is_instance_valid(_perf_info_label):
		var frame_ms: float = Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		var mem_mb: float = Performance.get_monitor(Performance.MEMORY_STATIC) / (1024.0 * 1024.0)
		var node_count: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		var cam: Camera2D = _get_camera()
		var cam_str: String = "(%.0f, %.0f) zoom %.2f" % [cam.position.x, cam.position.y, cam.zoom.x] if is_instance_valid(cam) else "N/A"
		var game_state: String = "En cours"
		if bool(_game_manager.get("is_game_over")):
			game_state = "Game Over"
		elif bool(_game_manager.get("is_ending_sequence_active")):
			game_state = "Cinématique fin"
		elif is_inside_tree() and get_tree().paused:
			game_state = "En pause"

		_perf_info_label.text = (
			"FPS : %d  (%.2f ms)  |  RAM : %.1f Mo  |  Nœuds : %d\n"
			+ "Caméra : %s  |  État : %s"
		) % [fps, frame_ms, mem_mb, node_count, cam_str, game_state]

	if is_instance_valid(_cursor_info_label):
		var sol: TileMapLayer = _game_manager.get("sol") as TileMapLayer
		var iz: Polygon2D = _game_manager.get("island_zone") as Polygon2D
		var cell_str: String = "N/A"
		var bld_str: String = "Aucun"
		if is_instance_valid(sol):
			var local_mouse: Vector2 = sol.get_local_mouse_position()
			var cell: Vector2i = sol.local_to_map(local_mouse)
			var world_pos: Vector2 = sol.to_global(sol.map_to_local(cell))
			var on_island: bool = is_instance_valid(iz) and iz.has_method("is_point_inside") and bool(iz.call("is_point_inside", world_pos))
			var occ: Variant = _game_manager.get("occupied_cells")
			var occ_bld: Building = (occ as Dictionary).get(cell, null) as Building if occ is Dictionary else null
			cell_str = "(%d, %d)  |  Île : %s  |  Occupée : %s" % [
				cell.x,
				cell.y,
				"Oui" if on_island else "Non",
				"Oui" if is_instance_valid(occ_bld) else "Non"
			]
			if is_instance_valid(occ_bld):
				var kind: String = "École" if occ_bld.is_school() else "Prod"
				bld_str = "%s [%s] (%d/%d, %dx%d)" % [
					occ_bld.display_name,
					kind,
					occ_bld.get_assigned_count(),
					occ_bld.max_capacity,
					occ_bld.footprint.x,
					occ_bld.footprint.y
				]
		_cursor_info_label.text = "Case : %s\nBâtiment : %s" % [cell_str, bld_str]

	if is_instance_valid(_tuto_toggle_btn):
		var tuto: TutorielManager = _get_tutoriel_manager()
		var active: bool = is_instance_valid(tuto) and tuto.est_actif()
		_tuto_toggle_btn.text = "Passer le tutoriel" if active else "Relancer le tutoriel"


# =============================================================================
# CONSTRUCTION DE L'INTERFACE
# =============================================================================

func _ensure_ui_built() -> void:
	if _ui_built:
		return
	_ui_built = true
	_init_fonts()
	_build_ui()


func _init_fonts() -> void:
	var baloo_base: FontFile = _load_font_file(FONT_BALOO_PATH)
	var fredoka_base: FontFile = _load_font_file(FONT_FREDOKA_PATH)
	_font_title = _make_font_variation(baloo_base, 800)
	_font_bold = _make_font_variation(baloo_base, 700)
	_font_body = _make_font_variation(fredoka_base, 500)


func _load_font_file(path: String) -> FontFile:
	if ResourceLoader.exists(path):
		var res: Resource = load(path)
		if res is FontFile:
			return res as FontFile
	return null


func _make_font_variation(base_font: FontFile, weight: int) -> Font:
	if base_font == null:
		return ThemeDB.fallback_font
	var variation := FontVariation.new()
	variation.base_font = base_font
	var ts: TextServer = TextServerManager.get_primary_interface()
	if ts != null:
		var wght_tag: int = ts.name_to_tag("wght")
		variation.variation_opentype = {wght_tag: weight}
	return variation


func _build_ui() -> void:
	_panel = PanelContainer.new()
	_panel.name = "DebugPanel"
	_panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0.0)
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.gui_input.connect(_on_panel_gui_input)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = COL_BG_PANEL
	panel_style.border_width_left = 2
	panel_style.border_width_top = 2
	panel_style.border_width_right = 2
	panel_style.border_width_bottom = 3
	panel_style.border_color = COL_BORDER_MAIN
	panel_style.corner_radius_top_left = 14
	panel_style.corner_radius_top_right = 14
	panel_style.corner_radius_bottom_right = 14
	panel_style.corner_radius_bottom_left = 14
	panel_style.content_margin_left = 0.0
	panel_style.content_margin_right = 0.0
	panel_style.content_margin_top = 0.0
	panel_style.content_margin_bottom = 10.0
	panel_style.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	panel_style.shadow_size = 10
	panel_style.shadow_offset = Vector2(0.0, 4.0)
	_panel.add_theme_stylebox_override("panel", panel_style)
	add_child(_panel)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 8)
	_panel.add_child(root_vbox)

	# Barre de titre (déplaçable à la souris)
	_header_panel = _build_header()
	root_vbox.add_child(_header_panel)

	# Corps repliable
	_body_vbox = VBoxContainer.new()
	_body_vbox.name = "DebugBody"
	_body_vbox.add_theme_constant_override("separation", 8)
	root_vbox.add_child(_body_vbox)

	var body_margin := MarginContainer.new()
	body_margin.add_theme_constant_override("margin_left", 12)
	body_margin.add_theme_constant_override("margin_right", 12)
	body_margin.add_theme_constant_override("margin_top", 0)
	body_margin.add_theme_constant_override("margin_bottom", 0)
	_body_vbox.add_child(body_margin)

	var inner_vbox := VBoxContainer.new()
	inner_vbox.add_theme_constant_override("separation", 8)
	body_margin.add_child(inner_vbox)

	# Bandeau résumé rapide
	var quick_panel := PanelContainer.new()
	var quick_style := StyleBoxFlat.new()
	quick_style.bg_color = Color(0.05, 0.11, 0.07, 0.92)
	quick_style.border_width_left = 1
	quick_style.border_width_top = 1
	quick_style.border_width_right = 1
	quick_style.border_width_bottom = 1
	quick_style.border_color = COL_BORDER_SUBTLE
	quick_style.corner_radius_top_left = 8
	quick_style.corner_radius_top_right = 8
	quick_style.corner_radius_bottom_right = 8
	quick_style.corner_radius_bottom_left = 8
	quick_style.content_margin_left = 8.0
	quick_style.content_margin_right = 8.0
	quick_style.content_margin_top = 4.0
	quick_style.content_margin_bottom = 4.0
	quick_panel.add_theme_stylebox_override("panel", quick_style)
	inner_vbox.add_child(quick_panel)

	_quick_strip_label = _make_label("Chargement...", 12, COL_CREAM, _font_bold)
	_quick_strip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quick_panel.add_child(_quick_strip_label)

	# Raccourci toujours visible quand le tutoriel est actif
	_quick_skip_tuto_btn = _make_button("Passer le tutoriel (Skip)", COL_BTN_ACCENT, Vector2(0.0, 28.0), 12)
	_quick_skip_tuto_btn.visible = false
	_quick_skip_tuto_btn.pressed.connect(_on_skip_tutoriel)
	inner_vbox.add_child(_quick_skip_tuto_btn)

	# Barre d'onglets
	inner_vbox.add_child(_build_tab_bar())

	# Contenu défilable des onglets
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll.custom_minimum_size = Vector2(0.0, 390.0)
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inner_vbox.add_child(_scroll)

	var pages_holder := VBoxContainer.new()
	pages_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pages_holder.add_theme_constant_override("separation", 0)
	_scroll.add_child(pages_holder)

	_tab_pages.clear()
	_tab_pages.append(_build_economy_tab())
	_tab_pages.append(_build_survival_tab())
	_tab_pages.append(_build_pop_buildings_tab())
	_tab_pages.append(_build_inspector_endings_tab())

	for page: VBoxContainer in _tab_pages:
		page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pages_holder.add_child(page)

	# Message de retour action (toast discret en bas)
	_toast_label = _make_label("", 12, COL_GOLD, _font_bold)
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.visible = false
	inner_vbox.add_child(_toast_label)

	_select_tab(0)


func _build_header() -> PanelContainer:
	var header := PanelContainer.new()
	header.name = "DebugHeader"
	header.mouse_filter = Control.MOUSE_FILTER_STOP
	header.mouse_default_cursor_shape = Control.CURSOR_MOVE
	header.gui_input.connect(_on_header_gui_input)

	var style := StyleBoxFlat.new()
	style.bg_color = COL_BG_HEADER
	style.border_width_bottom = 2
	style.border_color = COL_BORDER_MAIN
	style.corner_radius_top_left = 12
	style.corner_radius_top_right = 12
	style.content_margin_left = 12.0
	style.content_margin_right = 10.0
	style.content_margin_top = 7.0
	style.content_margin_bottom = 7.0
	header.add_theme_stylebox_override("panel", style)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 8)
	hbox.mouse_filter = Control.MOUSE_FILTER_PASS
	header.add_child(hbox)

	var title := _make_label("DEBUG [F3]", 16, COL_GOLD, _font_title)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(title)

	_header_status_label = _make_label("60 FPS | x1 | 1900/01/01", 12, COL_MINT, _font_body)
	_header_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_header_status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(_header_status_label)

	_collapse_btn = _make_button("—", COL_BTN_NORMAL, Vector2(28.0, 24.0), 12)
	_collapse_btn.tooltip_text = "Réduire / Agrandir le panneau"
	_collapse_btn.pressed.connect(_on_collapse_pressed)
	hbox.add_child(_collapse_btn)

	var close_btn := _make_button("✕", COL_BTN_DANGER, Vector2(28.0, 24.0), 12)
	close_btn.tooltip_text = "Fermer l'écran de debug (F3 / Échap)"
	close_btn.pressed.connect(hide_debug)
	hbox.add_child(close_btn)

	return header


func _build_tab_bar() -> HBoxContainer:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 6)
	_tab_buttons.clear()

	var titles: Array[String] = ["Économie", "Survie", "Pop & Bât.", "Monde & Fins"]
	for i: int in range(titles.size()):
		var btn := _make_button(titles[i], COL_BTN_NORMAL, Vector2(0.0, 28.0), 12)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(_select_tab.bind(i))
		bar.add_child(btn)
		_tab_buttons.append(btn)

	return bar


func _build_economy_tab() -> VBoxContainer:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 8)

	# --- Section Argent ---
	var sec_money := _make_section("Argent ($)")
	page.add_child(sec_money["panel"])
	var money_vb: VBoxContainer = sec_money["vbox"]

	_money_value_label = _make_label("Argent : 0 $", 13, COL_WHITE, _font_bold)
	money_vb.add_child(_money_value_label)

	var money_row1 := _make_hbox(5)
	money_vb.add_child(money_row1)
	for entry: Array in [["-1000", -1000], ["-200", -200], ["+200", 200], ["+1000", 1000], ["+10k", 10000]]:
		var b := _make_button(str(entry[0]), COL_BTN_NORMAL, Vector2(0.0, 26.0), 12)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_on_debug_add_money.bind(int(entry[1])))
		money_row1.add_child(b)

	var zero_money_btn := _make_button("= 0", COL_BTN_DANGER, Vector2(44.0, 26.0), 12)
	zero_money_btn.pressed.connect(_on_debug_set_money.bind(0))
	money_row1.add_child(zero_money_btn)

	var money_row2 := _make_hbox(6)
	money_vb.add_child(money_row2)
	var lbl_custom := _make_label("Montant exact :", 12, COL_MUTED, _font_body)
	money_row2.add_child(lbl_custom)

	_money_spin = SpinBox.new()
	_money_spin.min_value = 0.0
	_money_spin.max_value = 999999.0
	_money_spin.step = 50.0
	_money_spin.value = 1000.0
	_money_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	money_row2.add_child(_money_spin)

	var apply_money_btn := _make_button("Définir", COL_BTN_ACCENT, Vector2(80.0, 26.0), 12)
	apply_money_btn.pressed.connect(_on_apply_custom_money)
	money_row2.add_child(apply_money_btn)

	# --- Section Science & Paliers ---
	var sec_sci := _make_section("Science & Paliers d'innovation")
	page.add_child(sec_sci["panel"])
	var sci_vb: VBoxContainer = sec_sci["vbox"]

	_science_value_label = _make_label("Science : 0 / 6 | Palier : 0 / 5", 13, COL_WHITE, _font_bold)
	sci_vb.add_child(_science_value_label)

	var sci_row1 := _make_hbox(5)
	sci_vb.add_child(sci_row1)
	for s_entry: Array in [["-10", -10], ["-1", -1], ["+1", 1], ["+10", 10], ["+50", 50]]:
		var b := _make_button(str(s_entry[0]), COL_BTN_NORMAL, Vector2(0.0, 26.0), 12)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_on_debug_add_science.bind(int(s_entry[1])))
		sci_row1.add_child(b)

	var sci_row2 := _make_hbox(5)
	sci_vb.add_child(sci_row2)

	var tier_down_btn := _make_button("Palier -1", COL_BTN_NORMAL, Vector2(0.0, 26.0), 12)
	tier_down_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tier_down_btn.pressed.connect(_on_debug_step_tier.bind(-1))
	sci_row2.add_child(tier_down_btn)

	var tier_up_btn := _make_button("Palier +1", COL_BTN_ACCENT, Vector2(0.0, 26.0), 12)
	tier_up_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tier_up_btn.pressed.connect(_on_debug_next_tier)
	sci_row2.add_child(tier_up_btn)

	var unlock_all_btn := _make_button("Tout débloquer (P5)", COL_BTN_ACTIVE, Vector2(0.0, 26.0), 12)
	unlock_all_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	unlock_all_btn.pressed.connect(_on_debug_set_tier.bind(5))
	sci_row2.add_child(unlock_all_btn)

	var reset_tier_btn := _make_button("Reset P0", COL_BTN_DANGER, Vector2(72.0, 26.0), 12)
	reset_tier_btn.pressed.connect(_on_debug_set_tier.bind(0))
	sci_row2.add_child(reset_tier_btn)

	# --- Options Gameplay ---
	var sec_opts := _make_section("Aides de test")
	page.add_child(sec_opts["panel"])
	var opts_vb: VBoxContainer = sec_opts["vbox"]

	_chk_free_build = _make_checkbox("Construction gratuite (coût = 0 $)")
	_chk_free_build.toggled.connect(_on_free_build_toggled)
	opts_vb.add_child(_chk_free_build)

	_chk_instant_build = _make_checkbox("Construction instantanée (passe l'animation de chantier)")
	_chk_instant_build.toggled.connect(_on_instant_build_toggled)
	opts_vb.add_child(_chk_instant_build)

	_chk_skip_popups = _make_checkbox("Ignorer les popups de déblocage de palier")
	_chk_skip_popups.toggled.connect(_on_skip_popups_toggled)
	opts_vb.add_child(_chk_skip_popups)

	# --- Temps & Vitesse ---
	var sec_time := _make_section("Temps & Vitesse de simulation")
	page.add_child(sec_time["panel"])
	var time_vb: VBoxContainer = sec_time["vbox"]

	_date_value_label = _make_label("Date : 1900/01/01", 12, COL_MINT, _font_body)
	time_vb.add_child(_date_value_label)

	var speed_row := _make_hbox(5)
	time_vb.add_child(speed_row)
	_speed_buttons.clear()
	for i: int in range(SPEED_PRESETS.size()):
		var preset: Dictionary = SPEED_PRESETS[i]
		var btn := _make_button(String(preset["label"]), COL_BTN_NORMAL, Vector2(0.0, 26.0), 12)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(_on_speed_preset_pressed.bind(float(preset["scale"])))
		speed_row.add_child(btn)
		_speed_buttons.append(btn)

	var date_row := _make_hbox(5)
	time_vb.add_child(date_row)
	for d_entry: Array in [["+1 jour", 1], ["+30 jours", 30], ["+1 an", 365]]:
		var b := _make_button(str(d_entry[0]), COL_BTN_NORMAL, Vector2(0.0, 26.0), 12)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_on_advance_days.bind(int(d_entry[1])))
		date_row.add_child(b)

	return page


func _build_survival_tab() -> VBoxContainer:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 8)

	# --- Agricole ---
	var sec_agri := _make_section("Produits Agricoles (Bio)")
	page.add_child(sec_agri["panel"])
	var agri_vb: VBoxContainer = sec_agri["vbox"]

	var agri_bar_pair: Dictionary = _make_gauge_bar(COL_AGRI)
	_agri_bar = agri_bar_pair["bar"]
	_agri_fill_style = agri_bar_pair["fill"]
	agri_vb.add_child(_agri_bar)

	_agri_info_label = _make_label("0 / 100", 12, COL_MINT, _font_body)
	agri_vb.add_child(_agri_info_label)

	var agri_row := _make_hbox(5)
	agri_vb.add_child(agri_row)
	var agri_zero := _make_button("0%", COL_BTN_DANGER, Vector2(0.0, 26.0), 12)
	agri_zero.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	agri_zero.pressed.connect(_on_set_resource.bind(Building.ProducedResourceType.AGRICULTURAL, 0.0))
	agri_row.add_child(agri_zero)

	var agri_m25 := _make_button("-25", COL_BTN_NORMAL, Vector2(0.0, 26.0), 12)
	agri_m25.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	agri_m25.pressed.connect(_on_add_resource.bind(Building.ProducedResourceType.AGRICULTURAL, -25.0))
	agri_row.add_child(agri_m25)

	var agri_p25 := _make_button("+25", COL_BTN_NORMAL, Vector2(0.0, 26.0), 12)
	agri_p25.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	agri_p25.pressed.connect(_on_add_resource.bind(Building.ProducedResourceType.AGRICULTURAL, 25.0))
	agri_row.add_child(agri_p25)

	var agri_full := _make_button("100%", COL_BTN_ACTIVE, Vector2(0.0, 26.0), 12)
	agri_full.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	agri_full.pressed.connect(_on_set_resource.bind(Building.ProducedResourceType.AGRICULTURAL, 100.0))
	agri_row.add_child(agri_full)

	# --- Pilules ---
	var sec_pill := _make_section("Pilules (Ère Palier 3)")
	page.add_child(sec_pill["panel"])
	var pill_vb: VBoxContainer = sec_pill["vbox"]

	var pill_bar_pair: Dictionary = _make_gauge_bar(COL_PILL)
	_pill_bar = pill_bar_pair["bar"]
	_pill_fill_style = pill_bar_pair["fill"]
	pill_vb.add_child(_pill_bar)

	_pill_info_label = _make_label("Verrouillé", 12, COL_MINT, _font_body)
	pill_vb.add_child(_pill_info_label)

	_pill_unlock_btn = _make_button("Activer ère Pilules", COL_PURPLE, Vector2(0.0, 26.0), 12)
	_pill_unlock_btn.pressed.connect(_on_activate_pill_era)
	pill_vb.add_child(_pill_unlock_btn)

	var pill_row := _make_hbox(5)
	pill_vb.add_child(pill_row)
	var pill_zero := _make_button("0%", COL_BTN_DANGER, Vector2(0.0, 26.0), 12)
	pill_zero.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pill_zero.pressed.connect(_on_set_resource.bind(Building.ProducedResourceType.PILL, 0.0))
	pill_row.add_child(pill_zero)

	var pill_m25 := _make_button("-25", COL_BTN_NORMAL, Vector2(0.0, 26.0), 12)
	pill_m25.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pill_m25.pressed.connect(_on_add_resource.bind(Building.ProducedResourceType.PILL, -25.0))
	pill_row.add_child(pill_m25)

	var pill_p25 := _make_button("+25", COL_BTN_NORMAL, Vector2(0.0, 26.0), 12)
	pill_p25.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pill_p25.pressed.connect(_on_add_resource.bind(Building.ProducedResourceType.PILL, 25.0))
	pill_row.add_child(pill_p25)

	var pill_full := _make_button("100%", COL_BTN_ACTIVE, Vector2(0.0, 26.0), 12)
	pill_full.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pill_full.pressed.connect(_on_set_resource.bind(Building.ProducedResourceType.PILL, 100.0))
	pill_row.add_child(pill_full)

	# --- Contrôles Survie ---
	var sec_ctrl := _make_section("Contrôles de survie")
	page.add_child(sec_ctrl["panel"])
	var ctrl_vb: VBoxContainer = sec_ctrl["vbox"]

	_chk_freeze_resources = _make_checkbox("Geler les ressources (bloque conso & Game Over)")
	_chk_freeze_resources.toggled.connect(_on_freeze_resources_toggled)
	ctrl_vb.add_child(_chk_freeze_resources)

	var reset_res_btn := _make_button("Réinitialiser les stocks", COL_BTN_NORMAL, Vector2(0.0, 28.0), 12)
	reset_res_btn.pressed.connect(_on_reset_resources)
	ctrl_vb.add_child(reset_res_btn)

	return page


func _build_pop_buildings_tab() -> VBoxContainer:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 8)

	# --- Population ---
	var sec_pop := _make_section("Population & Diplômes")
	page.add_child(sec_pop["panel"])
	var pop_vb: VBoxContainer = sec_pop["vbox"]

	_pop_summary_label = _make_label("Population...", 12, COL_MINT, _font_body)
	pop_vb.add_child(_pop_summary_label)

	var pop_row := _make_hbox(5)
	pop_vb.add_child(pop_row)
	var pop_adds: Array[Array] = [
		["+10 Non dipl.", Citizen.EducationLevel.NONE, 10],
		["+5 Ouvriers", Citizen.EducationLevel.OUVRIER, 5],
		["+5 Techs", Citizen.EducationLevel.TECHNICIEN, 5],
		["+5 Ingés", Citizen.EducationLevel.INGENIEUR, 5]
	]
	for p_item: Array in pop_adds:
		var b := _make_button(str(p_item[0]), COL_BTN_NORMAL, Vector2(0.0, 26.0), 11)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_on_debug_add_citizens.bind(p_item[1] as Citizen.EducationLevel, int(p_item[2])))
		pop_row.add_child(b)

	# --- Écoles & Bâtiments ---
	var sec_bld := _make_section("Écoles & Bâtiments placés")
	page.add_child(sec_bld["panel"])
	var bld_vb: VBoxContainer = sec_bld["vbox"]

	_buildings_summary_label = _make_label("Bâtiments...", 12, COL_MINT, _font_body)
	bld_vb.add_child(_buildings_summary_label)

	var school_row := _make_hbox(6)
	bld_vb.add_child(school_row)

	var grad_btn := _make_button("Diplômer élèves en cours", COL_BTN_ACCENT, Vector2(0.0, 28.0), 12)
	grad_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grad_btn.pressed.connect(_on_debug_graduate_active)
	school_row.add_child(grad_btn)

	var relaunch_btn := _make_button("Relancer écoles prêtes", COL_BTN_NORMAL, Vector2(0.0, 28.0), 12)
	relaunch_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	relaunch_btn.pressed.connect(_on_debug_relaunch_schools)
	school_row.add_child(relaunch_btn)

	var bld_row := _make_hbox(6)
	bld_vb.add_child(bld_row)

	var finish_build_btn := _make_button("Finir constructions", COL_BTN_ACTIVE, Vector2(0.0, 28.0), 12)
	finish_build_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	finish_build_btn.pressed.connect(_on_debug_finish_constructions)
	bld_row.add_child(finish_build_btn)

	_clear_all_btn = _make_button("Tout détruire", COL_BTN_DANGER, Vector2(0.0, 28.0), 12)
	_clear_all_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_clear_all_btn.pressed.connect(_on_debug_clear_buildings)
	bld_row.add_child(_clear_all_btn)

	return page


func _build_inspector_endings_tab() -> VBoxContainer:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 8)

	# --- Inspecteur temps réel ---
	var sec_insp := _make_section("Inspecteur en direct")
	page.add_child(sec_insp["panel"])
	var insp_vb: VBoxContainer = sec_insp["vbox"]

	_perf_info_label = _make_label("FPS...", 12, COL_MINT, _font_body)
	insp_vb.add_child(_perf_info_label)

	_cursor_info_label = _make_label("Case...", 12, COL_CREAM, _font_body)
	insp_vb.add_child(_cursor_info_label)

	# --- Calques visuels ---
	var sec_vis := _make_section("Calques de debug sur la carte")
	page.add_child(sec_vis["panel"])
	var vis_vb: VBoxContainer = sec_vis["vbox"]

	_chk_show_island = _make_checkbox("Afficher IslandZone (zone constructible)")
	_chk_show_island.toggled.connect(_on_toggle_island_overlay)
	vis_vb.add_child(_chk_show_island)

	_chk_show_blockers = _make_checkbox("Afficher ZonesBlocages (arbres / rochers)")
	_chk_show_blockers.toggled.connect(_on_toggle_blockers_overlay)
	vis_vb.add_child(_chk_show_blockers)

	_chk_show_occupied = _make_checkbox("Afficher cases occupées par les bâtiments")
	_chk_show_occupied.toggled.connect(_on_toggle_occupied_overlay)
	vis_vb.add_child(_chk_show_occupied)

	_chk_show_sol = _make_checkbox("Afficher la grille TileMap Sol")
	_chk_show_sol.toggled.connect(_on_toggle_sol_visibility)
	vis_vb.add_child(_chk_show_sol)

	# --- Tutoriel & Cinématiques ---
	var sec_end := _make_section("Tutoriel, Cinématiques & Scène")
	page.add_child(sec_end["panel"])
	var end_vb: VBoxContainer = sec_end["vbox"]

	_tuto_toggle_btn = _make_button("Démarrer tutoriel", COL_BTN_NORMAL, Vector2(0.0, 26.0), 12)
	_tuto_toggle_btn.pressed.connect(_on_toggle_tutoriel)
	end_vb.add_child(_tuto_toggle_btn)

	var go_row := _make_hbox(6)
	end_vb.add_child(go_row)

	var go_agri_btn := _make_button("Game Over (Agricole)", COL_BTN_DANGER, Vector2(0.0, 26.0), 12)
	go_agri_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go_agri_btn.pressed.connect(_on_trigger_game_over.bind(Building.ProducedResourceType.AGRICULTURAL))
	go_row.add_child(go_agri_btn)

	var go_pill_btn := _make_button("Game Over (Pilules)", COL_BTN_DANGER, Vector2(0.0, 26.0), 12)
	go_pill_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go_pill_btn.pressed.connect(_on_trigger_game_over.bind(Building.ProducedResourceType.PILL))
	go_row.add_child(go_pill_btn)

	var win_row := _make_hbox(6)
	end_vb.add_child(win_row)

	var rocket_btn := _make_button("Cinématique Fusée", COL_PURPLE, Vector2(0.0, 26.0), 12)
	rocket_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rocket_btn.pressed.connect(_on_trigger_rocket_ending)
	win_row.add_child(rocket_btn)

	var dlc_btn := _make_button("Popup DLC Lune", COL_BTN_ACCENT, Vector2(0.0, 26.0), 12)
	dlc_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dlc_btn.pressed.connect(_on_open_moon_dlc_popup)
	win_row.add_child(dlc_btn)

	var scene_row := _make_hbox(6)
	end_vb.add_child(scene_row)

	var restart_btn := _make_button("Recommencer partie", COL_BTN_NORMAL, Vector2(0.0, 26.0), 12)
	restart_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	restart_btn.pressed.connect(_on_restart_scene)
	scene_row.add_child(restart_btn)

	var menu_btn := _make_button("Menu principal", COL_BTN_NORMAL, Vector2(0.0, 26.0), 12)
	menu_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_btn.pressed.connect(_on_go_main_menu)
	scene_row.add_child(menu_btn)

	return page


# =============================================================================
# HELPERS UI
# =============================================================================

func _make_section(title: String) -> Dictionary:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = COL_BG_SECTION
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = COL_BORDER_SUBTLE
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_right = 10
	style.corner_radius_bottom_left = 10
	style.content_margin_left = 10.0
	style.content_margin_right = 10.0
	style.content_margin_top = 7.0
	style.content_margin_bottom = 8.0
	panel.add_theme_stylebox_override("panel", style)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	panel.add_child(vbox)

	var title_lbl := _make_label(title.to_upper(), 11, COL_GOLD, _font_bold)
	vbox.add_child(title_lbl)

	return {"panel": panel, "vbox": vbox}


func _make_label(text: String, font_size: int, color: Color, font: Font) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_override("font", font)
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	return lbl


func _make_hbox(separation: int) -> HBoxContainer:
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", separation)
	return hbox


func _make_checkbox(label_text: String) -> CheckBox:
	var chk := CheckBox.new()
	chk.text = label_text
	chk.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	chk.add_theme_font_override("font", _font_body)
	chk.add_theme_font_size_override("font_size", 12)
	chk.add_theme_color_override("font_color", COL_MINT)
	chk.add_theme_color_override("font_hover_color", COL_WHITE)
	chk.add_theme_color_override("font_pressed_color", COL_CREAM)
	return chk


func _make_gauge_bar(fill_color: Color) -> Dictionary:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0.0, 12.0)
	bar.max_value = 100.0
	bar.show_percentage = false

	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.05, 0.10, 0.06, 0.95)
	bg.corner_radius_top_left = 5
	bg.corner_radius_top_right = 5
	bg.corner_radius_bottom_right = 5
	bg.corner_radius_bottom_left = 5

	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.corner_radius_top_left = 5
	fill.corner_radius_top_right = 5
	fill.corner_radius_bottom_right = 5
	fill.corner_radius_bottom_left = 5

	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	return {"bar": bar, "fill": fill}


func _make_button(label_text: String, bg_color: Color, min_size: Vector2, font_size: int) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size = min_size
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_override("font", _font_bold)
	btn.add_theme_font_size_override("font_size", font_size)
	_apply_button_color(btn, bg_color)
	return btn


func _apply_button_color(btn: Button, bg_color: Color) -> void:
	btn.add_theme_color_override("font_color", COL_WHITE)
	btn.add_theme_color_override("font_hover_color", COL_WHITE)
	btn.add_theme_color_override("font_pressed_color", COL_CREAM)
	btn.add_theme_color_override("font_disabled_color", Color(0.75, 0.80, 0.76, 0.45))

	var normal := _make_btn_style(bg_color, bg_color.lightened(0.22))
	var hover := _make_btn_style(bg_color.lightened(0.14), COL_CREAM)
	var pressed := _make_btn_style(bg_color.darkened(0.15), COL_GOLD)
	var disabled := _make_btn_style(Color(bg_color.r, bg_color.g, bg_color.b, 0.35), Color(0.4, 0.45, 0.4, 0.35))

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("disabled", disabled)


func _make_btn_style(bg: Color, border: Color) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_width_left = 1
	st.border_width_top = 1
	st.border_width_right = 1
	st.border_width_bottom = 2
	st.border_color = border
	st.corner_radius_top_left = 7
	st.corner_radius_top_right = 7
	st.corner_radius_bottom_right = 7
	st.corner_radius_bottom_left = 7
	st.content_margin_left = 6.0
	st.content_margin_right = 6.0
	st.content_margin_top = 3.0
	st.content_margin_bottom = 3.0
	return st


func _show_toast(message: String) -> void:
	if not is_instance_valid(_toast_label):
		return
	_toast_label.text = message
	_toast_label.visible = true
	_status_toast_until_msec = Time.get_ticks_msec() + 2400


# =============================================================================
# NAVIGATION ONGLETS, DÉPLACEMENT & POSITIONNEMENT
# =============================================================================

func _select_tab(index: int) -> void:
	_active_tab = clampi(index, 0, maxi(_tab_pages.size() - 1, 0))
	for i: int in range(_tab_pages.size()):
		_tab_pages[i].visible = (i == _active_tab)
	for i: int in range(_tab_buttons.size()):
		var col: Color = COL_BTN_ACTIVE if i == _active_tab else COL_BTN_NORMAL
		_apply_button_color(_tab_buttons[i], col)
	if is_instance_valid(_scroll):
		_scroll.scroll_vertical = 0
	refresh_now()


func _on_collapse_pressed() -> void:
	_is_collapsed = not _is_collapsed
	if is_instance_valid(_body_vbox):
		_body_vbox.visible = not _is_collapsed
	if is_instance_valid(_collapse_btn):
		_collapse_btn.text = "+" if _is_collapsed else "—"
	if is_instance_valid(_panel):
		_panel.reset_size()
		call_deferred("_clamp_panel_to_viewport")


func _on_header_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_is_dragging = true
				_has_custom_position = true
				_drag_offset = get_viewport().get_mouse_position() - _panel.position
			else:
				_is_dragging = false
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _is_dragging:
		_panel.position = get_viewport().get_mouse_position() - _drag_offset
		_clamp_panel_to_viewport()
		get_viewport().set_input_as_handled()


func _on_panel_gui_input(event: InputEvent) -> void:
	# Empêche la molette sur le panneau de zoomer la caméra derrière
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			get_viewport().set_input_as_handled()


func _on_viewport_size_changed() -> void:
	if not is_instance_valid(_panel):
		return
	_update_panel_dimensions()
	if _has_custom_position:
		_clamp_panel_to_viewport()
	else:
		_position_panel_default()


func _update_panel_dimensions() -> void:
	var vp: Viewport = get_viewport()
	if not vp or not is_instance_valid(_panel):
		return
	var vp_size: Vector2 = vp.get_visible_rect().size
	var target_w: float = minf(PANEL_WIDTH, maxf(vp_size.x - VIEWPORT_MARGIN * 2.0, 320.0))
	_panel.custom_minimum_size.x = target_w
	if is_instance_valid(_scroll):
		var max_scroll_h: float = minf(PANEL_MAX_HEIGHT - 145.0, maxf(vp_size.y - 185.0, 180.0))
		_scroll.custom_minimum_size.y = max_scroll_h


func _position_panel_default() -> void:
	var vp: Viewport = get_viewport()
	if not vp or not is_instance_valid(_panel):
		return
	_update_panel_dimensions()
	_panel.reset_size()
	var vp_size: Vector2 = vp.get_visible_rect().size
	var p_size: Vector2 = _panel.size if _panel.size.x > 10.0 else _panel.get_combined_minimum_size()
	# Positionne en haut-droite avec marge confortable (laisse la carte centrale bien visible)
	_panel.position = Vector2(
		maxf(vp_size.x - p_size.x - VIEWPORT_MARGIN, VIEWPORT_MARGIN),
		clampf(64.0, VIEWPORT_MARGIN, maxf(vp_size.y - p_size.y - VIEWPORT_MARGIN, VIEWPORT_MARGIN))
	)
	_clamp_panel_to_viewport()


func _clamp_panel_to_viewport() -> void:
	var vp: Viewport = get_viewport()
	if not vp or not is_instance_valid(_panel):
		return
	var vp_size: Vector2 = vp.get_visible_rect().size
	var p_size: Vector2 = _panel.size if _panel.size.x > 10.0 else _panel.get_combined_minimum_size()
	var max_x: float = maxf(vp_size.x - p_size.x - VIEWPORT_MARGIN, VIEWPORT_MARGIN)
	var max_y: float = maxf(vp_size.y - p_size.y - VIEWPORT_MARGIN, VIEWPORT_MARGIN)
	_panel.position = Vector2(
		clampf(_panel.position.x, VIEWPORT_MARGIN, max_x),
		clampf(_panel.position.y, VIEWPORT_MARGIN, max_y)
	)


func _sync_toggle_controls_from_game() -> void:
	if not is_instance_valid(_game_manager):
		return
	if is_instance_valid(_chk_free_build):
		_chk_free_build.set_pressed_no_signal(bool(_game_manager.get("debug_free_build")))
	if is_instance_valid(_chk_instant_build):
		_chk_instant_build.set_pressed_no_signal(bool(_game_manager.get("debug_instant_build")))
	if is_instance_valid(_chk_skip_popups):
		_chk_skip_popups.set_pressed_no_signal(bool(_game_manager.get("debug_skip_tier_popups")))
	if is_instance_valid(_chk_freeze_resources):
		_chk_freeze_resources.set_pressed_no_signal(bool(_game_manager.get("debug_freeze_resources")))
	if is_instance_valid(_chk_show_sol):
		var sol: TileMapLayer = _game_manager.get("sol") as TileMapLayer
		if is_instance_valid(sol):
			_chk_show_sol.set_pressed_no_signal(sol.visible)


func _update_speed_button_highlights() -> void:
	var paused: bool = is_inside_tree() and get_tree().paused
	for i: int in range(mini(_speed_buttons.size(), SPEED_PRESETS.size())):
		var preset_scale: float = float(SPEED_PRESETS[i]["scale"])
		var is_active: bool = (
			(preset_scale == 0.0 and paused)
			or (preset_scale > 0.0 and not paused and is_equal_approx(Engine.time_scale, preset_scale))
		)
		_apply_button_color(_speed_buttons[i], COL_BTN_ACCENT if is_active else COL_BTN_NORMAL)


# =============================================================================
# ACTIONS DEBUG
# =============================================================================

func _on_debug_add_money(amount: int) -> void:
	if is_instance_valid(_game_manager) and _game_manager.has_method("debug_add_money"):
		_game_manager.call("debug_add_money", amount)
		var sign_txt: String = "+" if amount >= 0 else ""
		_show_toast("Argent : %s%d $" % [sign_txt, amount])
		refresh_now()


func _on_debug_set_money(amount: int) -> void:
	if is_instance_valid(_game_manager) and _game_manager.has_method("debug_set_money"):
		_game_manager.call("debug_set_money", amount)
		_show_toast("Argent défini à %d $" % amount)
		refresh_now()


func _on_apply_custom_money() -> void:
	if is_instance_valid(_money_spin):
		_on_debug_set_money(int(_money_spin.value))


func _on_debug_add_science(amount: int) -> void:
	if is_instance_valid(_game_manager) and _game_manager.has_method("debug_add_science"):
		_game_manager.call("debug_add_science", amount)
		var sign_txt: String = "+" if amount >= 0 else ""
		_show_toast("Science : %s%d" % [sign_txt, amount])
		refresh_now()


func _on_debug_next_tier() -> void:
	if is_instance_valid(_game_manager) and _game_manager.has_method("debug_next_tier"):
		_game_manager.call("debug_next_tier")
		_show_toast("Palier suivant atteint")
		refresh_now()


func _on_debug_step_tier(delta_tier: int) -> void:
	if not is_instance_valid(_game_manager):
		return
	var current_tier: int = int(_game_manager.get("palier_science"))
	_on_debug_set_tier(current_tier + delta_tier)


func _on_debug_set_tier(target_tier: int) -> void:
	if is_instance_valid(_game_manager) and _game_manager.has_method("debug_set_tier"):
		var clamped: int = clampi(target_tier, 0, 5)
		_game_manager.call("debug_set_tier", clamped, false)
		_show_toast("Palier défini à %d / 5" % clamped)
		refresh_now()


func _on_free_build_toggled(enabled: bool) -> void:
	if is_instance_valid(_game_manager):
		_game_manager.set("debug_free_build", enabled)
		_show_toast("Construction gratuite : %s" % ("ON" if enabled else "OFF"))


func _on_instant_build_toggled(enabled: bool) -> void:
	if is_instance_valid(_game_manager):
		_game_manager.set("debug_instant_build", enabled)
		_show_toast("Construction instantanée : %s" % ("ON" if enabled else "OFF"))


func _on_skip_popups_toggled(enabled: bool) -> void:
	if is_instance_valid(_game_manager):
		_game_manager.set("debug_skip_tier_popups", enabled)
		_show_toast("Popups palier ignorées : %s" % ("ON" if enabled else "OFF"))


func _on_speed_preset_pressed(scale_val: float) -> void:
	if scale_val <= 0.0:
		Engine.time_scale = 1.0
		_debug_paused_by_speed = true
		get_tree().paused = true
		_show_toast("Simulation en pause")
	else:
		Engine.time_scale = scale_val
		if _debug_paused_by_speed:
			_debug_paused_by_speed = false
			if is_instance_valid(_game_manager):
				var blocked_by_modal: bool = (
					bool(_game_manager.get("is_game_over"))
					or bool(_game_manager.get("is_ending_sequence_active"))
				)
				if not blocked_by_modal:
					get_tree().paused = false
		_show_toast("Vitesse : x%.1f" % scale_val)
	refresh_now()


func _on_advance_days(days: int) -> void:
	var wt: GameTimer = _get_world_timer()
	if is_instance_valid(wt) and wt.has_method("advance_days"):
		wt.advance_days(days)
		_show_toast("Date avancée de +%d j" % days)
		refresh_now()


func _on_set_resource(res_type: int, value: float) -> void:
	var res_mgr: ResourceManager = _get_resource_manager()
	if is_instance_valid(res_mgr) and res_mgr.has_method("set_resource_amount"):
		res_mgr.set_resource_amount(res_type, value)
		if res_type == Building.ProducedResourceType.PILL and is_instance_valid(_game_manager):
			var panel_pill: Control = _game_manager.get("panel_food_pill") as Control
			if is_instance_valid(panel_pill):
				panel_pill.visible = true
		_show_toast("Stock mis à %.0f" % value)
		refresh_now()


func _on_add_resource(res_type: int, delta_val: float) -> void:
	var res_mgr: ResourceManager = _get_resource_manager()
	if is_instance_valid(res_mgr) and res_mgr.has_method("add_resource_amount"):
		res_mgr.add_resource_amount(res_type, delta_val)
		if res_type == Building.ProducedResourceType.PILL and is_instance_valid(_game_manager):
			var panel_pill: Control = _game_manager.get("panel_food_pill") as Control
			if is_instance_valid(panel_pill):
				panel_pill.visible = true
		_show_toast("Stock ajusté (%+.0f)" % delta_val)
		refresh_now()


func _on_activate_pill_era() -> void:
	var res_mgr: ResourceManager = _get_resource_manager()
	if is_instance_valid(res_mgr):
		res_mgr.activate_pill_era()
		if is_instance_valid(_game_manager):
			var panel_pill: Control = _game_manager.get("panel_food_pill") as Control
			if is_instance_valid(panel_pill):
				panel_pill.visible = true
		_show_toast("Ère des pilules activée")
		refresh_now()


func _on_freeze_resources_toggled(enabled: bool) -> void:
	if is_instance_valid(_game_manager):
		_game_manager.set("debug_freeze_resources", enabled)
		var res_mgr: ResourceManager = _get_resource_manager()
		if is_instance_valid(res_mgr):
			res_mgr.is_paused_external = enabled
		_show_toast("Gel des ressources : %s" % ("ON" if enabled else "OFF"))
		refresh_now()


func _on_reset_resources() -> void:
	var res_mgr: ResourceManager = _get_resource_manager()
	if is_instance_valid(res_mgr):
		var start_pills: bool = res_mgr.pill_era_active or (
			is_instance_valid(_game_manager) and int(_game_manager.get("palier_science")) >= 3
		)
		res_mgr.reset_resources(start_pills)
		_show_toast("Stocks réinitialisés")
		refresh_now()


func _on_debug_add_citizens(level: Citizen.EducationLevel, count: int) -> void:
	var pop_mgr: PopulationManager = _get_population_manager()
	if is_instance_valid(pop_mgr) and pop_mgr.has_method("debug_add_citizens"):
		var added: int = pop_mgr.debug_add_citizens(level, count)
		_show_toast("+%d citoyen(s) ajouté(s)" % added)
		refresh_now()


func _on_debug_graduate_active() -> void:
	var pop_mgr: PopulationManager = _get_population_manager()
	if is_instance_valid(pop_mgr) and pop_mgr.has_method("debug_graduate_active_students"):
		var count: int = pop_mgr.debug_graduate_active_students()
		_show_toast("%d élève(s) diplômé(s)" % count)
		refresh_now()


func _on_debug_relaunch_schools() -> void:
	var pop_mgr: PopulationManager = _get_population_manager()
	if is_instance_valid(pop_mgr) and pop_mgr.has_method("debug_relaunch_idle_schools"):
		var count: int = pop_mgr.debug_relaunch_idle_schools()
		_show_toast("%d école(s) relancée(s)" % count)
		refresh_now()


func _on_debug_finish_constructions() -> void:
	if is_instance_valid(_game_manager) and _game_manager.has_method("debug_finish_all_constructions"):
		var count: int = int(_game_manager.call("debug_finish_all_constructions"))
		_show_toast("%d construction(s) terminée(s)" % count)
		refresh_now()


func _on_debug_clear_buildings() -> void:
	var now: int = Time.get_ticks_msec()
	if now > _clear_confirm_until_msec:
		_clear_confirm_until_msec = now + CLEAR_CONFIRM_TIMEOUT_MSEC
		if is_instance_valid(_clear_all_btn):
			_clear_all_btn.text = "Confirmer suppression ?"
		return

	_clear_confirm_until_msec = 0
	if is_instance_valid(_clear_all_btn):
		_clear_all_btn.text = "Tout détruire"
	if is_instance_valid(_game_manager) and _game_manager.has_method("debug_clear_all_buildings"):
		var removed: int = int(_game_manager.call("debug_clear_all_buildings"))
		_show_toast("%d bâtiment(s) détruit(s)" % removed)
		refresh_now()


func _on_toggle_island_overlay(enabled: bool) -> void:
	_ensure_world_overlay()
	if is_instance_valid(_world_overlay):
		_world_overlay.show_island_zone = enabled
		_world_overlay.queue_redraw()


func _on_toggle_blockers_overlay(enabled: bool) -> void:
	_ensure_world_overlay()
	if is_instance_valid(_world_overlay):
		_world_overlay.show_blocking_zones = enabled
		_world_overlay.queue_redraw()


func _on_toggle_occupied_overlay(enabled: bool) -> void:
	_ensure_world_overlay()
	if is_instance_valid(_world_overlay):
		_world_overlay.show_occupied_cells = enabled
		_world_overlay.queue_redraw()


func _on_toggle_sol_visibility(enabled: bool) -> void:
	if not is_instance_valid(_game_manager):
		return
	var sol: TileMapLayer = _game_manager.get("sol") as TileMapLayer
	if is_instance_valid(sol):
		sol.visible = enabled


func _on_skip_tutoriel() -> void:
	var tuto: TutorielManager = _get_tutoriel_manager()
	if not is_instance_valid(tuto) or not tuto.est_actif():
		return
	tuto.arreter_tutoriel()
	_show_toast("Tutoriel passé")
	refresh_now()


func _on_toggle_tutoriel() -> void:
	var tuto: TutorielManager = _get_tutoriel_manager()
	if not is_instance_valid(tuto):
		return
	if tuto.est_actif():
		tuto.arreter_tutoriel()
		_show_toast("Tutoriel passé")
	else:
		hide_debug()
		tuto.demarrer_tutoriel()
	refresh_now()


func _on_trigger_game_over(res_type: int) -> void:
	if is_instance_valid(_game_manager) and _game_manager.has_method("debug_trigger_game_over"):
		reset_time_scale()
		hide_debug()
		_game_manager.call("debug_trigger_game_over", res_type)


func _on_trigger_rocket_ending() -> void:
	if is_instance_valid(_game_manager) and _game_manager.has_method("debug_trigger_rocket_ending"):
		reset_time_scale()
		hide_debug()
		_game_manager.call("debug_trigger_rocket_ending")


func _on_open_moon_dlc_popup() -> void:
	if is_instance_valid(_game_manager) and _game_manager.has_method("debug_open_moon_dlc_popup"):
		reset_time_scale()
		hide_debug()
		_game_manager.call("debug_open_moon_dlc_popup")


func _on_restart_scene() -> void:
	reset_time_scale()
	hide_debug()
	if is_instance_valid(_game_manager) and _game_manager.has_method("_restart_game"):
		_game_manager.call("_restart_game")


func _on_go_main_menu() -> void:
	reset_time_scale()
	hide_debug()
	if is_instance_valid(_game_manager) and _game_manager.has_method("_go_to_main_menu"):
		_game_manager.call("_go_to_main_menu")


# =============================================================================
# ACCESSEURS INTERNES & CALQUE MONDE
# =============================================================================

func _get_world_timer() -> GameTimer:
	if not is_instance_valid(_game_manager):
		return null
	return _game_manager.get("world_timer") as GameTimer


func _get_population_manager() -> PopulationManager:
	if not is_instance_valid(_game_manager):
		return null
	return _game_manager.get("population_manager") as PopulationManager


func _get_resource_manager() -> ResourceManager:
	if not is_instance_valid(_game_manager):
		return null
	return _game_manager.get("resource_manager") as ResourceManager


func _get_camera() -> Camera2D:
	if not is_instance_valid(_game_manager):
		return null
	return _game_manager.get("camera") as Camera2D


func _get_tutoriel_manager() -> TutorielManager:
	if not is_instance_valid(_game_manager):
		return null
	return _game_manager.get("tutoriel_manager") as TutorielManager


func _ensure_world_overlay() -> void:
	if is_instance_valid(_world_overlay) or not is_instance_valid(_game_manager):
		return
	_world_overlay = _WorldDebugOverlay.new()
	_world_overlay.name = "DebugWorldOverlay"
	_world_overlay.z_index = 40
	_world_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	_world_overlay.game_manager = _game_manager
	_game_manager.add_child(_world_overlay)


class _WorldDebugOverlay extends Node2D:
	var game_manager: Node2D = null
	var show_island_zone: bool = false
	var show_blocking_zones: bool = false
	var show_occupied_cells: bool = false

	func has_any_layer_enabled() -> bool:
		return show_island_zone or show_blocking_zones or show_occupied_cells

	func _draw() -> void:
		if not is_instance_valid(game_manager) or not has_any_layer_enabled():
			return

		if show_island_zone:
			var iz: Polygon2D = game_manager.get("island_zone") as Polygon2D
			if is_instance_valid(iz) and iz.polygon.size() >= 3:
				var pts := PackedVector2Array()
				var iz_xform: Transform2D = iz.global_transform
				for p: Vector2 in iz.polygon:
					pts.append(to_local(iz_xform * p))
				draw_colored_polygon(pts, Color(0.24, 0.88, 0.42, 0.16))
				var outline := pts.duplicate()
				outline.append(pts[0])
				draw_polyline(outline, Color(0.36, 1.0, 0.54, 0.90), 2.5, true)

		if show_blocking_zones:
			var blockers: Area2D = game_manager.get("zone_bloquees") as Area2D
			if is_instance_valid(blockers):
				for child: Node in blockers.get_children():
					var poly_node: CollisionPolygon2D = child as CollisionPolygon2D
					if not is_instance_valid(poly_node) or poly_node.polygon.size() < 3:
						continue
					var pts := PackedVector2Array()
					var xf: Transform2D = poly_node.global_transform
					for p: Vector2 in poly_node.polygon:
						pts.append(to_local(xf * p))
					var fill_col: Color = Color(0.65, 0.65, 0.65, 0.12) if poly_node.disabled else Color(0.95, 0.30, 0.24, 0.24)
					var line_col: Color = Color(0.75, 0.75, 0.75, 0.45) if poly_node.disabled else Color(1.0, 0.44, 0.34, 0.9)
					draw_colored_polygon(pts, fill_col)
					var outline := pts.duplicate()
					outline.append(pts[0])
					draw_polyline(outline, line_col, 1.8, true)

		if show_occupied_cells:
			var sol: TileMapLayer = game_manager.get("sol") as TileMapLayer
			var occ: Variant = game_manager.get("occupied_cells")
			if is_instance_valid(sol) and occ is Dictionary:
				var tile_sz: Vector2 = Vector2(sol.tile_set.tile_size) if sol.tile_set else Vector2(32.0, 32.0)
				for cell_var: Variant in (occ as Dictionary).keys():
					if not (cell_var is Vector2i):
						continue
					var cell: Vector2i = cell_var as Vector2i
					var map_center: Vector2 = sol.map_to_local(cell)
					var tl_local: Vector2 = to_local(sol.to_global(map_center - tile_sz * 0.5))
					var br_local: Vector2 = to_local(sol.to_global(map_center + tile_sz * 0.5))
					var rect := Rect2(tl_local, br_local - tl_local).abs()
					draw_rect(rect, Color(0.22, 0.78, 1.0, 0.26), true)
					draw_rect(rect, Color(0.55, 0.92, 1.0, 0.90), false, 1.5)
