class_name Building
extends Node2D

enum BuildingType {
	PRODUCTION = 0,
	SCHOOL = 1
}

enum ProducedResourceType {
	NONE = 0,
	AGRICULTURAL = 1,
	INDUSTRIAL = 2
}

## Taille en cases de grille (1x1 pour une tuile 32x32, 2x2 pour 64x64, etc.)
@export var footprint: Vector2i = Vector2i(1, 1)

## Attributs propres au bâtiment
@export var display_name: String = "Bâtiment"
@export var building_cost: int = 100
@export var science_production: int = 10
@export var money_production: int = 10


@export_group("Population & Qualification")
@export var building_type: BuildingType = BuildingType.PRODUCTION
@export_range(0, 100) var max_capacity: int = 10
## Pour PRODUCTION : niveau requis pour travailler (1 à 3).
## Pour SCHOOL : niveau de diplôme obtenu à la sortie (entrée = ce niveau - 1).
@export var qualification_level: Citizen.EducationLevel = Citizen.EducationLevel.OUVRIER
@export var training_duration: float = 20.0

@export_group("Production de ressources")
@export var produced_resource: ProducedResourceType = ProducedResourceType.NONE
@export var base_resource_production: float = 0.0
@export var worker_resource_production: float = 0.0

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

## Calcule la production de ressource agricole/industrielle par cycle (0 si aucun travailleur assigné)
func get_resource_production() -> float:
	if is_constructing or is_queued_for_deletion() or produced_resource == ProducedResourceType.NONE:
		return 0.0
	if building_type != BuildingType.PRODUCTION:
		return 0.0
	var worker_count: int = get_assigned_count()
	if worker_count <= 0:
		return 0.0
	return maxf(base_resource_production + float(worker_count) * worker_resource_production, 0.0)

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

## Rectangle local couvrant le visuel du bâtiment (ou son footprint en repli)
func get_local_hit_rect() -> Rect2:
	if sprite and sprite.texture:
		var tex_size: Vector2 = sprite.region_rect.size if sprite.region_enabled else sprite.texture.get_size()
		var scaled_size: Vector2 = Vector2(absf(tex_size.x * sprite.scale.x), absf(tex_size.y * sprite.scale.y))
		return Rect2(sprite.position - scaled_size * 0.5, scaled_size)
	var tile_size: Vector2 = Vector2(footprint) * 32.0
	return Rect2(-tile_size * 0.5, tile_size)

## Demi-hauteur du bâtiment en pixels écran (prend en compte le scale parent et le zoom caméra)
func get_screen_half_height() -> float:
	var local_rect: Rect2 = get_local_hit_rect()
	var canvas_scale_y: float = absf(get_global_transform_with_canvas().get_scale().y)
	return local_rect.size.y * 0.5 * canvas_scale_y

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
