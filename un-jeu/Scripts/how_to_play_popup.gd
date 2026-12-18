class_name HowToPlayPopup
extends CanvasLayer

## Pense-bête illustré « Comment jouer » ouvert depuis le bouton (i) du HUD.
## Utilise les vrais sprites, icônes métiers et polices d'UniverCity.

signal closed
signal replay_tutorial_requested

const FONT_BALOO_PATH := "res://Fonts/Baloo2-VariableFont_wght.ttf"
const FONT_FREDOKA_PATH := "res://Fonts/Fredoka-VariableFont_wdth,wght.ttf"

const TEX_BATIMENTS_PATH := "res://Assets/spritesheet_batiments.png"
const TEX_FARM_PATH := "res://Assets/Batiment/femre_avec_champ.png"
const TEX_LABO_PATH := "res://Assets/Batiment/labo_sans_saveur.png"
const TEX_METIERS_PATH := "res://Assets/Ressources/Icônes métiers et économie colorées.png"
const TEX_ICONS_SHEET_PATH := "res://Assets/Ressources/spritesheet_icons.png"
const TEX_TOMATO_PATH := "res://Assets/Ressources/tomato.png"
const TEX_PILL_PATH := "res://Assets/Ressources/pill.png"
const TEX_SCIENCE_PATH := "res://Assets/Ressources/science.png"
const TEX_MASCOT_PATH := "res://Assets/Tuto/la_jolie_madame.png"

# Palette native UniverCity (forêt profonde + crème chaud + or)
const COL_BACKDROP := Color(0.03, 0.08, 0.05, 0.72)
const COL_PANEL_BG := Color(0.10, 0.22, 0.13, 0.98)
const COL_HEADER_BG := Color(0.14, 0.31, 0.18, 1.0)
const COL_CARD_BG := Color(0.07, 0.16, 0.10, 0.94)
const COL_CARD_ACCENT := Color(0.13, 0.27, 0.17, 0.96)
const COL_BORDER_MAIN := Color("#469955")
const COL_BORDER_SOFT := Color(0.32, 0.62, 0.38, 0.58)
const COL_GOLD := Color("#FFD152")
const COL_CREAM := Color("#FFF4D2")
const COL_WHITE := Color("#FFFDF7")
const COL_MINT := Color("#CFEBD4")
const COL_MUTED := Color(0.76, 0.88, 0.79, 0.90)
const COL_BTN_TAB := Color(0.15, 0.31, 0.19, 1.0)
const COL_BTN_TAB_ACTIVE := Color("#3B8449")
const COL_BTN_GOLD := Color(0.88, 0.60, 0.12, 1.0)
const COL_BTN_CLOSE := Color(0.72, 0.22, 0.20, 1.0)
const COL_BADGE_P0 := Color("#469955")
const COL_BADGE_P1 := Color("#D88920")
const COL_BADGE_P2 := Color("#3A86C8")
const COL_BADGE_P3 := Color("#8368C8")
const COL_BADGE_P4 := Color("#C9529B")
const COL_BADGE_P5 := Color("#E04B3E")

const MAX_PANEL_WIDTH: float = 920.0
const MAX_PANEL_HEIGHT: float = 604.0
const VIEWPORT_MARGIN: float = 16.0

var _ui_built: bool = false
var _is_open: bool = false
var _active_tab: int = 0

var _font_title: Font
var _font_bold: Font
var _font_body: Font

var _textures: Dictionary = {}

var _backdrop: ColorRect
var _panel: PanelContainer
var _tab_buttons: Array[Button] = []
var _tab_pages: Array[Control] = []
var _scroll: ScrollContainer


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
	if is_instance_valid(_panel):
		_panel.pivot_offset = _panel.size * 0.5
		_panel.scale = Vector2(0.94, 0.94)
		_panel.modulate.a = 0.0
		var tw: Tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(_panel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(_panel, "modulate:a", 1.0, 0.14)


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
# INITIALISATION POLICES & TEXTURES DU JEU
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

	# Ressources & mascotte
	_textures["mascot"] = _load_tex(TEX_MASCOT_PATH)
	_textures["tomato"] = _load_tex(TEX_TOMATO_PATH)
	_textures["pill"] = _load_tex(TEX_PILL_PATH)
	_textures["science"] = _load_tex(TEX_SCIENCE_PATH)
	_textures["money"] = _make_atlas(sheet_metiers, Rect2(482.3751, 463.91824, 353.69266, 414.21536))

	# Métiers
	_textures["ouvrier"] = _make_atlas(sheet_metiers, Rect2(2.0, 0.0, 442.0, 440.0))
	_textures["technicien"] = _make_atlas(sheet_metiers, Rect2(445.0, 0.0, 442.0, 440.0))
	_textures["ingenieur"] = _make_atlas(sheet_metiers, Rect2(888.0, 0.0, 442.0, 440.0))
	_textures["etudiant"] = _make_atlas(sheet_metiers, Rect2(1332.0, 0.0, 442.0, 440.0))

	# Les 9 bâtiments (mêmes régions exactes que les scènes)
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
# CONSTRUCTION DE L'INTERFACE
# =============================================================================

func _build_ui() -> void:
	_backdrop = ColorRect.new()
	_backdrop.name = "Backdrop"
	_backdrop.color = COL_BACKDROP
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.gui_input.connect(_on_backdrop_gui_input)
	add_child(_backdrop)

	_panel = PanelContainer.new()
	_panel.name = "HowToPlayPanel"
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = COL_PANEL_BG
	panel_style.border_width_left = 3
	panel_style.border_width_top = 3
	panel_style.border_width_right = 3
	panel_style.border_width_bottom = 4
	panel_style.border_color = COL_BORDER_MAIN
	panel_style.corner_radius_top_left = 18
	panel_style.corner_radius_top_right = 18
	panel_style.corner_radius_bottom_right = 18
	panel_style.corner_radius_bottom_left = 18
	panel_style.content_margin_left = 0.0
	panel_style.content_margin_right = 0.0
	panel_style.content_margin_top = 0.0
	panel_style.content_margin_bottom = 12.0
	panel_style.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	panel_style.shadow_size = 18
	panel_style.shadow_offset = Vector2(0.0, 6.0)
	_panel.add_theme_stylebox_override("panel", panel_style)
	add_child(_panel)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 10)
	_panel.add_child(root_vbox)

	# 1. En-tête
	root_vbox.add_child(_build_header())

	# 2. Corps (onglets + contenu défilable + pied de page)
	var body_margin := MarginContainer.new()
	body_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_margin.add_theme_constant_override("margin_left", 16)
	body_margin.add_theme_constant_override("margin_right", 16)
	body_margin.add_theme_constant_override("margin_top", 2)
	body_margin.add_theme_constant_override("margin_bottom", 0)
	root_vbox.add_child(body_margin)

	var body_vbox := VBoxContainer.new()
	body_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_vbox.add_theme_constant_override("separation", 10)
	body_margin.add_child(body_vbox)

	body_vbox.add_child(_build_tab_bar())

	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_vbox.add_child(_scroll)

	var pages_holder := VBoxContainer.new()
	pages_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pages_holder.add_theme_constant_override("separation", 0)
	_scroll.add_child(pages_holder)

	_tab_pages.clear()
	_tab_pages.append(_build_essentials_tab())
	_tab_pages.append(_build_buildings_tab())
	_tab_pages.append(_build_controls_tab())

	for page: Control in _tab_pages:
		page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pages_holder.add_child(page)

	body_vbox.add_child(_build_footer())

	_select_tab(0)
	_update_layout()


func _build_header() -> PanelContainer:
	var header := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = COL_HEADER_BG
	st.border_width_bottom = 2
	st.border_color = COL_BORDER_MAIN
	st.corner_radius_top_left = 15
	st.corner_radius_top_right = 15
	st.content_margin_left = 16.0
	st.content_margin_right = 14.0
	st.content_margin_top = 10.0
	st.content_margin_bottom = 10.0
	header.add_theme_stylebox_override("panel", st)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	header.add_child(hbox)

	var mascot_frame := _make_icon_badge(_textures.get("mascot", null) as Texture2D, Vector2(44, 44), Color(0.18, 0.39, 0.23, 1.0), COL_GOLD)
	hbox.add_child(mascot_frame)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 0)
	hbox.add_child(title_box)

	var title := _make_label("PENSE-BÊTE — COMMENT JOUER", 20, COL_GOLD, _font_title)
	title_box.add_child(title)

	var subtitle := _make_label("Tout pour développer votre île, survivre et lancer la Fusée", 12, COL_MINT, _font_body)
	title_box.add_child(subtitle)

	var close_btn := _make_button("X", COL_BTN_CLOSE, Vector2(34.0, 34.0), 16)
	close_btn.tooltip_text = "Fermer le pense-bête (Échap)"
	close_btn.pressed.connect(close_popup)
	hbox.add_child(close_btn)

	return header


func _build_tab_bar() -> HBoxContainer:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	_tab_buttons.clear()

	var titles: Array[String] = [
		"Essentiel & Objectif",
		"Bâtiments & Métiers",
		"Commandes & Astuces"
	]
	for i: int in range(titles.size()):
		var btn := _make_button(titles[i], COL_BTN_TAB, Vector2(0.0, 34.0), 13)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(_select_tab.bind(i))
		bar.add_child(btn)
		_tab_buttons.append(btn)

	return bar


func _build_footer() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)

	var tuto_btn := _make_button("Rejouer le tutoriel interactif", COL_BTN_TAB, Vector2(215.0, 32.0), 12)
	tuto_btn.pressed.connect(_on_replay_tutorial_pressed)
	row.add_child(tuto_btn)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)

	var hint := _make_label("Échap ou clic à l'extérieur pour fermer", 11, COL_MUTED, _font_body)
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(hint)

	var ok_btn := _make_button("Compris !", COL_BTN_GOLD, Vector2(118.0, 32.0), 13)
	ok_btn.pressed.connect(close_popup)
	row.add_child(ok_btn)

	return row


# =============================================================================
# ONGLET 1 : ESSENTIEL & BOUCLE DE JEU
# =============================================================================

func _build_essentials_tab() -> VBoxContainer:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)

	# Bandeau visuel : la boucle du jeu en 4 étapes illustrées
	var loop_card := _make_card(COL_CARD_ACCENT, COL_BORDER_MAIN)
	page.add_child(loop_card["panel"])
	var loop_vb: VBoxContainer = loop_card["vbox"]

	var loop_title := _make_label("LA BOUCLE DU JEU EN UN COUP D'ŒIL", 12, COL_GOLD, _font_bold)
	loop_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loop_vb.add_child(loop_title)

	var steps_row := HBoxContainer.new()
	steps_row.alignment = BoxContainer.ALIGNMENT_CENTER
	steps_row.add_theme_constant_override("separation", 6)
	loop_vb.add_child(steps_row)

	steps_row.add_child(_make_flow_step(_textures.get("ecole") as Texture2D, "1. Former", "Diplômes +\nScience"))
	steps_row.add_child(_make_flow_arrow())
	steps_row.add_child(_make_flow_step(_textures.get("farm") as Texture2D, "2. Produire", "Nourriture &\nArgent ($/s)"))
	steps_row.add_child(_make_flow_arrow())
	steps_row.add_child(_make_flow_step(_textures.get("science") as Texture2D, "3. Paliers 1→5", "Nouveaux\nbâtiments"))
	steps_row.add_child(_make_flow_arrow())
	steps_row.add_child(_make_flow_step(_textures.get("fusee") as Texture2D, "4. Fusée", "Poser + barre\nScience pleine"))

	# Grille 2x2 de fiches illustrées
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	page.add_child(grid)

	grid.add_child(_make_tip_card(
		"NOURRITURE & PILULES (SURVIE)",
		[_textures.get("tomato") as Texture2D, _textures.get("pill") as Texture2D],
		"• Posez une Jolie ferme tôt (Ouvriers) pour maintenir la jauge Agricole.\n• Au Palier 3, le Labo sans saveur produit des Pilules (Techniciens).\n• Si vos réserves alimentaires restent vides trop longtemps : Game Over !"
	))

	grid.add_child(_make_tip_card(
		"ÉCOLES & 100 CITOYENS FIXES",
		[_textures.get("etudiant") as Texture2D, _textures.get("lycee") as Texture2D],
		"• Votre ville compte 100 habitants : les écoles forment 1 élève à la fois.\n• Relancez les cycles ou ajustez +/- au survol de l'école.\n• Lycée & Université peuvent recruter parmi vos travailleurs.\n• Chaque école doublon du même type voit son prix doubler (×2)."
	))

	grid.add_child(_make_tip_card(
		"EMBAUCHE, REVENUS & BADGE PLEIN",
		[_textures.get("money") as Texture2D, _textures.get("bureaux") as Texture2D],
		"• Les diplômés vont automatiquement travailler (Ferme & Labo d'abord).\n• Le compteur +X $/s sous votre argent indique votre revenu global.\n• Le badge vert ✓ dans le coin d'un bâtiment indique qu'il est plein.",
		true
	))

	grid.add_child(_make_tip_card(
		"CONDITIONS DE VICTOIRE (PALIER 5)",
		[_textures.get("fusee") as Texture2D, _textures.get("science") as Texture2D],
		"• Atteignez le Palier 5 pour débloquer la Fusée qui décoiffe.\n• Construisez-la sur l'île (aucun ingénieur requis à l'intérieur).\n• Remplissez ensuite la barre de Science jusqu'au bout pour décoller !"
	))

	return page


# =============================================================================
# ONGLET 2 : BÂTIMENTS & MÉTIERS
# =============================================================================

func _build_buildings_tab() -> VBoxContainer:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)

	# Chaîne des diplômes
	var chain_card := _make_card(COL_CARD_ACCENT, COL_BORDER_MAIN)
	page.add_child(chain_card["panel"])
	var chain_vb: VBoxContainer = chain_card["vbox"]

	var chain_title := _make_label("PROGRESSION DES DIPLÔMES", 12, COL_GOLD, _font_bold)
	chain_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chain_vb.add_child(chain_title)

	var chain_row := HBoxContainer.new()
	chain_row.alignment = BoxContainer.ALIGNMENT_CENTER
	chain_row.add_theme_constant_override("separation", 6)
	chain_vb.add_child(chain_row)

	chain_row.add_child(_make_role_chip(_textures.get("etudiant") as Texture2D, "Sans diplôme", "Départ (100)"))
	chain_row.add_child(_make_flow_arrow("École"))
	chain_row.add_child(_make_role_chip(_textures.get("ouvrier") as Texture2D, "Ouvrier", "Ferme · Usine"))
	chain_row.add_child(_make_flow_arrow("Lycée"))
	chain_row.add_child(_make_role_chip(_textures.get("technicien") as Texture2D, "Technicien", "Bureaux · Labo"))
	chain_row.add_child(_make_flow_arrow("Univ."))
	chain_row.add_child(_make_role_chip(_textures.get("ingenieur") as Texture2D, "Ingénieur", "Datacenter"))

	# Grille 3x3 des 9 bâtiments
	var bld_grid := GridContainer.new()
	bld_grid.columns = 3
	bld_grid.add_theme_constant_override("h_separation", 8)
	bld_grid.add_theme_constant_override("v_separation", 8)
	page.add_child(bld_grid)

	var entries: Array[Dictionary] = [
		{
			"tex": "farm", "role": "ouvrier", "tier": "P0", "tier_col": COL_BADGE_P0,
			"name": "Jolie ferme",
			"desc": "Produit la nourriture agricole (+1 $/s/pers). Indispensable dès le début."
		},
		{
			"tex": "usine", "role": "ouvrier", "tier": "P1", "tier_col": COL_BADGE_P1,
			"name": "Usine polluante",
			"desc": "Grosse capacité d'Ouvriers (16) pour booster vos revenus (+2 $/s/pers)."
		},
		{
			"tex": "bureaux", "role": "technicien", "tier": "P2", "tier_col": COL_BADGE_P2,
			"name": "Bureaux ennuyeux",
			"desc": "Emploie des Techniciens pour un revenu solide (+6 $/s/pers)."
		},
		{
			"tex": "labo", "role": "technicien", "tier": "P3", "tier_col": COL_BADGE_P3,
			"name": "Labo sans saveur",
			"desc": "Fabrique les Pilules vitales dès le Palier 3 (+5 $/s/pers)."
		},
		{
			"tex": "datacenter", "role": "ingenieur", "tier": "P4", "tier_col": COL_BADGE_P4,
			"name": "Datacenter",
			"desc": "Revenu massif grâce aux Ingénieurs (+35 $/s/pers) pour financer la Fusée."
		},
		{
			"tex": "fusee", "role": "science", "tier": "P5", "tier_col": COL_BADGE_P5,
			"name": "Fusée qui décoiffe",
			"desc": "Objectif final ! Posez-la puis remplissez la barre de Science pour gagner."
		},
		{
			"tex": "ecole", "role": "ouvrier", "tier": "P0", "tier_col": COL_BADGE_P0,
			"name": "École facile",
			"desc": "Forme des Ouvriers (6s) · +1 Science par diplômé. Prix ×2 par doublon."
		},
		{
			"tex": "lycee", "role": "technicien", "tier": "P2", "tier_col": COL_BADGE_P2,
			"name": "École plus dure",
			"desc": "Forme des Techniciens (12,5s) · +5 Science par diplômé."
		},
		{
			"tex": "universite", "role": "ingenieur", "tier": "P4", "tier_col": COL_BADGE_P4,
			"name": "École très dure",
			"desc": "Forme des Ingénieurs (19s) · +18 Science par diplômé."
		}
	]

	for item: Dictionary in entries:
		bld_grid.add_child(_make_building_card(item))

	return page


# =============================================================================
# ONGLET 3 : COMMANDES & ASTUCES
# =============================================================================

func _build_controls_tab() -> VBoxContainer:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)

	var ctrl_card := _make_card(COL_CARD_BG, COL_BORDER_SOFT)
	page.add_child(ctrl_card["panel"])
	var ctrl_vb: VBoxContainer = ctrl_card["vbox"]

	ctrl_vb.add_child(_make_label("COMMANDES SOURIS & CLAVIER", 12, COL_GOLD, _font_bold))

	var shortcuts: Array[Array] = [
		["Clic gauche", "Sélectionner un bâtiment en bas puis le poser sur une zone verte de l'île."],
		["Maj + Clic gauche", "Poser plusieurs exemplaires du même bâtiment à la suite."],
		["Clic droit (barre du bas)", "Afficher la fiche détaillée d'un bâtiment (prix, production, capacité)."],
		["Survol d'un bâtiment", "Voir les travailleurs en poste, ou régler +/- et relancer une école (Maj = ±5)."],
		["Clic droit / Échap", "Annuler le placement ou le mode suppression en cours."],
		["Molette / Glisser", "Zoomer sur l'île et déplacer la caméra librement."],
		["Bouton Poubelle", "Activer la suppression : cliquez sur un bâtiment posé pour le démolir."],
		["Icône Innovations", "Ouvrir la Route des innovations à tout moment pour voir tous les paliers."]
	]

	for entry: Array in shortcuts:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		ctrl_vb.add_child(row)

		var pill := _make_keycap(String(entry[0]))
		row.add_child(pill)

		var desc := _make_label(String(entry[1]), 12, COL_WHITE, _font_body)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		desc.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(desc)

	# Encart astuces stratégiques
	var tips_card := _make_card(COL_CARD_ACCENT, COL_GOLD)
	page.add_child(tips_card["panel"])
	var tips_vb: VBoxContainer = tips_card["vbox"]

	var tips_header := HBoxContainer.new()
	tips_header.add_theme_constant_override("separation", 8)
	tips_vb.add_child(tips_header)

	tips_header.add_child(_make_raw_icon(_textures.get("science") as Texture2D, Vector2(20, 20)))
	tips_header.add_child(_make_label("ASTUCES POUR RÉUSSIR VOTRE PARTIE", 12, COL_GOLD, _font_bold))

	var tips_lbl := _make_label(
		"• Surveillez le bouton « Relancer » au-dessus de vos écoles pour ne jamais couper votre gain de Science.\n"
		+ "• Les écoles supérieures (Lycée, Université) rapportent beaucoup plus de Science que l'École facile.\n"
		+ "• Dès le Palier 3, posez rapidement un Labo sans saveur : il est prioritaire à l'embauche des Techniciens.\n"
		+ "• Au Palier 4, un ou deux Datacenters avec des Ingénieurs financent vite les 55 000 $ de la Fusée !",
		12,
		COL_CREAM,
		_font_body
	)
	tips_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tips_vb.add_child(tips_lbl)

	return page


# =============================================================================
# COMPOSANTS VISUELS RÉUTILISABLES
# =============================================================================

func _make_card(bg_color: Color, border_color: Color) -> Dictionary:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var st := StyleBoxFlat.new()
	st.bg_color = bg_color
	st.border_width_left = 1
	st.border_width_top = 1
	st.border_width_right = 1
	st.border_width_bottom = 2
	st.border_color = border_color
	st.corner_radius_top_left = 12
	st.corner_radius_top_right = 12
	st.corner_radius_bottom_right = 12
	st.corner_radius_bottom_left = 12
	st.content_margin_left = 10.0
	st.content_margin_right = 10.0
	st.content_margin_top = 7.0
	st.content_margin_bottom = 8.0
	panel.add_theme_stylebox_override("panel", st)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	panel.add_child(vbox)
	return {"panel": panel, "vbox": vbox}


func _make_flow_step(tex: Texture2D, title_text: String, sub_text: String) -> PanelContainer:
	var card := _make_card(COL_CARD_BG, COL_BORDER_SOFT)
	var panel: PanelContainer = card["panel"]
	panel.custom_minimum_size = Vector2(158.0, 0.0)
	var vb: VBoxContainer = card["vbox"]
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 3)

	var icon := _make_raw_icon(tex, Vector2(38, 38))
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(icon)

	var title := _make_label(title_text, 13, COL_GOLD, _font_bold)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)

	var sub := _make_label(sub_text, 11, COL_MINT, _font_body)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)
	return panel


func _make_flow_arrow(caption: String = "") -> VBoxContainer:
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 0)
	if caption != "":
		var cap := _make_label(caption, 10, COL_MUTED, _font_bold)
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(cap)
	var arrow := _make_label("→", 20, COL_GOLD, _font_title)
	arrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(arrow)
	return vb


func _make_role_chip(tex: Texture2D, title_text: String, sub_text: String) -> PanelContainer:
	var card := _make_card(COL_CARD_BG, COL_BORDER_SOFT)
	var panel: PanelContainer = card["panel"]
	panel.custom_minimum_size = Vector2(142.0, 0.0)
	var vb: VBoxContainer = card["vbox"]
	vb.add_theme_constant_override("separation", 3)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	vb.add_child(row)

	row.add_child(_make_raw_icon(tex, Vector2(30, 30)))
	var title := _make_label(title_text, 12, COL_WHITE, _font_bold)
	row.add_child(title)

	var sub := _make_label(sub_text, 11, COL_MINT, _font_body)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)
	return panel


func _make_tip_card(
	title_text: String,
	icons: Array,
	body_text: String,
	include_check_badge: bool = false
) -> PanelContainer:
	var card := _make_card(COL_CARD_BG, COL_BORDER_SOFT)
	var panel: PanelContainer = card["panel"]
	var vb: VBoxContainer = card["vbox"]

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	header.alignment = BoxContainer.ALIGNMENT_BEGIN
	vb.add_child(header)

	for icon_var: Variant in icons:
		var tex: Texture2D = icon_var as Texture2D
		if tex != null:
			header.add_child(_make_icon_badge(tex, Vector2(30, 30), Color(0.14, 0.29, 0.18, 1.0), COL_BORDER_SOFT))

	if include_check_badge:
		header.add_child(_make_check_badge_preview())

	var title := _make_label(title_text, 12, COL_GOLD, _font_bold)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(title)

	var body := _make_label(body_text, 12, COL_WHITE, _font_body)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(body)

	return panel


func _make_building_card(item: Dictionary) -> PanelContainer:
	var card := _make_card(COL_CARD_BG, COL_BORDER_SOFT)
	var panel: PanelContainer = card["panel"]
	var vb: VBoxContainer = card["vbox"]
	vb.add_theme_constant_override("separation", 5)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	vb.add_child(top)

	var bld_tex: Texture2D = _textures.get(String(item.get("tex", "")), null) as Texture2D
	top.add_child(_make_icon_badge(bld_tex, Vector2(36, 36), Color(0.15, 0.30, 0.19, 1.0), COL_BORDER_SOFT))

	var meta_vb := VBoxContainer.new()
	meta_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	meta_vb.add_theme_constant_override("separation", 3)
	top.add_child(meta_vb)

	var name_lbl := _make_label(String(item.get("name", "")), 13, COL_WHITE, _font_bold)
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	meta_vb.add_child(name_lbl)

	var badges_row := HBoxContainer.new()
	badges_row.add_theme_constant_override("separation", 6)
	meta_vb.add_child(badges_row)

	var tier_pill := PanelContainer.new()
	var pill_st := StyleBoxFlat.new()
	pill_st.bg_color = item.get("tier_col", COL_BADGE_P0) as Color
	pill_st.corner_radius_top_left = 6
	pill_st.corner_radius_top_right = 6
	pill_st.corner_radius_bottom_right = 6
	pill_st.corner_radius_bottom_left = 6
	pill_st.content_margin_left = 6.0
	pill_st.content_margin_right = 6.0
	pill_st.content_margin_top = 1.0
	pill_st.content_margin_bottom = 1.0
	tier_pill.add_theme_stylebox_override("panel", pill_st)
	tier_pill.add_child(_make_label(String(item.get("tier", "P0")), 10, COL_WHITE, _font_bold))
	badges_row.add_child(tier_pill)

	var role_tex: Texture2D = _textures.get(String(item.get("role", "")), null) as Texture2D
	if role_tex != null:
		badges_row.add_child(_make_raw_icon(role_tex, Vector2(20, 20)))

	var desc := _make_label(String(item.get("desc", "")), 11, COL_MINT, _font_body)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(desc)

	return panel


func _make_icon_badge(tex: Texture2D, icon_size: Vector2, bg_col: Color, border_col: Color) -> PanelContainer:
	var frame := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = bg_col
	st.border_width_left = 1
	st.border_width_top = 1
	st.border_width_right = 1
	st.border_width_bottom = 1
	st.border_color = border_col
	st.corner_radius_top_left = 8
	st.corner_radius_top_right = 8
	st.corner_radius_bottom_right = 8
	st.corner_radius_bottom_left = 8
	st.content_margin_left = 3.0
	st.content_margin_right = 3.0
	st.content_margin_top = 3.0
	st.content_margin_bottom = 3.0
	frame.add_theme_stylebox_override("panel", st)
	frame.add_child(_make_raw_icon(tex, icon_size))
	return frame


func _make_raw_icon(tex: Texture2D, icon_size: Vector2) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = tex
	tr.custom_minimum_size = icon_size
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return tr


func _make_check_badge_preview() -> PanelContainer:
	var badge := PanelContainer.new()
	badge.custom_minimum_size = Vector2(26.0, 26.0)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.20, 0.74, 0.35, 1.0)
	st.border_width_left = 2
	st.border_width_top = 2
	st.border_width_right = 2
	st.border_width_bottom = 2
	st.border_color = Color(0.98, 0.99, 0.96, 1.0)
	st.corner_radius_top_left = 13
	st.corner_radius_top_right = 13
	st.corner_radius_bottom_right = 13
	st.corner_radius_bottom_left = 13
	badge.add_theme_stylebox_override("panel", st)

	var lbl := _make_label("✓", 14, Color.WHITE, _font_title)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_child(lbl)
	return badge


func _make_keycap(text: String) -> PanelContainer:
	var cap := PanelContainer.new()
	cap.custom_minimum_size = Vector2(182.0, 26.0)
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.16, 0.34, 0.21, 1.0)
	st.border_width_left = 1
	st.border_width_top = 1
	st.border_width_right = 1
	st.border_width_bottom = 2
	st.border_color = COL_GOLD
	st.corner_radius_top_left = 7
	st.corner_radius_top_right = 7
	st.corner_radius_bottom_right = 7
	st.corner_radius_bottom_left = 7
	st.content_margin_left = 8.0
	st.content_margin_right = 8.0
	st.content_margin_top = 2.0
	st.content_margin_bottom = 2.0
	cap.add_theme_stylebox_override("panel", st)

	var lbl := _make_label(text, 11, COL_CREAM, _font_bold)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cap.add_child(lbl)
	return cap


func _make_label(text: String, font_size: int, color: Color, font: Font) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_override("font", font)
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	return lbl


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

	var normal := _make_btn_style(bg_color, bg_color.lightened(0.22))
	var hover := _make_btn_style(bg_color.lightened(0.14), COL_CREAM)
	var pressed := _make_btn_style(bg_color.darkened(0.14), COL_GOLD)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", hover)


func _make_btn_style(bg: Color, border: Color) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_width_left = 1
	st.border_width_top = 1
	st.border_width_right = 1
	st.border_width_bottom = 2
	st.border_color = border
	st.corner_radius_top_left = 9
	st.corner_radius_top_right = 9
	st.corner_radius_bottom_right = 9
	st.corner_radius_bottom_left = 9
	st.content_margin_left = 10.0
	st.content_margin_right = 10.0
	st.content_margin_top = 4.0
	st.content_margin_bottom = 4.0
	return st


# =============================================================================
# NAVIGATION & LAYOUT RESPONSIF
# =============================================================================

func _select_tab(index: int) -> void:
	_active_tab = clampi(index, 0, maxi(_tab_pages.size() - 1, 0))
	for i: int in range(_tab_pages.size()):
		_tab_pages[i].visible = (i == _active_tab)
	for i: int in range(_tab_buttons.size()):
		var col: Color = COL_BTN_TAB_ACTIVE if i == _active_tab else COL_BTN_TAB
		_apply_button_color(_tab_buttons[i], col)
	if is_instance_valid(_scroll):
		_scroll.scroll_vertical = 0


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
	if not vp or not is_instance_valid(_panel):
		return
	var vp_size: Vector2 = vp.get_visible_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return

	var target_w: float = minf(MAX_PANEL_WIDTH, maxf(vp_size.x - VIEWPORT_MARGIN * 2.0, 360.0))
	var target_h: float = minf(MAX_PANEL_HEIGHT, maxf(vp_size.y - VIEWPORT_MARGIN * 2.0, 280.0))
	_panel.custom_minimum_size = Vector2(target_w, target_h)
	_panel.size = Vector2(target_w, target_h)
	_panel.position = (vp_size - _panel.size) * 0.5
