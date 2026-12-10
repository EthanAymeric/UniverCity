class_name PopulationManager
extends Node

## Émis dès que l'effectif, la répartition ou l'activité de la population évolue
signal population_changed(total_population: int)
## Émis lorsqu'une école démarre une session de formation
signal school_training_started(school: Building, student_count: int, duration: float)
## Émis à la fin d'une formation quand des habitants obtiennent leur diplôme
signal citizens_graduated(
	school: Building,
	new_level: Citizen.EducationLevel,
	graduated_count: int,
	total_graduations: int
)

const FIXED_POPULATION: int = 100

@export_group("Population Initiale")
## Population fixe au démarrage de la partie (sans croissance automatique)
@export var initial_population: int = FIXED_POPULATION

## Liste complète des habitants de la ville
var citizens: Array[Citizen] = []
## Écoles ayant actuellement une session de formation en cours
var active_schools: Array[Building] = []

## Compteurs cumulés de diplomations (prêts pour le futur déblocage de points de science)
var total_graduations_count: int = 0
var graduations_by_level: Dictionary = {
	Citizen.EducationLevel.OUVRIER: 0,
	Citizen.EducationLevel.TECHNICIEN: 0,
	Citizen.EducationLevel.INGENIEUR: 0
}

func _ready() -> void:
	for i: int in range(maxi(initial_population, 0)):
		citizens.append(Citizen.new(Citizen.EducationLevel.NONE, Citizen.Status.UNEMPLOYED))
	population_changed.emit(citizens.size())

func _process(delta: float) -> void:
	if active_schools.is_empty():
		return

	for i: int in range(active_schools.size() - 1, -1, -1):
		var school: Building = active_schools[i]
		if not is_instance_valid(school) or not school.is_training:
			active_schools.remove_at(i)
			continue

		school.training_time_remaining = maxf(school.training_time_remaining - delta, 0.0)
		if school.training_time_remaining <= 0.0:
			_complete_school_training(school)

## Finalise une session de formation : diplôme les élèves et libère l'école
func _complete_school_training(school: Building) -> void:
	active_schools.erase(school)
	school.is_training = false
	school.training_time_remaining = 0.0

	var graduates: Array[Citizen] = school.assigned_citizens.duplicate()
	school.assigned_citizens.clear()

	var granted_level: Citizen.EducationLevel = school.get_granted_education_level()
	var graduated_count: int = 0
	for citizen: Citizen in graduates:
		if citizen == null:
			continue
		citizen.graduate()
		graduated_count += 1

	if graduated_count > 0:
		total_graduations_count += graduated_count
		graduations_by_level[granted_level] = int(graduations_by_level.get(granted_level, 0)) + graduated_count
		citizens_graduated.emit(school, granted_level, graduated_count, total_graduations_count)

	population_changed.emit(citizens.size())

# =============================================================================
# GESTION DES ÉCOLES
# =============================================================================

## Vérifie si l'on peut attribuer `amount` habitants au chômage du niveau inférieur à cette école
func can_assign_to_school(school: Building, amount: int = 1) -> bool:
	if not is_instance_valid(school) or not school.is_school() or amount <= 0:
		return false
	if school.is_training:
		return false
	if int(school.get_granted_education_level()) < int(Citizen.EducationLevel.OUVRIER):
		return false
	if school.get_available_slots() < amount:
		return false
	return get_unemployed_count_by_education(school.get_required_education_level()) >= amount

## Attribue jusqu'à `amount` habitants éligibles à l'école (statut STUDYING)
func assign_to_school(school: Building, amount: int = 1) -> int:
	if not is_instance_valid(school) or not school.is_school() or school.is_training:
		return 0
	if int(school.get_granted_education_level()) < int(Citizen.EducationLevel.OUVRIER):
		return 0
	return _assign_unemployed_to_building(school, amount, true)

## Retire jusqu'à `amount` habitants de l'école (tant que la formation n'est pas lancée)
func unassign_from_school(school: Building, amount: int = 1) -> int:
	if not is_instance_valid(school) or not school.is_school() or school.is_training:
		return 0
	return _unassign_from_building(school, amount)

## Vérifie si une école peut démarrer sa session de formation
func can_start_school_training(school: Building) -> bool:
	return (
		is_instance_valid(school)
		and school.is_school()
		and not school.is_training
		and school.get_assigned_count() > 0
	)

## Lance la formation temporisée (20 s par défaut) pour les étudiants actuellement inscrits
func start_school_training(school: Building) -> bool:
	if not can_start_school_training(school):
		return false

	school.is_training = true
	school.training_time_remaining = maxf(school.training_duration, 0.0)

	if school.training_time_remaining <= 0.0:
		_complete_school_training(school)
		return true

	if not active_schools.has(school):
		active_schools.append(school)

	school_training_started.emit(school, school.get_assigned_count(), school.training_time_remaining)
	population_changed.emit(citizens.size())
	return true

# =============================================================================
# GESTION DES BÂTIMENTS DE PRODUCTION & DÉPLACEMENTS
# =============================================================================

## Vérifie si l'on peut affecter `amount` travailleurs diplômés au bâtiment de production
func can_assign_to_production(building: Building, amount: int = 1) -> bool:
	if not is_instance_valid(building) or not building.is_production() or amount <= 0:
		return false
	var required_level: Citizen.EducationLevel = building.get_required_education_level()
	if required_level <= Citizen.EducationLevel.NONE:
		return false
	if building.get_available_slots() < amount:
		return false
	return get_unemployed_count_by_education(required_level) >= amount

## Affecte jusqu'à `amount` travailleurs diplômés du niveau requis au bâtiment de production
func assign_to_production(building: Building, amount: int = 1) -> int:
	if not is_instance_valid(building) or not building.is_production():
		return 0
	if building.get_required_education_level() <= Citizen.EducationLevel.NONE:
		return 0
	return _assign_unemployed_to_building(building, amount, false)

## Retire jusqu'à `amount` travailleurs du bâtiment de production (retour au chômage)
func unassign_from_production(building: Building, amount: int = 1) -> int:
	if not is_instance_valid(building) or not building.is_production():
		return 0
	return _unassign_from_building(building, amount)

## Déplace jusqu'à `amount` habitants compatibles d'un bâtiment vers un autre
func move_citizens_between_buildings(
	from_building: Building,
	to_building: Building,
	amount: int = 1
) -> int:
	if amount <= 0 or not is_instance_valid(from_building) or not is_instance_valid(to_building):
		return 0
	if from_building == to_building:
		return 0
	if (from_building.is_school() and from_building.is_training) or (to_building.is_school() and to_building.is_training):
		return 0
	if to_building.is_school() and int(to_building.get_granted_education_level()) < int(Citizen.EducationLevel.OUVRIER):
		return 0

	var target_level: Citizen.EducationLevel = to_building.get_required_education_level()
	if to_building.is_production() and target_level <= Citizen.EducationLevel.NONE:
		return 0

	var max_movable: int = mini(amount, to_building.get_available_slots())
	if max_movable <= 0:
		return 0

	var moved: int = 0
	for i: int in range(from_building.assigned_citizens.size() - 1, -1, -1):
		if moved >= max_movable:
			break
		var citizen: Citizen = from_building.assigned_citizens[i]
		if citizen == null or citizen.education_level != target_level:
			continue

		from_building.assigned_citizens.remove_at(i)
		if to_building.is_school():
			citizen.assign_to_school(to_building)
		else:
			citizen.assign_job(to_building)
		to_building.assigned_citizens.append(citizen)
		moved += 1

	if moved > 0:
		population_changed.emit(citizens.size())
	return moved

## Libère tous les habitants rattachés à un bâtiment (ex. lors de sa destruction)
func release_building(building: Building) -> void:
	if not is_instance_valid(building):
		return

	active_schools.erase(building)
	var had_changes: bool = building.is_training or not building.assigned_citizens.is_empty()

	for citizen: Citizen in building.assigned_citizens:
		if citizen != null:
			citizen.leave_activity()

	building.assigned_citizens.clear()
	building.is_training = false
	building.training_time_remaining = 0.0

	if had_changes:
		population_changed.emit(citizens.size())

func _assign_unemployed_to_building(building: Building, amount: int, as_student: bool) -> int:
	if amount <= 0:
		return 0

	var slots: int = mini(amount, building.get_available_slots())
	if slots <= 0:
		return 0

	var required_level: Citizen.EducationLevel = building.get_required_education_level()
	var eligible: Array[Citizen] = get_unemployed_citizens(required_level)
	var to_assign: int = mini(slots, eligible.size())
	if to_assign <= 0:
		return 0

	for i: int in range(to_assign):
		var citizen: Citizen = eligible[i]
		if as_student:
			citizen.assign_to_school(building)
		else:
			citizen.assign_job(building)
		building.assigned_citizens.append(citizen)

	population_changed.emit(citizens.size())
	return to_assign

func _unassign_from_building(building: Building, amount: int) -> int:
	if amount <= 0 or building.assigned_citizens.is_empty():
		return 0

	var to_remove: int = mini(amount, building.assigned_citizens.size())
	for i: int in range(to_remove):
		var citizen: Citizen = building.assigned_citizens.pop_back()
		if citizen != null:
			citizen.leave_activity()

	population_changed.emit(citizens.size())
	return to_remove

# =============================================================================
# COMPTEURS, STATISTIQUES & DIPLÔMÉS
# =============================================================================

## Retourne la population totale actuelle
func get_total_population() -> int:
	return citizens.size()

## Compte le nombre d'habitants ayant un statut donné (UNEMPLOYED, STUDYING, WORKING)
func get_count_by_status(target_status: Citizen.Status) -> int:
	var count: int = 0
	for citizen: Citizen in citizens:
		if citizen.status == target_status:
			count += 1
	return count

## Compte le nombre d'habitants ayant un niveau de diplôme donné (0 à 3)
func get_count_by_education(level: Citizen.EducationLevel) -> int:
	var count: int = 0
	for citizen: Citizen in citizens:
		if citizen.education_level == level:
			count += 1
	return count

## Compte le nombre d'habitants en poste (WORKING) d'un niveau de diplôme donné
func get_working_count_by_education(level: Citizen.EducationLevel) -> int:
	return _count_by_education_and_status(level, Citizen.Status.WORKING)

## Compte le nombre d'habitants au chômage (UNEMPLOYED) d'un niveau de diplôme donné
func get_unemployed_count_by_education(level: Citizen.EducationLevel) -> int:
	return _count_by_education_and_status(level, Citizen.Status.UNEMPLOYED)

## Compte le nombre d'habitants actuellement en formation (STUDYING) d'un niveau de diplôme donné
func get_studying_count_by_education(level: Citizen.EducationLevel) -> int:
	return _count_by_education_and_status(level, Citizen.Status.STUDYING)

func _count_by_education_and_status(level: Citizen.EducationLevel, target_status: Citizen.Status) -> int:
	var count: int = 0
	for citizen: Citizen in citizens:
		if citizen.education_level == level and citizen.status == target_status:
			count += 1
	return count

## Récupère les habitants au chômage (UNEMPLOYED) d'un niveau de diplôme précis
func get_unemployed_citizens(level: Citizen.EducationLevel) -> Array[Citizen]:
	var result: Array[Citizen] = []
	for citizen: Citizen in citizens:
		if citizen.status == Citizen.Status.UNEMPLOYED and citizen.education_level == level:
			result.append(citizen)
	return result

## Calcule les effectifs et proportions En poste / Chômage pour un niveau donné (0.0 si effectif nul)
func get_employment_ratios(level: Citizen.EducationLevel) -> Dictionary:
	var total: int = 0
	var working: int = 0
	var unemployed: int = 0
	var studying: int = 0

	for citizen: Citizen in citizens:
		if citizen.education_level != level:
			continue
		total += 1
		match citizen.status:
			Citizen.Status.WORKING:
				working += 1
			Citizen.Status.UNEMPLOYED:
				unemployed += 1
			Citizen.Status.STUDYING:
				studying += 1

	var working_ratio: float = float(working) / float(total) if total > 0 else 0.0
	var unemployed_ratio: float = float(unemployed) / float(total) if total > 0 else 0.0
	return {
		"total": total,
		"working": working,
		"unemployed": unemployed,
		"studying": studying,
		"working_ratio": working_ratio,
		"unemployed_ratio": unemployed_ratio
	}

## Cumul total des diplomations obtenues depuis le début de la partie
func get_total_graduations() -> int:
	return total_graduations_count

## Cumul des diplomations obtenues pour un niveau de diplôme précis (1 à 3)
func get_graduations_for_level(level: Citizen.EducationLevel) -> int:
	return int(graduations_by_level.get(level, 0))

## Nombre d'habitants possédant actuellement au moins un diplôme (niveau >= 1)
func get_graduated_citizens_count() -> int:
	var count: int = 0
	for citizen: Citizen in citizens:
		if citizen.is_graduated():
			count += 1
	return count
