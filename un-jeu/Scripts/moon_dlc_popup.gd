class_name MoonDlcPopup
extends CanvasLayer

signal replay_requested
signal main_menu_requested

const FONT_BALOO_PATH := "res://Fonts/Baloo2-VariableFont_wght.ttf"
const FONT_FREDOKA_PATH := "res://Fonts/Fredoka-VariableFont_wdth,wght.ttf"
const SFX_OPEN_PATH := "res://Assets/SFX/open_menu.mp3"
const SFX_CLICK_PATH := "res://Assets/SFX/object_select.mp3"

# Palette officielle UniverCity (vert forêt, crème doré, orange vif, violet spatial)
const COLOR_SPACE_BG := Color(0.05, 0.08, 0.12, 0.84)
const COLOR_FOREST_DARK := Color("#1C3D23")
const COLOR_FOREST_MID := Color("#2E6A3A")
const COLOR_FOREST_LIGHT := Color("#3B7F48")
const COLOR_FOREST_OUTLINE := Color("#102615")
const COLOR_CREAM_GOLD := Color("#FFEAA2")
const COLOR_GOLD := Color("#FFD152")
const COLOR_ORANGE := Color("#FCA31A")
const COLOR_ORANGE_DARK := Color("#B86606")
const COLOR_PURPLE := Color("#8775D0")
const COLOR_PURPLE_DARK := Color("#54439B")
const COLOR_WHITE_WARM := Color("#FFFBF0")
const COLOR_MINT_SOFT := Color("#D6EED9")

const CARD_TARGET_WIDTH := 700.0
const CARD_MIN_WIDTH := 480.0
const ILLUSTRATION_HEIGHT := 146.0
const BUY_BUTTON_WIDTH := 448.0
const BUY_BUTTON_HEIGHT := 50.0

const GAG_BUTTON_QUIPS: Array[String] = [
	"PAIEMENT REFUSÉ PAR LA LUNE !",
	"TOUJOURS GRATUIT, PROMIS !",
	"CARTE BANCAIRE MISE EN ORBITE !",
	"ALLEZ, RELANCEZ PLUTÔT UNE PARTIE !"
]

var _ui_built: bool = false
var _pending_show_anim: bool = false
var _gag_triggered: bool = false
var _gag_click_count: int = 0

var _font_title: Font
var _font_bold: Font
var _font_body: Font
var _font_body_bold: Font

var _root: Control
var _backdrop: _SpaceBackdrop
var _center: CenterContainer
var _card: _CardDecoPanel
var _illustration: _MoonSceneIllustration
var _stats_panel: PanelContainer
var _stats_label: Label
var _buy_holder: Control
var _buy_button: Button
var _fine_print_label: Label
var _gag_banner: PanelContainer
var _gag_banner_label: Label
var _replay_button: Button
var _main_menu_button: Button
var _confetti: _ConfettiOverlay

var _sfx_open: AudioStreamPlayer
var _sfx_click: AudioStreamPlayer

var _show_tween: Tween
var _gag_tween: Tween
var _banner_tween: Tween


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

	_reset_gag_state()
	_update_stats_display(stats)
	_update_responsive_width()

	if _confetti:
		_confetti.clear_particles()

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
	_root.name = "MoonDlcRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	_backdrop = _SpaceBackdrop.new()
	_backdrop.name = "SpaceBackdrop"
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_backdrop)

	_center = CenterContainer.new()
	_center.name = "CenterContainer"
	_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_center.mouse_filter = Control.MOUSE_FILTER_PASS
	_root.add_child(_center)

	_card = _CardDecoPanel.new()
	_card.name = "DlcCard"
	_card.custom_minimum_size = Vector2(CARD_TARGET_WIDTH, 0.0)
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_card.resized.connect(_on_card_resized)
	_center.add_child(_card)

	var vbox := VBoxContainer.new()
	vbox.name = "CardVBox"
	vbox.add_theme_constant_override("separation", 8)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_card.add_child(vbox)

	# 1. Ruban / Badge doré exclusif
	vbox.add_child(_build_ribbon_badge())

	# 2. Illustration vectorielle procédurale (Terre + Fusée + Lune + Drapeau)
	_illustration = _MoonSceneIllustration.new()
	_illustration.name = "MoonIllustration"
	_illustration.custom_minimum_size = Vector2(620.0, ILLUSTRATION_HEIGHT)
	_illustration.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_illustration.clip_contents = true
	vbox.add_child(_illustration)

	# 3. Titre principal & accroche satirique
	var title_box := VBoxContainer.new()
	title_box.add_theme_constant_override("separation", 2)
	vbox.add_child(title_box)

	var title_label := Label.new()
	title_label.name = "TitleLabel"
	title_label.text = "UNIVERCITY : OBJECTIF LUNE !"
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_label.add_theme_font_override("font", _font_title)
	title_label.add_theme_font_size_override("font_size", 31)
	title_label.add_theme_color_override("font_color", COLOR_WHITE_WARM)
	title_label.add_theme_color_override("font_outline_color", COLOR_FOREST_OUTLINE)
	title_label.add_theme_constant_override("outline_size", 8)
	title_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.42))
	title_label.add_theme_constant_override("shadow_offset_x", 0)
	title_label.add_theme_constant_override("shadow_offset_y", 3)
	title_box.add_child(title_label)

	var tagline_label := Label.new()
	tagline_label.name = "TaglineLabel"
	tagline_label.text = "La Terre n'a pas survécu... Heureusement, la Lune est encore intacte !"
	tagline_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tagline_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tagline_label.add_theme_font_override("font", _font_body)
	tagline_label.add_theme_font_size_override("font_size", 15)
	tagline_label.add_theme_color_override("font_color", COLOR_CREAM_GOLD)
	title_box.add_child(tagline_label)

	# 4. Trois fonctionnalités parodiques du DLC en cartes compactes
	vbox.add_child(_build_features_row())

	# 5. Ligne de résumé de partie (optionnelle selon stats)
	vbox.add_child(_build_stats_bar())

	# 6. Bouton d'achat bidon + zone de révélation du gag
	vbox.add_child(_build_fake_buy_section())

	# 7. Boutons d'action fonctionnels (Rejouer / Menu principal)
	var hint_label := Label.new()
	hint_label.name = "OtherEndingsHintLabel"
	hint_label.text = "Psst... d'autres fins sont possibles..."
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_label.add_theme_font_override("font", _font_body)
	hint_label.add_theme_font_size_override("font_size", 12)
	hint_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.64, 0.84))
	vbox.add_child(hint_label)

	vbox.add_child(_build_action_buttons_row())

	# Calque de confettis par-dessus la carte (pour le gag)
	_confetti = _ConfettiOverlay.new()
	_confetti.name = "ConfettiOverlay"
	_confetti.set_anchors_preset(Control.PRESET_FULL_RECT)
	_confetti.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_confetti)


func _build_ribbon_badge() -> Control:
	var badge := PanelContainer.new()
	badge.name = "DlcRibbonBadge"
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
	badge_style.content_margin_left = 16.0
	badge_style.content_margin_right = 16.0
	badge_style.content_margin_top = 3.0
	badge_style.content_margin_bottom = 3.0
	badge_style.shadow_color = Color(0.0, 0.0, 0.0, 0.25)
	badge_style.shadow_size = 4
	badge_style.shadow_offset = Vector2(0.0, 2.0)
	badge.add_theme_stylebox_override("panel", badge_style)

	var label := Label.new()
	label.text = "NOUVEAU DLC • EXCLUSIVITÉ SPATIALE"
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
			"kind": "office",
			"title": "Bureaux ennuyeux",
			"subtitle": "en apesanteur",
			"accent": Color("#5BB3E8")
		},
		{
			"kind": "farm",
			"title": "Fermes lunaires",
			"subtitle": "sans oxygène",
			"accent": COLOR_ORANGE
		},
		{
			"kind": "lab",
			"title": "Labos sans saveur",
			"subtitle": "en plein cratère",
			"accent": COLOR_PURPLE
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
	style.bg_color = Color(0.08, 0.20, 0.11, 0.92)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 3
	style.border_color = Color(accent.r, accent.g, accent.b, 0.85)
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

	var icon := _FeatureIcon.new(icon_kind)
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
	style.bg_color = Color(0.08, 0.18, 0.10, 0.88)
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = Color(0.32, 0.62, 0.37, 0.7)
	style.corner_radius_top_left = 12
	style.corner_radius_top_right = 12
	style.corner_radius_bottom_right = 12
	style.corner_radius_bottom_left = 12
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 4.0
	style.content_margin_bottom = 4.0
	_stats_panel.add_theme_stylebox_override("panel", style)

	_stats_label = Label.new()
	_stats_label.name = "RunStatsLabel"
	_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats_label.add_theme_font_override("font", _font_body)
	_stats_label.add_theme_font_size_override("font_size", 13)
	_stats_label.add_theme_color_override("font_color", COLOR_MINT_SOFT)
	_stats_panel.add_child(_stats_label)

	return _stats_panel


func _build_fake_buy_section() -> Control:
	var section := VBoxContainer.new()
	section.name = "FakeBuySection"
	section.add_theme_constant_override("separation", 6)
	section.alignment = BoxContainer.ALIGNMENT_CENTER

	# Conteneur neutre permettant le secouage horizontal sans conflit avec VBoxContainer
	_buy_holder = Control.new()
	_buy_holder.name = "BuyButtonHolder"
	_buy_holder.custom_minimum_size = Vector2(BUY_BUTTON_WIDTH, BUY_BUTTON_HEIGHT)
	_buy_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_buy_holder.resized.connect(_center_buy_button)
	section.add_child(_buy_holder)

	_buy_button = Button.new()
	_buy_button.name = "FakeBuyButton"
	_buy_button.text = "PRÉCOMMANDER LE DLC — 99,99 €"
	_buy_button.custom_minimum_size = Vector2(BUY_BUTTON_WIDTH, BUY_BUTTON_HEIGHT)
	_buy_button.size = Vector2(BUY_BUTTON_WIDTH, BUY_BUTTON_HEIGHT)
	_buy_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_buy_button.add_theme_font_override("font", _font_title)
	_buy_button.add_theme_font_size_override("font_size", 19)
	_apply_buy_button_golden_style()
	_buy_button.pressed.connect(_on_fake_buy_pressed)
	_buy_holder.add_child(_buy_button)
	_center_buy_button()

	_fine_print_label = Label.new()
	_fine_print_label.name = "FinePrintLabel"
	_fine_print_label.text = "* Combinaison spatiale et oxygène vendus séparément (49,99 €)."
	_fine_print_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fine_print_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_fine_print_label.add_theme_font_override("font", _font_body)
	_fine_print_label.add_theme_font_size_override("font_size", 12)
	_fine_print_label.add_theme_color_override("font_color", Color(0.82, 0.92, 0.83, 0.78))
	section.add_child(_fine_print_label)

	_gag_banner = PanelContainer.new()
	_gag_banner.name = "GagRevealBanner"
	_gag_banner.visible = false
	_gag_banner.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var gag_style := StyleBoxFlat.new()
	gag_style.bg_color = Color(0.32, 0.25, 0.62, 0.96)
	gag_style.border_width_left = 2
	gag_style.border_width_top = 2
	gag_style.border_width_right = 2
	gag_style.border_width_bottom = 3
	gag_style.border_color = COLOR_CREAM_GOLD
	gag_style.corner_radius_top_left = 14
	gag_style.corner_radius_top_right = 14
	gag_style.corner_radius_bottom_right = 14
	gag_style.corner_radius_bottom_left = 14
	gag_style.content_margin_left = 14.0
	gag_style.content_margin_right = 14.0
	gag_style.content_margin_top = 6.0
	gag_style.content_margin_bottom = 6.0
	_gag_banner.add_theme_stylebox_override("panel", gag_style)

	_gag_banner_label = Label.new()
	_gag_banner_label.name = "GagRevealLabel"
	_gag_banner_label.text = "Poisson spatial ! C'est un faux DLC — merci d'avoir joué à UniverCity !"
	_gag_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gag_banner_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_gag_banner_label.add_theme_font_override("font", _font_body_bold)
	_gag_banner_label.add_theme_font_size_override("font_size", 14)
	_gag_banner_label.add_theme_color_override("font_color", COLOR_WHITE_WARM)
	_gag_banner.add_child(_gag_banner_label)

	section.add_child(_gag_banner)

	return section


func _build_action_buttons_row() -> Control:
	var row := HBoxContainer.new()
	row.name = "ActionButtonsRow"
	row.add_theme_constant_override("separation", 18)
	row.alignment = BoxContainer.ALIGNMENT_CENTER

	_replay_button = Button.new()
	_replay_button.name = "ReplayButton"
	_replay_button.text = "Rejouer"
	_replay_button.custom_minimum_size = Vector2(212.0, 46.0)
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
	_main_menu_button.custom_minimum_size = Vector2(212.0, 46.0)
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


func _apply_buy_button_golden_style() -> void:
	_apply_cartoon_pill_button(
		_buy_button,
		COLOR_ORANGE,
		COLOR_CREAM_GOLD,
		COLOR_ORANGE_DARK,
		COLOR_FOREST_OUTLINE,
		24
	)


func _apply_buy_button_gag_style() -> void:
	_apply_cartoon_pill_button(
		_buy_button,
		COLOR_PURPLE,
		Color("#6AD17E"),
		COLOR_PURPLE_DARK,
		COLOR_WHITE_WARM,
		25
	)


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
		_stats_label.text = "Bilan terrestre  •  " + "  •  ".join(parts)
		_stats_panel.visible = true


func _reset_gag_state() -> void:
	_gag_triggered = false
	_gag_click_count = 0
	if is_instance_valid(_buy_button):
		_buy_button.text = "PRÉCOMMANDER LE DLC — 99,99 €"
		_buy_button.rotation = 0.0
		_buy_button.scale = Vector2.ONE
		_apply_buy_button_golden_style()
		_center_buy_button()
	if is_instance_valid(_fine_print_label):
		_fine_print_label.visible = true
		_fine_print_label.modulate = Color.WHITE
	if is_instance_valid(_gag_banner):
		_gag_banner.visible = false
		_gag_banner.modulate = Color.WHITE
		_gag_banner.scale = Vector2.ONE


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


func _on_fake_buy_pressed() -> void:
	_play_sfx(_sfx_click)

	var quip_index: int = _gag_click_count % GAG_BUTTON_QUIPS.size()
	_gag_click_count += 1
	_buy_button.text = GAG_BUTTON_QUIPS[quip_index]

	if not _gag_triggered:
		_gag_triggered = true
		_apply_buy_button_gag_style()
		_reveal_gag_banner()

	_play_buy_button_shake()

	if is_instance_valid(_confetti) and is_instance_valid(_buy_button):
		var origin: Vector2 = _buy_button.get_global_rect().get_center()
		_confetti.burst(origin)


func _play_buy_button_shake() -> void:
	if not is_instance_valid(_buy_button) or not is_instance_valid(_buy_holder):
		return
	if _gag_tween and _gag_tween.is_valid():
		_gag_tween.kill()

	_center_buy_button()
	var base_x: float = _buy_button.position.x
	_buy_button.pivot_offset = _buy_button.size * 0.5

	_gag_tween = create_tween()
	_gag_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_gag_tween.tween_property(_buy_button, "position:x", base_x - 13.0, 0.045).set_trans(Tween.TRANS_SINE)
	_gag_tween.parallel().tween_property(_buy_button, "rotation", -0.025, 0.045)
	_gag_tween.tween_property(_buy_button, "position:x", base_x + 12.0, 0.055).set_trans(Tween.TRANS_SINE)
	_gag_tween.parallel().tween_property(_buy_button, "rotation", 0.025, 0.055)
	_gag_tween.tween_property(_buy_button, "position:x", base_x - 8.0, 0.05).set_trans(Tween.TRANS_SINE)
	_gag_tween.parallel().tween_property(_buy_button, "rotation", -0.015, 0.05)
	_gag_tween.tween_property(_buy_button, "position:x", base_x + 5.0, 0.045).set_trans(Tween.TRANS_SINE)
	_gag_tween.parallel().tween_property(_buy_button, "rotation", 0.010, 0.045)
	_gag_tween.tween_property(_buy_button, "position:x", base_x, 0.05).set_trans(Tween.TRANS_SINE)
	_gag_tween.parallel().tween_property(_buy_button, "rotation", 0.0, 0.05)


func _reveal_gag_banner() -> void:
	if not is_instance_valid(_gag_banner):
		return
	if _banner_tween and _banner_tween.is_valid():
		_banner_tween.kill()

	if is_instance_valid(_fine_print_label):
		_fine_print_label.visible = false

	_gag_banner.visible = true
	_gag_banner.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_gag_banner.scale = Vector2(0.92, 0.92)
	_gag_banner.pivot_offset = _gag_banner.get_combined_minimum_size() * 0.5

	_banner_tween = create_tween()
	_banner_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_banner_tween.set_parallel(true)
	_banner_tween.tween_property(_gag_banner, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_banner_tween.tween_property(_gag_banner, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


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
	if is_instance_valid(_buy_holder) and is_instance_valid(_buy_button):
		var btn_w: float = minf(BUY_BUTTON_WIDTH, maxf(target_w - 80.0, 320.0))
		_buy_holder.custom_minimum_size = Vector2(btn_w, BUY_BUTTON_HEIGHT)
		_buy_button.custom_minimum_size = Vector2(btn_w, BUY_BUTTON_HEIGHT)
		_buy_button.size = Vector2(btn_w, BUY_BUTTON_HEIGHT)
		_center_buy_button()


func _center_buy_button() -> void:
	if not is_instance_valid(_buy_holder) or not is_instance_valid(_buy_button):
		return
	var btn_w: float = _buy_button.custom_minimum_size.x
	var btn_h: float = _buy_button.custom_minimum_size.y
	var holder_w: float = maxf(_buy_holder.size.x, btn_w)
	_buy_button.size = Vector2(btn_w, btn_h)
	_buy_button.position = Vector2((holder_w - btn_w) * 0.5, 0.0)
	_buy_button.pivot_offset = Vector2(btn_w * 0.5, btn_h * 0.5)


func _on_card_resized() -> void:
	if is_instance_valid(_card):
		_card.pivot_offset = _card.size * 0.5
	if is_instance_valid(_gag_banner):
		_gag_banner.pivot_offset = _gag_banner.size * 0.5


func _kill_tweens() -> void:
	if _show_tween and _show_tween.is_valid():
		_show_tween.kill()
	if _gag_tween and _gag_tween.is_valid():
		_gag_tween.kill()
	if _banner_tween and _banner_tween.is_valid():
		_banner_tween.kill()


# =============================================================================
# Sous-classes visuelles procédurales (100 % vecteurs natifs, zéro shader)
# =============================================================================

class _SpaceBackdrop extends Control:
	var _time: float = 0.0
	var _stars: Array[Dictionary] = []

	func _init() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 20420615
		var palette: Array[Color] = [
			Color("#FFFBF0"),
			Color("#FFEAA2"),
			Color("#C9BFF2"),
			Color("#A2E3F5")
		]
		for _i: int in range(78):
			_stars.append({
				"u": rng.randf_range(0.015, 0.985),
				"v": rng.randf_range(0.02, 0.98),
				"radius": rng.randf_range(1.1, 2.8),
				"speed": rng.randf_range(1.4, 3.8),
				"phase": rng.randf_range(0.0, TAU),
				"sparkle": rng.randf() < 0.24,
				"color": palette[rng.randi() % palette.size()]
			})

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_time += delta
		queue_redraw()

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		draw_rect(rect, MoonDlcPopup.COLOR_SPACE_BG, true)

		# Halo cosmique discret derrière la carte
		var center: Vector2 = size * 0.5
		var glow_r: float = minf(size.x, size.y) * 0.58
		draw_circle(center + Vector2(-90.0, -40.0), glow_r * 0.72, Color(0.53, 0.46, 0.82, 0.07))
		draw_circle(center + Vector2(110.0, 50.0), glow_r * 0.62, Color(0.18, 0.42, 0.23, 0.08))

		# Étoiles scintillantes
		for star: Dictionary in _stars:
			var pos := Vector2(float(star["u"]) * size.x, float(star["v"]) * size.y)
			var tw: float = 0.35 + 0.65 * (0.5 + 0.5 * sin(_time * float(star["speed"]) + float(star["phase"])))
			var base_col: Color = star["color"] as Color
			var col := Color(base_col.r, base_col.g, base_col.b, tw * 0.92)
			var r: float = float(star["radius"]) * (0.85 + 0.25 * tw)
			if bool(star["sparkle"]):
				var arm: float = r * 2.4
				draw_line(pos - Vector2(arm, 0.0), pos + Vector2(arm, 0.0), col, 1.3, true)
				draw_line(pos - Vector2(0.0, arm), pos + Vector2(0.0, arm), col, 1.3, true)
				draw_circle(pos, r * 0.65, col)
			else:
				draw_circle(pos, r, col)

		# Étoile filante occasionnelle dans le coin supérieur
		var cycle: float = fmod(_time, 5.5)
		if cycle < 0.75:
			var p: float = cycle / 0.75
			var start := Vector2(size.x * 0.12, size.y * 0.14)
			var dir := Vector2(size.x * 0.22, size.y * 0.11)
			var head: Vector2 = start + dir * p
			var tail: Vector2 = start + dir * maxf(p - 0.18, 0.0)
			var fade: float = sin(p * PI)
			draw_line(tail, head, Color(1.0, 0.92, 0.64, fade * 0.75), 2.2, true)
			draw_circle(head, 2.5, Color(1.0, 0.98, 0.9, fade * 0.9))


class _CardDecoPanel extends PanelContainer:
	var _upper_tint_style: StyleBoxFlat

	func _init() -> void:
		var panel_style := StyleBoxFlat.new()
		panel_style.bg_color = MoonDlcPopup.COLOR_FOREST_DARK
		panel_style.border_width_left = 4
		panel_style.border_width_top = 4
		panel_style.border_width_right = 4
		panel_style.border_width_bottom = 8
		panel_style.border_color = MoonDlcPopup.COLOR_GOLD
		panel_style.corner_radius_top_left = 26
		panel_style.corner_radius_top_right = 26
		panel_style.corner_radius_bottom_right = 26
		panel_style.corner_radius_bottom_left = 26
		panel_style.content_margin_left = 26.0
		panel_style.content_margin_right = 26.0
		panel_style.content_margin_top = 16.0
		panel_style.content_margin_bottom = 18.0
		panel_style.shadow_color = Color(0.0, 0.0, 0.0, 0.58)
		panel_style.shadow_size = 22
		panel_style.shadow_offset = Vector2(0.0, 10.0)
		add_theme_stylebox_override("panel", panel_style)

		# Bande supérieure vert forêt clair façon fond_niv_suivant.png
		_upper_tint_style = StyleBoxFlat.new()
		_upper_tint_style.bg_color = Color(0.21, 0.46, 0.26, 0.55)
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


class _MoonSceneIllustration extends Control:
	var _time: float = 0.0
	var _bg_box: StyleBoxFlat
	var _mini_stars: Array[Dictionary] = []

	func _init() -> void:
		_bg_box = StyleBoxFlat.new()
		_bg_box.bg_color = Color(0.06, 0.11, 0.17, 0.94)
		_bg_box.border_width_left = 2
		_bg_box.border_width_top = 2
		_bg_box.border_width_right = 2
		_bg_box.border_width_bottom = 2
		_bg_box.border_color = Color(0.28, 0.56, 0.34, 0.85)
		_bg_box.corner_radius_top_left = 16
		_bg_box.corner_radius_top_right = 16
		_bg_box.corner_radius_bottom_right = 16
		_bg_box.corner_radius_bottom_left = 16

		var rng := RandomNumberGenerator.new()
		rng.seed = 900142
		for _i: int in range(28):
			_mini_stars.append({
				"u": rng.randf_range(0.03, 0.97),
				"v": rng.randf_range(0.08, 0.90),
				"r": rng.randf_range(1.0, 2.2),
				"phase": rng.randf_range(0.0, TAU),
				"speed": rng.randf_range(1.8, 4.2),
				"gold": rng.randf() < 0.45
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

		# 1. Cadre diorama spatial arrondi
		draw_style_box(_bg_box, Rect2(Vector2.ZERO, size))

		# 2. Lumières nébuleuses douces
		var moon_center := Vector2(w * 0.56, h * 0.62 + sin(_time * 1.6) * 2.5)
		draw_circle(moon_center, 80.0, Color(0.53, 0.46, 0.82, 0.14))
		draw_circle(moon_center, 62.0, Color(1.0, 0.84, 0.35, 0.11))
		draw_circle(Vector2(w * 0.14, h * 0.60), 50.0, Color(0.23, 0.61, 0.85, 0.10))

		# 3. Petites étoiles scintillantes
		for s: Dictionary in _mini_stars:
			var p := Vector2(float(s["u"]) * w, float(s["v"]) * h)
			var tw: float = 0.4 + 0.6 * (0.5 + 0.5 * sin(_time * float(s["speed"]) + float(s["phase"])))
			var col: Color = Color(1.0, 0.92, 0.64, tw) if bool(s["gold"]) else Color(0.95, 0.97, 1.0, tw * 0.85)
			draw_circle(p, float(s["r"]), col)

		# 4. Petite Terre lointaine fumante à gauche (clin d'œil à l'accroche !)
		var earth_pos := Vector2(w * 0.13, h * 0.60)
		_draw_distant_earth(earth_pos, 24.0)

		# 5. Arc de trajectoire en pointillés de la Terre vers la Lune
		_draw_orbit_trail(earth_pos + Vector2(22.0, -16.0), moon_center + Vector2(-48.0, -26.0))

		# 6. Grande Lune cratérisée jaune-crème + petit drapeau vert UniverCity
		_draw_cartoon_moon(moon_center, 48.0)
		_draw_univercity_flag(moon_center + Vector2(-5.0, -46.0))

		# 7. Petite Fusée UniverCity ("Fusée qui décoiffe") en approche
		var rocket_bob: float = sin(_time * 2.5) * 4.5
		var rocket_pos := Vector2(w * 0.35, h * 0.46 + rocket_bob)
		var rocket_rot: float = 0.56 + sin(_time * 2.5 + 0.6) * 0.06
		_draw_cartoon_rocket(rocket_pos, rocket_rot)

		# 8. Petite planète violette à anneau + trio d'étoiles dorées UniverCity à droite
		var planet_pos := Vector2(w * 0.86, h * 0.69 + sin(_time * 1.9 + 1.2) * 2.2)
		_draw_ringed_planet(planet_pos, 14.0)
		_draw_univercity_stars_cluster(Vector2(w * 0.83, h * 0.30))

		# 9. Quelques confettis festifs façon fond_niv_suivant.png
		_draw_confetti_accents(w, h)

	func _draw_distant_earth(center: Vector2, r: float) -> void:
		draw_circle(center, r + 4.0, Color(0.42, 0.82, 0.98, 0.16))
		draw_circle(center, r, Color("#2E8BC7"))
		# Continents simplifiés (plats et ronds)
		draw_circle(center + Vector2(-7.0, -5.0), 8.0, Color("#4AB062"))
		draw_circle(center + Vector2(8.0, 4.0), 7.0, Color("#4AB062"))
		draw_circle(center + Vector2(-2.0, 9.0), 5.0, Color("#3B9150"))
		# Ombre latérale douce
		draw_arc(center, r - 1.0, -0.3, 1.8, 18, Color(0.08, 0.22, 0.36, 0.45), 3.0, true)
		draw_arc(center, r, 0.0, TAU, 28, Color("#7AD3F6"), 1.6, true)

		# Petits nuages de fumée comiques s'échappant de la Terre
		for i: int in range(3):
			var phase: float = fmod(_time * 0.65 + float(i) * 0.33, 1.0)
			var puff_pos: Vector2 = center + Vector2(6.0 + phase * 14.0, -r + 2.0 - phase * 18.0)
			var puff_r: float = lerpf(3.2, 7.5, phase)
			var alpha: float = (1.0 - phase) * 0.62
			draw_circle(puff_pos, puff_r, Color(0.84, 0.81, 0.74, alpha))

	func _draw_orbit_trail(p0: Vector2, p2: Vector2) -> void:
		var ctrl := Vector2((p0.x + p2.x) * 0.5, minf(p0.y, p2.y) - 24.0)
		var steps: int = 13
		for i: int in range(steps):
			if i % 2 == 1:
				continue
			var t0: float = float(i) / float(steps)
			var t1: float = minf(float(i) + 0.65, float(steps)) / float(steps)
			var a: Vector2 = _quad_bezier(p0, ctrl, p2, t0)
			var b: Vector2 = _quad_bezier(p0, ctrl, p2, t1)
			draw_line(a, b, Color(1.0, 0.92, 0.64, 0.52), 2.0, true)

	func _quad_bezier(p0: Vector2, p1: Vector2, p2: Vector2, t: float) -> Vector2:
		var inv: float = 1.0 - t
		return inv * inv * p0 + 2.0 * inv * t * p1 + t * t * p2

	func _draw_cartoon_moon(center: Vector2, r: float) -> void:
		# Corps principal jaune-crème
		draw_circle(center, r, MoonDlcPopup.COLOR_CREAM_GOLD)

		# Croissant d'ombre dorée en bas à droite
		var shadow_pts := PackedVector2Array()
		var segs: int = 20
		for i: int in range(segs + 1):
			var ang: float = lerpf(-0.25, PI * 0.82, float(i) / float(segs))
			shadow_pts.append(center + Vector2(cos(ang), sin(ang)) * (r - 1.0))
		for i: int in range(segs, -1, -1):
			var ang: float = lerpf(-0.25, PI * 0.82, float(i) / float(segs))
			var inner: Vector2 = center + Vector2(-7.0, -6.0) + Vector2(cos(ang), sin(ang)) * (r * 0.86)
			if inner.distance_to(center) > r - 1.5:
				inner = center + (inner - center).normalized() * (r - 1.5)
			shadow_pts.append(inner)
		if shadow_pts.size() >= 3:
			draw_colored_polygon(shadow_pts, Color("#F2C652"))

		# Reflet crème lumineux en haut à gauche
		draw_arc(center, r - 6.0, PI * 1.08, PI * 1.52, 16, Color("#FFF9E0"), 3.2, true)

		# Cratères vectoriels plats
		var craters: Array[Array] = [
			[Vector2(-15.0, -8.0), 9.0],
			[Vector2(14.0, -14.0), 6.5],
			[Vector2(4.0, 10.0), 10.5],
			[Vector2(-20.0, 14.0), 5.5],
			[Vector2(22.0, 6.0), 5.0]
		]
		for c: Array in craters:
			var offset: Vector2 = c[0] as Vector2
			var cr: float = float(c[1])
			var cpos: Vector2 = center + offset
			draw_circle(cpos, cr, Color("#DFB042"))
			draw_circle(cpos + Vector2(1.4, 1.4), cr * 0.78, Color("#EAC056"))
			draw_arc(cpos, cr - 1.0, PI * 0.15, PI * 0.85, 10, Color(1.0, 0.96, 0.80, 0.65), 1.4, true)

		# Contour doré net façon illustration UniverCity
		draw_arc(center, r, 0.0, TAU, 40, Color("#E3A62B"), 2.4, true)

	func _draw_univercity_flag(base_pos: Vector2) -> void:
		draw_set_transform(base_pos, -0.14, Vector2.ONE)
		# Mât + pommeau doré
		draw_line(Vector2(0.0, 2.0), Vector2(0.0, -28.0), Color("#F4EFE0"), 2.8, true)
		draw_circle(Vector2(0.0, -29.0), 3.4, MoonDlcPopup.COLOR_GOLD)
		draw_circle(Vector2(0.0, -29.0), 1.6, Color("#FFF9E0"))

		# Fanion vert forêt ondulant doucement
		var wave: float = sin(_time * 4.2) * 2.2
		var flag_pts := PackedVector2Array([
			Vector2(1.5, -27.0),
			Vector2(15.0, -25.0 + wave * 0.5),
			Vector2(28.0, -26.5 + wave),
			Vector2(24.0, -18.5 + wave * 0.7),
			Vector2(28.0, -11.5 + wave),
			Vector2(14.0, -12.5 + wave * 0.5),
			Vector2(1.5, -13.5)
		])
		draw_colored_polygon(flag_pts, MoonDlcPopup.COLOR_FOREST_MID)
		var outline_pts := PackedVector2Array(flag_pts)
		outline_pts.append(flag_pts[0])
		draw_polyline(outline_pts, MoonDlcPopup.COLOR_FOREST_OUTLINE, 1.6, true)

		# Petite étoile dorée sur le drapeau
		_draw_star_shape(Vector2(12.5, -19.5 + wave * 0.45), 4.6, 2.1, MoonDlcPopup.COLOR_GOLD, Color.TRANSPARENT)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _draw_cartoon_rocket(pos: Vector2, rot: float) -> void:
		draw_set_transform(pos, rot, Vector2.ONE)

		# Petits nuages d'échappement derrière la fusée
		for i: int in range(3):
			var t_puff: float = fmod(_time * 2.2 + float(i) * 0.33, 1.0)
			var py: float = 24.0 + t_puff * 22.0
			var px: float = sin(t_puff * 7.0 + float(i) * 2.0) * 3.5
			var pr: float = lerpf(3.5, 7.0, t_puff)
			draw_circle(Vector2(px, py), pr, Color(1.0, 0.96, 0.88, (1.0 - t_puff) * 0.55))

		# Flamme vibrante (orange + cœur jaune-crème)
		var flicker: float = sin(_time * 28.0) * 3.5
		var outer_flame := PackedVector2Array([
			Vector2(-6.5, 16.0),
			Vector2(0.0, 32.0 + flicker),
			Vector2(6.5, 16.0)
		])
		var inner_flame := PackedVector2Array([
			Vector2(-3.8, 16.0),
			Vector2(0.0, 25.0 + flicker * 0.65),
			Vector2(3.8, 16.0)
		])
		draw_colored_polygon(outer_flame, MoonDlcPopup.COLOR_ORANGE)
		draw_colored_polygon(inner_flame, MoonDlcPopup.COLOR_CREAM_GOLD)

		# Ailerons rouges (fidèles à "FUSEE QUI DECOIFFE")
		var left_fin := PackedVector2Array([
			Vector2(-8.5, 4.0),
			Vector2(-17.5, 16.5),
			Vector2(-14.5, 18.5),
			Vector2(-7.5, 13.5)
		])
		var right_fin := PackedVector2Array([
			Vector2(8.5, 4.0),
			Vector2(17.5, 16.5),
			Vector2(14.5, 18.5),
			Vector2(7.5, 13.5)
		])
		draw_colored_polygon(left_fin, Color("#D63A2F"))
		draw_colored_polygon(right_fin, Color("#B42920"))

		# Tuyère sombre
		draw_rect(Rect2(-5.5, 13.5, 11.0, 4.0), Color("#3A4754"), true)

		# Fuselage blanc arrondi
		var body_pts := PackedVector2Array([
			Vector2(-9.0, -8.0),
			Vector2(-10.0, 2.0),
			Vector2(-8.5, 14.0),
			Vector2(8.5, 14.0),
			Vector2(10.0, 2.0),
			Vector2(9.0, -8.0)
		])
		draw_colored_polygon(body_pts, Color("#FAF6EE"))

		# Ombre bleutée sur le côté droit du fuselage
		var shade_pts := PackedVector2Array([
			Vector2(2.5, -8.0),
			Vector2(9.0, -8.0),
			Vector2(10.0, 2.0),
			Vector2(8.5, 14.0),
			Vector2(2.0, 14.0)
		])
		draw_colored_polygon(shade_pts, Color("#DCE6EE"))

		# Bande rouge décorative en bas du fuselage
		draw_rect(Rect2(-8.6, 8.5, 17.2, 3.2), Color("#C83228"), true)

		# Coiffe rouge pointue
		var nose_pts := PackedVector2Array([
			Vector2(-9.0, -8.0),
			Vector2(-4.5, -18.5),
			Vector2(0.0, -25.0),
			Vector2(4.5, -18.5),
			Vector2(9.0, -8.0)
		])
		draw_colored_polygon(nose_pts, Color("#D63A2F"))
		var nose_hi := PackedVector2Array([
			Vector2(-5.2, -9.0),
			Vector2(-2.2, -18.0),
			Vector2(-0.5, -21.5),
			Vector2(-0.5, -9.0)
		])
		draw_colored_polygon(nose_hi, Color("#EF6254"))

		# Hublot circulaire rouge & bleu ciel
		draw_circle(Vector2(0.0, -1.5), 5.6, Color("#C83228"))
		draw_circle(Vector2(0.0, -1.5), 3.8, Color("#5CC7EB"))
		draw_circle(Vector2(-1.2, -2.7), 1.3, Color.WHITE)

		# Contour net cartoon autour du corps
		var outline := PackedVector2Array([
			Vector2(0.0, -25.0),
			Vector2(4.5, -18.5),
			Vector2(9.0, -8.0),
			Vector2(10.0, 2.0),
			Vector2(8.5, 14.0),
			Vector2(-8.5, 14.0),
			Vector2(-10.0, 2.0),
			Vector2(-9.0, -8.0),
			Vector2(-4.5, -18.5),
			Vector2(0.0, -25.0)
		])
		draw_polyline(outline, Color("#22323D"), 1.6, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _draw_ringed_planet(center: Vector2, r: float) -> void:
		draw_set_transform(center, -0.32, Vector2.ONE)
		# Anneau arrière
		draw_arc(Vector2.ZERO, r * 1.65, PI, TAU, 18, Color(1.0, 0.90, 0.56, 0.72), 2.4, true)
		# Corps violet UniverCity
		draw_circle(Vector2.ZERO, r, MoonDlcPopup.COLOR_PURPLE)
		draw_circle(Vector2(-3.5, -3.5), r * 0.42, Color(0.68, 0.61, 0.95, 0.6))
		# Anneau avant
		draw_arc(Vector2.ZERO, r * 1.65, 0.0, PI, 18, MoonDlcPopup.COLOR_CREAM_GOLD, 2.6, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _draw_univercity_stars_cluster(center: Vector2) -> void:
		# Clin d'œil direct aux 3 étoiles dorées (avec ombre blanche) de fond_niv_suivant.png
		var pulse: float = 1.0 + sin(_time * 2.8) * 0.06
		var shadow_off := Vector2(1.5, 2.2)
		_draw_star_shape(center + Vector2(-20.0, 6.0) + shadow_off, 8.0 * pulse, 3.8 * pulse, Color(1.0, 1.0, 1.0, 0.85), Color.TRANSPARENT)
		_draw_star_shape(center + Vector2(20.0, 7.0) + shadow_off, 7.5 * pulse, 3.6 * pulse, Color(1.0, 1.0, 1.0, 0.85), Color.TRANSPARENT)
		_draw_star_shape(center + shadow_off, 12.2 * pulse, 5.8 * pulse, Color(1.0, 1.0, 1.0, 0.88), Color.TRANSPARENT)
		_draw_star_shape(center + Vector2(-20.0, 6.0), 8.0 * pulse, 3.8 * pulse, MoonDlcPopup.COLOR_GOLD, MoonDlcPopup.COLOR_ORANGE)
		_draw_star_shape(center + Vector2(20.0, 7.0), 7.5 * pulse, 3.6 * pulse, MoonDlcPopup.COLOR_GOLD, MoonDlcPopup.COLOR_ORANGE)
		_draw_star_shape(center, 12.2 * pulse, 5.8 * pulse, MoonDlcPopup.COLOR_GOLD, MoonDlcPopup.COLOR_ORANGE)

	func _draw_star_shape(center: Vector2, outer_r: float, inner_r: float, fill: Color, stroke: Color) -> void:
		var pts := PackedVector2Array()
		for i: int in range(10):
			var ang: float = -PI * 0.5 + float(i) * PI / 5.0
			var rad: float = outer_r if i % 2 == 0 else inner_r
			pts.append(center + Vector2(cos(ang), sin(ang)) * rad)
		draw_colored_polygon(pts, fill)
		if stroke.a > 0.01:
			var loop := PackedVector2Array(pts)
			loop.append(pts[0])
			draw_polyline(loop, stroke, 1.5, true)

	func _draw_confetti_accents(w: float, h: float) -> void:
		var spots: Array[Array] = [
			[Vector2(w * 0.27, h * 0.22), Color("#60C7E0")],
			[Vector2(w * 0.45, h * 0.18), Color("#E86B6B")],
			[Vector2(w * 0.72, h * 0.24), Color("#6AD17E")],
			[Vector2(w * 0.69, h * 0.79), MoonDlcPopup.COLOR_ORANGE],
			[Vector2(w * 0.24, h * 0.80), MoonDlcPopup.COLOR_PURPLE]
		]
		for idx: int in range(spots.size()):
			var p: Vector2 = spots[idx][0] as Vector2
			var c: Color = spots[idx][1] as Color
			var drift: float = sin(_time * 2.2 + float(idx) * 1.4) * 2.0
			draw_line(
				p + Vector2(-3.0, drift - 2.0),
				p + Vector2(3.0, drift + 2.0),
				Color(c.r, c.g, c.b, 0.85),
				2.4,
				true
			)


class _FeatureIcon extends Control:
	var _kind: String = "office"

	func _init(kind: String = "office") -> void:
		_kind = kind

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		if _kind == "office":
			# Mini immeuble bleu ("Bureaux ennuyeux") incliné en apesanteur
			draw_set_transform(c, -0.18, Vector2.ONE)
			draw_rect(Rect2(-8.0, -11.0, 16.0, 22.0), Color("#2B84C4"), true)
			draw_rect(Rect2(1.0, -11.0, 7.0, 22.0), Color("#1E69A0"), true)
			for row: int in range(3):
				for col: int in range(2):
					var wy: float = -8.0 + float(row) * 6.0
					var wx: float = -5.5 + float(col) * 6.5
					draw_rect(Rect2(wx, wy, 4.0, 3.2), MoonDlcPopup.COLOR_CREAM_GOLD, true)
			draw_rect(Rect2(-8.0, -11.0, 16.0, 22.0), Color("#8CD3F5"), false, 1.4)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			# Petites lignes d'apesanteur
			draw_arc(c + Vector2(9.0, -9.0), 5.0, -1.2, 0.3, 8, MoonDlcPopup.COLOR_CREAM_GOLD, 1.4, true)
		elif _kind == "farm":
			# Mini grange rouge ("Jolie ferme") sous dôme lunaire
			draw_arc(c + Vector2(0.0, 5.0), 13.0, PI, TAU, 18, Color(0.56, 0.88, 1.0, 0.85), 1.8, true)
			draw_circle(c + Vector2(0.0, 4.0), 12.0, Color(0.56, 0.88, 1.0, 0.16))
			var roof := PackedVector2Array([
				Vector2(c.x - 8.0, c.y + 1.0),
				Vector2(c.x, c.y - 6.0),
				Vector2(c.x + 8.0, c.y + 1.0)
			])
			draw_colored_polygon(roof, Color("#C93B2B"))
			draw_rect(Rect2(c.x - 7.0, c.y + 1.0, 14.0, 8.5), Color("#B83224"), true)
			draw_rect(Rect2(c.x - 2.5, c.y + 4.0, 5.0, 5.5), MoonDlcPopup.COLOR_GOLD, true)
			draw_line(c + Vector2(-13.0, 10.0), c + Vector2(13.0, 10.0), MoonDlcPopup.COLOR_CREAM_GOLD, 2.2, true)
		else:
			# Pilule bicolore ("Labo sans saveur") dans un cratère
			draw_arc(c + Vector2(0.0, 7.0), 10.0, 0.1, PI - 0.1, 14, Color("#DFB042"), 2.4, true)
			draw_set_transform(c + Vector2(0.0, -2.0), -0.55, Vector2.ONE)
			draw_circle(Vector2(-4.5, 0.0), 5.2, MoonDlcPopup.COLOR_PURPLE)
			draw_rect(Rect2(-4.5, -5.2, 4.5, 10.4), MoonDlcPopup.COLOR_PURPLE, true)
			draw_circle(Vector2(4.5, 0.0), 5.2, MoonDlcPopup.COLOR_ORANGE)
			draw_rect(Rect2(0.0, -5.2, 4.5, 10.4), MoonDlcPopup.COLOR_ORANGE, true)
			draw_line(Vector2(-5.0, -2.2), Vector2(3.5, -2.2), Color(1.0, 1.0, 1.0, 0.65), 1.6, true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


class _ConfettiOverlay extends Control:
	var _particles: Array[Dictionary] = []
	var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

	func _init() -> void:
		_rng.randomize()

	func burst(origin: Vector2) -> void:
		var palette: Array[Color] = [
			MoonDlcPopup.COLOR_GOLD,
			MoonDlcPopup.COLOR_ORANGE,
			MoonDlcPopup.COLOR_PURPLE,
			MoonDlcPopup.COLOR_CREAM_GOLD,
			Color("#60C7E0"),
			Color("#6AD17E"),
			Color("#E86B6B")
		]
		for _i: int in range(36):
			var ang: float = _rng.randf_range(-PI * 0.92, -PI * 0.08) + _rng.randf_range(-0.25, 0.25)
			var spd: float = _rng.randf_range(160.0, 420.0)
			_particles.append({
				"pos": origin + Vector2(_rng.randf_range(-90.0, 90.0), _rng.randf_range(-10.0, 10.0)),
				"vel": Vector2(cos(ang) * spd, sin(ang) * spd),
				"rot": _rng.randf_range(0.0, TAU),
				"rot_spd": _rng.randf_range(-9.0, 9.0),
				"w": _rng.randf_range(5.0, 9.0),
				"h": _rng.randf_range(3.0, 5.5),
				"life": 0.0,
				"max_life": _rng.randf_range(0.9, 1.45),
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
			vel.y += 560.0 * delta
			vel.x *= maxf(1.0 - 1.4 * delta, 0.0)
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
