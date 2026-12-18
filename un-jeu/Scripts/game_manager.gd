extends Node2D

## Références aux nœuds de la scène
@onready var sol: TileMapLayer = $Sol
@onready var decoration: TileMapLayer = $Decoration
@onready var buildings_container: Node2D = $Buildings
@onready var preview_sprite: Sprite2D = $PreviewSprite
@onready var island_zone: Polygon2D = $IslandZone
@onready var zone_bloquees: Area2D = $ZonesBlocages
@onready var map_background: Sprite2D = $MapBackground
@onready var canvas_layer: CanvasLayer = $CanvasLayer
@onready var camera: Camera2D = $Camera2D

### Bouton de suppression de bâtiments
@onready var delete_btn: TextureButton = $CanvasLayer/BarreDelete/delete

### Bâtiments (ordre strict 0..8)
@onready var ferme_btn: TextureButton = $CanvasLayer/BarreBatiment/HBoxContainer/Ferme
@onready var usine_btn: TextureButton = $CanvasLayer/BarreBatiment/HBoxContainer/Usine
@onready var gratte_ciel_btn: TextureButton = $"CanvasLayer/BarreBatiment/HBoxContainer/Gratte-ciel"
@onready var labo_btn: TextureButton = $CanvasLayer/BarreBatiment/HBoxContainer/Labo
@onready var tour_btn: TextureButton = $CanvasLayer/BarreBatiment/HBoxContainer/Tour
@onready var fusee_btn: TextureButton = $CanvasLayer/BarreBatiment/HBoxContainer/Fusee
@onready var ecole_btn: TextureButton = $CanvasLayer/BarreBatiment/HBoxContainer/Ecole
@onready var lycee_btn: TextureButton = $CanvasLayer/BarreBatiment/HBoxContainer/Lycee
@onready var universite_btn: TextureButton = $CanvasLayer/BarreBatiment/HBoxContainer/Universite

@onready var info_batiment: TextureRect = $CanvasLayer/InfoAchatBatiment
@export var images_infos: Array[Texture2D]
@onready var label_prix_batiment: Label = $CanvasLayer/InfoAchatBatiment/LabelPrixBatiment
@onready var label_argent_science: Label = $CanvasLayer/InfoAchatBatiment/LabelArgentScience
@onready var label_capacite: Label = $CanvasLayer/InfoAchatBatiment/LabelCapacite

# Bouton pour afficher la route des innovations
@onready var bouton_innovations: TextureButton = $CanvasLayer/PanneauGauche/VBoxContainer/BoutonInnovations

## Ressources : argent, science, population et besoins
@onready var money: Label = $CanvasLayer/PanelArgent/HBoxContainer/BoxArgent/Argent
@onready var money_income_label: Label = $CanvasLayer/PanelArgent/HBoxContainer/BoxArgent/GainArgent
@onready var progress_bar_science: ProgressBar = $CanvasLayer/PanelScience/ContainerScience/BoxScience/ProgressBarScience
@onready var science: Label = $CanvasLayer/PanelScience/ContainerScience/BoxScience/ProgressBarScience/Science
@onready var population_label: Label = $CanvasLayer/PanelPopulation/HBoxContainer/BoxPopulation/PopulationLabel
@onready var population_manager: PopulationManager = $PopulationManager
@onready var resource_manager: ResourceManager = $ResourceManager

## HUD Ressources (Agricole = PanneauFoodBio, Pilules = PanneauFoodPill)
@onready var panel_agricole: PanelContainer = $CanvasLayer/PanneauFoodBio
@onready var pic_food_bio: TextureRect = $CanvasLayer/PanneauFoodBio/HBoxContainer/PicFoodBio
@onready var barre_food_bio: ProgressBar = $CanvasLayer/PanneauFoodBio/HBoxContainer/VBoxBio/BarreFoodBio
@onready var value_food_bio: Label = $CanvasLayer/PanneauFoodBio/HBoxContainer/VBoxBio/BarreFoodBio/ValueFoodBio
@onready var status_food_bio: Label = $CanvasLayer/PanneauFoodBio/HBoxContainer/VBoxBio/StatusFoodBio

@onready var panel_pilules: PanelContainer = $CanvasLayer/PanneauFoodPill
@onready var pic_food_pill: TextureRect = $CanvasLayer/PanneauFoodPill/HBoxContainer/IconContainer/PicFoodPill
@onready var lock_food_pill: TextureRect = $CanvasLayer/PanneauFoodPill/HBoxContainer/IconContainer/LockFoodPill
@onready var barre_food_pill: ProgressBar = $CanvasLayer/PanneauFoodPill/HBoxContainer/VBoxPill/BarreFoodPill
@onready var value_food_pill: Label = $CanvasLayer/PanneauFoodPill/HBoxContainer/VBoxPill/BarreFoodPill/ValueFoodPill
@onready var status_food_pill: Label = $CanvasLayer/PanneauFoodPill/HBoxContainer/VBoxPill/StatusFoodPill

## Game Over
@onready var game_over_layer: CanvasLayer = $GameOverLayer
@onready var game_over_reason_label: Label = $GameOverLayer/CenterContainer/Panel/VBox/ReasonLabel
@onready var game_over_stats_label: Label = $GameOverLayer/CenterContainer/Panel/VBox/StatsLabel
@onready var restart_game_over_btn: Button = $GameOverLayer/CenterContainer/Panel/VBox/ButtonsBox/RestartGameOverBtn
@onready var main_menu_game_over_btn: Button = $GameOverLayer/CenterContainer/Panel/VBox/ButtonsBox/MainMenuGameOverBtn

## WorldTimer
@onready var world_timer: GameTimer = $WorldTimer

## Route des innovations
@onready var popup: Control = $CanvasLayer/PopupRouteInnovation
@onready var pics_innovations: Array[TextureRect] = [
	$CanvasLayer/PopupRouteInnovation/fondInnovationNiveau/picInnovation2,
	$CanvasLayer/PopupRouteInnovation/fondInnovationNiveau/picInnovation3,
	$CanvasLayer/PopupRouteInnovation/fondInnovationNiveau/picInnovation4,
	$CanvasLayer/PopupRouteInnovation/fondInnovationNiveau/picInnovation5,
	$CanvasLayer/PopupRouteInnovation/fondInnovationNiveau/picInnovation6
]
@onready var fleches_innovations: Array[CleanArrow] = [
	$CanvasLayer/PopupRouteInnovation/fondInnovationNiveau/fleche1,
	$CanvasLayer/PopupRouteInnovation/fondInnovationNiveau/fleche2,
	$CanvasLayer/PopupRouteInnovation/fondInnovationNiveau/fleche3,
	$CanvasLayer/PopupRouteInnovation/fondInnovationNiveau/fleche4,
	$CanvasLayer/PopupRouteInnovation/fondInnovationNiveau/fleche5
]

# Bouton pour afficher les stats supplémentaires
@onready var extra_stats_toggle_btn: TextureButton = $CanvasLayer/ExtraStatsToggle
@onready var panneau_gauche: PanelContainer = $CanvasLayer/PanneauGauche
@onready var panel_argent: PanelContainer = $CanvasLayer/PanelArgent
@onready var panel_science: PanelContainer = $CanvasLayer/PanelScience
@onready var panel_population: PanelContainer = $CanvasLayer/PanelPopulation

# Boutons home et info
@onready var bouton_home: TextureButton = $CanvasLayer/HomeBtn
@onready var bouton_info: TextureButton = $CanvasLayer/InfosBtn

# Boutons pour les paramètres
@onready var slider_musique: HSlider = $FenetreParam/SliderMusique
@onready var slider_sfx: HSlider = $FenetreParam/SliderSFX

@onready var bouton_inno: TextureButton = $CanvasLayer/PanneauGauche/VBoxContainer/BoutonInnovations

# Positions des éléments du panneau latéral gauche
@onready var position_argent: Vector2 = $CanvasLayer/PanelArgent.position
@onready var position_science: Vector2 = $CanvasLayer/PanelScience.position

## Scènes de bâtiments
@export var building_scene: PackedScene = preload("res://Scenes/Building.tscn")
const FARM_SCENE_PATH := "res://Scenes/farm.tscn"
@export var farm_scene: PackedScene = preload("res://Scenes/farm.tscn")
@export var usine_scene: PackedScene = preload("res://Scenes/usine.tscn")
@export var bureaux_scene: PackedScene = preload("res://Scenes/bureaux.tscn")
@export var labo_scene: PackedScene = preload("res://Scenes/labo.tscn")
@export var datacenter_scene: PackedScene = preload("res://Scenes/datacenter.tscn")
@export var fusee_scene: PackedScene = preload("res://Scenes/fusee.tscn")

@export var ecole_scene: PackedScene = preload("res://Scenes/ecole.tscn")
@export var lycee_scene: PackedScene = preload("res://Scenes/lycee.tscn")
@export var universite_scene: PackedScene = preload("res://Scenes/universite.tscn")

## Fenêtre Quitter
@onready var fenetre_exit: ConfirmationDialog = $FenetreExit

## Fenêtre Recommencer
@onready var fenetre_restart: ConfirmationDialog = $FenetreRestart

## Home Menu
@onready var fenetre_home: Control = $CanvasLayer/MenuHome
@onready var infos_btn: TextureButton = $CanvasLayer/InfosBtn
@onready var quit_btn: TextureButton = $CanvasLayer/MenuHome/fondHome/QuitBtn
@onready var exit_btn: TextureButton = $CanvasLayer/MenuHome/fondHome/ExitBtn
@onready var restart_btn: TextureButton = $CanvasLayer/MenuHome/fondHome/RestartBtn
@onready var credits_btn: TextureButton = $CanvasLayer/MenuHome/fondHome/CreditsBtn
@onready var settings_btn: TextureButton = $CanvasLayer/MenuHome/fondHome/SettingsBtn

# Paramètres de déblocage des bâtiments par paliers de science
var palier_science: int = 0
const PALIER_MAX: int = 5

# Fenêtres Crédits / Paramètres
@onready var fenetre_credit: Window = $FenetreCredit
@onready var fenetre_param: Window = $FenetreParam

# Popup Palier (PopupNiveau)
@onready var popup_niveau: Control = $CanvasLayer/PopupNiveau
@onready var fenetre_niveau: TextureRect = $CanvasLayer/PopupNiveau/fondInnovationNiveau
@onready var image_niveau: TextureRect = $CanvasLayer/PopupNiveau/fondInnovationNiveau/picInnovationNiv
@onready var texte_niveau: Label = $CanvasLayer/PopupNiveau/fondInnovationNiveau/lblInnovationNiv
@onready var next_button: TextureButton = $CanvasLayer/PopupNiveau/fondInnovationNiveau/nextButton
@onready var lbl_description: Label = $CanvasLayer/PopupNiveau/fondInnovationNiveau/lblDescription
@export var spritesheet_paliers: Texture2D
@export var taille_sprite: Vector2 = Vector2(128, 128)
@onready var pic_nouv_bat1: TextureRect = $CanvasLayer/PopupNiveau/fondNouveauxBatiments/picNouvBat1
@onready var pic_nouv_bat2: TextureRect = $CanvasLayer/PopupNiveau/fondNouveauxBatiments/picNouvBat2
@onready var fond_nouveaux_batiments: TextureRect = $CanvasLayer/PopupNiveau/fondNouveauxBatiments
@onready var next_button_batiments: TextureButton = $CanvasLayer/PopupNiveau/fondNouveauxBatiments/nextButton
@onready var fond_nouvelle_ressource: TextureRect = $CanvasLayer/PopupNiveau/fondNouvelleRessource
@onready var next_button_ressource: TextureButton = $CanvasLayer/PopupNiveau/fondNouvelleRessource/nextButton
@onready var lbl_new_ressource: RichTextLabel = $CanvasLayer/PopupNiveau/fondNouvelleRessource/lblNewRessource
@onready var pic_new_ressource: TextureRect = $CanvasLayer/PopupNiveau/fondNouvelleRessource/picNewRessource
var etape_popup: int = 0

@export var images_batiments: Array[Texture2D]
@export var images_innovations: Array[Texture2D]

# Gestion des jauges
@onready var jauges: VBoxContainer = $CanvasLayer/PanneauGauche/VBoxContainer/Jauges
@onready var cadenas_tech: TextureRect = $CanvasLayer/CadenasTech
@onready var cadenas_inge: TextureRect = $CanvasLayer/CadenasInge
@onready var pic_tech: TextureRect = $CanvasLayer/PanneauGauche/VBoxContainer/Jauges/HBoxContainer2/picTech
@onready var pic_inge: TextureRect = $CanvasLayer/PanneauGauche/VBoxContainer/Jauges/HBoxContainer3/picInge
@onready var barre_non_qualif: ProgressBar = $CanvasLayer/PanneauGauche/VBoxContainer/Jauges/HBoxContainer4/VBoxContainer/BarreChomageOuvrier
@onready var lbl_nonQualif: Label = $CanvasLayer/PanneauGauche/VBoxContainer/Jauges/HBoxContainer4/VBoxContainer/BarreChomageOuvrier/lblNonQualif
@onready var lbl_ouvrier_chomage: Label = $CanvasLayer/PanneauGauche/VBoxContainer/Jauges/HBoxContainer/VBoxContainer/BarreChomageOuvrier/lblOuvrierChomage
@onready var lbl_ouvrier_poste: Label = $CanvasLayer/PanneauGauche/VBoxContainer/Jauges/HBoxContainer/VBoxContainer/BarreEnPosteOuvrier/lblOuvrierPoste
@onready var lbl_tech_chomage: Label = $CanvasLayer/PanneauGauche/VBoxContainer/Jauges/HBoxContainer2/VBoxContainer/BarreChomageTech/lblTechChomage
@onready var lbl_tech_poste: Label = $CanvasLayer/PanneauGauche/VBoxContainer/Jauges/HBoxContainer2/VBoxContainer/BarreEnPosteTech/lblTechPoste
@onready var lbl_inge_chomage: Label = $CanvasLayer/PanneauGauche/VBoxContainer/Jauges/HBoxContainer3/VBoxContainer/BarreChomageInge/lblIngeChomage
@onready var lbl_inge_poste: Label = $CanvasLayer/PanneauGauche/VBoxContainer/Jauges/HBoxContainer3/VBoxContainer/BarreEnPosteInge/lblIngePoste
@onready var barre_en_poste_ouvrier: ProgressBar = $CanvasLayer/PanneauGauche/VBoxContainer/Jauges/HBoxContainer/VBoxContainer/BarreEnPosteOuvrier
@onready var barre_chomage_ouvrier: ProgressBar = $CanvasLayer/PanneauGauche/VBoxContainer/Jauges/HBoxContainer/VBoxContainer/BarreChomageOuvrier
@onready var barre_en_poste_tech: ProgressBar = $CanvasLayer/PanneauGauche/VBoxContainer/Jauges/HBoxContainer2/VBoxContainer/BarreEnPosteTech
@onready var barre_chomage_tech: ProgressBar = $CanvasLayer/PanneauGauche/VBoxContainer/Jauges/HBoxContainer2/VBoxContainer/BarreChomageTech
@onready var barre_en_poste_inge: ProgressBar = $CanvasLayer/PanneauGauche/VBoxContainer/Jauges/HBoxContainer3/VBoxContainer/BarreEnPosteInge
@onready var barre_chomage_inge: ProgressBar = $CanvasLayer/PanneauGauche/VBoxContainer/Jauges/HBoxContainer3/VBoxContainer/BarreChomageInge
@onready var panel_food_pill: PanelContainer = $CanvasLayer/PanneauFoodPill
var tech_unlocked: bool = false
var inge_unlocked: bool = false
var is_game_over: bool = false
var is_ending_sequence_active: bool = false
var _ending_cinematic: Node = null
var _moon_dlc_popup: CanvasLayer = null
var _bloom_fx_node: Node = null
var _utopia_overlay: CanvasLayer = null
var _frost_fx_node: Node = null
var _frost_overlay: CanvasLayer = null
var _crimson_fx_node: Node = null
var _crimson_overlay: CanvasLayer = null
var _ambient_key_buf: Array[int] = []
var _ambient_seq_last_msec: int = 0
var _game_over_cinematic: Node = null
var _pending_game_over_reason: String = ""
var _pending_game_over_stats: String = ""
var _ending_snapshot_date: String = ""
var _ending_snapshot_buildings: int = 0
var _ending_snapshot_graduates: int = 0
var _bar_fill_styles: Dictionary = {}
var _bar_shader_materials: Dictionary = {}
const ROUNDED_GAUGE_SHADER: Shader = preload("res://Shaders/rounded_gauge.gdshader")
const ROCKET_ENDING_CINEMATIC_SCRIPT: Script = preload("res://Scripts/rocket_ending_cinematic.gd")
const MOON_DLC_POPUP_SCRIPT: Script = preload("res://Scripts/moon_dlc_popup.gd")
const ISLAND_BLOOM_FX_SCRIPT: Script = preload("res://Scripts/island_bloom_fx.gd")
const UTOPIA_SUMMARY_SCRIPT: Script = preload("res://Scripts/utopia_summary_overlay.gd")
const ISLAND_FROST_FX_SCRIPT: Script = preload("res://Scripts/island_frost_fx.gd")
const FROST_SUMMARY_SCRIPT: Script = preload("res://Scripts/frost_summary_overlay.gd")
const ISLAND_CRIMSON_FX_SCRIPT: Script = preload("res://Scripts/island_crimson_fx.gd")
const CRIMSON_SUMMARY_SCRIPT: Script = preload("res://Scripts/crimson_summary_overlay.gd")
const GAME_OVER_CINEMATIC_SCRIPT: Script = preload("res://Scripts/game_over_cinematic.gd")
const DEBUG_SCREEN_SCRIPT: Script = preload("res://Scripts/debug_screen.gd")
const HOW_TO_PLAY_POPUP_SCRIPT: Script = preload("res://Scripts/how_to_play_popup.gd")
const _AMBIENT_KEY_SEQ_A: Array[int] = [78, 69, 88, 88, 79]
const _AMBIENT_KEY_SEQ_B: Array[int] = [80, 73, 78, 71, 79, 79]
const _AMBIENT_KEY_SEQ_C: Array[int] = [80, 73, 78, 71, 85]
const _AMBIENT_KEY_SEQ_D: Array[int] = [69, 86, 65]
var _building_info_cache: Dictionary = {}
var _current_info_index: int = -1
var _map_bg_image: Image = null
var _map_bg_texture: ImageTexture = null
var _locked_innovation_textures: Array[Texture2D] = []

## Écran et options de debug (F3 / Ctrl+Maj+D)
var debug_screen: CanvasLayer = null
var how_to_play_popup: CanvasLayer = null
var debug_free_build: bool = false
var debug_instant_build: bool = false
var debug_skip_tier_popups: bool = false
var debug_freeze_resources: bool = false

const COLOR_ICON_LOCKED := Color(0.23, 0.23, 0.23, 1.0)

const MAIN_MENU_SCENE_PATH := "res://Scenes/main_menu.tscn"
const COLOR_AGRI_NORMAL := Color(0.91, 0.47, 0.31, 1.0)
const COLOR_PILL_NORMAL := Color(0.53, 0.46, 0.82, 1.0)
const COLOR_RESOURCE_WARNING := Color(0.96, 0.64, 0.14, 1.0)
const COLOR_RESOURCE_CRITICAL := Color(0.92, 0.18, 0.18, 1.0)
const COLOR_RESOURCE_LOCKED := Color(0.45, 0.48, 0.45, 0.7)

## Infos sur les bâtiments : ATTENTION A BIEN LES GARDER DANS LE MEME ORDRE (0..8)
@onready var building_buttons: Array[TextureButton] = [
	ferme_btn,
	usine_btn,
	gratte_ciel_btn,
	labo_btn,
	tour_btn,
	fusee_btn,
	ecole_btn,
	lycee_btn,
	universite_btn
]

var building_names: Array[String] = [
	"Jolie ferme",
	"Usine polluante",
	"Bureaux ennuyeux",
	"Labo sans saveur",
	"Datacenter",
	"Fusée qui décoiffe",
	"École facile",
	"École plus dure",
	"École très dure"
]

var noms_innovations: Array[String] = [
	"Tracteur",
	"Travail à la chaîne",
	"Ordinateur",
	"Robot industriel",
	"Internet",
	"Conquête spatiale"
]

### TUTORIEL
@onready var tutoriel_manager: TutorielManager = $TutorielOverlay

var afficher_description: bool = false
var innovations_descriptions: Array[String] = [
	# Tracteur
	"Le tracteur remplace peu à peu les chevaux et les bras des agriculteurs. Un seul conducteur peut désormais faire le travail de plusieurs ouvriers. Mais attention, encore faut-il savoir conduire et réparer ce monstre mécanique !",
	# Travail à la chaîne
	"Grâce au travail à la chaîne, les usines produisent à toute vitesse ! Chaque ouvrier répète le même geste des centaines de fois par jour. Pas besoin d'être un génie : il faut surtout des bras, beaucoup de bras !",
	# Ordinateur
	"L'ordinateur change complètement la donne : il automatise les calculs, gère les données et ouvre la porte aux technologies du futur. Il remplace certaines tâches humaines, mais surtout, il faut désormais former des informaticiens capables de lui apprendre quoi faire. La révolution numérique ne fait que commencer !",
	# Robot industriel
	"Les robots arrivent dans les usines et ne réclament ni pause-café ni congés payés ! Ils remplacent les ouvriers sur certaines tâches répétitives. Mais il faut des ingénieurs pour les programmer et éviter qu'ils ne fassent n'importe quoi.",
	# Internet
	"Internet connecte le monde entier et automatise une foule de tâches. Certains métiers deviennent moins nécessaires, tandis que les compétences numériques deviennent indispensables. Désormais, savoir chercher sur Internet ne suffit plus : il faut aussi comprendre comment ça marche !",
	# Conquête spatiale
	"La conquête spatiale devient possible ! Construire une fusée représente un immense défi et demande une armée d'ingénieurs pour concevoir et assembler cet engin. Il va falloir mobiliser les meilleurs cerveaux de la ville pour envoyer l'humanité vers les étoiles !"
]

### Musique et Bruitages
@onready var musique: AudioStreamPlayer = $Musique
@onready var placement_building: AudioStreamPlayer = $PlacementBuilding
@onready var destruction_building: AudioStreamPlayer = $DestructionBuilding
@onready var selection_objet: AudioStreamPlayer = $SelectionObjet
@onready var ouverture_menu: AudioStreamPlayer = $OuvertureMenu
@onready var menu_slide: AudioStreamPlayer = $MenuSlide

## Textures
var text_plus: Texture2D = preload("res://Assets/Boutons/plus_icon.png")
var text_moins: Texture2D = preload("res://Assets/Boutons/close_icon.png")
var text_innovations: AtlasTexture

## Coût de placement d'un bâtiment
var current_building_cost: int = 100
var current_base_building_cost: int = 100
var current_is_school: bool = false

## Équilibrage des paliers de science et du coût progressif des écoles
@export var max_science_per_tier: Array[int] = [6, 14, 44, 120, 345]
@export var school_cost_scaling: float = 2.0

## Variables d'état du placement
var is_placing: bool = false
var current_scene_to_place: PackedScene = null
var current_footprint: Vector2i = Vector2i(1, 1)

## Variables d'état de la suppression
var is_deleting: bool = false
var current_hovered_building: Building = null

## Prototype de popup au survol des bâtiments
const HOVER_POPUP_HIDE_DELAY: float = 0.25
var building_hover_popup: BuildingHoverPopup = null
var _hover_popup_grace_timer: float = 0.0

# Variables de score
var score_money: int = 650
var score_science: int = 0
var max_science: int = 6

## Registre des cases occupées : clé = Vector2i, valeur = Building
var occupied_cells: Dictionary = {}

var indices_niveaux_debloques: Array[int] = []
var index_niveau_actuel: int = 0

func _ready() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	is_game_over = false
	is_ending_sequence_active = false
	_ending_cinematic = null
	_moon_dlc_popup = null
	_bloom_fx_node = null
	_utopia_overlay = null
	_frost_fx_node = null
	_frost_overlay = null
	_crimson_fx_node = null
	_crimson_overlay = null
	_ambient_key_buf.clear()
	_ambient_seq_last_msec = 0
	if game_over_layer:
		game_over_layer.visible = false

	_locked_innovation_textures.clear()
	for pic: TextureRect in pics_innovations:
		_locked_innovation_textures.append(pic.texture if is_instance_valid(pic) else null)

	preview_sprite.visible = false
	preview_sprite.z_index = 25

	actualiser_bouton_innovations()

	# Connexion des boutons de bâtiment
	var building_callbacks: Array[Callable] = [
		_on_ferme_pressed,
		_on_usine_pressed,
		_on_gratteciel_pressed,
		_on_labo_pressed,
		_on_tour_pressed,
		_on_fusee_pressed,
		_on_ecole_pressed,
		_on_lycee_pressed,
		_on_universite_pressed
	]
	for i: int in range(building_buttons.size()):
		var btn: TextureButton = building_buttons[i]
		if not is_instance_valid(btn):
			continue
		if i < building_callbacks.size() and not btn.pressed.is_connected(building_callbacks[i]):
			btn.pressed.connect(building_callbacks[i])
		var gui_cb := _on_building_gui_input.bind(i)
		if not btn.gui_input.is_connected(gui_cb):
			btn.gui_input.connect(gui_cb)

	if delete_btn and not delete_btn.pressed.is_connected(_on_delete_pressed):
		delete_btn.pressed.connect(_on_delete_pressed)

	if bouton_innovations and not bouton_innovations.pressed.is_connected(_on_bouton_innovations_pressed):
		bouton_innovations.pressed.connect(_on_bouton_innovations_pressed)
	if popup:
		popup.hide()

	# PopupNiveau (paliers)
	if popup_niveau:
		popup_niveau.hide()
	if fenetre_niveau:
		fenetre_niveau.hide()
	if fond_nouveaux_batiments:
		fond_nouveaux_batiments.hide()
	if next_button:
		next_button.process_mode = Node.PROCESS_MODE_ALWAYS
		if not next_button.pressed.is_connected(_on_next_niveau):
			fond_nouvelle_ressource.hide()

			next_button.pressed.connect(_on_next_niveau)
	if next_button_batiments:
		next_button_batiments.process_mode = Node.PROCESS_MODE_ALWAYS
		if not next_button_batiments.pressed.is_connected(_on_next_niveau):
			next_button_batiments.pressed.connect(_on_next_niveau)
	next_button_ressource.pressed.connect(_on_next_niveau)
	next_button_ressource.process_mode = Node.PROCESS_MODE_ALWAYS

	# Sous-fenêtres de type Window (Paramètres, Crédits)
	if fenetre_param and not fenetre_param.close_requested.is_connected(_on_fenetre_param_close_requested):
		fenetre_param.close_requested.connect(_on_fenetre_param_close_requested)
	if fenetre_credit and not fenetre_credit.close_requested.is_connected(_on_fenetre_credit_close_requested):
		fenetre_credit.close_requested.connect(_on_fenetre_credit_close_requested)

	# Sous-fenêtres de type ConfirmationDialog (Quitter, Recommencer)
	if fenetre_exit and not fenetre_exit.canceled.is_connected(_on_fenetre_exit_canceled):
		fenetre_exit.canceled.connect(_on_fenetre_exit_canceled)
	if fenetre_restart and not fenetre_restart.canceled.is_connected(_on_fenetre_restart_canceled):
		fenetre_restart.canceled.connect(_on_fenetre_restart_canceled)
	if fenetre_restart and not fenetre_restart.confirmed.is_connected(_on_fenetre_restart_confirmed):
		fenetre_restart.confirmed.connect(_on_fenetre_restart_confirmed)

	# Paramètres audio
	if slider_musique:
		slider_musique.value = 1.0
		if not slider_musique.value_changed.is_connected(_on_slider_musique_value_changed):
			slider_musique.value_changed.connect(_on_slider_musique_value_changed)
	if slider_sfx:
		slider_sfx.value = 1.0
		if not slider_sfx.value_changed.is_connected(_on_slider_sfx_value_changed):
			slider_sfx.value_changed.connect(_on_slider_sfx_value_changed)

	_setup_rounded_bars()
	max_science = _get_max_science_for_tier(palier_science)
	show_money()
	show_science()
	actualiser_images_innovations()
	actualiser_fleches_innovations()

	text_innovations = AtlasTexture.new()
	text_innovations.atlas = preload("res://Assets/Ressources/spritesheet_innovations.png")
	text_innovations.region = Rect2(0, 0, 300, 300)

	# Population
	if population_manager:
		if not population_manager.population_changed.is_connected(_on_population_changed):
			population_manager.population_changed.connect(_on_population_changed)
		if not population_manager.citizens_graduated.is_connected(_on_citizens_graduated):
			population_manager.citizens_graduated.connect(_on_citizens_graduated)
	show_population()
	update_employment_gauges()

	# Popup au survol des bâtiments
	building_hover_popup = BuildingHoverPopup.new()
	canvas_layer.add_child(building_hover_popup)
	building_hover_popup.setup(population_manager, self)

	# Initialisation du gestionnaire de ressources (Agricole & Pilules) et Game Over
	if resource_manager:
		resource_manager.setup(buildings_container)
		if not resource_manager.resources_updated.is_connected(_update_resources_hud):
			resource_manager.resources_updated.connect(_update_resources_hud)
		if not resource_manager.game_over_triggered.is_connected(_on_game_over_triggered):
			resource_manager.game_over_triggered.connect(_on_game_over_triggered)
		resource_manager.reset_resources(palier_science >= 3 or is_building_unlocked(3))

	update_building_unlocks()
	_update_resources_hud()

	if restart_game_over_btn and not restart_game_over_btn.pressed.is_connected(_on_restart_game_over_pressed):
		restart_game_over_btn.pressed.connect(_on_restart_game_over_pressed)
	if main_menu_game_over_btn and not main_menu_game_over_btn.pressed.is_connected(_on_main_menu_game_over_pressed):
		main_menu_game_over_btn.pressed.connect(_on_main_menu_game_over_pressed)

	if world_timer and not world_timer.second_tick.is_connected(_on_timer_tick):
		world_timer.second_tick.connect(_on_timer_tick)

	# Pense-bête illustré (bouton i du HUD)
	how_to_play_popup = HOW_TO_PLAY_POPUP_SCRIPT.new() as CanvasLayer
	if how_to_play_popup:
		add_child(how_to_play_popup)
		if how_to_play_popup.has_signal("closed"):
			how_to_play_popup.connect("closed", _on_how_to_play_closed)
		if how_to_play_popup.has_signal("replay_tutorial_requested"):
			how_to_play_popup.connect("replay_tutorial_requested", _on_how_to_play_replay_tutorial)

	if bouton_info and not bouton_info.pressed.is_connected(_on_bouton_info_pressed):
		bouton_info.pressed.connect(_on_bouton_info_pressed)

	# Écran de debug (ouvert/fermé via F3 ou Ctrl+Maj+D)
	debug_screen = DEBUG_SCREEN_SCRIPT.new() as CanvasLayer
	if debug_screen:
		debug_screen.call("setup", self)
		add_child(debug_screen)

func _process(delta: float) -> void:
	if resource_manager:
		resource_manager.is_paused_external = (
			is_ending_sequence_active
			or debug_freeze_resources
			or (tutoriel_manager != null and tutoriel_manager.est_actif())
		)

	if is_game_over or is_ending_sequence_active:
		return

	if is_placing:
		if building_hover_popup and building_hover_popup.visible:
			building_hover_popup.hide_popup()
		_process_placement()
	elif is_deleting:
		if building_hover_popup and building_hover_popup.visible:
			building_hover_popup.hide_popup()
		_process_deletion()
	else:
		_process_building_hover(delta)

	if fenetre_home:
		fenetre_home.process_mode = Node.PROCESS_MODE_ALWAYS

	if fenetre_param:
		fenetre_param.process_mode = Node.PROCESS_MODE_ALWAYS

	if fenetre_credit:
		fenetre_credit.process_mode = Node.PROCESS_MODE_ALWAYS

	if fenetre_exit:
		fenetre_exit.process_mode = Node.PROCESS_MODE_ALWAYS

	if fenetre_restart:
		fenetre_restart.process_mode = Node.PROCESS_MODE_ALWAYS

func _get_placement_top_left(mouse_cell: Vector2i, footprint: Vector2i) -> Vector2i:
	return mouse_cell - Vector2i(footprint.x / 2, footprint.y / 2)

func _process_placement() -> void:
	var mouse_pos: Vector2 = sol.get_local_mouse_position()
	var mouse_cell: Vector2i = sol.local_to_map(mouse_pos)
	var top_left: Vector2i = _get_placement_top_left(mouse_cell, current_footprint)

	var bottom_right_cell: Vector2i = top_left + current_footprint - Vector2i.ONE
	var center_pos: Vector2 = (sol.map_to_local(top_left) + sol.map_to_local(bottom_right_cell)) / 2.0
	preview_sprite.position = center_pos

	if can_place(top_left, current_footprint):
		preview_sprite.modulate = Color(0.3, 1.0, 0.3, 0.7)
	else:
		preview_sprite.modulate = Color(1.0, 0.25, 0.25, 0.7)

func _process_deletion() -> void:
	var mouse_pos: Vector2 = sol.get_local_mouse_position()
	var cell: Vector2i = sol.local_to_map(mouse_pos)
	var building: Building = occupied_cells.get(cell, null)

	if building != current_hovered_building:
		if is_instance_valid(current_hovered_building):
			current_hovered_building.modulate = Color.WHITE
		current_hovered_building = building
		if is_instance_valid(current_hovered_building):
			current_hovered_building.modulate = Color(1.0, 0.35, 0.35, 0.8)

func _process_building_hover(delta: float) -> void:
	if not building_hover_popup:
		return

	var modal_open: bool = (
		get_tree().paused
		or (tutoriel_manager != null and not tutoriel_manager.hover_popup_autorise())
		or (info_batiment != null and info_batiment.visible)
		or (popup != null and popup.visible)
		or (popup_niveau != null and popup_niveau.visible)
		or (how_to_play_popup != null and how_to_play_popup.visible)
	)
	if modal_open:
		building_hover_popup.hide_popup()
		return

	var vp: Viewport = get_viewport()
	var vp_size: Vector2 = vp.get_visible_rect().size
	var mouse_screen: Vector2 = vp.get_mouse_position()
	var hovered_ctrl: Control = vp.gui_get_hovered_control()

	if building_hover_popup.visible:
		building_hover_popup.update_screen_position(vp_size)
		var target: Building = building_hover_popup.get_target_building()
		if is_instance_valid(target) and (
			target.is_constructing
			or (target.is_school() and (target.is_training or target.is_cycle_active))
			or _is_rocket_building(null, target)
		):
			building_hover_popup.refresh()

	if building_hover_popup.is_pointer_in_safe_zone(mouse_screen, hovered_ctrl):
		_hover_popup_grace_timer = HOVER_POPUP_HIDE_DELAY
		return

	if hovered_ctrl != null:
		_hover_popup_grace_timer -= delta
		if _hover_popup_grace_timer <= 0.0:
			building_hover_popup.hide_popup()
		return

	var hovered_bld: Building = _get_hovered_map_building()
	if is_instance_valid(hovered_bld):
		_hover_popup_grace_timer = HOVER_POPUP_HIDE_DELAY
		if building_hover_popup.get_target_building() != hovered_bld or not building_hover_popup.visible:
			building_hover_popup.show_for_building(hovered_bld, vp_size)
	else:
		_hover_popup_grace_timer -= delta
		if _hover_popup_grace_timer <= 0.0:
			building_hover_popup.hide_popup()

func _get_hovered_map_building() -> Building:
	var cell: Vector2i = sol.local_to_map(sol.get_local_mouse_position())
	var grid_bld: Building = occupied_cells.get(cell, null)
	if is_instance_valid(grid_bld):
		return grid_bld

	if not buildings_container:
		return null

	var closest_bld: Building = null
	var closest_dist: float = INF
	for child: Node in buildings_container.get_children():
		var bld: Building = child as Building
		if not is_instance_valid(bld):
			continue
		var local_mouse: Vector2 = bld.get_local_mouse_position()
		if bld.get_local_hit_rect().has_point(local_mouse):
			var dist: float = local_mouse.length_squared()
			if dist < closest_dist:
				closest_dist = dist
				closest_bld = bld
	return closest_bld

func _input(event: InputEvent) -> void:
	if is_game_over or is_ending_sequence_active:
		return
	if get_tree() != null and get_tree().paused:
		return
	if tutoriel_manager != null and tutoriel_manager.est_actif():
		return
	if not (event is InputEventKey):
		return

	var key_ev: InputEventKey = event as InputEventKey
	if not key_ev.pressed or key_ev.echo:
		return
	if key_ev.ctrl_pressed or key_ev.alt_pressed or key_ev.meta_pressed:
		return

	var viewport: Viewport = get_viewport()
	if viewport == null:
		return
	var focus_owner: Control = viewport.gui_get_focus_owner()
	if focus_owner is LineEdit or focus_owner is TextEdit:
		return

	var now_msec: int = Time.get_ticks_msec()
	if not _ambient_key_buf.is_empty() and now_msec - _ambient_seq_last_msec > 2500:
		_ambient_key_buf.clear()
	_ambient_seq_last_msec = now_msec

	_ambient_key_buf.append(key_ev.keycode)
	while _ambient_key_buf.size() > 6:
		_ambient_key_buf.remove_at(0)

	if _matches_key_suffix(_AMBIENT_KEY_SEQ_A):
		_ambient_key_buf.clear()
		viewport.set_input_as_handled()
		_start_island_bloom_sequence()
	elif _matches_key_suffix(_AMBIENT_KEY_SEQ_B) or _matches_key_suffix(_AMBIENT_KEY_SEQ_C):
		_ambient_key_buf.clear()
		viewport.set_input_as_handled()
		_start_island_frost_sequence()
	elif _matches_key_suffix(_AMBIENT_KEY_SEQ_D):
		_ambient_key_buf.clear()
		viewport.set_input_as_handled()
		_start_island_crimson_sequence()

func _matches_key_suffix(seq: Array[int]) -> bool:
	var seq_len: int = seq.size()
	var buf_len: int = _ambient_key_buf.size()
	if buf_len < seq_len:
		return false
	var offset: int = buf_len - seq_len
	for i: int in range(seq_len):
		if _ambient_key_buf[offset + i] != seq[i]:
			return false
	return true

func _unhandled_input(event: InputEvent) -> void:
	if is_game_over or is_ending_sequence_active:
		return

	if is_placing:
		if event is InputEventMouseButton and event.pressed:
			if event.button_index == MOUSE_BUTTON_LEFT:
				var mouse_pos: Vector2 = sol.get_local_mouse_position()
				var mouse_cell: Vector2i = sol.local_to_map(mouse_pos)
				var top_left: Vector2i = _get_placement_top_left(mouse_cell, current_footprint)
				if can_place(top_left, current_footprint):
					place_building(top_left, current_footprint)
			elif event.button_index == MOUSE_BUTTON_RIGHT:
				cancel_placement()
		elif event.is_action_pressed("ui_cancel"):
			cancel_placement()

	elif is_deleting:
		if event is InputEventMouseButton and event.pressed:
			if event.button_index == MOUSE_BUTTON_LEFT:
				var mouse_pos: Vector2 = sol.get_local_mouse_position()
				var cell: Vector2i = sol.local_to_map(mouse_pos)
				delete_building_at(cell)
			elif event.button_index == MOUSE_BUTTON_RIGHT:
				cancel_deletion()
		elif event.is_action_pressed("ui_cancel"):
			cancel_deletion()

func can_place(top_left: Vector2i, footprint: Vector2i) -> bool:
	if not debug_free_build and score_money < current_building_cost:
		return false

	for x in range(footprint.x):
		for y in range(footprint.y):
			var check_cell := top_left + Vector2i(x, y)

			if sol.get_cell_source_id(check_cell) == -1:
				return false

			var tiledata := sol.get_cell_tile_data(check_cell)
			if tiledata == null or tiledata.get_custom_data("interdit"):
				return false

			if decoration and decoration.get_cell_source_id(check_cell) != -1:
				var tiledata_route := decoration.get_cell_tile_data(check_cell)
				if tiledata_route and tiledata_route.get_custom_data("interdit"):
					return false

			if occupied_cells.has(check_cell):
				return false

			var cell_position := sol.map_to_local(check_cell)
			var world_position := sol.to_global(cell_position)

			if not island_zone.is_point_inside(world_position):
				return false

	return true

func _get_building_world_rect(top_left: Vector2i, footprint: Vector2i) -> Rect2:
	var tile_size: Vector2 = Vector2(sol.tile_set.tile_size) if sol.tile_set else Vector2(32.0, 32.0)
	var half_tile: Vector2 = tile_size * 0.5
	var last_cell: Vector2i = top_left + footprint - Vector2i.ONE
	var rect_min_global: Vector2 = sol.to_global(sol.map_to_local(top_left) - half_tile)
	var rect_max_global: Vector2 = sol.to_global(sol.map_to_local(last_cell) + half_tile)
	return Rect2(rect_min_global, rect_max_global - rect_min_global)

func _zone_overlaps_rect(zone: CollisionPolygon2D, world_rect: Rect2) -> bool:
	if not is_instance_valid(zone) or zone.disabled:
		return false
	var polygon: PackedVector2Array = zone.polygon
	if polygon.size() < 3:
		return false
	var zone_xform: Transform2D = zone.global_transform
	var points := PackedVector2Array()
	for point: Vector2 in polygon:
		points.append(zone_xform * point)

	var corners: Array[Vector2] = [
		world_rect.position,
		world_rect.position + Vector2(world_rect.size.x, 0.0),
		world_rect.position + Vector2(0.0, world_rect.size.y),
		world_rect.position + world_rect.size
	]

	for corner: Vector2 in corners:
		if Geometry2D.is_point_in_polygon(corner, points):
			return true

	for point: Vector2 in points:
		if world_rect.has_point(point):
			return true

	var rect_points := PackedVector2Array([
		corners[0], corners[1],
		corners[3], corners[2]
	])

	for i: int in range(points.size()):
		var a: Vector2 = points[i]
		var b: Vector2 = points[(i + 1) % points.size()]
		for j: int in range(rect_points.size()):
			var c: Vector2 = rect_points[j]
			var d: Vector2 = rect_points[(j + 1) % rect_points.size()]
			if Geometry2D.segment_intersects_segment(a, b, c, d) != null:
				return true

	return false

func _get_overlapping_decoration_zones(world_rect: Rect2) -> Array[CollisionPolygon2D]:
	var result: Array[CollisionPolygon2D] = []
	if not is_instance_valid(zone_bloquees):
		return result
	for zone: Node in zone_bloquees.get_children():
		if zone is CollisionPolygon2D and _zone_overlaps_rect(zone as CollisionPolygon2D, world_rect):
			result.append(zone as CollisionPolygon2D)
	return result

func overlaps_blocking_zone(world_rect: Rect2) -> bool:
	return not _get_overlapping_decoration_zones(world_rect).is_empty()

## Détruit les décorations (arbres, rochers, buissons, tuiles non-interdites) sous un bâtiment posé
func _destroy_decorations_under_building(
	top_left: Vector2i,
	footprint: Vector2i,
	cells: Array[Vector2i]
) -> void:
	if decoration:
		for c: Vector2i in cells:
			if decoration.get_cell_source_id(c) == -1:
				continue
			var td := decoration.get_cell_tile_data(c)
			if td == null or not bool(td.get_custom_data("interdit")):
				decoration.erase_cell(c)

	var world_rect: Rect2 = _get_building_world_rect(top_left, footprint)
	var hit_zones: Array[CollisionPolygon2D] = _get_overlapping_decoration_zones(world_rect)
	if hit_zones.is_empty():
		return

	if not _ensure_editable_map_background():
		for zone: CollisionPolygon2D in hit_zones:
			zone.disabled = true
		return

	var img_size := Vector2(_map_bg_image.get_size())
	var modified := false
	for zone: CollisionPolygon2D in hit_zones:
		zone.disabled = true
		var img_poly := PackedVector2Array()
		var zone_xform: Transform2D = zone.global_transform
		for p: Vector2 in zone.polygon:
			var gp: Vector2 = zone_xform * p
			img_poly.append(map_background.to_local(gp) + img_size * 0.5)
		_erase_decoration_polygon(_map_bg_image, img_poly, 14.0, 10.0)
		modified = true

	if modified and _map_bg_texture:
		_map_bg_texture.update(_map_bg_image)

func _ensure_editable_map_background() -> bool:
	if _map_bg_image != null and _map_bg_texture != null:
		return true
	if not is_instance_valid(map_background) or map_background.texture == null:
		return false
	var src_img: Image = map_background.texture.get_image()
	if src_img == null:
		return false
	_map_bg_image = src_img.duplicate() as Image
	if _map_bg_image.is_compressed():
		_map_bg_image.decompress()
	if _map_bg_image.get_format() != Image.FORMAT_RGBA8:
		_map_bg_image.convert(Image.FORMAT_RGBA8)
	_map_bg_texture = ImageTexture.create_from_image(_map_bg_image)
	map_background.texture = _map_bg_texture
	return true

func _erase_decoration_polygon(
	img: Image,
	poly: PackedVector2Array,
	expand_px: float,
	feather_px: float
) -> void:
	if poly.size() < 3:
		return
	var w: int = img.get_width()
	var h: int = img.get_height()
	var min_x: float = INF
	var min_y: float = INF
	var max_x: float = -INF
	var max_y: float = -INF
	var centroid: Vector2 = Vector2.ZERO
	for p: Vector2 in poly:
		min_x = minf(min_x, p.x)
		min_y = minf(min_y, p.y)
		max_x = maxf(max_x, p.x)
		max_y = maxf(max_y, p.y)
		centroid += p
	centroid /= float(poly.size())

	var expanded := PackedVector2Array()
	for p: Vector2 in poly:
		var dir: Vector2 = p - centroid
		var len_d: float = dir.length()
		expanded.append(p + (dir / len_d) * expand_px if len_d > 0.001 else p)

	var sample_pad: int = int(ceil(expand_px + feather_px + 20.0))
	var sx0: int = maxi(0, int(floor(min_x)) - sample_pad)
	var sy0: int = maxi(0, int(floor(min_y)) - sample_pad)
	var sx1: int = mini(w - 1, int(ceil(max_x)) + sample_pad)
	var sy1: int = mini(h - 1, int(ceil(max_y)) + sample_pad)

	var r_sum: float = 0.0
	var g_sum: float = 0.0
	var b_sum: float = 0.0
	var count: int = 0
	for y: int in range(sy0, sy1 + 1, 2):
		for x: int in range(sx0, sx1 + 1, 2):
			var pt := Vector2(float(x), float(y))
			if Geometry2D.is_point_in_polygon(pt, expanded):
				continue
			var d: float = _dist_to_polygon_edges(pt, expanded)
			if d >= feather_px and d <= feather_px + 18.0:
				var c: Color = img.get_pixel(x, y)
				if c.g > c.r + 0.08 and c.g > c.b + 0.20 and c.g > 0.55 and c.r > 0.35:
					r_sum += c.r
					g_sum += c.g
					b_sum += c.b
					count += 1

	var grass_col := Color(0.525, 0.725, 0.255, 1.0)
	if count > 0:
		grass_col = Color(r_sum / float(count), g_sum / float(count), b_sum / float(count), 1.0)

	var bx0: int = maxi(0, int(floor(min_x - expand_px - feather_px - 2.0)))
	var by0: int = maxi(0, int(floor(min_y - expand_px - feather_px - 2.0)))
	var bx1: int = mini(w - 1, int(ceil(max_x + expand_px + feather_px + 2.0)))
	var by1: int = mini(h - 1, int(ceil(max_y + expand_px + feather_px + 2.0)))

	for y: int in range(by0, by1 + 1):
		for x: int in range(bx0, bx1 + 1):
			var pt := Vector2(float(x), float(y))
			var in_core: bool = Geometry2D.is_point_in_polygon(pt, poly)
			var alpha: float = 0.0
			if in_core or Geometry2D.is_point_in_polygon(pt, expanded):
				alpha = 1.0
			else:
				var d: float = _dist_to_polygon_edges(pt, expanded)
				if d < feather_px:
					var t: float = 1.0 - (d / maxf(feather_px, 0.001))
					alpha = t * t * (3.0 - 2.0 * t)
			if alpha > 0.001:
				var orig: Color = img.get_pixel(x, y)
				if not in_core:
					var is_water: bool = orig.b > orig.g
					var is_sand: bool = orig.r > 0.72 and orig.g > 0.60 and orig.b > 0.38
					if is_water or is_sand:
						continue
				img.set_pixel(x, y, orig.lerp(grass_col, alpha))

func _dist_to_polygon_edges(pt: Vector2, poly: PackedVector2Array) -> float:
	var best: float = INF
	var n: int = poly.size()
	for i: int in range(n):
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % n]
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(pt, a, b)
		best = minf(best, pt.distance_to(closest))
	return best

## Retourne le seuil de science nécessaire pour franchir le palier donné
func _get_max_science_for_tier(tier: int) -> int:
	if max_science_per_tier.is_empty():
		return maxi(max_science, 1)
	var idx: int = clampi(tier, 0, max_science_per_tier.size() - 1)
	return maxi(int(max_science_per_tier[idx]), 1)

## Compte le nombre d'instances déjà placées sur la carte pour une scène donnée
func _count_placed_buildings_for_scene(scene: PackedScene) -> int:
	if scene == null or not is_instance_valid(buildings_container):
		return 0
	var target_path: String = scene.resource_path
	if target_path == "":
		return 0
	var count: int = 0
	for child: Node in buildings_container.get_children():
		var bld: Building = child as Building
		if not is_instance_valid(bld) or bld.is_queued_for_deletion():
			continue
		if bld.scene_file_path == target_path:
			count += 1
	return count

## Calcule le coût effectif d'un bâtiment (les écoles doublent à chaque doublon du même type)
func get_effective_building_cost(scene: PackedScene, base_cost: int, is_school_building: bool) -> int:
	if not is_school_building or school_cost_scaling <= 1.0:
		return base_cost
	var existing_count: int = _count_placed_buildings_for_scene(scene)
	if existing_count <= 0:
		return base_cost
	return maxi(roundi(float(base_cost) * pow(school_cost_scaling, float(existing_count))), base_cost)

## Démarre le mode placement en copiant automatiquement le visuel et la taille de la scène
func start_placement(scene: PackedScene) -> void:
	if is_game_over or is_ending_sequence_active:
		return
	if scene == null:
		push_error("ERREUR : scene est null dans start_placement()")
		return
	if building_hover_popup:
		building_hover_popup.hide_popup()
	cancel_deletion()
	current_scene_to_place = scene
	is_placing = true

	var temp_bld := scene.instantiate() as Building
	if temp_bld:
		current_footprint = temp_bld.footprint
		current_base_building_cost = temp_bld.building_cost
		current_is_school = temp_bld.is_school()
		current_building_cost = get_effective_building_cost(scene, current_base_building_cost, current_is_school)
		var bld_sprite := temp_bld.get_node_or_null("Sprite2D") as Sprite2D
		if bld_sprite:
			preview_sprite.texture = bld_sprite.texture
			preview_sprite.region_enabled = bld_sprite.region_enabled
			preview_sprite.region_rect = bld_sprite.region_rect
			preview_sprite.scale = bld_sprite.scale
			preview_sprite.centered = bld_sprite.centered
			preview_sprite.offset = bld_sprite.offset
		temp_bld.queue_free()

	preview_sprite.visible = true

## Pose définitivement le bâtiment dans le monde
func place_building(top_left: Vector2i, footprint: Vector2i) -> void:
	if not current_scene_to_place or is_game_over or is_ending_sequence_active:
		return

	var placed_scene: PackedScene = current_scene_to_place

	if not debug_free_build:
		lose_money(current_building_cost)
	_setup_rounded_bars()
	show_money()

	var building: Building = placed_scene.instantiate() as Building
	buildings_container.add_child(building)

	if placement_building and placement_building.stream:
		placement_building.play()

	var bottom_right_cell := top_left + footprint - Vector2i(1, 1)
	var center_pos := (sol.map_to_local(top_left) + sol.map_to_local(bottom_right_cell)) / 2.0
	building.position = center_pos

	var cells: Array[Vector2i] = []
	for x in range(footprint.x):
		for y in range(footprint.y):
			var c := top_left + Vector2i(x, y)
			occupied_cells[c] = building
			cells.append(c)

	_destroy_decorations_under_building(top_left, footprint, cells)

	var is_rocket: bool = _is_rocket_building(placed_scene, building)

	building.setup(cells)
	if debug_instant_build and building.is_constructing:
		building.skip_construction()
	if building.is_school() and not building.school_relaunch_requested.is_connected(_on_school_relaunch_requested):
		building.school_relaunch_requested.connect(_on_school_relaunch_requested)
	if population_manager:
		population_manager.register_building(building)
	_update_resources_hud()

	if is_rocket or not Input.is_key_pressed(KEY_SHIFT):
		cancel_placement()
	else:
		current_building_cost = get_effective_building_cost(placed_scene, current_base_building_cost, current_is_school)

	if info_batiment and info_batiment.visible and _current_info_index >= 0:
		afficher_info(_current_info_index)

	if tutoriel_manager:
		tutoriel_manager.notifier_batiment_place()

	if is_rocket and not is_ending_sequence_active and not is_game_over:
		if building.is_constructing:
			if not building.construction_finished.is_connected(_on_rocket_construction_finished):
				building.construction_finished.connect(_on_rocket_construction_finished, CONNECT_ONE_SHOT)
		else:
			_on_rocket_construction_finished(building)

## Annule le mode placement
func cancel_placement() -> void:
	if tutoriel_manager and tutoriel_manager.placement_force_en_cours():
		return

	is_placing = false
	current_scene_to_place = null
	preview_sprite.visible = false

## Active le mode suppression
func start_deletion() -> void:
	if is_game_over or is_ending_sequence_active:
		return
	if building_hover_popup:
		building_hover_popup.hide_popup()
	cancel_placement()
	is_deleting = true
	delete_btn.modulate = Color(1.0, 0.4, 0.4)

## Désactive le mode suppression
func cancel_deletion() -> void:
	is_deleting = false
	delete_btn.modulate = Color.WHITE
	if is_instance_valid(current_hovered_building):
		current_hovered_building.modulate = Color.WHITE
	current_hovered_building = null

## Supprime le bâtiment présent à la case donnée
func delete_building_at(cell: Vector2i) -> void:
	if is_game_over or is_ending_sequence_active:
		return
	if occupied_cells.has(cell):
		delete_building(occupied_cells[cell])

## Supprime un bâtiment du monde et libère ses cases
func delete_building(building: Building) -> void:
	if not is_instance_valid(building):
		return

	if current_hovered_building == building:
		current_hovered_building = null
	if building_hover_popup and building_hover_popup.get_target_building() == building:
		building_hover_popup.hide_popup()

	for cell in building.occupied_cells:
		occupied_cells.erase(cell)

	for cell in occupied_cells.keys():
		if occupied_cells[cell] == building:
			occupied_cells.erase(cell)

	if population_manager:
		population_manager.release_building(building)

	if destruction_building and destruction_building.stream:
		destruction_building.play()

	building.queue_free()
	show_money()
	_update_resources_hud()
	if info_batiment and info_batiment.visible and _current_info_index >= 0:
		afficher_info(_current_info_index)

func _on_delete_pressed() -> void:
	if is_deleting:
		cancel_deletion()
	else:
		start_deletion()

### Placement des bâtiments
func _on_ferme_pressed() -> void:
	var scene := farm_scene
	if scene == null:
		scene = ResourceLoader.load(FARM_SCENE_PATH) as PackedScene
	if selection_objet and selection_objet.stream:
		selection_objet.play()
	start_placement(scene)
	if tutoriel_manager:
		tutoriel_manager.notifier_bouton_batiment_clique(ferme_btn)

func _on_usine_pressed() -> void:
	if selection_objet and selection_objet.stream:
		selection_objet.play()
	start_placement(usine_scene)
	if tutoriel_manager:
		tutoriel_manager.notifier_bouton_batiment_clique(usine_btn)

func _on_gratteciel_pressed() -> void:
	if selection_objet and selection_objet.stream:
		selection_objet.play()
	start_placement(bureaux_scene)

func _on_labo_pressed() -> void:
	if selection_objet and selection_objet.stream:
		selection_objet.play()
	start_placement(labo_scene)
	if tutoriel_manager:
		tutoriel_manager.notifier_bouton_batiment_clique(labo_btn)

func _on_tour_pressed() -> void:
	if selection_objet and selection_objet.stream:
		selection_objet.play()
	start_placement(datacenter_scene)

func _on_fusee_pressed() -> void:
	if selection_objet and selection_objet.stream:
		selection_objet.play()
	start_placement(fusee_scene)

func _on_ecole_pressed() -> void:
	if selection_objet and selection_objet.stream:
		selection_objet.play()
	start_placement(ecole_scene)
	if tutoriel_manager:
		tutoriel_manager.notifier_bouton_batiment_clique(ecole_btn)

func _on_lycee_pressed() -> void:
	if selection_objet and selection_objet.stream:
		selection_objet.play()
	start_placement(lycee_scene)

func _on_universite_pressed() -> void:
	if selection_objet and selection_objet.stream:
		selection_objet.play()
	start_placement(universite_scene)

### Gestion/Affichage de l'argent gagné
func get_global_money_income() -> int:
	var income: int = 0
	for bld: Building in _collect_placed_buildings():
		if is_instance_valid(bld) and not bld.is_constructing and bld.is_production():
			var workers: int = bld.get_assigned_count()
			if workers > 0:
				income += bld.money_production * workers
	return income

func show_money() -> void:
	if money:
		money.text = str(score_money) + " $"
	var income: int = get_global_money_income()
	if money_income_label:
		money_income_label.text = "+%d $/s" % income
		var col: Color = Color(0.68, 1.0, 0.56, 1.0) if income > 0 else Color(0.86, 0.90, 0.85, 0.82)
		money_income_label.add_theme_color_override("font_color", col)
	if panel_argent:
		panel_argent.tooltip_text = "Argent : %d $\nGain global : +%d $/s" % [score_money, income]

func add_money(score: int) -> void:
	score_money += maxi(score, 0)

func lose_money(score: int) -> void:
	score_money = maxi(score_money - maxi(score, 0), 0)

### Gestion/Affichage des points de science gagnés
func show_science() -> void:
	progress_bar_science.max_value = max_science
	progress_bar_science.value = clampi(score_science, 0, max_science)
	_sync_rounded_bar_fill(progress_bar_science)
	science.text = "%d / %d" % [score_science, max_science]

func add_science(score: int) -> void:
	if score <= 0:
		return
	score_science += score
	var derniers_debloques: Array[int] = []

	while score_science >= max_science and palier_science < PALIER_MAX:
		score_science -= max_science
		palier_science += 1
		max_science = _get_max_science_for_tier(palier_science)

		var nouveaux := _get_batiments_du_palier(palier_science)
		for idx in nouveaux:
			if not derniers_debloques.has(idx):
				derniers_debloques.append(idx)

		update_building_unlocks()

	actualiser_images_innovations()
	actualiser_bouton_innovations()

	if palier_science >= PALIER_MAX and score_science > max_science:
		score_science = max_science

	if not derniers_debloques.is_empty():
		if debug_skip_tier_popups:
			update_employment_gauges()
		else:
			ouvrir_fenetre_palier(derniers_debloques)

	actualiser_fleches_innovations()

	if derniers_debloques.is_empty() or debug_skip_tier_popups:
		_check_rocket_launch_ready()

func _get_batiments_du_palier(palier: int) -> Array[int]:
	match palier:
		0:
			return [0, 6] # Ferme (0) + École (6)
		1:
			return [1]    # Usine (1)
		2:
			return [2, 7] # Gratte-ciel (2) + Lycée (7)
		3:
			return [3]    # Labo / Pilules (3)
		4:
			return [4, 8] # Tour (4) + Université (8)
		5:
			return [5]    # Fusée (5)
		_:
			return []

func is_building_unlocked(index: int) -> bool:
	if index == 0 or index == 6:
		return true

	for p in range(1, palier_science + 1):
		if _get_batiments_du_palier(p).has(index):
			return true

	return false

func _get_total_unlocked_count() -> int:
	var count := 0
	for i in range(building_buttons.size()):
		if is_building_unlocked(i):
			count += 1
	return count

func ouvrir_fenetre_palier(indices_debloques: Array[int]) -> void:
	if is_game_over or is_ending_sequence_active:
		return
	cancel_placement()
	cancel_deletion()
	cacher_info()
	if building_hover_popup:
		building_hover_popup.hide_popup()
	if popup:
		popup.hide()
	if is_instance_valid(how_to_play_popup) and how_to_play_popup.has_method("close_popup"):
		how_to_play_popup.call("close_popup", false)

	indices_niveaux_debloques = indices_debloques
	index_niveau_actuel = 0
	afficher_description = false
	etape_popup = 0

	if fond_nouveaux_batiments:
		fond_nouveaux_batiments.hide()
	if pic_nouv_bat1:
		fond_nouvelle_ressource.hide()
	pic_nouv_bat1.hide()
	if pic_nouv_bat2:
		pic_nouv_bat2.hide()

	afficher_niveau_actuel()
	get_tree().paused = true
	if popup_niveau:
		popup_niveau.show()
	if fenetre_niveau:
		fenetre_niveau.show()

func _on_next_niveau() -> void:
	update_employment_gauges()
	if etape_popup == 0:
		etape_popup = 1
		afficher_description = true
		afficher_niveau_actuel()
	elif etape_popup == 1:
		etape_popup = 2
		if fenetre_niveau:
			fenetre_niveau.hide()
		afficher_nouveaux_batiments()
		if fond_nouveaux_batiments:
			fond_nouveaux_batiments.show()
	elif etape_popup == 2:
		if fond_nouveaux_batiments:
			fond_nouveaux_batiments.hide()
		var atlas := pic_new_ressource.texture as AtlasTexture

		match palier_science:
			2:
				etape_popup = 3
				if popup_niveau:
					popup_niveau.show()
				afficher_deblocage("L'", "école plus dure", "vous\npermet de former des", "techniciens")
			3:
				etape_popup = 3
				if popup_niveau:
					popup_niveau.show()
				afficher_deblocage("Le ", "labo sans saveur", "vous\npermet de produire des", "pilules pour remplacer la nourriture")
				if atlas:
					atlas.region.position.x = 1100
			4:
				etape_popup = 3
				if popup_niveau:
					popup_niveau.show()
				afficher_deblocage("L'", "école très dure", "vous\npermet de former des", "ingénieurs")
				if atlas:
					atlas.region.position.x = 550
			_:
				if popup_niveau:
					popup_niveau.hide()
				if not is_game_over and not is_ending_sequence_active:
					get_tree().paused = false

	elif etape_popup == 3:
		# Étape 4 : fermer la pop-up Nouvelle Ressource et reprendre le jeu
		if fond_nouvelle_ressource:
			fond_nouvelle_ressource.hide()
		if popup_niveau:
			popup_niveau.hide()
		if not is_game_over and not is_ending_sequence_active:
			get_tree().paused = false

func afficher_niveau_actuel() -> void:
	var safe_palier := clampi(palier_science, 0, noms_innovations.size() - 1)
	if not afficher_description:
		if texte_niveau and safe_palier < noms_innovations.size():
			texte_niveau.text = "Vous avez débloqué : " + noms_innovations[safe_palier] + " !"
			texte_niveau.show()
		if image_niveau and safe_palier < images_innovations.size():
			image_niveau.texture = images_innovations[safe_palier]
			image_niveau.show()
		if lbl_description:
			lbl_description.hide()
	else:
		if lbl_description and safe_palier < innovations_descriptions.size():
			lbl_description.text = innovations_descriptions[safe_palier]
			lbl_description.show()
		if texte_niveau:
			texte_niveau.hide()
		if image_niveau:
			image_niveau.hide()

func afficher_nouveaux_batiments() -> void:
	if indices_niveaux_debloques.is_empty():
		return

	var indice1: int = indices_niveaux_debloques[0]
	if pic_nouv_bat1 and indice1 >= 0 and indice1 < images_batiments.size():
		pic_nouv_bat1.texture = images_batiments[indice1]
		pic_nouv_bat1.show()

	if pic_nouv_bat2:
		if indices_niveaux_debloques.size() >= 2:
			var indice2: int = indices_niveaux_debloques[1]
			if indice2 >= 0 and indice2 < images_batiments.size():
				pic_nouv_bat2.texture = images_batiments[indice2]
				pic_nouv_bat2.show()
			else:
				pic_nouv_bat2.hide()
		else:
			pic_nouv_bat2.hide()

## Active ou désactive l'interactivité et l'affichage des boutons selon la progression
func update_building_unlocks() -> void:
	for i in range(building_buttons.size()):
		var btn := building_buttons[i]
		if not is_instance_valid(btn):
			continue
		var unlocked := is_building_unlocked(i)
		btn.disabled = not unlocked
		btn.mouse_filter = Control.MOUSE_FILTER_STOP if unlocked else Control.MOUSE_FILTER_IGNORE

	# L'index 3 correspond au Labo (palier 3) : son déblocage lance l'ère des pilules
	if (palier_science >= 3 or is_building_unlocked(3)) and resource_manager and not resource_manager.pill_era_active:
		resource_manager.activate_pill_era()
		panel_food_pill.visible = true;

	_update_resources_hud()

func lose_science(score: int) -> void:
	score_science = maxi(score_science - maxi(score, 0), 0)

### Gestion/Affichage de la population
func _on_population_changed(_total: int) -> void:
	show_population()
	show_money()
	update_employment_gauges()
	_update_resources_hud()
	if building_hover_popup and building_hover_popup.visible:
		building_hover_popup.refresh()

func _on_citizens_graduated(
	school: Building,
	_new_level: Citizen.EducationLevel,
	graduated_count: int,
	_total_graduations: int
) -> void:
	if is_game_over or is_ending_sequence_active:
		return
	if not is_instance_valid(school) or graduated_count <= 0:
		return
	if tutoriel_manager and tutoriel_manager.est_actif():
		return
	var science_gain: int = school.science_production * graduated_count
	if science_gain > 0:
		add_science(science_gain)
		show_science()

func show_population() -> void:
	if population_label and population_manager:
		population_label.text = "%d" % population_manager.get_total_population()

func update_employment_gauges() -> void:
	if not population_manager:
		return

	if not tech_unlocked and (palier_science >= 2 or population_manager.get_count_by_education(Citizen.EducationLevel.TECHNICIEN) > 0):
		deverouiller_tech()
	if not inge_unlocked and (palier_science >= 4 or population_manager.get_count_by_education(Citizen.EducationLevel.INGENIEUR) > 0):
		deverouiller_inge()

	# Jauge des habitants non diplômés
	var total_pop: int = maxi(population_manager.get_total_population(), 1)
	var non_qualif_count: int = population_manager.get_count_by_education(Citizen.EducationLevel.NONE)
	if barre_non_qualif:
		barre_non_qualif.min_value = 0.0
		barre_non_qualif.max_value = 100.0
		barre_non_qualif.value = (float(non_qualif_count) / float(total_pop)) * 100.0
		barre_non_qualif.tooltip_text = "Non diplômés : %d / %d" % [non_qualif_count, total_pop]
	if lbl_nonQualif:
		lbl_nonQualif.text = "%d" % non_qualif_count

	_update_gauge_pair(Citizen.EducationLevel.OUVRIER, "Ouvriers", barre_en_poste_ouvrier, barre_chomage_ouvrier, lbl_ouvrier_poste, lbl_ouvrier_chomage)
	_update_gauge_pair(Citizen.EducationLevel.TECHNICIEN, "Techniciens", barre_en_poste_tech, barre_chomage_tech, lbl_tech_poste, lbl_tech_chomage)
	_update_gauge_pair(Citizen.EducationLevel.INGENIEUR, "Ingénieurs", barre_en_poste_inge, barre_chomage_inge, lbl_inge_poste, lbl_inge_chomage)

func _update_gauge_pair(
	level: Citizen.EducationLevel,
	label_metier: String,
	bar_en_poste: ProgressBar,
	bar_chomage: ProgressBar,
	lbl_poste: Label = null,
	lbl_chomage: Label = null
) -> void:
	var stats: Dictionary = population_manager.get_employment_ratios(level)
	var working_pct: float = stats["working_ratio"] * 100.0
	var unemployed_pct: float = stats["unemployed_ratio"] * 100.0

	if bar_en_poste:
		bar_en_poste.min_value = 0.0
		bar_en_poste.max_value = 100.0
		bar_en_poste.value = working_pct
		bar_en_poste.tooltip_text = "%s en poste : %d / %d (%d%%)" % [
			label_metier,
			stats["working"],
			stats["total"],
			roundi(working_pct)
		]
	if lbl_poste:
		lbl_poste.text = "%d" % stats["working"]

	if bar_chomage:
		bar_chomage.min_value = 0.0
		bar_chomage.max_value = 100.0
		bar_chomage.value = unemployed_pct
		bar_chomage.tooltip_text = "%s au chômage : %d / %d (%d%%)" % [
			label_metier,
			stats["unemployed"],
			stats["total"],
			roundi(unemployed_pct)
		]
	if lbl_chomage:
		lbl_chomage.text = "%d" % stats["unemployed"]

## Gestion du WorldTimer
func _on_timer_tick(_formatted_time: String) -> void:
	if is_game_over or is_ending_sequence_active:
		return
	if tutoriel_manager and tutoriel_manager.est_actif():
		return

	var unique_buildings: Array[Building] = []
	var money_gain: int = 0

	for cell in occupied_cells:
		var raw = occupied_cells[cell]
		if not is_instance_valid(raw) or not (raw is Building):
			continue
		var bld: Building = raw
		if not unique_buildings.has(bld):
			unique_buildings.append(bld)
			if bld.is_production():
				var workers: int = bld.get_assigned_count()
				if workers > 0:
					money_gain += bld.money_production * workers

	if money_gain > 0:
		add_money(money_gain)
		_setup_rounded_bars()
	show_money()

## Boutons d'affichage
func _on_innovations_zoom_close_requested() -> void:
	if popup:
		popup.hide()

func _on_bouton_innovations_pressed() -> void:
	actualiser_fleches_innovations()
	if popup:
		popup.show()

func _on_zoomin_route_pressed() -> void:
	_on_bouton_innovations_pressed()

func _on_btn_inno_pressed() -> void:
	_on_bouton_innovations_pressed()

func _on_extra_stats_toggle_pressed() -> void:
	if menu_slide and menu_slide.stream:
		menu_slide.play()
	if panneau_gauche.visible:
		panneau_gauche.hide()
		extra_stats_toggle_btn.texture_normal = text_plus
		panel_argent.position = Vector2(300, 2)
		panel_science.position = Vector2(2, 2)
		bouton_home.visible = false
		bouton_info.visible = false
		cadenas_tech.visible = false
		cadenas_inge.visible = false
	else:
		panneau_gauche.show()
		extra_stats_toggle_btn.texture_normal = text_moins
		panel_argent.position = position_argent
		panel_science.position = position_science
		bouton_home.visible = true
		bouton_info.visible = true
		cadenas_tech.visible = not tech_unlocked
		cadenas_inge.visible = not inge_unlocked

func _on_bouton_info_pressed() -> void:
	if is_game_over or is_ending_sequence_active:
		return
	if tutoriel_manager and tutoriel_manager.est_actif():
		return
	if not is_instance_valid(how_to_play_popup):
		return
	if ouverture_menu and ouverture_menu.stream:
		ouverture_menu.play()
	if bool(how_to_play_popup.call("is_open")):
		how_to_play_popup.call("close_popup", true)
	else:
		cancel_placement()
		cancel_deletion()
		cacher_info()
		if building_hover_popup:
			building_hover_popup.hide_popup()
		if popup:
			popup.hide()
		get_tree().paused = true
		how_to_play_popup.call("open_popup", 0)

func _on_how_to_play_closed() -> void:
	var other_modal_open: bool = (
		(popup_niveau != null and popup_niveau.visible)
		or (fenetre_home != null and fenetre_home.visible)
		or (fenetre_param != null and fenetre_param.visible)
		or (fenetre_credit != null and fenetre_credit.visible)
		or (fenetre_exit != null and fenetre_exit.visible)
		or (fenetre_restart != null and fenetre_restart.visible)
	)
	if not other_modal_open and not is_game_over and not is_ending_sequence_active:
		get_tree().paused = false

func _on_how_to_play_replay_tutorial() -> void:
	if is_game_over or is_ending_sequence_active:
		return
	if tutoriel_manager:
		tutoriel_manager.demarrer_tutoriel()

## Home Menu
func _on_home_btn_pressed() -> void:
	if is_game_over or is_ending_sequence_active:
		return
	if ouverture_menu and ouverture_menu.stream:
		ouverture_menu.play()
	if fenetre_home.visible:
		_fermer_fenetre_home()
	else:
		_ouvrir_fenetre_home()

func _on_fenetre_param_close_requested() -> void:
	fenetre_param.hide()
	_retour_menu_principal(fenetre_param)

func _on_fenetre_credit_close_requested() -> void:
	fenetre_credit.hide()
	_retour_menu_principal(fenetre_credit)

func _on_fenetre_exit_canceled() -> void:
	_retour_menu_principal(fenetre_exit)

func _on_fenetre_restart_canceled() -> void:
	_retour_menu_principal(fenetre_restart)

func _on_fenetre_restart_confirmed() -> void:
	_restart_game()

func _on_exit_btn_pressed() -> void:
	fenetre_home.hide()
	_popup_window_clamped(fenetre_exit)

func _on_fenetre_exit_confirmed() -> void:
	get_tree().quit()

func _on_quit_btn_pressed() -> void:
	_fermer_fenetre_home()

func _on_restart_btn_pressed() -> void:
	fenetre_home.hide()
	_popup_window_clamped(fenetre_restart)

func _on_settings_btn_pressed() -> void:
	fenetre_home.hide()
	_popup_window_clamped(fenetre_param)
	fenetre_param.visible = true

func _on_credits_btn_pressed() -> void:
	fenetre_home.hide()
	_popup_window_clamped(fenetre_credit)
	fenetre_credit.visible = true

func _retour_menu_principal(sous_fenetre: Node = null) -> void:
	if sous_fenetre and sous_fenetre.has_method("hide"):
		sous_fenetre.hide()
	_ouvrir_fenetre_home()

func _ouvrir_fenetre_home() -> void:
	cancel_placement()
	cancel_deletion()

	if building_hover_popup:
		building_hover_popup.hide_popup()
	if is_instance_valid(how_to_play_popup) and how_to_play_popup.has_method("close_popup"):
		how_to_play_popup.call("close_popup", false)

	get_tree().paused = true

	if fenetre_home:
		fenetre_home.show()


func _fermer_fenetre_home() -> void:
	if fenetre_home:
		fenetre_home.hide()

	var palier_ouvert: bool = (
		(popup_niveau != null and popup_niveau.visible)
		or (how_to_play_popup != null and how_to_play_popup.visible)
	)

	if not palier_ouvert and not is_game_over and not is_ending_sequence_active:
		get_tree().paused = false

func _popup_window_clamped(win: Window) -> void:
	if not is_instance_valid(win):
		return
	var vp_size: Vector2i = Vector2i(get_viewport().get_visible_rect().size)
	if vp_size.x > 0 and vp_size.y > 0:
		var margin := Vector2i(16, 16) if win.borderless else Vector2i(32, 48)
		var max_size := Vector2i(maxi(vp_size.x - margin.x, 120), maxi(vp_size.y - margin.y, 100))
		win.size = Vector2i(mini(win.size.x, max_size.x), mini(win.size.y, max_size.y))
	win.popup_centered()

func _on_school_relaunch_requested(school: Building) -> void:
	if is_game_over or is_ending_sequence_active or get_tree().paused or is_placing or is_deleting or (tutoriel_manager and tutoriel_manager.est_actif()):
		return
	if not is_instance_valid(school) or not population_manager:
		return
	if population_manager.start_school_cycle(school) and building_hover_popup and building_hover_popup.visible and building_hover_popup.get_target_building() == school:
		building_hover_popup.refresh()

func _appliquer_volume_bus(nom_bus: String, value: float) -> void:
	var bus_idx: int = AudioServer.get_bus_index(nom_bus)
	if bus_idx == -1:
		push_warning("Bus audio introuvable : " + nom_bus)
		return

	if value <= 0.001:
		AudioServer.set_bus_mute(bus_idx, true)
	else:
		AudioServer.set_bus_mute(bus_idx, false)
		AudioServer.set_bus_volume_db(bus_idx, linear_to_db(value))

func _on_slider_musique_value_changed(value: float) -> void:
	_appliquer_volume_bus("Musique", value)

func _on_slider_sfx_value_changed(value: float) -> void:
	for bus_name in ["Regular_SFX", "Loud_SFX"]:
		_appliquer_volume_bus(bus_name, value)

## DEBUG API (utilisée par l'écran de debug F3)
func debug_add_money(delta: int) -> void:
	if delta >= 0:
		add_money(delta)
	else:
		lose_money(-delta)
	_setup_rounded_bars()
	show_money()

func debug_set_money(amount: int) -> void:
	score_money = maxi(amount, 0)
	_setup_rounded_bars()
	show_money()

func debug_add_science(delta: int) -> void:
	if delta > 0:
		add_science(delta)
	elif delta < 0:
		lose_science(-delta)
		actualiser_fleches_innovations()
	show_science()

func debug_next_tier() -> void:
	if palier_science >= PALIER_MAX:
		score_science = max_science
		show_science()
		actualiser_fleches_innovations()
		_check_rocket_launch_ready()
		return
	var needed: int = maxi(max_science - score_science, 1)
	add_science(needed)
	show_science()

func debug_set_tier(target_tier: int, trigger_popup: bool = false) -> void:
	var clamped: int = clampi(target_tier, 0, PALIER_MAX)
	var old_tier: int = palier_science
	palier_science = clamped
	max_science = _get_max_science_for_tier(palier_science)
	score_science = 0

	if palier_science < 3 and resource_manager and resource_manager.pill_era_active:
		resource_manager.reset_resources(false)
		if panel_food_pill:
			panel_food_pill.visible = false
	elif palier_science >= 3 and resource_manager:
		if not resource_manager.pill_era_active:
			resource_manager.activate_pill_era()
		if panel_food_pill:
			panel_food_pill.visible = true

	var has_tech: bool = population_manager != null and population_manager.get_count_by_education(Citizen.EducationLevel.TECHNICIEN) > 0
	var has_inge: bool = population_manager != null and population_manager.get_count_by_education(Citizen.EducationLevel.INGENIEUR) > 0
	if palier_science < 2 and not has_tech:
		_verrouiller_tech()
	if palier_science < 4 and not has_inge:
		_verrouiller_inge()

	update_building_unlocks()
	update_employment_gauges()
	actualiser_images_innovations()
	actualiser_bouton_innovations()
	actualiser_fleches_innovations()
	show_science()
	_update_resources_hud()

	if trigger_popup and palier_science > old_tier and not debug_skip_tier_popups:
		var unlocked_indices: Array[int] = _get_batiments_du_palier(palier_science)
		if not unlocked_indices.is_empty():
			ouvrir_fenetre_palier(unlocked_indices)

func debug_finish_all_constructions() -> int:
	var finished: int = 0
	for bld: Building in _collect_placed_buildings():
		if is_instance_valid(bld) and bld.is_constructing:
			bld.skip_construction()
			finished += 1
	return finished

func debug_clear_all_buildings() -> int:
	var placed: Array[Building] = _collect_placed_buildings()
	var count: int = 0
	for bld: Building in placed:
		if is_instance_valid(bld) and not bld.is_queued_for_deletion():
			delete_building(bld)
			count += 1
	return count

func debug_get_income_per_second() -> int:
	return get_global_money_income()

func debug_get_building_counts() -> Dictionary:
	var placed: Array[Building] = _collect_placed_buildings()
	var prod_count: int = 0
	var school_count: int = 0
	var constructing_count: int = 0
	var active_school_count: int = 0
	for bld: Building in placed:
		if not is_instance_valid(bld):
			continue
		if bld.is_school():
			school_count += 1
			if bld.is_cycle_active:
				active_school_count += 1
		else:
			prod_count += 1
		if bld.is_constructing:
			constructing_count += 1
	return {
		"total": placed.size(),
		"production": prod_count,
		"schools": school_count,
		"constructing": constructing_count,
		"active_schools": active_school_count
	}

func debug_trigger_game_over(resource_type: int) -> void:
	if is_game_over or is_ending_sequence_active:
		return
	var reason: String = "Pénurie critique !"
	if resource_type == Building.ProducedResourceType.AGRICULTURAL:
		reason = "Pénurie de Produits Agricoles !\nVos réserves alimentaires sont restées vides trop longtemps."
	elif resource_type == Building.ProducedResourceType.PILL:
		reason = "Pénurie alimentaire critique !\nVos réserves de produits agricoles et de pilules sont restées vides trop longtemps."
	_on_game_over_triggered(resource_type, reason)

func debug_trigger_rocket_ending() -> void:
	if is_game_over or is_ending_sequence_active:
		return
	var rocket: Building = null
	for bld: Building in _collect_placed_buildings():
		if _is_rocket_building(null, bld):
			rocket = bld
			break
	if not is_instance_valid(rocket) and fusee_scene != null and is_instance_valid(buildings_container):
		rocket = fusee_scene.instantiate() as Building
		if rocket:
			buildings_container.add_child(rocket)
			var spawn_pos: Vector2 = Vector2(656.0, 320.0)
			if is_instance_valid(island_zone) and island_zone.polygon.size() >= 3:
				var centroid: Vector2 = Vector2.ZERO
				for p: Vector2 in island_zone.polygon:
					centroid += island_zone.global_transform * p
				centroid /= float(island_zone.polygon.size())
				spawn_pos = buildings_container.to_local(centroid)
			rocket.position = spawn_pos
	if is_instance_valid(rocket):
		_start_rocket_ending(rocket)

func debug_open_moon_dlc_popup() -> void:
	if is_ending_sequence_active or is_game_over:
		return
	is_ending_sequence_active = true
	is_placing = false
	current_scene_to_place = null
	if preview_sprite:
		preview_sprite.visible = false
	cancel_deletion()
	cacher_info()
	if building_hover_popup:
		building_hover_popup.hide_popup()
	if tutoriel_manager and tutoriel_manager.est_actif():
		tutoriel_manager.arreter_tutoriel()
	if is_instance_valid(how_to_play_popup) and how_to_play_popup.has_method("close_popup"):
		how_to_play_popup.call("close_popup", false)
	for w: Node in [fenetre_home, fenetre_param, fenetre_credit, fenetre_exit, fenetre_restart, popup_niveau, popup]:
		if is_instance_valid(w) and w.has_method("hide"):
			w.hide()
	if game_over_layer:
		game_over_layer.visible = false
	if canvas_layer:
		canvas_layer.visible = false
	if world_timer:
		world_timer.paused = true
		world_timer.stop()
	if resource_manager:
		resource_manager.is_paused_external = true
		resource_manager.set_process(false)
	if population_manager:
		population_manager.set_process(false)

	var placed_buildings: Array[Building] = _collect_placed_buildings()
	_ending_snapshot_date = world_timer.get_formatted_date() if world_timer else ""
	_ending_snapshot_buildings = placed_buildings.size()
	_ending_snapshot_graduates = (
		maxi(population_manager.get_total_graduations(), population_manager.get_graduated_citizens_count())
		if population_manager else 0
	)
	_on_rocket_ending_finished()

func _verrouiller_tech() -> void:
	tech_unlocked = false
	if cadenas_tech:
		cadenas_tech.visible = (panneau_gauche == null or panneau_gauche.visible)
	if pic_tech:
		pic_tech.modulate = COLOR_ICON_LOCKED
	if lbl_tech_chomage:
		lbl_tech_chomage.visible = false
	if lbl_tech_poste:
		lbl_tech_poste.visible = false

func _verrouiller_inge() -> void:
	inge_unlocked = false
	if cadenas_inge:
		cadenas_inge.visible = (panneau_gauche == null or panneau_gauche.visible)
	if pic_inge:
		pic_inge.modulate = COLOR_ICON_LOCKED
	if lbl_inge_chomage:
		lbl_inge_chomage.visible = false
	if lbl_inge_poste:
		lbl_inge_poste.visible = false

func deverouiller_tech() -> void:
	tech_unlocked = true
	if cadenas_tech:
		cadenas_tech.visible = false
	if pic_tech:
		pic_tech.modulate = Color.WHITE
	if lbl_tech_chomage:
		lbl_tech_chomage.visible = true
	if lbl_tech_poste:
		lbl_tech_poste.visible = true

func deverouiller_inge() -> void:
	inge_unlocked = true
	if cadenas_inge:
		cadenas_inge.visible = false
	if pic_inge:
		pic_inge.modulate = Color.WHITE
	if lbl_inge_chomage:
		lbl_inge_chomage.visible = true
	if lbl_inge_poste:
		lbl_inge_poste.visible = true

func _on_barre_en_poste_ouvrier_mouse_entered() -> void:
	update_employment_gauges()

func _on_barre_chomage_ouvrier_mouse_entered() -> void:
	update_employment_gauges()

func _on_barre_en_poste_tech_mouse_entered() -> void:
	update_employment_gauges()

func _on_barre_chomage_tech_mouse_entered() -> void:
	update_employment_gauges()

func _on_barre_en_poste_inge_mouse_entered() -> void:
	update_employment_gauges()

func _on_barre_chomage_inge_mouse_entered() -> void:
	update_employment_gauges()

func _get_building_scene_by_index(index: int) -> PackedScene:
	match index:
		0: return farm_scene
		1: return usine_scene
		2: return bureaux_scene
		3: return labo_scene
		4: return datacenter_scene
		5: return fusee_scene
		6: return ecole_scene
		7: return lycee_scene
		8: return universite_scene
		_: return null

func _get_building_info_metadata(index: int) -> Dictionary:
	if _building_info_cache.has(index):
		return _building_info_cache[index]

	var info := {"cost": 0, "prod": 0, "is_school": false, "capacity": 0}
	var scene: PackedScene = _get_building_scene_by_index(index)
	if scene:
		var inst: Building = scene.instantiate() as Building
		if inst:
			info["cost"] = inst.building_cost
			info["is_school"] = inst.is_school()
			info["prod"] = inst.science_production if inst.is_school() else inst.money_production
			info["capacity"] = inst.max_capacity
			inst.free()

	_building_info_cache[index] = info
	return info

func afficher_info(index: int) -> void:
	if index < 0 or index >= building_buttons.size():
		return
	if not is_building_unlocked(index):
		return
	if not info_batiment:
		return

	_current_info_index = index
	if index < images_infos.size() and images_infos[index] != null:
		info_batiment.texture = images_infos[index]

	var meta: Dictionary = _get_building_info_metadata(index)
	var effective_cost: int = get_effective_building_cost(
		_get_building_scene_by_index(index),
		int(meta["cost"]),
		bool(meta["is_school"])
	)
	
	if label_prix_batiment:
		label_prix_batiment.text = "%d $" % effective_cost
	if label_argent_science:
		label_argent_science.text = "%d/PERS" % int(meta["prod"])
	if label_capacite:
		label_capacite.text = "%d" % int(meta["capacity"])
		label_capacite.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if index >= 6 else HORIZONTAL_ALIGNMENT_CENTER
	
	if index == 5:
		label_argent_science.text = ""
		label_capacite.text = ""
	info_batiment.visible = true
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	var popup_size: Vector2 = info_batiment.size
	var max_x: float = maxf(vp_size.x - popup_size.x - 8.0, 8.0)
	var max_y: float = maxf(vp_size.y - popup_size.y - 8.0, 8.0)
	info_batiment.position = Vector2(
		clampf(488.0 + 68.0 * float(index), 8.0, max_x),
		clampf(info_batiment.position.y, 8.0, max_y)
	)

func cacher_info() -> void:
	_current_info_index = -1
	if info_batiment:
		info_batiment.visible = false

func _on_building_gui_input(event: InputEvent, index: int) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			if info_batiment.visible and _current_info_index == index:
				cacher_info()
			else:
				afficher_info(index)

func actualiser_bouton_innovations() -> void:
	if bouton_innovations and palier_science >= 0 and palier_science < images_innovations.size():
		bouton_innovations.texture_normal = images_innovations[palier_science]

func actualiser_fleches_innovations() -> void:
	var innovation_colors: Array[Color] = [
		Color("#F5A623"),
		Color("#E8D848"),
		Color("#54D99C"),
		Color("#6888E8"),
		Color("#D954B8")
	]

	for i in range(fleches_innovations.size()):
		var progress := 0.0
		if i < palier_science:
			progress = 100.0
		elif i == palier_science and max_science > 0:
			progress = clampf(float(score_science) / float(max_science) * 100.0, 0.0, 100.0)

		fleches_innovations[i].update_arrow(progress, innovation_colors[i])

func _on_close_button_pressed() -> void:
	if popup:
		popup.hide()

func actualiser_images_innovations() -> void:
	for i in range(pics_innovations.size()):
		var index_innovation := i + 1
		if index_innovation <= palier_science and index_innovation < images_innovations.size():
			pics_innovations[i].texture = images_innovations[index_innovation]
		elif i < _locked_innovation_textures.size() and _locked_innovation_textures[i] != null:
			pics_innovations[i].texture = _locked_innovation_textures[i]

func afficher_deblocage(determinant: String, nom_source: String, action: String, nom_ressource: String) -> void:
	lbl_new_ressource.text = "[center]%s[b][color=#ffe066]%s[/color][/b] %s\n[b][color=#ffe066]%s[/color][/b] ![/center]" % [
		determinant,
		nom_source,
		action,
		nom_ressource
	]
	fond_nouvelle_ressource.visible = true

## =============================================================================
## GESTION DES RESSOURCES (AGRICOLE & PILULES) & GAME OVER
## =============================================================================

func _update_resources_hud() -> void:
	if not resource_manager:
		return

	var agri_snap: Dictionary = resource_manager.get_resource_snapshot(Building.ProducedResourceType.AGRICULTURAL)
	var pill_snap: Dictionary = resource_manager.get_resource_snapshot(Building.ProducedResourceType.PILL)
	var is_pill_era: bool = bool(agri_snap.get("pill_era_active", false))

	var agri_fallback_hint: String = ""
	if is_pill_era and bool(agri_snap.get("is_empty", false)) and not bool(agri_snap.get("in_shortage", false)):
		agri_fallback_hint = "Vide (Pilules OK)"

	_update_single_resource_gauge(
		agri_snap,
		panel_agricole,
		"Agricole",
		value_food_bio,
		barre_food_bio,
		status_food_bio,
		COLOR_AGRI_NORMAL,
		pic_food_bio,
		null,
		"",
		agri_fallback_hint
	)

	var pill_fallback_hint: String = ""
	if is_pill_era and bool(pill_snap.get("is_empty", false)) and not bool(pill_snap.get("in_shortage", false)):
		pill_fallback_hint = "Vide (Agricole OK)"

	_update_single_resource_gauge(
		pill_snap,
		panel_pilules,
		"Pilules",
		value_food_pill,
		barre_food_pill,
		status_food_pill,
		COLOR_PILL_NORMAL,
		pic_food_pill,
		lock_food_pill,
		"Palier 3 (Labo)",
		pill_fallback_hint
	)

func _update_single_resource_gauge(
	snapshot: Dictionary,
	panel: PanelContainer,
	title: String,
	value_label: Label,
	bar: ProgressBar,
	status_label: Label,
	normal_color: Color,
	icon: TextureRect,
	lock_icon: TextureRect,
	locked_hint: String,
	optional_override_status: String = ""
) -> void:
	if not panel or not value_label or not bar or not status_label:
		return

	var unlocked: bool = bool(snapshot.get("unlocked", false))
	if not unlocked:
		value_label.text = "Verrouillé"
		bar.min_value = 0.0
		bar.max_value = 100.0
		bar.value = 0.0
		_sync_rounded_bar_fill(bar)
		_set_bar_fill_color(bar, COLOR_RESOURCE_LOCKED)
		status_label.text = locked_hint
		status_label.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85, 0.9))
		panel.modulate = Color(0.78, 0.78, 0.8, 0.9)
		if icon:
			icon.modulate = Color(0.4, 0.4, 0.4, 0.85)
		if lock_icon:
			lock_icon.visible = true
		panel.tooltip_text = "%s : verrouillé (%s)." % [title, locked_hint]
		return

	if icon:
		icon.modulate = Color.WHITE
	if lock_icon:
		lock_icon.visible = false

	var amount: float = float(snapshot.get("amount", 0.0))
	var max_val: float = maxf(float(snapshot.get("max", 100.0)), 1.0)
	var ratio: float = float(snapshot.get("ratio", 0.0))
	var prod_rate: float = float(snapshot.get("production_rate", 0.0))
	var prod_interval: float = float(snapshot.get("production_interval", 5.0))
	var need_amount: float = float(snapshot.get("need_amount", 0.0))
	var need_interval: float = float(snapshot.get("need_interval", 1.0))
	var in_shortage: bool = bool(snapshot.get("in_shortage", false))
	var consumption_active: bool = bool(snapshot.get("consumption_active", true))
	var grace_rem: float = float(snapshot.get("grace_remaining", 0.0))

	value_label.text = "%d / %d" % [roundi(amount), roundi(max_val)]
	bar.min_value = 0.0
	bar.max_value = max_val
	bar.value = amount
	_sync_rounded_bar_fill(bar)

	if in_shortage:
		var pulse: float = 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.012)
		_set_bar_fill_color(bar, COLOR_RESOURCE_CRITICAL)
		status_label.text = "PÉNURIE ! %.1fs" % grace_rem
		status_label.add_theme_color_override("font_color", Color(1.0, 0.34, 0.28, 1.0))
		panel.modulate = Color(1.0, 0.65 + 0.35 * pulse, 0.65 + 0.35 * pulse, 1.0)
	elif optional_override_status != "":
		_set_bar_fill_color(bar, COLOR_RESOURCE_WARNING)
		status_label.text = optional_override_status
		status_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.4, 1.0))
		panel.modulate = Color.WHITE
	elif not consumption_active:
		_set_bar_fill_color(bar, normal_color)
		status_label.text = "En attente"
		status_label.add_theme_color_override("font_color", Color(0.85, 0.94, 0.85, 0.9))
		panel.modulate = Color.WHITE
	elif ratio <= 0.30:
		_set_bar_fill_color(bar, COLOR_RESOURCE_WARNING)
		status_label.text = "+%d/%ds | -%d/%ds" % [roundi(prod_rate), roundi(prod_interval), roundi(need_amount), roundi(need_interval)]
		status_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.4, 1.0))
		panel.modulate = Color.WHITE
	else:
		_set_bar_fill_color(bar, normal_color)
		status_label.text = "+%d/%ds | -%d/%ds" % [roundi(prod_rate), roundi(prod_interval), roundi(need_amount), roundi(need_interval)]
		status_label.add_theme_color_override("font_color", Color(0.88, 0.98, 0.86, 0.95))
		panel.modulate = Color.WHITE

	panel.tooltip_text = "%s : %.0f / %.0f\nProduction : +%.0f toutes les %.0fs\nBesoin périodique : -%.0f toutes les %.0fs" % [
		title,
		amount,
		max_val,
		prod_rate,
		prod_interval,
		need_amount,
		need_interval
	]

func _setup_rounded_bars() -> void:
	var bars: Array[ProgressBar] = [
		barre_non_qualif,
		barre_en_poste_ouvrier,
		barre_chomage_ouvrier,
		barre_en_poste_tech,
		barre_chomage_tech,
		barre_en_poste_inge,
		barre_chomage_inge,
		barre_food_bio,
		barre_food_pill,
		progress_bar_science
	]
	for bar: ProgressBar in bars:
		if not is_instance_valid(bar) or _bar_shader_materials.has(bar):
			continue
		var bg_style: StyleBoxFlat = bar.get_theme_stylebox("background") as StyleBoxFlat
		var fill_style: StyleBoxFlat = bar.get_theme_stylebox("fill") as StyleBoxFlat
		var bg_col: Color = bg_style.bg_color if bg_style else Color(0.84313726, 1.0, 0.84313726, 0.5176471)
		var fill_col: Color = fill_style.bg_color if fill_style else Color(0.24313726, 0.72156864, 0.8784314, 1.0)

		var mat := ShaderMaterial.new()
		mat.shader = ROUNDED_GAUGE_SHADER
		mat.set_shader_parameter("bg_color", bg_col)
		mat.set_shader_parameter("fill_color", fill_col)
		_bar_shader_materials[bar] = mat

		var renderer := ColorRect.new()
		renderer.name = "_RoundedGaugeRenderer"
		renderer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		renderer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		renderer.material = mat
		bar.add_child(renderer)
		bar.move_child(renderer, 0)

		bar.add_theme_stylebox_override("background", StyleBoxEmpty.new())
		bar.add_theme_stylebox_override("fill", StyleBoxEmpty.new())

		bar.value_changed.connect(func(_v: float) -> void: _sync_rounded_bar_fill(bar))
		bar.resized.connect(func() -> void: _sync_rounded_bar_fill(bar))
		_sync_rounded_bar_fill(bar)
		call_deferred("_sync_rounded_bar_fill", bar)

func _sync_rounded_bar_fill(bar: ProgressBar) -> void:
	if not is_instance_valid(bar):
		return
	var mat: ShaderMaterial = _bar_shader_materials.get(bar, null) as ShaderMaterial
	if mat == null:
		return
	var span: float = bar.max_value - bar.min_value
	var ratio: float = clampf((bar.value - bar.min_value) / span, 0.0, 1.0) if span > 0.0 else 0.0
	var bar_size: Vector2 = bar.size
	if bar_size.x <= 0.0 or bar_size.y <= 0.0:
		bar_size = bar.custom_minimum_size
	mat.set_shader_parameter("fill_ratio", ratio)
	mat.set_shader_parameter("bar_size", bar_size)

func _set_bar_fill_color(bar: ProgressBar, fill_color: Color) -> void:
	var mat: ShaderMaterial = _bar_shader_materials.get(bar, null) as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter("fill_color", fill_color)
		return
	var unique_style: StyleBoxFlat = _bar_fill_styles.get(bar, null) as StyleBoxFlat
	if unique_style == null:
		var current_style: StyleBoxFlat = bar.get_theme_stylebox("fill") as StyleBoxFlat
		if current_style == null:
			return
		unique_style = current_style.duplicate() as StyleBoxFlat
		_bar_fill_styles[bar] = unique_style
		bar.add_theme_stylebox_override("fill", unique_style)
	if not unique_style.bg_color.is_equal_approx(fill_color):
		unique_style.bg_color = fill_color

func _on_game_over_triggered(_resource_type: int, reason: String) -> void:
	if is_game_over or is_ending_sequence_active:
		return
	Engine.time_scale = 1.0
	if is_instance_valid(debug_screen) and debug_screen.has_method("hide_debug"):
		debug_screen.call("hide_debug")
	is_game_over = true

	is_placing = false
	current_scene_to_place = null
	if preview_sprite:
		preview_sprite.visible = false
	cancel_deletion()
	cacher_info()
	if building_hover_popup:
		building_hover_popup.hide_popup()

	if tutoriel_manager and tutoriel_manager.est_actif():
		tutoriel_manager.arreter_tutoriel()
	if is_instance_valid(how_to_play_popup) and how_to_play_popup.has_method("close_popup"):
		how_to_play_popup.call("close_popup", false)

	for w: Node in [fenetre_home, fenetre_param, fenetre_credit, fenetre_exit, fenetre_restart, popup_niveau, popup]:
		if is_instance_valid(w) and w.has_method("hide"):
			w.hide()
	if game_over_layer:
		game_over_layer.visible = false
	if canvas_layer:
		canvas_layer.visible = false

	if camera and camera.has_method("set_cinematic_locked"):
		camera.call("set_cinematic_locked", true)
	if world_timer:
		world_timer.paused = true
		world_timer.stop()
	if resource_manager:
		resource_manager.is_paused_external = true
		resource_manager.set_process(false)
	if population_manager:
		population_manager.set_process(false)
	if is_instance_valid(musique):
		musique.stream_paused = true

	var placed_buildings: Array[Building] = _collect_placed_buildings()
	for bld: Building in placed_buildings:
		if bld.is_constructing:
			bld.skip_construction()
		bld.set_full_badge_suppressed(true)
		var overhead: Node = bld.get_node_or_null("SchoolOverheadUI")
		if is_instance_valid(overhead) and overhead is CanvasItem:
			(overhead as CanvasItem).visible = false

	_pending_game_over_reason = reason
	_pending_game_over_stats = (
		"Date atteinte : %s | Palier : %d / %d (%d/%d bâtiments)" % [
			world_timer.get_formatted_date(),
			palier_science,
			PALIER_MAX,
			_get_total_unlocked_count(),
			building_buttons.size()
		]
	) if world_timer else ""

	get_tree().paused = false

	var map_visual_node: Node2D = map_background if is_instance_valid(map_background) else sol
	var context: Dictionary = {
		"game_manager": self,
		"camera": camera,
		"buildings": placed_buildings,
		"map_visual": map_visual_node,
		"sfx_place": placement_building,
		"sfx_destroy": destruction_building,
		"sfx_select": selection_objet
	}

	_game_over_cinematic = GAME_OVER_CINEMATIC_SCRIPT.new() as Node
	if _game_over_cinematic == null:
		_on_game_over_cinematic_finished()
		return

	add_child(_game_over_cinematic)
	if _game_over_cinematic.has_signal("sequence_finished"):
		_game_over_cinematic.connect("sequence_finished", _on_game_over_cinematic_finished, CONNECT_ONE_SHOT)
	if _game_over_cinematic.has_method("play"):
		_game_over_cinematic.call("play", context)
	else:
		_on_game_over_cinematic_finished()

func _on_game_over_cinematic_finished() -> void:
	if is_instance_valid(musique):
		musique.stream_paused = false
	if camera and camera.has_method("set_cinematic_locked"):
		camera.call("set_cinematic_locked", true)

	if game_over_reason_label:
		game_over_reason_label.text = _pending_game_over_reason
	if game_over_stats_label and _pending_game_over_stats != "":
		game_over_stats_label.text = _pending_game_over_stats
	if game_over_layer:
		game_over_layer.visible = true

	get_tree().paused = true

func _on_restart_game_over_pressed() -> void:
	_restart_game()

func _on_main_menu_game_over_pressed() -> void:
	_go_to_main_menu()

func _go_to_main_menu() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	var err: Error = get_tree().change_scene_to_file(MAIN_MENU_SCENE_PATH)
	if err != OK:
		push_error("Impossible de charger le menu principal : %s (erreur %d)" % [MAIN_MENU_SCENE_PATH, err])

func _restart_game() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	var err: Error = get_tree().reload_current_scene()
	if err != OK:
		push_error("Impossible de recharger la scène courante (erreur %d)" % err)

## =============================================================================
## FIN DU JEU : LANCEMENT DE LA FUSÉE & POPUP DLC LUNE
## =============================================================================

func _is_rocket_building(placed_scene: PackedScene, building: Building) -> bool:
	if placed_scene != null and fusee_scene != null:
		if placed_scene == fusee_scene:
			return true
		if placed_scene.resource_path != "" and placed_scene.resource_path == fusee_scene.resource_path:
			return true
	if is_instance_valid(building) and building.scene_file_path == "res://Scenes/fusee.tscn":
		return true
	return false

func _find_ready_rocket(preferred_rocket: Building = null) -> Building:
	if is_instance_valid(preferred_rocket) and not preferred_rocket.is_queued_for_deletion() and not preferred_rocket.is_constructing:
		if _is_rocket_building(null, preferred_rocket):
			return preferred_rocket
	for bld: Building in _collect_placed_buildings():
		if is_instance_valid(bld) and not bld.is_queued_for_deletion() and not bld.is_constructing:
			if _is_rocket_building(null, bld):
				return bld
	return null

func _is_rocket_science_ready() -> bool:
	return palier_science >= PALIER_MAX and max_science > 0 and score_science >= max_science

func _check_rocket_launch_ready(preferred_rocket: Building = null) -> bool:
	if is_ending_sequence_active or is_game_over:
		return false
	if not _is_rocket_science_ready():
		return false
	var rocket: Building = _find_ready_rocket(preferred_rocket)
	if not is_instance_valid(rocket):
		return false
	show_science()
	_start_rocket_ending(rocket)
	return true

func _on_rocket_construction_finished(rocket: Building) -> void:
	if is_ending_sequence_active or is_game_over:
		return
	if not is_instance_valid(rocket) or rocket.is_queued_for_deletion():
		return
	_check_rocket_launch_ready(rocket)

func _collect_placed_buildings(rocket: Building = null) -> Array[Building]:
	var unique_buildings: Array[Building] = []
	var seen_ids: Dictionary = {}

	for raw: Variant in occupied_cells.values():
		if not is_instance_valid(raw) or not (raw is Building):
			continue
		var bld: Building = raw as Building
		if bld.is_queued_for_deletion():
			continue
		var id: int = bld.get_instance_id()
		if not seen_ids.has(id):
			seen_ids[id] = true
			unique_buildings.append(bld)

	if is_instance_valid(buildings_container):
		for child: Node in buildings_container.get_children():
			if not is_instance_valid(child) or not (child is Building):
				continue
			var bld: Building = child as Building
			if bld.is_queued_for_deletion():
				continue
			var id: int = bld.get_instance_id()
			if not seen_ids.has(id):
				seen_ids[id] = true
				unique_buildings.append(bld)

	if is_instance_valid(rocket) and not rocket.is_queued_for_deletion():
		var rid: int = rocket.get_instance_id()
		if not seen_ids.has(rid):
			unique_buildings.append(rocket)

	return unique_buildings

func _prepare_ending_state() -> void:
	Engine.time_scale = 1.0
	if is_instance_valid(debug_screen) and debug_screen.has_method("hide_debug"):
		debug_screen.call("hide_debug")
	is_ending_sequence_active = true

	# Annuler toute action/UI en cours pour dégager complètement la vue de l'île
	is_placing = false
	current_scene_to_place = null
	if preview_sprite:
		preview_sprite.visible = false
	cancel_deletion()
	cacher_info()
	if building_hover_popup:
		building_hover_popup.hide_popup()

	if tutoriel_manager and tutoriel_manager.est_actif():
		tutoriel_manager.arreter_tutoriel()
	if is_instance_valid(how_to_play_popup) and how_to_play_popup.has_method("close_popup"):
		how_to_play_popup.call("close_popup", false)

	for w: Node in [fenetre_home, fenetre_param, fenetre_credit, fenetre_exit, fenetre_restart, popup_niveau, popup]:
		if is_instance_valid(w) and w.has_method("hide"):
			w.hide()
	if game_over_layer:
		game_over_layer.visible = false
	if canvas_layer:
		canvas_layer.visible = false

	# Verrouiller caméra, timer, ressources et population pour éviter tout Game Over en cours de cinématique
	if camera and camera.has_method("set_cinematic_locked"):
		camera.call("set_cinematic_locked", true)
	if world_timer:
		world_timer.paused = true
		world_timer.stop()
	if resource_manager:
		resource_manager.is_paused_external = true
		resource_manager.set_process(false)
	if population_manager:
		population_manager.set_process(false)
	if is_instance_valid(musique):
		musique.stream_paused = true

func _snapshot_ending_buildings(skip_building: Building = null) -> Array[Building]:
	var placed_buildings: Array[Building] = _collect_placed_buildings(skip_building)
	for bld: Building in placed_buildings:
		if bld != skip_building and bld.is_constructing:
			bld.skip_construction()
		bld.set_full_badge_suppressed(true)
		var overhead: Node = bld.get_node_or_null("SchoolOverheadUI")
		if is_instance_valid(overhead) and overhead is CanvasItem:
			(overhead as CanvasItem).visible = false

	# Figer les statistiques de partie avant la fin de l'île
	_ending_snapshot_date = world_timer.get_formatted_date() if world_timer else ""
	_ending_snapshot_buildings = placed_buildings.size()
	_ending_snapshot_graduates = (
		maxi(population_manager.get_total_graduations(), population_manager.get_graduated_citizens_count())
		if population_manager else 0
	)
	return placed_buildings

func _present_ending_overlay(overlay_script: Script) -> CanvasLayer:
	if camera and camera.has_method("set_cinematic_locked"):
		camera.call("set_cinematic_locked", true)

	get_tree().paused = true

	var overlay: CanvasLayer = overlay_script.new() as CanvasLayer
	if overlay == null:
		return null

	add_child(overlay)
	if overlay.has_signal("replay_requested"):
		overlay.connect("replay_requested", _on_moon_dlc_replay_requested)
	if overlay.has_signal("main_menu_requested"):
		overlay.connect("main_menu_requested", _on_moon_dlc_main_menu_requested)
	if overlay.has_method("show_popup"):
		overlay.call("show_popup", {
			"date": _ending_snapshot_date,
			"buildings": _ending_snapshot_buildings,
			"graduates": _ending_snapshot_graduates
		})
	return overlay

func _start_rocket_ending(rocket: Building) -> void:
	if is_ending_sequence_active or is_game_over:
		return
	if not is_instance_valid(rocket) or rocket.is_queued_for_deletion():
		return

	_prepare_ending_state()
	var placed_buildings: Array[Building] = _snapshot_ending_buildings(rocket)

	get_tree().paused = false

	var map_visual_node: Node2D = map_background if is_instance_valid(map_background) else sol
	var context: Dictionary = {
		"game_manager": self,
		"rocket": rocket,
		"camera": camera,
		"buildings": placed_buildings,
		"map_visual": map_visual_node,
		"sfx_place": placement_building,
		"sfx_destroy": destruction_building
	}

	_ending_cinematic = ROCKET_ENDING_CINEMATIC_SCRIPT.new() as Node
	if _ending_cinematic == null:
		_on_rocket_ending_finished()
		return

	add_child(_ending_cinematic)
	if _ending_cinematic.has_signal("sequence_finished"):
		_ending_cinematic.connect("sequence_finished", _on_rocket_ending_finished, CONNECT_ONE_SHOT)
	if _ending_cinematic.has_method("play"):
		_ending_cinematic.call("play", context)
	else:
		_on_rocket_ending_finished()

func _on_rocket_ending_finished() -> void:
	if is_instance_valid(musique):
		musique.stream_paused = false
	if is_instance_valid(_moon_dlc_popup):
		return

	_moon_dlc_popup = _present_ending_overlay(MOON_DLC_POPUP_SCRIPT)

func _launch_ambient_fx_sequence(fx_script: Script, finished_cb: Callable) -> Node:
	_prepare_ending_state()
	var placed_buildings: Array[Building] = _snapshot_ending_buildings()

	get_tree().paused = false

	var map_visual_node: Node2D = map_background if is_instance_valid(map_background) else sol
	var context: Dictionary = {
		"game_manager": self,
		"camera": camera,
		"buildings": placed_buildings,
		"map_visual": map_visual_node,
		"island_zone": island_zone,
		"sfx_place": placement_building,
		"sfx_select": selection_objet
	}

	var fx_node: Node = fx_script.new() as Node
	if fx_node == null:
		finished_cb.call()
		return null

	add_child(fx_node)
	if fx_node.has_signal("sequence_finished"):
		fx_node.connect("sequence_finished", finished_cb, CONNECT_ONE_SHOT)
	if fx_node.has_method("play"):
		fx_node.call("play", context)
	else:
		finished_cb.call()
	return fx_node

func _start_island_bloom_sequence() -> void:
	if is_ending_sequence_active or is_game_over:
		return
	_bloom_fx_node = _launch_ambient_fx_sequence(ISLAND_BLOOM_FX_SCRIPT, _on_island_bloom_finished)

func _on_island_bloom_finished() -> void:
	if is_instance_valid(musique):
		musique.stream_paused = false
	if is_instance_valid(_utopia_overlay):
		return

	_utopia_overlay = _present_ending_overlay(UTOPIA_SUMMARY_SCRIPT)

func _start_island_frost_sequence() -> void:
	if is_ending_sequence_active or is_game_over:
		return
	_frost_fx_node = _launch_ambient_fx_sequence(ISLAND_FROST_FX_SCRIPT, _on_island_frost_finished)

func _on_island_frost_finished() -> void:
	if is_instance_valid(musique):
		musique.stream_paused = false
	if is_instance_valid(_frost_overlay):
		return

	_frost_overlay = _present_ending_overlay(FROST_SUMMARY_SCRIPT)

func _start_island_crimson_sequence() -> void:
	if is_ending_sequence_active or is_game_over:
		return
	_crimson_fx_node = _launch_ambient_fx_sequence(ISLAND_CRIMSON_FX_SCRIPT, _on_island_crimson_finished)

func _on_island_crimson_finished() -> void:
	if is_instance_valid(musique):
		musique.stream_paused = false
	if is_instance_valid(_crimson_overlay):
		return

	_crimson_overlay = _present_ending_overlay(CRIMSON_SUMMARY_SCRIPT)

func _on_moon_dlc_replay_requested() -> void:
	_restart_game()

func _on_moon_dlc_main_menu_requested() -> void:
	_go_to_main_menu()
