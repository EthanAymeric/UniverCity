class_name FrostSummaryOverlay
extends CanvasLayer

signal replay_requested
signal main_menu_requested

const FONT_BALOO_PATH := "res://Fonts/Baloo2-VariableFont_wght.ttf"
const FONT_FREDOKA_PATH := "res://Fonts/Fredoka-VariableFont_wdth,wght.ttf"
const SFX_OPEN_PATH := "res://Assets/SFX/open_menu.mp3"
const SFX_CLICK_PATH := "res://Assets/SFX/object_select.mp3"

# Palette polaire — indigo minuit, cyan glacial, blanc givré, accent bec orange
const COLOR_ARCTIC_BG := Color(0.04, 0.06, 0.14, 0.85)
const COLOR_INDIGO_DEEP := Color("#0F1833")
const COLOR_INDIGO_MID := Color("#1B2B54")
const COLOR_INDIGO_LIGHT := Color("#273D73")
const COLOR_INDIGO_OUTLINE := Color("#070C1B")
const COLOR_ICE_WHITE := Color("#EFFAFF")
const COLOR_ICE_SOFT := Color("#CBEFFF")
const COLOR_CYAN_GLACIAL := Color("#5CE1FF")
const COLOR_CYAN_DARK := Color("#1B8BB0")
const COLOR_BEAK_ORANGE := Color("#F58B3B")
const COLOR_BEAK_DARK := Color("#B55616")
const COLOR_STARE_CRIMSON := Color("#E63946")

const CARD_TARGET_WIDTH := 700.0
const CARD_MIN_WIDTH := 480.0
const ILLUSTRATION_HEIGHT := 165.0

var _ui_built: bool = false
var _pending_show_anim: bool = false

var _font_title: Font
var _font_bold: Font
var _font_body: Font
var _font_body_bold: Font

var _root: Control
var _backdrop: _FrostBackdrop
var _center: CenterContainer
var _card: _FrostCardPanel
var _illustration: _FrostSceneIllustration
var _stats_panel: PanelContainer
var _stats_label: Label
var _replay_button: Button
var _main_menu_button: Button
var _snow_overlay: _SnowfallOverlay

var _sfx_open: AudioStreamPlayer
var _sfx_click: AudioStreamPlayer

var _show_tween: Tween


func _init() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_ui_built()
	var vp: Viewport = get_viewport()
	if vp and not vp.size_changed.is_connected(_on_viewport_size_changed):
		vp.size_changed.connect(_on_viewport_size_changed)
	_update_responsive_width()

	if _pending_show_anim:
		_pending_show_anim = false
		_play_pop_in_animation()
		_play_sfx(_sfx_open)


func _exit_tree() -> void:
	_kill_tweens()
	if is_instance_valid(_sfx_open):
		_sfx_open.stop()
	if is_instance_valid(_sfx_click):
		_sfx_click.stop()
	var vp: Viewport = get_viewport()
	if vp and vp.size_changed.is_connected(_on_viewport_size_changed):
		vp.size_changed.disconnect(_on_viewport_size_changed)


func show_popup(stats: Dictionary = {}) -> void:
	_ensure_ui_built()
	_kill_tweens()

	_update_stats_display(stats)
	_update_responsive_width()

	if is_instance_valid(_illustration):
		_illustration.reset_creep()

	visible = true

	if is_inside_tree():
		_play_pop_in_animation()
		_play_sfx(_sfx_open)
	else:
		_pending_show_anim = true


func hide_popup() -> void:
	_pending_show_anim = false
	_kill_tweens()
	if is_instance_valid(_sfx_open):
		_sfx_open.stop()
	if is_instance_valid(_sfx_click):
		_sfx_click.stop()
	visible = false


func _ensure_ui_built() -> void:
	if _ui_built:
		return
	_ui_built = true

	_init_fonts()
	_init_audio()
	_build_ui()


func _init_fonts() -> void:
	var baloo_base: FontFile = _load_font_file(FONT_BALOO_PATH)
	var fredoka_base: FontFile = _load_font_file(FONT_FREDOKA_PATH)

	_font_title = _make_font_variation(baloo_base, 800)
	_font_bold = _make_font_variation(baloo_base, 700)
	_font_body = _make_font_variation(fredoka_base, 500)
	_font_body_bold = _make_font_variation(fredoka_base, 650)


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


func _init_audio() -> void:
	var target_bus: StringName = &"Regular_SFX"
	if AudioServer.get_bus_index(target_bus) == -1:
		target_bus = &"Master"

	_sfx_open = _create_sfx_player(SFX_OPEN_PATH, target_bus, -4.0)
	_sfx_click = _create_sfx_player(SFX_CLICK_PATH, target_bus, -3.0)


func _create_sfx_player(path: String, bus_name: StringName, volume_db: float) -> AudioStreamPlayer:
	if not ResourceLoader.exists(path):
		return null
	var stream: Resource = load(path)
	if not (stream is AudioStream):
		return null
	var player := AudioStreamPlayer.new()
	player.stream = stream as AudioStream
	player.bus = bus_name
	player.volume_db = volume_db
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(player)
	return player


func _play_sfx(player: AudioStreamPlayer) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if is_instance_valid(player) and player.is_inside_tree():
		player.play()


func _build_ui() -> void:
	_root = Control.new()
	_root.name = "FrostSummaryRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	_backdrop = _FrostBackdrop.new()
	_backdrop.name = "FrostBackdrop"
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_backdrop)

	_center = CenterContainer.new()
	_center.name = "CenterContainer"
	_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_center.mouse_filter = Control.MOUSE_FILTER_PASS
	_root.add_child(_center)

	_card = _FrostCardPanel.new()
	_card.name = "FrostCard"
	_card.custom_minimum_size = Vector2(CARD_TARGET_WIDTH, 0.0)
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_card.resized.connect(_on_card_resized)
	_center.add_child(_card)

	var vbox := VBoxContainer.new()
	vbox.name = "CardVBox"
	vbox.add_theme_constant_override("separation", 9)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_card.add_child(vbox)

	# 1. Badge polaire glacé
	vbox.add_child(_build_ribbon_badge())

	# 2. Bannière procédurale du regard perçant (cadre glacé)
	_illustration = _FrostSceneIllustration.new()
	_illustration.name = "FrostSceneIllustration"
	_illustration.custom_minimum_size = Vector2(636.0, ILLUSTRATION_HEIGHT)
	_illustration.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_illustration.clip_contents = true
	vbox.add_child(_illustration)

	# 3. Titre principal & accroche
	var title_box := VBoxContainer.new()
	title_box.add_theme_constant_override("separation", 3)
	vbox.add_child(title_box)

	var title_label := Label.new()
	title_label.name = "TitleLabel"
	title_label.text = "UNIVERCITY : NOOT NOOT."
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_label.add_theme_font_override("font", _font_title)
	title_label.add_theme_font_size_override("font_size", 31)
	title_label.add_theme_color_override("font_color", COLOR_ICE_WHITE)
	title_label.add_theme_color_override("font_outline_color", COLOR_INDIGO_OUTLINE)
	title_label.add_theme_constant_override("outline_size", 8)
	title_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.48))
	title_label.add_theme_constant_override("shadow_offset_x", 0)
	title_label.add_theme_constant_override("shadow_offset_y", 3)
	title_box.add_child(title_label)

	var tagline_label := Label.new()
	tagline_label.name = "TaglineLabel"
	tagline_label.text = "L'île est devenue une banquise... et les pingouins ne vous lâchent plus du regard."
	tagline_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tagline_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tagline_label.add_theme_font_override("font", _font_body_bold)
	tagline_label.add_theme_font_size_override("font_size", 14)
	tagline_label.add_theme_color_override("font_color", COLOR_ICE_SOFT)
	title_box.add_child(tagline_label)

	# 4. Trois cartes compactes
	vbox.add_child(_build_features_row())

	# 5. Barre pilule du bilan polaire
	vbox.add_child(_build_stats_bar())

	# 6. Boutons d'action fonctionnels (Rejouer / Menu principal)
	vbox.add_child(_build_action_buttons_row())

	# Flocons de neige doux tombant devant la carte
	_snow_overlay = _SnowfallOverlay.new()
	_snow_overlay.name = "SnowfallOverlay"
	_snow_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_snow_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_snow_overlay)


func _build_ribbon_badge() -> Control:
	var badge := PanelContainer.new()
	badge.name = "FrostRibbonBadge"
	badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

	var badge_style := StyleBoxFlat.new()
	badge_style.bg_color = COLOR_CYAN_GLACIAL
	badge_style.border_width_left = 2
	badge_style.border_width_top = 2
	badge_style.border_width_right = 2
	badge_style.border_width_bottom = 3
	badge_style.border_color = COLOR_ICE_WHITE
	badge_style.corner_radius_top_left = 14
	badge_style.corner_radius_top_right = 14
	badge_style.corner_radius_bottom_right = 14
	badge_style.corner_radius_bottom_left = 14
	badge_style.content_margin_left = 18.0
	badge_style.content_margin_right = 18.0
	badge_style.content_margin_top = 3.0
	badge_style.content_margin_bottom = 3.0
	badge_style.shadow_color = Color(0.0, 0.0, 0.0, 0.28)
	badge_style.shadow_size = 4
	badge_style.shadow_offset = Vector2(0.0, 2.0)
	badge.add_theme_stylebox_override("panel", badge_style)

	var label := Label.new()
	label.text = "FIN SECRÈTE • ÈRE GLACIAIRE"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", _font_bold)
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", COLOR_INDIGO_DEEP)
	badge.add_child(label)

	return badge


func _build_features_row() -> Control:
	var hbox := HBoxContainer.new()
	hbox.name = "FeaturesRow"
	hbox.add_theme_constant_override("separation", 10)
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER

	var features: Array[Dictionary] = [
		{
			"kind": "floe",
			"title": "Banquise Éternelle",
			"subtitle": "-42°C toute l'année",
			"accent": COLOR_CYAN_GLACIAL
		},
		{
			"kind": "colony",
			"title": "Colonie de Pingouins",
			"subtitle": "nouveaux propriétaires",
			"accent": COLOR_BEAK_ORANGE
		},
		{
			"kind": "stare",
			"title": "Regard Perçant",
			"subtitle": "noot noot intensif",
			"accent": COLOR_STARE_CRIMSON
		}
	]

	for feat: Dictionary in features:
		hbox.add_child(_build_feature_card(
			String(feat["kind"]),
			String(feat["title"]),
			String(feat["subtitle"]),
			feat["accent"] as Color
		))

	return hbox


func _build_feature_card(icon_kind: String, title_text: String, subtitle_text: String, accent: Color) -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.13, 0.27, 0.94)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 3
	style.border_color = Color(accent.r, accent.g, accent.b, 0.88)
	style.corner_radius_top_left = 14
	style.corner_radius_top_right = 14
	style.corner_radius_bottom_right = 14
	style.corner_radius_bottom_left = 14
	style.content_margin_left = 10.0
	style.content_margin_right = 10.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	card.add_theme_stylebox_override("panel", style)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(row)

	var icon := _FrostFeatureIcon.new(icon_kind)
	icon.custom_minimum_size = Vector2(30.0, 30.0)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)

	var text_col := VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text_col.add_theme_constant_override("separation", 0)
	row.add_child(text_col)

	var lbl_title := Label.new()
	lbl_title.text = title_text
	lbl_title.add_theme_font_override("font", _font_bold)
	lbl_title.add_theme_font_size_override("font_size", 13)
	lbl_title.add_theme_color_override("font_color", COLOR_ICE_WHITE)
	text_col.add_child(lbl_title)

	var lbl_sub := Label.new()
	lbl_sub.text = subtitle_text
	lbl_sub.add_theme_font_override("font", _font_body)
	lbl_sub.add_theme_font_size_override("font_size", 12)
	lbl_sub.add_theme_color_override("font_color", COLOR_ICE_SOFT)
	text_col.add_child(lbl_sub)

	return card


func _build_stats_bar() -> Control:
	_stats_panel = PanelContainer.new()
	_stats_panel.name = "RunStatsPanel"
	_stats_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.12, 0.25, 0.92)
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = Color(0.36, 0.88, 1.0, 0.65)
	style.corner_radius_top_left = 12
	style.corner_radius_top_right = 12
	style.corner_radius_bottom_right = 12
	style.corner_radius_bottom_left = 12
	style.content_margin_left = 16.0
	style.content_margin_right = 16.0
	style.content_margin_top = 5.0
	style.content_margin_bottom = 5.0
	_stats_panel.add_theme_stylebox_override("panel", style)

	_stats_label = Label.new()
	_stats_label.name = "RunStatsLabel"
	_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats_label.add_theme_font_override("font", _font_body_bold)
	_stats_label.add_theme_font_size_override("font_size", 13)
	_stats_label.add_theme_color_override("font_color", COLOR_ICE_SOFT)
	_stats_panel.add_child(_stats_label)

	return _stats_panel


func _build_action_buttons_row() -> Control:
	var row := HBoxContainer.new()
	row.name = "ActionButtonsRow"
	row.add_theme_constant_override("separation", 18)
	row.alignment = BoxContainer.ALIGNMENT_CENTER

	_replay_button = Button.new()
	_replay_button.name = "ReplayButton"
	_replay_button.text = "Rejouer"
	_replay_button.custom_minimum_size = Vector2(216.0, 46.0)
	_replay_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_replay_button.add_theme_font_override("font", _font_bold)
	_replay_button.add_theme_font_size_override("font_size", 18)
	_apply_cartoon_pill_button(
		_replay_button,
		COLOR_CYAN_DARK,
		COLOR_ICE_WHITE,
		COLOR_INDIGO_OUTLINE,
		COLOR_ICE_WHITE,
		23
	)
	_replay_button.pressed.connect(_on_replay_pressed)
	row.add_child(_replay_button)

	_main_menu_button = Button.new()
	_main_menu_button.name = "MainMenuButton"
	_main_menu_button.text = "Menu principal"
	_main_menu_button.custom_minimum_size = Vector2(216.0, 46.0)
	_main_menu_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_main_menu_button.add_theme_font_override("font", _font_bold)
	_main_menu_button.add_theme_font_size_override("font_size", 18)
	_apply_cartoon_pill_button(
		_main_menu_button,
		COLOR_ICE_WHITE,
		COLOR_CYAN_GLACIAL,
		COLOR_CYAN_DARK,
		COLOR_INDIGO_DEEP,
		23
	)
	_main_menu_button.pressed.connect(_on_main_menu_pressed)
	row.add_child(_main_menu_button)

	return row


func _apply_cartoon_pill_button(
	btn: Button,
	bg_color: Color,
	border_color: Color,
	bottom_shadow_color: Color,
	text_color: Color,
	radius: int
) -> void:
	btn.add_theme_color_override("font_color", text_color)
	btn.add_theme_color_override("font_hover_color", text_color)
	btn.add_theme_color_override("font_pressed_color", text_color)
	btn.add_theme_color_override("font_focus_color", text_color)

	var normal := _make_cartoon_button_style(bg_color, border_color, bottom_shadow_color, radius, 5)
	var hover := _make_cartoon_button_style(bg_color.lightened(0.11), border_color.lightened(0.1), bottom_shadow_color, radius, 5)
	var pressed := _make_cartoon_button_style(bg_color.darkened(0.10), border_color, bottom_shadow_color, radius, 2)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("pressed", pressed)


func _make_cartoon_button_style(
	bg_color: Color,
	border_color: Color,
	bottom_color: Color,
	radius: int,
	bottom_thickness: int
) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg_color
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = bottom_thickness
	style.border_color = border_color
	style.corner_radius_top_left = radius
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_right = radius
	style.corner_radius_bottom_left = radius
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	style.content_margin_top = 6.0
	style.content_margin_bottom = 6.0
	style.shadow_color = Color(bottom_color.r, bottom_color.g, bottom_color.b, 0.45)
	style.shadow_size = 5
	style.shadow_offset = Vector2(0.0, 2.0)
	return style


func _update_stats_display(stats: Dictionary) -> void:
	if not is_instance_valid(_stats_panel) or not is_instance_valid(_stats_label):
		return

	var parts: Array[String] = []

	if stats.has("date") and stats["date"] != null:
		var date_str: String = String(stats["date"]).strip_edges()
		if not date_str.is_empty():
			parts.append("Date : %s" % date_str)

	if stats.has("buildings") and stats["buildings"] != null:
		var b_count: int = maxi(int(stats["buildings"]), 0)
		var b_word: String = "bâtiment" if b_count <= 1 else "bâtiments"
		parts.append("%d %s" % [b_count, b_word])

	if stats.has("graduates") and stats["graduates"] != null:
		var g_count: int = maxi(int(stats["graduates"]), 0)
		var g_word: String = "diplômé" if g_count <= 1 else "diplômés"
		parts.append("%d %s" % [g_count, g_word])

	if parts.is_empty():
		_stats_panel.visible = false
	else:
		_stats_label.text = "Bilan polaire  •  " + "  •  ".join(parts)
		_stats_panel.visible = true


func _play_pop_in_animation() -> void:
	if not is_instance_valid(_root) or not is_instance_valid(_card):
		return
	if _show_tween and _show_tween.is_valid():
		_show_tween.kill()

	_card.reset_size()
	var est_size: Vector2 = _card.size if _card.size.x > 10.0 else _card.get_combined_minimum_size()
	_card.pivot_offset = est_size * 0.5
	_card.scale = Vector2(0.84, 0.84)
	_card.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_backdrop.modulate = Color(1.0, 1.0, 1.0, 0.0)

	_show_tween = create_tween()
	_show_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_show_tween.set_parallel(true)
	_show_tween.tween_property(_backdrop, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_show_tween.tween_property(_card, "modulate:a", 1.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_show_tween.tween_property(_card, "scale", Vector2.ONE, 0.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_replay_pressed() -> void:
	_play_sfx(_sfx_click)
	replay_requested.emit()


func _on_main_menu_pressed() -> void:
	_play_sfx(_sfx_click)
	main_menu_requested.emit()


func _on_viewport_size_changed() -> void:
	_update_responsive_width()


func _update_responsive_width() -> void:
	if not is_instance_valid(_card):
		return
	var vp: Viewport = get_viewport()
	var vp_width: float = 1152.0
	if vp != null:
		var visible_rect: Rect2 = vp.get_visible_rect()
		if visible_rect.size.x > 100.0:
			vp_width = visible_rect.size.x

	var target_w: float = clampf(vp_width - 48.0, CARD_MIN_WIDTH, CARD_TARGET_WIDTH)
	_card.custom_minimum_size = Vector2(target_w, 0.0)
	if is_instance_valid(_illustration):
		_illustration.custom_minimum_size = Vector2(maxf(target_w - 64.0, 380.0), ILLUSTRATION_HEIGHT)


func _on_card_resized() -> void:
	if is_instance_valid(_card):
		_card.pivot_offset = _card.size * 0.5


func _kill_tweens() -> void:
	if _show_tween and _show_tween.is_valid():
		_show_tween.kill()


# =============================================================================
# Sous-classes visuelles arctiques (100 % natives, zéro shader)
# =============================================================================

class _FrostBackdrop extends Control:
	var _time: float = 0.0
	var _flakes: Array[Dictionary] = []

	func _init() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 20261242
		for _i: int in range(64):
			_flakes.append({
				"u": rng.randf_range(0.01, 0.99),
				"v": rng.randf_range(0.0, 1.0),
				"r": rng.randf_range(1.4, 3.6),
				"speed_v": rng.randf_range(0.025, 0.075),
				"sway": rng.randf_range(0.008, 0.022),
				"phase": rng.randf_range(0.0, TAU),
				"alpha": rng.randf_range(0.28, 0.78)
			})

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_time += delta
		for f: Dictionary in _flakes:
			f["v"] = fmod(float(f["v"]) + float(f["speed_v"]) * delta, 1.04)
		queue_redraw()

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		draw_rect(rect, FrostSummaryOverlay.COLOR_ARCTIC_BG, true)

		var center: Vector2 = size * 0.5
		var glow_r: float = minf(size.x, size.y) * 0.62
		draw_circle(center + Vector2(-90.0, -40.0), glow_r * 0.75, Color(0.36, 0.88, 1.0, 0.08))
		draw_circle(center + Vector2(90.0, 50.0), glow_r * 0.68, Color(0.18, 0.32, 0.68, 0.12))

		for f: Dictionary in _flakes:
			var u: float = float(f["u"]) + sin(_time * 1.4 + float(f["phase"])) * float(f["sway"])
			var pos := Vector2(u * size.x, float(f["v"]) * size.y)
			var a: float = float(f["alpha"])
			draw_circle(pos, float(f["r"]), Color(0.88, 0.97, 1.0, a))


class _FrostCardPanel extends PanelContainer:
	var _upper_tint_style: StyleBoxFlat

	func _init() -> void:
		var panel_style := StyleBoxFlat.new()
		panel_style.bg_color = FrostSummaryOverlay.COLOR_INDIGO_DEEP
		panel_style.border_width_left = 4
		panel_style.border_width_top = 4
		panel_style.border_width_right = 4
		panel_style.border_width_bottom = 8
		panel_style.border_color = FrostSummaryOverlay.COLOR_CYAN_GLACIAL
		panel_style.corner_radius_top_left = 26
		panel_style.corner_radius_top_right = 26
		panel_style.corner_radius_bottom_right = 26
		panel_style.corner_radius_bottom_left = 26
		panel_style.content_margin_left = 26.0
		panel_style.content_margin_right = 26.0
		panel_style.content_margin_top = 16.0
		panel_style.content_margin_bottom = 18.0
		panel_style.shadow_color = Color(0.0, 0.0, 0.0, 0.62)
		panel_style.shadow_size = 24
		panel_style.shadow_offset = Vector2(0.0, 10.0)
		add_theme_stylebox_override("panel", panel_style)

		_upper_tint_style = StyleBoxFlat.new()
		_upper_tint_style.bg_color = Color(0.16, 0.29, 0.52, 0.58)
		_upper_tint_style.corner_radius_top_left = 22
		_upper_tint_style.corner_radius_top_right = 22
		_upper_tint_style.corner_radius_bottom_right = 0
		_upper_tint_style.corner_radius_bottom_left = 0

	func _draw() -> void:
		if size.x <= 12.0 or size.y <= 12.0:
			return
		var inner_w: float = size.x - 8.0
		var band_h: float = size.y * 0.46
		draw_style_box(_upper_tint_style, Rect2(4.0, 4.0, inner_w, band_h))


class _FrostSceneIllustration extends Control:
	var _time: float = 0.0
	var _creep_time: float = 0.0
	var _frame_border_style: StyleBoxFlat
	var _flakes: Array[Dictionary] = []

	func _init() -> void:
		_frame_border_style = StyleBoxFlat.new()
		_frame_border_style.bg_color = Color.TRANSPARENT
		_frame_border_style.border_width_left = 2
		_frame_border_style.border_width_top = 2
		_frame_border_style.border_width_right = 2
		_frame_border_style.border_width_bottom = 2
		_frame_border_style.border_color = Color(0.54, 0.90, 1.0, 0.90)
		_frame_border_style.corner_radius_top_left = 16
		_frame_border_style.corner_radius_top_right = 16
		_frame_border_style.corner_radius_bottom_right = 16
		_frame_border_style.corner_radius_bottom_left = 16

		var rng := RandomNumberGenerator.new()
		rng.seed = 4201986
		for _i: int in range(30):
			_flakes.append({
				"u": rng.randf_range(0.02, 0.98),
				"v": rng.randf_range(0.0, 1.0),
				"r": rng.randf_range(1.1, 2.5),
				"speed_v": rng.randf_range(0.06, 0.16),
				"sway": rng.randf_range(0.006, 0.018),
				"phase": rng.randf_range(0.0, TAU),
				"alpha": rng.randf_range(0.28, 0.72)
			})

	func reset_creep() -> void:
		_creep_time = 0.0

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_time += delta
		_creep_time += delta
		for f: Dictionary in _flakes:
			f["v"] = fmod(float(f["v"]) + float(f["speed_v"]) * delta, 1.05)
		queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w <= 10.0 or h <= 10.0:
			return

		# 1. Dégradé indigo-violet profond (#191632 -> #2F2B58 -> #0D0B1D) + vignette
		draw_rect(Rect2(0.0, 0.0, w, h), Color("#0D0B1D"), true)
		var bands: int = 12
		for b: int in range(bands):
			var t0: float = float(b) / float(bands)
			var y0: float = t0 * h
			var bh: float = h / float(bands) + 1.0
			var col: Color
			if t0 < 0.35:
				col = Color("#191632").lerp(Color("#2F2B58"), t0 / 0.35)
			else:
				col = Color("#2F2B58").lerp(Color("#0D0B1D"), (t0 - 0.35) / 0.65)
			draw_rect(Rect2(0.0, y0, w, bh), col, true)

		# Lueur glacée discrète sur les bords latéraux
		draw_circle(Vector2(w * 0.12, h * 0.45), 95.0, Color(0.36, 0.88, 1.0, 0.08))
		draw_circle(Vector2(w * 0.88, h * 0.45), 95.0, Color(0.36, 0.88, 1.0, 0.08))

		_draw_side_iceberg(Vector2(w * 0.08, h), 54.0, 52.0, 1.0)
		_draw_side_iceberg(Vector2(w * 0.92, h), 54.0, 52.0, -1.0)

		# 2. Portrait procédural du regard perçant (zoom lent inquiétant)
		var creep_t: float = clampf(_creep_time / 9.0, 0.0, 1.0)
		var zoom: float = 1.0 + 0.075 * creep_t
		var head_center := Vector2(w * 0.50, h * 0.49)
		var head_r: float = h * 0.465 * zoom
		_draw_staring_penguin_portrait(head_center, head_r)

		# 3. Flocons de neige dérivant doucement devant le cadre
		for f: Dictionary in _flakes:
			var u: float = float(f["u"]) + sin(_time * 1.5 + float(f["phase"])) * float(f["sway"])
			var fp := Vector2(u * w, float(f["v"]) * h)
			draw_circle(fp, float(f["r"]), Color(0.88, 0.97, 1.0, float(f["alpha"])))

		# 4. Vignette verticale sombre et bordure glacée arrondie
		draw_rect(Rect2(0.0, 0.0, w, 16.0), Color(0.03, 0.02, 0.08, 0.46), true)
		draw_rect(Rect2(0.0, h - 16.0, w, 16.0), Color(0.03, 0.02, 0.08, 0.54), true)
		draw_style_box(_frame_border_style, Rect2(Vector2.ZERO, size))

	func _draw_side_iceberg(base_pos: Vector2, bw: float, bh: float, dir: float) -> void:
		var pts := PackedVector2Array([
			base_pos + Vector2(-bw * 0.5 * dir, 0.0),
			base_pos + Vector2(-bw * 0.2 * dir, -bh * 0.85),
			base_pos + Vector2(bw * 0.15 * dir, -bh * 0.55),
			base_pos + Vector2(bw * 0.5 * dir, 0.0)
		])
		draw_colored_polygon(pts, Color(0.45, 0.84, 0.98, 0.18))
		draw_polyline(pts, Color(0.75, 0.95, 1.0, 0.30), 1.4, true)

	func _draw_staring_penguin_portrait(center: Vector2, r: float) -> void:
		# Silhouette du cou et des épaules en dessous de la tête
		var shoulder_pts := PackedVector2Array([
			center + Vector2(-r * 0.82, r * 1.15),
			center + Vector2(-r * 0.62, r * 0.82),
			center + Vector2(0.0, r * 0.76),
			center + Vector2(r * 0.62, r * 0.82),
			center + Vector2(r * 0.82, r * 1.15)
		])
		draw_colored_polygon(shoulder_pts, Color("#07080D"))
		draw_polyline(
			PackedVector2Array([
				center + Vector2(-r * 0.72, r * 0.98),
				center + Vector2(-r * 0.52, r * 0.84),
				center + Vector2(r * 0.52, r * 0.84),
				center + Vector2(r * 0.72, r * 0.98)
			]),
			Color(0.24, 0.33, 0.44, 0.45),
			2.0,
			true
		)

		# Tête ronde dodue noir mat (légèrement plus large aux joues)
		var head_pts := _build_plump_head_poly(center, r)
		draw_colored_polygon(head_pts, Color("#05060A"))

		# Couches douces bleu-ardoise sur le bas des joues & le menton
		_draw_soft_ellipse(center + Vector2(0.0, r * 0.38), r * 0.90, r * 0.50, Color(0.22, 0.29, 0.37, 0.50))
		_draw_soft_ellipse(center + Vector2(0.0, r * 0.46), r * 0.76, r * 0.40, Color(0.29, 0.37, 0.46, 0.55))
		_draw_soft_ellipse(center + Vector2(0.0, r * 0.52), r * 0.58, r * 0.30, Color(0.25, 0.33, 0.42, 0.42))
		_draw_soft_ellipse(center + Vector2(-r * 0.66, r * 0.34), r * 0.26, r * 0.28, Color(0.29, 0.37, 0.46, 0.42))
		_draw_soft_ellipse(center + Vector2(r * 0.66, r * 0.34), r * 0.26, r * 0.28, Color(0.29, 0.37, 0.46, 0.42))

		# Ombre haute pour garder le front et la zone des yeux bien noirs
		_draw_soft_ellipse(center + Vector2(0.0, -r * 0.26), r * 0.96, r * 0.56, Color(0.02, 0.02, 0.04, 0.92))

		# Halo d'ombre sous le bec
		_draw_soft_ellipse(center + Vector2(0.0, r * 0.36), r * 0.40, r * 0.14, Color(0.03, 0.04, 0.07, 0.65))

		# Grands yeux écartés au regard fixe
		var eye_glint_pulse: float = 0.85 + 0.15 * sin(_time * 2.6)
		for side: float in [-1.0, 1.0]:
			var ep: Vector2 = center + Vector2(side * r * 0.49, -r * 0.15)
			var drift_x: float = sin(_time * 1.9 + side) * (r * 0.004)
			var drift_y: float = cos(_time * 2.3) * (r * 0.004)
			# Anneau gris-blanc épais
			_draw_soft_ellipse(ep, r * 0.20, r * 0.215, Color("#CBD0DC"))
			# Pupille noire brillante
			var pupil_c: Vector2 = ep + Vector2(drift_x, drift_y)
			_draw_soft_ellipse(pupil_c, r * 0.135, r * 0.148, Color("#040508"))
			# Reflet gris sombre en haut de la pupille
			_draw_soft_ellipse(pupil_c + Vector2(0.0, -r * 0.068), r * 0.068, r * 0.044, Color(0.24, 0.27, 0.34, 0.65))
			# Point rouge sang minuscule au centre de la pupille
			draw_circle(pupil_c, r * 0.040, Color(0.84, 0.12, 0.18, 0.26 * eye_glint_pulse))
			draw_circle(pupil_c, r * 0.022, Color("#D62432"))
			# Reflet vertical blanc épais en bas de chaque œil
			var streak_c: Vector2 = ep + Vector2(-r * 0.032, r * 0.105)
			_draw_tilt_capsule(streak_c, r * 0.030, r * 0.070, 0.16, Color(1.0, 1.0, 1.0, 0.96 * eye_glint_pulse))

		# Bec large, plat et fermé (brun-rouge mat + lèvre inférieure corail pâle)
		_draw_somber_beak(center, r)

	func _build_plump_head_poly(center: Vector2, r: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		var segs: int = 44
		for i: int in range(segs):
			var ang: float = float(i) * (TAU / float(segs))
			var sx: float = cos(ang)
			var sy: float = sin(ang)
			# Joues légèrement plus larges en bas, crâne arrondi en haut
			var cheek_bulge: float = 1.0 + maxf(sy, 0.0) * 0.07 - maxf(-sy, 0.0) * 0.03
			var px: float = center.x + sx * r * 1.01 * cheek_bulge
			var py: float = center.y + sy * r * 0.90
			pts.append(Vector2(px, py))
		return pts

	func _draw_soft_ellipse(center: Vector2, rx: float, ry: float, col: Color) -> void:
		var pts := PackedVector2Array()
		var segs: int = 28
		for i: int in range(segs):
			var ang: float = float(i) * (TAU / float(segs))
			pts.append(center + Vector2(cos(ang) * rx, sin(ang) * ry))
		draw_colored_polygon(pts, col)

	func _draw_tilt_capsule(center: Vector2, rx: float, ry: float, rot: float, col: Color) -> void:
		var pts := PackedVector2Array()
		var segs: int = 16
		var cr: float = cos(rot)
		var sr: float = sin(rot)
		for i: int in range(segs):
			var ang: float = float(i) * (TAU / float(segs))
			var lx: float = cos(ang) * rx
			var ly: float = sin(ang) * ry
			pts.append(center + Vector2(lx * cr - ly * sr, lx * sr + ly * cr))
		draw_colored_polygon(pts, col)

	func _draw_somber_beak(center: Vector2, r: float) -> void:
		# Dôme supérieur brun-rouge (#8D544A)
		var upper := PackedVector2Array([
			center + Vector2(-r * 0.43, r * 0.25),
			center + Vector2(-r * 0.36, r * 0.09),
			center + Vector2(-r * 0.19, -r * 0.02),
			center + Vector2(0.0, -r * 0.05),
			center + Vector2(r * 0.19, -r * 0.02),
			center + Vector2(r * 0.36, r * 0.09),
			center + Vector2(r * 0.41, r * 0.24),
			center + Vector2(r * 0.34, r * 0.29),
			center + Vector2(0.0, r * 0.27),
			center + Vector2(-r * 0.34, r * 0.29)
		])
		draw_colored_polygon(upper, Color("#8D544A"))

		# Ombrage doux sur les côtés du bec
		_draw_soft_ellipse(center + Vector2(-r * 0.28, r * 0.16), r * 0.11, r * 0.10, Color(0.36, 0.20, 0.17, 0.42))
		_draw_soft_ellipse(center + Vector2(r * 0.26, r * 0.16), r * 0.11, r * 0.10, Color(0.36, 0.20, 0.17, 0.42))

		# Reflet central doux sur le pont du bec (#A86D62)
		var sheen := PackedVector2Array([
			center + Vector2(-r * 0.11, r * 0.24),
			center + Vector2(-r * 0.08, -r * 0.02),
			center + Vector2(r * 0.05, -r * 0.03),
			center + Vector2(r * 0.08, r * 0.24)
		])
		draw_colored_polygon(sheen, Color("#A86D62"))

		# Lèvre inférieure large corail pâle (#DF857C)
		var lip := PackedVector2Array([
			center + Vector2(-r * 0.43, r * 0.25),
			center + Vector2(-r * 0.20, r * 0.27),
			center + Vector2(0.0, r * 0.26),
			center + Vector2(r * 0.20, r * 0.27),
			center + Vector2(r * 0.41, r * 0.24),
			center + Vector2(r * 0.38, r * 0.32),
			center + Vector2(r * 0.18, r * 0.35),
			center + Vector2(-r * 0.18, r * 0.35),
			center + Vector2(-r * 0.39, r * 0.32)
		])
		draw_colored_polygon(lip, Color("#DF857C"))
		draw_polyline(
			PackedVector2Array([
				center + Vector2(-r * 0.38, r * 0.32),
				center + Vector2(-r * 0.18, r * 0.35),
				center + Vector2(r * 0.18, r * 0.35),
				center + Vector2(r * 0.37, r * 0.32)
			]),
			Color("#EE9C93"),
			1.6,
			true
		)


class _FrostFeatureIcon extends Control:
	var _kind: String = "floe"

	func _init(kind: String = "floe") -> void:
		_kind = kind

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		if _kind == "floe":
			# Iceberg & flocon de banquise
			var berg := PackedVector2Array([
				c + Vector2(-12.0, 8.0),
				c + Vector2(-5.0, -9.0),
				c + Vector2(2.0, -4.0),
				c + Vector2(7.0, -11.0),
				c + Vector2(12.0, 8.0)
			])
			draw_colored_polygon(berg, Color("#8CE8FF"))
			draw_polyline(berg, FrostSummaryOverlay.COLOR_ICE_WHITE, 1.5, true)
			draw_line(c + Vector2(-13.0, 9.0), c + Vector2(13.0, 9.0), FrostSummaryOverlay.COLOR_CYAN_GLACIAL, 2.2, true)
		elif _kind == "colony":
			# Mini tête de pingouin mignonne
			draw_circle(c, 10.5, Color("#141B29"))
			draw_circle(c + Vector2(0.0, 3.0), 7.5, Color("#EDF6FC"))
			draw_circle(c + Vector2(-3.8, -2.5), 2.2, Color.WHITE)
			draw_circle(c + Vector2(3.8, -2.5), 2.2, Color.WHITE)
			draw_circle(c + Vector2(-3.8, -2.5), 1.1, Color("#0A0D16"))
			draw_circle(c + Vector2(3.8, -2.5), 1.1, Color("#0A0D16"))
			var beak := PackedVector2Array([
				c + Vector2(-4.0, 1.0),
				c + Vector2(4.0, 1.0),
				c + Vector2(0.0, 5.2)
			])
			draw_colored_polygon(beak, FrostSummaryOverlay.COLOR_BEAK_ORANGE)
		else:
			# Œil perçant grand ouvert avec pupille rouge
			draw_circle(c, 11.0, Color(0.90, 0.22, 0.27, 0.18))
			draw_circle(c, 9.2, FrostSummaryOverlay.COLOR_ICE_WHITE)
			draw_arc(c, 9.2, 0.0, TAU, 24, Color("#141B29"), 1.8, true)
			draw_circle(c, 5.4, Color("#0B101D"))
			draw_circle(c, 1.8, FrostSummaryOverlay.COLOR_STARE_CRIMSON)
			draw_circle(c + Vector2(-2.2, -2.4), 1.6, Color.WHITE)


class _SnowfallOverlay extends Control:
	var _flakes: Array[Dictionary] = []

	func _init() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 8842099
		for _i: int in range(28):
			_flakes.append({
				"u": rng.randf_range(0.02, 0.98),
				"v": rng.randf_range(0.0, 1.0),
				"r": rng.randf_range(1.6, 3.2),
				"speed_v": rng.randf_range(0.04, 0.10),
				"sway": rng.randf_range(0.006, 0.018),
				"phase": rng.randf_range(0.0, TAU),
				"alpha": rng.randf_range(0.35, 0.72)
			})

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		for f: Dictionary in _flakes:
			f["v"] = fmod(float(f["v"]) + float(f["speed_v"]) * delta, 1.03)
			f["phase"] = float(f["phase"]) + delta * 1.8
		queue_redraw()

	func _draw() -> void:
		for f: Dictionary in _flakes:
			var u: float = float(f["u"]) + sin(float(f["phase"])) * float(f["sway"])
			var pos := Vector2(u * size.x, float(f["v"]) * size.y)
			draw_circle(pos, float(f["r"]), Color(0.92, 0.98, 1.0, float(f["alpha"])))
