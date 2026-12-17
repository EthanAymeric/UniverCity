class_name GameOverCinematic
extends Node

## Cinématique de Game Over en style flat-vector cartoon UniverCity :
## 1. Révolte des paysans, tracteurs et blocus
## 2. Incendie de la ville
## 3. Arrivée des fourgons de police (sirènes & destruction des barrages)
## 4. Bagarre cartoonesque générale & KO total avant l'écran Game Over

signal sequence_finished

const WASTELAND_SHADER_PATH := "res://Shaders/ending_wasteland.gdshader"
const BALOO_FONT_PATH := "res://Fonts/Baloo2-VariableFont_wght.ttf"

# Chronologie (~8.40s au total)
const ACT1_END: float = 2.40
const ACT2_END: float = 5.00
const ACT3_END: float = 6.40
const TOTAL_DURATION: float = 8.40

# Palette UniverCity + acteurs & effets cartoon
const COL_CREAM := Color("#FFF7E6")
const COL_CREAM_SHADE := Color("#E9DAC2")
const COL_GOLD := Color("#FFEAA2")
const COL_SPARKLE := Color("#FFD152")
const COL_AMBER := Color("#FCA31A")
const COL_AMBER_DARK := Color("#C9740F")
const COL_ORANGE := Color("#F45B2A")
const COL_RED := Color("#D93829")
const COL_RED_DARK := Color("#9E1F16")
const COL_SKIN := Color("#F2C29B")
const COL_SKIN_SHADE := Color("#D99E73")
const COL_NAVY := Color("#1F2E47")
const COL_OVERALLS := Color("#344D74")
const COL_POLICE_BLUE := Color("#2E68C6")
const COL_VISOR_CYAN := Color("#8CD3FF")
const COL_SIREN_RED := Color("#F23847")
const COL_SIREN_BLUE := Color("#389BFF")
const COL_HAY := Color("#E8C252")
const COL_HAY_DARK := Color("#B88E28")
const COL_WOOD := Color("#9C6234")
const COL_WOOD_DARK := Color("#693E1D")
const COL_TRACTOR := Color("#5D6B7D")
const COL_SMOKE_DARK := Color("#3B3734")
const COL_SMOKE_MID := Color("#686058")
const COL_SMOKE_LIGHT := Color("#A69B8E")
const COL_ASH := Color("#2B2623")

# Références contextuelles
var _game_manager: Node2D = null
var _camera: Camera2D = null
var _buildings: Array[Node2D] = []
var _map_visual: Node2D = null
var _map_sprite: Sprite2D = null
var _decoration_layer: CanvasItem = null
var _sfx_place: AudioStreamPlayer = null
var _sfx_destroy: AudioStreamPlayer = null
var _sfx_select: AudioStreamPlayer = null

# Caméra & géométrie de l'île
var _cam_start_pos: Vector2 = Vector2.ZERO
var _cam_start_zoom: Vector2 = Vector2.ONE
var _cam_city_pos: Vector2 = Vector2(656.0, 320.0)
var _cam_city_zoom: Vector2 = Vector2.ONE
var _cam_wide_pos: Vector2 = Vector2(656.0, 320.0)
var _cam_wide_zoom: Vector2 = Vector2(0.65, 0.65)
var _cam_prev_process: bool = true
var _cam_prev_unhandled: bool = true
var _cam_locked_by_us: bool = false
var _bg_local_rect: Rect2 = Rect2(-222.0, -166.0, 1756.0, 1073.0)
var _has_bg_rect: bool = false
var _cam_bounds_rect: Rect2 = Rect2(-222.0, -128.0, 1630.0, 960.0)
var _has_cam_bounds: bool = false

var _island_poly: PackedVector2Array = PackedVector2Array()
var _island_center: Vector2 = Vector2(656.0, 320.0)
var _island_rect: Rect2 = Rect2(0.0, 0.0, 1320.0, 680.0)
var _action_center: Vector2 = Vector2(656.0, 320.0)

# Nœuds visuels
var _world_fx_root: Node2D = null
var _ground_layer: _GoGroundLayer = null
var _actors_layer: _GoActorsLayer = null
var _fire_smoke_layer: _GoFireSmokeLayer = null
var _overlay_layer: CanvasLayer = null
var _overlay_ctrl: _GoOverlayControl = null
var _wasteland_mat: ShaderMaterial = null
var _modulate_targets: Array[Dictionary] = []

# État
var _is_playing: bool = false
var _is_finished: bool = false
var _elapsed: float = 0.0
var _rng := RandomNumberGenerator.new()
var _current_act: int = 0
var _shake_strength: float = 0.0
var _shake_phase: float = 0.0

# Données chorégraphiées
var _building_targets: Array[Dictionary] = []
var _barricades: Array[Dictionary] = []
var _tractors: Array[Dictionary] = []
var _peasants: Array[Dictionary] = []
var _vans: Array[Dictionary] = []
var _police: Array[Dictionary] = []
var _brawl_clouds: Array[Dictionary] = []
var _fireballs: Array[Dictionary] = []
var _fire_sources: Array[Dictionary] = []
var _smoke_particles: Array[Dictionary] = []
var _debris_particles: Array[Dictionary] = []
var _comic_pops: Array[Dictionary] = []
var _tire_tracks: Array[Dictionary] = []
var _scorch_patches: Array[Dictionary] = []
var _active_sfx: Array[Dictionary] = []

var _smoke_accum: float = 0.0
var _siren_sfx_timer: float = 0.0
var _siren_high: bool = true
var _brawl_sfx_accum: float = 0.0
var _act3_flash_done: bool = false
var _act4_ko_triggered: bool = false
var _bold_font: Font = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)


func play(context: Dictionary) -> void:
	if _is_playing:
		return

	_is_playing = true
	_is_finished = false
	_elapsed = 0.0
	_current_act = 0
	_shake_strength = 0.0
	_shake_phase = 0.0
	_smoke_accum = 0.0
	_siren_sfx_timer = 0.0
	_siren_high = true
	_brawl_sfx_accum = 0.0
	_act3_flash_done = false
	_act4_ko_triggered = false
	_rng.seed = 8402026

	_bold_font = _load_bold_font()
	_extract_context(context)
	_discover_island_geometry()
	_compute_action_center()
	_compute_camera_keyframes()
	_lock_camera()
	_hide_building_overheads()
	_build_fx_scene()
	_prepare_wasteland_visuals()
	_plan_choreography()

	if is_instance_valid(_overlay_ctrl):
		_overlay_ctrl.set_banner(1, "FLASH INFO • RÉVOLTE DES PAYSANS !")

	set_process(true)


func cleanup() -> void:
	_is_playing = false
	set_process(false)
	_unlock_camera()
	_cleanup_active_sfx()

	_detach_and_free(_overlay_layer)
	_overlay_layer = null
	_overlay_ctrl = null

	_detach_and_free(_world_fx_root)
	_world_fx_root = null
	_ground_layer = null
	_actors_layer = null
	_fire_smoke_layer = null


func _exit_tree() -> void:
	if _cam_locked_by_us:
		_unlock_camera()
	_cleanup_active_sfx()
	if is_instance_valid(_overlay_layer) and not _overlay_layer.is_queued_for_deletion():
		_overlay_layer.queue_free()
	if is_instance_valid(_world_fx_root) and not _world_fx_root.is_queued_for_deletion():
		_world_fx_root.queue_free()


func _detach_and_free(node: Node) -> void:
	if not is_instance_valid(node):
		return
	var parent: Node = node.get_parent()
	if is_instance_valid(parent):
		parent.remove_child(node)
	if not node.is_queued_for_deletion():
		node.queue_free()


func _load_bold_font() -> Font:
	var base_res: Resource = ResourceLoader.load(BALOO_FONT_PATH)
	if base_res is Font:
		var fv := FontVariation.new()
		fv.base_font = base_res as Font
		fv.variation_opentype = {"wght": 700}
		return fv
	return ThemeDB.fallback_font


func _process(delta: float) -> void:
	if not _is_playing or _is_finished:
		return

	var dt: float = clampf(delta, 0.0, 0.05)
	_elapsed += dt

	_update_camera_rig(dt)
	_update_acts(dt)
	_update_particles(dt)
	_update_active_sfx(dt)
	_redraw_layers()

	if _elapsed >= TOTAL_DURATION:
		_finish_sequence()


# =============================================================================
# EXTRACTION DU CONTEXTE & GÉOMÉTRIE DE L'ÎLE
# =============================================================================

func _extract_context(context: Dictionary) -> void:
	_game_manager = null
	_camera = null
	_buildings.clear()
	_map_visual = null
	_map_sprite = null
	_decoration_layer = null
	_sfx_place = null
	_sfx_destroy = null
	_sfx_select = null

	var raw_gm: Variant = context.get("game_manager", null)
	if is_instance_valid(raw_gm) and raw_gm is Node2D:
		_game_manager = raw_gm as Node2D

	var raw_cam: Variant = context.get("camera", null)
	if is_instance_valid(raw_cam) and raw_cam is Camera2D:
		_camera = raw_cam as Camera2D
	elif is_instance_valid(_game_manager):
		var cam_node: Node = _game_manager.get_node_or_null("Camera2D")
		if is_instance_valid(cam_node) and cam_node is Camera2D:
			_camera = cam_node as Camera2D

	var seen_ids: Dictionary = {}
	var raw_buildings: Variant = context.get("buildings", [])
	if raw_buildings is Array:
		for item: Variant in (raw_buildings as Array):
			if not is_instance_valid(item) or not (item is Node2D):
				continue
			var bld: Node2D = item as Node2D
			if bld.is_queued_for_deletion():
				continue
			var bid: int = bld.get_instance_id()
			if not seen_ids.has(bid):
				seen_ids[bid] = true
				_buildings.append(bld)

	var raw_map: Variant = context.get("map_visual", null)
	if is_instance_valid(raw_map) and raw_map is Node2D:
		_map_visual = raw_map as Node2D
		if _map_visual is Sprite2D:
			_map_sprite = _map_visual as Sprite2D

	if not is_instance_valid(_map_sprite) and is_instance_valid(_game_manager):
		var bg_node: Node = _game_manager.get_node_or_null("MapBackground")
		if is_instance_valid(bg_node) and bg_node is Sprite2D:
			_map_sprite = bg_node as Sprite2D
			if not is_instance_valid(_map_visual):
				_map_visual = _map_sprite

	if is_instance_valid(_game_manager):
		var deco: Node = _game_manager.get_node_or_null("Decoration")
		if is_instance_valid(deco) and deco is CanvasItem:
			_decoration_layer = deco as CanvasItem

	var raw_place: Variant = context.get("sfx_place", null)
	if is_instance_valid(raw_place) and raw_place is AudioStreamPlayer:
		_sfx_place = raw_place as AudioStreamPlayer

	var raw_destroy: Variant = context.get("sfx_destroy", null)
	if is_instance_valid(raw_destroy) and raw_destroy is AudioStreamPlayer:
		_sfx_destroy = raw_destroy as AudioStreamPlayer

	var raw_select: Variant = context.get("sfx_select", null)
	if is_instance_valid(raw_select) and raw_select is AudioStreamPlayer:
		_sfx_select = raw_select as AudioStreamPlayer


func _discover_island_geometry() -> void:
	_island_poly = PackedVector2Array()
	_has_bg_rect = false

	if is_instance_valid(_map_sprite) and _map_sprite.texture != null:
		var tex_size: Vector2 = _map_sprite.texture.get_size()
		var scaled_size := Vector2(
			absf(tex_size.x * _map_sprite.scale.x),
			absf(tex_size.y * _map_sprite.scale.y)
		)
		var bg_pos: Vector2 = _map_sprite.position
		if is_instance_valid(_game_manager) and _map_sprite.get_parent() != _game_manager:
			bg_pos = _game_manager.to_local(_map_sprite.global_position)
		if _map_sprite.centered:
			_bg_local_rect = Rect2(bg_pos - scaled_size * 0.5, scaled_size)
		else:
			_bg_local_rect = Rect2(bg_pos, scaled_size)
		_has_bg_rect = scaled_size.x > 16.0 and scaled_size.y > 16.0

	if is_instance_valid(_game_manager):
		var iz_node: Node = _game_manager.get_node_or_null("IslandZone")
		if is_instance_valid(iz_node) and iz_node is Polygon2D:
			var poly_node: Polygon2D = iz_node as Polygon2D
			if poly_node.polygon.size() >= 3:
				var min_pt := Vector2(INF, INF)
				var max_pt := Vector2(-INF, -INF)
				var transformed := PackedVector2Array()
				for p: Vector2 in poly_node.polygon:
					var local_p: Vector2 = _game_manager.to_local(poly_node.to_global(p))
					transformed.append(local_p)
					min_pt.x = minf(min_pt.x, local_p.x)
					min_pt.y = minf(min_pt.y, local_p.y)
					max_pt.x = maxf(max_pt.x, local_p.x)
					max_pt.y = maxf(max_pt.y, local_p.y)
				_island_poly = transformed
				_island_rect = Rect2(min_pt, max_pt - min_pt)
				_island_center = _island_rect.get_center()

	if _island_poly.size() < 3:
		if _has_bg_rect:
			var inset: Vector2 = _bg_local_rect.size * Vector2(0.14, 0.16)
			_island_rect = Rect2(_bg_local_rect.position + inset, _bg_local_rect.size - inset * 2.0)
			_island_center = _island_rect.get_center()
		elif is_instance_valid(_camera):
			_island_center = _camera.position
			_island_rect = Rect2(_island_center - Vector2(560.0, 320.0), Vector2(1120.0, 640.0))
		else:
			_island_center = Vector2(656.0, 320.0)
			_island_rect = Rect2(80.0, 0.0, 1152.0, 640.0)

		var fallback_poly := PackedVector2Array()
		var rx: float = _island_rect.size.x * 0.48
		var ry: float = _island_rect.size.y * 0.46
		for i: int in range(16):
			var a: float = TAU * float(i) / 16.0
			fallback_poly.append(_island_center + Vector2(cos(a) * rx, sin(a) * ry))
		_island_poly = fallback_poly


func _compute_action_center() -> void:
	if _buildings.is_empty():
		_action_center = _island_center
		return

	var acc := Vector2.ZERO
	var count: int = 0
	for bld: Node2D in _buildings:
		if is_instance_valid(bld):
			acc += _get_local_pos(bld)
			count += 1
	if count > 0:
		var avg: Vector2 = acc / float(count)
		var inset_rect: Rect2 = _island_rect.grow(-80.0)
		if inset_rect.size.x > 40.0 and inset_rect.size.y > 40.0:
			avg.x = clampf(avg.x, inset_rect.position.x, inset_rect.end.x)
			avg.y = clampf(avg.y, inset_rect.position.y, inset_rect.end.y)
		_action_center = avg
	else:
		_action_center = _island_center


func _compute_camera_keyframes() -> void:
	var vp_size := Vector2(1152.0, 648.0)
	var vp: Viewport = get_viewport()
	if vp != null:
		var rect_size: Vector2 = vp.get_visible_rect().size
		if rect_size.x > 64.0 and rect_size.y > 64.0:
			vp_size = rect_size

	var parent_scale := Vector2.ONE
	if is_instance_valid(_camera):
		var cam_parent: Node2D = _camera.get_parent() as Node2D
		if is_instance_valid(cam_parent):
			var sx: float = absf(cam_parent.global_scale.x)
			var sy: float = absf(cam_parent.global_scale.y)
			parent_scale = Vector2(sx if sx > 0.001 else 1.0, sy if sy > 0.001 else 1.0)
		_cam_start_pos = _camera.position
		_cam_start_zoom = _camera.zoom
	else:
		_cam_start_pos = _action_center
		_cam_start_zoom = Vector2(0.85, 0.85)

	_resolve_camera_bounds()

	var min_safe_zoom: float = 0.45
	if _has_cam_bounds and _cam_bounds_rect.size.x > 0.0 and _cam_bounds_rect.size.y > 0.0:
		var bounds_fit_x: float = vp_size.x / (parent_scale.x * _cam_bounds_rect.size.x)
		var bounds_fit_y: float = vp_size.y / (parent_scale.y * _cam_bounds_rect.size.y)
		min_safe_zoom = maxf(min_safe_zoom, maxf(bounds_fit_x, bounds_fit_y))

	var max_safe_zoom: float = 2.5
	if is_instance_valid(_camera):
		if _camera.has_method("_get_effective_min_zoom"):
			min_safe_zoom = maxf(min_safe_zoom, float(_camera.call("_get_effective_min_zoom")))
		elif "min_zoom" in _camera:
			min_safe_zoom = maxf(min_safe_zoom, float(_camera.get("min_zoom")))
		if "max_zoom" in _camera:
			max_safe_zoom = maxf(float(_camera.get("max_zoom")), min_safe_zoom)

	var island_w: float = maxf(_island_rect.size.x * 1.12, 200.0)
	var island_h: float = maxf(_island_rect.size.y * 1.16, 200.0)
	var fit_island_x: float = vp_size.x / (parent_scale.x * island_w)
	var fit_island_y: float = vp_size.y / (parent_scale.y * island_h)
	var island_fit_z: float = clampf(minf(fit_island_x, fit_island_y), min_safe_zoom, max_safe_zoom)

	var city_z: float = clampf(maxf(island_fit_z * 1.65, 0.92), min_safe_zoom, minf(1.22, max_safe_zoom))
	_cam_city_zoom = Vector2(city_z, city_z)
	_cam_city_pos = _clamp_cam_pos(_action_center, _cam_city_zoom, vp_size, parent_scale)

	var wide_z: float = clampf(maxf(island_fit_z * 1.12, 0.56), min_safe_zoom, minf(0.86, max_safe_zoom))
	_cam_wide_zoom = Vector2(wide_z, wide_z)
	_cam_wide_pos = _clamp_cam_pos(_action_center.lerp(_island_center, 0.45), _cam_wide_zoom, vp_size, parent_scale)


func _resolve_camera_bounds() -> void:
	_has_cam_bounds = _has_bg_rect
	if _has_bg_rect:
		_cam_bounds_rect = _bg_local_rect

	var map_rect := Rect2()
	var has_map_rect := false

	if is_instance_valid(_camera) and "_has_map_bounds" in _camera and bool(_camera.get("_has_map_bounds")):
		if "_map_min" in _camera and "_map_max" in _camera:
			var m_min: Vector2 = _camera.get("_map_min") as Vector2
			var m_max: Vector2 = _camera.get("_map_max") as Vector2
			if m_max.x > m_min.x + 16.0 and m_max.y > m_min.y + 16.0:
				map_rect = Rect2(m_min, m_max - m_min)
				has_map_rect = true

	if not has_map_rect and is_instance_valid(_game_manager):
		var sol_node: Node = _game_manager.get_node_or_null("Sol")
		if is_instance_valid(sol_node) and sol_node is TileMapLayer:
			var sol_layer: TileMapLayer = sol_node as TileMapLayer
			if sol_layer.tile_set != null:
				var used: Rect2i = sol_layer.get_used_rect()
				if used.size.x > 0 and used.size.y > 0:
					var ts: Vector2i = sol_layer.tile_set.tile_size
					var s_min := Vector2(used.position * ts)
					var s_max := Vector2(used.end * ts)
					map_rect = Rect2(s_min, s_max - s_min)
					has_map_rect = true

	if has_map_rect:
		if _has_cam_bounds:
			var ix0: float = maxf(_cam_bounds_rect.position.x, map_rect.position.x)
			var iy0: float = maxf(_cam_bounds_rect.position.y, map_rect.position.y)
			var ix1: float = minf(_cam_bounds_rect.end.x, map_rect.end.x)
			var iy1: float = minf(_cam_bounds_rect.end.y, map_rect.end.y)
			if ix1 > ix0 + 32.0 and iy1 > iy0 + 32.0:
				_cam_bounds_rect = Rect2(Vector2(ix0, iy0), Vector2(ix1 - ix0, iy1 - iy0))
			else:
				_cam_bounds_rect = map_rect
		else:
			_cam_bounds_rect = map_rect
			_has_cam_bounds = true


func _clamp_cam_pos(
	target_pos: Vector2,
	cam_zoom: Vector2,
	vp_size: Vector2,
	parent_scale: Vector2
) -> Vector2:
	if not _has_cam_bounds:
		return target_pos
	var eff_sx: float = maxf(parent_scale.x * cam_zoom.x, 0.001)
	var eff_sy: float = maxf(parent_scale.y * cam_zoom.y, 0.001)
	var half_vp: Vector2 = vp_size / (2.0 * Vector2(eff_sx, eff_sy))
	var min_x: float = _cam_bounds_rect.position.x + half_vp.x
	var max_x: float = _cam_bounds_rect.end.x - half_vp.x
	var min_y: float = _cam_bounds_rect.position.y + half_vp.y
	var max_y: float = _cam_bounds_rect.end.y - half_vp.y

	var cx: float
	if min_x >= max_x:
		cx = (_cam_bounds_rect.position.x + _cam_bounds_rect.end.x) * 0.5
	else:
		var eps_x: float = minf(0.5, (max_x - min_x) * 0.25)
		cx = clampf(target_pos.x, min_x + eps_x, max_x - eps_x)

	var cy: float
	if min_y >= max_y:
		cy = (_cam_bounds_rect.position.y + _cam_bounds_rect.end.y) * 0.5
	else:
		var eps_y: float = minf(0.5, (max_y - min_y) * 0.25)
		cy = clampf(target_pos.y, min_y + eps_y, max_y - eps_y)

	return Vector2(cx, cy)


func _lock_camera() -> void:
	if not is_instance_valid(_camera):
		return
	_cam_prev_process = _camera.is_processing()
	_cam_prev_unhandled = _camera.is_processing_unhandled_input()
	_cam_locked_by_us = true

	if _camera.has_method("set_cinematic_locked"):
		_camera.call("set_cinematic_locked", true)
	elif "cinematic_locked" in _camera:
		_camera.set("cinematic_locked", true)

	_camera.set_process(false)
	_camera.set_process_unhandled_input(false)
	_camera.offset = Vector2.ZERO


func _unlock_camera() -> void:
	if not _cam_locked_by_us:
		return
	_cam_locked_by_us = false
	if not is_instance_valid(_camera):
		return

	_camera.offset = Vector2.ZERO
	if "_target_zoom" in _camera:
		_camera.set("_target_zoom", _camera.zoom)

	if _camera.has_method("set_cinematic_locked"):
		_camera.call("set_cinematic_locked", false)
	elif "cinematic_locked" in _camera:
		_camera.set("cinematic_locked", false)

	_camera.set_process(_cam_prev_process)
	_camera.set_process_unhandled_input(_cam_prev_unhandled)


func _hide_building_overheads() -> void:
	for bld: Node2D in _buildings:
		if not is_instance_valid(bld):
			continue
		var overhead: Node = bld.get_node_or_null("SchoolOverheadUI")
		if is_instance_valid(overhead) and overhead is CanvasItem:
			(overhead as CanvasItem).visible = false


func _get_local_pos(node: Node2D) -> Vector2:
	if not is_instance_valid(node):
		return _action_center
	if is_instance_valid(_game_manager):
		return _game_manager.to_local(node.global_position)
	return node.position


# =============================================================================
# COUCHES VISUELLES & SHADER
# =============================================================================

func _build_fx_scene() -> void:
	var parent_world: Node = _game_manager if is_instance_valid(_game_manager) else self

	_world_fx_root = Node2D.new()
	_world_fx_root.name = "GameOverWorldFX"
	_world_fx_root.process_mode = Node.PROCESS_MODE_ALWAYS
	parent_world.add_child(_world_fx_root)
	# Placer juste avant Buildings afin que _ground_layer (z=0) reste sous les bâtiments
	var blds_node: Node = parent_world.get_node_or_null("Buildings")
	if is_instance_valid(blds_node) and blds_node.get_parent() == parent_world:
		parent_world.move_child(_world_fx_root, blds_node.get_index())

	_ground_layer = _GoGroundLayer.new()
	_ground_layer.name = "GoGroundLayer"
	_ground_layer.z_index = 0
	_ground_layer.setup(_island_poly, _scorch_patches, _tire_tracks, _debris_particles)
	_world_fx_root.add_child(_ground_layer)

	_actors_layer = _GoActorsLayer.new()
	_actors_layer.name = "GoActorsLayer"
	_actors_layer.z_index = 25
	_actors_layer.setup(_bold_font, _barricades, _tractors, _peasants, _vans, _police)
	_world_fx_root.add_child(_actors_layer)

	_fire_smoke_layer = _GoFireSmokeLayer.new()
	_fire_smoke_layer.name = "GoFireSmokeLayer"
	_fire_smoke_layer.z_index = 35
	_fire_smoke_layer.setup(_bold_font, _fireballs, _fire_sources, _smoke_particles, _brawl_clouds, _debris_particles, _comic_pops)
	_world_fx_root.add_child(_fire_smoke_layer)

	_overlay_layer = CanvasLayer.new()
	_overlay_layer.name = "GameOverCinematicOverlay"
	_overlay_layer.layer = 18
	_overlay_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_overlay_layer)

	_overlay_ctrl = _GoOverlayControl.new()
	_overlay_ctrl.name = "GoOverlayControl"
	_overlay_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_ctrl.setup(_bold_font)
	_overlay_layer.add_child(_overlay_ctrl)


func _prepare_wasteland_visuals() -> void:
	_wasteland_mat = null
	_modulate_targets.clear()

	if is_instance_valid(_map_sprite) and _map_sprite.texture != null:
		var shader_res: Resource = ResourceLoader.load(WASTELAND_SHADER_PATH)
		if shader_res is Shader:
			_wasteland_mat = ShaderMaterial.new()
			_wasteland_mat.shader = shader_res as Shader

			var ep_uv := Vector2(0.5, 0.5)
			var aspect: float = 1.64
			if _has_bg_rect and _bg_local_rect.size.x > 1.0 and _bg_local_rect.size.y > 1.0:
				ep_uv = Vector2(
					clampf((_action_center.x - _bg_local_rect.position.x) / _bg_local_rect.size.x, 0.05, 0.95),
					clampf((_action_center.y - _bg_local_rect.position.y) / _bg_local_rect.size.y, 0.05, 0.95)
				)
				aspect = clampf(_bg_local_rect.size.x / _bg_local_rect.size.y, 0.5, 3.0)

			_wasteland_mat.set_shader_parameter("devastation", 0.0)
			_wasteland_mat.set_shader_parameter("wave_radius", 0.0)
			_wasteland_mat.set_shader_parameter("heat_intensity", 0.0)
			_wasteland_mat.set_shader_parameter("epicenter_uv", ep_uv)
			_wasteland_mat.set_shader_parameter("scorch_radius", 0.14)
			_wasteland_mat.set_shader_parameter("aspect_ratio", aspect)
			_map_sprite.material = _wasteland_mat
		else:
			_modulate_targets.append({"node": _map_sprite, "orig": _map_sprite.modulate})

	if is_instance_valid(_map_visual) and _map_visual != _map_sprite and _map_visual is CanvasItem:
		_modulate_targets.append({"node": _map_visual, "orig": (_map_visual as CanvasItem).modulate})

	if is_instance_valid(_decoration_layer) and _decoration_layer != _map_visual and _decoration_layer != _map_sprite:
		_modulate_targets.append({"node": _decoration_layer, "orig": _decoration_layer.modulate})

	if is_instance_valid(_ground_layer):
		_ground_layer.use_fallback_ash_tint = (_wasteland_mat == null)


# =============================================================================
# CHORÉGRAPHIE DES 4 ACTES
# =============================================================================

func _plan_choreography() -> void:
	_building_targets.clear()
	_barricades.clear()
	_tractors.clear()
	_peasants.clear()
	_vans.clear()
	_police.clear()
	_brawl_clouds.clear()
	_fireballs.clear()
	_fire_sources.clear()
	_smoke_particles.clear()
	_debris_particles.clear()
	_comic_pops.clear()
	_tire_tracks.clear()
	_scorch_patches.clear()

	# 1. Cibles bâtiments (ou points de ville synthétiques si la carte est vide)
	var farm_positions: Array[Vector2] = []
	for bld: Node2D in _buildings:
		if not is_instance_valid(bld):
			continue
		var pos: Vector2 = _get_local_pos(bld)
		var b_size: Vector2 = _estimate_building_size(bld)
		var orig_mod: Color = bld.modulate
		var orig_scale: Vector2 = bld.scale
		_building_targets.append({
			"building": bld,
			"pos": pos,
			"size": b_size,
			"orig_mod": orig_mod,
			"orig_scale": orig_scale,
			"fire_time": 0.0,
			"ignited": false,
			"collapsed": false,
			"collapse_time": 0.0
		})
		if _is_farm_building(bld):
			farm_positions.append(pos)

	if _building_targets.is_empty():
		var offsets := [
			Vector2(-90.0, -35.0),
			Vector2(85.0, -25.0),
			Vector2(-55.0, 55.0),
			Vector2(95.0, 50.0)
		]
		for off: Vector2 in offsets:
			_building_targets.append({
				"building": null,
				"pos": _clamp_to_island(_action_center + off),
				"size": Vector2(68.0, 58.0),
				"orig_mod": Color.WHITE,
				"orig_scale": Vector2.ONE,
				"fire_time": 0.0,
				"ignited": false,
				"collapsed": false,
				"collapse_time": 0.0
			})

	# Échelonnement des incendies en Acte 2 (2.75s -> 4.35s)
	var t_count: int = _building_targets.size()
	for i: int in range(t_count):
		var frac: float = float(i) / float(maxi(t_count - 1, 1))
		_building_targets[i]["fire_time"] = lerpf(2.75, 4.25, frac)
		_building_targets[i]["collapse_time"] = lerpf(6.85, 7.85, frac)

	# 2. Barricades de blocus autour de la ville (5 à 6)
	var bar_count: int = 6
	var bar_radius: float = clampf(minf(_island_rect.size.x, _island_rect.size.y) * 0.24, 115.0, 210.0)
	for i: int in range(bar_count):
		var ang: float = (TAU * float(i) / float(bar_count)) + _rng.randf_range(-0.18, 0.18)
		var bpos: Vector2 = _clamp_to_island(_action_center + Vector2(cos(ang) * bar_radius * 1.18, sin(ang) * bar_radius * 0.85))
		_barricades.append({
			"pos": bpos,
			"rot": ang + PI * 0.5,
			"appear_time": 0.48 + float(i) * 0.16,
			"appeared": false,
			"smashed": false,
			"smash_time": 5.30 + float(i % 3) * 0.24,
			"on_fire": false,
			"fire_time": 3.50 + float(i) * 0.18
		})

	# 3. Tracteurs agricoles en renfort (3)
	for i: int in range(3):
		var ang: float = (TAU * float(i) / 3.0) + 0.4
		var start_p: Vector2
		if not farm_positions.is_empty():
			start_p = farm_positions[i % farm_positions.size()] + Vector2(_rng.randf_range(-35.0, 35.0), _rng.randf_range(-25.0, 25.0))
		else:
			start_p = _clamp_to_island(_action_center + Vector2(cos(ang), sin(ang)) * (bar_radius + 140.0))
		var end_p: Vector2 = _barricades[(i * 2) % _barricades.size()]["pos"] + Vector2(cos(ang), sin(ang)) * 22.0
		_tractors.append({
			"start": _clamp_to_island(start_p),
			"end": _clamp_to_island(end_p),
			"pos": _clamp_to_island(start_p),
			"t0": 0.35 + float(i) * 0.18,
			"t1": 1.45 + float(i) * 0.18,
			"facing": -1.0 if end_p.x < start_p.x else 1.0,
			"ko": false,
			"ko_tilt": _rng.randf_range(-0.22, 0.22),
			"track_spawned": false
		})

	# 4. Paysans en colère (24)
	var slogans: Array[String] = ["FAIM !", "BLOCUS !", "GRÈVE !"]
	for i: int in range(24):
		var ang: float = (TAU * float(i) / 24.0) + _rng.randf_range(-0.12, 0.12)
		var spawn_p: Vector2
		if not farm_positions.is_empty() and i % 2 == 0:
			spawn_p = farm_positions[i % farm_positions.size()] + Vector2(_rng.randf_range(-48.0, 48.0), _rng.randf_range(-32.0, 32.0))
		else:
			spawn_p = _action_center + Vector2(cos(ang), sin(ang)) * _rng.randf_range(bar_radius + 70.0, bar_radius + 190.0)
		spawn_p = _clamp_to_island(spawn_p)

		var bar_target: Vector2 = _barricades[i % _barricades.size()]["pos"] + Vector2(_rng.randf_range(-24.0, 24.0), _rng.randf_range(-16.0, 16.0))
		var bld_idx: int = i % _building_targets.size()
		var bld_pos: Vector2 = _building_targets[bld_idx]["pos"]
		var arson_p: Vector2 = bld_pos + Vector2(cos(ang), sin(ang)) * _rng.randf_range(44.0, 76.0)
		arson_p = _clamp_to_island(arson_p)

		_peasants.append({
			"spawn": spawn_p,
			"bar_pos": _clamp_to_island(bar_target),
			"arson_pos": arson_p,
			"target_bld_idx": bld_idx,
			"pos": spawn_p,
			"facing": 1.0 if bar_target.x >= spawn_p.x else -1.0,
			"phase": _rng.randf_range(0.0, TAU),
			"prop": 1 if i % 4 == 0 else 0, # 0 = fourche, 1 = pancarte
			"slogan": slogans[i % slogans.size()],
			"has_torch": false,
			"threw_fire": false,
			"throw_time": 2.45 + float(i % 8) * 0.14,
			"ko": false,
			"ko_time": 6.65 + _rng.randf_range(0.0, 1.15),
			"ko_rot": (PI * 0.48) * (-1.0 if i % 2 == 0 else 1.0),
			"hat_lost": false
		})

	# 5. Fourgons de police (3) qui défoncent les barrages depuis les bords de l'île
	var entry_angles := [-2.55, -0.42, 0.55]
	for i: int in range(3):
		var a: float = entry_angles[i]
		var rx: float = maxf(_island_rect.size.x * 0.38, 220.0)
		var ry: float = maxf(_island_rect.size.y * 0.34, 150.0)
		var start_p: Vector2 = _clamp_to_island(_island_center + Vector2(cos(a) * rx, sin(a) * ry))
		var bar_p: Vector2 = _barricades[(i * 2) % _barricades.size()]["pos"]
		var stop_p: Vector2 = _clamp_to_island(bar_p.lerp(_action_center, 0.35))
		_vans.append({
			"start": start_p,
			"bar_pos": bar_p,
			"end": stop_p,
			"pos": start_p,
			"t0": 5.02 + float(i) * 0.12,
			"t1": 5.88 + float(i) * 0.12,
			"facing": 1.0 if stop_p.x >= start_p.x else -1.0,
			"rot": 0.0,
			"smashed_bar": false,
			"bar_idx": (i * 2) % _barricades.size(),
			"track_done": false
		})

	# 6. Policiers anti-émeute (18) sortant des 3 fourgons
	for i: int in range(18):
		var van_idx: int = i % _vans.size()
		var van_stop: Vector2 = _vans[van_idx]["end"]
		var ang: float = (TAU * float(i) / 18.0) + _rng.randf_range(-0.2, 0.2)
		var charge_p: Vector2 = _clamp_to_island(_action_center + Vector2(cos(ang), sin(ang)) * _rng.randf_range(28.0, 125.0))
		_police.append({
			"van_idx": van_idx,
			"spawn": van_stop,
			"target": charge_p,
			"pos": van_stop,
			"t0": 5.68 + float(i % 6) * 0.07,
			"t1": 6.32 + float(i % 6) * 0.07,
			"facing": 1.0 if charge_p.x >= van_stop.x else -1.0,
			"phase": _rng.randf_range(0.0, TAU),
			"ko": false,
			"ko_time": 6.80 + _rng.randf_range(0.0, 1.25),
			"ko_rot": (PI * 0.48) * (-1.0 if i % 2 == 0 else 1.0)
		})

	# 7. Nuages de bagarre cartoon (Acte 4 : 6.45s -> 8.15s)
	var brawl_words: Array[String] = ["BONK !", "PAF !", "BANG !", "KO !", "BAM !", "CRAC !"]
	for i: int in range(6):
		var ang: float = (TAU * float(i) / 6.0) + 0.25
		var dist: float = _rng.randf_range(24.0, 108.0) if i > 0 else 8.0
		var cpos: Vector2 = _clamp_to_island(_action_center + Vector2(cos(ang), sin(ang)) * dist)
		_brawl_clouds.append({
			"pos": cpos,
			"t0": 6.42 + float(i) * 0.16,
			"t1": 7.65 + float(i) * 0.11,
			"radius": _rng.randf_range(28.0, 42.0),
			"word": brawl_words[i % brawl_words.size()],
			"popped": false,
			"seed": i * 313 + 17
		})


func _is_farm_building(bld: Node2D) -> bool:
	if bld.scene_file_path.to_lower().find("farm") >= 0:
		return true
	if "produced_resource" in bld and int(bld.get("produced_resource")) == 1:
		return true
	if "display_name" in bld and str(bld.get("display_name")).to_lower().find("ferme") >= 0:
		return true
	return false


func _estimate_building_size(bld: Node2D) -> Vector2:
	if bld.has_method("get_local_hit_rect"):
		var r: Rect2 = bld.call("get_local_hit_rect") as Rect2
		if r.size.x > 8.0 and r.size.y > 8.0:
			return r.size * bld.scale
	return Vector2(72.0, 64.0)


func _clamp_to_island(pt: Vector2) -> Vector2:
	var safe: Rect2 = _island_rect.grow(-48.0)
	if safe.size.x <= 20.0 or safe.size.y <= 20.0:
		return pt
	return Vector2(
		clampf(pt.x, safe.position.x, safe.end.x),
		clampf(pt.y, safe.position.y, safe.end.y)
	)


# =============================================================================
# MISE À JOUR CAMÉRA & ACTES
# =============================================================================

func _update_camera_rig(dt: float) -> void:
	if not is_instance_valid(_camera):
		return

	var target_pos: Vector2
	var target_zoom: Vector2

	if _elapsed < 0.75:
		var u: float = _ease_in_out_cubic(_elapsed / 0.75)
		target_pos = _cam_start_pos.lerp(_cam_city_pos, u)
		target_zoom = _cam_start_zoom.lerp(_cam_city_zoom, u)
	elif _elapsed < ACT2_END:
		target_pos = _cam_city_pos
		target_zoom = _cam_city_zoom
	elif _elapsed < 6.10:
		var u: float = _ease_in_out_cubic((_elapsed - ACT2_END) / (6.10 - ACT2_END))
		target_pos = _cam_city_pos.lerp(_cam_wide_pos, u)
		target_zoom = _cam_city_zoom.lerp(_cam_wide_zoom, u)
	else:
		target_pos = _cam_wide_pos
		target_zoom = _cam_wide_zoom

	_camera.position = target_pos
	_camera.zoom = target_zoom

	var target_shake: float = 0.0
	if _elapsed >= 2.75 and _elapsed < ACT2_END:
		target_shake = 2.6
	elif _elapsed >= ACT2_END and _elapsed < ACT3_END:
		target_shake = 4.2
	elif _elapsed >= ACT3_END and _elapsed < 7.95:
		target_shake = 6.2
	elif _elapsed >= 7.95:
		var cool: float = clampf((_elapsed - 7.95) / (TOTAL_DURATION - 7.95), 0.0, 1.0)
		target_shake = lerpf(4.0, 0.0, cool)

	_shake_strength = lerpf(_shake_strength, target_shake, clampf(dt * 9.0, 0.0, 1.0))
	_shake_phase += dt * 36.0
	if _shake_strength > 0.05:
		_camera.offset = Vector2(
			sin(_shake_phase * 1.13) * _shake_strength,
			cos(_shake_phase * 1.47) * _shake_strength * 0.85
		)
	else:
		_camera.offset = Vector2.ZERO


func _update_acts(dt: float) -> void:
	# Bandeau d'actes
	var next_act: int = 1
	if _elapsed >= ACT3_END:
		next_act = 4
	elif _elapsed >= ACT2_END:
		next_act = 3
	elif _elapsed >= ACT1_END:
		next_act = 2

	if next_act != _current_act:
		_current_act = next_act
		if is_instance_valid(_overlay_ctrl):
			match _current_act:
				1:
					_overlay_ctrl.set_banner(1, "FLASH INFO • RÉVOLTE DES PAYSANS !")
				2:
					_overlay_ctrl.set_banner(2, "ALERTE • LES PAYSANS BRÛLENT LA VILLE !")
				3:
					_overlay_ctrl.set_banner(3, "URGENCE • LA POLICE INTERVIENT !")
				4:
					_overlay_ctrl.set_banner(4, "CHAOS TOTAL • PLUS PERSONNE DEBOUT !")

	# --- ACTE 1 : Barricades, tracteurs & marche des paysans ---
	for bar: Dictionary in _barricades:
		if not bool(bar["appeared"]) and _elapsed >= float(bar["appear_time"]):
			bar["appeared"] = true
			var bpos: Vector2 = bar["pos"]
			_spawn_dust_burst(bpos, 5, 10.0)
			_play_sfx("place", _rng.randf_range(0.75, 0.92), -6.0)
			if _barricades.find(bar) == 0:
				_spawn_comic_pop(bpos + Vector2(0.0, -28.0), "BLOCUS !", COL_AMBER, 17)

	for tr: Dictionary in _tractors:
		var t0: float = float(tr["t0"])
		var t1: float = float(tr["t1"])
		if _elapsed >= t0:
			var u: float = _ease_out_cubic(clampf((_elapsed - t0) / maxf(t1 - t0, 0.01), 0.0, 1.0))
			tr["pos"] = (tr["start"] as Vector2).lerp(tr["end"] as Vector2, u)
			if not bool(tr["track_spawned"]) and u > 0.25:
				tr["track_spawned"] = true
				_tire_tracks.append({"a": tr["start"], "b": tr["end"], "w": 6.0, "color": Color(0.24, 0.20, 0.16, 0.35)})

	for p: Dictionary in _peasants:
		if _elapsed < ACT1_END:
			var u: float = _ease_out_cubic(clampf(_elapsed / 1.55, 0.0, 1.0))
			p["pos"] = (p["spawn"] as Vector2).lerp(p["bar_pos"] as Vector2, u)
			p["facing"] = 1.0 if (p["bar_pos"] as Vector2).x >= (p["spawn"] as Vector2).x else -1.0
		elif _elapsed < ACT2_END:
			p["has_torch"] = true
			var u: float = _ease_out_cubic(clampf((_elapsed - ACT1_END) / 0.85, 0.0, 1.0))
			p["pos"] = (p["bar_pos"] as Vector2).lerp(p["arson_pos"] as Vector2, u)
			var tgt_pos: Vector2 = _building_targets[int(p["target_bld_idx"])]["pos"]
			p["facing"] = 1.0 if tgt_pos.x >= (p["pos"] as Vector2).x else -1.0
			if not bool(p["threw_fire"]) and _elapsed >= float(p["throw_time"]):
				p["threw_fire"] = true
				_spawn_fireball(p["pos"] + Vector2(0.0, -14.0), tgt_pos + Vector2(_rng.randf_range(-16.0, 16.0), -10.0))
		elif not bool(p["ko"]):
			if _elapsed >= float(p["ko_time"]) and _elapsed >= ACT3_END:
				p["ko"] = true
				if not bool(p["hat_lost"]):
					p["hat_lost"] = true
					_spawn_flying_prop(p["pos"] + Vector2(0.0, -16.0), "hat")

	# --- ACTE 2 : Incendie des bâtiments & du sol ---
	for bt: Dictionary in _building_targets:
		if not bool(bt["ignited"]) and _elapsed >= float(bt["fire_time"]):
			bt["ignited"] = true
			var bpos: Vector2 = bt["pos"]
			var bsize: Vector2 = bt["size"]
			_fire_sources.append({
				"pos": bpos,
				"radius": clampf(maxf(bsize.x, bsize.y) * 0.44, 24.0, 56.0),
				"intensity": 1.0
			})
			_scorch_patches.append({
				"pos": bpos + Vector2(0.0, bsize.y * 0.25),
				"rx": clampf(bsize.x * 0.58, 34.0, 95.0),
				"ry": clampf(bsize.y * 0.30, 18.0, 48.0)
			})
			_spawn_dust_burst(bpos, 6, 12.0)
			_play_sfx("destroy", _rng.randf_range(0.70, 0.95), -5.0)
			if _building_targets.find(bt) == 0:
				_spawn_comic_pop(bpos + Vector2(0.0, -bsize.y * 0.55), "AU FEU !", COL_ORANGE, 18)

		var bld_var: Variant = bt["building"]
		if bool(bt["ignited"]) and is_instance_valid(bld_var) and bld_var is Node2D:
			var bld: Node2D = bld_var as Node2D
			var orig_mod: Color = bt["orig_mod"]
			var orig_scale: Vector2 = bt["orig_scale"]
			var burn_u: float = clampf((_elapsed - float(bt["fire_time"])) / 1.8, 0.0, 1.0)
			var char_col: Color = orig_mod.lerp(Color(0.32, 0.26, 0.22, 1.0), burn_u * 0.85)
			bld.modulate = char_col
			if not bool(bt["collapsed"]) and _elapsed >= float(bt["collapse_time"]):
				bt["collapsed"] = true
				_spawn_dust_burst(bt["pos"], 7, 15.0)
				_play_sfx("destroy", _rng.randf_range(0.55, 0.80), -6.5)
			if bool(bt["collapsed"]):
				var c_u: float = clampf((_elapsed - float(bt["collapse_time"])) / 0.35, 0.0, 1.0)
				bld.scale = orig_scale.lerp(Vector2(orig_scale.x * 1.06, orig_scale.y * 0.42), _ease_out_cubic(c_u))

	for bar: Dictionary in _barricades:
		if not bool(bar["smashed"]) and not bool(bar["on_fire"]) and _elapsed >= float(bar["fire_time"]):
			bar["on_fire"] = true
			_fire_sources.append({"pos": bar["pos"], "radius": 18.0, "intensity": 0.72})

	# --- ACTE 3 : Sirènes, fourgons de police & percée des barricades ---
	if _elapsed >= ACT2_END:
		if not _act3_flash_done:
			_act3_flash_done = true
			if is_instance_valid(_overlay_ctrl):
				_overlay_ctrl.trigger_flash(Color(0.25, 0.55, 1.0, 0.30), 0.25)

		_siren_sfx_timer -= dt
		if _siren_sfx_timer <= 0.0 and _elapsed < 7.6:
			_siren_sfx_timer = 0.28
			_siren_high = not _siren_high
			_play_sfx("select", 1.55 if _siren_high else 1.15, -11.0 if _elapsed < ACT3_END else -15.0)

		for van: Dictionary in _vans:
			var t0: float = float(van["t0"])
			var t1: float = float(van["t1"])
			if _elapsed >= t0:
				var u: float = _ease_out_cubic(clampf((_elapsed - t0) / maxf(t1 - t0, 0.01), 0.0, 1.0))
				van["pos"] = (van["start"] as Vector2).lerp(van["end"] as Vector2, u)
				if not bool(van["track_done"]) and u > 0.2:
					van["track_done"] = true
					_tire_tracks.append({"a": van["start"], "b": van["end"], "w": 8.0, "color": Color(0.14, 0.14, 0.16, 0.42)})

				if not bool(van["smashed_bar"]):
					var bar_pos: Vector2 = van["bar_pos"]
					if (van["pos"] as Vector2).distance_to(bar_pos) < 42.0 or u >= 0.72:
						van["smashed_bar"] = true
						var b_idx: int = int(van["bar_idx"])
						if b_idx >= 0 and b_idx < _barricades.size():
							_smash_barricade(_barricades[b_idx])
						for other_bar: Dictionary in _barricades:
							if not bool(other_bar["smashed"]) and (other_bar["pos"] as Vector2).distance_to(van["pos"] as Vector2) < 75.0:
								_smash_barricade(other_bar)

		# Éclater les dernières barricades pendant la charge policière
		for bar: Dictionary in _barricades:
			if not bool(bar["smashed"]) and _elapsed >= float(bar["smash_time"]):
				_smash_barricade(bar)

		for cop: Dictionary in _police:
			var t0: float = float(cop["t0"])
			var t1: float = float(cop["t1"])
			if _elapsed >= t0 and not bool(cop["ko"]):
				var u: float = _ease_out_cubic(clampf((_elapsed - t0) / maxf(t1 - t0, 0.01), 0.0, 1.0))
				cop["pos"] = (cop["spawn"] as Vector2).lerp(cop["target"] as Vector2, u)
				cop["facing"] = 1.0 if (cop["target"] as Vector2).x >= (cop["spawn"] as Vector2).x else -1.0
				if _elapsed >= float(cop["ko_time"]) and _elapsed >= ACT3_END:
					cop["ko"] = true
					_spawn_flying_prop(cop["pos"] + Vector2(0.0, -14.0), "helmet")

	# --- ACTE 4 : Bagarre générale & KO total ---
	if _elapsed >= ACT3_END:
		if not _act4_ko_triggered:
			_act4_ko_triggered = true
			for tr: Dictionary in _tractors:
				tr["ko"] = true

		for bc: Dictionary in _brawl_clouds:
			if not bool(bc["popped"]) and _elapsed >= float(bc["t0"]) + 0.14:
				bc["popped"] = true
				_spawn_comic_pop(bc["pos"] + Vector2(0.0, -float(bc["radius"]) * 0.85), str(bc["word"]), COL_GOLD, 18)
				_spawn_flying_prop(bc["pos"], "fork" if _rng.randf() < 0.5 else "baton")

		_brawl_sfx_accum -= dt
		if _brawl_sfx_accum <= 0.0 and _elapsed < 7.95:
			_brawl_sfx_accum = 0.24
			_play_sfx("place", _rng.randf_range(0.60, 1.25), -7.0)

	# --- Shader & assombrissement de la carte ---
	var dev_u: float = 0.0
	var wave_r: float = 0.0
	var heat_i: float = 0.0
	if _elapsed >= 2.60:
		var burn_prog: float = clampf((_elapsed - 2.60) / (TOTAL_DURATION - 2.60), 0.0, 1.0)
		dev_u = lerpf(0.0, 0.70, _ease_out_cubic(burn_prog))
		wave_r = lerpf(0.05, 1.85, _ease_out_cubic(burn_prog))
		if _elapsed < ACT2_END:
			heat_i = 0.55 * sin(clampf((_elapsed - 2.60) / (ACT2_END - 2.60), 0.0, 1.0) * PI)
		else:
			heat_i = 0.12 * (1.0 - clampf((_elapsed - ACT2_END) / (TOTAL_DURATION - ACT2_END), 0.0, 1.0))

	if _wasteland_mat != null:
		_wasteland_mat.set_shader_parameter("devastation", dev_u)
		_wasteland_mat.set_shader_parameter("wave_radius", wave_r)
		_wasteland_mat.set_shader_parameter("heat_intensity", heat_i)

	for item: Dictionary in _modulate_targets:
		var n: Variant = item["node"]
		if is_instance_valid(n) and n is CanvasItem:
			var orig: Color = item["orig"]
			(n as CanvasItem).modulate = orig.lerp(Color(0.42, 0.37, 0.33, orig.a), dev_u)

	if is_instance_valid(_ground_layer):
		_ground_layer.ash_alpha = dev_u * 0.55

	if is_instance_valid(_overlay_ctrl):
		var siren_amp: float = 0.0
		if _elapsed >= ACT2_END:
			siren_amp = 1.0 if _elapsed < 7.8 else lerpf(1.0, 0.25, clampf((_elapsed - 7.8) / 0.6, 0.0, 1.0))
		var fade_out: float = 1.0
		if _elapsed > TOTAL_DURATION - 0.30:
			fade_out = clampf((TOTAL_DURATION - _elapsed) / 0.30, 0.0, 1.0)
		_overlay_ctrl.update_fx(_elapsed, siren_amp, fade_out, dt)


func _smash_barricade(bar: Dictionary) -> void:
	if bool(bar["smashed"]):
		return
	bar["smashed"] = true
	var bpos: Vector2 = bar["pos"]
	_spawn_dust_burst(bpos, 6, 14.0)
	_spawn_comic_pop(bpos + Vector2(0.0, -24.0), "CRASH !", COL_GOLD, 16)
	_play_sfx("destroy", _rng.randf_range(0.90, 1.20), -5.0)
	for _k: int in range(6):
		_spawn_flying_prop(bpos, "wood" if _rng.randf() < 0.65 else "hay")


func _spawn_fireball(from_pos: Vector2, to_pos: Vector2) -> void:
	_fireballs.append({
		"from": from_pos,
		"to": to_pos,
		"pos": from_pos,
		"age": 0.0,
		"life": 0.42,
		"arc_h": _rng.randf_range(26.0, 44.0)
	})


func _spawn_dust_burst(center: Vector2, count: int, radius_base: float) -> void:
	for i: int in range(count):
		var ang: float = (TAU * float(i) / float(maxi(count, 1))) + _rng.randf_range(-0.3, 0.3)
		var spd: float = _rng.randf_range(22.0, 58.0)
		_smoke_particles.append({
			"pos": center + Vector2(_rng.randf_range(-8.0, 8.0), _rng.randf_range(-6.0, 6.0)),
			"vel": Vector2(cos(ang) * spd, sin(ang) * spd * 0.65 - 12.0),
			"radius": radius_base * _rng.randf_range(0.8, 1.25),
			"age": 0.0,
			"life": _rng.randf_range(0.50, 0.85),
			"is_cream": true
		})


func _spawn_flying_prop(center: Vector2, kind: String) -> void:
	var ang: float = _rng.randf_range(-PI * 0.9, -PI * 0.1)
	var spd: float = _rng.randf_range(55.0, 125.0)
	_debris_particles.append({
		"pos": center,
		"vel": Vector2(cos(ang) * spd, sin(ang) * spd - 35.0),
		"rot": _rng.randf_range(0.0, TAU),
		"spin": _rng.randf_range(-11.0, 11.0),
		"kind": kind,
		"age": 0.0,
		"life": _rng.randf_range(0.55, 0.95),
		"landed": false
	})


func _spawn_comic_pop(pos: Vector2, word: String, color: Color, font_size: int) -> void:
	_comic_pops.append({
		"pos": pos,
		"word": word,
		"color": color,
		"size": font_size,
		"age": 0.0,
		"life": 0.95
	})


func _update_particles(dt: float) -> void:
	# Boules de feu
	for i: int in range(_fireballs.size() - 1, -1, -1):
		var fb: Dictionary = _fireballs[i]
		fb["age"] = float(fb["age"]) + dt
		var t: float = clampf(float(fb["age"]) / float(fb["life"]), 0.0, 1.0)
		var p: Vector2 = (fb["from"] as Vector2).lerp(fb["to"] as Vector2, t)
		p.y -= sin(t * PI) * float(fb["arc_h"])
		fb["pos"] = p
		if t >= 1.0:
			_fireballs.remove_at(i)

	# Émission continue de fumée depuis les foyers d'incendie
	if not _fire_sources.is_empty():
		_smoke_accum -= dt
		while _smoke_accum <= 0.0:
			_smoke_accum += 0.11
			var src: Dictionary = _fire_sources[_rng.randi() % _fire_sources.size()]
			var rad: float = float(src["radius"])
			var sp: Vector2 = (src["pos"] as Vector2) + Vector2(_rng.randf_range(-rad * 0.45, rad * 0.45), -rad * 0.25)
			_smoke_particles.append({
				"pos": sp,
				"vel": Vector2(_rng.randf_range(-10.0, 14.0), _rng.randf_range(-44.0, -24.0)),
				"radius": _rng.randf_range(9.0, 18.0),
				"age": 0.0,
				"life": _rng.randf_range(0.95, 1.55),
				"is_cream": false
			})

	# Fumée & poussière
	for i: int in range(_smoke_particles.size() - 1, -1, -1):
		var sm: Dictionary = _smoke_particles[i]
		sm["age"] = float(sm["age"]) + dt
		if float(sm["age"]) >= float(sm["life"]):
			_smoke_particles.remove_at(i)
			continue
		sm["pos"] = (sm["pos"] as Vector2) + (sm["vel"] as Vector2) * dt

	# Débris volants (qui retombent et restent posés)
	for deb: Dictionary in _debris_particles:
		if bool(deb["landed"]):
			continue
		deb["age"] = float(deb["age"]) + dt
		var vel: Vector2 = deb["vel"]
		vel.y += 240.0 * dt
		deb["vel"] = vel
		deb["pos"] = (deb["pos"] as Vector2) + vel * dt
		deb["rot"] = float(deb["rot"]) + float(deb["spin"]) * dt
		if float(deb["age"]) >= float(deb["life"]):
			deb["landed"] = true

	# Bulles de texte BD
	for i: int in range(_comic_pops.size() - 1, -1, -1):
		var cp: Dictionary = _comic_pops[i]
		cp["age"] = float(cp["age"]) + dt
		cp["pos"] = (cp["pos"] as Vector2) + Vector2(0.0, -18.0) * dt
		if float(cp["age"]) >= float(cp["life"]):
			_comic_pops.remove_at(i)


func _redraw_layers() -> void:
	if is_instance_valid(_ground_layer):
		_ground_layer.queue_redraw()
	if is_instance_valid(_actors_layer):
		_actors_layer.elapsed = _elapsed
		_actors_layer.queue_redraw()
	if is_instance_valid(_fire_smoke_layer):
		_fire_smoke_layer.elapsed = _elapsed
		_fire_smoke_layer.queue_redraw()


# =============================================================================
# AUDIO
# =============================================================================

func _play_sfx(kind: String, pitch_scale: float, volume_db: float) -> void:
	var src: AudioStreamPlayer = null
	match kind:
		"place":
			src = _sfx_place
		"destroy":
			src = _sfx_destroy
		"select":
			src = _sfx_select
	if not is_instance_valid(src) or src.stream == null:
		return

	var player := AudioStreamPlayer.new()
	player.stream = src.stream
	player.bus = src.bus
	player.pitch_scale = clampf(pitch_scale, 0.25, 3.0)
	player.volume_db = volume_db
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(player)
	player.play()

	var est_len: float = src.stream.get_length()
	var ttl: float = clampf((est_len / maxf(player.pitch_scale, 0.25)) + 0.30, 0.5, 3.5)
	_active_sfx.append({"player": player, "ttl": ttl})


func _update_active_sfx(dt: float) -> void:
	for i: int in range(_active_sfx.size() - 1, -1, -1):
		var item: Dictionary = _active_sfx[i]
		var ttl: float = float(item["ttl"]) - dt
		item["ttl"] = ttl
		var p: Variant = item["player"]
		if ttl <= 0.0 or not is_instance_valid(p):
			if is_instance_valid(p):
				(p as AudioStreamPlayer).stop()
				_detach_and_free(p as Node)
			_active_sfx.remove_at(i)


func _cleanup_active_sfx() -> void:
	for item: Dictionary in _active_sfx:
		var p: Variant = item.get("player", null)
		if is_instance_valid(p):
			(p as AudioStreamPlayer).stop()
			_detach_and_free(p as Node)
	_active_sfx.clear()


# =============================================================================
# FIN DE SÉQUENCE
# =============================================================================

func _finish_sequence() -> void:
	if _is_finished:
		return
	_is_finished = true
	_is_playing = false
	set_process(false)

	# S'assurer que tous les acteurs sont KO et les feux visibles derrière GameOverLayer
	for p: Dictionary in _peasants:
		p["ko"] = true
	for cop: Dictionary in _police:
		cop["ko"] = true
	for tr: Dictionary in _tractors:
		tr["ko"] = true

	_redraw_layers()
	_cleanup_active_sfx()
	_detach_and_free(_overlay_layer)
	_overlay_layer = null
	_overlay_ctrl = null

	_unlock_camera()
	sequence_finished.emit()


func _ease_out_cubic(t: float) -> float:
	var inv: float = 1.0 - clampf(t, 0.0, 1.0)
	return 1.0 - inv * inv * inv


func _ease_in_out_cubic(t: float) -> float:
	var x: float = clampf(t, 0.0, 1.0)
	if x < 0.5:
		return 4.0 * x * x * x
	var k: float = -2.0 * x + 2.0
	return 1.0 - (k * k * k) * 0.5


# =============================================================================
# SOUS-CLASSES DE RENDU PROCÉDURAL FLAT-VECTOR
# =============================================================================

class _GoGroundLayer:
	extends Node2D

	var use_fallback_ash_tint: bool = false
	var ash_alpha: float = 0.0

	var _island_poly := PackedVector2Array()
	var _scorch_patches: Array[Dictionary] = []
	var _tire_tracks: Array[Dictionary] = []
	var _debris_particles: Array[Dictionary] = []

	func setup(
		island_poly: PackedVector2Array,
		scorch_patches: Array[Dictionary],
		tire_tracks: Array[Dictionary],
		debris_particles: Array[Dictionary]
	) -> void:
		_island_poly = island_poly
		_scorch_patches = scorch_patches
		_tire_tracks = tire_tracks
		_debris_particles = debris_particles

	func _draw() -> void:
		if use_fallback_ash_tint and ash_alpha > 0.01 and _island_poly.size() >= 3:
			draw_colored_polygon(_island_poly, Color(0.16, 0.14, 0.12, ash_alpha))

		for tr: Dictionary in _tire_tracks:
			var a: Vector2 = tr["a"]
			var b: Vector2 = tr["b"]
			var dir: Vector2 = (b - a).normalized()
			var perp := Vector2(-dir.y, dir.x) * (float(tr["w"]) * 0.55)
			var col: Color = tr["color"]
			draw_line(a + perp, b + perp, col, 2.2, true)
			draw_line(a - perp, b - perp, col, 2.2, true)

		for sp: Dictionary in _scorch_patches:
			var c: Vector2 = sp["pos"]
			var rx: float = float(sp["rx"])
			var ry: float = float(sp["ry"])
			_draw_ellipse(c, Vector2(rx, ry), Color(0.18, 0.14, 0.11, 0.52))
			_draw_ellipse(c, Vector2(rx * 0.58, ry * 0.56), Color(0.11, 0.09, 0.08, 0.70))

		for deb: Dictionary in _debris_particles:
			if bool(deb["landed"]):
				_draw_debris_piece(deb)

	func _draw_debris_piece(deb: Dictionary) -> void:
		var pos: Vector2 = deb["pos"]
		var rot: float = float(deb["rot"])
		var kind: String = str(deb["kind"])
		draw_set_transform(pos, rot, Vector2.ONE)
		match kind:
			"wood":
				draw_rect(Rect2(-6.0, -2.0, 12.0, 4.0), Color("#9C6234"), true)
			"hay":
				draw_circle(Vector2.ZERO, 4.0, Color("#E8C252"))
			"hat":
				draw_circle(Vector2.ZERO, 5.5, Color("#FFEAA2"))
				draw_circle(Vector2.ZERO, 2.8, Color("#D93829"))
			"helmet":
				draw_circle(Vector2.ZERO, 5.0, Color("#1F2E47"))
				draw_rect(Rect2(-4.0, -1.0, 8.0, 2.5), Color("#8CD3FF"), true)
			_:
				draw_rect(Rect2(-7.0, -1.2, 14.0, 2.4), Color("#693E1D"), true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _draw_ellipse(center: Vector2, radii: Vector2, col: Color) -> void:
		var pts := PackedVector2Array()
		for i: int in range(20):
			var a: float = TAU * float(i) / 20.0
			pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
		draw_colored_polygon(pts, col)


class _GoActorsLayer:
	extends Node2D

	var elapsed: float = 0.0
	var _font: Font = null
	var _barricades: Array[Dictionary] = []
	var _tractors: Array[Dictionary] = []
	var _peasants: Array[Dictionary] = []
	var _vans: Array[Dictionary] = []
	var _police: Array[Dictionary] = []

	func setup(
		font: Font,
		barricades: Array[Dictionary],
		tractors: Array[Dictionary],
		peasants: Array[Dictionary],
		vans: Array[Dictionary],
		police: Array[Dictionary]
	) -> void:
		_font = font
		_barricades = barricades
		_tractors = tractors
		_peasants = peasants
		_vans = vans
		_police = police

	func _draw() -> void:
		for bar: Dictionary in _barricades:
			if bool(bar["appeared"]) and not bool(bar["smashed"]):
				_draw_barricade(bar)

		for tr: Dictionary in _tractors:
			if elapsed >= float(tr["t0"]):
				_draw_tractor(tr)

		for p: Dictionary in _peasants:
			_draw_peasant(p)

		for cop: Dictionary in _police:
			if elapsed >= float(cop["t0"]):
				_draw_policeman(cop)

		for van: Dictionary in _vans:
			if elapsed >= float(van["t0"]):
				_draw_police_van(van)

	func _draw_barricade(bar: Dictionary) -> void:
		var age: float = elapsed - float(bar["appear_time"])
		var s: float = minf(age / 0.16, 1.0)
		var pos: Vector2 = bar["pos"]
		draw_set_transform(pos, 0.0, Vector2(s, s))
		# Ombre
		draw_rect(Rect2(-18.0, 2.0, 36.0, 6.0), Color(0.1, 0.15, 0.1, 0.25), true)
		# Bottes de paille derrière
		draw_rect(Rect2(-16.0, -9.0, 14.0, 11.0), Color("#E8C252"), true)
		draw_rect(Rect2(2.0, -9.0, 14.0, 11.0), Color("#E8C252"), true)
		draw_line(Vector2(-16.0, -4.0), Vector2(-2.0, -4.0), Color("#B88E28"), 1.5)
		draw_line(Vector2(2.0, -4.0), Vector2(16.0, -4.0), Color("#B88E28"), 1.5)
		# Barrière de bois & bande ambre/crème
		draw_rect(Rect2(-15.0, -14.0, 4.0, 16.0), Color("#693E1D"), true)
		draw_rect(Rect2(11.0, -14.0, 4.0, 16.0), Color("#693E1D"), true)
		draw_rect(Rect2(-19.0, -13.0, 38.0, 6.0), Color("#FFF7E6"), true)
		for k: int in range(-18, 18, 9):
			draw_rect(Rect2(float(k), -13.0, 5.0, 6.0), Color("#FCA31A"), true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _draw_tractor(tr: Dictionary) -> void:
		var pos: Vector2 = tr["pos"]
		var facing: float = float(tr["facing"])
		var tilt: float = float(tr["ko_tilt"]) if bool(tr["ko"]) else sin(elapsed * 18.0) * 0.03
		draw_set_transform(pos, tilt, Vector2(facing, 1.0))
		# Ombre
		draw_rect(Rect2(-20.0, 4.0, 40.0, 7.0), Color(0.1, 0.14, 0.1, 0.28), true)
		# Corps & capot
		draw_rect(Rect2(-16.0, -16.0, 18.0, 14.0), Color("#5D6B7D"), true)
		draw_rect(Rect2(0.0, -12.0, 16.0, 10.0), Color("#FCA31A"), true)
		# Cabine
		draw_rect(Rect2(-14.0, -26.0, 14.0, 11.0), Color("#8CD3FF"), true)
		draw_rect(Rect2(-15.0, -28.0, 16.0, 3.0), Color("#344D74"), true)
		# Pot d'échappement
		draw_rect(Rect2(10.0, -20.0, 3.0, 9.0), Color("#1F2E47"), true)
		# Roues
		draw_circle(Vector2(-10.0, -1.0), 8.0, Color("#1F2E47"))
		draw_circle(Vector2(-10.0, -1.0), 4.0, Color("#FFEAA2"))
		draw_circle(Vector2(11.0, 1.0), 5.5, Color("#1F2E47"))
		draw_circle(Vector2(11.0, 1.0), 2.5, Color("#FFEAA2"))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _draw_peasant(p: Dictionary) -> void:
		var pos: Vector2 = p["pos"]
		var facing: float = float(p["facing"])
		var ko: bool = bool(p["ko"])
		var bob: float = 0.0 if ko else absf(sin(elapsed * 12.0 + float(p["phase"]))) * 2.5
		var rot: float = float(p["ko_rot"]) if ko else 0.0

		# Ombre au sol
		draw_circle(pos + Vector2(0.0, 2.0), 6.5, Color(0.1, 0.14, 0.1, 0.25))

		draw_set_transform(pos + Vector2(0.0, -bob), rot, Vector2(facing, 1.0))
		# Corps (salopette bleue + chemise crème)
		draw_rect(Rect2(-4.5, -13.0, 9.0, 11.0), Color("#344D74"), true)
		draw_rect(Rect2(-4.5, -13.0, 9.0, 4.0), Color("#FFF7E6"), true)
		# Foulard rouge de révolte
		draw_rect(Rect2(-4.5, -14.0, 9.0, 2.5), Color("#D93829"), true)
		# Tête
		draw_circle(Vector2(0.0, -18.5), 5.2, Color("#F2C29B"))
		if ko:
			# Yeux X cartoon (KO comique)
			draw_line(Vector2(-2.5, -20.0), Vector2(-0.5, -18.0), Color("#1F2E47"), 1.3)
			draw_line(Vector2(-0.5, -20.0), Vector2(-2.5, -18.0), Color("#1F2E47"), 1.3)
			draw_line(Vector2(1.0, -20.0), Vector2(3.0, -18.0), Color("#1F2E47"), 1.3)
			draw_line(Vector2(3.0, -20.0), Vector2(1.0, -18.0), Color("#1F2E47"), 1.3)
		else:
			# Sourcils froncés
			draw_line(Vector2(-2.5, -20.2), Vector2(0.0, -19.2), Color("#1F2E47"), 1.2)
			draw_line(Vector2(3.0, -20.2), Vector2(0.8, -19.2), Color("#1F2E47"), 1.2)
			# Chapeau de paille
			if not bool(p["hat_lost"]):
				draw_rect(Rect2(-7.5, -23.0, 15.0, 2.4), Color("#FFEAA2"), true)
				draw_rect(Rect2(-4.5, -26.5, 9.0, 3.8), Color("#E2B75B"), true)

		# Outil (fourche, pancarte ou torche)
		if not ko:
			if bool(p["has_torch"]):
				draw_line(Vector2(4.0, -9.0), Vector2(8.0, -21.0), Color("#693E1D"), 2.0)
				draw_circle(Vector2(8.5, -22.5), 3.6, Color("#F45B2A"))
				draw_circle(Vector2(8.5, -23.0), 2.0, Color("#FFEAA2"))
			elif int(p["prop"]) == 1:
				draw_line(Vector2(4.5, -8.0), Vector2(4.5, -26.0), Color("#693E1D"), 1.8)
				draw_rect(Rect2(-3.0, -34.0, 15.0, 9.0), Color("#FFF7E6"), true)
				draw_rect(Rect2(-3.0, -34.0, 15.0, 2.0), Color("#D93829"), true)
			else:
				draw_line(Vector2(4.5, -6.0), Vector2(7.0, -25.0), Color("#693E1D"), 1.8)
				draw_line(Vector2(4.5, -25.0), Vector2(9.5, -25.0), Color("#A69B8E"), 1.6)
				draw_line(Vector2(4.5, -25.0), Vector2(4.5, -29.0), Color("#A69B8E"), 1.4)
				draw_line(Vector2(7.0, -25.0), Vector2(7.0, -29.5), Color("#A69B8E"), 1.4)
				draw_line(Vector2(9.5, -25.0), Vector2(9.5, -29.0), Color("#A69B8E"), 1.4)

		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# Étoiles étourdies au-dessus du paysan KO
		if ko:
			_draw_dizzy_stars(pos + Vector2(0.0, -14.0))

	func _draw_police_van(van: Dictionary) -> void:
		var pos: Vector2 = van["pos"]
		var facing: float = float(van["facing"])
		var jiggle: float = sin(elapsed * 22.0) * 0.025 if elapsed < 6.2 else 0.0
		draw_set_transform(pos, jiggle, Vector2(facing, 1.0))

		# Ombre
		draw_rect(Rect2(-24.0, 4.0, 48.0, 8.0), Color(0.1, 0.12, 0.16, 0.30), true)
		# Carrosserie fourgon
		draw_rect(Rect2(-22.0, -18.0, 44.0, 19.0), Color("#1F2E47"), true)
		draw_rect(Rect2(-22.0, -9.0, 44.0, 4.0), Color("#FFF7E6"), true)
		draw_rect(Rect2(10.0, -15.0, 10.0, 6.0), Color("#8CD3FF"), true)
		# Pare-chocs bélier avant
		draw_rect(Rect2(20.0, -8.0, 4.0, 9.0), Color("#A69B8E"), true)
		# Roues
		draw_circle(Vector2(-12.0, 1.0), 6.0, Color("#111622"))
		draw_circle(Vector2(-12.0, 1.0), 2.5, Color("#E9DAC2"))
		draw_circle(Vector2(13.0, 1.0), 6.0, Color("#111622"))
		draw_circle(Vector2(13.0, 1.0), 2.5, Color("#E9DAC2"))

		# Gyrophare clignotant rouge / bleu + halo
		var is_red: bool = int(floor(elapsed * 7.5)) % 2 == 0
		var siren_col: Color = Color("#F23847") if is_red else Color("#389BFF")
		var siren_dim: float = 1.0 if elapsed < 7.8 else 0.45
		draw_rect(Rect2(-5.0, -22.0, 10.0, 4.0), siren_col, true)
		draw_circle(Vector2(0.0, -21.0), 16.0, Color(siren_col.r, siren_col.g, siren_col.b, 0.24 * siren_dim))

		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _draw_policeman(cop: Dictionary) -> void:
		var pos: Vector2 = cop["pos"]
		var facing: float = float(cop["facing"])
		var ko: bool = bool(cop["ko"])
		var bob: float = 0.0 if ko else absf(sin(elapsed * 14.0 + float(cop["phase"]))) * 2.5
		var rot: float = float(cop["ko_rot"]) if ko else 0.0

		draw_circle(pos + Vector2(0.0, 2.0), 6.5, Color(0.1, 0.12, 0.16, 0.28))
		draw_set_transform(pos + Vector2(0.0, -bob), rot, Vector2(facing, 1.0))

		# Uniforme marine & bleu
		draw_rect(Rect2(-4.5, -13.0, 9.0, 11.0), Color("#1F2E47"), true)
		draw_rect(Rect2(-4.5, -13.0, 9.0, 4.0), Color("#2E68C6"), true)
		# Tête + casque anti-émeute + visière cyan
		draw_circle(Vector2(0.0, -18.5), 5.2, Color("#F2C29B"))
		if ko:
			draw_line(Vector2(-2.5, -20.0), Vector2(-0.5, -18.0), Color("#1F2E47"), 1.3)
			draw_line(Vector2(-0.5, -20.0), Vector2(-2.5, -18.0), Color("#1F2E47"), 1.3)
			draw_line(Vector2(1.0, -20.0), Vector2(3.0, -18.0), Color("#1F2E47"), 1.3)
			draw_line(Vector2(3.0, -20.0), Vector2(1.0, -18.0), Color("#1F2E47"), 1.3)
		else:
			draw_arc(Vector2(0.0, -19.5), 6.0, PI, TAU, 12, Color("#1F2E47"), 3.2)
			draw_rect(Rect2(-2.0, -20.5, 6.5, 3.0), Color("#8CD3FF"), true)
			# Bouclier & matraque cartoon
			draw_rect(Rect2(4.0, -16.0, 4.0, 12.0), Color("#2E68C6"), true)
			draw_rect(Rect2(4.6, -14.5, 2.8, 5.0), Color("#8CD3FF"), true)
			draw_line(Vector2(-4.0, -9.0), Vector2(-7.5, -18.0), Color("#1F2E47"), 2.2)

		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if ko:
			_draw_dizzy_stars(pos + Vector2(0.0, -14.0))

	func _draw_dizzy_stars(center: Vector2) -> void:
		for k: int in range(3):
			var a: float = elapsed * 4.5 + (TAU * float(k) / 3.0)
			var sp: Vector2 = center + Vector2(cos(a) * 8.5, sin(a) * 3.2)
			draw_circle(sp, 2.2, Color("#FFD152"))


class _GoFireSmokeLayer:
	extends Node2D

	var elapsed: float = 0.0
	var _font: Font = null
	var _fireballs: Array[Dictionary] = []
	var _fire_sources: Array[Dictionary] = []
	var _smoke_particles: Array[Dictionary] = []
	var _brawl_clouds: Array[Dictionary] = []
	var _debris_particles: Array[Dictionary] = []
	var _comic_pops: Array[Dictionary] = []

	func setup(
		font: Font,
		fireballs: Array[Dictionary],
		fire_sources: Array[Dictionary],
		smoke_particles: Array[Dictionary],
		brawl_clouds: Array[Dictionary],
		debris_particles: Array[Dictionary],
		comic_pops: Array[Dictionary]
	) -> void:
		_font = font
		_fireballs = fireballs
		_fire_sources = fire_sources
		_smoke_particles = smoke_particles
		_brawl_clouds = brawl_clouds
		_debris_particles = debris_particles
		_comic_pops = comic_pops

	func _draw() -> void:
		# Fumée sombre & poussière crème
		for sm: Dictionary in _smoke_particles:
			var age: float = float(sm["age"])
			var life: float = maxf(float(sm["life"]), 0.01)
			var t: float = clampf(age / life, 0.0, 1.0)
			var alpha: float = sin(minf(t * 3.0, PI * 0.5)) * (1.0 - t * t)
			if alpha <= 0.01:
				continue
			var r: float = float(sm["radius"]) * lerpf(0.7, 1.65, t)
			var pos: Vector2 = sm["pos"]
			if bool(sm["is_cream"]):
				draw_circle(pos, r, Color(1.0, 0.968, 0.902, 0.85 * alpha))
			else:
				var col: Color = Color("#3B3734").lerp(Color("#686058"), t)
				draw_circle(pos, r, Color(col.r, col.g, col.b, 0.72 * alpha))

		# Flammes cartoon multi-couches sur bâtiments & barricades
		for fs: Dictionary in _fire_sources:
			_draw_cartoon_flame_cluster(fs["pos"], float(fs["radius"]), float(fs["intensity"]))

		# Boules de feu lancées
		for fb: Dictionary in _fireballs:
			var pos: Vector2 = fb["pos"]
			draw_circle(pos, 7.5, Color("#F45B2A"))
			draw_circle(pos, 4.2, Color("#FFEAA2"))

		# Débris en vol
		for deb: Dictionary in _debris_particles:
			if not bool(deb["landed"]):
				_draw_flying_debris(deb)

		# Nuages de bagarre cartoon (Acte 4)
		for bc: Dictionary in _brawl_clouds:
			var t0: float = float(bc["t0"])
			var t1: float = float(bc["t1"])
			if elapsed >= t0 and elapsed <= t1:
				_draw_brawl_cloud(bc)

		# Callouts BD ("BLOCUS !", "AU FEU !", "BONK !", "KO !")
		for cp: Dictionary in _comic_pops:
			_draw_comic_pop(cp)

	func _draw_cartoon_flame_cluster(center: Vector2, radius: float, intensity: float) -> void:
		var t_base: float = elapsed * 10.5 + center.x * 0.1
		for k: int in range(3):
			var ox: float = (float(k) - 1.0) * radius * 0.55
			var h: float = radius * (0.95 + 0.25 * sin(t_base + float(k) * 2.1)) * intensity
			var sway: float = sin(t_base * 1.3 + float(k)) * 4.5
			var base_p: Vector2 = center + Vector2(ox, 6.0)
			var w: float = radius * 0.42
			var outer := PackedVector2Array([
				base_p + Vector2(-w, 0.0),
				base_p + Vector2(-w * 0.55, -h * 0.55),
				base_p + Vector2(sway, -h),
				base_p + Vector2(w * 0.55, -h * 0.55),
				base_p + Vector2(w, 0.0)
			])
			draw_colored_polygon(outer, Color("#D93829"))
			var mid := PackedVector2Array([
				base_p + Vector2(-w * 0.65, 0.0),
				base_p + Vector2(sway * 0.6, -h * 0.72),
				base_p + Vector2(w * 0.65, 0.0)
			])
			draw_colored_polygon(mid, Color("#F45B2A"))
			var core := PackedVector2Array([
				base_p + Vector2(-w * 0.35, 0.0),
				base_p + Vector2(sway * 0.3, -h * 0.45),
				base_p + Vector2(w * 0.35, 0.0)
			])
			draw_colored_polygon(core, Color("#FFEAA2"))

	func _draw_brawl_cloud(bc: Dictionary) -> void:
		var t0: float = float(bc["t0"])
		var t1: float = float(bc["t1"])
		var u: float = clampf((elapsed - t0) / maxf(t1 - t0, 0.01), 0.0, 1.0)
		var alpha: float = sin(u * PI)
		var r: float = float(bc["radius"]) * (0.75 + 0.35 * sin(u * PI))
		var pos: Vector2 = bc["pos"]
		var spin: float = elapsed * 5.0 + float(bc["seed"])

		for i: int in range(6):
			var a: float = spin + (TAU * float(i) / 6.0)
			var lobe_pos: Vector2 = pos + Vector2(cos(a) * r * 0.55, sin(a) * r * 0.42)
			draw_circle(lobe_pos, r * 0.58, Color(0.914, 0.855, 0.761, 0.92 * alpha))
		draw_circle(pos, r * 0.72, Color(1.0, 0.968, 0.902, 0.95 * alpha))

		# Étoiles & éclairs comiques qui jaillissent du nuage
		for k: int in range(3):
			var a: float = -spin * 1.4 + float(k) * (TAU / 3.0)
			var star_p: Vector2 = pos + Vector2(cos(a) * r * 1.05, sin(a) * r * 0.85)
			draw_circle(star_p, 4.0, Color(1.0, 0.82, 0.32, alpha))

	func _draw_flying_debris(deb: Dictionary) -> void:
		var pos: Vector2 = deb["pos"]
		var rot: float = float(deb["rot"])
		var kind: String = str(deb["kind"])
		draw_set_transform(pos, rot, Vector2.ONE)
		match kind:
			"wood":
				draw_rect(Rect2(-6.0, -2.0, 12.0, 4.0), Color("#9C6234"), true)
			"hay":
				draw_circle(Vector2.ZERO, 4.0, Color("#E8C252"))
			"hat":
				draw_circle(Vector2.ZERO, 6.0, Color("#FFEAA2"))
				draw_circle(Vector2.ZERO, 3.0, Color("#D93829"))
			"helmet":
				draw_circle(Vector2.ZERO, 5.5, Color("#1F2E47"))
				draw_rect(Rect2(-4.0, -1.0, 8.0, 2.5), Color("#8CD3FF"), true)
			_:
				draw_line(Vector2(-8.0, 0.0), Vector2(8.0, 0.0), Color("#693E1D"), 2.4)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _draw_comic_pop(cp: Dictionary) -> void:
		if _font == null:
			return
		var age: float = float(cp["age"])
		var life: float = maxf(float(cp["life"]), 0.01)
		var u: float = clampf(age / life, 0.0, 1.0)
		var alpha: float = minf(u * 6.0, 1.0) * (1.0 - maxf((u - 0.65) / 0.35, 0.0))
		if alpha <= 0.01:
			return
		var pos: Vector2 = cp["pos"]
		var word: String = str(cp["word"])
		var fsize: int = int(cp["size"])
		var col: Color = cp["color"]

		var sz: Vector2 = _font.get_string_size(word, HORIZONTAL_ALIGNMENT_CENTER, -1, fsize)
		var pill := Rect2(pos.x - sz.x * 0.5 - 10.0, pos.y - sz.y * 0.5 - 4.0, sz.x + 20.0, sz.y + 6.0)
		draw_rect(pill, Color(0.12, 0.18, 0.28, 0.92 * alpha), true)
		draw_rect(pill, Color(col.r, col.g, col.b, alpha), false, 2.0)
		draw_string(
			_font,
			Vector2(pos.x - sz.x * 0.5, pos.y + sz.y * 0.28),
			word,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			fsize,
			Color(col.r, col.g, col.b, alpha)
		)


class _GoOverlayControl:
	extends Control

	var _font: Font = null
	var _banner_text: String = ""
	var _banner_accent: Color = Color("#FCA31A")
	var _elapsed: float = 0.0
	var _siren_amp: float = 0.0
	var _fade_out: float = 1.0
	var _flash_color := Color(1.0, 1.0, 1.0, 0.0)
	var _flash_timer: float = 0.0
	var _flash_duration: float = 0.2

	func setup(font: Font) -> void:
		_font = font

	func set_banner(act: int, text: String) -> void:
		_banner_text = text
		match act:
			1:
				_banner_accent = Color("#FCA31A")
			2:
				_banner_accent = Color("#F45B2A")
			3:
				_banner_accent = Color("#389BFF")
			_:
				_banner_accent = Color("#FFD152")
		queue_redraw()

	func trigger_flash(col: Color, duration: float) -> void:
		_flash_color = col
		_flash_duration = maxf(duration, 0.05)
		_flash_timer = _flash_duration

	func update_fx(elapsed_time: float, siren_amp: float, fade_out: float, dt: float) -> void:
		_elapsed = elapsed_time
		_siren_amp = siren_amp
		_fade_out = fade_out
		if _flash_timer > 0.0:
			_flash_timer = maxf(_flash_timer - dt, 0.0)
		queue_redraw()

	func _draw() -> void:
		var vp: Vector2 = size
		if vp.x < 10.0 or vp.y < 10.0:
			return

		# Vignette sirène rouge / bleue douce sur les bords en Acte 3-4 (sans bord net)
		if _siren_amp > 0.01:
			var pulse: float = 0.5 + 0.5 * sin(_elapsed * 11.0)
			var left_a: float = 0.22 * _siren_amp * pulse * _fade_out
			var right_a: float = 0.22 * _siren_amp * (1.0 - pulse) * _fade_out
			const STRIPS: int = 8
			var strip_w: float = (vp.x * 0.20) / float(STRIPS)
			for i: int in range(STRIPS):
				var falloff: float = 1.0 - (float(i) / float(STRIPS))
				falloff *= falloff
				var x_l: float = float(i) * strip_w
				var x_r: float = vp.x - float(i + 1) * strip_w
				draw_rect(Rect2(x_l, 0.0, strip_w + 0.5, vp.y), Color(0.95, 0.22, 0.28, left_a * falloff), true)
				draw_rect(Rect2(x_r, 0.0, strip_w + 0.5, vp.y), Color(0.22, 0.61, 1.0, right_a * falloff), true)

		# Flash ponctuel
		if _flash_timer > 0.0:
			var fu: float = _flash_timer / _flash_duration
			draw_rect(Rect2(Vector2.ZERO, vp), Color(_flash_color.r, _flash_color.g, _flash_color.b, _flash_color.a * fu), true)

		# Bandeau Flash Info en haut de l'écran (style pilule UniverCity sans recouvrement)
		if _banner_text != "" and _font != null and _fade_out > 0.02:
			var fsize: int = 20
			var tsz: Vector2 = _font.get_string_size(_banner_text, HORIZONTAL_ALIGNMENT_CENTER, -1, fsize)
			var bw: float = clampf(tsz.x + 48.0, 280.0, vp.x - 40.0)
			var bh: float = 40.0
			var bx: float = (vp.x - bw) * 0.5
			var by: float = 16.0
			var pill_style := StyleBoxFlat.new()
			pill_style.bg_color = Color(0.11, 0.24, 0.14, 0.94 * _fade_out)
			pill_style.border_width_left = 2
			pill_style.border_width_top = 2
			pill_style.border_width_right = 2
			pill_style.border_width_bottom = 2
			pill_style.border_color = Color(_banner_accent.r, _banner_accent.g, _banner_accent.b, _fade_out)
			pill_style.corner_radius_top_left = 20
			pill_style.corner_radius_top_right = 20
			pill_style.corner_radius_bottom_right = 20
			pill_style.corner_radius_bottom_left = 20
			draw_style_box(pill_style, Rect2(bx, by, bw, bh))

			draw_string(
				_font,
				Vector2((vp.x - tsz.x) * 0.5, by + bh * 0.67),
				_banner_text,
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				fsize,
				Color(1.0, 0.97, 0.90, _fade_out)
			)
