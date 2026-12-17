class_name UtopiaSummaryOverlay
extends CanvasLayer

signal replay_requested
signal main_menu_requested

const FONT_BALOO_PATH := "res://Fonts/Baloo2-VariableFont_wght.ttf"
const FONT_FREDOKA_PATH := "res://Fonts/Fredoka-VariableFont_wdth,wght.ttf"
const SFX_OPEN_PATH := "res://Assets/SFX/open_menu.mp3"
const SFX_CLICK_PATH := "res://Assets/SFX/object_select.mp3"

# Palette UniverCity — ciel ensoleillé, forêt émeraude, crème doré et accents Gundam
const COLOR_BACKDROP_BG := Color(0.05, 0.12, 0.15, 0.80)
const COLOR_FOREST_DARK := Color("#1C3D23")
const COLOR_FOREST_MID := Color("#2E6A3A")
const COLOR_FOREST_LIGHT := Color("#3B7F48")
const COLOR_FOREST_OUTLINE := Color("#102615")
const COLOR_CREAM_GOLD := Color("#FFEAA2")
const COLOR_GOLD := Color("#FFD152")
const COLOR_ORANGE := Color("#FCA31A")
const COLOR_ORANGE_DARK := Color("#B86606")
const COLOR_WHITE_WARM := Color("#FFFBF0")
const COLOR_MINT_SOFT := Color("#D6EED9")

const COLOR_GUNDAM_WHITE := Color("#F7F9FC")
const COLOR_GUNDAM_SHADE := Color("#CDD9E8")
const COLOR_GUNDAM_OUTLINE := Color("#1B2838")
const COLOR_GUNDAM_BLUE := Color("#1D5FD6")
const COLOR_GUNDAM_BLUE_DARK := Color("#1446A8")
const COLOR_GUNDAM_CRIMSON := Color("#D92B2B")
const COLOR_GUNDAM_CRIMSON_DARK := Color("#A81D1D")
const COLOR_EMERALD_GLOW := Color("#45F096")
const COLOR_CYAN_BEAM := Color("#5CE6FF")

const CARD_TARGET_WIDTH := 700.0
const CARD_MIN_WIDTH := 480.0
const ILLUSTRATION_HEIGHT := 160.0

var _ui_built: bool = false
var _pending_show_anim: bool = false

var _font_title: Font
var _font_bold: Font
var _font_body: Font
var _font_body_bold: Font

var _root: Control
var _backdrop: _UtopiaBackdrop
var _center: CenterContainer
var _card: _UtopiaCardPanel
var _illustration: _UtopiaSceneIllustration
var _stats_panel: PanelContainer
var _stats_label: Label
var _replay_button: Button
var _main_menu_button: Button
var _confetti: _UtopiaConfettiOverlay

var _sfx_open: AudioStreamPlayer
var _sfx_click: AudioStreamPlayer

var _show_tween: Tween
var _confetti_tween: Tween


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
		_trigger_celebration_confetti()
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

	if _confetti:
		_confetti.clear_particles()

	visible = true

	if is_inside_tree():
		_play_pop_in_animation()
		_trigger_celebration_confetti()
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
	if _confetti:
		_confetti.clear_particles()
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
	_root.name = "UtopiaSummaryRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	_backdrop = _UtopiaBackdrop.new()
	_backdrop.name = "UtopiaBackdrop"
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_backdrop)

	_center = CenterContainer.new()
	_center.name = "CenterContainer"
	_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_center.mouse_filter = Control.MOUSE_FILTER_PASS
	_root.add_child(_center)

	_card = _UtopiaCardPanel.new()
	_card.name = "UtopiaCard"
	_card.custom_minimum_size = Vector2(CARD_TARGET_WIDTH, 0.0)
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_card.resized.connect(_on_card_resized)
	_center.add_child(_card)

	var vbox := VBoxContainer.new()
	vbox.name = "CardVBox"
	vbox.add_theme_constant_override("separation", 10)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_card.add_child(vbox)

	# 1. Ruban / Badge doré
	vbox.add_child(_build_ribbon_badge())

	# 2. Bannière vectorielle procédurale (Île utopique + Héros Gundam + Escadron)
	_illustration = _UtopiaSceneIllustration.new()
	_illustration.name = "UtopiaIllustration"
	_illustration.custom_minimum_size = Vector2(636.0, ILLUSTRATION_HEIGHT)
	_illustration.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_illustration.clip_contents = true
	vbox.add_child(_illustration)

	# 3. Titre principal & accroche célébratoire
	var title_box := VBoxContainer.new()
	title_box.add_theme_constant_override("separation", 3)
	vbox.add_child(title_box)

	var title_label := Label.new()
	title_label.name = "TitleLabel"
	title_label.text = "UNIVERCITY : ÂGE D'OR !"
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_label.add_theme_font_override("font", _font_title)
	title_label.add_theme_font_size_override("font_size", 31)
	title_label.add_theme_color_override("font_color", COLOR_WHITE_WARM)
	title_label.add_theme_color_override("font_outline_color", COLOR_FOREST_OUTLINE)
	title_label.add_theme_constant_override("outline_size", 8)
	title_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.40))
	title_label.add_theme_constant_override("shadow_offset_x", 0)
	title_label.add_theme_constant_override("shadow_offset_y", 3)
	title_box.add_child(title_label)

	var tagline_label := Label.new()
	tagline_label.name = "TaglineLabel"
	tagline_label.text = "L'île prospère dans une harmonie parfaite... protégée par ses Gundams !"
	tagline_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tagline_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tagline_label.add_theme_font_override("font", _font_body_bold)
	tagline_label.add_theme_font_size_override("font_size", 15)
	tagline_label.add_theme_color_override("font_color", COLOR_CREAM_GOLD)
	title_box.add_child(tagline_label)

	# 4. Trois cartes compactes des piliers de l'utopie
	vbox.add_child(_build_features_row())

	# 5. Barre pilule du bilan utopique
	vbox.add_child(_build_stats_bar())

	# 6. Boutons d'action fonctionnels (Rejouer / Menu principal)
	vbox.add_child(_build_action_buttons_row())

	# Calque de confettis dorés / émeraude / cyan par-dessus la carte
	_confetti = _UtopiaConfettiOverlay.new()
	_confetti.name = "ConfettiOverlay"
	_confetti.set_anchors_preset(Control.PRESET_FULL_RECT)
	_confetti.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_confetti)


func _build_ribbon_badge() -> Control:
	var badge := PanelContainer.new()
	badge.name = "UtopiaRibbonBadge"
	badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

	var badge_style := StyleBoxFlat.new()
	badge_style.bg_color = COLOR_GOLD
	badge_style.border_width_left = 2
	badge_style.border_width_top = 2
	badge_style.border_width_right = 2
	badge_style.border_width_bottom = 3
	badge_style.border_color = COLOR_ORANGE
	badge_style.corner_radius_top_left = 14
	badge_style.corner_radius_top_right = 14
	badge_style.corner_radius_bottom_right = 14
	badge_style.corner_radius_bottom_left = 14
	badge_style.content_margin_left = 18.0
	badge_style.content_margin_right = 18.0
	badge_style.content_margin_top = 3.0
	badge_style.content_margin_bottom = 3.0
	badge_style.shadow_color = Color(0.0, 0.0, 0.0, 0.24)
	badge_style.shadow_size = 4
	badge_style.shadow_offset = Vector2(0.0, 2.0)
	badge.add_theme_stylebox_override("panel", badge_style)

	var label := Label.new()
	label.text = "FIN SECRÈTE • UTOPIE PARFAITE"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", _font_bold)
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", COLOR_FOREST_DARK)
	badge.add_child(label)

	return badge


func _build_features_row() -> Control:
	var hbox := HBoxContainer.new()
	hbox.name = "FeaturesRow"
	hbox.add_theme_constant_override("separation", 10)
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER

	var features: Array[Dictionary] = [
		{
			"kind": "eco",
			"title": "Éco-Cité Parfaite",
			"subtitle": "100% propre & prospère",
			"accent": COLOR_EMERALD_GLOW
		},
		{
			"kind": "gundam",
			"title": "Escadron Gundam",
			"subtitle": "gardiens de l'utopie",
			"accent": COLOR_GUNDAM_BLUE
		},
		{
			"kind": "harmony",
			"title": "Bonheur Absolu",
			"subtitle": "zéro crise, zéro pénurie",
			"accent": COLOR_GOLD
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
	style.bg_color = Color(0.08, 0.21, 0.12, 0.92)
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

	var icon := _UtopiaFeatureIcon.new(icon_kind)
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
	lbl_title.add_theme_color_override("font_color", COLOR_CREAM_GOLD)
	text_col.add_child(lbl_title)

	var lbl_sub := Label.new()
	lbl_sub.text = subtitle_text
	lbl_sub.add_theme_font_override("font", _font_body)
	lbl_sub.add_theme_font_size_override("font_size", 12)
	lbl_sub.add_theme_color_override("font_color", COLOR_MINT_SOFT)
	text_col.add_child(lbl_sub)

	return card


func _build_stats_bar() -> Control:
	_stats_panel = PanelContainer.new()
	_stats_panel.name = "RunStatsPanel"
	_stats_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.19, 0.11, 0.90)
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = Color(0.38, 0.72, 0.45, 0.78)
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
	_stats_label.add_theme_color_override("font_color", COLOR_MINT_SOFT)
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
		COLOR_FOREST_MID,
		COLOR_GOLD,
		COLOR_FOREST_OUTLINE,
		COLOR_WHITE_WARM,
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
		COLOR_CREAM_GOLD,
		COLOR_ORANGE,
		COLOR_ORANGE_DARK,
		COLOR_FOREST_DARK,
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
		_stats_label.text = "Bilan utopique  •  " + "  •  ".join(parts)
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


func _trigger_celebration_confetti() -> void:
	if not is_instance_valid(_confetti):
		return
	var vp_size := Vector2(1152.0, 648.0)
	var vp: Viewport = get_viewport()
	if vp != null:
		var vis_rect: Rect2 = vp.get_visible_rect()
		if vis_rect.size.x > 100.0 and vis_rect.size.y > 100.0:
			vp_size = vis_rect.size

	var center := vp_size * 0.5
	_confetti.burst(Vector2(center.x - 160.0, center.y - 60.0), 34)
	_confetti.burst(Vector2(center.x + 160.0, center.y - 60.0), 34)

	if _confetti_tween and _confetti_tween.is_valid():
		_confetti_tween.kill()
	_confetti_tween = create_tween()
	_confetti_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_confetti_tween.tween_interval(0.22)
	_confetti_tween.tween_callback(func() -> void:
		if is_instance_valid(_confetti) and visible:
			_confetti.burst(Vector2(center.x, center.y - 120.0), 42)
	)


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
	if _confetti_tween and _confetti_tween.is_valid():
		_confetti_tween.kill()


# =============================================================================
# Sous-classes visuelles procédurales (100 % vecteurs natifs, zéro shader)
# =============================================================================

class _UtopiaBackdrop extends Control:
	var _time: float = 0.0
	var _sparkles: Array[Dictionary] = []

	func _init() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 7701988
		var palette: Array[Color] = [
			Color("#FFFBF0"),
			Color("#FFEAA2"),
			Color("#FFD152"),
			Color("#45F096"),
			Color("#5CE6FF")
		]
		for _i: int in range(68):
			_sparkles.append({
				"u": rng.randf_range(0.015, 0.985),
				"v": rng.randf_range(0.02, 0.98),
				"radius": rng.randf_range(1.2, 2.8),
				"speed": rng.randf_range(1.5, 3.9),
				"phase": rng.randf_range(0.0, TAU),
				"sparkle": rng.randf() < 0.32,
				"color": palette[rng.randi() % palette.size()]
			})

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_time += delta
		queue_redraw()

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		draw_rect(rect, UtopiaSummaryOverlay.COLOR_BACKDROP_BG, true)

		var center: Vector2 = size * 0.5
		var glow_r: float = minf(size.x, size.y) * 0.62
		draw_circle(center + Vector2(-80.0, -50.0), glow_r * 0.78, Color(1.0, 0.84, 0.34, 0.09))
		draw_circle(center + Vector2(90.0, 40.0), glow_r * 0.72, Color(0.27, 0.94, 0.59, 0.07))
		draw_circle(center, glow_r * 0.52, Color(0.36, 0.90, 1.0, 0.05))

		# Rayons solaires doux derrière la carte
		var ray_count: int = 12
		var ray_len: float = maxf(size.x, size.y) * 0.68
		for i: int in range(ray_count):
			var base_ang: float = float(i) * (TAU / float(ray_count)) + _time * 0.06
			var half_spread: float = 0.055
			var ray_pts := PackedVector2Array([
				center,
				center + Vector2(cos(base_ang - half_spread), sin(base_ang - half_spread)) * ray_len,
				center + Vector2(cos(base_ang + half_spread), sin(base_ang + half_spread)) * ray_len
			])
			var pulse_a: float = 0.025 + 0.015 * sin(_time * 1.4 + float(i))
			draw_colored_polygon(ray_pts, Color(1.0, 0.92, 0.62, pulse_a))

		# Paillettes et étoiles scintillantes
		for s: Dictionary in _sparkles:
			var pos := Vector2(float(s["u"]) * size.x, float(s["v"]) * size.y)
			var tw: float = 0.35 + 0.65 * (0.5 + 0.5 * sin(_time * float(s["speed"]) + float(s["phase"])))
			var base_col: Color = s["color"] as Color
			var col := Color(base_col.r, base_col.g, base_col.b, tw * 0.90)
			var r: float = float(s["radius"]) * (0.85 + 0.25 * tw)
			if bool(s["sparkle"]):
				var arm: float = r * 2.5
				draw_line(pos - Vector2(arm, 0.0), pos + Vector2(arm, 0.0), col, 1.3, true)
				draw_line(pos - Vector2(0.0, arm), pos + Vector2(0.0, arm), col, 1.3, true)
				draw_circle(pos, r * 0.65, col)
			else:
				draw_circle(pos, r, col)


class _UtopiaCardPanel extends PanelContainer:
	var _upper_tint_style: StyleBoxFlat

	func _init() -> void:
		var panel_style := StyleBoxFlat.new()
		panel_style.bg_color = UtopiaSummaryOverlay.COLOR_FOREST_DARK
		panel_style.border_width_left = 4
		panel_style.border_width_top = 4
		panel_style.border_width_right = 4
		panel_style.border_width_bottom = 8
		panel_style.border_color = UtopiaSummaryOverlay.COLOR_GOLD
		panel_style.corner_radius_top_left = 26
		panel_style.corner_radius_top_right = 26
		panel_style.corner_radius_bottom_right = 26
		panel_style.corner_radius_bottom_left = 26
		panel_style.content_margin_left = 26.0
		panel_style.content_margin_right = 26.0
		panel_style.content_margin_top = 16.0
		panel_style.content_margin_bottom = 18.0
		panel_style.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
		panel_style.shadow_size = 24
		panel_style.shadow_offset = Vector2(0.0, 10.0)
		add_theme_stylebox_override("panel", panel_style)

		_upper_tint_style = StyleBoxFlat.new()
		_upper_tint_style.bg_color = Color(0.24, 0.52, 0.30, 0.56)
		_upper_tint_style.corner_radius_top_left = 22
		_upper_tint_style.corner_radius_top_right = 22
		_upper_tint_style.corner_radius_bottom_right = 0
		_upper_tint_style.corner_radius_bottom_left = 0

	func _draw() -> void:
		if size.x <= 12.0 or size.y <= 12.0:
			return
		var inner_w: float = size.x - 8.0
		var band_h: float = size.y * 0.48
		draw_style_box(_upper_tint_style, Rect2(4.0, 4.0, inner_w, band_h))


class _UtopiaSceneIllustration extends Control:
	var _time: float = 0.0
	var _frame_border_style: StyleBoxFlat
	var _sky_sparkles: Array[Dictionary] = []

	func _init() -> void:
		_frame_border_style = StyleBoxFlat.new()
		_frame_border_style.bg_color = Color.TRANSPARENT
		_frame_border_style.border_width_left = 2
		_frame_border_style.border_width_top = 2
		_frame_border_style.border_width_right = 2
		_frame_border_style.border_width_bottom = 2
		_frame_border_style.border_color = Color(1.0, 0.84, 0.35, 0.85)
		_frame_border_style.corner_radius_top_left = 16
		_frame_border_style.corner_radius_top_right = 16
		_frame_border_style.corner_radius_bottom_right = 16
		_frame_border_style.corner_radius_bottom_left = 16

		var rng := RandomNumberGenerator.new()
		rng.seed = 19790407
		for _i: int in range(22):
			_sky_sparkles.append({
				"u": rng.randf_range(0.04, 0.96),
				"v": rng.randf_range(0.07, 0.56),
				"r": rng.randf_range(1.2, 2.4),
				"phase": rng.randf_range(0.0, TAU),
				"speed": rng.randf_range(2.0, 4.4)
			})

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_time += delta
		queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w <= 10.0 or h <= 10.0:
			return

		# 1. Ciel ensoleillé chaud bleu-doré en bandes vectorielles douces
		draw_rect(Rect2(0.0, 0.0, w, h), Color("#3898DA"), true)
		draw_rect(Rect2(0.0, h * 0.24, w, h * 0.76), Color("#5ABDF0"), true)
		draw_rect(Rect2(0.0, h * 0.50, w, h * 0.50), Color("#9CE0F7"), true)
		draw_rect(Rect2(0.0, h * 0.65, w, h * 0.35), Color("#FFE59C"), true)

		# 2. Soleil radieux & rayons animés derrière le Héros Gundam
		var sun_center := Vector2(w * 0.50, h * 0.55)
		draw_circle(sun_center, 92.0, Color(1.0, 0.91, 0.58, 0.26))
		draw_circle(sun_center, 62.0, Color(1.0, 0.94, 0.70, 0.34))
		var beam_count: int = 10
		for i: int in range(beam_count):
			var ang: float = float(i) * (TAU / float(beam_count)) + _time * 0.14
			var b_pts := PackedVector2Array([
				sun_center,
				sun_center + Vector2(cos(ang - 0.07), sin(ang - 0.07)) * 180.0,
				sun_center + Vector2(cos(ang + 0.07), sin(ang + 0.07)) * 180.0
			])
			draw_colored_polygon(b_pts, Color(1.0, 0.97, 0.80, 0.18))

		# 3. Petites étoiles / éclats scintillants dans le ciel
		for s: Dictionary in _sky_sparkles:
			var sp := Vector2(float(s["u"]) * w, float(s["v"]) * h)
			var tw: float = 0.25 + 0.75 * (0.5 + 0.5 * sin(_time * float(s["speed"]) + float(s["phase"])))
			var sr: float = float(s["r"]) * (0.8 + 0.35 * tw)
			draw_line(sp - Vector2(sr * 1.9, 0.0), sp + Vector2(sr * 1.9, 0.0), Color(1.0, 0.98, 0.86, tw * 0.85), 1.2, true)
			draw_line(sp - Vector2(0.0, sr * 1.9), sp + Vector2(0.0, sr * 1.9), Color(1.0, 0.98, 0.86, tw * 0.85), 1.2, true)
			draw_circle(sp, sr * 0.5, Color(1.0, 1.0, 0.94, tw))

		# 4. Nuages cartoon doux (placés à l'écart des ailiers)
		var cloud_drift: float = sin(_time * 0.55) * 5.0
		_draw_cloud(Vector2(w * 0.09 + cloud_drift, h * 0.16), 0.78)
		_draw_cloud(Vector2(w * 0.91 - cloud_drift, h * 0.15), 0.76)

		# 5. Deux Gundams ailiers en vol avec traînées de condensation
		var left_wing_pos := Vector2(w * 0.18, h * 0.30 + sin(_time * 2.5) * 2.5)
		_draw_contrail(left_wing_pos + Vector2(-12.0, 5.0), Vector2(w * 0.01, h * 0.44), -1.0)
		_draw_wingman_gundam(left_wing_pos, 0.42, -0.18)

		var right_wing_pos := Vector2(w * 0.82, h * 0.28 + sin(_time * 2.5 + 1.2) * 2.5)
		_draw_contrail(right_wing_pos + Vector2(12.0, 5.0), Vector2(w * 0.99, h * 0.42), 1.0)
		_draw_wingman_gundam(right_wing_pos, 0.42, 0.18)

		# 6. Océan turquoise & île utopique verdoyante
		_draw_utopian_island(w, h)

		# 7. Héros Gundam au centre !
		var hero_hover: float = sin(_time * 2.3) * 3.0
		var hero_pos := Vector2(w * 0.50, h * 0.56 + hero_hover)
		_draw_hero_gundam(hero_pos, 0.96)

		# 8. Étoiles UniverCity discrètes en haut à gauche / droite
		_draw_sparkle_star(Vector2(w * 0.33, h * 0.16), 5.5, UtopiaSummaryOverlay.COLOR_GOLD)
		_draw_sparkle_star(Vector2(w * 0.67, h * 0.15), 5.0, UtopiaSummaryOverlay.COLOR_GOLD)

		# 9. Bordure arrondie dorée par-dessus le diorama
		draw_style_box(_frame_border_style, Rect2(Vector2.ZERO, size))

	func _draw_cloud(pos: Vector2, s: float) -> void:
		var col := Color(1.0, 0.99, 0.95, 0.86)
		draw_circle(pos + Vector2(-15.0 * s, 2.0 * s), 9.0 * s, col)
		draw_circle(pos + Vector2(-2.0 * s, -4.0 * s), 12.0 * s, col)
		draw_circle(pos + Vector2(13.0 * s, 1.0 * s), 9.5 * s, col)
		draw_rect(Rect2(pos.x - 16.0 * s, pos.y + 1.0 * s, 30.0 * s, 10.0 * s), col, true)

	func _draw_contrail(start: Vector2, end: Vector2, side_dir: float) -> void:
		var ctrl := Vector2((start.x + end.x) * 0.5, start.y + 10.0)
		var steps: int = 12
		for i: int in range(steps):
			var t0: float = float(i) / float(steps)
			var t1: float = float(i + 1) / float(steps)
			var p0: Vector2 = _quad_bezier(start, ctrl, end, t0)
			var p1: Vector2 = _quad_bezier(start, ctrl, end, t1)
			var alpha: float = (1.0 - t0) * 0.68
			var thick: float = lerpf(3.2, 1.0, t0)
			draw_line(p0, p1, Color(0.88, 0.98, 1.0, alpha), thick, true)
		var sparkle_p: Vector2 = start + Vector2(side_dir * 4.0, 2.0)
		draw_circle(sparkle_p, 2.5, Color(0.36, 0.90, 1.0, 0.75))

	func _quad_bezier(p0: Vector2, p1: Vector2, p2: Vector2, t: float) -> Vector2:
		var inv: float = 1.0 - t
		return inv * inv * p0 + 2.0 * inv * t * p1 + t * t * p2

	func _draw_utopian_island(w: float, h: float) -> void:
		# Océan turquoise
		draw_rect(Rect2(0.0, h * 0.79, w, h * 0.21), Color("#25A4CC"), true)
		draw_rect(Rect2(0.0, h * 0.87, w, h * 0.13), Color("#1A86AC"), true)

		# Reflets d'écume turquoise claire
		for i: int in range(6):
			var wx: float = w * (0.08 + float(i) * 0.17) + sin(_time * 1.6 + float(i)) * 4.0
			draw_line(Vector2(wx, h * 0.91), Vector2(wx + 24.0, h * 0.91), Color(0.75, 0.96, 1.0, 0.48), 2.0, true)

		# Base de l'île (sable doré doux + masse émeraude)
		var shore_pts := PackedVector2Array([
			Vector2(w * 0.08, h * 0.86),
			Vector2(w * 0.20, h * 0.77),
			Vector2(w * 0.38, h * 0.73),
			Vector2(w * 0.50, h * 0.71),
			Vector2(w * 0.64, h * 0.73),
			Vector2(w * 0.81, h * 0.77),
			Vector2(w * 0.92, h * 0.86)
		])
		draw_colored_polygon(shore_pts, Color("#E8C97A"))

		var island_pts := PackedVector2Array([
			Vector2(w * 0.10, h * 0.84),
			Vector2(w * 0.19, h * 0.72),
			Vector2(w * 0.33, h * 0.67),
			Vector2(w * 0.50, h * 0.64),
			Vector2(w * 0.67, h * 0.67),
			Vector2(w * 0.81, h * 0.72),
			Vector2(w * 0.90, h * 0.84)
		])
		draw_colored_polygon(island_pts, Color("#35964B"))

		# Colline ensoleillée supérieure
		var crest_pts := PackedVector2Array([
			Vector2(w * 0.16, h * 0.77),
			Vector2(w * 0.28, h * 0.69),
			Vector2(w * 0.44, h * 0.66),
			Vector2(w * 0.56, h * 0.66),
			Vector2(w * 0.72, h * 0.69),
			Vector2(w * 0.84, h * 0.77),
			Vector2(w * 0.68, h * 0.79),
			Vector2(w * 0.32, h * 0.79)
		])
		draw_colored_polygon(crest_pts, Color("#56C463"))
		draw_polyline(island_pts, Color("#184E27"), 2.0, true)

		# Éoliennes propres (gauche & droite)
		_draw_wind_turbine(Vector2(w * 0.17, h * 0.75), 30.0, 0.0)
		_draw_wind_turbine(Vector2(w * 0.83, h * 0.75), 28.0, 1.3)

		# Éco-tours lumineuses
		_draw_eco_tower(Vector2(w * 0.26, h * 0.73), 20.0, 34.0)
		_draw_eco_tower(Vector2(w * 0.73, h * 0.73), 18.0, 30.0)

		# Dômes solaires géodésiques
		_draw_solar_dome(Vector2(w * 0.36, h * 0.72), 18.0)
		_draw_solar_dome(Vector2(w * 0.64, h * 0.72), 17.0)

		# Petits arbres ronds UniverCity
		_draw_eco_tree(Vector2(w * 0.21, h * 0.79), 6.0)
		_draw_eco_tree(Vector2(w * 0.31, h * 0.78), 5.5)
		_draw_eco_tree(Vector2(w * 0.43, h * 0.76), 5.5)
		_draw_eco_tree(Vector2(w * 0.57, h * 0.76), 5.5)
		_draw_eco_tree(Vector2(w * 0.69, h * 0.78), 5.5)
		_draw_eco_tree(Vector2(w * 0.79, h * 0.79), 6.0)

	func _draw_wind_turbine(base_pos: Vector2, mast_h: float, phase: float) -> void:
		var top: Vector2 = base_pos + Vector2(0.0, -mast_h)
		draw_line(base_pos, top, Color("#F2F7FA"), 2.4, true)
		draw_line(base_pos, top, Color("#294C5E"), 0.8, true)
		var spin: float = _time * 2.6 + phase
		for i: int in range(3):
			var ang: float = spin + float(i) * (TAU / 3.0)
			var tip: Vector2 = top + Vector2(cos(ang), sin(ang)) * 12.0
			draw_line(top, tip, Color("#FFFFFF"), 2.0, true)
		draw_circle(top, 2.4, UtopiaSummaryOverlay.COLOR_GOLD)

	func _draw_eco_tower(base_pos: Vector2, tw: float, th: float) -> void:
		var rect := Rect2(base_pos.x - tw * 0.5, base_pos.y - th, tw, th)
		draw_rect(rect, Color("#EDF6FA"), true)
		draw_rect(Rect2(base_pos.x, base_pos.y - th, tw * 0.5, th), Color("#C7E1ED"), true)
		# Fenêtres cyan lumineuses
		for row: int in range(3):
			var wy: float = base_pos.y - th + 6.0 + float(row) * 8.0
			draw_rect(Rect2(base_pos.x - tw * 0.34, wy, tw * 0.68, 4.0), Color("#46C2E8"), true)
		# Jardin sur le toit + bordure dorée
		draw_rect(Rect2(base_pos.x - tw * 0.55, base_pos.y - th - 3.0, tw * 1.1, 4.0), Color("#46C463"), true)
		draw_rect(rect, Color("#23495C"), false, 1.4)

	func _draw_solar_dome(center: Vector2, r: float) -> void:
		# Intérieur vert émeraude
		draw_arc(center, r * 0.65, PI, TAU, 14, Color("#3EC265"), r * 0.55, true)
		# Coque verre bleu-cyan
		var dome_pts := PackedVector2Array()
		var segs: int = 16
		for i: int in range(segs + 1):
			var ang: float = lerpf(PI, TAU, float(i) / float(segs))
			dome_pts.append(center + Vector2(cos(ang), sin(ang)) * r)
		draw_colored_polygon(dome_pts, Color(0.42, 0.86, 0.98, 0.72))
		# Reflet brillant
		draw_arc(center, r - 3.5, PI * 1.15, PI * 1.48, 10, Color(1.0, 1.0, 1.0, 0.85), 2.2, true)
		# Base dorée
		draw_line(center + Vector2(-r - 2.0, 0.0), center + Vector2(r + 2.0, 0.0), UtopiaSummaryOverlay.COLOR_GOLD, 3.0, true)
		draw_arc(center, r, PI, TAU, 16, Color("#1D5B78"), 1.6, true)

	func _draw_eco_tree(base_pos: Vector2, r: float) -> void:
		draw_line(base_pos, base_pos + Vector2(0.0, -r * 0.9), Color("#6E4B2A"), 2.0, true)
		draw_circle(base_pos + Vector2(0.0, -r * 1.3), r, Color("#2D7F3E"))
		draw_circle(base_pos + Vector2(-1.2, -r * 1.5), r * 0.68, Color("#5BD26C"))

	func _draw_wingman_gundam(pos: Vector2, sc: float, rot: float) -> void:
		draw_set_transform(pos, rot, Vector2(sc, sc))
		# Flammes propulseurs cyan
		var flicker: float = sin(_time * 24.0 + pos.x) * 3.0
		var flame := PackedVector2Array([
			Vector2(-6.0, 16.0),
			Vector2(0.0, 34.0 + flicker),
			Vector2(6.0, 16.0)
		])
		draw_colored_polygon(flame, UtopiaSummaryOverlay.COLOR_CYAN_BEAM)
		# Ailes blanches avec contour net
		var wings := PackedVector2Array([
			Vector2(-32.0, -8.0),
			Vector2(-8.0, -4.0),
			Vector2(-6.0, 10.0),
			Vector2(-24.0, 6.0)
		])
		draw_colored_polygon(wings, UtopiaSummaryOverlay.COLOR_GUNDAM_WHITE)
		_draw_poly_outline(wings, UtopiaSummaryOverlay.COLOR_GUNDAM_OUTLINE, 1.6)
		var wings_r := PackedVector2Array([
			Vector2(32.0, -8.0),
			Vector2(8.0, -4.0),
			Vector2(6.0, 10.0),
			Vector2(24.0, 6.0)
		])
		draw_colored_polygon(wings_r, UtopiaSummaryOverlay.COLOR_GUNDAM_WHITE)
		_draw_poly_outline(wings_r, UtopiaSummaryOverlay.COLOR_GUNDAM_OUTLINE, 1.6)
		# Torse bleu + tête blanche + V-fin doré
		draw_rect(Rect2(-9.0, -8.0, 18.0, 16.0), UtopiaSummaryOverlay.COLOR_GUNDAM_BLUE, true)
		draw_rect(Rect2(-9.0, -8.0, 18.0, 16.0), UtopiaSummaryOverlay.COLOR_GUNDAM_OUTLINE, false, 1.5)
		draw_rect(Rect2(-5.0, 8.0, 10.0, 7.0), UtopiaSummaryOverlay.COLOR_GUNDAM_CRIMSON, true)
		draw_rect(Rect2(-5.0, 8.0, 10.0, 7.0), UtopiaSummaryOverlay.COLOR_GUNDAM_OUTLINE, false, 1.4)
		draw_rect(Rect2(-7.0, -21.0, 14.0, 12.0), UtopiaSummaryOverlay.COLOR_GUNDAM_WHITE, true)
		draw_rect(Rect2(-7.0, -21.0, 14.0, 12.0), UtopiaSummaryOverlay.COLOR_GUNDAM_OUTLINE, false, 1.5)
		draw_rect(Rect2(-5.0, -16.0, 10.0, 3.0), UtopiaSummaryOverlay.COLOR_EMERALD_GLOW, true)
		var vfin := PackedVector2Array([
			Vector2(-15.0, -28.0),
			Vector2(0.0, -20.0),
			Vector2(15.0, -28.0),
			Vector2(0.0, -23.0)
		])
		draw_colored_polygon(vfin, UtopiaSummaryOverlay.COLOR_GOLD)
		_draw_poly_outline(vfin, UtopiaSummaryOverlay.COLOR_ORANGE_DARK, 1.2)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _draw_hero_gundam(pos: Vector2, sc: float) -> void:
		draw_set_transform(pos, 0.0, Vector2(sc, sc))

		# 1. Ailes de lumière rayonnantes (cyan / émeraude / blanc)
		var wing_pulse: float = 1.0 + sin(_time * 3.0) * 0.05
		for side: float in [-1.0, 1.0]:
			var outer_wing := PackedVector2Array([
				Vector2(side * 10.0, -10.0),
				Vector2(side * 76.0 * wing_pulse, -36.0),
				Vector2(side * 66.0 * wing_pulse, -8.0),
				Vector2(side * 52.0 * wing_pulse, 12.0),
				Vector2(side * 12.0, 4.0)
			])
			draw_colored_polygon(outer_wing, Color(0.36, 0.90, 1.0, 0.34))

			var mid_wing := PackedVector2Array([
				Vector2(side * 10.0, -8.0),
				Vector2(side * 62.0 * wing_pulse, -28.0),
				Vector2(side * 50.0 * wing_pulse, -4.0),
				Vector2(side * 12.0, 2.0)
			])
			draw_colored_polygon(mid_wing, Color(0.27, 0.94, 0.59, 0.56))

			var core_wing := PackedVector2Array([
				Vector2(side * 11.0, -6.0),
				Vector2(side * 44.0 * wing_pulse, -20.0),
				Vector2(side * 34.0 * wing_pulse, -3.0),
				Vector2(side * 11.0, 0.0)
			])
			draw_colored_polygon(core_wing, Color(1.0, 0.99, 0.90, 0.80))

		# 2. Pack dorsal & flammes des propulseurs de vol stationnaire
		draw_rect(Rect2(-14.0, -14.0, 28.0, 20.0), Color("#2B3948"), true)
		var thr_flicker: float = sin(_time * 26.0) * 3.0
		for sx: float in [-8.0, 8.0]:
			var jet_outer := PackedVector2Array([
				Vector2(sx - 4.5, 34.0),
				Vector2(sx, 50.0 + thr_flicker),
				Vector2(sx + 4.5, 34.0)
			])
			var jet_inner := PackedVector2Array([
				Vector2(sx - 2.2, 34.0),
				Vector2(sx, 44.0 + thr_flicker * 0.6),
				Vector2(sx + 2.2, 34.0)
			])
			draw_colored_polygon(jet_outer, UtopiaSummaryOverlay.COLOR_CYAN_BEAM)
			draw_colored_polygon(jet_inner, Color.WHITE)

		# 3. Jambes & pieds héroïques
		for side: float in [-1.0, 1.0]:
			var leg_pts := PackedVector2Array([
				Vector2(side * 4.5, 16.0),
				Vector2(side * 15.0, 16.0),
				Vector2(side * 18.0, 36.0),
				Vector2(side * 6.5, 36.0)
			])
			draw_colored_polygon(leg_pts, UtopiaSummaryOverlay.COLOR_GUNDAM_WHITE)
			_draw_poly_outline(leg_pts, UtopiaSummaryOverlay.COLOR_GUNDAM_OUTLINE, 1.5)
			# Genouillère bleue
			draw_rect(Rect2(side * 10.5 - 3.5, 22.0, 7.0, 6.0), UtopiaSummaryOverlay.COLOR_GUNDAM_BLUE, true)
			# Pied rouge iconique
			var foot_pts := PackedVector2Array([
				Vector2(side * 6.0, 36.0),
				Vector2(side * 18.5, 36.0),
				Vector2(side * 20.5, 42.0),
				Vector2(side * 5.0, 42.0)
			])
			draw_colored_polygon(foot_pts, UtopiaSummaryOverlay.COLOR_GUNDAM_CRIMSON)
			_draw_poly_outline(foot_pts, UtopiaSummaryOverlay.COLOR_GUNDAM_OUTLINE, 1.4)

		# 4. Jupe d'armure & taille rouge
		var skirt_left := PackedVector2Array([
			Vector2(-15.0, 8.0),
			Vector2(-4.0, 8.0),
			Vector2(-4.0, 20.0),
			Vector2(-18.0, 18.0)
		])
		var skirt_right := PackedVector2Array([
			Vector2(4.0, 8.0),
			Vector2(15.0, 8.0),
			Vector2(18.0, 18.0),
			Vector2(4.0, 20.0)
		])
		draw_colored_polygon(skirt_left, UtopiaSummaryOverlay.COLOR_GUNDAM_WHITE)
		draw_colored_polygon(skirt_right, UtopiaSummaryOverlay.COLOR_GUNDAM_WHITE)
		_draw_poly_outline(skirt_left, UtopiaSummaryOverlay.COLOR_GUNDAM_OUTLINE, 1.4)
		_draw_poly_outline(skirt_right, UtopiaSummaryOverlay.COLOR_GUNDAM_OUTLINE, 1.4)
		draw_rect(Rect2(-12.5, 11.0, 4.5, 4.5), UtopiaSummaryOverlay.COLOR_GOLD, true)
		draw_rect(Rect2(8.0, 11.0, 4.5, 4.5), UtopiaSummaryOverlay.COLOR_GOLD, true)

		# Bassin / taille rouge avec emblème V jaune
		var waist_pts := PackedVector2Array([
			Vector2(-5.5, 5.0),
			Vector2(5.5, 5.0),
			Vector2(4.5, 19.0),
			Vector2(-4.5, 19.0)
		])
		draw_colored_polygon(waist_pts, UtopiaSummaryOverlay.COLOR_GUNDAM_CRIMSON)
		_draw_poly_outline(waist_pts, UtopiaSummaryOverlay.COLOR_GUNDAM_OUTLINE, 1.4)
		draw_rect(Rect2(-2.2, 10.0, 4.4, 4.0), UtopiaSummaryOverlay.COLOR_GOLD, true)

		# 5. Torse bleu royal + évents jaunes + cockpit rouge
		var chest_pts := PackedVector2Array([
			Vector2(-16.0, -14.0),
			Vector2(16.0, -14.0),
			Vector2(13.0, 6.0),
			Vector2(-13.0, 6.0)
		])
		draw_colored_polygon(chest_pts, UtopiaSummaryOverlay.COLOR_GUNDAM_BLUE)
		var chest_shade := PackedVector2Array([
			Vector2(-13.0, 0.0),
			Vector2(13.0, 0.0),
			Vector2(13.0, 6.0),
			Vector2(-13.0, 6.0)
		])
		draw_colored_polygon(chest_shade, UtopiaSummaryOverlay.COLOR_GUNDAM_BLUE_DARK)
		_draw_poly_outline(chest_pts, UtopiaSummaryOverlay.COLOR_GUNDAM_OUTLINE, 1.6)

		# Col jaune
		draw_rect(Rect2(-7.0, -16.5, 14.0, 4.0), UtopiaSummaryOverlay.COLOR_GOLD, true)
		# Cockpit rouge central
		draw_rect(Rect2(-4.0, -10.0, 8.0, 12.0), UtopiaSummaryOverlay.COLOR_GUNDAM_CRIMSON, true)
		draw_rect(Rect2(-4.0, -10.0, 8.0, 12.0), UtopiaSummaryOverlay.COLOR_GUNDAM_OUTLINE, false, 1.2)
		# Évents pectoraux jaunes iconiques
		for sx: float in [-12.5, 5.5]:
			draw_rect(Rect2(sx, -9.5, 7.0, 5.5), UtopiaSummaryOverlay.COLOR_GOLD, true)
			draw_line(Vector2(sx + 1.0, -7.8), Vector2(sx + 6.0, -7.8), UtopiaSummaryOverlay.COLOR_ORANGE_DARK, 1.1)
			draw_line(Vector2(sx + 1.0, -5.8), Vector2(sx + 6.0, -5.8), UtopiaSummaryOverlay.COLOR_ORANGE_DARK, 1.1)

		# 6. Bras gauche + Bouclier Gundam iconique
		var left_pauldron := PackedVector2Array([
			Vector2(-28.0, -16.0),
			Vector2(-15.0, -17.0),
			Vector2(-15.0, -4.0),
			Vector2(-26.0, -4.0)
		])
		draw_colored_polygon(left_pauldron, UtopiaSummaryOverlay.COLOR_GUNDAM_WHITE)
		_draw_poly_outline(left_pauldron, UtopiaSummaryOverlay.COLOR_GUNDAM_OUTLINE, 1.5)
		draw_rect(Rect2(-25.0, -13.0, 7.0, 3.0), UtopiaSummaryOverlay.COLOR_GUNDAM_BLUE, true)

		# Avant-bras gauche reliant l'épaule au bouclier
		var left_arm := PackedVector2Array([
			Vector2(-24.0, -4.0),
			Vector2(-18.0, -4.0),
			Vector2(-20.0, 6.0),
			Vector2(-26.0, 6.0)
		])
		draw_colored_polygon(left_arm, UtopiaSummaryOverlay.COLOR_GUNDAM_WHITE)
		_draw_poly_outline(left_arm, UtopiaSummaryOverlay.COLOR_GUNDAM_OUTLINE, 1.4)

		# Bouclier incliné à gauche (composé sur pos/sc)
		draw_set_transform(pos + Vector2(-27.0, 3.0) * sc, 0.16, Vector2(sc, sc))
		var shield_outer := PackedVector2Array([
			Vector2(-8.0, -15.0),
			Vector2(8.0, -15.0),
			Vector2(8.0, 6.0),
			Vector2(0.0, 16.0),
			Vector2(-8.0, 6.0)
		])
		draw_colored_polygon(shield_outer, UtopiaSummaryOverlay.COLOR_GUNDAM_WHITE)
		var shield_inner := PackedVector2Array([
			Vector2(-5.5, -12.0),
			Vector2(5.5, -12.0),
			Vector2(5.5, 4.5),
			Vector2(0.0, 12.5),
			Vector2(-5.5, 4.5)
		])
		draw_colored_polygon(shield_inner, UtopiaSummaryOverlay.COLOR_GUNDAM_CRIMSON)
		# Croix dorée sur le bouclier
		draw_rect(Rect2(-1.5, -7.0, 3.0, 10.0), UtopiaSummaryOverlay.COLOR_GOLD, true)
		draw_rect(Rect2(-4.0, -4.5, 8.0, 3.0), UtopiaSummaryOverlay.COLOR_GOLD, true)
		_draw_poly_outline(shield_outer, UtopiaSummaryOverlay.COLOR_GUNDAM_OUTLINE, 1.6)
		draw_set_transform(pos, 0.0, Vector2(sc, sc))

		# 7. Bras droit levé + Sabre laser (Beam Saber) rayonnant !
		var right_pauldron := PackedVector2Array([
			Vector2(15.0, -17.0),
			Vector2(28.0, -16.0),
			Vector2(26.0, -4.0),
			Vector2(15.0, -4.0)
		])
		draw_colored_polygon(right_pauldron, UtopiaSummaryOverlay.COLOR_GUNDAM_WHITE)
		_draw_poly_outline(right_pauldron, UtopiaSummaryOverlay.COLOR_GUNDAM_OUTLINE, 1.5)
		draw_rect(Rect2(18.0, -13.0, 7.0, 3.0), UtopiaSummaryOverlay.COLOR_GUNDAM_BLUE, true)

		var right_arm := PackedVector2Array([
			Vector2(20.0, -4.0),
			Vector2(26.0, -4.0),
			Vector2(34.0, -16.0),
			Vector2(28.0, -19.0)
		])
		draw_colored_polygon(right_arm, UtopiaSummaryOverlay.COLOR_GUNDAM_WHITE)
		_draw_poly_outline(right_arm, UtopiaSummaryOverlay.COLOR_GUNDAM_OUTLINE, 1.4)

		# Poignée du Beam Saber
		var hilt_base := Vector2(31.0, -17.0)
		var blade_dir := Vector2(0.42, -0.91).normalized()
		var hilt_tip: Vector2 = hilt_base + blade_dir * 9.0
		draw_line(hilt_base - blade_dir * 3.0, hilt_tip, Color("#E4EAF2"), 4.2, true)
		draw_line(hilt_base, hilt_tip, UtopiaSummaryOverlay.COLOR_GUNDAM_OUTLINE, 1.2, true)

		# Lame énergétique rayonnante (émeraude/cyan + cœur blanc)
		var blade_len: float = 42.0 + sin(_time * 18.0) * 2.0
		var blade_tip: Vector2 = hilt_tip + blade_dir * blade_len
		draw_line(hilt_tip, blade_tip, Color(0.27, 0.94, 0.59, 0.42), 10.0, true)
		draw_line(hilt_tip, blade_tip, Color(0.36, 0.90, 1.0, 0.78), 5.6, true)
		draw_line(hilt_tip, blade_tip, Color.WHITE, 2.5, true)
		_draw_sparkle_star(blade_tip, 5.5 + sin(_time * 10.0) * 1.2, Color.WHITE)

		# 8. Tête iconique du Héros Gundam (y = -28)
		var head_center := Vector2(0.0, -28.0)
		var helmet := PackedVector2Array([
			head_center + Vector2(-9.5, -6.5),
			head_center + Vector2(-6.5, -11.5),
			head_center + Vector2(6.5, -11.5),
			head_center + Vector2(9.5, -6.5),
			head_center + Vector2(10.5, 4.0),
			head_center + Vector2(6.0, 10.5),
			head_center + Vector2(-6.0, 10.5),
			head_center + Vector2(-10.5, 4.0)
		])
		draw_colored_polygon(helmet, UtopiaSummaryOverlay.COLOR_GUNDAM_WHITE)
		# Ombre joue droite
		var helmet_shade := PackedVector2Array([
			head_center + Vector2(4.0, -11.0),
			head_center + Vector2(6.5, -11.5),
			head_center + Vector2(9.5, -6.5),
			head_center + Vector2(10.5, 4.0),
			head_center + Vector2(6.0, 10.5),
			head_center + Vector2(3.0, 10.5)
		])
		draw_colored_polygon(helmet_shade, UtopiaSummaryOverlay.COLOR_GUNDAM_SHADE)
		_draw_poly_outline(helmet, UtopiaSummaryOverlay.COLOR_GUNDAM_OUTLINE, 1.6)

		# Crête frontale centrale rouge
		draw_rect(Rect2(head_center.x - 2.4, head_center.y - 13.0, 4.8, 7.5), UtopiaSummaryOverlay.COLOR_GUNDAM_CRIMSON, true)

		# Visière sombre + yeux émeraude lumineux
		draw_rect(Rect2(head_center.x - 6.8, head_center.y - 3.0, 13.6, 4.2), Color("#101923"), true)
		var eye_l := PackedVector2Array([
			head_center + Vector2(-6.0, -2.2),
			head_center + Vector2(-1.5, -1.6),
			head_center + Vector2(-2.2, 0.5),
			head_center + Vector2(-5.5, 0.3)
		])
		var eye_r := PackedVector2Array([
			head_center + Vector2(6.0, -2.2),
			head_center + Vector2(1.5, -1.6),
			head_center + Vector2(2.2, 0.5),
			head_center + Vector2(5.5, 0.3)
		])
		draw_colored_polygon(eye_l, UtopiaSummaryOverlay.COLOR_EMERALD_GLOW)
		draw_colored_polygon(eye_r, UtopiaSummaryOverlay.COLOR_EMERALD_GLOW)

		# Masque facial & menton rouge emblématique
		draw_line(head_center + Vector2(-2.5, 3.2), head_center + Vector2(2.5, 3.2), UtopiaSummaryOverlay.COLOR_GUNDAM_OUTLINE, 1.1)
		draw_line(head_center + Vector2(-2.0, 5.2), head_center + Vector2(2.0, 5.2), UtopiaSummaryOverlay.COLOR_GUNDAM_OUTLINE, 1.1)
		var chin_pts := PackedVector2Array([
			head_center + Vector2(-2.5, 6.8),
			head_center + Vector2(2.5, 6.8),
			head_center + Vector2(1.8, 10.6),
			head_center + Vector2(-1.8, 10.6)
		])
		draw_colored_polygon(chin_pts, UtopiaSummaryOverlay.COLOR_GUNDAM_CRIMSON)

		# ICONIQUE V-FIN DORÉ
		var vfin_left := PackedVector2Array([
			head_center + Vector2(-1.5, -6.5),
			head_center + Vector2(-20.0, -21.0),
			head_center + Vector2(-15.0, -13.0),
			head_center + Vector2(-2.0, -4.0)
		])
		var vfin_right := PackedVector2Array([
			head_center + Vector2(1.5, -6.5),
			head_center + Vector2(20.0, -21.0),
			head_center + Vector2(15.0, -13.0),
			head_center + Vector2(2.0, -4.0)
		])
		draw_colored_polygon(vfin_left, UtopiaSummaryOverlay.COLOR_GOLD)
		draw_colored_polygon(vfin_right, UtopiaSummaryOverlay.COLOR_GOLD)
		_draw_poly_outline(vfin_left, UtopiaSummaryOverlay.COLOR_ORANGE_DARK, 1.2)
		_draw_poly_outline(vfin_right, UtopiaSummaryOverlay.COLOR_ORANGE_DARK, 1.2)
		# Joyau central du V-fin
		draw_rect(Rect2(head_center.x - 2.2, head_center.y - 8.2, 4.4, 4.4), UtopiaSummaryOverlay.COLOR_GUNDAM_CRIMSON, true)
		draw_rect(Rect2(head_center.x - 2.2, head_center.y - 8.2, 4.4, 4.4), UtopiaSummaryOverlay.COLOR_GOLD, false, 1.0)

		# Reflet périodique sur les yeux émeraude
		var glint_cycle: float = fmod(_time, 2.6)
		if glint_cycle < 0.45:
			var gp: float = sin((glint_cycle / 0.45) * PI)
			var glint_pos: Vector2 = head_center + Vector2(3.6, -1.0)
			_draw_sparkle_star(glint_pos, 6.5 * gp, Color(0.85, 1.0, 0.92, gp))

		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _draw_poly_outline(pts: PackedVector2Array, col: Color, width: float) -> void:
		if pts.size() < 2:
			return
		var loop := PackedVector2Array(pts)
		loop.append(pts[0])
		draw_polyline(loop, col, width, true)

	func _draw_sparkle_star(center: Vector2, radius: float, col: Color) -> void:
		if radius <= 0.4 or col.a <= 0.02:
			return
		var arm: float = radius
		var inner: float = radius * 0.28
		var pts := PackedVector2Array([
			center + Vector2(0.0, -arm),
			center + Vector2(inner, -inner),
			center + Vector2(arm, 0.0),
			center + Vector2(inner, inner),
			center + Vector2(0.0, arm),
			center + Vector2(-inner, inner),
			center + Vector2(-arm, 0.0),
			center + Vector2(-inner, -inner)
		])
		draw_colored_polygon(pts, col)


class _UtopiaFeatureIcon extends Control:
	var _kind: String = "eco"

	func _init(kind: String = "eco") -> void:
		_kind = kind

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		if _kind == "eco":
			# Dôme solaire + pousse verte émeraude
			draw_circle(c + Vector2(0.0, -3.0), 10.5, Color(0.27, 0.94, 0.59, 0.18))
			draw_arc(c + Vector2(0.0, 6.0), 12.0, PI, TAU, 16, UtopiaSummaryOverlay.COLOR_CYAN_BEAM, 2.0, true)
			draw_line(c + Vector2(0.0, 6.0), c + Vector2(0.0, -4.0), Color("#2E8B47"), 2.4, true)
			var leaf_l := PackedVector2Array([
				c + Vector2(0.0, 0.0),
				c + Vector2(-7.0, -5.0),
				c + Vector2(-1.0, -6.5)
			])
			var leaf_r := PackedVector2Array([
				c + Vector2(0.0, -2.0),
				c + Vector2(7.0, -7.0),
				c + Vector2(1.0, -8.5)
			])
			draw_colored_polygon(leaf_l, UtopiaSummaryOverlay.COLOR_EMERALD_GLOW)
			draw_colored_polygon(leaf_r, Color("#6BD972"))
			draw_line(c + Vector2(-12.0, 6.5), c + Vector2(12.0, 6.5), UtopiaSummaryOverlay.COLOR_GOLD, 2.2, true)
		elif _kind == "gundam":
			# Mini casque Gundam avec V-fin doré et yeux émeraude
			var head := PackedVector2Array([
				c + Vector2(-7.0, -5.0),
				c + Vector2(7.0, -5.0),
				c + Vector2(8.0, 4.0),
				c + Vector2(4.0, 9.0),
				c + Vector2(-4.0, 9.0),
				c + Vector2(-8.0, 4.0)
			])
			draw_colored_polygon(head, UtopiaSummaryOverlay.COLOR_GUNDAM_WHITE)
			draw_rect(Rect2(c.x - 5.5, c.y - 1.5, 11.0, 3.2), Color("#101923"), true)
			draw_rect(Rect2(c.x - 4.5, c.y - 1.0, 3.2, 2.0), UtopiaSummaryOverlay.COLOR_EMERALD_GLOW, true)
			draw_rect(Rect2(c.x + 1.3, c.y - 1.0, 3.2, 2.0), UtopiaSummaryOverlay.COLOR_EMERALD_GLOW, true)
			draw_rect(Rect2(c.x - 1.8, c.y + 5.8, 3.6, 3.0), UtopiaSummaryOverlay.COLOR_GUNDAM_CRIMSON, true)
			var vfin := PackedVector2Array([
				c + Vector2(-13.0, -12.0),
				c + Vector2(0.0, -4.5),
				c + Vector2(13.0, -12.0),
				c + Vector2(0.0, -7.2)
			])
			draw_colored_polygon(vfin, UtopiaSummaryOverlay.COLOR_GOLD)
			draw_rect(Rect2(c.x - 1.6, c.y - 7.5, 3.2, 3.2), UtopiaSummaryOverlay.COLOR_GUNDAM_CRIMSON, true)
		else:
			# Étoile solaire dorée UniverCity
			draw_circle(c, 11.0, Color(1.0, 0.84, 0.32, 0.20))
			var pts := PackedVector2Array()
			for i: int in range(10):
				var ang: float = -PI * 0.5 + float(i) * PI / 5.0
				var rad: float = 11.5 if i % 2 == 0 else 5.2
				pts.append(c + Vector2(cos(ang), sin(ang)) * rad)
			draw_colored_polygon(pts, UtopiaSummaryOverlay.COLOR_GOLD)
			var loop := PackedVector2Array(pts)
			loop.append(pts[0])
			draw_polyline(loop, UtopiaSummaryOverlay.COLOR_ORANGE, 1.5, true)
			draw_circle(c, 3.0, UtopiaSummaryOverlay.COLOR_WHITE_WARM)


class _UtopiaConfettiOverlay extends Control:
	var _particles: Array[Dictionary] = []
	var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

	func _init() -> void:
		_rng.randomize()

	func burst(origin: Vector2, count: int = 36) -> void:
		var palette: Array[Color] = [
			UtopiaSummaryOverlay.COLOR_GOLD,
			UtopiaSummaryOverlay.COLOR_CREAM_GOLD,
			UtopiaSummaryOverlay.COLOR_EMERALD_GLOW,
			UtopiaSummaryOverlay.COLOR_CYAN_BEAM,
			Color("#6AD17E"),
			UtopiaSummaryOverlay.COLOR_ORANGE
		]
		for _i: int in range(count):
			var ang: float = _rng.randf_range(-PI * 0.94, -PI * 0.06) + _rng.randf_range(-0.25, 0.25)
			var spd: float = _rng.randf_range(170.0, 460.0)
			_particles.append({
				"pos": origin + Vector2(_rng.randf_range(-100.0, 100.0), _rng.randf_range(-16.0, 16.0)),
				"vel": Vector2(cos(ang) * spd, sin(ang) * spd),
				"rot": _rng.randf_range(0.0, TAU),
				"rot_spd": _rng.randf_range(-9.0, 9.0),
				"w": _rng.randf_range(5.5, 9.5),
				"h": _rng.randf_range(3.0, 5.5),
				"life": 0.0,
				"max_life": _rng.randf_range(1.0, 1.65),
				"color": palette[_rng.randi() % palette.size()]
			})
		queue_redraw()

	func clear_particles() -> void:
		_particles.clear()
		queue_redraw()

	func _process(delta: float) -> void:
		if _particles.is_empty():
			return
		var remaining: Array[Dictionary] = []
		for p: Dictionary in _particles:
			var life: float = float(p["life"]) + delta
			var max_life: float = float(p["max_life"])
			if life >= max_life:
				continue
			var vel: Vector2 = p["vel"] as Vector2
			vel.y += 520.0 * delta
			vel.x *= maxf(1.0 - 1.35 * delta, 0.0)
			p["vel"] = vel
			p["pos"] = (p["pos"] as Vector2) + vel * delta
			p["rot"] = float(p["rot"]) + float(p["rot_spd"]) * delta
			p["life"] = life
			remaining.append(p)
		_particles = remaining
		queue_redraw()

	func _draw() -> void:
		for p: Dictionary in _particles:
			var life: float = float(p["life"])
			var max_life: float = float(p["max_life"])
			var alpha: float = clampf(1.0 - maxf(life - max_life * 0.55, 0.0) / (max_life * 0.45), 0.0, 1.0)
			var base_col: Color = p["color"] as Color
			var col := Color(base_col.r, base_col.g, base_col.b, alpha)
			var pos: Vector2 = p["pos"] as Vector2
			var w: float = float(p["w"])
			var h: float = float(p["h"])
			draw_set_transform(pos, float(p["rot"]), Vector2.ONE)
			draw_rect(Rect2(-w * 0.5, -h * 0.5, w, h), col, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
