class_name Building
extends Node2D

enum BuildingType {
	PRODUCTION = 0,
	SCHOOL = 1
}

## Taille en cases de grille (1x1 pour une tuile 32x32, 2x2 pour 64x64, etc.)
@export var footprint: Vector2i = Vector2i(1, 1)

## Attributs propres au bâtiment
@export var building_cost: int = 100
@export var science_production: int = 10

@export_group("Population & Qualification")
@export var building_type: BuildingType = BuildingType.PRODUCTION
@export_range(0, 100) var max_capacity: int = 10
## Pour PRODUCTION : niveau requis pour travailler (1 à 3).
## Pour SCHOOL : niveau de diplôme obtenu à la sortie (entrée = ce niveau - 1).
@export var qualification_level: Citizen.EducationLevel = Citizen.EducationLevel.OUVRIER
@export var training_duration: float = 20.0

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D") as Sprite2D
@onready var chantier_anim: AnimatedSprite2D = get_node_or_null("ChantierAnim") as AnimatedSprite2D

## Coordonnées des cases de grille occupées par ce bâtiment
var occupied_cells: Array[Vector2i] = []
var is_constructing: bool = false
var _final_scale: Vector2 = Vector2.ONE

## Habitants actuellement attribués à ce bâtiment (étudiants ou travailleurs)
var assigned_citizens: Array[Citizen] = []
var is_training: bool = false
var training_time_remaining: float = 0.0

func setup(cells: Array[Vector2i]) -> void:
	occupied_cells = cells
	_play_construction_animation()

func is_school() -> bool:
	return building_type == BuildingType.SCHOOL

func is_production() -> bool:
	return building_type == BuildingType.PRODUCTION

func get_assigned_count() -> int:
	return assigned_citizens.size()

func get_available_slots() -> int:
	return maxi(max_capacity - assigned_citizens.size(), 0)

func is_full() -> bool:
	return assigned_citizens.size() >= max_capacity

func get_granted_education_level() -> Citizen.EducationLevel:
	return qualification_level

func get_required_education_level() -> Citizen.EducationLevel:
	if is_school():
		return maxi(int(qualification_level) - 1, 0) as Citizen.EducationLevel
	return qualification_level

func get_training_progress() -> float:
	if not is_training or training_duration <= 0.0:
		return 0.0
	return clampf(1.0 - (training_time_remaining / training_duration), 0.0, 1.0)

func _play_construction_animation() -> void:
	if not sprite or not chantier_anim or not chantier_anim.sprite_frames:
		return
	if not chantier_anim.sprite_frames.has_animation(&"construction"):
		return

	is_constructing = true
	_final_scale = sprite.scale
	sprite.visible = false

	chantier_anim.scale = Vector2(footprint)
	chantier_anim.visible = true
	chantier_anim.frame = 0
	if not chantier_anim.animation_finished.is_connected(_on_construction_finished):
		chantier_anim.animation_finished.connect(_on_construction_finished, CONNECT_ONE_SHOT)
	chantier_anim.play(&"construction")

func _on_construction_finished() -> void:
	is_constructing = false
	if is_instance_valid(chantier_anim):
		chantier_anim.visible = false
	if is_instance_valid(sprite):
		sprite.visible = true
		sprite.scale = _final_scale * Vector2(1.18, 0.82)
		var pop: Tween = create_tween()
		pop.tween_property(sprite, "scale", _final_scale, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
