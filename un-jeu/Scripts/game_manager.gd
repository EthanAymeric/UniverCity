extends Node2D

## Références aux nœuds de la scène
@onready var sol: TileMapLayer = $Sol
@onready var decoration: TileMapLayer = $Decoration
@onready var buildings_container: Node2D = $Buildings
@onready var preview_sprite: Sprite2D = $PreviewSprite
@onready var island_zone: Polygon2D = $IslandZone
@onready var zone_bloquees: Area2D = $ZonesBlocages
@onready var canvas_layer: CanvasLayer = $CanvasLayer


### Bouton de suppression de bâtiments
@onready var delete_btn: TextureButton = $CanvasLayer/BarreDelete/delete
### Bâtiments
@onready var ferme_btn: TextureButton = $CanvasLayer/BarreBatiment/HBoxContainer/Ferme
@onready var usine_btn: TextureButton = $CanvasLayer/BarreBatiment/HBoxContainer/Usine
@onready var gratte_ciel_btn: TextureButton = $"CanvasLayer/BarreBatiment/HBoxContainer/Gratte-ciel"
@onready var tour_btn: TextureButton = $CanvasLayer/BarreBatiment/HBoxContainer/Tour
@onready var fusee_btn: TextureButton = $CanvasLayer/BarreBatiment/HBoxContainer/Fusee
@onready var ecole_btn: TextureButton = $CanvasLayer/BarreBatiment/HBoxContainer/Ecole
@onready var lycee_btn: TextureButton = $CanvasLayer/BarreBatiment/HBoxContainer/Lycee
@onready var universite_btn: TextureButton = $CanvasLayer/BarreBatiment/HBoxContainer/Universite
@onready var info_batiment = $CanvasLayer/InfoAchatBatiment
@export var images_infos: Array[Texture2D]
@onready var label_capacite: Label = $CanvasLayer/InfoAchatBatiment/LabelCapacite

# Bouton pour afficher la route des innovations
@onready var bouton_innovations: TextureButton = $CanvasLayer/PanneauGauche/VBoxContainer/BoutonInnovations

## Ressources : argent, science et population
@onready var money: Label = $CanvasLayer/PanelArgent/HBoxContainer/BoxArgent/Argent
@onready var progress_bar_science: ProgressBar = $CanvasLayer/PanelScience/ContainerScience/BoxScience/ProgressBarScience
@onready var science: Label = $CanvasLayer/PanelScience/ContainerScience/BoxScience/ProgressBarScience/Science
@onready var population_label: Label = $CanvasLayer/PanelPopulation/HBoxContainer/BoxPopulation/PopulationLabel
@onready var population_manager: PopulationManager = $PopulationManager
@onready var resource_manager: ResourceManager = $ResourceManager

## HUD Ressources (Agricole & Industriel)
@onready var ressources_hud: HBoxContainer = $CanvasLayer/RessourcesHUD
@onready var panel_agricole: PanelContainer = $CanvasLayer/RessourcesHUD/PanelAgricole
@onready var icon_agricole: TextureRect = $CanvasLayer/RessourcesHUD/PanelAgricole/Margin/HBox/IconAgricole
@onready var agricole_label: Label = $CanvasLayer/RessourcesHUD/PanelAgricole/Margin/HBox/VBox/AgricoleLabel
@onready var agricole_bar: ProgressBar = $CanvasLayer/RessourcesHUD/PanelAgricole/Margin/HBox/VBox/AgricoleBar
@onready var agricole_status_label: Label = $CanvasLayer/RessourcesHUD/PanelAgricole/Margin/HBox/VBox/AgricoleStatusLabel

@onready var panel_industriel: PanelContainer = $CanvasLayer/RessourcesHUD/PanelIndustriel
@onready var icon_industriel: TextureRect = $CanvasLayer/RessourcesHUD/PanelIndustriel/Margin/HBox/IconContainer/IconIndustriel
@onready var lock_industriel: TextureRect = $CanvasLayer/RessourcesHUD/PanelIndustriel/Margin/HBox/IconContainer/LockIndustriel
@onready var industriel_label: Label = $CanvasLayer/RessourcesHUD/PanelIndustriel/Margin/HBox/VBox/IndustrielLabel
@onready var industriel_bar: ProgressBar = $CanvasLayer/RessourcesHUD/PanelIndustriel/Margin/HBox/VBox/IndustrielBar
@onready var industriel_status_label: Label = $CanvasLayer/RessourcesHUD/PanelIndustriel/Margin/HBox/VBox/IndustrielStatusLabel

## Game Over
@onready var game_over_layer: CanvasLayer = $GameOverLayer
@onready var game_over_reason_label: Label = $GameOverLayer/CenterContainer/Panel/VBox/ReasonLabel
@onready var game_over_stats_label: Label = $GameOverLayer/CenterContainer/Panel/VBox/StatsLabel
@onready var restart_game_over_btn: Button = $GameOverLayer/CenterContainer/Panel/VBox/ButtonsBox/RestartGameOverBtn
@onready var main_menu_game_over_btn: Button = $GameOverLayer/CenterContainer/Panel/VBox/ButtonsBox/MainMenuGameOverBtn

## Timer
# Label du timer qui affiche le temps à chaque fois
@onready var timer_live: Label = $CanvasLayer/PanneauTimer/HBoxContainer/BoxTimer/TimerLive
# WorldTimer
@onready var world_timer: GameTimer = $WorldTimer

## Autres
# Route des innovations
@onready var popup = $InnovationsZoom

# Bouton pour afficher les stats supplémentaires
@onready var extra_stats_toggle_btn: TextureButton = $CanvasLayer/ExtraStatsToggle
@onready var panneau_gauche: PanelContainer = $CanvasLayer/PanneauGauche
@onready var panel_argent: PanelContainer = $CanvasLayer/PanelArgent
@onready var panel_science: PanelContainer = $CanvasLayer/PanelScience
@onready var panel_population: PanelContainer = $CanvasLayer/PanelPopulation

# Boutons home et info
@onready var bouton_home : TextureButton = $CanvasLayer/HomeBtn
@onready var bouton_info: TextureButton = $CanvasLayer/InfosBtn

# Boutons pour les paramètres
@onready var slider_musique: HSlider = $FenetreParam/SliderMusique
@onready var slider_sfx: HSlider = $FenetreParam/SliderSFX

@onready var bouton_inno: TextureButton = $CanvasLayer/PanneauGauche/VBoxContainer/BoutonInnovations

# Possitions des éléments du panneau latéral gauche
@onready var position_argent: Vector2 = $CanvasLayer/PanelArgent.position
@onready var position_science: Vector2 = $CanvasLayer/PanelScience.position

## Scène de bâtiment par défaut
@export var building_scene: PackedScene = preload("res://Scenes/Building.tscn")
const FARM_SCENE_PATH := "res://Scenes/farm.tscn"
@export var farm_scene: PackedScene = preload("res://Scenes/farm.tscn")
@export var usine_scene: PackedScene = preload("res://Scenes/usine.tscn")
@export var bureaux_scene: PackedScene = preload("res://Scenes/bureaux.tscn")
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
@onready var fenetre_home: Window = $FenetreHome
@onready var infos_btn: TextureButton = $CanvasLayer/InfosBtn
# Boutons
@onready var quit_btn: TextureButton = $FenetreHome/QuitBtn
@onready var exit_btn: TextureButton = $FenetreHome/ExitBtn
@onready var restart_btn: TextureButton = $FenetreHome/RestartBtn
@onready var credits_btn: TextureButton = $FenetreHome/CreditsBtn
@onready var settings_btn: TextureButton = $FenetreHome/SettingsBtn

# Paramètres de déblocage des bâtiments par paliers de science
var palier_science: int = 0
const PALIER_MAX: int = 4

#Fenêtre Crédits
@onready var fenetre_credit: Window = $FenetreCredit

#Fenêtre Paramètres
@onready var fenetre_param: Window = $FenetreParam

#Fenêtre Innovation
@onready var fenetre_inno: Window = $InnovationsZoom

# Fenetre Palier et bouton de fermeture
@onready var fenetre_palier_succes: Window = $FenetrePalierSucces
@onready var skip_palier_btn: TextureButton = $FenetrePalierSucces/SkipPalierBtn
@onready var palier_succes: Label = $FenetrePalierSucces/PalierSucces
@onready var palier_debloque: Label = $FenetrePalierSucces/PalierDebloque
@onready var palier_desc: Label = $FenetrePalierSucces/PalierDesc

# Gestion des jauges
@onready var jauges: VBoxContainer = $CanvasLayer/PanneauGauche/VBoxContainer/Jauges
@onready var cadenas_tech: TextureRect = $CanvasLayer/CadenasTech
@onready var cadenas_inge: TextureRect = $CanvasLayer/CadenasInge
@onready var pic_tech: TextureRect = $CanvasLayer/PanneauGauche/VBoxContainer/Jauges/HBoxContainer2/picTech
@onready var pic_inge: TextureRect = $CanvasLayer/PanneauGauche/VBoxContainer/Jauges/HBoxContainer3/picInge
@onready var barre_en_poste_ouvrier : ProgressBar = $CanvasLayer/PanneauGauche/VBoxContainer/Jauges/HBoxContainer/VBoxContainer/BarreEnPosteOuvrier
@onready var barre_chomage_ouvrier : ProgressBar = $CanvasLayer/PanneauGauche/VBoxContainer/Jauges/HBoxContainer/VBoxContainer/BarreChomageOuvrier
@onready var barre_en_poste_tech : ProgressBar = $CanvasLayer/PanneauGauche/VBoxContainer/Jauges/HBoxContainer2/VBoxContainer/BarreEnPosteTech
@onready var barre_chomage_tech : ProgressBar = $CanvasLayer/PanneauGauche/VBoxContainer/Jauges/HBoxContainer2/VBoxContainer/BarreChomageTech
@onready var barre_en_poste_inge : ProgressBar = $CanvasLayer/PanneauGauche/VBoxContainer/Jauges/HBoxContainer3/VBoxContainer/BarreEnPosteInge
@onready var barre_chomage_inge : ProgressBar = $CanvasLayer/PanneauGauche/VBoxContainer/Jauges/HBoxContainer3/VBoxContainer/BarreChomageInge

var tech_unlocked: bool = false
var inge_unlocked: bool = false
var is_game_over: bool = false
var _bar_fill_styles: Dictionary = {}

const MAIN_MENU_SCENE_PATH := "res://Scenes/main_menu.tscn"
const COLOR_AGRI_NORMAL := Color(0.35, 0.78, 0.25, 1.0)
const COLOR_IND_NORMAL := Color(0.92, 0.56, 0.16, 1.0)
const COLOR_RESOURCE_WARNING := Color(0.96, 0.64, 0.14, 1.0)
const COLOR_RESOURCE_CRITICAL := Color(0.92, 0.18, 0.18, 1.0)
const COLOR_RESOURCE_LOCKED := Color(0.45, 0.48, 0.45, 0.7)


## Infos sur les bâtiments : ATTENTION A BIEN LES GARDER DANS LE MEME ORDRE 
## ENTRE BUILDING_BUTTONS ET BUILDING_NAMES
# Liste ordonnée de tous les boutons de bâtiments
@onready var building_buttons: Array[TextureButton] = [
	ferme_btn,
	usine_btn,
	gratte_ciel_btn,
	tour_btn,
	fusee_btn,
	ecole_btn,
	lycee_btn,
	universite_btn
]

# Noms affichés correspondant exactement à l'ordre de building_buttons
# DEPEND DE L'INDEX CORRESPONDANT DANS BUILDING_BUTTONS
var building_names: Array[String] = [
	"Ferme",
	"Usine",
	"Gratte-ciel",
	"Tour",
	"Fusée",
	"École",
	"Lycée",
	"Université"
]

### TUTORIEL
@onready var tutoriel_manager: TutorielManager = $TutorielOverlay

# Descriptions affichés correspondant exactement à l'ordre de building_buttons
# DEPEND DE L'INDEX CORRESPONDANT DANS BUILDING_BUTTONS
var building_descriptions: Array[String] = [
	# Description de la ferme
	"Née avec la révolution néolithique il y a plus de 10 000 ans, l'agriculture a permis aux sociétés de se sédentariser et de créer des surplus alimentaires, premier moteur de la croissance économique. En libérant progressivement une partie de la population du travail des champs, elle a rendu possible l'essor des villes et, bien plus tard, la scolarisation d'un plus grand nombre.",
	
	# Description de l'usine
	"Apparue à la fin du XVIIIe siècle avec la révolution industrielle, l'usine a concentré machines, énergie et main-d'œuvre pour produire en masse à moindre coût. Si le travail des enfants y fut longtemps fréquent, la complexité croissante des machines a peu à peu poussé à instruire davantage les travailleurs, alimentant à la fois la productivité et la montée de l'école.",
	
	# Description du gratte-ciel
	"Émergeant à la fin du XIXe siècle grâce à l'acier, au béton et à l'ascenseur, le gratte-ciel a concentré bureaux, banques et services au cœur des métropoles. Il incarne l'économie tertiaire et urbaine, qui exige des employés mieux formés et stimule la diffusion de l'instruction secondaire et supérieure.",
	
	# Description de la tour (data center)
	"Héritière des grandes infrastructures de communication et de calcul de l'ère numérique, le data center regroupe des milliers de serveurs qui stockent et traitent les données mondiales. Il soutient l'économie numérique, l'IA et les services à distance, tout en reposant sur une main-d'œuvre hautement qualifiée issue de la massification des études.",
	
	# Description de la fusée
	"Issue des avancées scientifiques et industrielles du XXe siècle, la fusée a ouvert l'accès à l'orbite et aux satellites. Ces technologies ont transformé l'économie mondiale (télécommunications, météo, GPS, observation) et illustré la valeur stratégique de la recherche et de l'enseignement scientifique de masse.",
	
	# Description de l'école
	"Longtemps réservée à une minorité, l'école s'est massifiée aux XIXe et XXe siècles avec l'instruction obligatoire. En élevant le niveau général de compétences et d'alphabétisation, elle a soutenu l'innovation, la mobilité sociale et la croissance économique de long terme.",
	
	# Description du lycée
	"Héritier des établissements secondaires réformés aux XIXe et XXe siècles, le lycée a accompagné la massification scolaire en formant des cohortes beaucoup plus larges aux savoirs généraux, techniques et scientifiques. Il prépare une main-d'œuvre qualifiée capable de s'adapter aux mutations économiques et industrielles.",
	
	# Description de l'université
	"Née au Moyen Âge puis largement ouverte au grand public au XXe siècle, l'université réunit enseignement supérieur et recherche. Sa massification a élargi l'accès aux métiers qualifiés, accéléré l'innovation technologique et renforcé la compétitivité des économies modernes."
]
### Musique et Bruitages
@onready var musique: AudioStreamPlayer = $Musique
@onready var placement_building: AudioStreamPlayer = $PlacementBuilding
@onready var destruction_building: AudioStreamPlayer = $DestructionBuilding
@onready var selection_objet: AudioStreamPlayer = $SelectionObjet
@onready var ouverture_menu: AudioStreamPlayer = $OuvertureMenu
@onready var menu_slide: AudioStreamPlayer = $MenuSlide

## Textures
# Boutons pour les extra stats
var text_plus: Texture2D = preload("res://Assets/Boutons/plus_icon.png")
var text_moins: Texture2D = preload("res://Assets/Boutons/close_icon.png")
var text_innovations: AtlasTexture



## Coût de placement d'un bâtiment
var current_building_cost: int = 100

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
var score_money: int = 2000
var score_science: int = 0
# Nombre max de points de science pour atteindre la prochaine innovation
var max_science: int = 100;

## Registre des cases occupées : clé = Vector2i, valeur = Building
var occupied_cells: Dictionary = {}

func _ready() -> void:
	get_tree().paused = false
	is_game_over = false
	if game_over_layer:
		game_over_layer.visible = false

	# Cache l'aperçu au démarrage
	preview_sprite.visible = false
	preview_sprite.z_index = 1
	
	# Connexion des boutons de bâtiment
	if not ferme_btn.pressed.is_connected(_on_ferme_pressed):
		ferme_btn.pressed.connect(_on_ferme_pressed)

	if not usine_btn.pressed.is_connected(_on_usine_pressed):
		usine_btn.pressed.connect(_on_usine_pressed)

	if not gratte_ciel_btn.pressed.is_connected(_on_gratteciel_pressed):
		gratte_ciel_btn.pressed.connect(_on_gratteciel_pressed)

	if not tour_btn.pressed.is_connected(_on_tour_pressed):
		tour_btn.pressed.connect(_on_tour_pressed)

	if not fusee_btn.pressed.is_connected(_on_fusee_pressed):
		fusee_btn.pressed.connect(_on_fusee_pressed)

	if not ecole_btn.pressed.is_connected(_on_ecole_pressed):
		ecole_btn.pressed.connect(_on_ecole_pressed)

	if not lycee_btn.pressed.is_connected(_on_lycee_pressed):
		lycee_btn.pressed.connect(_on_lycee_pressed)

	if not universite_btn.pressed.is_connected(_on_universite_pressed):
		universite_btn.pressed.connect(_on_universite_pressed)
	
	# Connexion du bouton de suppression des bâtiments
	delete_btn.pressed.connect(_on_delete_pressed)
	
	# Initialiser le verrouillage des bâtiments
	update_building_unlocks()
	

	# Initialiser les liens pour ouvrir/fermer la fenetre
	if fenetre_palier_succes:
		fenetre_palier_succes.hide()
		fenetre_palier_succes.close_requested.connect(_on_fermer_palier)
		
	if skip_palier_btn:
		skip_palier_btn.pressed.connect(_on_fermer_palier)
	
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

	# Paramètres
	if slider_musique:
		slider_musique.value = 1.0 # Volume max par défaut
		if not slider_musique.value_changed.is_connected(_on_slider_musique_value_changed):
			slider_musique.value_changed.connect(_on_slider_musique_value_changed)
	
	if slider_sfx:
		slider_sfx.value = 1.0
		if not slider_sfx.value_changed.is_connected(_on_slider_sfx_value_changed):
			slider_sfx.value_changed.connect(_on_slider_sfx_value_changed)

	
	# Affichage du score d'argent possédé
	show_money()
	
	show_science()
	
	# Prépare le bouton pour l'affichage de la fenêtre et cache cette dernière comme elle n'est pas encore appelée
	bouton_innovations.pressed.connect(_on_bouton_innovations_pressed)
	popup.hide()
	
	# Gestion de la texture des innovations : initialisation
	text_innovations = AtlasTexture.new()
	text_innovations.atlas = preload("res://Assets/Ressources/spritesheet_innovations.png")
	text_innovations.region = Rect2(0, 0, 300, 300)
	
	# Affichage initial et connexion de la population
	if not population_manager.population_changed.is_connected(_on_population_changed):
		population_manager.population_changed.connect(_on_population_changed)
	if not population_manager.citizens_graduated.is_connected(_on_citizens_graduated):
		population_manager.citizens_graduated.connect(_on_citizens_graduated)
	show_population()
	update_employment_gauges()

	# Prototype popup au survol des bâtiments pour assigner/former la population
	building_hover_popup = BuildingHoverPopup.new()
	canvas_layer.add_child(building_hover_popup)
	building_hover_popup.setup(population_manager)

	# Initialisation du gestionnaire de ressources (Agricole & Industriel) et Game Over
	if resource_manager:
		resource_manager.setup(buildings_container)
		if not resource_manager.resources_updated.is_connected(_update_resources_hud):
			resource_manager.resources_updated.connect(_update_resources_hud)
		if not resource_manager.game_over_triggered.is_connected(_on_game_over_triggered):
			resource_manager.game_over_triggered.connect(_on_game_over_triggered)
		resource_manager.reset_resources(is_building_unlocked(1))
		_update_resources_hud()

	if restart_game_over_btn and not restart_game_over_btn.pressed.is_connected(_on_restart_game_over_pressed):
		restart_game_over_btn.pressed.connect(_on_restart_game_over_pressed)
	if main_menu_game_over_btn and not main_menu_game_over_btn.pressed.is_connected(_on_main_menu_game_over_pressed):
		main_menu_game_over_btn.pressed.connect(_on_main_menu_game_over_pressed)
	
	# Affichage de la date initiale (1900/01/01) et lancement du Timer
	timer_live.text = world_timer.get_formatted_date()
	world_timer.second_tick.connect(_on_timer_tick)
	
	if bouton_info and tutoriel_manager:
		bouton_info.pressed.connect(tutoriel_manager.demarrer_tutoriel)

	for i in range(building_buttons.size()):
		building_buttons[i].gui_input.connect(_on_building_gui_input.bind(i))

func _process(delta: float) -> void:
	if resource_manager:
		resource_manager.is_paused_external = (tutoriel_manager != null and tutoriel_manager.est_actif())

	if is_game_over:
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
		
	# TESTS
	## DEBUG : Ajouter/Perdre des ressources
	a_add_money()
	z_lose_money()
	s_add_science()
	d_lose_science()

func _process_placement() -> void:
	# 1. Récupérer la position de la souris sur la grille
	var mouse_pos: Vector2 = sol.get_local_mouse_position()
	var cell: Vector2i = sol.local_to_map(mouse_pos)
	
	# 2. Centrer l'aperçu sur la zone occupée par le bâtiment (footprint)
	var bottom_right_cell = cell + current_footprint - Vector2i(1, 1)
	var center_pos = (sol.map_to_local(cell) + sol.map_to_local(bottom_right_cell)) / 2.0
	preview_sprite.position = center_pos
	
	# 3. Vérifier si l'emplacement est valide pour colorer l'aperçu
	if can_place(cell, current_footprint):
		preview_sprite.modulate = Color(0.3, 1.0, 0.3, 0.7) # Vert : constructible
	else:
		preview_sprite.modulate = Color(1.0, 0.25, 0.25, 0.7) # Rouge : impossible
		
	

func _process_deletion() -> void:
	var mouse_pos: Vector2 = sol.get_local_mouse_position()
	var cell: Vector2i = sol.local_to_map(mouse_pos)
	var building: Building = occupied_cells.get(cell, null)
	
	# Met en surbrillance rouge le bâtiment sous le curseur
	if building != current_hovered_building:
		if is_instance_valid(current_hovered_building):
			current_hovered_building.modulate = Color.WHITE
		current_hovered_building = building
		if is_instance_valid(current_hovered_building):
			current_hovered_building.modulate = Color(1.0, 0.35, 0.35, 0.8)

func _process_building_hover(delta: float) -> void:
	if not building_hover_popup:
		return

	if get_tree().paused or (tutoriel_manager and not tutoriel_manager.hover_popup_autorise()) or (info_batiment and info_batiment.visible):
		building_hover_popup.hide_popup()
		return

	var vp: Viewport = get_viewport()
	var vp_size: Vector2 = vp.get_visible_rect().size
	var mouse_screen: Vector2 = vp.get_mouse_position()
	var hovered_ctrl: Control = vp.gui_get_hovered_control()

	if building_hover_popup.visible:
		building_hover_popup.update_screen_position(vp_size)
		var target: Building = building_hover_popup.get_target_building()
		if is_instance_valid(target) and target.is_school() and (target.is_training or target.is_cycle_active or target.is_constructing):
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

func _unhandled_input(event: InputEvent) -> void:
	if is_placing:
		# Clics de souris pour le placement
		if event is InputEventMouseButton and event.pressed:
			if event.button_index == MOUSE_BUTTON_LEFT:
				var mouse_pos: Vector2 = sol.get_local_mouse_position()
				var cell: Vector2i = sol.local_to_map(mouse_pos)
				if can_place(cell, current_footprint):
					place_building(cell, current_footprint)
			elif event.button_index == MOUSE_BUTTON_RIGHT:
				cancel_placement()
		
		# Touche Échap pour annuler
		elif event.is_action_pressed("ui_cancel"):
			cancel_placement()
			
	elif is_deleting:
		# Clics de souris pour la suppression
		if event is InputEventMouseButton and event.pressed:
			if event.button_index == MOUSE_BUTTON_LEFT:
				var mouse_pos: Vector2 = sol.get_local_mouse_position()
				var cell: Vector2i = sol.local_to_map(mouse_pos)
				delete_building_at(cell)
			elif event.button_index == MOUSE_BUTTON_RIGHT:
				cancel_deletion()
		
		# Touche Échap pour annuler
		elif event.is_action_pressed("ui_cancel"):
			cancel_deletion()

## Vérifie si toutes les cases requises sont sur le sol et non occupées


func can_place(top_left: Vector2i, footprint: Vector2i) -> bool:
	# Vérification de l'argent disponible
	if score_money < current_building_cost:
		return false

	for x in range(footprint.x):
		for y in range(footprint.y):
			var check_cell = top_left + Vector2i(x, y)

			# 1. La case doit exister sur le sol
			if sol.get_cell_source_id(check_cell) == -1:
				return false

			var tiledata = sol.get_cell_tile_data(check_cell)
			if tiledata == null or tiledata.get_custom_data("interdit"):
				return false

			if decoration and decoration.get_cell_source_id(check_cell) != -1:
				var tiledata_route = decoration.get_cell_tile_data(check_cell)
				if tiledata_route and tiledata_route.get_custom_data("interdit"):
					return false

			# 2. La case ne doit pas être déjà occupée
			if occupied_cells.has(check_cell):
				return false

			# 3. La case doit être à l'intérieur de l'île
			var cell_position = sol.map_to_local(check_cell)
			var world_position = sol.to_global(cell_position)

			if not island_zone.is_point_inside(world_position):
				return false

	# 4. Vérifier les collisions avec les arbres et les rochers
	var first_cell = sol.to_global(sol.map_to_local(top_left))
	var last_cell = top_left + footprint - Vector2i.ONE
	var last_cell_pos = sol.to_global(sol.map_to_local(last_cell))

	var building_rect = Rect2(
		first_cell - Vector2(16, 16),
		last_cell_pos - first_cell + Vector2(32, 32)
	)

	if overlaps_blocking_zone(building_rect):
		return false

	return true


func overlaps_blocking_zone(world_rect: Rect2) -> bool:
	var zones = zone_bloquees.get_children()

	for zone in zones:
		if zone is CollisionPolygon2D:
			var polygon = zone.polygon
			var global_transform = zone.global_transform

			# Transformer les points du polygone en coordonnées globales
			var points = PackedVector2Array()

			for point in polygon:
				points.append(global_transform * point)

			# Vérifier si le rectangle du bâtiment touche le polygone
			var corners = [
				world_rect.position,
				world_rect.position + Vector2(world_rect.size.x, 0),
				world_rect.position + Vector2(0, world_rect.size.y),
				world_rect.position + world_rect.size
			]

			# Un coin du bâtiment dans la zone
			for corner in corners:
				if Geometry2D.is_point_in_polygon(corner, points):
					return true

			# Un sommet de la zone dans le bâtiment
			for point in points:
				if world_rect.has_point(point):
					return true

			# Vérifier les intersections entre les côtés
			var rect_points = PackedVector2Array([
				corners[0], corners[1],
				corners[3], corners[2]
			])

			for i in range(points.size()):
				var a = points[i]
				var b = points[(i + 1) % points.size()]

				for j in range(rect_points.size()):
					var c = rect_points[j]
					var d = rect_points[(j + 1) % rect_points.size()]

					if Geometry2D.segment_intersects_segment(a, b, c, d) != null:
						return true

	return false


## Démarre le mode placement en copiant automatiquement le visuel et la taille de la scène
func start_placement(scene: PackedScene) -> void:
	if scene == null:
		push_error("ERREUR : scene est null dans start_placement()")
		return
	if building_hover_popup:
		building_hover_popup.hide_popup()
	cancel_deletion()
	current_scene_to_place = scene
	is_placing = true
	
	# Récupération automatique du sprite et du footprint depuis la scène du bâtiment
	var temp_bld = scene.instantiate() as Building
	if temp_bld:
		current_footprint = temp_bld.footprint
		current_building_cost = temp_bld.building_cost # Récupère le coût depuis le bâtiment
		var bld_sprite = temp_bld.get_node_or_null("Sprite2D")
		if bld_sprite:
			preview_sprite.texture = bld_sprite.texture
			preview_sprite.region_enabled = bld_sprite.region_enabled
			preview_sprite.region_rect = bld_sprite.region_rect
			preview_sprite.scale = bld_sprite.scale
		temp_bld.queue_free()
	
	preview_sprite.visible = true

## Pose définitivement le bâtiment dans le monde
func place_building(top_left: Vector2i, footprint: Vector2i) -> void:
	if not current_scene_to_place:
		return
		
	# Déduire l'argent et mettre à jour l'affichage
	lose_money(current_building_cost)
	show_money()
		
	var building: Building = current_scene_to_place.instantiate() as Building
	buildings_container.add_child(building)
	
	# Lance le SFX de placement
	if placement_building and placement_building.stream:
		placement_building.play()
	
	# Positionnement au centre des cases
	var bottom_right_cell = top_left + footprint - Vector2i(1, 1)
	var center_pos = (sol.map_to_local(top_left) + sol.map_to_local(bottom_right_cell)) / 2.0
	building.position = center_pos
	
	# Enregistrement des cases occupées
	var cells: Array[Vector2i] = []
	for x in range(footprint.x):
		for y in range(footprint.y):
			var c = top_left + Vector2i(x, y)
			occupied_cells[c] = building
			cells.append(c)
			
	building.setup(cells)
	if building.is_school() and not building.school_relaunch_requested.is_connected(_on_school_relaunch_requested):
		building.school_relaunch_requested.connect(_on_school_relaunch_requested)
	if population_manager:
		population_manager.register_building(building)
	_update_resources_hud()
	
	# Si Shift n'est pas enfoncé, on quitte le mode placement
	if not Input.is_key_pressed(KEY_SHIFT):
		cancel_placement()
		
	## Gestion du tutoriel
	if tutoriel_manager:
		tutoriel_manager.notifier_batiment_place()

## Annule le mode placement
func cancel_placement() -> void:
	# Eviter l'annulation de placement durant le tuto
	if tutoriel_manager and tutoriel_manager.placement_force_en_cours():
		return
		
	is_placing = false
	current_scene_to_place = null
	preview_sprite.visible = false

## Active le mode suppression
func start_deletion() -> void:
	if building_hover_popup:
		building_hover_popup.hide_popup()
	cancel_placement()
	is_deleting = true
	delete_btn.modulate = Color(1.0, 0.4, 0.4) # Indication visuelle que le mode suppression est activé

## Désactive le mode suppression
func cancel_deletion() -> void:
	is_deleting = false
	delete_btn.modulate = Color.WHITE
	if is_instance_valid(current_hovered_building):
		current_hovered_building.modulate = Color.WHITE
	current_hovered_building = null

## Supprime le bâtiment présent à la case donnée
func delete_building_at(cell: Vector2i) -> void:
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
		
	# Libération de toutes les cases occupées par le bâtiment
	for cell in building.occupied_cells:
		occupied_cells.erase(cell)
		
	# Sécurité supplémentaire au cas où des cases feraient encore référence à ce bâtiment
	for cell in occupied_cells.keys():
		if occupied_cells[cell] == building:
			occupied_cells.erase(cell)
		
	# Libère la population rattachée avant de supprimer le bâtiment
	if population_manager:
		population_manager.release_building(building)

	# Lance le SFX de destruction	
	if destruction_building and destruction_building.stream:
		destruction_building.play()
			
	building.queue_free()
	_update_resources_hud()

func _on_delete_pressed() -> void:
	if is_deleting:
		cancel_deletion()
	else:
		start_deletion()
		
### Placement des bâtiments
## Par exemple, clic sur le bouton de la ferme dans l'interface
func _on_ferme_pressed() -> void:
	var resource = ResourceLoader.load(FARM_SCENE_PATH)
	var scene := resource as PackedScene
	# Lance le SFX de placement
	if selection_objet and selection_objet.stream:
		selection_objet.play()
	#start_placement(farm_scene)
	start_placement(scene)
	# Gestion du tutoriel : placement obligatoire d'une ferme
	if tutoriel_manager:
		tutoriel_manager.notifier_bouton_batiment_clique(ferme_btn)	
		
func _on_usine_pressed() -> void:
	# Lance le SFX de placement
	if selection_objet and selection_objet.stream:
		selection_objet.play()
	start_placement(usine_scene)

func _on_gratteciel_pressed() -> void:
	# Lance le SFX de placement
	if selection_objet and selection_objet.stream:
		selection_objet.play()
	start_placement(bureaux_scene)

func _on_tour_pressed() -> void:
	# Lance le SFX de placement
	if selection_objet and selection_objet.stream:
		selection_objet.play()
	start_placement(datacenter_scene)

func _on_fusee_pressed() -> void:
	# Lance le SFX de placement
	if selection_objet and selection_objet.stream:
		selection_objet.play()
	start_placement(fusee_scene)

func _on_ecole_pressed() -> void:
	# Lance le SFX de placement
	if selection_objet and selection_objet.stream:
		selection_objet.play()
	start_placement(ecole_scene)
	# Gestion du tutoriel : placement d'une école de niveau 1
	if tutoriel_manager:
		tutoriel_manager.notifier_bouton_batiment_clique(ecole_btn)

func _on_lycee_pressed() -> void:
	# Lance le SFX de placement
	if selection_objet and selection_objet.stream:
		selection_objet.play()
	start_placement(lycee_scene)

func _on_universite_pressed() -> void:
	# Lance le SFX de placement
	if selection_objet and selection_objet.stream:
		selection_objet.play()
	start_placement(universite_scene)


### Gestion/Affichage de l'argent gagné
# Affichage du score
func show_money():
	money.text = str(score_money) + " €"
	
# Ajout d'une somme 'score' choisi par le jeu d'argent
func add_money(score):
	score_money += score
	
func lose_money(score):
	# Empêcher d'entrer en dette (pour l'instant)
	if score_money <= 0:
		score_money = 0
	else:
		score_money -= score

### Gestion/Affichage des points de science gagnés
func show_science():
	progress_bar_science.max_value = max_science
	progress_bar_science.value = score_science
	science.text = "%d / %d" % [score_science, max_science]
	
func add_science(score):
	score_science += score
	var derniers_debloques: Array[int] = []

	while score_science >= max_science and palier_science < PALIER_MAX:
		score_science -= max_science
		palier_science += 1

		var nouveaux := _get_batiments_du_palier(palier_science)
		for idx in nouveaux:
			if not derniers_debloques.has(idx):
				derniers_debloques.append(idx)

		update_building_unlocks()

	if palier_science >= PALIER_MAX and score_science > max_science:
		score_science = max_science

	if not derniers_debloques.is_empty():
		ouvrir_fenetre_palier(derniers_debloques)

func _get_batiments_du_palier(palier: int) -> Array[int]:
	match palier:
		0:
			return [0, 5] # Ferme + École (débloqués dès le départ)
		1:
			return [1]    # Usine
		2:
			return [2, 6] # Gratte-ciel + Lycée
		3:
			return [3, 7] # Tour + Université
		4:
			return [4]    # Fusée
		_:
			return []

func is_building_unlocked(index: int) -> bool:
	for p in range(0, palier_science + 1):
		if _get_batiments_du_palier(p).has(index):
			return true
	return false

func _get_total_unlocked_count() -> int:
	var count := 0
	for i in range(building_buttons.size()):
		if is_building_unlocked(i):
			count += 1
	return count

func ouvrir_fenetre_palier(indices_debloques: Array[int]):
	# Annule tout mode placement/suppression en cours avant la pause
	cancel_placement()
	cancel_deletion()
	if building_hover_popup:
		building_hover_popup.hide_popup()

	var noms: Array[String] = []
	var descriptions: Array[String] = []

	for idx in indices_debloques:
		if idx >= 0 and idx < building_names.size():
			noms.append(building_names[idx])
		elif idx >= 0 and idx < building_buttons.size() and is_instance_valid(building_buttons[idx]):
			noms.append(building_buttons[idx].name)

		if idx >= 0 and idx < building_descriptions.size():
			descriptions.append(building_descriptions[idx])

	var texte_noms := ""
	if noms.size() == 1:
		texte_noms = noms[0]
	elif noms.size() > 1:
		texte_noms = "%s et %s" % [", ".join(noms.slice(0, noms.size() - 1)), noms[-1]]

	# Mise à jour du texte
	if palier_debloque:
		palier_debloque.text = "Vous avez débloqué :\n%s\n%d / %d" % [
			texte_noms,
			_get_total_unlocked_count(),
			building_buttons.size()
		]
		palier_desc.text = "\n\n".join(descriptions)
	else:
		palier_debloque.text = ""
		palier_desc.text = ""

	# Pause l'arbre : tout ce qui est lié aux noeuds
	get_tree().paused = true
	# Enfin, affiche la fenêtre
	if fenetre_palier_succes:
		_popup_window_clamped(fenetre_palier_succes)

func _on_fermer_palier():
	if fenetre_palier_succes:
		fenetre_palier_succes.hide()
	get_tree().paused = false

## Active ou désactive l'interactivité et l'affichage des boutons selon la progression
func update_building_unlocks() -> void:
	for i in range(building_buttons.size()):
		var btn = building_buttons[i]
		var unlocked = is_building_unlocked(i)

		btn.disabled = not unlocked

		# Désactive complètement les interactions souris si verrouillé
		if unlocked:
			btn.mouse_filter = Control.MOUSE_FILTER_STOP
		else:
			btn.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# L'index 1 correspond à l'Usine : son déblocage active la ressource industrielle
	if is_building_unlocked(1) and resource_manager and not resource_manager.industrial_unlocked:
		resource_manager.unlock_industrial()

func lose_science(score):
	# Empêcher d'entrer en dette (pour l'instant)
	if score_science <= 0:
		score_science = 0
	else:
		score_science -= score

### Gestion/Affichage de la population
func _on_population_changed(_total: int) -> void:
	show_population()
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
	if not is_instance_valid(school) or graduated_count <= 0:
		return
	if tutoriel_manager and tutoriel_manager.est_actif():
		return
	var science_gain: int = school.science_production * graduated_count
	if science_gain > 0:
		add_science(science_gain)
		show_science()

func show_population() -> void:
	if population_label:
		population_label.text = "%d" % population_manager.get_total_population()

func update_employment_gauges() -> void:
	if not population_manager:
		return

	if not tech_unlocked and population_manager.get_count_by_education(Citizen.EducationLevel.TECHNICIEN) > 0:
		deverouiller_tech()
	if not inge_unlocked and population_manager.get_count_by_education(Citizen.EducationLevel.INGENIEUR) > 0:
		deverouiller_inge()

	_update_gauge_pair(Citizen.EducationLevel.OUVRIER, "Ouvriers", barre_en_poste_ouvrier, barre_chomage_ouvrier)
	_update_gauge_pair(Citizen.EducationLevel.TECHNICIEN, "Techniciens", barre_en_poste_tech, barre_chomage_tech)
	_update_gauge_pair(Citizen.EducationLevel.INGENIEUR, "Ingénieurs", barre_en_poste_inge, barre_chomage_inge)

func _update_gauge_pair(
	level: Citizen.EducationLevel,
	label_metier: String,
	bar_en_poste: ProgressBar,
	bar_chomage: ProgressBar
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

## Gestion du WorldTimer

func _on_timer_tick(formatted_time: String) -> void:
	# 1. Met à jour l'affichage du timer reçu du script séparé
	timer_live.text = formatted_time

	# Met en pause la progression de la jauge de science pendant le tutoriel
	if tutoriel_manager and tutoriel_manager.est_actif():
		return

	# 2. Calcule l'argent généré par les bâtiments de production selon le nombre de travailleurs assignés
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
		show_money()


## Boutons d'affichage
# Fermeture de la fenêtre des routes des innovations quand on clique sur la croix
func _on_innovations_zoom_close_requested():
	popup.hide()
	bouton_innovations.texture_normal = text_innovations

# Afficher/Cacher la route des innovations en appuyant sur le bouton	
func _on_bouton_innovations_pressed():
	if popup.visible:
		popup.hide()
		bouton_innovations.texture_normal = text_innovations
	else:
		_popup_window_clamped(popup)
		bouton_innovations.texture_normal = text_moins
	
	
# à modifier pour mon panneau lateral
func _on_extra_stats_toggle_pressed() -> void:
	if menu_slide and menu_slide.stream:
		menu_slide.play()
	if panneau_gauche.visible:
		panneau_gauche.hide()
		extra_stats_toggle_btn.texture_normal = text_plus
		panel_argent.position = Vector2(300,2); 
		panel_science.position = Vector2(2,2); 
		bouton_home.visible = false;
		bouton_info.visible = false;
		cadenas_tech.visible = false;
		cadenas_inge.visible = false;
		
	else:
		panneau_gauche.show()
		extra_stats_toggle_btn.texture_normal = text_moins
		panel_argent.position = position_argent; 
		panel_science.position = position_science; 
		bouton_home.visible = true;
		bouton_info.visible = true;
		cadenas_tech.visible = not tech_unlocked;
		cadenas_inge.visible = not inge_unlocked;
	
## Home Menu
func _on_home_btn_pressed() -> void:
	if is_game_over:
		return
	# Lance le SFX
	if ouverture_menu and ouverture_menu.stream:
		ouverture_menu.play()
	if fenetre_home.visible:
		_fermer_fenetre_home()
	else:
		_ouvrir_fenetre_home()
		
func _on_fenetre_home_close_requested() -> void:
	_fermer_fenetre_home()
	
func _on_fenetre_param_close_requested() -> void:
	fenetre_param.hide()
	_retour_menu_principal(fenetre_param) # réaffiche le menu principal
	
func _on_fenetre_credit_close_requested() -> void:
	fenetre_credit.hide()
	_retour_menu_principal(fenetre_credit) # réaffiche le menu principal

func _on_fenetre_exit_canceled() -> void:
	_retour_menu_principal(fenetre_exit) # réaffiche le menu principal

func _on_fenetre_restart_canceled() -> void:
	_retour_menu_principal(fenetre_restart) # réaffiche le menu principal

func _on_fenetre_restart_confirmed() -> void:
	_restart_game()

# Bouton Exit du Menu
func _on_exit_btn_pressed() -> void:
	# Ouvre la fenêtre de confirmation pour quitter le jeu
	fenetre_home.hide()
	_popup_window_clamped(fenetre_exit)
	
# Si on confirme...
func _on_fenetre_exit_confirmed():
	get_tree().quit()
	
# Bouton X du Menu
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


## Ferme une sous-fenêtre du menu et réaffiche le menu principal
func _retour_menu_principal(sous_fenetre: Node = null) -> void:
	# si la sous-fenetre est là, on la ferme
	if sous_fenetre and sous_fenetre.has_method("hide"):
		sous_fenetre.hide()
	# sinon on l'affiche
	_ouvrir_fenetre_home()

## Ouvre le menu principal et met le jeu en pause
func _ouvrir_fenetre_home() -> void:
	cancel_placement()
	cancel_deletion()
	get_tree().paused = true
	if fenetre_home:
		_popup_window_clamped(fenetre_home)

## Ferme le menu principal et relance le jeu (sauf si une autre fenêtre de pause est ouverte)
func _fermer_fenetre_home() -> void:
	if fenetre_home:
		fenetre_home.hide()
	# Sécurité : ne relance le jeu que si aucune autre fenêtre bloquante n'est ouverte
	var palier_ouvert: bool = fenetre_palier_succes != null and fenetre_palier_succes.visible
	if not palier_ouvert and not is_game_over:
		get_tree().paused = false


	
func _on_btn_inno_pressed() -> void:
	_popup_window_clamped(fenetre_inno)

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
	if get_tree().paused or is_placing or is_deleting or (tutoriel_manager and tutoriel_manager.est_actif()):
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
	
	

## DEBUG TOOLS
# Augmente l'argent gagné de 1 en appuyant sur la touche espace et l'affiche
# TESTS
func a_add_money():
	if Input.is_key_pressed(KEY_A):
		add_money(200)
		show_money()
		
func z_lose_money():
	if Input.is_key_pressed(KEY_Z):
		lose_money(200)
		show_money()
		
func s_add_science():
	if Input.is_key_pressed(KEY_S):
		add_science(1)
		show_science()
		
func d_lose_science():
	if Input.is_key_pressed(KEY_D):
		lose_science(1)
		show_science()
		
func deverouiller_tech():
	tech_unlocked = true
	cadenas_tech.visible = false
	pic_tech.modulate = Color.WHITE
	
func deverouiller_inge():
	inge_unlocked = true
	cadenas_inge.visible = false
	pic_inge.modulate = Color.WHITE
	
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

func afficher_info(index: int):
	# Ne rien afficher si le bâtiment est verrouillé
	if not is_building_unlocked(index):
		return

	info_batiment.texture = images_infos[index]
	if index>4:
		label_capacite.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	else:
		label_capacite.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info_batiment.visible = true
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	var popup_size: Vector2 = info_batiment.size
	var max_x: float = maxf(vp_size.x - popup_size.x - 8.0, 8.0)
	var max_y: float = maxf(vp_size.y - popup_size.y - 8.0, 8.0)
	info_batiment.position = Vector2(
		clampf(519.0 + 68.0 * float(index), 8.0, max_x),
		clampf(info_batiment.position.y, 8.0, max_y)
	)

func cacher_info():
	info_batiment.visible = false
	
func _on_building_gui_input(event: InputEvent, index: int):
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			if info_batiment.visible and info_batiment.texture == images_infos[index]:
				cacher_info()
			else:
				afficher_info(index)

## =============================================================================
## GESTION DES RESSOURCES (AGRICOLE & INDUSTRIEL) & GAME OVER
## =============================================================================

func _update_resources_hud() -> void:
	if not resource_manager:
		return

	_update_single_resource_gauge(
		resource_manager.get_resource_snapshot(Building.ProducedResourceType.AGRICULTURAL),
		panel_agricole,
		"Agricole",
		agricole_label,
		agricole_bar,
		agricole_status_label,
		COLOR_AGRI_NORMAL,
		icon_agricole,
		null,
		""
	)
	_update_single_resource_gauge(
		resource_manager.get_resource_snapshot(Building.ProducedResourceType.INDUSTRIAL),
		panel_industriel,
		"Industriel",
		industriel_label,
		industriel_bar,
		industriel_status_label,
		COLOR_IND_NORMAL,
		icon_industriel,
		lock_industriel,
		"Débloquer l'Usine"
	)

func _update_single_resource_gauge(
	snapshot: Dictionary,
	panel: PanelContainer,
	title: String,
	label: Label,
	bar: ProgressBar,
	status_label: Label,
	normal_color: Color,
	icon: TextureRect,
	lock_icon: TextureRect,
	locked_hint: String
) -> void:
	if not panel or not label or not bar or not status_label:
		return

	var unlocked: bool = bool(snapshot.get("unlocked", false))
	if not unlocked:
		label.text = "%s : Verrouillé" % title
		bar.min_value = 0.0
		bar.max_value = 100.0
		bar.value = 0.0
		_set_bar_fill_color(bar, COLOR_RESOURCE_LOCKED)
		status_label.text = locked_hint
		status_label.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85, 0.9))
		panel.modulate = Color(0.78, 0.78, 0.8, 0.9)
		if icon:
			icon.modulate = Color(0.4, 0.4, 0.4, 0.85)
		if lock_icon:
			lock_icon.visible = true
		panel.tooltip_text = "%s : verrouillé jusqu'au déblocage de l'Usine." % title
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

	label.text = "%s : %d / %d" % [title, roundi(amount), roundi(max_val)]
	bar.min_value = 0.0
	bar.max_value = max_val
	bar.value = amount

	if not consumption_active:
		_set_bar_fill_color(bar, normal_color)
		status_label.text = "En attente de production"
		status_label.add_theme_color_override("font_color", Color(0.85, 0.94, 0.85, 0.9))
		panel.modulate = Color.WHITE
	elif in_shortage:
		var pulse: float = 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.012)
		_set_bar_fill_color(bar, COLOR_RESOURCE_CRITICAL)
		status_label.text = "PÉNURIE ! %.1fs" % grace_rem
		status_label.add_theme_color_override("font_color", Color(1.0, 0.34, 0.28, 1.0))
		panel.modulate = Color(1.0, 0.65 + 0.35 * pulse, 0.65 + 0.35 * pulse, 1.0)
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

func _set_bar_fill_color(bar: ProgressBar, fill_color: Color) -> void:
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
	if is_game_over:
		return
	is_game_over = true

	cancel_placement()
	cancel_deletion()
	cacher_info()
	if building_hover_popup:
		building_hover_popup.hide_popup()

	for w: Node in [fenetre_home, fenetre_param, fenetre_credit, fenetre_exit, fenetre_restart, fenetre_palier_succes, popup]:
		if is_instance_valid(w) and w.has_method("hide"):
			w.hide()

	if game_over_reason_label:
		game_over_reason_label.text = reason
	if game_over_stats_label and world_timer:
		game_over_stats_label.text = "Date atteinte : %s | Palier : %d / %d (%d/%d bâtiments)" % [
			world_timer.get_formatted_date(),
			palier_science,
			PALIER_MAX,
			_get_total_unlocked_count(),
			building_buttons.size()
		]
	if game_over_layer:
		game_over_layer.visible = true

	get_tree().paused = true

func _on_restart_game_over_pressed() -> void:
	_restart_game()

func _on_main_menu_game_over_pressed() -> void:
	get_tree().paused = false
	var err: Error = get_tree().change_scene_to_file(MAIN_MENU_SCENE_PATH)
	if err != OK:
		push_error("Impossible de charger le menu principal : %s (erreur %d)" % [MAIN_MENU_SCENE_PATH, err])

func _restart_game() -> void:
	get_tree().paused = false
	var err: Error = get_tree().reload_current_scene()
	if err != OK:
		push_error("Impossible de recharger la scène courante (erreur %d)" % err)
