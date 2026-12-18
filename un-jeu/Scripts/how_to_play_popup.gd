class_name HowToPlayPopup
extends CanvasLayer

## Carnet du Maire — pense-bête illustré à double page ouvert depuis le bouton (i).
## Une seule double page claire et sans spoiler (ne révèle pas les pilules ni le labo).

signal closed
signal replay_tutorial_requested

const FONT_BALOO_PATH := "res://Fonts/Baloo2-VariableFont_wght.ttf"
const FONT_FREDOKA_PATH := "res://Fonts/Fredoka-VariableFont_wdth,wght.ttf"

const TEX_BATIMENTS_PATH := "res://Assets/spritesheet_batiments.png"
const TEX_FARM_PATH := "res://Assets/Batiment/femre_avec_champ.png"
const TEX_METIERS_PATH := "res://Assets/Ressources/Icônes métiers et économie colorées.png"
const TEX_TOMATO_PATH := "res://Assets/Ressources/tomato.png"
const TEX_SCIENCE_PATH := "res://Assets/Ressources/science.png"
const TEX_MASCOT_PATH := "res://Assets/Tuto/la_jolie_madame.png"

# Palette UniverCity (reliure forêt + pages miel/crème + accents ambre)
const COL_BACKDROP := Color(0.06, 0.13, 0.08, 0.68)
const COL_PINE_COVER := Color("#2B5332")
const COL_PINE_DARK := Color("#1D3B23")
const COL_LEAF_SPINE := Color("#457849")
const COL_BUTTER_PAGE := Color("#FFF5D6")
const COL_HONEY_BAND := Color("#FDE49B")
const COL_PAGE_RULE := Color(0.76, 0.63, 0.36, 0.45)
const COL_AMBER_TAB := Color("#F29922")
const COL_AMBER_DARK := Color("#C97510")
const COL_FOREST_INK := Color("#1B3B22")
const COL_MOSS_MUTED := Color("#4E6E52")
const COL_BERRY_ALERT := Color("#D94B38")
const COL_GRASS_DISC := Color("#CFE8A9")
const COL_SKY_DISC := Color("#D9EFF7")
const COL_CREAM_LIGHT := Color("#FFFBF0")

const MAX_BOOK_WIDTH: float = 920.0
const MAX_BOOK_HEIGHT: float = 540.0
const VIEWPORT_MARGIN: float = 18.0

var _ui_built: bool = false
var _is_open: bool = false

var _font_display: Font
var _font_bold: Font
var _font_body: Font

var _textures: Dictionary = {}

var _backdrop: ColorRect
var _book_root: Control
var _cover_panel: PanelContainer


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


func open_popup(_tab_index: int = 0) -> void:
	_ensure_ui_built()
	_is_open = true
	visible = true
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
	_textures["science"] = _load_tex(TEX_SCIENCE_PATH)
	_textures["money"] = _make_atlas(sheet_metiers, Rect2(482.3751, 463.91824, 353.69266, 414.21536))
	_textures["etudiant"] = _make_atlas(sheet_metiers, Rect2(1332.0, 0.0, 442.0, 440.0))

	_textures["farm"] = _load_tex(TEX_FARM_PATH)
	_textures["ecole"] = _make_atlas(sheet_bat, Rect2(0.0, 647.6, 233.5, 204.4))
	_textures["fusee"] = _make_atlas(sheet_bat, Rect2(0.0, 445.8, 226.8, 204.8))


# =============================================================================
# STRUCTURE DU CARNET À DOUBLE PAGE UNIQUE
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

	# Couverture verte reliée qui encadre la double page crème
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

	# Feuille double page ensoleillée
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

	# Pliure centrale ombrée du carnet
	var spine_fx := _BookSpineOverlay.new()
	spine_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	spine_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet_stack.add_child(spine_fx)

	var inner_vbox := VBoxContainer.new()
	inner_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inner_vbox.add_theme_constant_override("separation", 0)
	sheet_stack.add_child(inner_vbox)

	var spread := _build_main_spread()
	spread.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spread.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inner_vbox.add_child(spread)

	inner_vbox.add_child(_build_book_footer())

	# Bouton fermer tactile dans le coin supérieur droit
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

	_update_layout()


func _build_main_spread() -> HBoxContainer:
	var spread := HBoxContainer.new()
	spread.add_theme_constant_override("separation", 0)

	# --- PAGE GAUCHE : le parcours illustré en 4 étapes (sans spoiler) ---
	var left_col: Dictionary = _make_page_column(26, 20, 22, 12)
	spread.add_child(left_col["container"])
	var left_page: VBoxContainer = left_col["vbox"]

	left_page.add_child(_make_label("Comment gagner une partie", 22, COL_PINE_COVER, _font_display))

	var lead := _make_label(
		"Faites grandir votre ville de 100 habitants, franchissez les 5 paliers d'innovation puis faites décoller la fusée.",
		13,
		COL_MOSS_MUTED,
		_font_body
	)
	lead.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left_page.add_child(lead)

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
				"desc": "Produisez des vivres et de l'argent"
			},
			{
				"num": "3",
				"tex": _textures.get("science") as Texture2D,
				"title": "Franchir les 5 paliers",
				"desc": "Débloquez de nouveaux métiers et bâtiments"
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

	# --- PAGE DROITE : les 4 règles clés + mascotte (sans spoiler) ---
	var right_col: Dictionary = _make_page_column(24, 20, 26, 12)
	spread.add_child(right_col["container"])
	var right_page: VBoxContainer = right_col["vbox"]

	right_page.add_child(_make_label("Les quatre règles à retenir", 21, COL_PINE_COVER, _font_display))

	right_page.add_child(_make_rule_entry(
		[_textures.get("tomato") as Texture2D],
		"Surveillez vos vivres",
		"Posez une Jolie ferme dès le départ pour nourrir votre population. Si vos réserves alimentaires restent vides trop longtemps, c'est Game Over.",
		COL_GRASS_DISC
	))
	right_page.add_child(_make_page_rule())

	right_page.add_child(_make_rule_entry(
		[_textures.get("etudiant") as Texture2D, _textures.get("ecole") as Texture2D],
		"Vos 100 habitants sont fixes",
		"Une école forme un élève à la fois puis attend votre clic sur Relancer. Survolez-la pour ajuster le nombre d'élèves. Chaque école en double coûte deux fois plus cher.",
		COL_SKY_DISC
	))
	right_page.add_child(_make_page_rule())

	right_page.add_child(_make_rule_entry(
		[_textures.get("money") as Texture2D],
		"Lisez votre ville d'un coup d'œil",
		"Les diplômés rejoignent seuls un poste libre (la nourriture en priorité). Le revenu global (+$/s) s'affiche sous votre solde, et la pastille verte indique un bâtiment plein.",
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

	var mascot_mini := _make_raw_icon(_textures.get("mascot") as Texture2D, Vector2(24, 34))
	hbox.add_child(mascot_mini)

	var brand := _make_label("Carnet du Maire", 14, COL_PINE_COVER, _font_display)
	hbox.add_child(brand)

	hbox.add_child(_make_v_divider(16.0))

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
# COMPOSANTS DU CARNET
# =============================================================================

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
	vb.add_theme_constant_override("separation", 9)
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
	icon_col.custom_minimum_size = Vector2(72.0, 0.0)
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


# =============================================================================
# INTERACTION & LAYOUT
# =============================================================================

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

	_book_root.size = Vector2(total_w, total_h)
	_book_root.position = (vp_size - _book_root.size) * 0.5

	_cover_panel.position = Vector2.ZERO
	_cover_panel.size = Vector2(total_w, total_h)

	var close_btn: Control = _book_root.get_node_or_null("CloseBookBtn") as Control
	if is_instance_valid(close_btn):
		close_btn.position = Vector2(total_w - close_btn.size.x + 8.0, -10.0)


# =============================================================================
# ÉLÉMENTS ILLUSTRÉS DESSINÉS SUR LA PAGE
# =============================================================================

class _BookSpineOverlay extends Control:
	func _draw() -> void:
		var mid_x: float = size.x * 0.5
		var h: float = size.y - 50.0
		if h <= 0.0:
			return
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

		var centers: Array[Vector2] = []
		for i: int in range(n):
			var cx: float = 64.0 if (i % 2 == 0) else 86.0
			var cy: float = margin_y + float(i) * step_h
			centers.append(Vector2(cx, cy))

		for i: int in range(n - 1):
			var a: Vector2 = centers[i]
			var b: Vector2 = centers[i + 1]
			var segs: int = 12
			for s: int in range(segs):
				if s % 2 == 1:
					continue
				var t0: float = float(s) / float(segs)
				var t1: float = float(s + 1) / float(segs)
				draw_line(a.lerp(b, t0), a.lerp(b, t1), Color("#D69E3B"), 3.0, true)

		for i: int in range(n):
			var st: Dictionary = _steps[i]
			var c: Vector2 = centers[i]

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
