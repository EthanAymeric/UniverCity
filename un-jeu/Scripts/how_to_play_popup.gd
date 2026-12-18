class_name HowToPlayPopup
extends CanvasLayer

## Carnet du Maire — pense-bête illustré à double page ouvert depuis le bouton (i).
## Conçu dans l'univers visuel d'UniverCity : reliure vert pin, pages crème ensoleillées,
## onglets marque-pages physiques et schémas illustrés avec les vrais sprites du jeu.

signal closed
signal replay_tutorial_requested

const FONT_BALOO_PATH := "res://Fonts/Baloo2-VariableFont_wght.ttf"
const FONT_FREDOKA_PATH := "res://Fonts/Fredoka-VariableFont_wdth,wght.ttf"

const TEX_BATIMENTS_PATH := "res://Assets/spritesheet_batiments.png"
const TEX_FARM_PATH := "res://Assets/Batiment/femre_avec_champ.png"
const TEX_LABO_PATH := "res://Assets/Batiment/labo_sans_saveur.png"
const TEX_METIERS_PATH := "res://Assets/Ressources/Icônes métiers et économie colorées.png"
const TEX_TOMATO_PATH := "res://Assets/Ressources/tomato.png"
const TEX_PILL_PATH := "res://Assets/Ressources/pill.png"
const TEX_SCIENCE_PATH := "res://Assets/Ressources/science.png"
const TEX_MASCOT_PATH := "res://Assets/Tuto/la_jolie_madame.png"

# Palette UniverCity (reliure forêt + pages miel/crème + onglets ambre)
const COL_BACKDROP := Color(0.06, 0.13, 0.08, 0.68)
const COL_PINE_COVER := Color("#2B5332")
const COL_PINE_DARK := Color("#1D3B23")
const COL_LEAF_SPINE := Color("#457849")
const COL_BUTTER_PAGE := Color("#FFF5D6")
const COL_HONEY_BAND := Color("#FDE49B")
const COL_PAGE_RULE := Color(0.76, 0.63, 0.36, 0.45)
const COL_SPINE_SHADOW := Color(0.45, 0.35, 0.16, 0.22)
const COL_AMBER_TAB := Color("#F29922")
const COL_AMBER_DARK := Color("#C97510")
const COL_FOREST_INK := Color("#1B3B22")
const COL_MOSS_MUTED := Color("#4E6E52")
const COL_BERRY_ALERT := Color("#D94B38")
const COL_GRASS_DISC := Color("#CFE8A9")
const COL_SKY_DISC := Color("#D9EFF7")
const COL_CREAM_LIGHT := Color("#FFFBF0")

const COL_TIER_P0 := Color("#3E8B49")
const COL_TIER_P1 := Color("#D9821E")
const COL_TIER_P2 := Color("#2F7EC0")
const COL_TIER_P3 := Color("#785DC4")
const COL_TIER_P4 := Color("#BA498E")
const COL_TIER_P5 := Color("#D94B38")

const MAX_BOOK_WIDTH: float = 950.0
const MAX_BOOK_HEIGHT: float = 576.0
const TAB_HEIGHT: float = 36.0
const VIEWPORT_MARGIN: float = 16.0

var _ui_built: bool = false
var _is_open: bool = false
var _active_tab: int = 0

var _font_display: Font
var _font_bold: Font
var _font_body: Font
var _font_body_semi: Font

var _textures: Dictionary = {}

var _backdrop: ColorRect
var _book_root: Control
var _tab_row: HBoxContainer
var _cover_panel: PanelContainer
var _tab_buttons: Array[Button] = []
var _spread_pages: Array[Control] = []


func _init() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_ui_built()
	var vp: Viewport = get_viewport()
	if vp and not vp.size_changed.is_connected(_on_viewport_size_changed):
		vp.size_changed.connect(_on_viewport_size_changed)
	visible = _is_open


func _exit_tree() -> void:
	var vp: Viewport = get_viewport()
	if vp and vp.size_changed.is_connected(_on_viewport_size_changed):
		vp.size_changed.disconnect(_on_viewport_size_changed)


func is_open() -> bool:
	return _is_open


func open_popup(tab_index: int = 0) -> void:
	_ensure_ui_built()
	_is_open = true
	visible = true
	_select_tab(tab_index)
	_update_layout()
	call_deferred("_update_layout")
	if is_instance_valid(_book_root):
		_book_root.pivot_offset = _book_root.size * 0.5
		_book_root.scale = Vector2(0.95, 0.95)
		_book_root.modulate.a = 0.0
		var tw: Tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(_book_root, "scale", Vector2.ONE, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(_book_root, "modulate:a", 1.0, 0.14)


func close_popup(emit_closed: bool = true) -> void:
	if not _is_open and not visible:
		return
	_is_open = false
	visible = false
	if emit_closed:
		closed.emit()


func _input(event: InputEvent) -> void:
	if not _is_open:
		return
	if event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if kev.pressed and not kev.echo and kev.keycode == KEY_ESCAPE:
			close_popup()
			get_viewport().set_input_as_handled()


# =============================================================================
# POLICES & RESSOURCES VISUELLES
# =============================================================================

func _ensure_ui_built() -> void:
	if _ui_built:
		return
	_ui_built = true
	_init_fonts()
	_init_textures()
	_build_ui()


func _init_fonts() -> void:
	var baloo_base: FontFile = _load_font_file(FONT_BALOO_PATH)
	var fredoka_base: FontFile = _load_font_file(FONT_FREDOKA_PATH)
	_font_display = _make_font_variation(baloo_base, 800)
	_font_bold = _make_font_variation(baloo_base, 700)
	_font_body_semi = _make_font_variation(fredoka_base, 600)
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


func _load_tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		var res: Resource = load(path)
		if res is Texture2D:
			return res as Texture2D
	return null


func _make_atlas(base_tex: Texture2D, region: Rect2) -> AtlasTexture:
	if base_tex == null:
		return null
	var atlas := AtlasTexture.new()
	atlas.atlas = base_tex
	atlas.region = region
	return atlas


func _init_textures() -> void:
	var sheet_bat: Texture2D = _load_tex(TEX_BATIMENTS_PATH)
	var sheet_metiers: Texture2D = _load_tex(TEX_METIERS_PATH)

	_textures["mascot"] = _load_tex(TEX_MASCOT_PATH)
	_textures["tomato"] = _load_tex(TEX_TOMATO_PATH)
	_textures["pill"] = _load_tex(TEX_PILL_PATH)
	_textures["science"] = _load_tex(TEX_SCIENCE_PATH)
	_textures["money"] = _make_atlas(sheet_metiers, Rect2(482.3751, 463.91824, 353.69266, 414.21536))

	_textures["ouvrier"] = _make_atlas(sheet_metiers, Rect2(2.0, 0.0, 442.0, 440.0))
	_textures["technicien"] = _make_atlas(sheet_metiers, Rect2(445.0, 0.0, 442.0, 440.0))
	_textures["ingenieur"] = _make_atlas(sheet_metiers, Rect2(888.0, 0.0, 442.0, 440.0))
	_textures["etudiant"] = _make_atlas(sheet_metiers, Rect2(1332.0, 0.0, 442.0, 440.0))

	_textures["farm"] = _load_tex(TEX_FARM_PATH)
	_textures["usine"] = _make_atlas(sheet_bat, Rect2(0.8, 214.0, 243.0, 233.0))
	_textures["bureaux"] = _make_atlas(sheet_bat, Rect2(0.8, 1500.1, 243.0, 230.0))
	_textures["labo"] = _load_tex(TEX_LABO_PATH)
	_textures["datacenter"] = _make_atlas(sheet_bat, Rect2(0.0, 856.3, 224.5, 195.8))
	_textures["fusee"] = _make_atlas(sheet_bat, Rect2(0.0, 445.8, 226.8, 204.8))
	_textures["ecole"] = _make_atlas(sheet_bat, Rect2(0.0, 647.6, 233.5, 204.4))
	_textures["lycee"] = _make_atlas(sheet_bat, Rect2(0.0, 1061.8, 233.7, 209.2))
	_textures["universite"] = _make_atlas(sheet_bat, Rect2(0.0, 1285.0, 226.8, 211.5))


# =============================================================================
# STRUCTURE DU CARNET À DOUBLE PAGE
# =============================================================================

func _build_ui() -> void:
	_backdrop = ColorRect.new()
	_backdrop.name = "Backdrop"
	_backdrop.color = COL_BACKDROP
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.gui_input.connect(_on_backdrop_gui_input)
	add_child(_backdrop)

	_book_root = Control.new()
	_book_root.name = "BookRoot"
	_book_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_book_root)

	# 1. Onglets marque-pages qui dépassent du haut de la reliure
	_tab_row = HBoxContainer.new()
	_tab_row.name = "BookmarkTabs"
	_tab_row.add_theme_constant_override("separation", 8)
	_tab_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_book_root.add_child(_tab_row)

	var tab_titles: Array[String] = [
		"Comment jouer",
		"Les 9 bâtiments",
		"Raccourcis"
	]
	_tab_buttons.clear()
	for i: int in range(tab_titles.size()):
		var tab_btn := Button.new()
		tab_btn.text = tab_titles[i]
		tab_btn.custom_minimum_size = Vector2(162.0, TAB_HEIGHT)
		tab_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tab_btn.add_theme_font_override("font", _font_bold)
		tab_btn.add_theme_font_size_override("font_size", 14)
		tab_btn.pressed.connect(_select_tab.bind(i))
		_tab_row.add_child(tab_btn)
		_tab_buttons.append(tab_btn)

	# 2. Couverture verte reliée qui encadre la double page crème
	_cover_panel = PanelContainer.new()
	_cover_panel.name = "BookCover"
	_cover_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var cover_style := StyleBoxFlat.new()
	cover_style.bg_color = COL_PINE_COVER
	cover_style.border_width_left = 3
	cover_style.border_width_top = 3
	cover_style.border_width_right = 3
	cover_style.border_width_bottom = 6
	cover_style.border_color = COL_PINE_DARK
	cover_style.corner_radius_top_left = 18
	cover_style.corner_radius_top_right = 18
	cover_style.corner_radius_bottom_right = 18
	cover_style.corner_radius_bottom_left = 18
	cover_style.content_margin_left = 10.0
	cover_style.content_margin_right = 10.0
	cover_style.content_margin_top = 10.0
	cover_style.content_margin_bottom = 10.0
	cover_style.shadow_color = Color(0.0, 0.0, 0.0, 0.50)
	cover_style.shadow_size = 20
	cover_style.shadow_offset = Vector2(0.0, 8.0)
	_cover_panel.add_theme_stylebox_override("panel", cover_style)
	_book_root.add_child(_cover_panel)

	# Feuille double page ensoleillée à l'intérieur de la couverture
	var sheet_panel := PanelContainer.new()
	sheet_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sheet_style := StyleBoxFlat.new()
	sheet_style.bg_color = COL_BUTTER_PAGE
	sheet_style.border_width_left = 2
	sheet_style.border_width_top = 2
	sheet_style.border_width_right = 2
	sheet_style.border_width_bottom = 3
	sheet_style.border_color = Color("#E5C47A")
	sheet_style.corner_radius_top_left = 11
	sheet_style.corner_radius_top_right = 11
	sheet_style.corner_radius_bottom_right = 11
	sheet_style.corner_radius_bottom_left = 11
	sheet_style.content_margin_left = 0.0
	sheet_style.content_margin_right = 0.0
	sheet_style.content_margin_top = 0.0
	sheet_style.content_margin_bottom = 0.0
	sheet_panel.add_theme_stylebox_override("panel", sheet_style)
	_cover_panel.add_child(sheet_panel)

	var sheet_stack := Control.new()
	sheet_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sheet_panel.add_child(sheet_stack)

	# Ombre de reliure centrale (pliure du carnet)
	var spine_fx := _BookSpineOverlay.new()
	spine_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	spine_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet_stack.add_child(spine_fx)

	# Conteneur principal : contenu des spreads + pied de carnet discret
	var inner_vbox := VBoxContainer.new()
	inner_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inner_vbox.add_theme_constant_override("separation", 0)
	sheet_stack.add_child(inner_vbox)

	var spread_holder := Control.new()
	spread_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spread_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inner_vbox.add_child(spread_holder)

	_spread_pages.clear()
	_spread_pages.append(_build_spread_overview())
	_spread_pages.append(_build_spread_buildings())
	_spread_pages.append(_build_spread_controls())

	for spread: Control in _spread_pages:
		spread.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		spread_holder.add_child(spread)

	inner_vbox.add_child(_build_book_footer())

	# Bouton fermer tactile dans le coin supérieur droit de la couverture
	var close_btn := Button.new()
	close_btn.name = "CloseBookBtn"
	close_btn.text = "X"
	close_btn.custom_minimum_size = Vector2(36.0, 36.0)
	close_btn.size = Vector2(36.0, 36.0)
	close_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	close_btn.tooltip_text = "Fermer le carnet (Échap)"
	close_btn.add_theme_font_override("font", _font_display)
	close_btn.add_theme_font_size_override("font_size", 16)
	_apply_tactile_button(close_btn, COL_BERRY_ALERT, Color("#A92F20"), COL_CREAM_LIGHT, 18)
	close_btn.pressed.connect(close_popup)
	_book_root.add_child(close_btn)

	_select_tab(0)
	_update_layout()


func _build_book_footer() -> PanelContainer:
	var bar := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = COL_HONEY_BAND
	st.border_width_top = 1
	st.border_color = COL_PAGE_RULE
	st.corner_radius_bottom_left = 10
	st.corner_radius_bottom_right = 10
	st.content_margin_left = 20.0
	st.content_margin_right = 20.0
	st.content_margin_top = 8.0
	st.content_margin_bottom = 8.0
	bar.add_theme_stylebox_override("panel", st)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_child(hbox)

	var brand := _make_label("Carnet du Maire", 14, COL_PINE_COVER, _font_display)
	hbox.add_child(brand)

	var sep_v := _make_v_divider(16.0)
	hbox.add_child(sep_v)

	var tuto_btn := Button.new()
	tuto_btn.text = "Rejouer le tutoriel"
	tuto_btn.custom_minimum_size = Vector2(156.0, 30.0)
	tuto_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tuto_btn.add_theme_font_override("font", _font_bold)
	tuto_btn.add_theme_font_size_override("font_size", 12)
	_apply_tactile_button(tuto_btn, COL_LEAF_SPINE, COL_PINE_COVER, COL_CREAM_LIGHT, 10)
	tuto_btn.pressed.connect(_on_replay_tutorial_pressed)
	hbox.add_child(tuto_btn)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(spacer)

	var hint := _make_label("Échap pour reprendre la partie", 12, COL_MOSS_MUTED, _font_body)
	hbox.add_child(hint)

	var ok_btn := Button.new()
	ok_btn.text = "Retour au jeu"
	ok_btn.custom_minimum_size = Vector2(138.0, 32.0)
	ok_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	ok_btn.add_theme_font_override("font", _font_bold)
	ok_btn.add_theme_font_size_override("font_size", 13)
	_apply_tactile_button(ok_btn, COL_AMBER_TAB, COL_AMBER_DARK, COL_CREAM_LIGHT, 11)
	ok_btn.pressed.connect(close_popup)
	hbox.add_child(ok_btn)

	return bar


# =============================================================================
# DOUBLE PAGE 1 : COMMENT JOUER (PARCOURS ILLUSTRÉ + 4 RÈGLES CLÉS)
# =============================================================================

func _build_spread_overview() -> HBoxContainer:
	var spread := _make_spread_container()

	# --- PAGE GAUCHE : le parcours illustré en 4 étapes ---
	var left_col: Dictionary = _make_page_column(24, 18, 22, 12)
	spread.add_child(left_col["container"])
	var left_page: VBoxContainer = left_col["vbox"]

	var title_left := _make_label("Comment gagner une partie", 22, COL_PINE_COVER, _font_display)
	left_page.add_child(title_left)

	var lead := _make_label(
		"Faites grandir votre ville de 100 habitants, franchissez les 5 paliers d'innovation puis faites décoller la fusée.",
		13,
		COL_MOSS_MUTED,
		_font_body
	)
	lead.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left_page.add_child(lead)

	# Diagramme illustré dessiné directement sur la page
	var journey := _JourneyDiagram.new()
	journey.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	journey.size_flags_vertical = Control.SIZE_EXPAND_FILL
	journey.configure(
		[
			{
				"num": "1",
				"tex": _textures.get("ecole") as Texture2D,
				"title": "Former des habitants",
				"desc": "Chaque diplômé rapporte de la Science"
			},
			{
				"num": "2",
				"tex": _textures.get("farm") as Texture2D,
				"title": "Nourrir et financer",
				"desc": "Ferme et Usine produisent vivres et $"
			},
			{
				"num": "3",
				"tex": _textures.get("labo") as Texture2D,
				"title": "Passer les 5 paliers",
				"desc": "Pilules au palier 3, Ingénieurs au palier 4"
			},
			{
				"num": "4",
				"tex": _textures.get("fusee") as Texture2D,
				"title": "Lancer la fusée",
				"desc": "Posez-la, puis remplissez la barre de Science"
			}
		],
		_font_display,
		_font_bold,
		_font_body
	)
	left_page.add_child(journey)

	# --- PAGE DROITE : les 4 principes essentiels (sans boîtes empilées) ---
	var right_col: Dictionary = _make_page_column(22, 20, 24, 12)
	spread.add_child(right_col["container"])
	var right_page: VBoxContainer = right_col["vbox"]

	var title_right := _make_label("Les quatre règles à retenir", 20, COL_PINE_COVER, _font_display)
	right_page.add_child(title_right)

	right_page.add_child(_make_rule_entry(
		[_textures.get("tomato") as Texture2D, _textures.get("pill") as Texture2D],
		"Surveillez vos vivres",
		"Posez une Jolie ferme dès le départ. Au palier 3, ajoutez un Labo sans saveur pour les pilules. Des réserves vides trop longtemps mènent au Game Over.",
		COL_GRASS_DISC
	))
	right_page.add_child(_make_page_rule())

	right_page.add_child(_make_rule_entry(
		[_textures.get("etudiant") as Texture2D, _textures.get("lycee") as Texture2D],
		"Vos 100 habitants sont fixes",
		"Une école forme un élève à la fois, puis attend que vous cliquiez sur Relancer. Lycée et Université recrutent même chez vos travailleurs. Chaque école en double coûte deux fois plus cher.",
		COL_SKY_DISC
	))
	right_page.add_child(_make_page_rule())

	right_page.add_child(_make_rule_entry(
		[_textures.get("money") as Texture2D],
		"Lisez votre ville d'un coup d'œil",
		"Les diplômés rejoignent seuls un poste libre (Ferme et Labo en priorité). Le revenu global (+$/s) s'affiche sous votre solde, et la pastille verte indique un bâtiment plein.",
		COL_HONEY_BAND,
		true
	))
	right_page.add_child(_make_page_rule())

	right_page.add_child(_make_rule_entry(
		[_textures.get("fusee") as Texture2D, _textures.get("science") as Texture2D],
		"La fusée décolle à la Science",
		"Au palier 5, achetez et construisez la Fusée qui décoiffe. Elle n'emploie aucun ingénieur : remplissez une dernière fois la barre de Science pour lancer le décollage.",
		Color("#FADBD2")
	))

	return spread


# =============================================================================
# DOUBLE PAGE 2 : LES 9 BÂTIMENTS & LA FILIÈRE DES DIPLÔMES
# =============================================================================

func _build_spread_buildings() -> HBoxContainer:
	var spread := _make_spread_container()

	# --- PAGE GAUCHE : les 6 bâtiments de production & victoire ---
	var left_col: Dictionary = _make_page_column(24, 16, 20, 10)
	spread.add_child(left_col["container"])
	var left_page: VBoxContainer = left_col["vbox"]

	left_page.add_child(_make_label("Production et objectif final", 20, COL_PINE_COVER, _font_display))

	var prod_items: Array[Dictionary] = [
		{
			"tex": "farm", "role": "ouvrier", "tier": "Palier 0", "col": COL_TIER_P0,
			"name": "Jolie ferme",
			"desc": "Produit la nourriture agricole et +1 $/s par Ouvrier."
		},
		{
			"tex": "usine", "role": "ouvrier", "tier": "Palier 1", "col": COL_TIER_P1,
			"name": "Usine polluante",
			"desc": "Jusqu'à 16 Ouvriers pour lancer vos revenus (+2 $/s chacun)."
		},
		{
			"tex": "bureaux", "role": "technicien", "tier": "Palier 2", "col": COL_TIER_P2,
			"name": "Bureaux ennuyeux",
			"desc": "Emploie 10 Techniciens pour un revenu régulier (+6 $/s chacun)."
		},
		{
			"tex": "labo", "role": "technicien", "tier": "Palier 3", "col": COL_TIER_P3,
			"name": "Labo sans saveur",
			"desc": "Fabrique les Pilules vitales de l'ère moderne (+5 $/s par Technicien)."
		},
		{
			"tex": "datacenter", "role": "ingenieur", "tier": "Palier 4", "col": COL_TIER_P4,
			"name": "Datacenter",
			"desc": "Gros revenus d'Ingénieurs (+35 $/s chacun) pour financer la fusée."
		},
		{
			"tex": "fusee", "role": "science", "tier": "Palier 5", "col": COL_TIER_P5,
			"name": "Fusée qui décoiffe",
			"desc": "Aucun poste requis. Posez-la et remplissez la barre de Science."
		}
	]

	for idx: int in range(prod_items.size()):
		left_page.add_child(_make_catalog_row(prod_items[idx]))
		if idx < prod_items.size() - 1:
			left_page.add_child(_make_page_rule())

	# --- PAGE DROITE : filière des diplômes + les 3 écoles + mascotte ---
	var right_col: Dictionary = _make_page_column(22, 16, 24, 10)
	spread.add_child(right_col["container"])
	var right_page: VBoxContainer = right_col["vbox"]

	right_page.add_child(_make_label("Écoles et diplômes", 20, COL_PINE_COVER, _font_display))

	# Bandeau illustré de la filière des 4 niveaux d'éducation
	var ladder := _DiplomaLadder.new()
	ladder.custom_minimum_size = Vector2(0.0, 92.0)
	ladder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ladder.configure(
		[
			{"tex": _textures.get("etudiant") as Texture2D, "label": "Départ", "sub": "100 hab."},
			{"tex": _textures.get("ouvrier") as Texture2D, "label": "Ouvrier", "sub": "École"},
			{"tex": _textures.get("technicien") as Texture2D, "label": "Technicien", "sub": "Lycée"},
			{"tex": _textures.get("ingenieur") as Texture2D, "label": "Ingénieur", "sub": "Université"}
		],
		_font_bold,
		_font_body
	)
	right_page.add_child(ladder)

	var school_items: Array[Dictionary] = [
		{
			"tex": "ecole", "role": "ouvrier", "tier": "Palier 0", "col": COL_TIER_P0,
			"name": "École facile",
			"desc": "Forme des Ouvriers en 6 s et donne +1 Science par diplômé."
		},
		{
			"tex": "lycee", "role": "technicien", "tier": "Palier 2", "col": COL_TIER_P2,
			"name": "École plus dure",
			"desc": "Forme des Techniciens en 12,5 s et donne +5 Science par diplômé."
		},
		{
			"tex": "universite", "role": "ingenieur", "tier": "Palier 4", "col": COL_TIER_P4,
			"name": "École très dure",
			"desc": "Forme des Ingénieurs en 19 s et donne +18 Science par diplômé."
		}
	]

	for idx: int in range(school_items.size()):
		right_page.add_child(_make_catalog_row(school_items[idx]))
		if idx < school_items.size() - 1:
			right_page.add_child(_make_page_rule())

	# Encart conseil illustré avec la mascotte en bas de la page droite
	var mascot_row := HBoxContainer.new()
	mascot_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mascot_row.alignment = BoxContainer.ALIGNMENT_END
	mascot_row.add_theme_constant_override("separation", 10)
	right_page.add_child(mascot_row)

	var note_panel := PanelContainer.new()
	note_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note_panel.size_flags_vertical = Control.SIZE_SHRINK_END
	var note_st := StyleBoxFlat.new()
	note_st.bg_color = COL_HONEY_BAND
	note_st.border_width_left = 3
	note_st.border_color = COL_AMBER_TAB
	note_st.corner_radius_top_right = 10
	note_st.corner_radius_bottom_right = 10
	note_st.corner_radius_top_left = 4
	note_st.corner_radius_bottom_left = 4
	note_st.content_margin_left = 12.0
	note_st.content_margin_right = 12.0
	note_st.content_margin_top = 8.0
	note_st.content_margin_bottom = 8.0
	note_panel.add_theme_stylebox_override("panel", note_st)
	var note_lbl := _make_label(
		"Chaque école en double coûte deux fois plus cher. Mieux vaut monter vers le Lycée et l'Université que d'empiler les Écoles faciles !",
		12,
		COL_FOREST_INK,
		_font_body
	)
	note_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note_panel.add_child(note_lbl)
	mascot_row.add_child(note_panel)

	var mascot_tr := _make_raw_icon(_textures.get("mascot") as Texture2D, Vector2(54, 86))
	mascot_tr.size_flags_vertical = Control.SIZE_SHRINK_END
	mascot_row.add_child(mascot_tr)

	return spread


# =============================================================================
# DOUBLE PAGE 3 : RACCOURCIS & RÉFLEXES DE JEU
# =============================================================================

func _build_spread_controls() -> HBoxContainer:
	var spread := _make_spread_container()

	# --- PAGE GAUCHE : commandes souris & clavier ---
	var left_col: Dictionary = _make_page_column(24, 18, 22, 12)
	spread.add_child(left_col["container"])
	var left_page: VBoxContainer = left_col["vbox"]

	left_page.add_child(_make_label("Commandes en jeu", 22, COL_PINE_COVER, _font_display))

	var shortcuts: Array[Array] = [
		["Clic gauche", "Sélectionne un bâtiment en bas, puis le pose sur l'île."],
		["Maj + Clic", "Enchaîne plusieurs poses du même bâtiment."],
		["Clic droit (barre)", "Affiche le prix, le revenu et la capacité d'un bâtiment."],
		["Survoler un bâtiment", "Montre ses postes, ou règle +/- d'une école (Maj = ±5)."],
		["Clic droit / Échap", "Annule le placement ou la suppression en cours."],
		["Molette / Glisser", "Zoome et déplace librement la caméra sur l'île."],
		["Bouton Poubelle", "Détruit un bâtiment posé et libère ses travailleurs."],
		["Icône Innovations", "Ouvre la Route des innovations à tout moment."]
	]

	for idx: int in range(shortcuts.size()):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		left_page.add_child(row)

		row.add_child(_make_tactile_keycap(String(shortcuts[idx][0])))

		var lbl := _make_label(String(shortcuts[idx][1]), 12, COL_FOREST_INK, _font_body)
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lbl)

		if idx < shortcuts.size() - 1:
			left_page.add_child(_make_page_rule())

	# --- PAGE DROITE : 4 réflexes stratégiques + grande mascotte ---
	var right_col: Dictionary = _make_page_column(22, 18, 24, 12)
	spread.add_child(right_col["container"])
	var right_page: VBoxContainer = right_col["vbox"]

	right_page.add_child(_make_label("Quatre bons réflexes", 22, COL_PINE_COVER, _font_display))

	var tips: Array[Array] = [
		[
			_textures.get("ecole") as Texture2D,
			"Relancez vos écoles dès qu'elles finissent",
			"Surveillez le bouton doré Relancer au-dessus des écoles pour garder un flux constant de Science."
		],
		[
			_textures.get("labo") as Texture2D,
			"Posez le Labo dès le palier 3",
			"Il embauche vos Techniciens avant les Bureaux, ce qui stabilise immédiatement vos réserves de pilules."
		],
		[
			_textures.get("datacenter") as Texture2D,
			"Misez sur le Datacenter au palier 4",
			"Dix Ingénieurs en Datacenter rapportent 350 $/s : c'est le moyen le plus rapide de payer la Fusée."
		],
		[
			_textures.get("fusee") as Texture2D,
			"Gardez vos écoles actives au palier 5",
			"Une fois la Fusée posée, vous devez encore remplir la barre de Science pour lancer le décollage."
		]
	]

	for idx: int in range(tips.size()):
		var tip: Array = tips[idx]
		right_page.add_child(_make_rule_entry(
			[tip[0] as Texture2D],
			String(tip[1]),
			String(tip[2]),
			COL_HONEY_BAND
		))
		if idx < tips.size() - 1:
			right_page.add_child(_make_page_rule())

	# Mascotte bienveillante en bas de page droite
	var bottom_signoff := HBoxContainer.new()
	bottom_signoff.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bottom_signoff.alignment = BoxContainer.ALIGNMENT_END
	bottom_signoff.add_theme_constant_override("separation", 10)
	right_page.add_child(bottom_signoff)

	var sign_lbl := _make_label(
		"Bon mandat, Monsieur ou Madame le Maire !",
		13,
		COL_PINE_COVER,
		_font_bold
	)
	sign_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bottom_signoff.add_child(sign_lbl)

	var mascot_tr := _make_raw_icon(_textures.get("mascot") as Texture2D, Vector2(46, 74))
	mascot_tr.size_flags_vertical = Control.SIZE_SHRINK_END
	bottom_signoff.add_child(mascot_tr)

	return spread


# =============================================================================
# COMPOSANTS DU CARNET
# =============================================================================

func _make_spread_container() -> HBoxContainer:
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 0)
	return hbox


func _make_page_column(ml: int, mt: int, mr: int, mb: int) -> Dictionary:
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", ml)
	margin.add_theme_constant_override("margin_top", mt)
	margin.add_theme_constant_override("margin_right", mr)
	margin.add_theme_constant_override("margin_bottom", mb)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	margin.add_child(vb)

	return {"container": margin, "vbox": vb}


func _make_page_rule() -> ColorRect:
	var line := ColorRect.new()
	line.color = COL_PAGE_RULE
	line.custom_minimum_size = Vector2(0.0, 1.0)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return line


func _make_v_divider(h: float) -> ColorRect:
	var line := ColorRect.new()
	line.color = COL_PAGE_RULE
	line.custom_minimum_size = Vector2(1.0, h)
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return line


func _make_rule_entry(
	icons: Array,
	heading: String,
	body: String,
	disc_color: Color,
	include_check: bool = false
) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN

	var icon_col := VBoxContainer.new()
	icon_col.custom_minimum_size = Vector2(72.0 if (icons.size() > 1 or include_check) else 44.0, 0.0)
	icon_col.alignment = BoxContainer.ALIGNMENT_CENTER
	icon_col.add_theme_constant_override("separation", 4)
	row.add_child(icon_col)

	var disc_row := HBoxContainer.new()
	disc_row.add_theme_constant_override("separation", -8)
	disc_row.alignment = BoxContainer.ALIGNMENT_CENTER
	icon_col.add_child(disc_row)

	for icon_var: Variant in icons:
		var tex: Texture2D = icon_var as Texture2D
		if tex != null:
			disc_row.add_child(_make_medallion(tex, 38.0, disc_color))

	if include_check:
		disc_row.add_child(_make_green_check_pill())

	var text_vb := VBoxContainer.new()
	text_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_vb.add_theme_constant_override("separation", 2)
	row.add_child(text_vb)

	text_vb.add_child(_make_label(heading, 14, COL_PINE_COVER, _font_bold))

	var body_lbl := _make_label(body, 12, COL_FOREST_INK, _font_body)
	body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_vb.add_child(body_lbl)

	return row


func _make_catalog_row(item: Dictionary) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER

	var tex: Texture2D = _textures.get(String(item.get("tex", "")), null) as Texture2D
	row.add_child(_make_medallion(tex, 42.0, COL_GRASS_DISC))

	var text_vb := VBoxContainer.new()
	text_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_vb.add_theme_constant_override("separation", 1)
	row.add_child(text_vb)

	var top_line := HBoxContainer.new()
	top_line.add_theme_constant_override("separation", 7)
	top_line.alignment = BoxContainer.ALIGNMENT_BEGIN
	text_vb.add_child(top_line)

	top_line.add_child(_make_label(String(item.get("name", "")), 14, COL_PINE_COVER, _font_bold))

	var tier_pill := PanelContainer.new()
	tier_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pst := StyleBoxFlat.new()
	pst.bg_color = item.get("col", COL_TIER_P0) as Color
	pst.corner_radius_top_left = 7
	pst.corner_radius_top_right = 7
	pst.corner_radius_bottom_right = 7
	pst.corner_radius_bottom_left = 7
	pst.content_margin_left = 7.0
	pst.content_margin_right = 7.0
	pst.content_margin_top = 1.0
	pst.content_margin_bottom = 1.0
	tier_pill.add_theme_stylebox_override("panel", pst)
	tier_pill.add_child(_make_label(String(item.get("tier", "")), 10, COL_CREAM_LIGHT, _font_bold))
	top_line.add_child(tier_pill)

	var role_tex: Texture2D = _textures.get(String(item.get("role", "")), null) as Texture2D
	if role_tex != null:
		var role_tr := _make_raw_icon(role_tex, Vector2(20, 20))
		role_tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top_line.add_child(role_tr)

	var desc_lbl := _make_label(String(item.get("desc", "")), 12, COL_FOREST_INK, _font_body)
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_vb.add_child(desc_lbl)

	return row


func _make_medallion(tex: Texture2D, diameter: float, bg_col: Color) -> PanelContainer:
	var disc := PanelContainer.new()
	disc.custom_minimum_size = Vector2(diameter, diameter)
	disc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var r: int = int(round(diameter * 0.5))
	var st := StyleBoxFlat.new()
	st.bg_color = bg_col
	st.border_width_left = 2
	st.border_width_top = 2
	st.border_width_right = 2
	st.border_width_bottom = 2
	st.border_color = COL_CREAM_LIGHT
	st.corner_radius_top_left = r
	st.corner_radius_top_right = r
	st.corner_radius_bottom_right = r
	st.corner_radius_bottom_left = r
	st.content_margin_left = 4.0
	st.content_margin_right = 4.0
	st.content_margin_top = 4.0
	st.content_margin_bottom = 4.0
	disc.add_theme_stylebox_override("panel", st)

	var inner_sz: float = maxf(diameter - 10.0, 16.0)
	disc.add_child(_make_raw_icon(tex, Vector2(inner_sz, inner_sz)))
	return disc


func _make_green_check_pill() -> PanelContainer:
	var disc := PanelContainer.new()
	disc.custom_minimum_size = Vector2(30.0, 30.0)
	disc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.20, 0.74, 0.35, 1.0)
	st.border_width_left = 2
	st.border_width_top = 2
	st.border_width_right = 2
	st.border_width_bottom = 2
	st.border_color = COL_CREAM_LIGHT
	st.corner_radius_top_left = 15
	st.corner_radius_top_right = 15
	st.corner_radius_bottom_right = 15
	st.corner_radius_bottom_left = 15
	disc.add_theme_stylebox_override("panel", st)

	var lbl := _make_label("✓", 15, Color.WHITE, _font_display)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	disc.add_child(lbl)
	return disc


func _make_tactile_keycap(text: String) -> PanelContainer:
	var cap := PanelContainer.new()
	cap.custom_minimum_size = Vector2(142.0, 28.0)
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var st := StyleBoxFlat.new()
	st.bg_color = COL_CREAM_LIGHT
	st.border_width_left = 1
	st.border_width_top = 1
	st.border_width_right = 1
	st.border_width_bottom = 3
	st.border_color = Color("#D8B468")
	st.corner_radius_top_left = 8
	st.corner_radius_top_right = 8
	st.corner_radius_bottom_right = 8
	st.corner_radius_bottom_left = 8
	st.content_margin_left = 8.0
	st.content_margin_right = 8.0
	st.content_margin_top = 2.0
	st.content_margin_bottom = 2.0
	cap.add_theme_stylebox_override("panel", st)

	var lbl := _make_label(text, 12, COL_PINE_COVER, _font_bold)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cap.add_child(lbl)
	return cap


func _make_raw_icon(tex: Texture2D, icon_size: Vector2) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = tex
	tr.custom_minimum_size = icon_size
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return tr


func _make_label(text: String, font_size: int, color: Color, font: Font) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_override("font", font)
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	return lbl


func _apply_tactile_button(
	btn: Button,
	bg: Color,
	border: Color,
	text_col: Color,
	radius: int
) -> void:
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)

	var normal := _make_btn_box(bg, border, radius, 3)
	var hover := _make_btn_box(bg.lightened(0.10), border, radius, 3)
	var pressed := _make_btn_box(bg.darkened(0.08), border, radius, 1)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", hover)


func _make_btn_box(bg: Color, border: Color, radius: int, bottom_w: int) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_width_left = 1
	st.border_width_top = 1
	st.border_width_right = 1
	st.border_width_bottom = bottom_w
	st.border_color = border
	st.corner_radius_top_left = radius
	st.corner_radius_top_right = radius
	st.corner_radius_bottom_right = radius
	st.corner_radius_bottom_left = radius
	st.content_margin_left = 10.0
	st.content_margin_right = 10.0
	st.content_margin_top = 3.0
	st.content_margin_bottom = 3.0
	return st


func _style_bookmark_tab(btn: Button, active: bool) -> void:
	var bg: Color = COL_BUTTER_PAGE if active else COL_LEAF_SPINE
	var border: Color = COL_PINE_DARK if active else COL_PINE_DARK
	var text_col: Color = COL_PINE_COVER if active else COL_CREAM_LIGHT

	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)

	var normal := _make_tab_box(bg, border, active)
	var hover := _make_tab_box(bg if active else bg.lightened(0.10), border, active)
	var pressed := _make_tab_box(bg, border, active)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", hover)


func _make_tab_box(bg: Color, border: Color, active: bool) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_width_left = 2
	st.border_width_top = 2
	st.border_width_right = 2
	st.border_width_bottom = 0 if active else 2
	st.border_color = border
	st.corner_radius_top_left = 12
	st.corner_radius_top_right = 12
	st.corner_radius_bottom_left = 0
	st.corner_radius_bottom_right = 0
	st.content_margin_left = 14.0
	st.content_margin_right = 14.0
	st.content_margin_top = 5.0
	st.content_margin_bottom = 5.0
	return st


# =============================================================================
# NAVIGATION & LAYOUT
# =============================================================================

func _select_tab(index: int) -> void:
	_active_tab = clampi(index, 0, maxi(_spread_pages.size() - 1, 0))
	for i: int in range(_spread_pages.size()):
		_spread_pages[i].visible = (i == _active_tab)
	for i: int in range(_tab_buttons.size()):
		_style_bookmark_tab(_tab_buttons[i], i == _active_tab)


func _on_backdrop_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			close_popup()
			get_viewport().set_input_as_handled()


func _on_replay_tutorial_pressed() -> void:
	close_popup()
	replay_tutorial_requested.emit()


func _on_viewport_size_changed() -> void:
	_update_layout()


func _update_layout() -> void:
	var vp: Viewport = get_viewport()
	if not vp or not is_instance_valid(_book_root) or not is_instance_valid(_cover_panel):
		return
	var vp_size: Vector2 = vp.get_visible_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return

	var total_w: float = minf(MAX_BOOK_WIDTH, maxf(vp_size.x - VIEWPORT_MARGIN * 2.0, 560.0))
	var total_h: float = minf(MAX_BOOK_HEIGHT, maxf(vp_size.y - VIEWPORT_MARGIN * 2.0, 360.0))
	var cover_h: float = total_h - TAB_HEIGHT + 6.0

	_book_root.size = Vector2(total_w, total_h)
	_book_root.position = (vp_size - _book_root.size) * 0.5

	_tab_row.position = Vector2(28.0, 0.0)
	_tab_row.size = Vector2(total_w - 84.0, TAB_HEIGHT)

	_cover_panel.position = Vector2(0.0, TAB_HEIGHT - 6.0)
	_cover_panel.size = Vector2(total_w, cover_h)

	var close_btn: Control = _book_root.get_node_or_null("CloseBookBtn") as Control
	if is_instance_valid(close_btn):
		close_btn.position = Vector2(total_w - close_btn.size.x + 8.0, TAB_HEIGHT - 16.0)


# =============================================================================
# ÉLÉMENTS ILLUSTRÉS DESSINÉS SUR LA PAGE
# =============================================================================

class _BookSpineOverlay extends Control:
	func _draw() -> void:
		var mid_x: float = size.x * 0.5
		var h: float = size.y - 48.0
		if h <= 0.0:
			return
		# Dégradé doux de pliure centrale du carnet
		for i: int in range(1, 16):
			var t: float = 1.0 - float(i) / 16.0
			var a: float = 0.08 * t * t
			var col := Color(0.45, 0.34, 0.14, a)
			draw_line(Vector2(mid_x - float(i), 6.0), Vector2(mid_x - float(i), h), col, 1.0)
			draw_line(Vector2(mid_x + float(i), 6.0), Vector2(mid_x + float(i), h), col, 1.0)
		draw_line(Vector2(mid_x, 6.0), Vector2(mid_x, h), Color(0.50, 0.39, 0.18, 0.35), 1.5)


class _JourneyDiagram extends Control:
	var _steps: Array[Dictionary] = []
	var _font_num: Font
	var _font_title: Font
	var _font_body: Font

	func configure(steps: Array[Dictionary], f_num: Font, f_title: Font, f_body: Font) -> void:
		_steps = steps
		_font_num = f_num
		_font_title = f_title
		_font_body = f_body
		queue_redraw()

	func _draw() -> void:
		if _steps.is_empty() or size.x < 80.0 or size.y < 120.0:
			return

		var n: int = _steps.size()
		var margin_y: float = 34.0
		var usable_h: float = maxf(size.y - margin_y * 2.0, 120.0)
		var step_h: float = usable_h / float(maxi(n - 1, 1))

		# Positions en léger zigzag organique pour évoquer un chemin illustré sur l'île
		var centers: Array[Vector2] = []
		for i: int in range(n):
			var cx: float = 64.0 if (i % 2 == 0) else 88.0
			var cy: float = margin_y + float(i) * step_h
			centers.append(Vector2(cx, cy))

		# Chemin en pointillés dorés entre les étapes
		for i: int in range(n - 1):
			var a: Vector2 = centers[i]
			var b: Vector2 = centers[i + 1]
			var segs: int = 12
			for s: int in range(segs):
				if s % 2 == 1:
					continue
				var t0: float = float(s) / float(segs)
				var t1: float = float(s + 1) / float(segs)
				var p0: Vector2 = a.lerp(b, t0)
				var p1: Vector2 = a.lerp(b, t1)
				draw_line(p0, p1, Color("#D69E3B"), 3.0, true)

		# Chaque étape : îlot herbeux + vrai sprite + pastille numérotée + texte aligné
		for i: int in range(n):
			var st: Dictionary = _steps[i]
			var c: Vector2 = centers[i]

			# Ombre douce et îlot vert sous le sprite
			draw_set_transform(c + Vector2(0.0, 14.0), 0.0, Vector2(1.38, 0.56))
			draw_circle(Vector2.ZERO, 26.0, Color("#B9DC87"))
			draw_arc(Vector2.ZERO, 26.0, 0.0, TAU, 28, Color("#8BBF5A"), 2.0, true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

			var tex: Texture2D = st.get("tex", null) as Texture2D
			if tex != null:
				var tex_sz: Vector2 = tex.get_size()
				var max_dim: float = 54.0
				var scale_f: float = minf(max_dim / maxf(tex_sz.x, 1.0), max_dim / maxf(tex_sz.y, 1.0))
				var draw_sz: Vector2 = tex_sz * scale_f
				var dest := Rect2(c - draw_sz * 0.5 + Vector2(0.0, -4.0), draw_sz)
				draw_texture_rect(tex, dest, false)

			# Pastille numérotée (vraie séquence 1→4)
			var num_pos := c + Vector2(-28.0, -18.0)
			draw_circle(num_pos, 12.0, Color("#FFFBF0"))
			draw_circle(num_pos, 10.0, Color("#F29922"))
			draw_string(
				_font_num,
				num_pos + Vector2(-4.5, 5.0),
				String(st.get("num", "")),
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				13,
				Color("#FFFBF0")
			)

			# Texte de l'étape à droite du médaillon
			var tx: float = c.x + 52.0
			var max_w: float = maxf(size.x - tx - 8.0, 100.0)
			draw_string(
				_font_title,
				Vector2(tx, c.y - 2.0),
				String(st.get("title", "")),
				HORIZONTAL_ALIGNMENT_LEFT,
				max_w,
				15,
				Color("#2B5332")
			)
			draw_string(
				_font_body,
				Vector2(tx, c.y + 17.0),
				String(st.get("desc", "")),
				HORIZONTAL_ALIGNMENT_LEFT,
				max_w,
				12,
				Color("#4E6E52")
			)


class _DiplomaLadder extends Control:
	var _nodes: Array[Dictionary] = []
	var _font_bold: Font
	var _font_body: Font

	func configure(nodes: Array[Dictionary], f_bold: Font, f_body: Font) -> void:
		_nodes = nodes
		_font_bold = f_bold
		_font_body = f_body
		queue_redraw()

	func _draw() -> void:
		if _nodes.is_empty() or size.x < 100.0:
			return

		# Bandeau doux miel arrondi en fond de la filière
		var bg_rect := Rect2(Vector2.ZERO, size)
		var st := StyleBoxFlat.new()
		st.bg_color = Color("#FDE49B")
		st.corner_radius_top_left = 12
		st.corner_radius_top_right = 12
		st.corner_radius_bottom_right = 12
		st.corner_radius_bottom_left = 12
		draw_style_box(st, bg_rect)

		var n: int = _nodes.size()
		var pad_x: float = 48.0
		var span: float = maxf(size.x - pad_x * 2.0, 60.0)
		var y_icon: float = 32.0

		var xs: Array[float] = []
		for i: int in range(n):
			xs.append(pad_x + span * float(i) / float(maxi(n - 1, 1)))

		# Flèches propres entre chaque niveau de diplôme
		for i: int in range(n - 1):
			var x_a: float = xs[i] + 24.0
			var x_b: float = xs[i + 1] - 24.0
			if x_b > x_a + 6.0:
				draw_line(Vector2(x_a, y_icon), Vector2(x_b - 5.0, y_icon), Color("#C97510"), 2.5, true)
				var tip := PackedVector2Array([
					Vector2(x_b, y_icon),
					Vector2(x_b - 7.0, y_icon - 4.5),
					Vector2(x_b - 7.0, y_icon + 4.5)
				])
				draw_colored_polygon(tip, Color("#C97510"))

		for i: int in range(n):
			var item: Dictionary = _nodes[i]
			var cx: float = xs[i]
			var center := Vector2(cx, y_icon)
			draw_circle(center, 21.0, Color("#FFFBF0"))
			draw_circle(center, 18.5, Color("#E7F3D1"))

			var tex: Texture2D = item.get("tex", null) as Texture2D
			if tex != null:
				draw_texture_rect(tex, Rect2(center - Vector2(15.0, 15.0), Vector2(30.0, 30.0)), false)

			var lbl: String = String(item.get("label", ""))
			var sub: String = String(item.get("sub", ""))
			draw_string(_font_bold, Vector2(cx - 46.0, 68.0), lbl, HORIZONTAL_ALIGNMENT_CENTER, 92.0, 12, Color("#2B5332"))
			draw_string(_font_body, Vector2(cx - 46.0, 83.0), sub, HORIZONTAL_ALIGNMENT_CENTER, 92.0, 11, Color("#4E6E52"))
