class_name Building
extends Node2D

## Taille en cases de grille (1x1 pour une tuile 32x32, 2x2 pour 64x64, etc.)
@export var footprint: Vector2i = Vector2i(1, 1)

## Attributs propres au bâtiment
@export var building_cost: int = 100
@export var science_production: int = 10
@export var money_production: int = 10


@onready var sprite: Sprite2D = $Sprite2D
@onready var chantier_anim: AnimatedSprite2D = $ChantierAnim

## Coordonnées des cases de grille occupées par ce bâtiment
var occupied_cells: Array[Vector2i] = []
var is_constructing: bool = false
var _final_scale: Vector2 = Vector2.ONE

func setup(cells: Array[Vector2i]) -> void:
	occupied_cells = cells
	_play_construction_animation()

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
