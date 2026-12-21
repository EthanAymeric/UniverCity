class_name Citizen
extends RefCounted

## Niveaux de diplôme d'un habitant (0 à 3)
enum EducationLevel {
	NONE = 0,       ## Sans diplôme (ne peut pas travailler en production)
	OUVRIER = 1,    ## Diplômé de l'École
	TECHNICIEN = 2, ## Diplômé du Lycée
	INGENIEUR = 3   ## Diplômé de l'Université
}

## Statut d'activité actuel de l'habitant
enum Status {
	UNEMPLOYED, ## Au chômage (disponible pour une école ou un emploi selon son niveau)
	STUDYING,   ## En formation dans une école (ne peut pas travailler)
	WORKING     ## En poste dans un bâtiment de production
}

var education_level: EducationLevel = EducationLevel.NONE
var status: Status = Status.UNEMPLOYED

## Référence vers le bâtiment fréquenté (école si STUDYING, production si WORKING).
## Typé Node2D pour éviter une référence cyclique entre Citizen et Building.
var assigned_building: Node2D = null

func _init(
	initial_level: EducationLevel = EducationLevel.NONE,
	initial_status: Status = Status.UNEMPLOYED
) -> void:
	education_level = initial_level
	status = initial_status

## Indique si l'habitant possède au moins un diplôme (niveau >= 1)
func is_graduated() -> bool:
	return education_level > EducationLevel.NONE

## Indique si l'habitant peut être affecté à un bâtiment de production
func can_work() -> bool:
	return education_level > EducationLevel.NONE and status == Status.UNEMPLOYED

## Inscrit l'habitant dans une école
func assign_to_school(school: Node2D) -> void:
	status = Status.STUDYING
	assigned_building = school

## Valide le diplôme supérieur à la fin de la formation et remet l'habitant au chômage
func graduate() -> void:
	if education_level < EducationLevel.INGENIEUR:
		education_level = (int(education_level) + 1) as EducationLevel
	leave_activity()

## Affecte l'habitant à un poste de travail dans un bâtiment de production
func assign_job(workplace: Node2D) -> void:
	status = Status.WORKING
	assigned_building = workplace

## Libère l'habitant de son école ou de son travail (retour au chômage)
func leave_activity() -> void:
	status = Status.UNEMPLOYED
	assigned_building = null
