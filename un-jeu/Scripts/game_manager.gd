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
@onready var labo_btn: TextureButton = $"CanvasLayer/BarreBatiment/HBoxContainer/Labo"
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

## Timer
# Label du timer qui affiche le temps à chaque fois
@onready var timer_live: Label = $CanvasLayer/PanneauTimer/HBoxContainer/BoxTimer/TimerLive
# WorldTimer
@onready var world_timer: GameTimer = $WorldTimer

## Autres
# Route des innovations
@onready var popup = $CanvasLayer/PopupRouteInnovation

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
@export var labo_scene: PackedScene = preload("res://Scenes/labo.tscn")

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
const PALIER_MAX: int = 5

#Fenêtre Crédits
@onready var fenetre_credit: Window = $FenetreCredit

#Fenêtre Paramètres
@onready var fenetre_param: Window = $FenetreParam

# Fenetre Palier et bouton de fermeture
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
var etape_popup: int = 0

@export var images_batiments: Array[Texture2D]
@export var images_innovations: Array[Texture2D]

# Gestion des jauges
@onready var jauges: VBoxContainer = $CanvasLayer/PanneauGauche/VBoxContainer/Jauges
@onready var cadenas_tech: TextureRect = $CanvasLayer/CadenasTech
@onready var cadenas_inge: TextureRect = $CanvasLayer/CadenasInge
@onready var pic_tech: TextureRect = $CanvasLayer/PanneauGauche/VBoxContainer/Jauges/HBoxContainer2/picTech
@onready var pic_inge: TextureRect = $CanvasLayer/PanneauGauche/VBoxContainer/Jauges/HBoxContainer3/picInge
@onready var lbl_nonQualif: Label = $CanvasLayer/PanneauGauche/VBoxContainer/Jauges/HBoxContainer4/VBoxContainer/BarreChomageOuvrier/lblNonQualif
@onready var lbl_ouvrier_chomage: Label = $CanvasLayer/PanneauGauche/VBoxContainer/Jauges/HBoxContainer/VBoxContainer/BarreChomageOuvrier/lblOuvrierChomage
@onready var lbl_ouvrier_poste: Label = $CanvasLayer/PanneauGauche/VBoxContainer/Jauges/HBoxContainer/VBoxContainer/BarreEnPosteOuvrier/lblOuvrierPoste
@onready var lbl_tech_chomage: Label = $CanvasLayer/PanneauGauche/VBoxContainer/Jauges/HBoxContainer2/VBoxContainer/BarreChomageTech/lblTechChomage
@onready var lbl_tech_poste: Label = $CanvasLayer/PanneauGauche/VBoxContainer/Jauges/HBoxContainer2/VBoxContainer/BarreEnPosteTech/lblTechPoste
@onready var lbl_inge_chomage: Label = $CanvasLayer/PanneauGauche/VBoxContainer/Jauges/HBoxContainer3/VBoxContainer/BarreChomageInge/lblIngeChomage
@onready var lbl_inge_poste: Label = $CanvasLayer/PanneauGauche/VBoxContainer/Jauges/HBoxContainer3/VBoxContainer/BarreEnPosteInge/lblIngePoste
@onready var barre_en_poste_ouvrier : ProgressBar = $CanvasLayer/PanneauGauche/VBoxContainer/Jauges/HBoxContainer/VBoxContainer/BarreEnPosteOuvrier
@onready var barre_chomage_ouvrier : ProgressBar = $CanvasLayer/PanneauGauche/VBoxContainer/Jauges/HBoxContainer/VBoxContainer/BarreChomageOuvrier
@onready var barre_en_poste_tech : ProgressBar = $CanvasLayer/PanneauGauche/VBoxContainer/Jauges/HBoxContainer2/VBoxContainer/BarreEnPosteTech
@onready var barre_chomage_tech : ProgressBar = $CanvasLayer/PanneauGauche/VBoxContainer/Jauges/HBoxContainer2/VBoxContainer/BarreChomageTech
@onready var barre_en_poste_inge : ProgressBar = $CanvasLayer/PanneauGauche/VBoxContainer/Jauges/HBoxContainer3/VBoxContainer/BarreEnPosteInge
@onready var barre_chomage_inge : ProgressBar = $CanvasLayer/PanneauGauche/VBoxContainer/Jauges/HBoxContainer3/VBoxContainer/BarreChomageInge

var tech_unlocked: bool = false
var inge_unlocked: bool = false


## Infos sur les bâtiments : ATTENTION A BIEN LES GARDER DANS LE MEME ORDRE 
## ENTRE BUILDING_BUTTONS ET BUILDING_NAMES
# Liste ordonnée de tous les boutons de bâtiments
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

# Noms affichés correspondant exactement à l'ordre de building_buttons
# DEPEND DE L'INDEX CORRESPONDANT DANS BUILDING_BUTTONS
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

# Descriptions affichés correspondant exactement à l'ordre de building_buttons
# DEPEND DE L'INDEX CORRESPONDANT DANS BUILDING_BUTTONS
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
	"Envoyer des machines dans l'espace permet d'explorer, communiquer et observer sans envoyer des armées d'humains là-haut. Mais construire tout ça demande des scientifiques, des ingénieurs et des techniciens. Pour toucher les étoiles, il va falloir retourner à l'école !"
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
var max_science: int = 10;

## Registre des cases occupées : clé = Vector2i, valeur = Building
var occupied_cells: Dictionary = {}

func _ready() -> void:
	# Cache l'aperçu au démarrage
	preview_sprite.visible = false
	preview_sprite.z_index = 1
	
	bouton_innovations.texture_normal = images_innovations[palier_science]
	
	
	# Connexion des boutons de bâtiment
	if not ferme_btn.pressed.is_connected(_on_ferme_pressed):
		ferme_btn.pressed.connect(_on_ferme_pressed)

	if not usine_btn.pressed.is_connected(_on_usine_pressed):
		usine_btn.pressed.connect(_on_usine_pressed)

	if not gratte_ciel_btn.pressed.is_connected(_on_gratteciel_pressed):
		gratte_ciel_btn.pressed.connect(_on_gratteciel_pressed)
		
	if not labo_btn.pressed.is_connected(_on_labo_pressed):
		labo_btn.pressed.connect(_on_labo_pressed)
	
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
	
	bouton_innovations.pressed.connect(_on_bouton_innovations_pressed)
	popup.hide()
	
	# Initialiser le verrouillage des bâtiments
	update_building_unlocks()
	

	# Initialiser les liens pour ouvrir/fermer la fenetre
	fenetre_niveau.hide()
	fond_nouveaux_batiments.hide()
	fond_nouvelle_ressource.hide()

	next_button.pressed.connect(_on_next_niveau)
	next_button_batiments.pressed.connect(_on_next_niveau)
	next_button_ressource.pressed.connect(_on_next_niveau)

	next_button.process_mode = Node.PROCESS_MODE_ALWAYS
	next_button_batiments.process_mode = Node.PROCESS_MODE_ALWAYS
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

	# Paramètres
	if slider_musique:
		slider_musique.value = 1.0 # Volume max par défaut
		slider_musique.value_changed.connect(_on_slider_musique_value_changed)
	
	if slider_sfx:
		slider_sfx.value = 1.0
		slider_sfx.value_changed.connect(_on_slider_sfx_value_changed)

	
	# Affichage du score d'argent possédé
	show_money()
	
	show_science()
	actualiser_images_innovations()
	actualiser_fleches_innovations()
	
	# Prépare le bouton pour l'affichage de la fenêtre et cache cette dernière comme elle n'est pas encore appelée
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
	
	# Affichage de la date initiale (1900/01/01) et lancement du Timer
	#timer_live.text = world_timer.get_formatted_date()
	#world_timer.second_tick.connect(_on_timer_tick)
	
	if bouton_info and tutoriel_manager:
		bouton_info.pressed.connect(tutoriel_manager.demarrer_tutoriel)

	for i in range(building_buttons.size()):
		building_buttons[i].gui_input.connect(_on_building_gui_input.bind(i))

func _process(delta: float) -> void:
	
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

	if get_tree().paused or (tutoriel_manager and tutoriel_manager.visible) or (info_batiment and info_batiment.visible):
		building_hover_popup.hide_popup()
		return

	var vp: Viewport = get_viewport()
	var vp_size: Vector2 = vp.get_visible_rect().size
	var mouse_screen: Vector2 = vp.get_mouse_position()
	var hovered_ctrl: Control = vp.gui_get_hovered_control()

	if building_hover_popup.visible:
		building_hover_popup.update_screen_position(vp_size)
		var target: Building = building_hover_popup.get_target_building()
		if is_instance_valid(target) and target.is_school() and target.is_training:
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
	
func _on_labo_pressed() -> void:
	# Lance le SFX de placement
	if selection_objet and selection_objet.stream:
		selection_objet.play()
	start_placement(labo_scene)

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
		
	actualiser_images_innovations()
	actualiser_bouton_innovations()
	
	if palier_science >= PALIER_MAX and score_science > max_science:
		score_science = max_science

	if not derniers_debloques.is_empty():
		ouvrir_fenetre_palier(derniers_debloques)
		
	actualiser_fleches_innovations()

func _get_batiments_du_palier(palier: int) -> Array[int]:
	match palier:
		0:
			return [0, 6] # Ferme (0) + École (6)
		1:
			return [1]    # Usine (1)
		2:
			return [2, 7] # Gratte-ciel (2) + Lycée (7)
		3:
			return [3] # Labo (3) 
		4:
			return [4, 8]    # + Tour (4) + Université (8)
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

var indices_niveaux_debloques: Array[int] = []
var index_niveau_actuel: int = 0


func ouvrir_fenetre_palier(indices_debloques: Array[int]) -> void:
	building_hover_popup.hide_popup()
	popup.hide()
	indices_niveaux_debloques = indices_debloques
	index_niveau_actuel = 0
	afficher_description = false
	etape_popup = 0
	
	fond_nouveaux_batiments.hide()
	fond_nouvelle_ressource.hide()
	pic_nouv_bat1.hide()
	pic_nouv_bat2.hide()
	
	afficher_niveau_actuel()
	get_tree().paused = true
	fenetre_niveau.show()


func _on_next_niveau() -> void:
	update_employment_gauges()
	if etape_popup == 0:
		
		# Étape 1 : afficher la description
		etape_popup = 1
		afficher_description = true
		afficher_niveau_actuel()
	elif etape_popup == 1:
		# Étape 2 : afficher les nouveaux bâtiments
		etape_popup = 2
		fenetre_niveau.hide()
		afficher_nouveaux_batiments()
		fond_nouveaux_batiments.show()

	elif etape_popup == 2:
		fond_nouveaux_batiments.hide()
		if palier_science == 2:
			# Étape 3 : afficher la pop-up Nouvelle Ressource (École plus dure -> Techniciens)
			etape_popup = 3
			afficher_deblocage("L'", "école plus dure", "vous\npermet de former des", "techniciens")
		else:
			get_tree().paused = false

	elif etape_popup == 3:
		# Étape 4 : fermer la pop-up Nouvelle Ressource et reprendre le jeu
		fond_nouvelle_ressource.hide()
		get_tree().paused = false

	

func afficher_niveau_actuel() -> void:
	var indice: int = indices_niveaux_debloques[index_niveau_actuel]

	if not afficher_description:
		texte_niveau.text = "Vous avez débloqué : " + noms_innovations[palier_science] + " !"
		image_niveau.texture = images_innovations[palier_science]
		texte_niveau.show()
		lbl_description.hide()
		image_niveau.show()
	else:
		lbl_description.text = innovations_descriptions[palier_science]
		lbl_description.show()
		texte_niveau.hide()
		image_niveau.hide()


func afficher_nouveaux_batiments() -> void:
	if indices_niveaux_debloques.is_empty():
		return
		
	var indice1: int = indices_niveaux_debloques[0]
	pic_nouv_bat1.texture = images_batiments[indice1]
	pic_nouv_bat1.show()
	
	if indices_niveaux_debloques.size() >= 2:
		var indice2: int = indices_niveaux_debloques[1]
		pic_nouv_bat2.texture = images_batiments[indice2]
		pic_nouv_bat2.show()
	else:
		pic_nouv_bat2.hide()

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

	if not tech_unlocked and palier_science >= 2:
		deverouiller_tech()
	if not inge_unlocked and palier_science >= 4:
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
func _on_bouton_innovations_pressed() -> void:
	actualiser_fleches_innovations()
	popup.show()
	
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

# Bouton Exit du Menu
func _on_exit_btn_pressed() -> void:
	# Ouvre la fenêtre de confirmation pour quitter le jeu
	fenetre_home.hide()
	fenetre_exit.popup_centered()
	
# Si on confirme...
func _on_fenetre_exit_confirmed():
	get_tree().quit()
	
# Bouton X du Menu
func _on_quit_btn_pressed() -> void:
	_fermer_fenetre_home()
	
func _on_restart_btn_pressed() -> void:
	fenetre_home.hide()
	fenetre_restart.popup_centered()
	
func _on_settings_btn_pressed() -> void:
	fenetre_home.hide()
	fenetre_param.popup_centered()
	fenetre_param.visible = true
	
func _on_credits_btn_pressed() -> void:
	fenetre_home.hide()
	fenetre_credit.popup_centered()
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
		fenetre_home.popup_centered()

## Ferme le menu principal et relance le jeu (sauf si une autre fenêtre de pause est ouverte)
func _fermer_fenetre_home() -> void:
	if fenetre_home:
		fenetre_home.hide()

	# Ne relance le jeu que si le popup de niveau est fermé
	var palier_ouvert: bool = fenetre_niveau != null and fenetre_niveau.visible

	if not palier_ouvert:
		get_tree().paused = false

	
func _on_btn_inno_pressed() -> void:
	popup.visible = true;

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
	lbl_tech_chomage.visible = true;
	lbl_tech_poste.visible = true;
	
func deverouiller_inge():
	inge_unlocked = true
	cadenas_inge.visible = false
	pic_inge.modulate = Color.WHITE
	lbl_inge_chomage.visible = true;
	lbl_inge_poste.visible = true;
	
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
	info_batiment.position.x = 488 + 68 * index

func cacher_info():
	info_batiment.visible = false
	
func _on_building_gui_input(event: InputEvent, index: int):
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			if info_batiment.visible and info_batiment.texture == images_infos[index]:
				cacher_info()
			else:
				afficher_info(index)
				

func actualiser_bouton_innovations() -> void:
	if images_innovations.size() > palier_science:
		bouton_innovations.texture_normal = images_innovations[palier_science]

func actualiser_fleches_innovations() -> void:
	var innovation_colors: Array[Color] = [
		Color("#F5A623"), # Orange
		Color("#E8D848"), # Yellow
		Color("#54D99C"), # Mint Green
		Color("#6888E8"), # Blue/Purple
		Color("#D954B8")  # Pink/Magenta
	]

	for i in range(fleches_innovations.size()):
		var progress := 0.0
		if i < palier_science:
			progress = 100.0
		elif i == palier_science and max_science > 0:
			progress = clampf(float(score_science) / float(max_science) * 100.0, 0.0, 100.0)

		fleches_innovations[i].update_arrow(progress, innovation_colors[i])


func _on_close_button_pressed() -> void:
	popup.hide()

func actualiser_images_innovations() -> void:
	for i in range(pics_innovations.size()):
		var index_innovation := i + 1

		# Si l'innovation est débloquée
		if index_innovation <= palier_science:
			pics_innovations[i].texture = images_innovations[index_innovation]

func afficher_deblocage(determinant: String, nom_source: String, action: String, nom_ressource: String) -> void:
	lbl_new_ressource.text = "[center]%s[b][color=#ffe066]%s[/color][/b] %s\n[b][color=#ffe066]%s[/color][/b] ![/center]" % [
		determinant,
		nom_source,
		action,
		nom_ressource
	]
	fond_nouvelle_ressource.visible = true
