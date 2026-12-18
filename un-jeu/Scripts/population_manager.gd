class_name PopulationManager
extends Node

## Émis lorsque l'objectif d'élèves d'une école est modifié (+ / -)
signal school_cycle_target_changed(school: Building, new_target: int)
## Émis dès que l'effectif, la répartition ou l'activité de la population évolue
signal population_changed(total_population: int)
## Émis lorsqu'une école démarre un cycle de formation
signal school_cycle_started(school: Building, cycle_target: int)
## Émis lorsqu'une école démarre la formation individuelle d'un citoyen
signal school_training_started(school: Building, student_count: int, duration: float)
## Émis à la fin de la formation d'un citoyen
signal citizens_graduated(
	school: Building,
	new_level: Citizen.EducationLevel,
	graduated_count: int,
	total_graduations: int
)
## Émis lorsque tout le cycle d'une école est terminé
signal school_cycle_completed(school: Building, graduated_in_cycle: int)
## Émis lorsqu'un diplômé trouve immédiatement un poste en production
signal citizen_hired_on_graduation(citizen: Citizen, workplace: Building)

const FIXED_POPULATION: int = 100

@export_group("Population Initiale")
## Population fixe au démarrage de la partie (sans croissance automatique)
@export var initial_population: int = FIXED_POPULATION

## Liste complète des habitants de la ville
var citizens: Array[Citizen] = []
## Écoles ayant actuellement un cycle de formation actif
var active_schools: Array[Building] = []
## Ensemble des bâtiments placés enregistrés (production et écoles)
var registered_buildings: Array[Building] = []

## Compteurs cumulés de diplomations
var total_graduations_count: int = 0
var graduations_by_level: Dictionary = {
	Citizen.EducationLevel.OUVRIER: 0,
	Citizen.EducationLevel.TECHNICIEN: 0,
	Citizen.EducationLevel.INGENIEUR: 0
}

func _ready() -> void:
	for i: int in range(maxi(initial_population, 0)):
		citizens.append(Citizen.new(Citizen.EducationLevel.NONE, Citizen.Status.UNEMPLOYED))
	_notify_population_changed()

func _notify_population_changed() -> void:
	_refresh_all_schools_eligibility()
	population_changed.emit(citizens.size())

func _refresh_all_schools_eligibility() -> void:
	for bld: Building in registered_buildings:
		if not is_instance_valid(bld) or not bld.is_school():
			continue
		var eligible: int = get_school_eligible_count(bld.get_required_education_level())
		bld.set_has_eligible_students(eligible > 0)

func _process(delta: float) -> void:
	if active_schools.is_empty():
		return

	for i: int in range(active_schools.size() - 1, -1, -1):
		var school: Building = active_schools[i]
		if not is_instance_valid(school) or not school.is_cycle_active:
			active_schools.remove_at(i)
			continue
		if school.is_constructing:
			continue

		if school.is_training:
			if school.assigned_citizens.is_empty():
				_advance_school_next_student(school)
				_notify_population_changed()
				continue

			school.training_time_remaining = maxf(school.training_time_remaining - delta, 0.0)
			if school.training_time_remaining <= 0.0:
				_graduate_current_student(school)
			else:
				school.refresh_school_ui()
		elif school.is_waiting_for_citizen:
			if _try_enroll_and_start_next_student(school):
				_notify_population_changed()

## Enregistre un bâtiment placé ; les écoles démarrent automatiquement leur premier cycle après construction
func register_building(building: Building) -> void:
	if not is_instance_valid(building):
		return
	if not registered_buildings.has(building):
		registered_buildings.append(building)

	if building.is_school():
		building.set_has_eligible_students(get_school_eligible_count(building.get_required_education_level()) > 0)
		if building.is_constructing:
			if not building.construction_finished.is_connected(_on_school_construction_finished):
				building.construction_finished.connect(_on_school_construction_finished, CONNECT_ONE_SHOT)
		else:
			start_school_cycle(building)
	elif building.is_production():
		if building.is_constructing:
			if not building.construction_finished.is_connected(_on_production_construction_finished):
				building.construction_finished.connect(_on_production_construction_finished, CONNECT_ONE_SHOT)
		else:
			assign_to_production(building, building.get_available_slots())

func _on_school_construction_finished(building: Building) -> void:
	if not is_instance_valid(building) or not registered_buildings.has(building):
		return
	if building.is_school():
		building.set_has_eligible_students(get_school_eligible_count(building.get_required_education_level()) > 0)
		if not building.is_cycle_active:
			start_school_cycle(building)

func _on_production_construction_finished(building: Building) -> void:
	if not is_instance_valid(building) or not registered_buildings.has(building):
		return
	if building.is_production():
		assign_to_production(building, building.get_available_slots())

# =============================================================================
# GESTION DES ÉCOLES (FORMATION PERSONNE PAR PERSONNE & CYCLES)
# =============================================================================

## Vérifie si une école peut démarrer ou relancer un cycle de formation
func can_start_school_cycle(school: Building) -> bool:
	return (
		is_instance_valid(school)
		and school.is_school()
		and not school.is_constructing
		and not school.is_cycle_active
		and int(school.get_granted_education_level()) >= int(Citizen.EducationLevel.OUVRIER)
		and get_school_eligible_count(school.get_required_education_level()) > 0
	)

## Alias rétro-compatible avec l'ancienne API
func can_start_school_training(school: Building) -> bool:
	return can_start_school_cycle(school)

## Démarre un cycle de formation séquentielle (personne par personne)
func start_school_cycle(school: Building) -> bool:
	if not can_start_school_cycle(school):
		return false

	school.is_cycle_active = true
	school.cycle_completed_count = 0
	var requested_target: int = maxi(school.get_effective_cycle_target(), school.assigned_citizens.size())
	school.cycle_target_count = clampi(requested_target, 1, maxi(school.max_capacity, 1))
	school.is_waiting_for_citizen = false
	school.is_training = false
	school.training_time_remaining = 0.0

	if not active_schools.has(school):
		active_schools.append(school)

	school_cycle_started.emit(school, school.cycle_target_count)
	_advance_school_next_student(school)
	_notify_population_changed()
	return true

## Alias rétro-compatible : relance ou démarre le cycle de formation de l'école
func start_school_training(school: Building) -> bool:
	return start_school_cycle(school)

## Ajuste le nombre de citoyens visés pour le cycle courant de l'école (+ / -)
func adjust_school_cycle_target(school: Building, delta: int) -> int:
	if not is_instance_valid(school) or not school.is_school() or delta == 0:
		return 0

	var min_target: int = 1
	if school.is_cycle_active:
		min_target = maxi(school.cycle_completed_count + school.assigned_citizens.size(), 1)
	var max_target: int = maxi(school.max_capacity, 1)
	var old_target: int = school.get_effective_cycle_target()
	var new_target: int = clampi(old_target + delta, min_target, max_target)

	school.cycle_target_count = new_target
	school.refresh_school_ui()
	if new_target != old_target:
		school_cycle_target_changed.emit(school, new_target)
		_notify_population_changed()
	return new_target

## Passe à l'élève suivant dans le cycle, ou termine le cycle si l'objectif est atteint
func _advance_school_next_student(school: Building) -> void:
	if not is_instance_valid(school) or not school.is_cycle_active:
		return

	if school.cycle_completed_count >= school.cycle_target_count and school.assigned_citizens.is_empty():
		_complete_school_cycle(school)
		return

	if not _try_enroll_and_start_next_student(school):
		school.is_training = false
		school.is_waiting_for_citizen = true
		school.training_time_remaining = 0.0
		school.has_eligible_students = get_school_eligible_count(school.get_required_education_level()) > 0
		school.refresh_school_ui()

## Tente d'inscrire (si besoin) 1 habitant éligible et de lancer sa formation individuelle
func _try_enroll_and_start_next_student(school: Building) -> bool:
	if school.assigned_citizens.is_empty():
		var req_level: Citizen.EducationLevel = school.get_required_education_level()
		var next_student: Citizen = _claim_citizen_for_school(req_level)
		if next_student == null:
			return false
		next_student.assign_to_school(school)
		school.assigned_citizens.append(next_student)

	school.is_waiting_for_citizen = false
	school.is_training = true
	school.training_time_remaining = maxf(school.training_duration, 0.0)

	if school.training_time_remaining <= 0.0:
		_graduate_current_student(school)
		return true

	school_training_started.emit(school, 1, school.training_time_remaining)
	school.refresh_school_ui()
	return true

## Diplôme uniquement le citoyen actuellement en cours de formation (index 0)
func _graduate_current_student(school: Building) -> void:
	if not is_instance_valid(school):
		return

	if school.assigned_citizens.is_empty():
		_advance_school_next_student(school)
		return

	var graduate: Citizen = school.assigned_citizens.pop_front()
	var granted_level: Citizen.EducationLevel = school.get_granted_education_level()

	if graduate != null:
		graduate.graduate()
		total_graduations_count += 1
		graduations_by_level[granted_level] = int(graduations_by_level.get(granted_level, 0)) + 1
		_seek_and_assign_job(graduate)
		citizens_graduated.emit(school, granted_level, 1, total_graduations_count)

	school.cycle_completed_count += 1
	if school.cycle_completed_count >= school.cycle_target_count and school.assigned_citizens.is_empty():
		_complete_school_cycle(school)
	else:
		_advance_school_next_student(school)

	_notify_population_changed()

## Finalise le cycle complet de l'école et attend une relance manuelle du joueur
func _complete_school_cycle(school: Building) -> void:
	active_schools.erase(school)
	school.is_cycle_active = false
	school.is_training = false
	school.is_waiting_for_citizen = false
	school.cycle_completed_once = true
	school.training_time_remaining = 0.0
	school.has_eligible_students = get_school_eligible_count(school.get_required_education_level()) > 0
	school.refresh_school_ui()
	school_cycle_completed.emit(school, school.cycle_completed_count)

## Cherche immédiatement un poste vacant correspondant au nouveau diplôme dans les bâtiments placés
## Priorise les bâtiments vitaux (nourriture / pilules) avant la production d'argent pure
func _seek_and_assign_job(citizen: Citizen) -> Building:
	if citizen == null or not citizen.can_work():
		return null

	for vital_only: bool in [true, false]:
		for bld: Building in registered_buildings:
			if not is_instance_valid(bld) or bld.is_constructing or not bld.is_production():
				continue
			var is_vital: bool = int(bld.produced_resource) != int(Building.ProducedResourceType.NONE)
			if vital_only and not is_vital:
				continue
			if bld.get_required_education_level() == citizen.education_level and bld.get_available_slots() > 0:
				citizen.assign_job(bld)
				bld.assigned_citizens.append(citizen)
				bld.refresh_full_badge()
				citizen_hired_on_graduation.emit(citizen, bld)
				return bld

	return null

## Vérifie si l'on peut attribuer manuellement `amount` habitants à une école
func can_assign_to_school(school: Building, amount: int = 1) -> bool:
	if not is_instance_valid(school) or not school.is_school() or school.is_constructing or amount <= 0:
		return false
	if int(school.get_granted_education_level()) < int(Citizen.EducationLevel.OUVRIER):
		return false
	if school.get_available_slots() < amount:
		return false
	return get_school_eligible_count(school.get_required_education_level()) >= amount

## Attribue jusqu'à `amount` habitants éligibles à l'école (statut STUDYING)
func assign_to_school(school: Building, amount: int = 1) -> int:
	if not is_instance_valid(school) or not school.is_school() or school.is_constructing or amount <= 0:
		return 0
	if int(school.get_granted_education_level()) < int(Citizen.EducationLevel.OUVRIER):
		return 0
	var slots: int = mini(amount, school.get_available_slots())
	if slots <= 0:
		return 0

	var req_level: Citizen.EducationLevel = school.get_required_education_level()
	var assigned: int = 0
	for _i: int in range(slots):
		var citizen: Citizen = _claim_citizen_for_school(req_level)
		if citizen == null:
			break
		citizen.assign_to_school(school)
		school.assigned_citizens.append(citizen)
		assigned += 1

	if assigned > 0:
		if school.is_cycle_active:
			var needed_target: int = school.cycle_completed_count + school.assigned_citizens.size()
			if needed_target > school.cycle_target_count:
				school.cycle_target_count = mini(needed_target, maxi(school.max_capacity, 1))
			if school.is_waiting_for_citizen:
				_advance_school_next_student(school)
		_notify_population_changed()
	return assigned

## Sélectionne 1 citoyen éligible pour entrer en formation :
## 1) Un chômeur du niveau requis en priorité
## 2) Sinon (Lycée / Université), retire 1 travailleur d'un bâtiment de production
##    (en privilégiant les bâtiments sans ressource vitale et les plus remplis)
func _claim_citizen_for_school(req_level: Citizen.EducationLevel) -> Citizen:
	var unemployed: Array[Citizen] = get_unemployed_citizens(req_level)
	if not unemployed.is_empty():
		return unemployed[0]

	if req_level <= Citizen.EducationLevel.NONE:
		return null

	var best_workplace: Building = null
	var best_is_non_vital: bool = false
	var best_worker_count: int = -1

	for bld: Building in registered_buildings:
		if not is_instance_valid(bld) or bld.is_constructing or not bld.is_production():
			continue
		if bld.assigned_citizens.is_empty():
			continue
		var has_matching_worker: bool = false
		for c: Citizen in bld.assigned_citizens:
			if c != null and c.education_level == req_level and c.status == Citizen.Status.WORKING:
				has_matching_worker = true
				break
		if not has_matching_worker:
			continue

		var is_non_vital: bool = bld.produced_resource == Building.ProducedResourceType.NONE
		var worker_count: int = bld.get_assigned_count()
		if (
			best_workplace == null
			or (is_non_vital and not best_is_non_vital)
			or (is_non_vital == best_is_non_vital and worker_count > best_worker_count)
		):
			best_workplace = bld
			best_is_non_vital = is_non_vital
			best_worker_count = worker_count

	if best_workplace != null:
		for i: int in range(best_workplace.assigned_citizens.size() - 1, -1, -1):
			var worker: Citizen = best_workplace.assigned_citizens[i]
			if worker != null and worker.education_level == req_level and worker.status == Citizen.Status.WORKING:
				best_workplace.assigned_citizens.remove_at(i)
				best_workplace.refresh_full_badge()
				worker.leave_activity()
				return worker

	# Filet de sécurité si un travailleur n'était pas rattaché à un bâtiment enregistré
	for citizen: Citizen in citizens:
		if citizen.status == Citizen.Status.WORKING and citizen.education_level == req_level:
			var wp: Building = citizen.assigned_building as Building
			if is_instance_valid(wp):
				wp.assigned_citizens.erase(citizen)
				wp.refresh_full_badge()
			citizen.leave_activity()
			return citizen

	return null

## Retire jusqu'à `amount` habitants en attente dans l'école (sans interrompre l'élève en cours)
func unassign_from_school(school: Building, amount: int = 1) -> int:
	if not is_instance_valid(school) or not school.is_school() or amount <= 0:
		return 0
	if school.is_training:
		var removable: int = maxi(school.assigned_citizens.size() - 1, 0)
		if removable <= 0:
			return 0
		return _unassign_from_building(school, mini(amount, removable))
	return _unassign_from_building(school, amount)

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
		from_building.refresh_full_badge()
		to_building.refresh_full_badge()
		_notify_population_changed()
	return moved

## Libère tous les habitants rattachés à un bâtiment (ex. lors de sa destruction)
func release_building(building: Building) -> void:
	if not is_instance_valid(building):
		return

	active_schools.erase(building)
	registered_buildings.erase(building)
	var had_changes: bool = building.is_training or building.is_cycle_active or not building.assigned_citizens.is_empty()

	for citizen: Citizen in building.assigned_citizens:
		if citizen != null:
			citizen.leave_activity()

	building.assigned_citizens.clear()
	building.is_cycle_active = false
	building.is_training = false
	building.is_waiting_for_citizen = false
	building.training_time_remaining = 0.0
	if building.is_school():
		building.refresh_school_ui()
	building.refresh_full_badge()

	if had_changes:
		_notify_population_changed()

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

	building.refresh_full_badge()
	_notify_population_changed()
	return to_assign

func _unassign_from_building(building: Building, amount: int) -> int:
	if amount <= 0 or building.assigned_citizens.is_empty():
		return 0

	var to_remove: int = mini(amount, building.assigned_citizens.size())
	for i: int in range(to_remove):
		var citizen: Citizen = building.assigned_citizens.pop_back()
		if citizen != null:
			citizen.leave_activity()

	building.refresh_full_badge()
	_notify_population_changed()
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

## Compte le nombre d'habitants pouvant entrer en formation pour un niveau requis donné
## (chômeurs en priorité, ainsi que les travailleurs mobilisables pour Lycée / Université)
func get_school_eligible_count(level: Citizen.EducationLevel) -> int:
	var count: int = get_unemployed_count_by_education(level)
	if level > Citizen.EducationLevel.NONE:
		count += get_working_count_by_education(level)
	return count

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

# =============================================================================
# OUTILS DEBUG
# =============================================================================

## Ajoute des citoyens d'un niveau d'éducation donné (affecte un poste libre si diplômé)
func debug_add_citizens(level: Citizen.EducationLevel, count: int) -> int:
	var safe_count: int = maxi(count, 0)
	if safe_count <= 0:
		return 0
	for _i: int in range(safe_count):
		var citizen := Citizen.new(level, Citizen.Status.UNEMPLOYED)
		citizens.append(citizen)
		if level > Citizen.EducationLevel.NONE:
			_seek_and_assign_job(citizen)
	_notify_population_changed()
	return safe_count

## Diplôme immédiatement l'élève en cours dans chaque école active en formation
func debug_graduate_active_students() -> int:
	var graduated: int = 0
	var schools_copy: Array[Building] = active_schools.duplicate()
	for school: Building in schools_copy:
		if not is_instance_valid(school) or school.is_constructing:
			continue
		if school.is_training and not school.assigned_citizens.is_empty():
			_graduate_current_student(school)
			graduated += 1
	return graduated

## Relance toutes les écoles inactives ou dont le cycle est terminé
func debug_relaunch_idle_schools() -> int:
	var relaunched: int = 0
	for bld: Building in registered_buildings:
		if is_instance_valid(bld) and can_start_school_cycle(bld):
			if start_school_cycle(bld):
				relaunched += 1
	return relaunched
