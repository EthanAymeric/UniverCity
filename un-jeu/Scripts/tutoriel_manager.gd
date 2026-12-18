extends CanvasLayer
class_name TutorielManager

signal tutoriel_termine

## Références à assigner dans l'Inspecteur (ou via start_tutoriel)
@export var game_manager: Node2D
@export var camera: Camera2D

@onready var bloqueur_clics: Control = $BloqueurClics
@onready var personnage_tuto: TextureRect = $PersonnageTuto
@onready var bulle: PanelContainer = $Bulle
@onready var texte_bulle: Label = $Bulle/MarginContainer/VBoxContainer/TexteBulle
@onready var bouton_suivant: BaseButton = $Bulle/MarginContainer/VBoxContainer/BoutonSuivant
@onready var fleche: TextureRect = $Fleche
@export var auto_start: bool = true

## Types d'actions autorisées pour une étape
enum TypeEtape {
	TEXTE_SEUL,        # Le joueur ne peut qu'appuyer sur "Suivant"
	PLACER_BATIMENT,   # Le joueur doit sélectionner un bâtiment précis puis le poser sur la carte
	MODIFIER_ECOLE     # Le joueur doit survoler une école et modifier le nombre d'élèves à former (+/-)
}

var _etapes: Array[Dictionary] = []
var _index_courant: int = -1
var _actif: bool = false
var _sous_etape_placement: int = 0 # 0 = doit cliquer sur le bouton du bâtiment, 1 = doit poser sur la carte
var _tween_fleche: Tween

func _ready() -> void:
	layer = 10
	if bouton_suivant and not bouton_suivant.pressed.is_connected(_on_bouton_suivant_pressed):
		bouton_suivant.pressed.connect(_on_bouton_suivant_pressed)
	if fleche:
		fleche.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if personnage_tuto:
		personnage_tuto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arreter_tutoriel()
	
	if auto_start:
		await get_tree().process_frame
		demarrer_tutoriel()

## Point d'entrée principal pour démarrer le tutoriel
func demarrer_tutoriel() -> void:
	if game_manager:
		if game_manager.has_method("cancel_placement"):
			game_manager.cancel_placement()
		if game_manager.has_method("cancel_deletion"):
			game_manager.cancel_deletion()
		if game_manager.has_method("cacher_info"):
			game_manager.cacher_info()
		if is_instance_valid(game_manager.popup):
			game_manager.popup.hide()
		if is_instance_valid(game_manager.panneau_gauche) and not game_manager.panneau_gauche.visible:
			if game_manager.has_method("_on_extra_stats_toggle_pressed"):
				game_manager._on_extra_stats_toggle_pressed()
		if game_manager.population_manager:
			var pop_mgr: PopulationManager = game_manager.population_manager
			if not pop_mgr.school_cycle_target_changed.is_connected(_on_school_cycle_target_changed):
				pop_mgr.school_cycle_target_changed.connect(_on_school_cycle_target_changed)
	_etapes = _construire_liste_etapes()
	_actif = true
	visible = true
	_index_courant = -1
	_passer_etape_suivante()

func _control_si_valide(noeud: Variant) -> Control:
	if noeud is Control and is_instance_valid(noeud):
		return noeud as Control
	return null

func _bouton_si_valide(noeud: Variant) -> TextureButton:
	if noeud is TextureButton and is_instance_valid(noeud):
		return noeud as TextureButton
	return null

## Construit la séquence complète : Début + Étapes intermédiaires + Fin
func _construire_liste_etapes() -> Array[Dictionary]:
	var liste: Array[Dictionary] = []

	# =========================================================================
	# 1. DÉBUT (Obligatoire)
	# =========================================================================
	liste.append({
		"id": "debut_mission",
		"type": TypeEtape.TEXTE_SEUL,
		"texte": "Bienvenue ! Votre mission est de développer votre ville et de faire progresser votre société à travers les grandes innovations.",
		"cam_pos": Vector2(242.33, 149.0),
		"cam_zoom": Vector2(1.0, 1.0)
	})

	# =========================================================================
	# 2. ÉTAPES INTERMÉDIAIRES (Ajoutez, modifiez ou supprimez des blocs ici)
	# =========================================================================
	liste.append({
		"id": "ressources",
		"type": TypeEtape.TEXTE_SEUL,
		"texte": "À gauche se trouvent vos ressources principales : les Points de Science pour débloquer des innovations, et l'Argent ($) pour construire.",
		"cible_ui": _control_si_valide(game_manager.panel_science if game_manager else null),
		"cam_pos": Vector2(242.33, 149.0),
		"cam_zoom": Vector2(1.0, 1.0)
	})

	liste.append({
		"id": "placer_ferme",
		"type": TypeEtape.PLACER_BATIMENT,
		"texte": "Commençons par produire de la nourriture ! Cliquez sur la Ferme en bas, puis placez-la où vous voulez sur la carte.",
		"texte_pose": "Parfait ! Cliquez maintenant sur une case verte de la carte pour construire votre Ferme.",
		"bouton_batiment": _bouton_si_valide(game_manager.ferme_btn if game_manager else null),
		"cam_pos": Vector2(242.33, 149.0),
		"cam_zoom": Vector2(1.25, 1.25)
	})

	liste.append({
		"id": "jauge_agricole",
		"type": TypeEtape.TEXTE_SEUL,
		"texte": "En haut à droite : la Ferme produit des denrées agricoles pour nourrir la population. Si cette jauge reste vide trop longtemps avant l'ère des pilules, c'est Game Over !",
		"cible_ui": _control_si_valide(game_manager.panel_agricole if game_manager else null),
		"fleche_direction": "haut",
		"cam_pos": Vector2(242.33, 149.0),
		"cam_zoom": Vector2(1.0, 1.0)
	})

	liste.append({
		"id": "jauge_pilules",
		"type": TypeEtape.TEXTE_SEUL,
		"texte": "Au palier 3, les Pilules se débloquent ! Les produits agricoles continuent d'être consommés, mais attention : si une des jauges se vide, c'est Game Over !",
		"cible_ui": _control_si_valide(game_manager.panel_pilules if game_manager else null),
		"fleche_direction": "haut",
		"cam_pos": Vector2(242.33, 149.0),
		"cam_zoom": Vector2(1.0, 1.0)
	})

	liste.append({
		"id": "labo_pilules",
		"type": TypeEtape.TEXTE_SEUL,
		"texte": "Le Labo (débloqué au palier 3) fabrique ces pilules grâce à vos Techniciens pour nourrir toute la ville dès cette ère.",
		"cible_ui": _control_si_valide(game_manager.labo_btn if game_manager else null),
		"fleche_direction": "bas",
		"cam_pos": Vector2(242.33, 149.0),
		"cam_zoom": Vector2(1.0, 1.0)
	})

	liste.append({
		"id": "placer_ecole",
		"type": TypeEtape.PLACER_BATIMENT,
		"texte": "Pour faire tourner vos bâtiments de production, formez des Ouvriers ! Cliquez sur l'École (niveau 1) en bas, puis placez-la sur la carte.",
		"texte_pose": "Très bien ! Cliquez maintenant sur une case verte de la carte pour construire votre École.",
		"bouton_batiment": _bouton_si_valide(game_manager.ecole_btn if game_manager else null),
		"cam_pos": Vector2(242.33, 149.0),
		"cam_zoom": Vector2(1.25, 1.25)
	})

	liste.append({
		"id": "modifier_ecole",
		"type": TypeEtape.MODIFIER_ECOLE,
		"texte": "Une école forme un habitant à la fois dès sa pose (relançable après chaque cycle) : chaque diplômé donne de la Science et cherche un emploi. Survolez l'École et cliquez sur + ou - pour ajuster le cycle.",
		"autoriser_hover_popup": true,
		"cam_pos": Vector2(242.33, 149.0),
		"cam_zoom": Vector2(1.25, 1.25)
	})

	liste.append({
		"id": "niveaux_ecoles",
		"type": TypeEtape.TEXTE_SEUL,
		"texte": "Plus une école est de haut niveau (École, Lycée, Université), plus la formation est longue, mais chaque personne formée rapporte plus de Points de Science et accède à de meilleurs postes !",
		"cible_ui": _control_si_valide(game_manager.lycee_btn if game_manager else null),
		"cam_pos": Vector2(242.33, 149.0),
		"cam_zoom": Vector2(1.0, 1.0)
	})

	liste.append({
		"id": "infos_barre_batiments",
		"type": TypeEtape.TEXTE_SEUL,
		"texte": "Si vous faîtes un Clic droit sur un des bâtiments, vous pouvez voir toutes les infos liées au bâtiment !",
		#"cible_ui": _control_si_valide(game_manager.delete_btn if game_manager else null),
		"cam_pos": Vector2(242.33, 149.0),
		"cam_zoom": Vector2(1.0, 1.0)
	})

	liste.append({
		"id": "innovations",
		"type": TypeEtape.TEXTE_SEUL,
		"texte": "Chaque élève diplômé rapporte des Points de Science ! Dès que la jauge est pleine, vous débloquez un nouveau palier d'innovation et de nouveaux bâtiments.",
		"cible_ui": _control_si_valide(game_manager.panel_science if game_manager else null),
		"fleche_direction": "gauche",
		"cam_pos": Vector2(242.33, 149.0),
		"cam_zoom": Vector2(1.0, 1.0)
	})

	liste.append({
		"id": "route_innovations",
		"type": TypeEtape.TEXTE_SEUL,
		"texte": "Vous pouvez cliquer sur ce bouton en haut à gauche (ou sur l'icône à gauche de la jauge de Science) pour ouvrir la Route des innovations.",
		"cible_ui": _control_si_valide(game_manager.bouton_innovations if game_manager else null),
		"fleche_direction": "gauche",
		"cam_pos": Vector2(242.33, 149.0),
		"cam_zoom": Vector2(1.0, 1.0)
	})

	liste.append({
		"id": "batiments_travail_ecoles",
		"type": TypeEtape.TEXTE_SEUL,
		"texte": "Les bâtiments de travail embauchent automatiquement vos diplômés pour produire de l'Argent ($) et des ressources ; les écoles forment vos habitants et donnent des Points de Science.",
		"cible_ui": _control_si_valide(game_manager.usine_btn if game_manager else null),
		"cam_pos": Vector2(242.33, 149.0),
		"cam_zoom": Vector2(1.0, 1.0)
	})

	liste.append({
		"id": "jauges_besoins",
		"type": TypeEtape.TEXTE_SEUL,
		"texte": "Les jauges à gauche affichent vos habitants non diplômés ainsi que la part d'Ouvriers, Techniciens et Ingénieurs en poste (en haut) et au chômage (en bas).",
		"cible_ui": _control_si_valide(game_manager.jauges if game_manager else null),
		"fleche_direction": "gauche",
		"cam_pos": Vector2(242.33, 149.0),
		"cam_zoom": Vector2(1.0, 1.0)
	})

	liste.append({
		"id": "destruction_batiments",
		"type": TypeEtape.TEXTE_SEUL,
		"texte": "Pour détruire un bâtiment, cliquez sur le bouton de suppression en bas à gauche, puis cliquez sur le bâtiment à retirer.",
		"cible_ui": _control_si_valide(game_manager.delete_btn if game_manager else null),
		"cam_pos": Vector2(242.33, 149.0),
		"cam_zoom": Vector2(1.0, 1.0)
	})

	liste.append({
		"id": "annuler_placement",
		"type": TypeEtape.TEXTE_SEUL,
		"texte": "Si vous changez d'avis pendant le placement d'un bâtiment, vous pouvez annuler à tout moment en effectuant un clic droit (ou Échap).",
		"autoriser_test_placement": true,
		"cam_pos": Vector2(242.33, 149.0),
		"cam_zoom": Vector2(1.0, 1.0)
	})

	liste.append({
		"id": "objectif_final",
		"type": TypeEtape.TEXTE_SEUL,
		"texte": "Votre objectif final (palier 5) : construire une Fusée puis remplir la barre de Science pour décoller et reproduire nos erreurs dans l'espace !",
		"cible_ui": _control_si_valide(game_manager.fusee_btn if game_manager else null),
		"cam_pos": Vector2(242.33, 149.0),
		"cam_zoom": Vector2(1.0, 1.0)
	})

	# =========================================================================
	# 3. FIN (Obligatoire)
	# =========================================================================
	liste.append({
		"id": "fin_tuto",
		"type": TypeEtape.TEXTE_SEUL,
		"texte": "Vous savez maintenant tout ce qu'il faut pour bâtir une civilisation prospère. Bon courage !",
		"texte_bouton": "Terminer",
		"cam_pos": Vector2(242.33, 149.0),
		"cam_zoom": Vector2(1.0, 1.0)
	})

	return liste

func _passer_etape_suivante() -> void:
	_index_courant += 1
	_sous_etape_placement = 0
	if game_manager and game_manager.has_method("cancel_placement"):
		game_manager.cancel_placement()
	if _index_courant >= _etapes.size():
		arreter_tutoriel()
		return

	var etape: Dictionary = _etapes[_index_courant]
	var type_etape: int = etape.get("type", TypeEtape.TEXTE_SEUL)

	# Texte de la bulle
	texte_bulle.text = etape.get("texte", "")

	# Caméra (zoom et recentrage)
	if camera and camera.has_method("focus_on") and etape.has("cam_pos"):
		camera.focus_on(etape["cam_pos"], etape.get("cam_zoom", Vector2.ONE))

	# Verrouillage strict selon le type d'étape
	_appliquer_restrictions_etape(etape, type_etape)

func _appliquer_restrictions_etape(etape: Dictionary, type_etape: int) -> void:
	# Par défaut, on verrouille toute l'UI du jeu
	layer = 10
	_definir_ui_jeu_active(false)

	match type_etape:
		TypeEtape.TEXTE_SEUL:
			# Le joueur ne peut RIEN faire d'autre que cliquer sur "Suivant" (sauf test de placement si autorisé)
			if etape.get("autoriser_test_placement", false):
				bloqueur_clics.visible = false
				if game_manager:
					for i in range(game_manager.building_buttons.size()):
						var btn: TextureButton = game_manager.building_buttons[i]
						if is_instance_valid(btn) and game_manager.is_building_unlocked(i):
							btn.disabled = false
							btn.mouse_filter = Control.MOUSE_FILTER_STOP
							btn.focus_mode = Control.FOCUS_ALL
			else:
				bloqueur_clics.visible = true
			bouton_suivant.visible = true
			bouton_suivant.disabled = false
			_pointer_fleche_sur(etape.get("cible_ui", null), etape.get("fleche_direction", "bas"))

		TypeEtape.PLACER_BATIMENT:
			# Le joueur peut uniquement cliquer sur le bâtiment demandé, puis le poser
			bloqueur_clics.visible = false
			bouton_suivant.visible = false
			var btn_cible: TextureButton = etape.get("bouton_batiment", null)
			if is_instance_valid(btn_cible):
				btn_cible.disabled = false
				btn_cible.mouse_filter = Control.MOUSE_FILTER_STOP
				btn_cible.focus_mode = Control.FOCUS_ALL
				_pointer_fleche_sur(btn_cible)

		TypeEtape.MODIFIER_ECOLE:
			# Le joueur doit survoler l'école et modifier son nombre d'élèves à former (+/-)
			layer = 0
			bloqueur_clics.visible = false
			bouton_suivant.visible = false
			_pointer_fleche_sur(etape.get("cible_ui", null), etape.get("fleche_direction", "bas"))

## Active ou désactive tous les boutons interactifs du jeu principal
func _definir_ui_jeu_active(actif: bool) -> void:
	if not game_manager:
		return

	# Conserve l'état réel de déblocage des bâtiments pour ne pas afficher de cadenas sur les bâtiments déjà débloqués
	if game_manager.has_method("update_building_unlocks"):
		game_manager.update_building_unlocks()

	for btn in game_manager.building_buttons:
		if is_instance_valid(btn):
			if not actif:
				btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
				btn.focus_mode = Control.FOCUS_NONE
				btn.release_focus()
			else:
				btn.focus_mode = Control.FOCUS_ALL

	var zoomin_route: BaseButton = game_manager.get_node_or_null("CanvasLayer/PanelScience/ContainerScience/ZoominRoute") as BaseButton
	var autres_boutons: Array = [
		game_manager.delete_btn,
		game_manager.bouton_innovations,
		zoomin_route,
		game_manager.bouton_home,
		game_manager.bouton_info,
		game_manager.extra_stats_toggle_btn
	]
	for btn in autres_boutons:
		if is_instance_valid(btn) and btn is BaseButton:
			btn.disabled = not actif
			btn.mouse_filter = Control.MOUSE_FILTER_STOP if actif else Control.MOUSE_FILTER_IGNORE

func _pointer_fleche_sur(cible: Control, direction: String = "bas") -> void:
	if not fleche:
		return
	if _tween_fleche and _tween_fleche.is_valid():
		_tween_fleche.kill()

	if not is_instance_valid(cible) or not cible.is_visible_in_tree():
		fleche.visible = false
		return

	fleche.visible = true

	if direction == "gauche":
		fleche.pivot_offset = fleche.size * 0.5
		fleche.rotation = PI * 0.5
		var centre_cible := Vector2(
			cible.global_position.x + cible.size.x + 8.0 + fleche.size.y * 0.5,
			cible.global_position.y + cible.size.y * 0.5
		)
		var pos_base := centre_cible - fleche.size * 0.5
		fleche.position = pos_base

		_tween_fleche = create_tween().set_loops()
		_tween_fleche.tween_property(fleche, "position:x", pos_base.x + 10.0, 0.45).set_trans(Tween.TRANS_SINE)
		_tween_fleche.tween_property(fleche, "position:x", pos_base.x, 0.45).set_trans(Tween.TRANS_SINE)
	elif direction == "haut":
		fleche.pivot_offset = fleche.size * 0.5
		fleche.rotation = PI
		var pos_base := cible.global_position + Vector2(cible.size.x * 0.5 - fleche.size.x * 0.5, cible.size.y + 8.0)
		fleche.position = pos_base

		_tween_fleche = create_tween().set_loops()
		_tween_fleche.tween_property(fleche, "position:y", pos_base.y + 10.0, 0.45).set_trans(Tween.TRANS_SINE)
		_tween_fleche.tween_property(fleche, "position:y", pos_base.y, 0.45).set_trans(Tween.TRANS_SINE)
	else:
		fleche.pivot_offset = Vector2.ZERO
		fleche.rotation = 0.0
		var pos_base := cible.global_position + Vector2(cible.size.x * 0.5 - fleche.size.x * 0.5, -fleche.size.y - 8.0)
		fleche.position = pos_base

		_tween_fleche = create_tween().set_loops()
		_tween_fleche.tween_property(fleche, "position:y", pos_base.y - 10.0, 0.45).set_trans(Tween.TRANS_SINE)
		_tween_fleche.tween_property(fleche, "position:y", pos_base.y, 0.45).set_trans(Tween.TRANS_SINE)

func _on_bouton_suivant_pressed() -> void:
	if not _actif or _index_courant < 0 or _index_courant >= _etapes.size():
		return
	var etape: Dictionary = _etapes[_index_courant]
	if etape.get("type") == TypeEtape.TEXTE_SEUL:
		_passer_etape_suivante()

## Appelé par game_manager.gd quand le joueur clique sur un bouton de bâtiment
func notifier_bouton_batiment_clique(bouton: TextureButton) -> void:
	if not _actif or _index_courant < 0 or _index_courant >= _etapes.size():
		return

	var etape: Dictionary = _etapes[_index_courant]
	if etape.get("type") == TypeEtape.PLACER_BATIMENT and _sous_etape_placement == 0:
		if etape.get("bouton_batiment") == bouton:
			_sous_etape_placement = 1
			# On bloque les clics sur le bouton sans passer par disabled = true pour garder sa texture débloquée
			bouton.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bouton.focus_mode = Control.FOCUS_NONE
			bouton.release_focus()
			if fleche:
				fleche.visible = false
			if etape.has("texte_pose"):
				texte_bulle.text = etape["texte_pose"]

## Appelé par game_manager.gd quand un bâtiment est effectivement posé sur la grille
func notifier_batiment_place() -> void:
	if not _actif or _index_courant < 0 or _index_courant >= _etapes.size():
		return

	var etape: Dictionary = _etapes[_index_courant]
	if etape.get("type") == TypeEtape.PLACER_BATIMENT and _sous_etape_placement == 1:
		_passer_etape_suivante()

func _on_school_cycle_target_changed(_school: Building, _new_target: int) -> void:
	if not _actif or _index_courant < 0 or _index_courant >= _etapes.size():
		return

	var etape: Dictionary = _etapes[_index_courant]
	if etape.get("type") == TypeEtape.MODIFIER_ECOLE:
		_passer_etape_suivante()

## Indique au game_manager s'il doit bloquer l'annulation du placement (clic droit / Échap)
func placement_force_en_cours() -> bool:
	if not _actif or _index_courant < 0 or _index_courant >= _etapes.size():
		return false
	var etape: Dictionary = _etapes[_index_courant]
	return etape.get("type") == TypeEtape.PLACER_BATIMENT and _sous_etape_placement == 1

func hover_popup_autorise() -> bool:
	if not _actif or _index_courant < 0 or _index_courant >= _etapes.size():
		return true
	var etape: Dictionary = _etapes[_index_courant]
	return bool(etape.get("autoriser_hover_popup", false)) or etape.get("type") == TypeEtape.MODIFIER_ECOLE

func est_actif() -> bool:
	return _actif

func arreter_tutoriel() -> void:
	var etait_actif: bool = _actif
	_actif = false
	_sous_etape_placement = 0
	layer = 10
	visible = false
	if bloqueur_clics:
		bloqueur_clics.visible = false
	if fleche:
		fleche.visible = false
		fleche.rotation = 0.0
		fleche.pivot_offset = Vector2.ZERO
	if _tween_fleche and _tween_fleche.is_valid():
		_tween_fleche.kill()
	if etait_actif and game_manager:
		if game_manager.has_method("cancel_placement"):
			game_manager.cancel_placement()
		if game_manager.has_method("cancel_deletion"):
			game_manager.cancel_deletion()
		if game_manager.has_method("cacher_info"):
			game_manager.cacher_info()
	_definir_ui_jeu_active(true)
	if camera and camera.has_method("release_tutorial_focus"):
		camera.release_tutorial_focus()
	tutoriel_termine.emit()
