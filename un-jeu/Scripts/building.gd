class_name Building
extends Node2D

signal construction_finished(building: Building)
signal school_relaunch_requested(building: Building)

enum BuildingType {
	PRODUCTION = 0,
	SCHOOL = 1
}

enum ProducedResourceType {
	NONE = 0,
	AGRICULTURAL = 1,
	PILL = 3
}

## Taille en cases de grille (1x1 pour une tuile 32x32, 2x2 pour 64x64, etc.)
@export var footprint: Vector2i = Vector2i(1, 1)

## Attributs propres au bâtiment
@export var display_name: String = "Bâtiment"
@export var building_cost: int = 100
@export var science_production: int = 10
@export var money_production: int = 10
@export var construction_duration: float = 1.6


@export_group("Population & Qualification")
@export var building_type: BuildingType = BuildingType.PRODUCTION
@export_range(0, 100) var max_capacity: int = 10
## Pour PRODUCTION : niveau requis pour travailler (1 à 3).
## Pour SCHOOL : niveau de diplôme obtenu à la sortie (entrée = ce niveau - 1).
@export var qualification_level: Citizen.EducationLevel = Citizen.EducationLevel.OUVRIER
@export var training_duration: float = 4.0
@export_range(1, 100) var citizens_per_cycle: int = 5

@export_group("Production de ressources")
@export var produced_resource: ProducedResourceType = ProducedResourceType.NONE
@export var base_resource_production: float = 0.0
@export var worker_resource_production: float = 0.0

const CONSTRUCTION_FX_SCRIPT := preload("res://Scripts/construction_fx.gd")

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D") as Sprite2D
@onready var chantier_anim: AnimatedSprite2D = get_node_or_null("ChantierAnim") as AnimatedSprite2D

## Coordonnées des cases de grille occupées par ce bâtiment
var occupied_cells: Array[Vector2i] = []
var is_constructing: bool = false
var _final_scale: Vector2 = Vector2.ONE
var _final_pos: Vector2 = Vector2.ZERO
var _final_rect: Rect2 = Rect2()
var _construction_tween: Tween = null
var _fx_back: Node2D = null
var _fx_front: Node2D = null

## Habitants actuellement attribués à ce bâtiment (étudiant en cours ou travailleurs)
var assigned_citizens: Array[Citizen] = []
var is_training: bool = false
var is_cycle_active: bool = false
var is_waiting_for_citizen: bool = false
var cycle_completed_once: bool = false
var cycle_completed_count: int = 0
var cycle_target_count: int = 0
var training_time_remaining: float = 0.0
var has_eligible_students: bool = true

## Jauge de progression affichée directement au-dessus des écoles
var _overhead_root: Node2D = null
var _overhead_panel: PanelContainer = null
var _overhead_status_label: Label = null
var _overhead_progress_bar: ProgressBar = null
var _overhead_fill_style: StyleBoxFlat = null
var _overhead_relaunch_button: Button = null

## Badge « validé » affiché dans le coin supérieur droit d'un bâtiment de production plein
static var _full_badge_anchor_cache: Dictionary = {}
var _full_badge: Node2D = null
var _full_badge_tween: Tween = null
var _full_badge_suppressed: bool = false

func setup(cells: Array[Vector2i]) -> void:
	occupied_cells = cells
	if is_school():
		cycle_target_count = get_default_cycle_target()
		_ensure_school_overhead_ui()
	_play_construction_animation()
	if not is_constructing:
		refresh_school_ui()
		refresh_full_badge()
		construction_finished.emit(self)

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
	return max_capacity > 0 and assigned_citizens.size() >= max_capacity

func is_production_full() -> bool:
	return is_production() and not is_constructing and is_full()

func set_full_badge_suppressed(suppressed: bool) -> void:
	_full_badge_suppressed = suppressed
	refresh_full_badge()

func refresh_full_badge() -> void:
	var should_show: bool = (not _full_badge_suppressed) and is_production_full()
	if not should_show:
		if _full_badge_tween != null and _full_badge_tween.is_valid():
			_full_badge_tween.kill()
		_full_badge_tween = null
		if is_instance_valid(_full_badge):
			_full_badge.visible = false
		return

	_ensure_full_badge()
	if not is_instance_valid(_full_badge):
		return

	_position_full_badge()
	var was_visible: bool = _full_badge.visible
	_full_badge.visible = true
	if not was_visible:
		if _full_badge_tween != null and _full_badge_tween.is_valid():
			_full_badge_tween.kill()
		if is_inside_tree():
			_full_badge.scale = Vector2(0.15, 0.15)
			_full_badge_tween = create_tween()
			_full_badge_tween.tween_property(_full_badge, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else:
			_full_badge.scale = Vector2.ONE

func _ensure_full_badge() -> void:
	if is_instance_valid(_full_badge):
		return
	_full_badge = _FullBadgeNode.new()
	_full_badge.name = "FullBadge"
	_full_badge.z_index = 18
	_full_badge.visible = false
	add_child(_full_badge)
	_position_full_badge()

func _position_full_badge() -> void:
	if not is_instance_valid(_full_badge):
		return
	_full_badge.position = _get_full_badge_anchor()

func _get_full_badge_anchor() -> Vector2:
	var cache_key: String = scene_file_path
	if cache_key != "" and _full_badge_anchor_cache.has(cache_key):
		return _full_badge_anchor_cache[cache_key] as Vector2

	var anchor: Vector2 = _compute_full_badge_anchor()
	if cache_key != "":
		_full_badge_anchor_cache[cache_key] = anchor
	return anchor

func _compute_full_badge_anchor() -> Vector2:
	var local_rect: Rect2 = get_local_hit_rect()
	var fallback := Vector2(
		local_rect.end.x - minf(12.0, local_rect.size.x * 0.25),
		local_rect.position.y + minf(12.0, local_rect.size.y * 0.25)
	)
	if not is_instance_valid(sprite) or sprite.texture == null:
		return fallback

	var ref_scale: Vector2 = _final_scale if is_constructing else sprite.scale
	var ref_pos: Vector2 = _final_pos if is_constructing else sprite.position

	var src_tex: Texture2D = sprite.texture
	var atlas_origin: Vector2 = Vector2.ZERO
	var base_size: Vector2 = src_tex.get_size()
	if src_tex is AtlasTexture:
		var at: AtlasTexture = src_tex as AtlasTexture
		if at.atlas == null:
			return fallback
		atlas_origin = at.region.position
		base_size = at.region.size
		src_tex = at.atlas

	var img: Image = src_tex.get_image()
	if img == null or img.is_empty():
		return fallback
	if img.is_compressed():
		img = img.duplicate() as Image
		img.decompress()

	var reg_pos: Vector2 = atlas_origin + (sprite.region_rect.position if sprite.region_enabled else Vector2.ZERO)
	var reg_size: Vector2 = sprite.region_rect.size if sprite.region_enabled else base_size
	if reg_size.x <= 0.0 or reg_size.y <= 0.0:
		return fallback

	var x0: int = clampi(int(floor(reg_pos.x)), 0, img.get_width() - 1)
	var y0: int = clampi(int(floor(reg_pos.y)), 0, img.get_height() - 1)
	var x1: int = clampi(int(ceil(reg_pos.x + reg_size.x)), x0 + 1, img.get_width())
	var y1: int = clampi(int(ceil(reg_pos.y + reg_size.y)), y0 + 1, img.get_height())
	var step: int = maxi(1, maxi(x1 - x0, y1 - y0) / 96)

	var bx0: int = x1
	var by0: int = y1
	var bx1: int = x0
	var by1: int = y0
	var opaque_pts: Array[Vector2i] = []

	for py: int in range(y0, y1, step):
		for px: int in range(x0, x1, step):
			if img.get_pixel(px, py).a > 0.35:
				bx0 = mini(bx0, px)
				by0 = mini(by0, py)
				bx1 = maxi(bx1, px)
				by1 = maxi(by1, py)
				opaque_pts.append(Vector2i(px, py))

	if opaque_pts.is_empty():
		return fallback

	var sx: float = absf(ref_scale.x)
	var sy: float = absf(ref_scale.y)
	var best_d2: float = INF
	var best_pt: Vector2i = Vector2i(bx1, by0)
	for pt: Vector2i in opaque_pts:
		var dx: float = float(pt.x - bx1) * sx
		var dy: float = float(pt.y - by0) * sy
		var d2: float = dx * dx + dy * dy
		if d2 < best_d2:
			best_d2 = d2
			best_pt = pt

	var local_corner := Vector2(
		ref_pos.x + ((float(best_pt.x) - reg_pos.x) - reg_size.x * 0.5) * ref_scale.x,
		ref_pos.y + ((float(best_pt.y) - reg_pos.y) - reg_size.y * 0.5) * ref_scale.y
	)
	var local_center := Vector2(
		ref_pos.x + (((float(bx0 + bx1) * 0.5) - reg_pos.x) - reg_size.x * 0.5) * ref_scale.x,
		ref_pos.y + (((float(by0 + by1) * 0.5) - reg_pos.y) - reg_size.y * 0.5) * ref_scale.y
	)

	var inward: Vector2 = local_center - local_corner
	var inward_len: float = inward.length()
	if inward_len > 0.001:
		local_corner += (inward / inward_len) * minf(3.5, inward_len * 0.25)

	return local_corner

func get_granted_education_level() -> Citizen.EducationLevel:
	return qualification_level

func get_required_education_level() -> Citizen.EducationLevel:
	if is_school():
		return maxi(int(qualification_level) - 1, 0) as Citizen.EducationLevel
	return qualification_level

func get_default_cycle_target() -> int:
	return clampi(citizens_per_cycle, 1, maxi(max_capacity, 1))

func get_effective_cycle_target() -> int:
	if cycle_target_count > 0:
		return clampi(cycle_target_count, 1, maxi(max_capacity, 1))
	return get_default_cycle_target()

func is_cycle_complete() -> bool:
	return is_school() and not is_constructing and not is_cycle_active and cycle_completed_once

func get_training_progress() -> float:
	if is_training and training_duration > 0.0:
		return clampf(1.0 - (training_time_remaining / training_duration), 0.0, 1.0)
	if is_cycle_complete():
		return 1.0
	return 0.0

func has_overhead_ui() -> bool:
	return is_instance_valid(_overhead_root) and _overhead_root.visible

func get_overhead_screen_height() -> float:
	if not has_overhead_ui() or not is_instance_valid(_overhead_panel):
		return 0.0
	var canvas_scale_y: float = absf(get_global_transform_with_canvas().get_scale().y)
	return _overhead_panel.size.y * canvas_scale_y

func set_has_eligible_students(has_eligible: bool) -> void:
	if has_eligible_students == has_eligible:
		return
	has_eligible_students = has_eligible
	refresh_school_ui()

func refresh_school_ui() -> void:
	if not is_school() or not is_instance_valid(_overhead_root):
		return

	if is_constructing or (not is_training and not has_eligible_students):
		_overhead_root.visible = false
		return

	_overhead_root.visible = true
	var target: int = get_effective_cycle_target()
	var completed: int = clampi(cycle_completed_count, 0, target)

	if is_training:
		var current_idx: int = mini(completed + 1, target)
		var sec_left: int = maxi(ceili(training_time_remaining), 1)
		_overhead_status_label.text = "%d/%d · %ds" % [current_idx, target, sec_left]
		_overhead_status_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.78, 1.0))
		_overhead_progress_bar.value = get_training_progress() * 100.0
		_overhead_fill_style.bg_color = Color(1.0, 0.82, 0.28, 1.0)
		_overhead_relaunch_button.visible = false
	elif is_waiting_for_citizen:
		_overhead_status_label.text = "Attente %d/%d" % [completed, target]
		_overhead_status_label.add_theme_color_override("font_color", Color(1.0, 0.75, 0.35, 1.0))
		_overhead_progress_bar.value = 0.0
		_overhead_fill_style.bg_color = Color(0.92, 0.58, 0.22, 1.0)
		_overhead_relaunch_button.visible = false
	elif is_cycle_complete():
		_overhead_status_label.text = "Terminé %d/%d" % [completed, target]
		_overhead_status_label.add_theme_color_override("font_color", Color(0.62, 0.98, 0.68, 1.0))
		_overhead_progress_bar.value = 100.0
		_overhead_fill_style.bg_color = Color(0.36, 0.86, 0.48, 1.0)
		_overhead_relaunch_button.visible = true
	else:
		_overhead_status_label.text = "Prêt 0/%d" % target
		_overhead_status_label.add_theme_color_override("font_color", Color(0.92, 0.96, 0.92, 1.0))
		_overhead_progress_bar.value = 0.0
		_overhead_fill_style.bg_color = Color(0.55, 0.72, 0.58, 1.0)
		_overhead_relaunch_button.visible = true

	_position_overhead_panel()

## Rectangle local couvrant le visuel du bâtiment (ou son footprint en repli)
func get_local_hit_rect() -> Rect2:
	if sprite and sprite.texture:
		var tex_size: Vector2 = sprite.region_rect.size if sprite.region_enabled else sprite.texture.get_size()
		var ref_scale: Vector2 = _final_scale if is_constructing else sprite.scale
		var ref_pos: Vector2 = _final_pos if is_constructing else sprite.position
		var scaled_size: Vector2 = Vector2(absf(tex_size.x * ref_scale.x), absf(tex_size.y * ref_scale.y))
		return Rect2(ref_pos - scaled_size * 0.5, scaled_size)
	var tile_size: Vector2 = Vector2(footprint) * 32.0
	return Rect2(-tile_size * 0.5, tile_size)

## Demi-hauteur du bâtiment en pixels écran (prend en compte le scale parent et le zoom caméra)
func get_screen_half_height() -> float:
	var local_rect: Rect2 = get_local_hit_rect()
	var canvas_scale_y: float = absf(get_global_transform_with_canvas().get_scale().y)
	return local_rect.size.y * 0.5 * canvas_scale_y

func _ensure_school_overhead_ui() -> void:
	if is_instance_valid(_overhead_root):
		return

	_overhead_root = Node2D.new()
	_overhead_root.name = "SchoolOverheadUI"
	_overhead_root.z_index = 20
	add_child(_overhead_root)

	_overhead_panel = PanelContainer.new()
	_overhead_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overhead_panel.custom_minimum_size = Vector2(96, 0)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.11, 0.24, 0.14, 0.92)
	panel_style.border_width_left = 1
	panel_style.border_width_top = 1
	panel_style.border_width_right = 1
	panel_style.border_width_bottom = 1
	panel_style.border_color = Color(0.84, 0.92, 0.85, 0.8)
	panel_style.corner_radius_top_left = 6
	panel_style.corner_radius_top_right = 6
	panel_style.corner_radius_bottom_right = 6
	panel_style.corner_radius_bottom_left = 6
	panel_style.content_margin_left = 6
	panel_style.content_margin_top = 4
	panel_style.content_margin_right = 6
	panel_style.content_margin_bottom = 4
	_overhead_panel.add_theme_stylebox_override("panel", panel_style)
	_overhead_root.add_child(_overhead_panel)

	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 3)
	_overhead_panel.add_child(vbox)

	_overhead_status_label = Label.new()
	_overhead_status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overhead_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overhead_status_label.add_theme_font_size_override("font_size", 9)
	_overhead_status_label.add_theme_color_override("font_color", Color.WHITE)
	vbox.add_child(_overhead_status_label)

	_overhead_progress_bar = ProgressBar.new()
	_overhead_progress_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overhead_progress_bar.custom_minimum_size = Vector2(84, 7)
	_overhead_progress_bar.max_value = 100.0
	_overhead_progress_bar.show_percentage = false

	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.06, 0.13, 0.08, 0.95)
	bar_bg.corner_radius_top_left = 3
	bar_bg.corner_radius_top_right = 3
	bar_bg.corner_radius_bottom_right = 3
	bar_bg.corner_radius_bottom_left = 3

	_overhead_fill_style = StyleBoxFlat.new()
	_overhead_fill_style.bg_color = Color(1.0, 0.82, 0.28, 1.0)
	_overhead_fill_style.corner_radius_top_left = 3
	_overhead_fill_style.corner_radius_top_right = 3
	_overhead_fill_style.corner_radius_bottom_right = 3
	_overhead_fill_style.corner_radius_bottom_left = 3

	_overhead_progress_bar.add_theme_stylebox_override("background", bar_bg)
	_overhead_progress_bar.add_theme_stylebox_override("fill", _overhead_fill_style)
	vbox.add_child(_overhead_progress_bar)

	_overhead_relaunch_button = Button.new()
	_overhead_relaunch_button.text = "Relancer"
	_overhead_relaunch_button.visible = false
	_overhead_relaunch_button.custom_minimum_size = Vector2(72, 16)
	_overhead_relaunch_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_overhead_relaunch_button.mouse_filter = Control.MOUSE_FILTER_STOP
	_overhead_relaunch_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_overhead_relaunch_button.add_theme_font_size_override("font_size", 9)
	_overhead_relaunch_button.add_theme_color_override("font_color", Color(0.11, 0.24, 0.14, 1.0))
	_overhead_relaunch_button.add_theme_color_override("font_hover_color", Color(0.11, 0.24, 0.14, 1.0))
	_overhead_relaunch_button.add_theme_color_override("font_pressed_color", Color(0.11, 0.24, 0.14, 1.0))

	var btn_normal := StyleBoxFlat.new()
	btn_normal.bg_color = Color(1.0, 0.82, 0.32, 1.0)
	btn_normal.border_width_left = 1
	btn_normal.border_width_top = 1
	btn_normal.border_width_right = 1
	btn_normal.border_width_bottom = 1
	btn_normal.border_color = Color(0.95, 0.62, 0.08, 1.0)
	btn_normal.corner_radius_top_left = 5
	btn_normal.corner_radius_top_right = 5
	btn_normal.corner_radius_bottom_right = 5
	btn_normal.corner_radius_bottom_left = 5

	var btn_hover := btn_normal.duplicate() as StyleBoxFlat
	btn_hover.bg_color = Color(1.0, 0.89, 0.48, 1.0)

	var btn_pressed := btn_normal.duplicate() as StyleBoxFlat
	btn_pressed.bg_color = Color(0.92, 0.72, 0.22, 1.0)

	_overhead_relaunch_button.add_theme_stylebox_override("normal", btn_normal)
	_overhead_relaunch_button.add_theme_stylebox_override("hover", btn_hover)
	_overhead_relaunch_button.add_theme_stylebox_override("pressed", btn_pressed)
	_overhead_relaunch_button.add_theme_stylebox_override("focus", btn_hover)
	_overhead_relaunch_button.pressed.connect(_on_overhead_relaunch_pressed)
	vbox.add_child(_overhead_relaunch_button)

	_position_overhead_panel()

func _position_overhead_panel() -> void:
	if not is_instance_valid(_overhead_panel):
		return
	_overhead_panel.reset_size()
	var local_rect: Rect2 = get_local_hit_rect()
	var panel_size: Vector2 = _overhead_panel.size
	if panel_size.x <= 0.0:
		panel_size = _overhead_panel.get_combined_minimum_size()
	_overhead_panel.position = Vector2(-panel_size.x * 0.5, local_rect.position.y - panel_size.y - 4.0)

func _on_overhead_relaunch_pressed() -> void:
	school_relaunch_requested.emit(self)

func _play_construction_animation() -> void:
	if not sprite:
		return
	if is_instance_valid(chantier_anim):
		chantier_anim.visible = false

	if _construction_tween != null and _construction_tween.is_valid():
		_construction_tween.kill()
	if is_instance_valid(_fx_back):
		_fx_back.queue_free()
	if is_instance_valid(_fx_front):
		_fx_front.queue_free()

	is_constructing = true
	if is_instance_valid(_overhead_root):
		_overhead_root.visible = false
	if is_instance_valid(_full_badge):
		_full_badge.visible = false
	_final_scale = sprite.scale
	_final_pos = sprite.position
	_final_rect = get_local_hit_rect()

	var dur: float = maxf(construction_duration, 0.2)

	_fx_back = CONSTRUCTION_FX_SCRIPT.new() as Node2D
	_fx_back.name = "ConstructionFxBack"
	add_child(_fx_back)
	move_child(_fx_back, sprite.get_index())
	_fx_back.call("configure", _final_rect, dur, 0)

	_fx_front = CONSTRUCTION_FX_SCRIPT.new() as Node2D
	_fx_front.name = "ConstructionFxFront"
	add_child(_fx_front)
	_fx_front.call("configure", _final_rect, dur, 1)

	sprite.visible = true
	sprite.modulate.a = 0.0
	_apply_rise(0.02)

	var rise_dur: float = 0.55 * dur
	var fade_dur: float = 0.15 * dur
	var pre_pop_wait: float = maxf(0.88 * dur - (0.20 * dur + rise_dur), 0.0)

	_construction_tween = create_tween()
	_construction_tween.tween_interval(0.20 * dur)
	_construction_tween.tween_method(_apply_rise, 0.02, 1.0, rise_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_construction_tween.parallel().tween_property(sprite, "modulate:a", 1.0, fade_dur)
	if pre_pop_wait > 0.0:
		_construction_tween.tween_interval(pre_pop_wait)
	_construction_tween.tween_method(_apply_squash_x_y, Vector2(1.0, 1.0), Vector2(1.15, 0.85), 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_construction_tween.tween_method(_apply_squash_x_y, Vector2(1.15, 0.85), Vector2(1.0, 1.0), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_construction_tween.tween_callback(_on_construction_finished)

func _apply_rise(ratio_y: float) -> void:
	if not is_instance_valid(sprite):
		return
	var u: float = clampf((ratio_y - 0.02) / 0.98, 0.0, 1.0)
	var ratio_x: float = lerpf(0.92, 1.0, u)
	sprite.scale = Vector2(_final_scale.x * ratio_x, _final_scale.y * ratio_y)
	sprite.position = Vector2(_final_pos.x, _final_pos.y + _final_rect.size.y * 0.5 * (1.0 - ratio_y))

func _apply_squash_x_y(ratio: Vector2) -> void:
	if not is_instance_valid(sprite):
		return
	sprite.scale = Vector2(_final_scale.x * ratio.x, _final_scale.y * ratio.y)
	sprite.position = Vector2(_final_pos.x, _final_pos.y + _final_rect.size.y * 0.5 * (1.0 - ratio.y))

func skip_construction() -> void:
	if not is_constructing:
		return
	if _construction_tween != null and _construction_tween.is_valid():
		_construction_tween.kill()
	_construction_tween = null
	if is_instance_valid(_fx_back):
		_fx_back.queue_free()
	if is_instance_valid(_fx_front):
		_fx_front.queue_free()
	_fx_back = null
	_fx_front = null
	_on_construction_finished()

func _on_construction_finished() -> void:
	if not is_constructing:
		return
	is_constructing = false
	_construction_tween = null
	if is_instance_valid(chantier_anim):
		chantier_anim.visible = false
	if is_instance_valid(sprite):
		sprite.visible = true
		sprite.scale = _final_scale
		sprite.position = _final_pos
		sprite.modulate.a = 1.0
	refresh_school_ui()
	refresh_full_badge()
	construction_finished.emit(self)

class _FullBadgeNode extends Node2D:
	const BADGE_RADIUS: float = 9.5

	func _draw() -> void:
		draw_circle(Vector2(0.7, 1.3), BADGE_RADIUS + 0.8, Color(0.05, 0.14, 0.08, 0.36))
		draw_circle(Vector2.ZERO, BADGE_RADIUS, Color(0.98, 0.99, 0.96, 1.0))
		draw_circle(Vector2.ZERO, BADGE_RADIUS - 1.8, Color(0.20, 0.74, 0.35, 1.0))
		draw_arc(Vector2.ZERO, BADGE_RADIUS - 2.8, -PI * 0.85, -PI * 0.15, 16, Color(0.56, 0.94, 0.64, 0.55), 1.3, true)

		var p1 := Vector2(-3.8, 0.3)
		var p2 := Vector2(-1.0, 3.2)
		var p3 := Vector2(4.2, -2.9)
		var check_pts := PackedVector2Array([p1, p2, p3])
		draw_polyline(check_pts, Color.WHITE, 2.3, true)
		draw_circle(p1, 1.15, Color.WHITE)
		draw_circle(p2, 1.15, Color.WHITE)
		draw_circle(p3, 1.15, Color.WHITE)
