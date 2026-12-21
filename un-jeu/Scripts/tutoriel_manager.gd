extends CanvasLayer
class_name TutorielManager

signal tutoriel_termine

## Références à assigner dans l'Inspecteur (ou via start_tutoriel)
@export var game_manager: Node2D
@export var camera: Camera2D
@export var auto_start: bool = true

@onready var bloqueur_clics: Control = $BloqueurClics
@onready var personnage_tuto: TextureRect = $PersonnageTuto
@onready var bulle: PanelContainer = $Bulle
@onready var texte_bulle: Label = $Bulle/MarginContainer/VBoxContainer/TexteBulle
@onready var bouton_suivant: BaseButton = $Bulle/MarginContainer/VBoxContainer/BoutonSuivant
@onready var fleche: TextureRect = $Fleche

## Types d'actions autorisées pour une étape
enum TypeEtape {
	TEXTE_SEUL,          # Le joueur clique sur "Suivant"
	PLACER_BATIMENT      # Le joueur clique sur le bouton du bâtiment puis le pose sur la carte
}

var _etapes: Array[Dictionary] = []
var _index_courant: int = -1
var _actif: bool = false
var _sous_etape_placement: int = 0   # 0 = doit cliquer sur le bouton du bâtiment, 1 = doit poser sur la carte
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

## Construit la séquence complète du tutoriel
func _construire_liste_etapes() -> Array[Dictionary]:
	var liste: Array[Dictionary] = []

	# 1. Présentation du jeu
	liste.append({
		"id": "debut_mission",
		"type": TypeEtape.TEXTE_SEUL,
		"texte": "Bienvenue ! Votre mission est de développer votre ville et de faire progresser votre société à travers les grandes innovations.",
		"cam_pos": Vector2(242.33, 149.0),
		"cam_zoom": Vector2(1.0, 1.0)
	})

	# 2. Bâtiments de travail, éducatifs, chômage et population
	liste.append({
		"id": "gestion_population",
		"type": TypeEtape.TEXTE_SEUL,
		"texte": "Vous disposez d'une population de 100 personnes. Vous allez devoir gérer les bâtiments de travail et éducatifs pour former vos habitants sans créer trop de chômage !",
		"cam_pos": Vector2(242.33, 149.0),
		"cam_zoom": Vector2(1.0, 1.0)
	})

	# 3. But final
	liste.append({
		"id": "but_final",
		"type": TypeEtape.TEXTE_SEUL,
		"texte": "Votre but final : déverrouiller la dernière innovation en donnant accès à l'éducation massivement.",
		"cam_pos": Vector2(242.33, 149.0),
		"cam_zoom": Vector2(1.0, 1.0)
	})

	# 4. Clic droit sur les bâtiments pour voir les détails
	liste.append({
		"id": "infos_batiments_clic_droit",
		"type": TypeEtape.TEXTE_SEUL,
		"texte": "Avant de construire, faites un clic droit sur les bâtiments en bas pour voir leurs détails : leur prix, ce qu'ils rapportent et leur capacité !",
		"cible_ui": _control_si_valide(game_manager.ferme_btn if game_manager else null),
		"fleche_direction": "bas",
		"autoriser_test_placement": true,
		"cam_pos": Vector2(242.33, 149.0),
		"cam_zoom": Vector2(1.0, 1.0)
	})

	# 5. Demande de poser une ferme
	liste.append({
		"id": "placer_ferme",
		"type": TypeEtape.PLACER_BATIMENT,
		"texte": "Commençons par produire de la nourriture ! Cliquez sur la Ferme en bas, puis placez-la où vous voulez sur la carte.",
		"texte_pose": "Parfait ! Cliquez maintenant sur une case verte de la carte pour construire votre Ferme.",
		"bouton_batiment": _bouton_si_valide(game_manager.ferme_btn if game_manager else null),
		"cam_pos": Vector2(242.33, 149.0),
		"cam_zoom": Vector2(1.25, 1.25)
	})

	# 6. Coût et gain de la ferme
	liste.append({
		"id": "cout_gain_ferme",
		"type": TypeEtape.TEXTE_SEUL,
		"texte": "En posant la Ferme, vous avez dépensé un peu d'argent, mais elle vous permettra d'en gagner pour chaque ouvrier qui y travaille !",
		"cam_pos": Vector2(242.33, 149.0),
		"cam_zoom": Vector2(1.0, 1.0)
	})

	# 7. Jauge de nourriture
	liste.append({
		"id": "jauge_agricole",
		"type": TypeEtape.TEXTE_SEUL,
		"texte": "En haut à droite : la Ferme produit à manger pour nourrir la population. Si cette jauge reste vide trop longtemps, c'est Game Over !",
		"cible_ui": _control_si_valide(game_manager.panel_agricole if game_manager else null),
		"fleche_direction": "haut",
		"cam_pos": Vector2(242.33, 149.0),
		"cam_zoom": Vector2(1.0, 1.0)
	})

	# 8. Poser une école
	liste.append({
		"id": "placer_ecole",
		"type": TypeEtape.PLACER_BATIMENT,
		"texte": "Maintenant, posez une École ! Cliquez sur l'École en bas, puis placez-la sur la carte.",
		"texte_pose": "Très bien ! Cliquez maintenant sur une case verte de la carte pour construire votre École.",
		"bouton_batiment": _bouton_si_valide(game_manager.ecole_btn if game_manager else null),
		"cam_pos": Vector2(242.33, 149.0),
		"cam_zoom": Vector2(1.25, 1.25)
	})

	# 9. Fonctionnement de l'école
	liste.append({
		"id": "fonctionnement_ecole",
		"type": TypeEtape.TEXTE_SEUL,
		"texte": "L'École forme des ouvriers un par un et vous fait gagner des Points de Science. Une fois formés, ils sont affectés automatiquement dans un bâtiment !",
		"cam_pos": Vector2(242.33, 149.0),
		"cam_zoom": Vector2(1.0, 1.0)
	})

	# 10. Niveaux d'écoles
	liste.append({
		"id": "niveaux_ecoles",
		"type": TypeEtape.TEXTE_SEUL,
		"texte": "Plus une école est de haut niveau (École, Lycée, Université), plus la formation est longue, mais chaque personne formée rapporte plus de Points de Science et accède à de meilleurs postes !",
		"cible_ui": _control_si_valide(game_manager.lycee_btn if game_manager else null),
		"cam_pos": Vector2(242.33, 149.0),
		"cam_zoom": Vector2(1.0, 1.0)
	})

	# 11. Jauges diplômés / chômage
	liste.append({
		"id": "jauges_besoins",
		"type": TypeEtape.TEXTE_SEUL,
		"texte": "Les jauges à gauche vous permettent de surveiller vos diplômés en poste (en haut) et au chômage (en bas).",
		"cible_ui": _control_si_valide(game_manager.jauges if game_manager else null),
		"fleche_direction": "gauche",
		"cam_pos": Vector2(242.33, 149.0),
		"cam_zoom": Vector2(1.0, 1.0)
	})

	# 12. Gérer l'argent
	liste.append({
		"id": "gestion_argent",
		"type": TypeEtape.TEXTE_SEUL,
		"texte": "Pensez à bien gérer votre argent ($) : vous en gagnez grâce à vos bâtiments de travail qui emploient vos habitants.",
		"cam_pos": Vector2(242.33, 149.0),
		"cam_zoom": Vector2(1.0, 1.0)
	})

	# 13. Points de science
	liste.append({
		"id": "innovations",
		"type": TypeEtape.TEXTE_SEUL,
		"texte": "Les Points de Science font avancer votre société : une fois la jauge pleine, vous débloquez l'innovation suivante !",
		"cible_ui": _control_si_valide(game_manager.panel_science if game_manager else null),
		"fleche_direction": "gauche",
		"cam_pos": Vector2(242.33, 149.0),
		"cam_zoom": Vector2(1.0, 1.0)
	})

	# 14. Consulter la Route des innovations
	liste.append({
		"id": "route_innovations",
		"type": TypeEtape.TEXTE_SEUL,
		"texte": "Ce bouton à gauche vous permet de consulter la Route des innovations pour voir où vous en êtes !",
		"cible_ui": _control_si_valide(game_manager.bouton_innovations if game_manager else null),
		"fleche_direction": "gauche",
		"cam_pos": Vector2(242.33, 149.0),
		"cam_zoom": Vector2(1.0, 1.0)
	})

	# 15. Bulldozer / suppression
	liste.append({
		"id": "destruction_batiments",
		"type": TypeEtape.TEXTE_SEUL,
		"texte": "Le bulldozer en bas à gauche vous permet de détruire des bâtiments : cliquez dessus, puis sur le bâtiment à retirer.",
		"cible_ui": _control_si_valide(game_manager.delete_btn if game_manager else null),
		"cam_pos": Vector2(242.33, 149.0),
		"cam_zoom": Vector2(1.0, 1.0)
	})

	# 16. Annuler un placement
	liste.append({
		"id": "annuler_placement",
		"type": TypeEtape.TEXTE_SEUL,
		"texte": "Si vous changez d'avis pendant le placement d'un bâtiment, vous pouvez annuler à tout moment en effectuant un clic droit (ou Échap).",
		"autoriser_test_placement": true,
		"cam_pos": Vector2(242.33, 149.0),
		"cam_zoom": Vector2(1.0, 1.0)
	})

	# 17. Fin du tutoriel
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
	layer = 10
	_definir_ui_jeu_active(false)

	match type_etape:
		TypeEtape.TEXTE_SEUL:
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
			bloqueur_clics.visible = false
			bouton_suivant.visible = false
			var btn_cible: TextureButton = etape.get("bouton_batiment", null)
			if is_instance_valid(btn_cible):
				btn_cible.disabled = false
				btn_cible.mouse_filter = Control.MOUSE_FILTER_STOP
				btn_cible.focus_mode = Control.FOCUS_ALL
				_pointer_fleche_sur(btn_cible)

## Active ou désactive tous les boutons interactifs du jeu principal
func _definir_ui_jeu_active(actif: bool) -> void:
	if not game_manager:
		return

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
	return bool(etape.get("autoriser_hover_popup", false))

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
