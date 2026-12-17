class_name ResourceManager
extends Node

## Émis à chaque évolution des stocks, taux de production ou minuteurs de pénurie
signal resources_updated()
## Émis lorsque l'ère des pilules (palier 3) est activée ou réinitialisée
signal pill_era_changed(active: bool)
## Émis lorsqu'une ressource reste vide au-delà du délai de grâce
signal game_over_triggered(resource_type: int, reason: String)

@export_group("Produit Agricole")
@export var agricultural_max: float = 100.0
@export var agricultural_initial: float = 70.0
@export var agricultural_production_interval: float = 6.0
@export var agricultural_need_interval: float = 6.0
@export var agricultural_need_amount: float = 15.0
@export var agricultural_grace_duration: float = 20.0

@export_group("Pilules")
@export var pill_max: float = 100.0
@export var pill_initial_on_unlock: float = 90.0
@export var pill_production_interval: float = 7.0
@export var pill_need_interval: float = 7.0
@export var pill_need_amount: float = 12.0
@export var pill_grace_duration: float = 25.0

var buildings_container: Node2D = null
var is_paused_external: bool = false
var pills_unlocked: bool = false
var pill_era_active: bool = false
var game_over_emitted: bool = false

var _states: Dictionary = {}
var _pill_era_grace_remaining: float = 25.0

func _ready() -> void:
	if not buildings_container:
		buildings_container = get_node_or_null("../Buildings") as Node2D
	if _states.is_empty():
		reset_resources(false)

## Associe le conteneur des bâtiments placés sur la carte
func setup(buildings_parent: Node2D) -> void:
	buildings_container = buildings_parent

## Réinitialise les stocks, minuteries et états de pénurie
func reset_resources(start_pill_era: bool = false) -> void:
	pills_unlocked = start_pill_era
	pill_era_active = start_pill_era
	game_over_emitted = false
	_pill_era_grace_remaining = maxf(pill_grace_duration, 0.1)

	_states[Building.ProducedResourceType.AGRICULTURAL] = _make_state(
		agricultural_initial,
		agricultural_max,
		agricultural_production_interval,
		agricultural_need_interval,
		agricultural_grace_duration,
		start_pill_era
	)
	_states[Building.ProducedResourceType.PILL] = _make_state(
		pill_initial_on_unlock if pill_era_active else 0.0,
		pill_max,
		pill_production_interval,
		pill_need_interval,
		pill_grace_duration,
		pill_era_active
	)

	pill_era_changed.emit(pill_era_active)
	resources_updated.emit()

## Active l'ère des pilules (palier 3 / Labo) : les deux jauges sont consommées, Game Over seulement si les deux sont vides
func activate_pill_era() -> void:
	if pill_era_active and pills_unlocked:
		return

	pill_era_active = true
	pills_unlocked = true
	_pill_era_grace_remaining = maxf(pill_grace_duration, 0.1)

	var agri_state: Dictionary = _states.get(Building.ProducedResourceType.AGRICULTURAL, {})
	if not agri_state.is_empty():
		agri_state["consumption_active"] = true
		agri_state["in_shortage"] = false
		agri_state["grace_remaining"] = maxf(agricultural_grace_duration, 0.1)

	_states[Building.ProducedResourceType.PILL] = _make_state(
		pill_initial_on_unlock,
		pill_max,
		pill_production_interval,
		pill_need_interval,
		pill_grace_duration,
		true
	)

	pill_era_changed.emit(true)
	resources_updated.emit()

## Alias rétro-compatible pour débloquer les pilules et entrer dans l'ère des pilules
func unlock_pills() -> void:
	activate_pill_era()

## Définit directement le stock d'une ressource (outil debug)
func set_resource_amount(resource_type: int, new_amount: float) -> void:
	var state: Dictionary = _states.get(resource_type, {})
	var cfg: Dictionary = _get_resource_config(resource_type)
	if state.is_empty() or cfg.is_empty():
		return
	if resource_type == Building.ProducedResourceType.PILL and not (pill_era_active or pills_unlocked):
		activate_pill_era()
		state = _states.get(resource_type, {})
		cfg = _get_resource_config(resource_type)

	var max_val: float = maxf(float(state["max"]), 1.0)
	var clamped: float = clampf(new_amount, 0.0, max_val)
	state["amount"] = clamped

	if clamped <= 0.0:
		state["consumption_active"] = true
	else:
		var safe_grace: float = maxf(float(cfg["grace_duration"]), 0.1)
		state["in_shortage"] = false
		state["grace_remaining"] = safe_grace
		if pill_era_active:
			_pill_era_grace_remaining = maxf(pill_grace_duration, 0.1)
			var agri_state: Dictionary = _states.get(Building.ProducedResourceType.AGRICULTURAL, {})
			var pill_state: Dictionary = _states.get(Building.ProducedResourceType.PILL, {})
			if not agri_state.is_empty():
				agri_state["in_shortage"] = false
				agri_state["grace_remaining"] = maxf(agricultural_grace_duration, 0.1)
			if not pill_state.is_empty():
				pill_state["in_shortage"] = false
				pill_state["grace_remaining"] = maxf(pill_grace_duration, 0.1)

	resources_updated.emit()

## Ajoute ou retire une quantité sur une ressource (outil debug)
func add_resource_amount(resource_type: int, delta_amount: float) -> void:
	var state: Dictionary = _states.get(resource_type, {})
	if state.is_empty():
		return
	set_resource_amount(resource_type, float(state["amount"]) + delta_amount)

func _process(delta: float) -> void:
	if delta <= 0.0 or is_paused_external or game_over_emitted:
		return

	var rates: Dictionary = get_production_rates()

	_step_resource_type(Building.ProducedResourceType.AGRICULTURAL, rates, delta)

	if pill_era_active or pills_unlocked:
		_step_resource_type(Building.ProducedResourceType.PILL, rates, delta)

	_evaluate_shortage_and_game_over(delta)
	resources_updated.emit()

## Calcule la production par cycle de chaque type de ressource
func get_production_rates() -> Dictionary:
	var rates: Dictionary = {
		Building.ProducedResourceType.AGRICULTURAL: 0.0,
		Building.ProducedResourceType.PILL: 0.0
	}
	if not is_instance_valid(buildings_container):
		return rates

	for child: Node in buildings_container.get_children():
		var bld: Building = child as Building
		if not is_instance_valid(bld) or bld.is_queued_for_deletion():
			continue
		var res_type: int = int(bld.produced_resource)
		if res_type == Building.ProducedResourceType.NONE:
			continue
		rates[res_type] = float(rates.get(res_type, 0.0)) + bld.get_resource_production()

	return rates

## Retourne un instantané complet de l'état d'une ressource pour l'affichage HUD
func get_resource_snapshot(resource_type: int) -> Dictionary:
	var state: Dictionary = _states.get(resource_type, {})
	var cfg: Dictionary = _get_resource_config(resource_type)
	if state.is_empty() or cfg.is_empty():
		return {
			"amount": 0.0,
			"max": 100.0,
			"ratio": 0.0,
			"prod_timer": 0.0,
			"production_interval": 5.0,
			"need_timer": 0.0,
			"need_interval": 1.0,
			"need_amount": 0.0,
			"grace_remaining": 0.0,
			"grace_duration": 1.0,
			"in_shortage": false,
			"is_empty": true,
			"unlocked": false,
			"consumption_active": false,
			"pill_era_active": pill_era_active,
			"production_rate": 0.0
		}

	var rates: Dictionary = get_production_rates()
	var max_val: float = maxf(float(state["max"]), 1.0)
	var amount_val: float = float(state["amount"])

	return {
		"amount": amount_val,
		"max": max_val,
		"ratio": clampf(amount_val / max_val, 0.0, 1.0),
		"prod_timer": float(state["prod_timer"]),
		"production_interval": float(cfg["prod_interval"]),
		"need_timer": float(state["need_timer"]),
		"need_interval": float(cfg["need_interval"]),
		"need_amount": float(cfg["need_amount"]),
		"grace_remaining": float(state["grace_remaining"]),
		"grace_duration": float(cfg["grace_duration"]),
		"in_shortage": bool(state["in_shortage"]),
		"is_empty": amount_val <= 0.0,
		"unlocked": bool(cfg["unlocked"]),
		"consumption_active": bool(state.get("consumption_active", true)),
		"pill_era_active": pill_era_active,
		"production_rate": float(rates.get(resource_type, 0.0))
	}

func _get_resource_config(resource_type: int) -> Dictionary:
	match resource_type:
		Building.ProducedResourceType.AGRICULTURAL:
			return {
				"prod_interval": agricultural_production_interval,
				"need_interval": agricultural_need_interval,
				"need_amount": agricultural_need_amount,
				"grace_duration": agricultural_grace_duration,
				"unlocked": true
			}
		Building.ProducedResourceType.PILL:
			return {
				"prod_interval": pill_production_interval,
				"need_interval": pill_need_interval,
				"need_amount": pill_need_amount,
				"grace_duration": pill_grace_duration,
				"unlocked": pills_unlocked or pill_era_active
			}
		_:
			return {}

func _step_resource_type(resource_type: int, rates: Dictionary, delta: float) -> void:
	var cfg: Dictionary = _get_resource_config(resource_type)
	if cfg.is_empty():
		return
	_step_resource(
		resource_type,
		float(rates.get(resource_type, 0.0)),
		float(cfg["prod_interval"]),
		float(cfg["need_interval"]),
		float(cfg["need_amount"]),
		float(cfg["grace_duration"]),
		delta
	)

func _make_state(
	initial_val: float,
	max_val: float,
	prod_interval: float,
	need_interval: float,
	grace: float,
	start_consumption_active: bool = true
) -> Dictionary:
	var safe_max: float = maxf(max_val, 1.0)
	return {
		"amount": clampf(initial_val, 0.0, safe_max),
		"max": safe_max,
		"prod_timer": maxf(prod_interval, 0.1),
		"need_timer": maxf(need_interval, 0.1),
		"grace_remaining": maxf(grace, 0.1),
		"in_shortage": false,
		"consumption_active": start_consumption_active
	}

func _step_resource(
	resource_type: int,
	production_per_cycle: float,
	prod_interval: float,
	need_interval: float,
	need_amount: float,
	grace_duration: float,
	delta: float
) -> void:
	var state: Dictionary = _states.get(resource_type, {})
	if state.is_empty():
		return

	var safe_prod_interval: float = maxf(prod_interval, 0.1)
	var safe_need_interval: float = maxf(need_interval, 0.1)
	var safe_grace: float = maxf(grace_duration, 0.1)
	var max_val: float = float(state["max"])

	if production_per_cycle > 0.0:
		state["consumption_active"] = true
		state["prod_timer"] = float(state["prod_timer"]) - delta
		while float(state["prod_timer"]) <= 0.0:
			state["prod_timer"] = float(state["prod_timer"]) + safe_prod_interval
			state["amount"] = minf(float(state["amount"]) + production_per_cycle, max_val)
	else:
		state["prod_timer"] = safe_prod_interval

	if not bool(state.get("consumption_active", true)):
		state["need_timer"] = safe_need_interval
		state["grace_remaining"] = safe_grace
		state["in_shortage"] = false
		return

	state["need_timer"] = float(state["need_timer"]) - delta
	while float(state["need_timer"]) <= 0.0:
		state["need_timer"] = float(state["need_timer"]) + safe_need_interval
		state["amount"] = maxf(float(state["amount"]) - maxf(need_amount, 0.0), 0.0)

func _evaluate_shortage_and_game_over(delta: float) -> void:
	var agri_state: Dictionary = _states.get(Building.ProducedResourceType.AGRICULTURAL, {})
	if agri_state.is_empty():
		return

	var safe_agri_grace: float = maxf(agricultural_grace_duration, 0.1)

	if not pill_era_active:
		if bool(agri_state.get("consumption_active", false)) and float(agri_state["amount"]) <= 0.0:
			agri_state["in_shortage"] = true
			agri_state["grace_remaining"] = maxf(float(agri_state["grace_remaining"]) - delta, 0.0)
			if float(agri_state["grace_remaining"]) <= 0.0 and not game_over_emitted:
				game_over_emitted = true
				game_over_triggered.emit(
					Building.ProducedResourceType.AGRICULTURAL,
					_get_game_over_reason(Building.ProducedResourceType.AGRICULTURAL)
				)
		else:
			agri_state["in_shortage"] = false
			agri_state["grace_remaining"] = safe_agri_grace
		return

	var pill_state: Dictionary = _states.get(Building.ProducedResourceType.PILL, {})
	if pill_state.is_empty():
		return

	var safe_pill_grace: float = maxf(pill_grace_duration, 0.1)
	var agri_empty: bool = float(agri_state["amount"]) <= 0.0
	var pill_empty: bool = float(pill_state["amount"]) <= 0.0

	if agri_empty and pill_empty:
		_pill_era_grace_remaining = maxf(_pill_era_grace_remaining - delta, 0.0)
		agri_state["in_shortage"] = true
		pill_state["in_shortage"] = true
		agri_state["grace_remaining"] = _pill_era_grace_remaining
		pill_state["grace_remaining"] = _pill_era_grace_remaining
		if _pill_era_grace_remaining <= 0.0 and not game_over_emitted:
			game_over_emitted = true
			game_over_triggered.emit(
				Building.ProducedResourceType.PILL,
				"Pénurie alimentaire critique !\nVos réserves de produits agricoles et de pilules sont restées vides trop longtemps."
			)
	else:
		_pill_era_grace_remaining = safe_pill_grace
		agri_state["in_shortage"] = false
		pill_state["in_shortage"] = false
		agri_state["grace_remaining"] = safe_agri_grace
		pill_state["grace_remaining"] = safe_pill_grace

func _get_game_over_reason(resource_type: int) -> String:
	match resource_type:
		Building.ProducedResourceType.AGRICULTURAL:
			return "Pénurie de Produits Agricoles !\nVos réserves alimentaires sont restées vides trop longtemps."
		Building.ProducedResourceType.PILL:
			return "Pénurie de Pilules !\nLa population manque de pilules nutritives pour survivre."
		_:
			return "Pénurie critique !"
