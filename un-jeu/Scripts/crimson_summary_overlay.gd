class_name CrimsonSummaryOverlay
extends CanvasLayer

signal replay_requested
signal main_menu_requested

const FONT_BALOO_PATH := "res://Fonts/Baloo2-VariableFont_wght.ttf"
const FONT_FREDOKA_PATH := "res://Fonts/Fredoka-VariableFont_wdth,wght.ttf"
const SFX_OPEN_PATH := "res://Assets/SFX/open_menu.mp3"
const SFX_CLICK_PATH := "res://Assets/SFX/object_select.mp3"

# Palette apocalyptique — noir abyssal, cramoisi éclatant, or incandescent, violet sombre
const COLOR_ABYSS_BG := Color(0.05, 0.01, 0.02, 0.88)
const COLOR_ABYSS_DARK := Color("#16060A")
const COLOR_ABYSS_MID := Color("#2B0B13")
const COLOR_ABYSS_OUTLINE := Color("#080103")
const COLOR_CRIMSON := Color("#D92332")
const COLOR_CRIMSON_BRIGHT := Color("#FF4052")
const COLOR_CRIMSON_DARK := Color("#8A111C")
const COLOR_LCL_ORANGE := Color("#FF8A2B")
const COLOR_CREAM_GOLD := Color("#FFE8B0")
const COLOR_GOLD := Color("#FFCC5C")
const COLOR_WHITE_WARM := Color("#FFF6F0")
const COLOR_ASH_ROSE := Color("#E8BFC4")
const COLOR_MECHA_VIOLET := Color("#4B2B82")
const COLOR_MECHA_GREEN := Color("#56F04A")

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
var _backdrop: _CrimsonBackdrop
var _center: CenterContainer
var _card: _CrimsonCardPanel
var _illustration: _CrimsonSceneIllustration
var _stats_panel: PanelContainer
var _stats_label: Label
var _replay_button: Button
var _main_menu_button: Button
var _orbs_overlay: _SoulOrbOverlay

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
	_root.name = "CrimsonSummaryRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	_backdrop = _CrimsonBackdrop.new()
	_backdrop.name = "CrimsonBackdrop"
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_backdrop)

	_center = CenterContainer.new()
	_center.name = "CenterContainer"
	_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_center.mouse_filter = Control.MOUSE_FILTER_PASS
	_root.add_child(_center)

	_card = _CrimsonCardPanel.new()
	_card.name = "CrimsonCard"
	_card.custom_minimum_size = Vector2(CARD_TARGET_WIDTH, 0.0)
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_card.resized.connect(_on_card_resized)
	_center.add_child(_card)

	var vbox := VBoxContainer.new()
	vbox.name = "CardVBox"
	vbox.add_theme_constant_override("separation", 9)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_card.add_child(vbox)

	# 1. Badge cramoisi doré
	vbox.add_child(_build_ribbon_badge())

	# 2. Bannière procédurale animée (Ailes de lumière + Mer rouge + Pentacle)
	_illustration = _CrimsonSceneIllustration.new()
	_illustration.name = "CrimsonSceneIllustration"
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
	title_label.text = "UNIVERCITY : TOUT RETOURNE AU NÉANT."
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_label.add_theme_font_override("font", _font_title)
	title_label.add_theme_font_size_override("font_size", 28)
	title_label.add_theme_color_override("font_color", COLOR_WHITE_WARM)
	title_label.add_theme_color_override("font_outline_color", COLOR_ABYSS_OUTLINE)
	title_label.add_theme_constant_override("outline_size", 8)
	title_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.52))
	title_label.add_theme_constant_override("shadow_offset_x", 0)
	title_label.add_theme_constant_override("shadow_offset_y", 3)
	title_box.add_child(title_label)

	var tagline_label := Label.new()
	tagline_label.name = "TaglineLabel"
	tagline_label.text = "L'océan est devenu rouge... L'humanité entière s'est dissoute dans la lumière."
	tagline_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tagline_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tagline_label.add_theme_font_override("font", _font_body_bold)
	tagline_label.add_theme_font_size_override("font_size", 14)
	tagline_label.add_theme_color_override("font_color", COLOR_CREAM_GOLD)
	title_box.add_child(tagline_label)

	# 4. Trois cartes compactes
	vbox.add_child(_build_features_row())

	# 5. Barre pilule du bilan final
	vbox.add_child(_build_stats_bar())

	# 6. Boutons d'action fonctionnels (Rejouer / Menu principal)
	vbox.add_child(_build_action_buttons_row())

	# Orbes d'âmes LCL flottants par-dessus la carte
	_orbs_overlay = _SoulOrbOverlay.new()
	_orbs_overlay.name = "SoulOrbOverlay"
	_orbs_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_orbs_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_orbs_overlay)


func _build_ribbon_badge() -> Control:
	var badge := PanelContainer.new()
	badge.name = "CrimsonRibbonBadge"
	badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

	var badge_style := StyleBoxFlat.new()
	badge_style.bg_color = COLOR_CRIMSON
	badge_style.border_width_left = 2
	badge_style.border_width_top = 2
	badge_style.border_width_right = 2
	badge_style.border_width_bottom = 3
	badge_style.border_color = COLOR_GOLD
	badge_style.corner_radius_top_left = 14
	badge_style.corner_radius_top_right = 14
	badge_style.corner_radius_bottom_right = 14
	badge_style.corner_radius_bottom_left = 14
	badge_style.content_margin_left = 18.0
	badge_style.content_margin_right = 18.0
	badge_style.content_margin_top = 3.0
	badge_style.content_margin_bottom = 3.0
	badge_style.shadow_color = Color(0.0, 0.0, 0.0, 0.34)
	badge_style.shadow_size = 4
	badge_style.shadow_offset = Vector2(0.0, 2.0)
	badge.add_theme_stylebox_override("panel", badge_style)

	var label := Label.new()
	label.text = "FIN SECRÈTE • VERY BAD ENDING"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", _font_bold)
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", COLOR_CREAM_GOLD)
	badge.add_child(label)

	return badge


func _build_features_row() -> Control:
	var hbox := HBoxContainer.new()
	hbox.name = "FeaturesRow"
	hbox.add_theme_constant_override("separation", 10)
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER

	var features: Array[Dictionary] = [
		{
			"kind": "wings",
			"title": "Ailes de Lumière",
			"subtitle": "le ciel s'est déchiré",
			"accent": COLOR_GOLD
		},
		{
			"kind": "sea",
			"title": "Mer Rouge",
			"subtitle": "océan de LCL éternel",
			"accent": COLOR_CRIMSON_BRIGHT
		},
		{
			"kind": "orb",
			"title": "0 Survivant",
			"subtitle": "extinction totale",
			"accent": COLOR_LCL_ORANGE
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
	style.bg_color = Color(0.14, 0.04, 0.07, 0.94)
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

	var icon := _CrimsonFeatureIcon.new(icon_kind)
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
	lbl_sub.add_theme_color_override("font_color", COLOR_ASH_ROSE)
	text_col.add_child(lbl_sub)

	return card


func _build_stats_bar() -> Control:
	_stats_panel = PanelContainer.new()
	_stats_panel.name = "RunStatsPanel"
	_stats_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.13, 0.03, 0.06, 0.92)
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = Color(0.95, 0.25, 0.30, 0.72)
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
	_stats_label.add_theme_color_override("font_color", COLOR_ASH_ROSE)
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
		COLOR_CRIMSON,
		COLOR_GOLD,
		COLOR_ABYSS_OUTLINE,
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
		COLOR_LCL_ORANGE,
		COLOR_CRIMSON_DARK,
		COLOR_ABYSS_DARK,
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
	style.shadow_color = Color(bottom_color.r, bottom_color.g, bottom_color.b, 0.48)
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

	parts.append("0 survivant")

	_stats_label.text = "Bilan final  •  " + "  •  ".join(parts)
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
# Sous-classes visuelles cramoisies (100 % vecteurs natifs, zéro shader)
# =============================================================================

class _CrimsonBackdrop extends Control:
	var _time: float = 0.0
	var _orbs: Array[Dictionary] = []

	func _init() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 19970719
		var palette: Array[Color] = [
			Color("#FF4052"),
			Color("#FF8A2B"),
			Color("#FFCC5C"),
			Color("#FF6E5E")
		]
		for _i: int in range(60):
			_orbs.append({
				"u": rng.randf_range(0.015, 0.985),
				"v": rng.randf_range(0.0, 1.0),
				"r": rng.randf_range(2.0, 5.0),
				"speed_v": rng.randf_range(0.03, 0.09),
				"sway": rng.randf_range(0.008, 0.022),
				"phase": rng.randf_range(0.0, TAU),
				"color": palette[rng.randi() % palette.size()]
			})

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_time += delta
		for o: Dictionary in _orbs:
			var nv: float = float(o["v"]) - float(o["speed_v"]) * delta
			if nv < -0.04:
				nv = 1.04
			o["v"] = nv
		queue_redraw()

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		draw_rect(rect, CrimsonSummaryOverlay.COLOR_ABYSS_BG, true)

		var center: Vector2 = size * 0.5
		var glow_r: float = minf(size.x, size.y) * 0.62
		draw_circle(center + Vector2(-80.0, -40.0), glow_r * 0.78, Color(0.85, 0.14, 0.20, 0.10))
		draw_circle(center + Vector2(90.0, 50.0), glow_r * 0.68, Color(1.0, 0.54, 0.17, 0.07))

		for o: Dictionary in _orbs:
			var u: float = float(o["u"]) + sin(_time * 1.5 + float(o["phase"])) * float(o["sway"])
			var pos := Vector2(u * size.x, float(o["v"]) * size.y)
			var base_col: Color = o["color"] as Color
			var pulse: float = 0.45 + 0.55 * (0.5 + 0.5 * sin(_time * 2.4 + float(o["phase"])))
			var r: float = float(o["r"])
			draw_circle(pos, r * 2.1, Color(base_col.r, base_col.g, base_col.b, 0.18 * pulse))
			draw_circle(pos, r, Color(base_col.r, base_col.g, base_col.b, 0.68 * pulse))
			draw_circle(pos, r * 0.45, Color(1.0, 0.94, 0.80, 0.80 * pulse))


class _CrimsonCardPanel extends PanelContainer:
	var _upper_tint_style: StyleBoxFlat

	func _init() -> void:
		var panel_style := StyleBoxFlat.new()
		panel_style.bg_color = CrimsonSummaryOverlay.COLOR_ABYSS_DARK
		panel_style.border_width_left = 4
		panel_style.border_width_top = 4
		panel_style.border_width_right = 4
		panel_style.border_width_bottom = 8
		panel_style.border_color = CrimsonSummaryOverlay.COLOR_CRIMSON
		panel_style.corner_radius_top_left = 26
		panel_style.corner_radius_top_right = 26
		panel_style.corner_radius_bottom_right = 26
		panel_style.corner_radius_bottom_left = 26
		panel_style.content_margin_left = 26.0
		panel_style.content_margin_right = 26.0
		panel_style.content_margin_top = 16.0
		panel_style.content_margin_bottom = 18.0
		panel_style.shadow_color = Color(0.0, 0.0, 0.0, 0.66)
		panel_style.shadow_size = 24
		panel_style.shadow_offset = Vector2(0.0, 10.0)
		add_theme_stylebox_override("panel", panel_style)

		_upper_tint_style = StyleBoxFlat.new()
		_upper_tint_style.bg_color = Color(0.28, 0.05, 0.10, 0.56)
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


class _CrimsonSceneIllustration extends Control:
	var _time: float = 0.0
	var _frame_border_style: StyleBoxFlat
	var _orbs: Array[Dictionary] = []

	func _init() -> void:
		_frame_border_style = StyleBoxFlat.new()
		_frame_border_style.bg_color = Color.TRANSPARENT
		_frame_border_style.border_width_left = 2
		_frame_border_style.border_width_top = 2
		_frame_border_style.border_width_right = 2
		_frame_border_style.border_width_bottom = 2
		_frame_border_style.border_color = Color(1.0, 0.34, 0.38, 0.90)
		_frame_border_style.corner_radius_top_left = 16
		_frame_border_style.corner_radius_top_right = 16
		_frame_border_style.corner_radius_bottom_right = 16
		_frame_border_style.corner_radius_bottom_left = 16

		var rng := RandomNumberGenerator.new()
		rng.seed = 20150622
		for _i: int in range(26):
			_orbs.append({
				"u": rng.randf_range(0.03, 0.97),
				"v": rng.randf_range(0.10, 0.98),
				"r": rng.randf_range(1.6, 3.6),
				"speed_v": rng.randf_range(0.05, 0.14),
				"phase": rng.randf_range(0.0, TAU),
				"crimson": rng.randf() < 0.45
			})

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_time += delta
		for o: Dictionary in _orbs:
			var nv: float = float(o["v"]) - float(o["speed_v"]) * delta
			if nv < 0.04:
				nv = 0.98
			o["v"] = nv
		queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w <= 10.0 or h <= 10.0:
			return

		# 1. Ciel crépusculaire indigo-cramoisi en bandes
		draw_rect(Rect2(0.0, 0.0, w, h), Color("#0D1338"), true)
		draw_rect(Rect2(0.0, h * 0.22, w, h * 0.78), Color("#1A265E"), true)
		draw_rect(Rect2(0.0, h * 0.45, w, h * 0.55), Color("#384D8C"), true)
		draw_rect(Rect2(0.0, h * 0.62, w, h * 0.38), Color("#6D2D4C"), true)

		# Lueur cramoisie centrale derrière les ailes
		var hub := Vector2(w * 0.50, h * 0.36)
		draw_circle(hub, 120.0, Color(0.85, 0.14, 0.24, 0.16))
		draw_circle(hub, 62.0, Color(1.0, 0.45, 0.20, 0.16))

		# 2. Nuages crépusculaires massifs au-dessus de l'horizon
		_draw_cloud_bank(w, h)

		# 3. Mer de LCL rouge sang + croix écarlates lointaines sur l'horizon
		_draw_red_sea_horizon(w, h)

		# 4. Pentacle rituel tournant derrière la croix ailée
		_draw_ritual_pentacle(hub, 48.0)

		# 5. Ailes de Lumière en Croix (fidèles à l'image de référence)
		_draw_wings_of_light_cross(hub, w, h)

		# 6. Silhouette sombre du mécha géant violet / vert néon au cœur de la croix
		_draw_center_mecha(hub)

		# 7. Orbes d'âmes LCL rouges et dorés dérivant vers le haut
		for o: Dictionary in _orbs:
			var px: float = float(o["u"]) * w + sin(_time * 2.0 + float(o["phase"])) * 4.0
			var py: float = float(o["v"]) * h
			var r: float = float(o["r"])
			var col: Color = CrimsonSummaryOverlay.COLOR_CRIMSON_BRIGHT if bool(o["crimson"]) else CrimsonSummaryOverlay.COLOR_LCL_ORANGE
			draw_circle(Vector2(px, py), r * 1.9, Color(col.r, col.g, col.b, 0.22))
			draw_circle(Vector2(px, py), r, Color(col.r, col.g, col.b, 0.78))
			draw_circle(Vector2(px, py), r * 0.4, Color(1.0, 0.96, 0.85, 0.90))

		# 8. Bordure arrondie cramoisie par-dessus le diorama
		draw_style_box(_frame_border_style, Rect2(Vector2.ZERO, size))

	func _draw_cloud_bank(w: float, h: float) -> void:
		var cloud_y: float = h * 0.72
		for i: int in range(11):
			var cx: float = w * (0.04 + float(i) * 0.092)
			var cr: float = 22.0 + fmod(float(i) * 13.0, 14.0)
			draw_circle(Vector2(cx, cloud_y - 4.0), cr, Color(0.76, 0.78, 0.88, 0.45))
			draw_circle(Vector2(cx + 8.0, cloud_y + 4.0), cr * 0.85, Color(0.45, 0.36, 0.52, 0.52))

	func _draw_red_sea_horizon(w: float, h: float) -> void:
		var sea_y: float = h * 0.78
		draw_rect(Rect2(0.0, sea_y, w, h - sea_y), Color("#7F0D15"), true)
		draw_rect(Rect2(0.0, sea_y + (h - sea_y) * 0.38, w, h - sea_y), Color("#A81722"), true)
		# Reflet de la croix sur la mer rouge
		draw_rect(Rect2(w * 0.46, sea_y, w * 0.08, h - sea_y), Color(1.0, 0.42, 0.28, 0.35), true)
		for i: int in range(7):
			var rx: float = w * (0.08 + float(i) * 0.14) + sin(_time * 1.4 + float(i)) * 5.0
			var ry: float = sea_y + 7.0 + float(i % 3) * 8.0
			draw_line(Vector2(rx, ry), Vector2(rx + 28.0, ry), Color(1.0, 0.50, 0.42, 0.48), 1.8, true)

		# Petites croix écarlates lointaines à l'horizon
		var cross_xs: Array[float] = [0.16, 0.29, 0.71, 0.84]
		for x_frac: float in cross_xs:
			var cp := Vector2(w * x_frac, sea_y + 2.0)
			draw_line(cp, cp + Vector2(0.0, -24.0), Color(1.0, 0.28, 0.32, 0.75), 2.5, true)
			draw_line(cp + Vector2(-7.0, -16.0), cp + Vector2(7.0, -16.0), Color(1.0, 0.28, 0.32, 0.75), 2.2, true)
			draw_line(cp, cp + Vector2(0.0, -24.0), Color(1.0, 0.90, 0.75, 0.75), 1.0, true)

	func _draw_ritual_pentacle(center: Vector2, rad: float) -> void:
		var rot: float = _time * 0.28
		var glow_a: float = 0.28 + 0.10 * sin(_time * 2.2)
		var ring_col := Color(1.0, 0.28, 0.32, glow_a)
		var gold_col := Color(1.0, 0.78, 0.42, glow_a * 0.85)
		draw_arc(center, rad, 0.0, TAU, 44, ring_col, 2.0, true)
		draw_arc(center, rad * 0.86, 0.0, TAU, 40, gold_col, 1.3, true)

		var star_pts := PackedVector2Array()
		for i: int in range(6):
			var idx: int = (i * 2) % 5
			var ang: float = rot - PI * 0.5 + float(idx) * (TAU / 5.0)
			star_pts.append(center + Vector2(cos(ang), sin(ang)) * (rad * 0.86))
		draw_polyline(star_pts, gold_col, 1.5, true)

	func _draw_wings_of_light_cross(hub: Vector2, w: float, h: float) -> void:
		var pulse: float = 1.0 + sin(_time * 3.0) * 0.025
		var span_x: float = w * 0.44 * pulse

		# Ailes gauche & droite (forme large à mi-parcours puis effilée en pointe)
		for side: float in [-1.0, 1.0]:
			var wing_pts := PackedVector2Array([
				hub + Vector2(side * 6.0, -2.0),
				hub + Vector2(side * span_x * 0.30, -14.0),
				hub + Vector2(side * span_x * 0.46, -18.0),
				hub + Vector2(side * span_x * 0.72, -16.0),
				hub + Vector2(side * span_x, -26.0),
				hub + Vector2(side * span_x * 0.74, -8.0),
				hub + Vector2(side * span_x * 0.44, 1.0),
				hub + Vector2(side * span_x * 0.24, 2.0),
				hub + Vector2(side * 6.0, 4.0)
			])
			draw_colored_polygon(wing_pts, Color(0.86, 0.14, 0.24, 0.36))
			_draw_closed_poly(wing_pts, Color(1.0, 0.26, 0.34, 0.88), 4.2)
			_draw_closed_poly(wing_pts, Color(1.0, 0.62, 0.32, 0.92), 2.2)
			_draw_closed_poly(wing_pts, Color(1.0, 0.95, 0.80, 0.95), 1.0)

			# Veines d'énergie dorées dans l'aile
			var vein_a := PackedVector2Array([
				hub + Vector2(side * 12.0, 0.0),
				hub + Vector2(side * span_x * 0.24, -6.0),
				hub + Vector2(side * span_x * 0.34, -10.0)
			])
			var vein_b := PackedVector2Array([
				hub + Vector2(side * span_x * 0.50, -9.0),
				hub + Vector2(side * span_x * 0.68, -13.0),
				hub + Vector2(side * span_x * 0.88, -21.0)
			])
			draw_polyline(vein_a, Color(1.0, 0.88, 0.60, 0.85), 1.3, true)
			draw_polyline(vein_b, Color(1.0, 0.88, 0.60, 0.85), 1.2, true)
			draw_line(
				hub + Vector2(side * span_x * 0.52, -7.0),
				hub + Vector2(side * span_x * 0.64, -4.0),
				Color(1.0, 0.82, 0.52, 0.72),
				1.1,
				true
			)

			# Glyphes iconiques : cercle flanqué de deux triangles (◁ O ▷)
			var glyph_c: Vector2 = hub + Vector2(side * span_x * 0.42, -8.0)
			draw_circle(glyph_c, 6.2, Color(0.18, 0.05, 0.14, 0.55))
			draw_arc(glyph_c, 6.2, 0.0, TAU, 20, Color(1.0, 0.92, 0.68, 0.95), 1.6, true)
			draw_arc(glyph_c, 4.2, 0.0, TAU, 16, Color(1.0, 0.35, 0.40, 0.80), 1.0, true)
			for tri_dir: float in [-1.0, 1.0]:
				var tx: float = glyph_c.x + tri_dir * 8.2
				var tri := PackedVector2Array([
					Vector2(tx, glyph_c.y - 3.2),
					Vector2(tx, glyph_c.y + 3.2),
					Vector2(tx + tri_dir * 5.2, glyph_c.y)
				])
				draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), Color(1.0, 0.92, 0.68, 0.92), 1.3, true)

		# Flèche verticale supérieure (losange effilé au-dessus de la tête)
		var top_tip: float = maxf(hub.y - h * 0.30 * pulse, 6.0)
		var upper_spire := PackedVector2Array([
			hub + Vector2(0.0, -14.5),
			hub + Vector2(-5.5, -24.5),
			Vector2(hub.x, top_tip),
			hub + Vector2(5.5, -24.5)
		])
		draw_colored_polygon(upper_spire, Color(1.0, 0.32, 0.36, 0.45))
		_draw_closed_poly(upper_spire, Color(1.0, 0.28, 0.36, 0.90), 3.4)
		_draw_closed_poly(upper_spire, Color(1.0, 0.94, 0.80, 0.96), 1.3)
		draw_line(hub + Vector2(0.0, -16.5), Vector2(hub.x, top_tip + 4.0), Color(1.0, 0.96, 0.86, 0.85), 1.2, true)

		# Grande lance verticale inférieure descendant vers la mer rouge
		var bot_tip: float = minf(hub.y + h * 0.50 * pulse, h - 10.0)
		var mid_y: float = lerpf(hub.y + 24.5, bot_tip, 0.46)
		var lower_spire := PackedVector2Array([
			hub + Vector2(0.0, 24.5),
			Vector2(hub.x - 6.5, mid_y),
			Vector2(hub.x, bot_tip),
			Vector2(hub.x + 6.5, mid_y)
		])
		draw_colored_polygon(lower_spire, Color(1.0, 0.32, 0.36, 0.45))
		_draw_closed_poly(lower_spire, Color(1.0, 0.28, 0.36, 0.92), 3.6)
		_draw_closed_poly(lower_spire, Color(1.0, 0.94, 0.80, 0.96), 1.3)
		draw_line(hub + Vector2(0.0, 27.0), Vector2(hub.x, bot_tip - 4.0), Color(1.0, 0.96, 0.86, 0.85), 1.3, true)

	func _draw_closed_poly(pts: PackedVector2Array, col: Color, width: float) -> void:
		if pts.size() < 2:
			return
		var loop := PackedVector2Array(pts)
		loop.append(pts[0])
		draw_polyline(loop, col, width, true)

	func _draw_center_mecha(hub: Vector2) -> void:
		var rim_col := Color(1.0, 0.44, 0.22, 0.88)
		var dark_charcoal := Color("#181224")
		var purple_main := Color("#583294")
		var purple_shade := Color("#30175A")
		var neon_green := Color("#4BE842")

		# Halo cramoisi-doré derrière la silhouette
		draw_circle(hub, 16.0, Color(1.0, 0.42, 0.22, 0.28))
		draw_circle(hub, 8.5, Color(1.0, 0.90, 0.72, 0.42))

		# 1. Bras fins effilés + mains sculptées en croix
		for side: float in [-1.0, 1.0]:
			# Épaule arrondie + biceps musculaire sombre
			draw_circle(hub + Vector2(side * 4.6, -2.2), 1.8, purple_main)
			var bicep := PackedVector2Array([
				hub + Vector2(side * 4.6, -3.2),
				hub + Vector2(side * 10.6, -1.9),
				hub + Vector2(side * 10.5, -0.3),
				hub + Vector2(side * 4.4, -0.8)
			])
			draw_colored_polygon(bicep, dark_charcoal)
			# Avant-bras gantelet effilé violet + manchette vert néon
			var forearm := PackedVector2Array([
				hub + Vector2(side * 10.4, -2.2),
				hub + Vector2(side * 16.6, -0.9),
				hub + Vector2(side * 16.5, 0.5),
				hub + Vector2(side * 10.4, 0.1)
			])
			draw_colored_polygon(forearm, purple_main)
			draw_line(hub + Vector2(side * 15.6, -0.9), hub + Vector2(side * 15.6, 0.6), neon_green, 0.9, true)
			# Paume + pouce + doigts courbés
			var palm := PackedVector2Array([
				hub + Vector2(side * 16.5, -0.9),
				hub + Vector2(side * 18.0, -0.5),
				hub + Vector2(side * 17.8, 0.6),
				hub + Vector2(side * 16.4, 0.5)
			])
			draw_colored_polygon(palm, dark_charcoal)
			draw_line(hub + Vector2(side * 17.2, -0.6), hub + Vector2(side * 18.4, -1.9), purple_main, 0.85, true)
			for f_ang: float in [-0.28, -0.05, 0.18, 0.42]:
				var f_base: Vector2 = hub + Vector2(side * 17.8, 0.0)
				var f_tip: Vector2 = f_base + Vector2(side * 2.4 * cos(f_ang), 2.4 * sin(f_ang))
				draw_line(f_base, f_tip, purple_main, 0.8, true)
			draw_line(hub + Vector2(side * 4.6, -3.2), hub + Vector2(side * 16.6, -0.9), rim_col, 0.8, true)

		# 2. Jambes longues et athlétiques (~52% de la hauteur, de +4.8 à +23.5)
		for side: float in [-1.0, 1.0]:
			# Cuisse sculptée (sombre interne + plaque violette externe)
			var thigh := PackedVector2Array([
				hub + Vector2(side * 0.6, 4.8),
				hub + Vector2(side * 2.9, 4.6),
				hub + Vector2(side * 3.4, 8.6),
				hub + Vector2(side * 2.8, 12.8),
				hub + Vector2(side * 1.4, 12.8),
				hub + Vector2(side * 0.8, 8.5)
			])
			draw_colored_polygon(thigh, dark_charcoal)
			var thigh_plate := PackedVector2Array([
				hub + Vector2(side * 2.0, 4.8),
				hub + Vector2(side * 2.9, 4.7),
				hub + Vector2(side * 3.3, 8.6),
				hub + Vector2(side * 2.7, 12.2),
				hub + Vector2(side * 1.9, 12.2)
			])
			draw_colored_polygon(thigh_plate, purple_main)
			# Mollet élancé + plaque tibiale + pied arqué pointé vers le bas
			var calf := PackedVector2Array([
				hub + Vector2(side * 1.4, 12.8),
				hub + Vector2(side * 2.8, 12.8),
				hub + Vector2(side * 3.1, 16.2),
				hub + Vector2(side * 2.3, 20.6),
				hub + Vector2(side * 3.2, 23.2),
				hub + Vector2(side * 1.9, 23.5),
				hub + Vector2(side * 1.3, 20.4),
				hub + Vector2(side * 1.1, 16.0)
			])
			draw_colored_polygon(calf, purple_shade)
			draw_line(hub + Vector2(side * 2.4, 14.0), hub + Vector2(side * 2.2, 19.6), neon_green, 0.75, true)
			# Genouillère chevron pointue + filet vert néon
			var knee := PackedVector2Array([
				hub + Vector2(side * 1.3, 12.0),
				hub + Vector2(side * 2.3, 10.9),
				hub + Vector2(side * 3.4, 12.0),
				hub + Vector2(side * 2.5, 14.0)
			])
			draw_colored_polygon(knee, purple_main)
			draw_line(hub + Vector2(side * 1.6, 12.1), hub + Vector2(side * 2.3, 11.4), neon_green, 0.75, true)
			draw_line(hub + Vector2(side * 2.9, 4.7), hub + Vector2(side * 3.2, 23.0), rim_col, 0.8, true)

		# 3. Torse en V compact + taille courbe de guêpe + hanches
		var waist_body := PackedVector2Array([
			hub + Vector2(-4.8, -3.6),
			hub + Vector2(4.8, -3.6),
			hub + Vector2(2.6, 0.4),
			hub + Vector2(1.4, 2.2),
			hub + Vector2(1.5, 4.2),
			hub + Vector2(2.8, 5.2),
			hub + Vector2(0.0, 6.4),
			hub + Vector2(-2.8, 5.2),
			hub + Vector2(-1.5, 4.2),
			hub + Vector2(-1.4, 2.2),
			hub + Vector2(-2.6, 0.4)
		])
		draw_colored_polygon(waist_body, dark_charcoal)
		var chest_armor := PackedVector2Array([
			hub + Vector2(-4.7, -3.5),
			hub + Vector2(4.7, -3.5),
			hub + Vector2(2.8, 0.3),
			hub + Vector2(0.0, 1.0),
			hub + Vector2(-2.8, 0.3)
		])
		draw_colored_polygon(chest_armor, purple_main)
		# Pectoraux en V vert néon fins + noyau cramoisi discret
		draw_line(hub + Vector2(-3.8, -2.5), hub + Vector2(-0.7, -0.3), neon_green, 0.95, true)
		draw_line(hub + Vector2(3.8, -2.5), hub + Vector2(0.7, -0.3), neon_green, 0.95, true)
		draw_circle(hub + Vector2(0.0, -0.6), 0.85, Color("#E62838"))
		# Plaques abdominales courbes + hanches
		draw_line(hub + Vector2(-1.5, 2.0), hub + Vector2(1.5, 2.0), purple_shade, 0.85, true)
		draw_line(hub + Vector2(-1.3, 3.2), hub + Vector2(1.3, 3.2), purple_shade, 0.85, true)
		var pelvis := PackedVector2Array([
			hub + Vector2(-2.4, 4.8),
			hub + Vector2(2.4, 4.8),
			hub + Vector2(0.0, 6.4)
		])
		draw_colored_polygon(pelvis, purple_main)

		# 4. Pylônes d'épaules élancés (violet dominant + FIN liseré ambre-orange + bandes hautes)
		for side: float in [-1.0, 1.0]:
			var pylon := PackedVector2Array([
				hub + Vector2(side * 3.5, -2.2),
				hub + Vector2(side * 4.4, -12.6),
				hub + Vector2(side * 6.4, -13.4),
				hub + Vector2(side * 6.6, -11.4),
				hub + Vector2(side * 5.2, -1.6)
			])
			draw_colored_polygon(pylon, purple_main)
			var pylon_shade := PackedVector2Array([
				hub + Vector2(side * 3.5, -2.2),
				hub + Vector2(side * 4.4, -12.6),
				hub + Vector2(side * 5.0, -12.2),
				hub + Vector2(side * 4.2, -2.0)
			])
			draw_colored_polygon(pylon_shade, purple_shade)
			# Fin liseré ambre-orange sur la tranche externe + fines bandes blanche/verte en haut
			draw_line(hub + Vector2(side * 6.1, -11.0), hub + Vector2(side * 5.0, -2.4), Color("#F2941D"), 0.75, true)
			draw_line(hub + Vector2(side * 4.5, -10.8), hub + Vector2(side * 6.4, -11.2), Color.WHITE, 0.7, true)
			draw_line(hub + Vector2(side * 4.5, -9.8), hub + Vector2(side * 6.3, -10.2), neon_green, 0.7, true)
			_draw_closed_poly(pylon, rim_col, 0.75)

		# 5. Petite tête anguleuse acérée (1/9 de la hauteur) + arcade en V + fine corne frontale
		var neck := PackedVector2Array([
			hub + Vector2(-0.9, -4.4),
			hub + Vector2(0.9, -4.4),
			hub + Vector2(1.2, -3.2),
			hub + Vector2(-1.2, -3.2)
		])
		draw_colored_polygon(neck, dark_charcoal)
		var head := PackedVector2Array([
			hub + Vector2(-1.7, -7.2),
			hub + Vector2(0.0, -8.3),
			hub + Vector2(1.7, -7.2),
			hub + Vector2(1.3, -4.7),
			hub + Vector2(0.0, -3.7),
			hub + Vector2(-1.3, -4.7)
		])
		draw_colored_polygon(head, purple_main)
		_draw_closed_poly(head, rim_col, 0.75)
		# Arcade sourcilière sombre en V + yeux amandés fins + pointe de menton vert néon
		draw_line(hub + Vector2(-1.3, -6.5), hub + Vector2(0.0, -5.8), purple_shade, 0.9, true)
		draw_line(hub + Vector2(1.3, -6.5), hub + Vector2(0.0, -5.8), purple_shade, 0.9, true)
		draw_line(hub + Vector2(-1.2, -6.1), hub + Vector2(-0.4, -5.8), Color("#FFF08A"), 0.85, true)
		draw_line(hub + Vector2(1.2, -6.1), hub + Vector2(0.4, -5.8), Color("#FFF08A"), 0.85, true)
		draw_line(hub + Vector2(-0.4, -4.1), hub + Vector2(0.0, -3.7), neon_green, 0.7, true)
		draw_line(hub + Vector2(0.4, -4.1), hub + Vector2(0.0, -3.7), neon_green, 0.7, true)
		# Fine corne frontale recourbée
		var horn := PackedVector2Array([
			hub + Vector2(-0.55, -7.8),
			hub + Vector2(0.0, -13.6),
			hub + Vector2(0.55, -7.8)
		])
		draw_colored_polygon(horn, purple_main)
		draw_line(hub + Vector2(0.0, -8.0), hub + Vector2(0.0, -13.0), neon_green, 0.65, true)
		_draw_closed_poly(horn, rim_col, 0.65)


class _CrimsonFeatureIcon extends Control:
	var _kind: String = "wings"

	func _init(kind: String = "wings") -> void:
		_kind = kind

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		if _kind == "wings":
			# Mini Croix Ailée de lumière
			draw_circle(c, 11.0, Color(1.0, 0.25, 0.30, 0.20))
			var w_pts := PackedVector2Array([
				c + Vector2(-13.0, -4.0),
				c + Vector2(0.0, 0.0),
				c + Vector2(13.0, -4.0),
				c + Vector2(0.0, 2.5)
			])
			draw_colored_polygon(w_pts, CrimsonSummaryOverlay.COLOR_CRIMSON_BRIGHT)
			draw_line(c + Vector2(0.0, -11.0), c + Vector2(0.0, 11.0), CrimsonSummaryOverlay.COLOR_GOLD, 2.8, true)
			draw_line(c + Vector2(-12.0, -3.0), c + Vector2(12.0, -3.0), CrimsonSummaryOverlay.COLOR_CREAM_GOLD, 1.4, true)
			draw_line(c + Vector2(0.0, -10.0), c + Vector2(0.0, 10.0), CrimsonSummaryOverlay.COLOR_WHITE_WARM, 1.1, true)
		elif _kind == "sea":
			# Vagues cramoisies de la mer de LCL
			draw_circle(c, 11.5, Color("#8A111C"))
			draw_arc(c + Vector2(-4.0, 2.0), 6.0, PI * 1.05, PI * 1.95, 10, CrimsonSummaryOverlay.COLOR_CRIMSON_BRIGHT, 2.2, true)
			draw_arc(c + Vector2(4.0, 2.0), 6.0, PI * 0.05, PI * 0.95, 10, CrimsonSummaryOverlay.COLOR_LCL_ORANGE, 2.2, true)
			draw_line(c + Vector2(-9.0, 7.0), c + Vector2(9.0, 7.0), CrimsonSummaryOverlay.COLOR_CREAM_GOLD, 1.6, true)
		else:
			# Orbe d'âme LCL s'évanouissant
			draw_circle(c, 10.5, Color(1.0, 0.54, 0.17, 0.22))
			draw_circle(c, 6.2, CrimsonSummaryOverlay.COLOR_LCL_ORANGE)
			draw_circle(c, 3.2, CrimsonSummaryOverlay.COLOR_CREAM_GOLD)
			draw_circle(c + Vector2(-5.5, -6.5), 1.8, Color(1.0, 0.85, 0.65, 0.70))
			draw_circle(c + Vector2(6.0, -4.5), 1.5, Color(1.0, 0.40, 0.48, 0.75))


class _SoulOrbOverlay extends Control:
	var _orbs: Array[Dictionary] = []

	func _init() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 6221997
		for _i: int in range(24):
			_orbs.append({
				"u": rng.randf_range(0.02, 0.98),
				"v": rng.randf_range(0.0, 1.0),
				"r": rng.randf_range(2.0, 4.2),
				"speed_v": rng.randf_range(0.04, 0.10),
				"sway": rng.randf_range(0.006, 0.018),
				"phase": rng.randf_range(0.0, TAU),
				"crimson": rng.randf() < 0.5
			})

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		for o: Dictionary in _orbs:
			var nv: float = float(o["v"]) - float(o["speed_v"]) * delta
			if nv < -0.03:
				nv = 1.03
			o["v"] = nv
			o["phase"] = float(o["phase"]) + delta * 2.0
		queue_redraw()

	func _draw() -> void:
		for o: Dictionary in _orbs:
			var u: float = float(o["u"]) + sin(float(o["phase"])) * float(o["sway"])
			var pos := Vector2(u * size.x, float(o["v"]) * size.y)
			var r: float = float(o["r"])
			var col: Color = CrimsonSummaryOverlay.COLOR_CRIMSON_BRIGHT if bool(o["crimson"]) else CrimsonSummaryOverlay.COLOR_LCL_ORANGE
			draw_circle(pos, r * 1.8, Color(col.r, col.g, col.b, 0.16))
			draw_circle(pos, r, Color(col.r, col.g, col.b, 0.65))
