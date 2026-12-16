class_name ResourceManager
extends Node

## Émis à chaque évolution des stocks, taux de production ou minuteurs de pénurie
signal resources_updated()
## Émis lorsque la ressource industrielle est débloquée (ou réinitialisée)
signal industrial_unlocked_changed(unlocked: bool)
## Émis lorsqu'une ressource reste vide au-delà du délai de grâce
signal game_over_triggered(resource_type: int, reason: String)

@export_group("Produit Agricole")
@export var agricultural_max: float = 100.0
@export var agricultural_initial: float = 60.0
@export var agricultural_production_interval: float = 5.0
@export var agricultural_need_interval: float = 5.0
@export var agricultural_need_amount: float = 15.0
@export var agricultural_grace_duration: float = 12.0

@export_group("Produit Industriel")
@export var industrial_max: float = 100.0
@export var industrial_initial_on_unlock: float = 60.0
@export var industrial_production_interval: float = 5.0
@export var industrial_need_interval: float = 5.0
@export var industrial_need_amount: float = 15.0
@export var industrial_grace_duration: float = 12.0

var buildings_container: Node2D = null
var is_paused_external: bool = false
var industrial_unlocked: bool = false
var game_over_emitted: bool = false

var _states: Dictionary = {}

func _ready() -> void:
	if not buildings_container:
		buildings_container = get_node_or_null("../Buildings") as Node2D
	if _states.is_empty():
		reset_resources(false)

## Associe le conteneur des bâtiments placés sur la carte
func setup(buildings_parent: Node2D) -> void:
	buildings_container = buildings_parent

## Réinitialise les stocks, minuteries et états de pénurie
func reset_resources(start_industrial_unlocked: bool = false) -> void:
	industrial_unlocked = start_industrial_unlocked
	game_over_emitted = false

	_states[Building.ProducedResourceType.AGRICULTURAL] = _make_state(
		agricultural_initial,
		agricultural_max,
		agricultural_production_interval,
		agricultural_need_interval,
		agricultural_grace_duration,
		false
	)
	_states[Building.ProducedResourceType.INDUSTRIAL] = _make_state(
		industrial_initial_on_unlock if industrial_unlocked else 0.0,
		industrial_max,
		industrial_production_interval,
		industrial_need_interval,
		industrial_grace_duration,
		industrial_unlocked
	)

	industrial_unlocked_changed.emit(industrial_unlocked)
	resources_updated.emit()

## Active la ressource industrielle avec un stock initial de départ
func unlock_industrial() -> void:
	if industrial_unlocked:
		return

	industrial_unlocked = true
	_states[Building.ProducedResourceType.INDUSTRIAL] = _make_state(
		industrial_initial_on_unlock,
		industrial_max,
		industrial_production_interval,
		industrial_need_interval,
		industrial_grace_duration,
		true
	)

	industrial_unlocked_changed.emit(true)
	resources_updated.emit()

func _process(delta: float) -> void:
	if delta <= 0.0 or is_paused_external or game_over_emitted:
		return

	var rates: Dictionary = get_production_rates()

	_step_resource(
		Building.ProducedResourceType.AGRICULTURAL,
		float(rates.get(Building.ProducedResourceType.AGRICULTURAL, 0.0)),
		agricultural_production_interval,
		agricultural_need_interval,
		agricultural_need_amount,
		agricultural_grace_duration,
		delta
	)

	if industrial_unlocked and not game_over_emitted:
		_step_resource(
			Building.ProducedResourceType.INDUSTRIAL,
			float(rates.get(Building.ProducedResourceType.INDUSTRIAL, 0.0)),
			industrial_production_interval,
			industrial_need_interval,
			industrial_need_amount,
			industrial_grace_duration,
			delta
		)

	resources_updated.emit()

## Calcule la production par cycle de chaque type de ressource
func get_production_rates() -> Dictionary:
	var rates: Dictionary = {
		Building.ProducedResourceType.AGRICULTURAL: 0.0,
		Building.ProducedResourceType.INDUSTRIAL: 0.0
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
	if state.is_empty():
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
			"unlocked": false,
			"consumption_active": false,
			"production_rate": 0.0
		}

	var is_agri: bool = resource_type == Building.ProducedResourceType.AGRICULTURAL
	var rates: Dictionary = get_production_rates()
	var max_val: float = maxf(float(state["max"]), 1.0)
	var amount_val: float = float(state["amount"])

	return {
		"amount": amount_val,
		"max": max_val,
		"ratio": clampf(amount_val / max_val, 0.0, 1.0),
		"prod_timer": float(state["prod_timer"]),
		"production_interval": agricultural_production_interval if is_agri else industrial_production_interval,
		"need_timer": float(state["need_timer"]),
		"need_interval": agricultural_need_interval if is_agri else industrial_need_interval,
		"need_amount": agricultural_need_amount if is_agri else industrial_need_amount,
		"grace_remaining": float(state["grace_remaining"]),
		"grace_duration": agricultural_grace_duration if is_agri else industrial_grace_duration,
		"in_shortage": bool(state["in_shortage"]),
		"unlocked": true if is_agri else industrial_unlocked,
		"consumption_active": bool(state.get("consumption_active", true)),
		"production_rate": float(rates.get(resource_type, 0.0))
	}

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
		"in_shortage": initial_val <= 0.0,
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

	if float(state["amount"]) <= 0.0:
		state["in_shortage"] = true
		state["grace_remaining"] = maxf(float(state["grace_remaining"]) - delta, 0.0)
		if float(state["grace_remaining"]) <= 0.0 and not game_over_emitted:
			game_over_emitted = true
			game_over_triggered.emit(resource_type, _get_game_over_reason(resource_type))
	else:
		state["in_shortage"] = false
		state["grace_remaining"] = safe_grace

func _get_game_over_reason(resource_type: int) -> String:
	if resource_type == Building.ProducedResourceType.AGRICULTURAL:
		return "Pénurie de Produits Agricoles !\nVos réserves alimentaires sont restées vides trop longtemps."
	return "Pénurie de Produits Industriels !\nL'économie industrielle de la ville s'est effondrée."
