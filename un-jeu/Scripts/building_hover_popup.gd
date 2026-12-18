class_name BuildingHoverPopup
extends PanelContainer

const ICONS_TEXTURE: Texture2D = preload("res://Assets/Ressources/Icônes métiers et économie colorées.png")

const SCREEN_EDGE_MARGIN: float = 16.0
const BUILDING_VERTICAL_GAP: float = 8.0
const HOVER_SAFE_GROW: float = 14.0
const MAX_POPUP_WIDTH: float = 280.0

var population_manager: PopulationManager = null
var game_manager: Node2D = null
var target_building: Building = null

var _title_label: Label
var _former_button: Button
var _training_bar: ProgressBar
var _info_label: Label
var _bottom_row: HBoxContainer
var _role_icon: TextureRect
var _minus_button: Button
var _count_label: Label
var _plus_button: Button

var _icon_textures: Dictionary = {}
var _student_icon: AtlasTexture
var _normal_panel_style: StyleBoxFlat
var _greyed_panel_style: StyleBoxFlat
var _is_greyed_out: bool = false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	custom_minimum_size = Vector2(215, 0)

	_init_icons()
	_build_ui()

func setup(pop_mgr: PopulationManager, gm: Node2D = null) -> void:
	population_manager = pop_mgr
	game_manager = gm

func get_target_building() -> Building:
	return target_building

func show_for_building(building: Building, viewport_size: Vector2) -> void:
	if not is_instance_valid(building) or _is_popup_blocked(building):
		hide_popup()
		return
	target_building = building
	refresh()
	visible = true
	reset_size()
	update_screen_position(viewport_size)

func hide_popup() -> void:
	visible = false
	target_building = null

func refresh() -> void:
	if not is_instance_valid(target_building) or not population_manager:
		return

	if _is_popup_blocked(target_building):
		hide_popup()
		return

	_title_label.text = target_building.display_name.to_upper()

	if target_building.is_school():
		_refresh_school_view()
	elif _is_rocket_without_workers(target_building):
		_refresh_rocket_view()
	else:
		_refresh_production_view()

	if visible:
		reset_size()

func update_screen_position(viewport_size: Vector2) -> void:
	if not is_instance_valid(target_building):
		return

	var safe_vp: Vector2 = Vector2(maxf(viewport_size.x, 100.0), maxf(viewport_size.y, 100.0))
	var max_allowed_size: Vector2 = Vector2(
		minf(MAX_POPUP_WIDTH, maxf(safe_vp.x - SCREEN_EDGE_MARGIN * 2.0, 120.0)),
		maxf(safe_vp.y - SCREEN_EDGE_MARGIN * 2.0, 80.0)
	)
	var popup_size: Vector2 = size if size.x > 10.0 else get_combined_minimum_size()
	popup_size.x = minf(popup_size.x, max_allowed_size.x)
	popup_size.y = minf(popup_size.y, max_allowed_size.y)
	if size.x > max_allowed_size.x or size.y > max_allowed_size.y:
		size = popup_size

	var anchor: Vector2 = target_building.get_global_transform_with_canvas().origin
	var half_h: float = target_building.get_screen_half_height()
	var top_gap: float = BUILDING_VERTICAL_GAP
	if target_building.is_school() and target_building.has_overhead_ui():
		top_gap += target_building.get_overhead_screen_height()

	var pos_y: float = anchor.y - half_h - popup_size.y - top_gap
	if pos_y < SCREEN_EDGE_MARGIN:
		pos_y = anchor.y + half_h + BUILDING_VERTICAL_GAP

	var max_x: float = maxf(safe_vp.x - popup_size.x - SCREEN_EDGE_MARGIN, SCREEN_EDGE_MARGIN)
	var max_y: float = maxf(safe_vp.y - popup_size.y - SCREEN_EDGE_MARGIN, SCREEN_EDGE_MARGIN)
	var pos_x: float = clampf(anchor.x - popup_size.x * 0.5, SCREEN_EDGE_MARGIN, max_x)
	pos_y = clampf(pos_y, SCREEN_EDGE_MARGIN, max_y)

	position = Vector2(pos_x, pos_y)

func is_pointer_in_safe_zone(mouse_screen_pos: Vector2, hovered_ctrl: Control) -> bool:
	if not visible or not is_instance_valid(target_building):
		return false
	if hovered_ctrl != null and (hovered_ctrl == self or is_ancestor_of(hovered_ctrl)):
		return true
	return Rect2(position, size).grow(HOVER_SAFE_GROW).has_point(mouse_screen_pos)

func _refresh_school_view() -> void:
	var req_level: Citizen.EducationLevel = target_building.get_required_education_level()
	var granted_level: Citizen.EducationLevel = target_building.get_granted_education_level()
	var available_unemployed: int = population_manager.get_school_eligible_count(req_level)
	var cycle_target: int = target_building.get_effective_cycle_target()
	var completed: int = clampi(target_building.cycle_completed_count, 0, cycle_target)

	_count_label.text = "%d / %d" % [completed, cycle_target]
	_bottom_row.visible = true
	_former_button.visible = true
	_minus_button.visible = true
	_plus_button.visible = true
	_role_icon.texture = _student_icon

	var no_candidates: bool = (
		not target_building.is_constructing
		and not target_building.is_training
		and available_unemployed <= 0
	)
	_set_greyed_out(no_candidates)

	if target_building.is_constructing:
		_former_button.text = "CONSTRUCTION..."
		_former_button.disabled = true
		_training_bar.visible = false
		_training_bar.value = 0.0
		_info_label.text = "Construction en cours...\nDiplôme : %s" % _level_label(granted_level)
	elif no_candidates:
		_former_button.text = "PLUS PERSONNE À FORMER"
		_former_button.disabled = true
		_training_bar.visible = false
		_training_bar.value = 0.0
		_info_label.text = "Plus personne à former\nEntrée : %s (0 dispo)\nDiplôme : %s" % [
			_level_label(req_level),
			_level_label(granted_level)
		]
	elif target_building.is_training:
		var remaining_sec: int = maxi(ceili(target_building.training_time_remaining), 1)
		var current_num: int = mini(completed + 1, cycle_target)
		_former_button.text = "EN COURS %d/%d (%ds)" % [current_num, cycle_target, remaining_sec]
		_former_button.disabled = true
		_training_bar.visible = true
		_training_bar.value = target_building.get_training_progress() * 100.0
		_info_label.text = "Formation : citoyen %d / %d\nEntrée : %s (%d dispo)\nDiplôme : %s" % [
			current_num,
			cycle_target,
			_level_label(req_level),
			available_unemployed,
			_level_label(granted_level)
		]
	elif target_building.is_waiting_for_citizen:
		_former_button.text = "EN ATTENTE (%d/%d)" % [completed, cycle_target]
		_former_button.disabled = true
		_training_bar.visible = true
		_training_bar.value = 0.0
		_info_label.text = "En attente d'un %s (%d/%d)\nEntrée : %s (%d dispo)\nDiplôme : %s" % [
			_level_label(req_level),
			completed,
			cycle_target,
			_level_label(req_level),
			available_unemployed,
			_level_label(granted_level)
		]
	else:
		var is_complete: bool = target_building.is_cycle_complete()
		_former_button.text = "RELANCER" if is_complete else "FORMER"
		_former_button.disabled = not population_manager.can_start_school_cycle(target_building)
		_training_bar.visible = is_complete
		_training_bar.value = 100.0 if is_complete else 0.0
		var status_line: String = "Cycle terminé (%d/%d)" % [completed, cycle_target] if is_complete else "Cycle prêt (%d places)" % cycle_target
		_info_label.text = "%s\nEntrée : %s (%d dispo)\nDiplôme : %s" % [
			status_line,
			_level_label(req_level),
			available_unemployed,
			_level_label(granted_level)
		]

	var min_target: int = maxi(completed + target_building.get_assigned_count(), 1) if target_building.is_cycle_active else 1
	_minus_button.disabled = target_building.is_constructing or no_candidates or cycle_target <= min_target
	_plus_button.disabled = target_building.is_constructing or no_candidates or cycle_target >= maxi(target_building.max_capacity, 1)

func _is_rocket_without_workers(building: Building) -> bool:
	if not is_instance_valid(building):
		return false
	return building.scene_file_path == "res://Scenes/fusee.tscn"

func _refresh_rocket_view() -> void:
	_set_greyed_out(false)
	var assigned: int = target_building.get_assigned_count()
	var capacity: int = target_building.max_capacity
	var req_level: Citizen.EducationLevel = target_building.get_required_education_level()
	var available_unemployed: int = population_manager.get_unemployed_count_by_education(req_level)

	_former_button.visible = false
	_minus_button.visible = false
	_plus_button.visible = false

	if capacity > 0:
		_bottom_row.visible = true
		_count_label.text = "%d / %d" % [assigned, capacity]
		_role_icon.texture = _icon_textures.get(int(req_level), _student_icon)
	else:
		_bottom_row.visible = false

	if target_building.is_constructing:
		_training_bar.visible = false
		_training_bar.value = 0.0
		_info_label.text = "Construction en cours...\nRemplissez ensuite la barre de Science\npour lancer le décollage !"
		return

	var cur_sci: int = int(game_manager.get("score_science")) if is_instance_valid(game_manager) else 0
	var max_sci: int = maxi(int(game_manager.get("max_science")), 1) if is_instance_valid(game_manager) else 1
	_training_bar.visible = true
	_training_bar.value = clampf(float(cur_sci) / float(max_sci) * 100.0, 0.0, 100.0)
	if capacity > 0:
		_info_label.text = "Décollage : Science %d / %d\nPoste : %s (%d dispo)" % [
			cur_sci,
			max_sci,
			_level_label(req_level),
			available_unemployed
		]
	else:
		_info_label.text = "Fusée prête sur le pas de tir !\nRemplissez la barre de Science\npour décoller : %d / %d" % [cur_sci, max_sci]

func _refresh_production_view() -> void:
	_set_greyed_out(false)
	var assigned: int = target_building.get_assigned_count()
	var capacity: int = target_building.max_capacity
	_count_label.text = "%d / %d" % [assigned, capacity]

	var req_level: Citizen.EducationLevel = target_building.get_required_education_level()
	var available_unemployed: int = population_manager.get_unemployed_count_by_education(req_level)

	_bottom_row.visible = true
	_former_button.visible = false
	_training_bar.visible = false
	_minus_button.visible = false
	_plus_button.visible = false
	_role_icon.texture = _icon_textures.get(int(req_level), _student_icon)

	_info_label.text = "Poste : %s (%d dispo)" % [
		_level_label(req_level),
		available_unemployed
	]

func _on_former_pressed() -> void:
	if not is_instance_valid(target_building) or not population_manager:
		return
	if population_manager.start_school_cycle(target_building):
		refresh()

func _on_minus_pressed() -> void:
	if not is_instance_valid(target_building) or not population_manager:
		return
	if not target_building.is_school():
		return
	var step: int = 5 if Input.is_key_pressed(KEY_SHIFT) else 1
	population_manager.adjust_school_cycle_target(target_building, -step)
	refresh()

func _on_plus_pressed() -> void:
	if not is_instance_valid(target_building) or not population_manager:
		return
	if not target_building.is_school():
		return
	var step: int = 5 if Input.is_key_pressed(KEY_SHIFT) else 1
	population_manager.adjust_school_cycle_target(target_building, step)
	refresh()

func _init_icons() -> void:
	_icon_textures[int(Citizen.EducationLevel.OUVRIER)] = _make_atlas(Rect2(2, 0, 442, 440))
	_icon_textures[int(Citizen.EducationLevel.TECHNICIEN)] = _make_atlas(Rect2(445, 0, 442, 440))
	_icon_textures[int(Citizen.EducationLevel.INGENIEUR)] = _make_atlas(Rect2(888, 0, 442, 440))
	_student_icon = _make_atlas(Rect2(1332, 0, 442, 440))

func _make_atlas(region: Rect2) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = ICONS_TEXTURE
	atlas.region = region
	return atlas

func _build_ui() -> void:
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.18, 0.38, 0.22, 0.96)
	panel_style.border_width_left = 2
	panel_style.border_width_top = 2
	panel_style.border_width_right = 2
	panel_style.border_width_bottom = 2
	panel_style.border_color = Color(0.11, 0.25, 0.14, 1.0)
	panel_style.corner_radius_top_left = 14
	panel_style.corner_radius_top_right = 14
	panel_style.corner_radius_bottom_right = 14
	panel_style.corner_radius_bottom_left = 14
	panel_style.content_margin_left = 12
	panel_style.content_margin_top = 12
	panel_style.content_margin_right = 12
	panel_style.content_margin_bottom = 12
	panel_style.shadow_size = 5
	panel_style.shadow_color = Color(0.0, 0.0, 0.0, 0.3)
	_normal_panel_style = panel_style
	_greyed_panel_style = panel_style.duplicate() as StyleBoxFlat
	_greyed_panel_style.bg_color = Color(0.24, 0.27, 0.25, 0.92)
	_greyed_panel_style.border_color = Color(0.16, 0.18, 0.17, 1.0)
	add_theme_stylebox_override("panel", _normal_panel_style)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	add_child(vbox)

	_title_label = Label.new()
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 16)
	_title_label.add_theme_color_override("font_color", Color.WHITE)
	vbox.add_child(_title_label)

	var sep := HSeparator.new()
	var sep_style := StyleBoxLine.new()
	sep_style.color = Color(1.0, 1.0, 1.0, 0.7)
	sep_style.thickness = 2
	sep.add_theme_stylebox_override("separator", sep_style)
	vbox.add_child(sep)

	_former_button = Button.new()
	_former_button.text = "FORMER"
	_former_button.custom_minimum_size = Vector2(150, 34)
	_former_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_former_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_apply_pill_button_theme(
		_former_button,
		Color(1.0, 0.82, 0.32, 1.0),
		Color(0.95, 0.62, 0.08, 1.0),
		Color(0.15, 0.34, 0.18, 1.0),
		14
	)
	_former_button.pressed.connect(_on_former_pressed)
	vbox.add_child(_former_button)

	_training_bar = ProgressBar.new()
	_training_bar.custom_minimum_size = Vector2(0, 8)
	_training_bar.show_percentage = false
	_training_bar.max_value = 100.0
	_training_bar.visible = false
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.11, 0.25, 0.14, 0.9)
	bar_bg.corner_radius_top_left = 4
	bar_bg.corner_radius_top_right = 4
	bar_bg.corner_radius_bottom_right = 4
	bar_bg.corner_radius_bottom_left = 4
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = Color(1.0, 0.82, 0.32, 1.0)
	bar_fill.corner_radius_top_left = 4
	bar_fill.corner_radius_top_right = 4
	bar_fill.corner_radius_bottom_right = 4
	bar_fill.corner_radius_bottom_left = 4
	_training_bar.add_theme_stylebox_override("background", bar_bg)
	_training_bar.add_theme_stylebox_override("fill", bar_fill)
	vbox.add_child(_training_bar)

	_info_label = Label.new()
	_info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info_label.add_theme_font_size_override("font_size", 12)
	_info_label.add_theme_color_override("font_color", Color(0.92, 0.96, 0.92, 0.95))
	vbox.add_child(_info_label)

	_bottom_row = HBoxContainer.new()
	_bottom_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_bottom_row.add_theme_constant_override("separation", 10)
	vbox.add_child(_bottom_row)

	_role_icon = TextureRect.new()
	_role_icon.custom_minimum_size = Vector2(32, 32)
	_role_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_role_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_bottom_row.add_child(_role_icon)

	_minus_button = _create_step_button("-", "Retirer 1 (Maj+Clic : -5)")
	_minus_button.pressed.connect(_on_minus_pressed)
	_bottom_row.add_child(_minus_button)

	_count_label = Label.new()
	_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count_label.custom_minimum_size = Vector2(62, 0)
	_count_label.add_theme_font_size_override("font_size", 16)
	_count_label.add_theme_color_override("font_color", Color.WHITE)
	_bottom_row.add_child(_count_label)

	_plus_button = _create_step_button("+", "Ajouter 1 (Maj+Clic : +5)")
	_plus_button.pressed.connect(_on_plus_pressed)
	_bottom_row.add_child(_plus_button)

func _create_step_button(symbol: String, hint: String) -> Button:
	var btn := Button.new()
	btn.text = symbol
	btn.custom_minimum_size = Vector2(30, 30)
	btn.tooltip_text = hint
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_apply_pill_button_theme(
		btn,
		Color(0.24, 0.49, 0.29, 1.0),
		Color(1.0, 1.0, 1.0, 0.85),
		Color.WHITE,
		15
	)
	return btn

func _apply_pill_button_theme(
	btn: Button,
	bg_color: Color,
	border_color: Color,
	text_color: Color,
	radius: int
) -> void:
	btn.add_theme_color_override("font_color", text_color)
	btn.add_theme_color_override("font_hover_color", text_color)
	btn.add_theme_color_override("font_pressed_color", text_color)
	btn.add_theme_color_override("font_disabled_color", Color(text_color.r, text_color.g, text_color.b, 0.45))

	var normal := _make_pill_style(bg_color, border_color, radius)
	var hover := _make_pill_style(bg_color.lightened(0.12), border_color, radius)
	var pressed := _make_pill_style(bg_color.darkened(0.12), border_color, radius)
	var disabled := _make_pill_style(Color(bg_color.r, bg_color.g, bg_color.b, 0.4), Color(border_color.r, border_color.g, border_color.b, 0.4), radius)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", hover)

func _make_pill_style(bg_color: Color, border_color: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg_color
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = border_color
	style.corner_radius_top_left = radius
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_right = radius
	style.corner_radius_bottom_left = radius
	return style

func _set_greyed_out(greyed: bool) -> void:
	_is_greyed_out = greyed
	if greyed:
		if _greyed_panel_style:
			add_theme_stylebox_override("panel", _greyed_panel_style)
		if _title_label:
			_title_label.add_theme_color_override("font_color", Color(0.75, 0.78, 0.76, 0.88))
		if _info_label:
			_info_label.add_theme_color_override("font_color", Color(0.68, 0.71, 0.69, 0.85))
		if _count_label:
			_count_label.add_theme_color_override("font_color", Color(0.68, 0.71, 0.69, 0.82))
		if _role_icon:
			_role_icon.modulate = Color(0.62, 0.62, 0.62, 0.72)
	else:
		if _normal_panel_style:
			add_theme_stylebox_override("panel", _normal_panel_style)
		if _title_label:
			_title_label.add_theme_color_override("font_color", Color.WHITE)
		if _info_label:
			_info_label.add_theme_color_override("font_color", Color(0.92, 0.96, 0.92, 0.95))
		if _count_label:
			_count_label.add_theme_color_override("font_color", Color.WHITE)
		if _role_icon:
			_role_icon.modulate = Color.WHITE

func _level_label(level: Citizen.EducationLevel) -> String:
	match level:
		Citizen.EducationLevel.NONE:
			return "Sans diplôme"
		Citizen.EducationLevel.OUVRIER:
			return "Ouvrier"
		Citizen.EducationLevel.TECHNICIEN:
			return "Technicien"
		Citizen.EducationLevel.INGENIEUR:
			return "Ingénieur"
		_:
			return "Inconnu"

func _is_popup_blocked(building: Building) -> bool:
	if not building.is_school():
		return false
	if building.is_training:
		return true
	if building.is_cycle_active or building.is_waiting_for_citizen:
		var has_candidates: bool = (
			population_manager != null
			and population_manager.get_school_eligible_count(building.get_required_education_level()) > 0
		)
		return has_candidates
	return false
