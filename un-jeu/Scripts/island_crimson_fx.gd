class_name IslandCrimsonFx
extends Node

## Cinématique apocalyptique cramoisie en style flat-vector cartoon UniverCity.
## 3 Actes (~18.0s) :
## 1. L'Éveil & l'Ascension (0.0s - 4.8s) : éclairs pourpres, octogones orange & ascension du colosse
## 2. Le Pentacle & Les Ailes de Lumière (4.8s - 10.2s) : sceau cramoisi & croix d'ailes célestes
## 3. La Mer Rouge & Le Néant (10.2s - 18.0s) : océan rouge sang, croix écarlates & âmes ascendantes

signal sequence_finished

const CRIMSON_SHADER_PATH := "res://Shaders/island_crimson.gdshader"
const CRIMSON_THEME_PATH := "res://Assets/SFX/crimson_theme.ogg"
const BALOO_FONT_PATH := "res://Fonts/Baloo2-VariableFont_wght.ttf"

const ACT1_END: float = 4.80
const ACT2_END: float = 10.60
const TOTAL_DURATION: float = 18.10

# Palette apocalyptique cramoisie + armure pourpre/vert acide
const COL_OUTLINE := Color("#140B24")
const COL_ARMOR_PURPLE := Color("#5B3896")
const COL_ARMOR_DARK := Color("#361B66")
const COL_ARMOR_HI := Color("#885BD0")
const COL_NEON_GREEN := Color("#56F04A")
const COL_PYLON_ORANGE := Color("#FCA31A")
const COL_EYE_GLOW := Color("#FFF0A6")
const COL_CRIMSON_GLOW := Color("#FF1E44")
const COL_SCARLET := Color("#E82534")
const COL_FIERY_ORANGE := Color("#FF6A2B")
const COL_GOLD_VEIN := Color("#FFD666")
const COL_WHITE_HOT := Color("#FFF8EB")
const COL_ORB_ORANGE := Color("#FF8A2B")
const COL_ORB_RED := Color("#FF2D48")

# Références contextuelles
var _game_manager: Node2D = null
var _camera: Camera2D = null
var _buildings: Array[Node2D] = []
var _map_visual: Node2D = null
var _map_sprite: Sprite2D = null
var _island_zone: Polygon2D = null
var _decoration_layer: CanvasItem = null
var _sfx_place: AudioStreamPlayer = null
var _sfx_select: AudioStreamPlayer = null

# Sauvegarde matériaux / bâtiments pour cleanup propre
var _orig_map_material: Material = null
var _had_map_material_saved: bool = false
var _crimson_mat: ShaderMaterial = null
var _modulate_targets: Array[Dictionary] = []
var _building_records: Array[Dictionary] = []

# Caméra & géométrie de l'île
var _cam_start_pos: Vector2 = Vector2.ZERO
var _cam_start_zoom: Vector2 = Vector2.ONE
var _cam_wide_pos: Vector2 = Vector2(656.0, 320.0)
var _cam_wide_zoom: Vector2 = Vector2(0.75, 0.75)
var _cam_focus_pos: Vector2 = Vector2(656.0, 290.0)
var _cam_focus_zoom: Vector2 = Vector2(1.18, 1.18)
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

# Nœuds visuels
var _world_fx_root: Node2D = null
var _ground_layer: _CrimsonGroundLayer = null
var _crosses_layer: _ScarletCrossesLayer = null
var _colossus_layer: _WorldColossusLayer = null
var _orbs_layer: _SoulOrbsLayer = null
var _overlay_layer: CanvasLayer = null
var _overlay_ctrl: _CrimsonOverlayControl = null
var _bold_font: Font = null
var _theme_player: AudioStreamPlayer = null

# État de séquence
var _is_playing: bool = false
var _is_finished: bool = false
var _idle_alive: bool = false
var _elapsed: float = 0.0
var _idle_time: float = 0.0
var _rng := RandomNumberGenerator.new()

# Déclencheurs ponctuels
var _theme_started: bool = false
var _act2_started: bool = false
var _wings_burst_done: bool = false
var _act3_started: bool = false
var _oct_ring_accum: float = 0.0
var _orb_accum: float = 0.0
var _shake_strength: float = 0.0
var _shake_phase: float = 0.0

# Données planifiées
var _cross_events: Array[Dictionary] = []
var _active_sfx: Array[Dictionary] = []
var _colossus_origin: Vector2 = Vector2(656.0, 340.0)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)


func play(context: Dictionary) -> void:
	if _is_playing:
		return

	_is_playing = true
	_is_finished = false
	_idle_alive = false
	_elapsed = 0.0
	_idle_time = 0.0
	_rng.seed = 20260999

	_theme_started = false
	_act2_started = false
	_wings_burst_done = false
	_act3_started = false
	_oct_ring_accum = 0.0
	_orb_accum = 0.0
	_shake_strength = 6.5
	_shake_phase = 0.0

	_bold_font = _load_bold_font()
	_extract_context(context)
	_discover_island_geometry()
	_plan_choreography()
	_compute_camera_keyframes()
	_lock_camera()
	_hide_building_overheads()
	_build_fx_scene()
	_prepare_crimson_visuals()

	if is_instance_valid(_overlay_ctrl):
		_overlay_ctrl.trigger_flash(Color(0.95, 0.20, 0.35, 0.45), 0.42)
	if is_instance_valid(_ground_layer):
		_ground_layer.spawn_octagon_ring(_colossus_origin, 420.0, 1.85)
		_ground_layer.spawn_lightning_bolt(_colossus_origin, 0.55)

	_play_sfx("place", 0.35, -1.0)
	set_process(true)


func cleanup() -> void:
	_is_playing = false
	_idle_alive = false
	set_process(false)
	_unlock_camera()
	_cleanup_active_sfx()
	_cleanup_theme_player()
	_restore_scene_state()

	_detach_and_free(_overlay_layer)
	_overlay_layer = null
	_overlay_ctrl = null

	_detach_and_free(_world_fx_root)
	_world_fx_root = null
	_ground_layer = null
	_crosses_layer = null
	_colossus_layer = null
	_orbs_layer = null


func _exit_tree() -> void:
	_cleanup_active_sfx()
	_cleanup_theme_player()
	if not _is_finished:
		_unlock_camera()
		_restore_scene_state()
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


func _restore_scene_state() -> void:
	if _had_map_material_saved and is_instance_valid(_map_sprite):
		_map_sprite.material = _orig_map_material
	_had_map_material_saved = false
	_crimson_mat = null

	for entry: Dictionary in _modulate_targets:
		var target_node: Variant = entry.get("node", null)
		if is_instance_valid(target_node) and target_node is CanvasItem:
			(target_node as CanvasItem).modulate = entry["orig"] as Color
	_modulate_targets.clear()

	for rec: Dictionary in _building_records:
		var bld: Variant = rec.get("building", null)
		if is_instance_valid(bld) and bld is Node2D:
			var n: Node2D = bld as Node2D
			n.visible = bool(rec["orig_vis"])
			n.scale = rec["orig_scale"] as Vector2
			n.position = rec["orig_pos"] as Vector2
			n.modulate = rec["orig_mod"] as Color
	_building_records.clear()


func _load_bold_font() -> Font:
	var base_res: Resource = ResourceLoader.load(BALOO_FONT_PATH)
	if base_res is Font:
		var fv := FontVariation.new()
		fv.base_font = base_res as Font
		fv.variation_opentype = {"wght": 700}
		return fv
	return ThemeDB.fallback_font


func _process(delta: float) -> void:
	var dt: float = clampf(delta, 0.0, 0.06)

	if _idle_alive:
		_idle_time += dt
		_update_ambient_aftermath(dt)
		return

	if not _is_playing:
		return

	_elapsed += dt
	_update_active_sfx(dt)
	_update_camera_rig(dt)
	_update_acts(dt)
	_update_visual_layers(dt)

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
	_island_zone = null
	_decoration_layer = null
	_sfx_place = null
	_sfx_select = null

	if context == null:
		context = {}

	var raw_gm: Variant = context.get("game_manager", null)
	if is_instance_valid(raw_gm) and raw_gm is Node2D:
		_game_manager = raw_gm as Node2D
	elif is_instance_valid(get_parent()) and get_parent() is Node2D:
		_game_manager = get_parent() as Node2D

	var raw_cam: Variant = context.get("camera", null)
	if is_instance_valid(raw_cam) and raw_cam is Camera2D:
		_camera = raw_cam as Camera2D
	elif is_instance_valid(_game_manager):
		var cam_node: Node = _game_manager.get_node_or_null("Camera2D")
		if is_instance_valid(cam_node) and cam_node is Camera2D:
			_camera = cam_node as Camera2D

	var raw_buildings: Variant = context.get("buildings", null)
	if raw_buildings is Array:
		var seen: Dictionary = {}
		for item: Variant in (raw_buildings as Array):
			if not is_instance_valid(item) or not (item is Node2D):
				continue
			var bld: Node2D = item as Node2D
			if bld.is_queued_for_deletion():
				continue
			var bid: int = bld.get_instance_id()
			if not seen.has(bid):
				seen[bid] = true
				_buildings.append(bld)

	var raw_map: Variant = context.get("map_visual", null)
	if is_instance_valid(raw_map) and raw_map is Node2D:
		_map_visual = raw_map as Node2D
		if _map_visual is Sprite2D and (_map_visual as Sprite2D).texture != null:
			_map_sprite = _map_visual as Sprite2D

	if not is_instance_valid(_map_sprite) and is_instance_valid(_game_manager):
		var bg_node: Node = _game_manager.get_node_or_null("MapBackground")
		if is_instance_valid(bg_node) and bg_node is Sprite2D and (bg_node as Sprite2D).texture != null:
			_map_sprite = bg_node as Sprite2D
			if not is_instance_valid(_map_visual):
				_map_visual = _map_sprite

	var raw_iz: Variant = context.get("island_zone", null)
	if is_instance_valid(raw_iz) and raw_iz is Polygon2D:
		_island_zone = raw_iz as Polygon2D
	elif is_instance_valid(_game_manager):
		var iz_node: Node = _game_manager.get_node_or_null("IslandZone")
		if is_instance_valid(iz_node) and iz_node is Polygon2D:
			_island_zone = iz_node as Polygon2D

	if is_instance_valid(_game_manager):
		var deco: Node = _game_manager.get_node_or_null("Decoration")
		if is_instance_valid(deco) and deco is CanvasItem:
			_decoration_layer = deco as CanvasItem

	var raw_place: Variant = context.get("sfx_place", null)
	if is_instance_valid(raw_place) and raw_place is AudioStreamPlayer:
		_sfx_place = raw_place as AudioStreamPlayer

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

	if is_instance_valid(_island_zone) and _island_zone.polygon.size() >= 3:
		var min_pt := Vector2(INF, INF)
		var max_pt := Vector2(-INF, -INF)
		var transformed := PackedVector2Array()
		for p: Vector2 in _island_zone.polygon:
			var local_p: Vector2 = p
			if is_instance_valid(_game_manager):
				local_p = _game_manager.to_local(_island_zone.to_global(p))
			else:
				local_p = _island_zone.position + p * _island_zone.scale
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
		_cam_start_pos = _island_center
		_cam_start_zoom = Vector2(0.75, 0.75)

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

	var island_w: float = maxf(_island_rect.size.x * 1.14, 200.0)
	var island_h: float = maxf(_island_rect.size.y * 1.18, 200.0)
	var fit_island_x: float = vp_size.x / (parent_scale.x * island_w)
	var fit_island_y: float = vp_size.y / (parent_scale.y * island_h)
	var wide_z: float = clampf(minf(fit_island_x, fit_island_y), min_safe_zoom, minf(1.0, max_safe_zoom))
	_cam_wide_zoom = Vector2(wide_z, wide_z)
	_cam_wide_pos = _clamp_cam_pos(_island_center, _cam_wide_zoom, vp_size, parent_scale)

	var focus_z: float = clampf(maxf(wide_z * 1.30, 0.96), min_safe_zoom, minf(1.22, max_safe_zoom))
	_cam_focus_zoom = Vector2(focus_z, focus_z)
	_cam_focus_pos = _clamp_cam_pos(_colossus_origin + Vector2(0.0, -24.0), _cam_focus_zoom, vp_size, parent_scale)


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
		return _island_center
	if is_instance_valid(_game_manager):
		return _game_manager.to_local(node.global_position)
	return node.position


func _clamp_to_island(pt: Vector2) -> Vector2:
	if _island_poly.size() >= 3 and Geometry2D.is_point_in_polygon(pt, _island_poly):
		return pt
	var cur: Vector2 = pt
	for _step: int in range(14):
		cur = cur.lerp(_island_center, 0.20)
		if _island_poly.size() < 3 or Geometry2D.is_point_in_polygon(cur, _island_poly):
			return cur
	return _island_center


# =============================================================================
# PLANIFICATION DES 3 ACTES (COLOSSE, CROIX ÉCARLATES & DISSOLUTION)
# =============================================================================

func _plan_choreography() -> void:
	_building_records.clear()
	_cross_events.clear()

	var span_x: float = maxf(_island_rect.size.x, 760.0)
	var span_y: float = maxf(_island_rect.size.y, 440.0)
	_colossus_origin = _clamp_to_island(_island_center + Vector2(0.0, span_y * 0.08))

	# 1. Dissolution de chaque bâtiment placé en Acte 3 + croix écarlate sur place!
	var b_count: int = _buildings.size()
	for i: int in range(b_count):
		var bld: Node2D = _buildings[i]
		if not is_instance_valid(bld):
			continue
		var frac: float = float(i) / float(maxi(b_count - 1, 1))
		var bpos: Vector2 = _get_local_pos(bld)
		var trig_t: float = lerpf(10.75, 13.80, frac)
		_building_records.append({
			"building": bld,
			"pos": bpos,
			"orig_pos": bld.position,
			"orig_scale": bld.scale,
			"orig_mod": bld.modulate,
			"orig_vis": bld.visible,
			"trig_t": trig_t,
			"dissolved": false
		})
		_cross_events.append({
			"pos": bpos,
			"t": trig_t,
			"height": _rng.randf_range(125.0, 175.0),
			"width": _rng.randf_range(58.0, 84.0),
			"erupted": false
		})

	# 2. 18 grandes croix écarlates lumineuses réparties sur toute l'île
	var cross_offsets: Array[Vector2] = [
		Vector2(-0.36, -0.18), Vector2(0.36, -0.18),
		Vector2(-0.22, -0.24), Vector2(0.22, -0.24),
		Vector2(-0.40, 0.06), Vector2(0.40, 0.08),
		Vector2(-0.26, 0.14), Vector2(0.26, 0.14),
		Vector2(-0.14, 0.25), Vector2(0.14, 0.25),
		Vector2(-0.33, 0.26), Vector2(0.33, 0.26),
		Vector2(-0.18, -0.04), Vector2(0.18, -0.04),
		Vector2(-0.06, 0.31), Vector2(0.07, 0.30),
		Vector2(-0.09, -0.29), Vector2(0.10, -0.29)
	]
	for i: int in range(cross_offsets.size()):
		var off: Vector2 = cross_offsets[i]
		var pt: Vector2 = _clamp_to_island(_island_center + Vector2(off.x * span_x, off.y * span_y))
		var frac: float = float(i) / float(maxi(cross_offsets.size() - 1, 1))
		_cross_events.append({
			"pos": pt,
			"t": lerpf(10.55, 14.35, frac),
			"height": _rng.randf_range(115.0, 195.0),
			"width": _rng.randf_range(52.0, 92.0),
			"erupted": false
		})


# =============================================================================
# CONSTRUCTION DES COUCHES VISUELLES & SHADER
# =============================================================================

func _build_fx_scene() -> void:
	var parent_world: Node = _game_manager if is_instance_valid(_game_manager) else self

	_world_fx_root = Node2D.new()
	_world_fx_root.name = "IslandCrimsonWorldFX"
	_world_fx_root.process_mode = Node.PROCESS_MODE_ALWAYS
	parent_world.add_child(_world_fx_root)

	var blds_node: Node = parent_world.get_node_or_null("Buildings")
	if is_instance_valid(blds_node) and blds_node.get_parent() == parent_world:
		parent_world.move_child(_world_fx_root, blds_node.get_index())

	_ground_layer = _CrimsonGroundLayer.new()
	_ground_layer.name = "CrimsonGroundLayer"
	_ground_layer.z_index = 2
	_ground_layer.setup(_island_poly)
	_world_fx_root.add_child(_ground_layer)

	_crosses_layer = _ScarletCrossesLayer.new()
	_crosses_layer.name = "ScarletCrossesLayer"
	_crosses_layer.z_index = 34
	_crosses_layer.setup(_cross_events)
	_world_fx_root.add_child(_crosses_layer)

	_colossus_layer = _WorldColossusLayer.new()
	_colossus_layer.name = "WorldColossusLayer"
	_colossus_layer.z_index = 46
	_colossus_layer.setup(_colossus_origin, _island_center)
	_world_fx_root.add_child(_colossus_layer)

	_orbs_layer = _SoulOrbsLayer.new()
	_orbs_layer.name = "SoulOrbsLayer"
	_orbs_layer.z_index = 58
	_world_fx_root.add_child(_orbs_layer)

	_overlay_layer = CanvasLayer.new()
	_overlay_layer.name = "IslandCrimsonOverlay"
	_overlay_layer.layer = 88
	_overlay_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_overlay_layer)

	_overlay_ctrl = _CrimsonOverlayControl.new()
	_overlay_ctrl.name = "CrimsonOverlayControl"
	_overlay_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_ctrl.setup(_bold_font)
	_overlay_layer.add_child(_overlay_ctrl)


func _prepare_crimson_visuals() -> void:
	_crimson_mat = null
	_modulate_targets.clear()
	_had_map_material_saved = false

	if is_instance_valid(_map_sprite) and _map_sprite.texture != null:
		_orig_map_material = _map_sprite.material
		_had_map_material_saved = true
		var shader_res: Resource = ResourceLoader.load(CRIMSON_SHADER_PATH)
		if shader_res is Shader:
			_crimson_mat = ShaderMaterial.new()
			_crimson_mat.shader = shader_res as Shader
			var ep_uv := Vector2(0.5, 0.5)
			var aspect: float = 1.64
			if _has_bg_rect and _bg_local_rect.size.x > 1.0 and _bg_local_rect.size.y > 1.0:
				ep_uv = Vector2(
					clampf((_island_center.x - _bg_local_rect.position.x) / _bg_local_rect.size.x, 0.08, 0.92),
					clampf((_island_center.y - _bg_local_rect.position.y) / _bg_local_rect.size.y, 0.08, 0.92)
				)
				aspect = clampf(_bg_local_rect.size.x / _bg_local_rect.size.y, 0.5, 3.0)

			_crimson_mat.set_shader_parameter("crimson_amount", 0.0)
			_crimson_mat.set_shader_parameter("wave_radius", 0.0)
			_crimson_mat.set_shader_parameter("pulse_intensity", 0.0)
			_crimson_mat.set_shader_parameter("time_phase", 0.0)
			_crimson_mat.set_shader_parameter("epicenter_uv", ep_uv)
			_crimson_mat.set_shader_parameter("aspect_ratio", aspect)
			_map_sprite.material = _crimson_mat
		else:
			_modulate_targets.append({"node": _map_sprite, "orig": _map_sprite.modulate})

	if is_instance_valid(_map_visual) and _map_visual != _map_sprite and _map_visual is CanvasItem:
		_modulate_targets.append({"node": _map_visual, "orig": (_map_visual as CanvasItem).modulate})

	if is_instance_valid(_decoration_layer) and _decoration_layer != _map_visual and _decoration_layer != _map_sprite:
		_modulate_targets.append({"node": _decoration_layer, "orig": _decoration_layer.modulate})

	if is_instance_valid(_ground_layer):
		_ground_layer.use_fallback_tint = (_crimson_mat == null)


# =============================================================================
# CAMÉRA CINÉMATIQUE
# =============================================================================

func _update_camera_rig(dt: float) -> void:
	if not is_instance_valid(_camera):
		return

	_shake_strength = maxf(_shake_strength - dt * 11.0, 0.0)
	_shake_phase += dt * 48.0

	var target_pos: Vector2 = _cam_wide_pos
	var target_zoom: Vector2 = _cam_wide_zoom

	if _elapsed < 2.20:
		var u: float = _ease_in_out_cubic(clampf(_elapsed / 1.85, 0.0, 1.0))
		target_pos = _cam_start_pos.lerp(_cam_focus_pos, u)
		target_zoom = _cam_start_zoom.lerp(_cam_focus_zoom, u)
	elif _elapsed < ACT1_END:
		var u: float = _ease_in_out_cubic(clampf((_elapsed - 2.20) / (ACT1_END - 2.20), 0.0, 1.0))
		target_pos = _cam_focus_pos.lerp(_cam_wide_pos, u)
		target_zoom = _cam_focus_zoom.lerp(_cam_wide_zoom, u)
	else:
		target_pos = _cam_wide_pos
		target_zoom = _cam_wide_zoom

	_camera.position = target_pos
	_camera.zoom = target_zoom

	if _shake_strength > 0.05:
		var inv_z: float = 1.0 / maxf(_camera.zoom.x, 0.35)
		var sx: float = sin(_shake_phase * 1.19) * 0.72
		var sy: float = cos(_shake_phase * 1.47) * 0.72
		_camera.offset = Vector2(sx, sy) * _shake_strength * minf(inv_z, 1.6)
	else:
		_camera.offset = Vector2.ZERO


# =============================================================================
# CHORÉGRAPHIE DES 3 ACTES APOCALYPTIQUES
# =============================================================================

func _update_acts(dt: float) -> void:
	# Musique chorale principale dès t = 0.05s
	if not _theme_started and _elapsed >= 0.05:
		_theme_started = true
		_theme_player = _play_ogg_theme(CRIMSON_THEME_PATH, 0.0)

	# Fondu audio doux sur les 0.8s finales
	if is_instance_valid(_theme_player) and _elapsed >= TOTAL_DURATION - 0.80:
		var fu: float = clampf((_elapsed - (TOTAL_DURATION - 0.80)) / 0.80, 0.0, 1.0)
		_theme_player.volume_db = lerpf(0.0, -24.0, fu)

	# Bandes cinéma noires & bords écarlates
	if is_instance_valid(_overlay_ctrl):
		var bar_in: float = _ease_out_cubic(clampf(_elapsed / 0.45, 0.0, 1.0))
		var bar_out: float = 1.0 - _ease_in_out_cubic(clampf((_elapsed - (TOTAL_DURATION - 0.45)) / 0.45, 0.0, 1.0))
		_overlay_ctrl.letterbox_ratio = minf(bar_in, bar_out)

	# ---------------------------------------------------------
	# ACTE 1 (0.0s -> 4.8s) : Éveil, octogones orange & ascension du colosse
	# ---------------------------------------------------------
	if _elapsed < ACT1_END:
		_oct_ring_accum += dt * 1.35
		if _oct_ring_accum >= 1.0:
			_oct_ring_accum -= 1.0
			if is_instance_valid(_ground_layer):
				_ground_layer.spawn_octagon_ring(_colossus_origin, 460.0, 1.70)
				_ground_layer.spawn_lightning_bolt(_colossus_origin + Vector2(_rng.randf_range(-40.0, 40.0), 0.0), 0.35)

		if is_instance_valid(_colossus_layer):
			var emerge_u: float = _ease_out_cubic(clampf(_elapsed / 1.40, 0.0, 1.0))
			var ascend_u: float = _ease_in_out_cubic(clampf((_elapsed - 2.35) / (ACT1_END - 2.35), 0.0, 1.0))
			_colossus_layer.colossus_visible = true
			_colossus_layer.emerge_u = emerge_u
			_colossus_layer.spread_u = clampf((_elapsed - 2.10) / 1.45, 0.0, 1.0)
			_colossus_layer.ascend_offset_y = lerpf(0.0, -340.0, ascend_u)
			_colossus_layer.wings_u = 0.0
			_colossus_layer.pentacle_u = 0.0
			_colossus_layer.world_hover_mode = false

	# ---------------------------------------------------------
	# ACTE 2 (4.8s -> 10.2s) : Pentacle cramoisi & Ailes de Lumière plein ciel!
	# ---------------------------------------------------------
	if _elapsed >= ACT1_END and _elapsed < ACT2_END:
		if not _act2_started:
			_act2_started = true
			_shake_strength = maxf(_shake_strength, 5.5)
			if is_instance_valid(_overlay_ctrl):
				_overlay_ctrl.set_banner("ÉVEIL DU TROISIÈME IMPACT", COL_SCARLET)
				_overlay_ctrl.trigger_flash(Color(1.0, 0.25, 0.35, 0.42), 0.42)

		var sky_in: float = _ease_out_cubic(clampf((_elapsed - ACT1_END) / 0.55, 0.0, 1.0))
		var sky_out: float = 1.0 - _ease_in_out_cubic(clampf((_elapsed - (ACT2_END - 0.65)) / 0.65, 0.0, 1.0))
		var pent_u: float = _ease_out_cubic(clampf((_elapsed - 4.95) / 1.25, 0.0, 1.0))
		var wings_u: float = 0.0
		if _elapsed >= 6.20:
			if not _wings_burst_done:
				_wings_burst_done = true
				_shake_strength = maxf(_shake_strength, 9.5)
				_play_sfx("place", 0.38, 0.0)
				if is_instance_valid(_overlay_ctrl):
					_overlay_ctrl.trigger_flash(Color(1.0, 0.86, 0.62, 0.68), 0.55)
			wings_u = _ease_out_cubic(clampf((_elapsed - 6.20) / 1.35, 0.0, 1.0))

		if is_instance_valid(_overlay_ctrl):
			_overlay_ctrl.sky_alpha = minf(sky_in, sky_out)
			_overlay_ctrl.pentacle_u = pent_u
			_overlay_ctrl.wings_u = wings_u
			_overlay_ctrl.banner_alpha = minf(sky_in, sky_out)

	# ---------------------------------------------------------
	# ACTE 3 (10.2s -> TOTAL_DURATION) : Mer Rouge, Croix Écarlates & Dissolution!
	# ---------------------------------------------------------
	if _elapsed >= ACT2_END - 0.55:
		if not _act3_started and _elapsed >= ACT2_END:
			_act3_started = true
			_shake_strength = maxf(_shake_strength, 10.5)
			_play_sfx("place", 0.30, 0.0)
			if is_instance_valid(_overlay_ctrl):
				_overlay_ctrl.sky_alpha = 0.0
				_overlay_ctrl.banner_alpha = 0.0
				_overlay_ctrl.trigger_flash(Color(1.0, 0.22, 0.25, 0.55), 0.55)

		# Transformation du shader en Mer Rouge sang & terre cendrée
		var crim_u: float = _ease_out_cubic(clampf((_elapsed - (ACT2_END - 0.35)) / 2.65, 0.0, 1.0))
		var wave_u: float = _ease_out_cubic(clampf((_elapsed - (ACT2_END - 0.35)) / 2.95, 0.0, 1.0))
		var pulse_u: float = 0.60 + 0.35 * sin(_elapsed * 3.2)

		if _crimson_mat != null:
			_crimson_mat.set_shader_parameter("crimson_amount", crim_u)
			_crimson_mat.set_shader_parameter("wave_radius", lerpf(0.02, 1.95, wave_u))
			_crimson_mat.set_shader_parameter("pulse_intensity", pulse_u)
			_crimson_mat.set_shader_parameter("time_phase", _elapsed)

		var ruin_tint: Color = Color.WHITE.lerp(Color(0.76, 0.42, 0.44, 1.0), crim_u)
		for entry: Dictionary in _modulate_targets:
			var target_node: Variant = entry.get("node", null)
			if is_instance_valid(target_node) and target_node is CanvasItem:
				(target_node as CanvasItem).modulate = (entry["orig"] as Color) * ruin_tint

		if is_instance_valid(_ground_layer):
			_ground_layer.crimson_progress = crim_u

		# Colosse + Pentacle + Ailes de Lumière planant au-dessus de l'île entière!
		if is_instance_valid(_colossus_layer):
			_colossus_layer.colossus_visible = true
			_colossus_layer.world_hover_mode = true
			_colossus_layer.emerge_u = 1.0
			_colossus_layer.spread_u = 1.0
			_colossus_layer.wings_u = 1.0
			_colossus_layer.pentacle_u = 1.0

		# Éruption des croix écarlates lumineuses & jaillissement d'orbes d'âmes!
		for ce: Dictionary in _cross_events:
			if not bool(ce["erupted"]) and _elapsed >= float(ce["t"]):
				ce["erupted"] = true
				_shake_strength = maxf(_shake_strength, 3.6)
				if is_instance_valid(_orbs_layer):
					var cpos: Vector2 = ce["pos"] as Vector2
					for _k: int in range(8):
						_orbs_layer.spawn_orb(
							cpos + Vector2(_rng.randf_range(-28.0, 28.0), _rng.randf_range(-20.0, 12.0)),
							Vector2(_rng.randf_range(-28.0, 28.0), _rng.randf_range(-135.0, -60.0)),
							_rng.randf_range(3.8, 8.2),
							_rng.randf_range(2.2, 4.0),
							COL_ORB_ORANGE if _rng.randf() < 0.55 else COL_ORB_RED
						)

		# Dissolution des bâtiments existants
		for rec: Dictionary in _building_records:
			var bld_var: Variant = rec["building"]
			if not is_instance_valid(bld_var) or not (bld_var is Node2D):
				continue
			var bld: Node2D = bld_var as Node2D
			var tt: float = float(rec["trig_t"])
			if _elapsed < tt:
				continue
			var du: float = clampf((_elapsed - tt) / 0.85, 0.0, 1.0)
			var orig_m: Color = rec["orig_mod"] as Color
			var orig_s: Vector2 = rec["orig_scale"] as Vector2
			if du < 1.0:
				bld.modulate = orig_m.lerp(Color(0.32, 0.08, 0.12, 0.0), du)
				bld.scale = orig_s * Vector2(lerpf(1.0, 1.14, du), lerpf(1.0, 0.72, du))
			else:
				bld.visible = false

		# Pluie ascendante continue d'orbes orange/rouge dérivant vers les Ailes de Lumière!
		if is_instance_valid(_orbs_layer):
			_orb_accum += dt * 36.0
			while _orb_accum >= 1.0:
				_orb_accum -= 1.0
				var sp: Vector2 = _pick_random_island_point()
				var pull_x: float = (_island_center.x - sp.x) * 0.14
				_orbs_layer.spawn_orb(
					sp,
					Vector2(pull_x + _rng.randf_range(-24.0, 24.0), _rng.randf_range(-130.0, -52.0)),
					_rng.randf_range(3.2, 7.8),
					_rng.randf_range(2.4, 4.4),
					COL_ORB_ORANGE if _rng.randf() < 0.52 else COL_ORB_RED
				)

		# Brume rouge apocalyptique, vignette & légende "TOUT RETOURNE AU NÉANT..."
		if is_instance_valid(_overlay_ctrl):
			var haze_u: float = clampf((_elapsed - ACT2_END) / 1.40, 0.0, 1.0)
			var end_fade: float = 1.0 - clampf((_elapsed - (TOTAL_DURATION - 0.50)) / 0.50, 0.0, 1.0)
			_overlay_ctrl.crimson_haze = haze_u * end_fade
			if _elapsed >= ACT2_END + 0.90:
				_overlay_ctrl.ominous_caption = "TOUT RETOURNE AU NÉANT..."
				_overlay_ctrl.caption_alpha = clampf((_elapsed - (ACT2_END + 0.90)) / 0.85, 0.0, 1.0) * end_fade
			else:
				_overlay_ctrl.ominous_caption = ""
				_overlay_ctrl.caption_alpha = 0.0


func _update_visual_layers(dt: float) -> void:
	if is_instance_valid(_ground_layer):
		_ground_layer.step(dt, _elapsed)
	if is_instance_valid(_crosses_layer):
		_crosses_layer.step(dt, _elapsed)
	if is_instance_valid(_colossus_layer):
		_colossus_layer.step(dt, _elapsed)
	if is_instance_valid(_orbs_layer):
		_orbs_layer.step(dt)
	if is_instance_valid(_overlay_ctrl):
		_overlay_ctrl.step(dt, _elapsed)


func _update_ambient_aftermath(dt: float) -> void:
	var t_now: float = TOTAL_DURATION + _idle_time
	if _crimson_mat != null:
		_crimson_mat.set_shader_parameter("time_phase", t_now)
		_crimson_mat.set_shader_parameter("pulse_intensity", 0.55 + 0.25 * sin(t_now * 2.2))

	if is_instance_valid(_orbs_layer):
		_orb_accum += dt * 14.0
		while _orb_accum >= 1.0:
			_orb_accum -= 1.0
			var sp: Vector2 = _pick_random_island_point()
			var pull_x: float = (_island_center.x - sp.x) * 0.12
			_orbs_layer.spawn_orb(
				sp,
				Vector2(pull_x + _rng.randf_range(-16.0, 16.0), _rng.randf_range(-92.0, -40.0)),
				_rng.randf_range(3.2, 6.8),
				_rng.randf_range(2.6, 4.2),
				COL_ORB_ORANGE if _rng.randf() < 0.52 else COL_ORB_RED
			)
		_orbs_layer.step(dt)

	if is_instance_valid(_ground_layer):
		_ground_layer.step(dt, t_now)
	if is_instance_valid(_crosses_layer):
		_crosses_layer.step(dt, t_now)
	if is_instance_valid(_colossus_layer):
		_colossus_layer.step(dt, t_now)


func _pick_random_island_point() -> Vector2:
	for _attempt: int in range(12):
		var cand := Vector2(
			_rng.randf_range(_island_rect.position.x + 25.0, _island_rect.end.x - 25.0),
			_rng.randf_range(_island_rect.position.y + 25.0, _island_rect.end.y - 25.0)
		)
		if _island_poly.size() < 3 or Geometry2D.is_point_in_polygon(cand, _island_poly):
			return cand
	return _island_center + Vector2(_rng.randf_range(-240.0, 240.0), _rng.randf_range(-130.0, 130.0))


# =============================================================================
# AUDIO SÉCURISÉ EN MODE HEADLESS
# =============================================================================

func _play_ogg_theme(res_path: String, volume_db: float) -> AudioStreamPlayer:
	if DisplayServer.get_name() == "headless":
		return null
	if not ResourceLoader.exists(res_path):
		return null
	var res: Resource = ResourceLoader.load(res_path)
	if not (res is AudioStream):
		return null

	var player := AudioStreamPlayer.new()
	player.stream = res as AudioStream
	player.bus = "Master"
	player.volume_db = volume_db
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(player)
	player.play()
	return player


func _cleanup_theme_player() -> void:
	if is_instance_valid(_theme_player):
		_theme_player.stop()
		_detach_and_free(_theme_player)
	_theme_player = null


func _play_sfx(kind: String, pitch_scale: float, volume_db: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var src: AudioStreamPlayer = _sfx_select if kind == "select" else _sfx_place
	if not is_instance_valid(src) or src.stream == null:
		src = _sfx_place if is_instance_valid(_sfx_place) and _sfx_place.stream != null else _sfx_select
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
	var ttl: float = clampf((est_len / maxf(player.pitch_scale, 0.25)) + 0.35, 0.5, 4.0)
	_active_sfx.append({"player": player, "ttl": ttl})


func _update_active_sfx(dt: float) -> void:
	var idx: int = _active_sfx.size() - 1
	while idx >= 0:
		var item: Dictionary = _active_sfx[idx]
		var ttl: float = float(item["ttl"]) - dt
		item["ttl"] = ttl
		var p: Variant = item["player"]
		if ttl <= 0.0 or not is_instance_valid(p):
			if is_instance_valid(p):
				(p as AudioStreamPlayer).stop()
				_detach_and_free(p as Node)
			_active_sfx.remove_at(idx)
		idx -= 1


func _cleanup_active_sfx() -> void:
	for item: Dictionary in _active_sfx:
		var p: Variant = item.get("player", null)
		if is_instance_valid(p):
			(p as AudioStreamPlayer).stop()
			_detach_and_free(p as Node)
	_active_sfx.clear()


# =============================================================================
# FIN DE SÉQUENCE (MER ROUGE, CROIX & AILES DE LUMIÈRE VISIBLES DERRIÈRE LA POPUP)
# =============================================================================

func _finish_sequence() -> void:
	if _is_finished:
		return
	_is_finished = true
	_is_playing = false
	_idle_alive = true

	if _crimson_mat != null:
		_crimson_mat.set_shader_parameter("crimson_amount", 1.0)
		_crimson_mat.set_shader_parameter("wave_radius", 2.0)
		_crimson_mat.set_shader_parameter("pulse_intensity", 0.60)

	for rec: Dictionary in _building_records:
		var bld_var: Variant = rec["building"]
		if is_instance_valid(bld_var) and bld_var is Node2D:
			(bld_var as Node2D).visible = false

	for ce: Dictionary in _cross_events:
		ce["erupted"] = true

	if is_instance_valid(_colossus_layer):
		_colossus_layer.colossus_visible = true
		_colossus_layer.world_hover_mode = true
		_colossus_layer.emerge_u = 1.0
		_colossus_layer.spread_u = 1.0
		_colossus_layer.wings_u = 1.0
		_colossus_layer.pentacle_u = 1.0

	_detach_and_free(_overlay_layer)
	_overlay_layer = null
	_overlay_ctrl = null

	_cleanup_active_sfx()
	_cleanup_theme_player()

	if is_instance_valid(_camera):
		_camera.position = _cam_wide_pos
		_camera.zoom = _cam_wide_zoom
		_camera.offset = Vector2.ZERO
	_unlock_camera()

	sequence_finished.emit()


# =============================================================================
# FONCTIONS D'EASING
# =============================================================================

static func _ease_out_cubic(t: float) -> float:
	var inv: float = 1.0 - clampf(t, 0.0, 1.0)
	return 1.0 - inv * inv * inv


static func _ease_in_out_cubic(t: float) -> float:
	var x: float = clampf(t, 0.0, 1.0)
	if x < 0.5:
		return 4.0 * x * x * x
	return 1.0 - pow(-2.0 * x + 2.0, 3.0) * 0.5


# =============================================================================
# DESSIN PARTAGÉ (PENTACLE, AILES DE LUMIÈRE & COLOSSE)
# =============================================================================

class _CrimsonArt:
	static func draw_ritual_pentacle(canvas: CanvasItem, center: Vector2, radius: float, rot: float, alpha: float) -> void:
		if radius <= 4.0 or alpha <= 0.01:
			return
		var outer_glow := Color(1.0, 0.14, 0.24, 0.30 * alpha)
		var mid_col := Color(1.0, 0.28, 0.30, 0.85 * alpha)
		var core_col := Color(1.0, 0.88, 0.58, 0.92 * alpha)

		canvas.draw_arc(center, radius, 0.0, TAU, 72, outer_glow, 12.0, true)
		canvas.draw_arc(center, radius, 0.0, TAU, 72, mid_col, 3.2, true)
		canvas.draw_arc(center, radius, 0.0, TAU, 72, core_col, 1.3, true)

		var inner_r: float = radius * 0.86
		canvas.draw_arc(center, inner_r, 0.0, TAU, 64, outer_glow, 8.0, true)
		canvas.draw_arc(center, inner_r, 0.0, TAU, 64, mid_col, 2.4, true)
		canvas.draw_arc(center, inner_r, 0.0, TAU, 64, core_col, 1.0, true)

		for i: int in range(20):
			var a: float = rot + TAU * float(i) / 20.0
			var p0: Vector2 = center + Vector2(cos(a), sin(a)) * inner_r
			var p1: Vector2 = center + Vector2(cos(a), sin(a)) * radius
			canvas.draw_line(p0, p1, Color(1.0, 0.55, 0.38, 0.65 * alpha), 1.6, true)

		var star_verts: Array[Vector2] = []
		for i: int in range(5):
			var a: float = rot - PI * 0.5 + TAU * float(i) / 5.0
			star_verts.append(center + Vector2(cos(a), sin(a)) * inner_r)
		var order: Array[int] = [0, 2, 4, 1, 3, 0]
		var star_poly := PackedVector2Array()
		for idx: int in order:
			star_poly.append(star_verts[idx])
		canvas.draw_polyline(star_poly, outer_glow, 11.0, true)
		canvas.draw_polyline(star_poly, mid_col, 3.2, true)
		canvas.draw_polyline(star_poly, core_col, 1.4, true)

		var hex := PackedVector2Array()
		for i: int in range(7):
			var a: float = -rot * 1.4 + TAU * float(i) / 6.0
			hex.append(center + Vector2(cos(a), sin(a)) * (radius * 0.34))
		canvas.draw_polyline(hex, Color(1.0, 0.65, 0.36, 0.58 * alpha), 1.8, true)

	static func draw_wings_of_light_cross(
		canvas: CanvasItem,
		center: Vector2,
		wing_span: float,
		upper_len: float,
		lower_len: float,
		ext: float,
		time_s: float,
		alpha: float
	) -> void:
		if ext <= 0.01 or alpha <= 0.01:
			return

		var pulse: float = 0.90 + 0.10 * sin(time_s * 6.5)
		var aura_col := Color(1.0, 0.12, 0.28, 0.28 * alpha * pulse)
		var rim_col := Color(1.0, 0.34, 0.24, 0.94 * alpha)
		var hot_col := Color(1.0, 0.92, 0.72, 0.96 * alpha)
		var dark_mem := Color(0.28, 0.06, 0.18, 0.56 * alpha)
		var vein_gold := Color(1.0, 0.78, 0.36, 0.92 * alpha * pulse)
		var vein_white := Color(1.0, 0.97, 0.88, 0.88 * alpha)

		var ws: float = wing_span * ext
		var ul: float = upper_len * ext
		var ll: float = lower_len * ext

		for side: float in [-1.0, 1.0]:
			var wing_pts := PackedVector2Array([
				center + Vector2(side * 0.01 * ws, 0.00 * ws),
				center + Vector2(side * 0.12 * ws, -0.025 * ws),
				center + Vector2(side * 0.25 * ws, -0.060 * ws),
				center + Vector2(side * 0.36 * ws, -0.095 * ws),
				center + Vector2(side * 0.48 * ws, -0.102 * ws),
				center + Vector2(side * 0.64 * ws, -0.118 * ws),
				center + Vector2(side * 0.82 * ws, -0.138 * ws),
				center + Vector2(side * 1.00 * ws, -0.168 * ws),
				center + Vector2(side * 0.84 * ws, -0.112 * ws),
				center + Vector2(side * 0.70 * ws, -0.088 * ws),
				center + Vector2(side * 0.56 * ws, -0.048 * ws),
				center + Vector2(side * 0.45 * ws, -0.028 * ws),
				center + Vector2(side * 0.35 * ws, 0.005 * ws),
				center + Vector2(side * 0.24 * ws, 0.020 * ws),
				center + Vector2(side * 0.11 * ws, 0.032 * ws),
				center + Vector2(side * 0.01 * ws, 0.012 * ws)
			])
			var closed_wing := wing_pts + PackedVector2Array([wing_pts[0]])

			canvas.draw_colored_polygon(wing_pts, dark_mem)
			canvas.draw_polyline(closed_wing, aura_col, maxf(ws * 0.045, 10.0), true)
			canvas.draw_polyline(closed_wing, rim_col, maxf(ws * 0.014, 3.4), true)
			canvas.draw_polyline(closed_wing, hot_col, maxf(ws * 0.005, 1.4), true)

			var main_vein := PackedVector2Array([
				center + Vector2(side * 0.02 * ws, 0.005 * ws),
				center + Vector2(side * 0.16 * ws, -0.002 * ws),
				center + Vector2(side * 0.28 * ws, -0.028 * ws),
				center + Vector2(side * 0.46 * ws, -0.068 * ws),
				center + Vector2(side * 0.66 * ws, -0.104 * ws),
				center + Vector2(side * 0.86 * ws, -0.136 * ws),
				center + Vector2(side * 0.98 * ws, -0.162 * ws)
			])
			canvas.draw_polyline(main_vein, vein_gold, maxf(ws * 0.007, 2.0), true)
			canvas.draw_polyline(main_vein, vein_white, maxf(ws * 0.003, 1.0), true)

			var branches: Array[Array] = [
				[Vector2(0.10, 0.010), Vector2(0.20, 0.012), Vector2(0.29, -0.004)],
				[Vector2(0.18, -0.015), Vector2(0.27, -0.046), Vector2(0.35, -0.072)],
				[Vector2(0.45, -0.066), Vector2(0.54, -0.088), Vector2(0.62, -0.084)],
				[Vector2(0.50, -0.064), Vector2(0.58, -0.056), Vector2(0.68, -0.080)],
				[Vector2(0.66, -0.102), Vector2(0.76, -0.118), Vector2(0.84, -0.115)]
			]
			for br: Array in branches:
				var bpoly := PackedVector2Array()
				for pt_v: Variant in br:
					var p: Vector2 = pt_v as Vector2
					bpoly.append(center + Vector2(side * p.x * ws, p.y * ws))
				canvas.draw_polyline(bpoly, vein_gold, maxf(ws * 0.005, 1.5), true)

			var glyph_c := center + Vector2(side * 0.375 * ws, -0.048 * ws)
			var g_r: float = maxf(ws * 0.036, 6.0)
			var g_rot: float = -0.14 * side
			var c_ang: float = cos(g_rot)
			var s_ang: float = sin(g_rot)
			var gx := Vector2(c_ang, s_ang) * side
			var gy := Vector2(-s_ang, c_ang)

			canvas.draw_circle(glyph_c, g_r * 0.92, Color(0.16, 0.04, 0.14, 0.85 * alpha))
			canvas.draw_arc(glyph_c, g_r, 0.0, TAU, 28, rim_col, maxf(g_r * 0.22, 2.2), true)
			canvas.draw_arc(glyph_c, g_r, 0.0, TAU, 28, hot_col, maxf(g_r * 0.09, 1.1), true)
			canvas.draw_arc(glyph_c, g_r * 0.72, 0.0, TAU, 24, vein_gold, maxf(g_r * 0.09, 1.0), true)

			for t_side: float in [-1.0, 1.0]:
				var tri := PackedVector2Array([
					glyph_c + gx * (t_side * g_r * 1.18) - gy * (g_r * 0.62),
					glyph_c + gx * (t_side * g_r * 2.15),
					glyph_c + gx * (t_side * g_r * 1.18) + gy * (g_r * 0.62),
					glyph_c + gx * (t_side * g_r * 1.18) - gy * (g_r * 0.62)
				])
				canvas.draw_polyline(tri, rim_col, maxf(g_r * 0.18, 2.0), true)
				canvas.draw_polyline(tri, hot_col, maxf(g_r * 0.08, 1.0), true)

		var up_w: float = maxf(ul * 0.14, 10.0)
		var up_pts := PackedVector2Array([
			center + Vector2(0.0, -ul * 0.05),
			center + Vector2(-up_w * 0.85, -ul * 0.34),
			center + Vector2(-up_w * 0.42, -ul * 0.62),
			center + Vector2(0.0, -ul),
			center + Vector2(up_w * 0.42, -ul * 0.62),
			center + Vector2(up_w * 0.85, -ul * 0.34)
		])
		var closed_up := up_pts + PackedVector2Array([up_pts[0]])
		canvas.draw_colored_polygon(up_pts, dark_mem)
		canvas.draw_polyline(closed_up, aura_col, maxf(up_w * 0.75, 10.0), true)
		canvas.draw_polyline(closed_up, rim_col, maxf(up_w * 0.24, 3.2), true)
		canvas.draw_polyline(closed_up, hot_col, maxf(up_w * 0.09, 1.3), true)
		var up_vein := PackedVector2Array([
			center + Vector2(0.0, -ul * 0.08),
			center + Vector2(-up_w * 0.20, -ul * 0.36),
			center + Vector2(up_w * 0.18, -ul * 0.62),
			center + Vector2(0.0, -ul * 0.96)
		])
		canvas.draw_polyline(up_vein, vein_gold, maxf(up_w * 0.14, 1.8), true)
		canvas.draw_polyline(up_vein, vein_white, maxf(up_w * 0.06, 0.9), true)

		var lo_w: float = maxf(ll * 0.075, 10.0)
		var lo_pts := PackedVector2Array([
			center + Vector2(0.0, ll * 0.06),
			center + Vector2(-lo_w * 0.55, ll * 0.28),
			center + Vector2(-lo_w * 1.00, ll * 0.54),
			center + Vector2(-lo_w * 0.58, ll * 0.78),
			center + Vector2(0.0, ll),
			center + Vector2(lo_w * 0.58, ll * 0.78),
			center + Vector2(lo_w * 1.00, ll * 0.54),
			center + Vector2(lo_w * 0.55, ll * 0.28)
		])
		var closed_lo := lo_pts + PackedVector2Array([lo_pts[0]])
		canvas.draw_colored_polygon(lo_pts, dark_mem)
		canvas.draw_polyline(closed_lo, aura_col, maxf(lo_w * 0.78, 10.0), true)
		canvas.draw_polyline(closed_lo, rim_col, maxf(lo_w * 0.25, 3.2), true)
		canvas.draw_polyline(closed_lo, hot_col, maxf(lo_w * 0.10, 1.3), true)
		var lo_vein := PackedVector2Array([
			center + Vector2(0.0, ll * 0.09),
			center + Vector2(lo_w * 0.24, ll * 0.34),
			center + Vector2(-lo_w * 0.26, ll * 0.58),
			center + Vector2(lo_w * 0.18, ll * 0.78),
			center + Vector2(0.0, ll * 0.97)
		])
		canvas.draw_polyline(lo_vein, vein_gold, maxf(lo_w * 0.14, 1.8), true)
		canvas.draw_polyline(lo_vein, vein_white, maxf(lo_w * 0.06, 0.9), true)

		canvas.draw_circle(center, maxf(ws * 0.032, 8.0), Color(1.0, 0.35, 0.28, 0.45 * alpha * pulse))
		canvas.draw_circle(center, maxf(ws * 0.014, 4.0), Color(1.0, 0.96, 0.88, 0.85 * alpha))

	static func draw_colossus(
		canvas: CanvasItem,
		pos: Vector2,
		sc: float,
		spread_u: float,
		alpha: float,
		rim_intensity: float = 0.0
	) -> void:
		if sc <= 0.05 or alpha <= 0.01:
			return

		# Proportions authentiques 9 têtes (H = 200 u des pointes de pieds à la couronne, jambes ~54%)
		var outline := Color(0.07, 0.03, 0.13, alpha)
		var charcoal := Color(0.13, 0.11, 0.19, alpha)
		var charcoal_dk := Color(0.08, 0.06, 0.12, alpha)
		var charcoal_hi := Color(0.24, 0.20, 0.33, alpha)
		var purple := Color(0.35, 0.20, 0.59, alpha)
		var purple_dk := Color(0.19, 0.09, 0.37, alpha)
		var purple_hi := Color(0.53, 0.36, 0.80, alpha)
		var green := Color(0.30, 0.91, 0.26, alpha)
		var green_dk := Color(0.16, 0.60, 0.15, alpha)
		var green_hi := Color(0.74, 1.0, 0.66, alpha)
		var orange := Color(0.95, 0.58, 0.11, alpha)
		var orange_hi := Color(1.0, 0.80, 0.38, alpha)
		var white_c := Color(0.95, 0.96, 1.0, alpha)
		var eye_c := Color(1.0, 0.96, 0.62, alpha)
		var rim_col := Color(1.0, 0.36, 0.22, 0.82 * rim_intensity * alpha)
		var rim_hot := Color(1.0, 0.78, 0.48, 0.78 * rim_intensity * alpha)

		canvas.draw_set_transform(pos, 0.0, Vector2(sc, sc))

		# ---------------------------------------------------------
		# 1. HALO DE CONTRE-JOUR DERRIÈRE LA SILHOUETTE (Actes 2 & 3)
		# ---------------------------------------------------------
		if rim_intensity > 0.05:
			canvas.draw_circle(Vector2(0.0, -148.0), 40.0, Color(1.0, 0.22, 0.26, 0.22 * rim_intensity * alpha))
			canvas.draw_circle(Vector2(0.0, -186.0), 22.0, Color(1.0, 0.50, 0.28, 0.18 * rim_intensity * alpha))

		# ---------------------------------------------------------
		# 2. LONGUES JAMBES ATHLÉTIQUES (~54% HAUTEUR : y = -108 -> 0)
		# ---------------------------------------------------------
		for side: float in [-1.0, 1.0]:
			var lift_r: float = 4.5 if (side > 0.0 and spread_u > 0.35) else 0.0
			var hip_x: float = side * 8.4
			var knee_x: float = side * lerpf(13.2, 9.4, spread_u)
			var ankle_x: float = side * lerpf(10.5, 6.4, spread_u)
			var knee_y: float = -56.0 - lift_r
			var ankle_y: float = -12.0 - lift_r * 1.4
			var toe_y: float = 0.0 - lift_r * 1.5

			# Cuisse musculaire organique (courbe quadriceps externe + intérieur anthracite)
			var thigh := PackedVector2Array([
				Vector2(hip_x - side * 5.0, -106.0),
				Vector2(hip_x + side * 6.8, -102.0),
				Vector2(lerpf(hip_x, knee_x, 0.38) + side * 8.4, -86.0),
				Vector2(lerpf(hip_x, knee_x, 0.74) + side * 6.4, -69.0),
				Vector2(knee_x + side * 4.4, knee_y),
				Vector2(knee_x - side * 4.0, knee_y + 1.5),
				Vector2(lerpf(hip_x, knee_x, 0.65) - side * 4.6, -74.0),
				Vector2(lerpf(hip_x, knee_x, 0.28) - side * 5.8, -92.0)
			])
			canvas.draw_colored_polygon(thigh, charcoal)

			# Plaque d'armure pourpre galbée sur l'extérieur et l'avant de la cuisse
			var thigh_arm := PackedVector2Array([
				Vector2(hip_x - side * 1.0, -104.0),
				Vector2(hip_x + side * 6.9, -101.5),
				Vector2(lerpf(hip_x, knee_x, 0.38) + side * 8.5, -86.0),
				Vector2(lerpf(hip_x, knee_x, 0.74) + side * 6.5, -69.0),
				Vector2(knee_x + side * 4.5, knee_y - 2.0),
				Vector2(knee_x - side * 0.6, knee_y - 1.5),
				Vector2(lerpf(hip_x, knee_x, 0.55) + side * 0.2, -78.0)
			])
			canvas.draw_colored_polygon(thigh_arm, purple if side < 0.0 else purple_dk)
			if side < 0.0:
				var th_hi := PackedVector2Array([
					Vector2(hip_x + side * 3.0, -98.0),
					Vector2(lerpf(hip_x, knee_x, 0.38) + side * 6.2, -85.0),
					Vector2(knee_x + side * 2.6, knee_y - 4.0)
				])
				canvas.draw_polyline(th_hi, purple_hi, 1.8, true)
			# Liseré fin vert néon au haut de la cuisse
			canvas.draw_line(Vector2(hip_x + side * 0.2, -96.0), Vector2(hip_x + side * 6.8, -93.0), green, 1.5, true)
			canvas.draw_polyline(thigh + PackedVector2Array([thigh[0]]), outline, 1.2, true)
			if rim_intensity > 0.05:
				var th_rim := PackedVector2Array([
					Vector2(hip_x + side * 6.8, -102.0),
					Vector2(lerpf(hip_x, knee_x, 0.38) + side * 8.4, -86.0),
					Vector2(knee_x + side * 4.4, knee_y)
				])
				canvas.draw_polyline(th_rim, rim_col, 2.0, true)

			# Mollet & tibia athlétique galbé fuselé vers la cheville fine
			var calf := PackedVector2Array([
				Vector2(knee_x - side * 3.8, knee_y + 1.0),
				Vector2(knee_x + side * 4.5, knee_y + 1.0),
				Vector2(lerpf(knee_x, ankle_x, 0.30) + side * 6.2, lerpf(knee_y, ankle_y, 0.30)),
				Vector2(lerpf(knee_x, ankle_x, 0.66) + side * 4.4, lerpf(knee_y, ankle_y, 0.66)),
				Vector2(ankle_x + side * 2.6, ankle_y),
				Vector2(ankle_x - side * 2.5, ankle_y),
				Vector2(lerpf(knee_x, ankle_x, 0.65) - side * 3.4, lerpf(knee_y, ankle_y, 0.65)),
				Vector2(lerpf(knee_x, ankle_x, 0.28) - side * 4.2, lerpf(knee_y, ankle_y, 0.28))
			])
			canvas.draw_colored_polygon(calf, purple if side < 0.0 else purple_dk)
			var calf_sh := PackedVector2Array([
				Vector2(knee_x + side * 0.4, knee_y + 2.0),
				Vector2(knee_x + side * 4.5, knee_y + 1.0),
				Vector2(lerpf(knee_x, ankle_x, 0.30) + side * 6.2, lerpf(knee_y, ankle_y, 0.30)),
				Vector2(ankle_x + side * 2.6, ankle_y),
				Vector2(ankle_x + side * 0.2, ankle_y)
			])
			canvas.draw_colored_polygon(calf_sh, purple_dk if side < 0.0 else charcoal_dk)
			# Fine arête tibiale vert néon
			canvas.draw_line(
				Vector2(lerpf(knee_x, ankle_x, 0.22) - side * 1.4, lerpf(knee_y, ankle_y, 0.22)),
				Vector2(lerpf(knee_x, ankle_x, 0.82) - side * 1.1, lerpf(knee_y, ankle_y, 0.82)),
				green, 1.3, true
			)
			canvas.draw_polyline(calf + PackedVector2Array([calf[0]]), outline, 1.2, true)
			if rim_intensity > 0.05:
				var cf_rim := PackedVector2Array([
					Vector2(lerpf(knee_x, ankle_x, 0.30) + side * 6.2, lerpf(knee_y, ankle_y, 0.30)),
					Vector2(ankle_x + side * 2.6, ankle_y)
				])
				canvas.draw_polyline(cf_rim, rim_col, 1.8, true)

			# Genouillère chevron pointue saillante (lame pourpre + fin chevron vert néon!)
			var knee_blade := PackedVector2Array([
				Vector2(knee_x, knee_y - 9.5),
				Vector2(knee_x + side * 4.4, knee_y - 1.5),
				Vector2(knee_x + side * 2.6, knee_y + 6.5),
				Vector2(knee_x, knee_y + 9.2),
				Vector2(knee_x - side * 2.6, knee_y + 6.5),
				Vector2(knee_x - side * 4.0, knee_y - 1.5)
			])
			canvas.draw_colored_polygon(knee_blade, purple)
			var kb_sh := PackedVector2Array([
				Vector2(knee_x, knee_y - 9.5),
				Vector2(knee_x + side * 4.4, knee_y - 1.5),
				Vector2(knee_x + side * 2.6, knee_y + 6.5),
				Vector2(knee_x, knee_y + 9.2)
			])
			canvas.draw_colored_polygon(kb_sh, purple_dk)
			canvas.draw_polyline(PackedVector2Array([
				Vector2(knee_x - side * 2.4, knee_y - 1.0),
				Vector2(knee_x, knee_y - 6.2),
				Vector2(knee_x + side * 2.4, knee_y - 1.0)
			]), green, 1.6, true)
			canvas.draw_polyline(knee_blade + PackedVector2Array([knee_blade[0]]), outline, 1.2, true)

			# Pied sabaton effilé & cambré pointant vers le bas (lévitation!)
			var foot := PackedVector2Array([
				Vector2(ankle_x - side * 2.6, ankle_y - 1.0),
				Vector2(ankle_x + side * 2.8, ankle_y - 1.0),
				Vector2(ankle_x + side * 4.0, ankle_y + 5.5),
				Vector2(ankle_x + side * 1.4, toe_y),
				Vector2(ankle_x - side * 1.4, toe_y - 1.2),
				Vector2(ankle_x - side * 3.0, ankle_y + 5.2)
			])
			canvas.draw_colored_polygon(foot, charcoal)
			var foot_arch := PackedVector2Array([
				Vector2(ankle_x - side * 2.0, ankle_y - 0.5),
				Vector2(ankle_x + side * 2.4, ankle_y - 0.5),
				Vector2(ankle_x + side * 3.2, ankle_y + 5.5),
				Vector2(ankle_x + side * 0.4, toe_y - 2.5),
				Vector2(ankle_x - side * 2.0, ankle_y + 4.8)
			])
			canvas.draw_colored_polygon(foot_arch, purple)
			canvas.draw_line(Vector2(ankle_x - side * 1.8, ankle_y + 4.2), Vector2(ankle_x + side * 2.6, ankle_y + 4.8), white_c, 1.2, true)
			canvas.draw_line(Vector2(ankle_x - side * 1.5, ankle_y + 6.0), Vector2(ankle_x + side * 2.2, ankle_y + 6.4), green, 1.1, true)
			canvas.draw_polyline(foot + PackedVector2Array([foot[0]]), outline, 1.1, true)

		# ---------------------------------------------------------
		# 3. BASSIN SCULPTÉ & TAILLE DE GUÊPE BIOMÉCANIQUE ARCHÉE
		# ---------------------------------------------------------
		var pelvis := PackedVector2Array([
			Vector2(-13.8, -112.0),
			Vector2(13.8, -112.0),
			Vector2(15.2, -104.5),
			Vector2(8.8, -99.5),
			Vector2(0.0, -94.0),
			Vector2(-8.8, -99.5),
			Vector2(-15.2, -104.5)
		])
		canvas.draw_colored_polygon(pelvis, purple)
		var pelv_sh := PackedVector2Array([
			Vector2(1.0, -112.0),
			Vector2(13.8, -112.0),
			Vector2(15.2, -104.5),
			Vector2(8.8, -99.5),
			Vector2(0.0, -94.0)
		])
		canvas.draw_colored_polygon(pelv_sh, purple_dk)
		# Fin chevron vert néon discret sur le bassin
		canvas.draw_polyline(PackedVector2Array([
			Vector2(-6.5, -106.0), Vector2(0.0, -99.5), Vector2(6.5, -106.0)
		]), green, 1.5, true)
		canvas.draw_polyline(pelvis + PackedVector2Array([pelvis[0]]), outline, 1.3, true)

		# 4 plaques abdominales biomécaniques courbées en arche (taille ultra-fine!)
		var ab_ys: Array[float] = [-113.5, -119.5, -125.5, -132.0]
		var ab_ws: Array[float] = [9.2, 7.6, 8.6, 11.2]
		for si: int in range(4):
			var sy: float = ab_ys[si]
			var sw: float = ab_ws[si]
			var arch: float = 2.6
			var plate := PackedVector2Array([
				Vector2(-sw, sy - 2.6),
				Vector2(-sw * 0.45, sy - 2.6 - arch * 0.6),
				Vector2(0.0, sy - 2.6 - arch),
				Vector2(sw * 0.45, sy - 2.6 - arch * 0.6),
				Vector2(sw, sy - 2.6),
				Vector2(sw * 0.90, sy + 2.8),
				Vector2(0.0, sy + 2.8 - arch * 0.6),
				Vector2(-sw * 0.90, sy + 2.8)
			])
			canvas.draw_colored_polygon(plate, charcoal if (si % 2 == 0) else charcoal_hi)
			canvas.draw_polyline(PackedVector2Array([
				Vector2(-sw * 0.85, sy - 1.6),
				Vector2(0.0, sy - 1.6 - arch * 0.85),
				Vector2(sw * 0.85, sy - 1.6)
			]), purple_hi if (si % 2 == 0) else purple, 1.2, true)
			canvas.draw_polyline(plate + PackedVector2Array([plate[0]]), outline, 1.1, true)

		# ---------------------------------------------------------
		# 4. TORSE COMPACT SCULPTÉ EN V, PECTORAUX VERTS & NOYAU ENCASTRÉ
		# ---------------------------------------------------------
		var torso := PackedVector2Array([
			Vector2(-24.5, -162.5),
			Vector2(-12.0, -168.5),
			Vector2(12.0, -168.5),
			Vector2(24.5, -162.5),
			Vector2(20.5, -147.0),
			Vector2(12.5, -136.0),
			Vector2(0.0, -133.0),
			Vector2(-12.5, -136.0),
			Vector2(-20.5, -147.0)
		])
		canvas.draw_colored_polygon(torso, purple)
		var torso_sh := PackedVector2Array([
			Vector2(1.5, -168.5),
			Vector2(12.0, -168.5),
			Vector2(24.5, -162.5),
			Vector2(20.5, -147.0),
			Vector2(12.5, -136.0),
			Vector2(0.0, -133.0)
		])
		canvas.draw_colored_polygon(torso_sh, purple_dk)
		var torso_hi := PackedVector2Array([
			Vector2(-22.0, -161.0),
			Vector2(-11.0, -167.0),
			Vector2(-6.5, -160.0),
			Vector2(-17.5, -155.0)
		])
		canvas.draw_colored_polygon(torso_hi, purple_hi)

		# Deux plaques pectorales courbes en V vert néon (avec biseau vert sombre)
		for side: float in [-1.0, 1.0]:
			var pec := PackedVector2Array([
				Vector2(side * 3.8, -148.0),
				Vector2(side * 16.5, -161.5),
				Vector2(side * 20.6, -156.5),
				Vector2(side * 15.2, -145.5),
				Vector2(side * 4.5, -140.5)
			])
			canvas.draw_colored_polygon(pec, green)
			var pec_dk := PackedVector2Array([
				Vector2(side * 4.5, -140.5),
				Vector2(side * 15.2, -145.5),
				Vector2(side * 19.2, -153.0),
				Vector2(side * 14.0, -148.5),
				Vector2(side * 4.2, -143.5)
			])
			canvas.draw_colored_polygon(pec_dk, green_dk)
			canvas.draw_line(Vector2(side * 5.2, -148.5), Vector2(side * 16.5, -160.0), green_hi, 1.3, true)
			canvas.draw_polyline(pec + PackedVector2Array([pec[0]]), outline, 1.1, true)
			# Petites languettes claviculaires ambre-orange
			var clav := PackedVector2Array([
				Vector2(side * 7.5, -166.5),
				Vector2(side * 13.5, -164.5),
				Vector2(side * 12.0, -161.2),
				Vector2(side * 6.8, -163.0)
			])
			canvas.draw_colored_polygon(clav, orange)
			canvas.draw_polyline(clav + PackedVector2Array([clav[0]]), outline, 1.0, true)

		# Noyau cramoisi encastré dans un anneau métallique sombre au sternum
		var core_c := Vector2(0.0, -148.0)
		canvas.draw_circle(core_c, 5.2, charcoal_dk)
		canvas.draw_circle(core_c, 3.8, Color(0.82, 0.08, 0.20, alpha))
		canvas.draw_circle(core_c + Vector2(-1.1, -1.2), 1.4, Color(1.0, 0.58, 0.62, alpha))
		canvas.draw_arc(core_c, 5.2, 0.0, TAU, 18, outline, 1.1, true)
		canvas.draw_polyline(torso + PackedVector2Array([torso[0]]), outline, 1.4, true)

		# ---------------------------------------------------------
		# 5. BRAS MUSCULAIRES FUSELÉS & MAINS ANATOMIQUES EXPRESSIVES
		# ---------------------------------------------------------
		for side: float in [-1.0, 1.0]:
			var sh_c := Vector2(side * 25.0, -158.0)
			var upper_ang: float = lerpf(1.10, 0.08, spread_u)
			var fore_ang: float = lerpf(0.80, -0.05, spread_u)
			var u_dir := Vector2(side * cos(upper_ang), sin(upper_ang))
			var u_perp := Vector2(-u_dir.y, u_dir.x) * side
			var elbow_p: Vector2 = sh_c + u_dir * 30.0

			# Biceps musculaire courbe anthracite + anneau d'armure pourpre
			var u_arm := PackedVector2Array([
				sh_c - u_perp * 5.0,
				sh_c + u_dir * 10.0 - u_perp * 5.8,
				sh_c + u_dir * 22.0 - u_perp * 4.4,
				elbow_p - u_perp * 3.4,
				elbow_p + u_perp * 3.4,
				sh_c + u_dir * 20.0 + u_perp * 4.2,
				sh_c + u_dir * 9.0 + u_perp * 4.8,
				sh_c + u_perp * 4.4
			])
			canvas.draw_colored_polygon(u_arm, charcoal)
			var bicep_band := PackedVector2Array([
				sh_c + u_dir * 9.0 - u_perp * 5.6,
				sh_c + u_dir * 19.5 - u_perp * 4.8,
				sh_c + u_dir * 19.5 + u_perp * 3.8,
				sh_c + u_dir * 9.0 + u_perp * 4.5
			])
			canvas.draw_colored_polygon(bicep_band, purple if side < 0.0 else purple_dk)
			canvas.draw_line(sh_c + u_dir * 17.5 - u_perp * 4.7, sh_c + u_dir * 17.5 + u_perp * 3.6, green, 1.4, true)
			canvas.draw_polyline(u_arm + PackedVector2Array([u_arm[0]]), outline, 1.2, true)

			# Avant-bras gantelet fuselé (évasé près du coude avec aileron + fine manchette verte!)
			var f_dir := Vector2(side * cos(fore_ang), sin(fore_ang))
			var f_perp := Vector2(-f_dir.y, f_dir.x) * side
			var wrist_p: Vector2 = elbow_p + f_dir * 32.0
			var fore := PackedVector2Array([
				elbow_p - f_dir * 3.0 - f_perp * 4.4,
				elbow_p + f_dir * 7.5 - f_perp * 5.6,
				elbow_p + f_dir * 18.0 - f_perp * 4.0,
				wrist_p - f_perp * 2.4,
				wrist_p + f_perp * 2.4,
				elbow_p + f_dir * 14.0 + f_perp * 3.8,
				elbow_p + f_perp * 3.6
			])
			canvas.draw_colored_polygon(fore, purple if side < 0.0 else purple_dk)
			var fore_sh := PackedVector2Array([
				elbow_p + f_perp * 0.4,
				wrist_p + f_perp * 0.2,
				wrist_p + f_perp * 2.4,
				elbow_p + f_dir * 14.0 + f_perp * 3.8,
				elbow_p + f_perp * 3.6
			])
			canvas.draw_colored_polygon(fore_sh, purple_dk if side < 0.0 else charcoal_dk)
			# Fine manchette vert néon près du poignet
			var cuff := PackedVector2Array([
				wrist_p - f_dir * 7.0 - f_perp * 3.1,
				wrist_p - f_dir * 2.2 - f_perp * 2.6,
				wrist_p - f_dir * 2.2 + f_perp * 2.6,
				wrist_p - f_dir * 7.0 + f_perp * 2.9
			])
			canvas.draw_colored_polygon(cuff, green)
			canvas.draw_polyline(fore + PackedVector2Array([fore[0]]), outline, 1.2, true)
			if rim_intensity > 0.05:
				canvas.draw_line(elbow_p + f_dir * 7.5 - f_perp * 5.6, wrist_p - f_perp * 2.4, rim_hot, 1.8, true)

			# Main anatomique ouverte (paume sculptée + pouce écarté + 4 doigts effilés courbes!)
			var palm := PackedVector2Array([
				wrist_p - f_perp * 2.3,
				wrist_p + f_dir * 5.2 - f_perp * 3.6,
				wrist_p + f_dir * 7.6 - f_perp * 1.2,
				wrist_p + f_dir * 7.4 + f_perp * 2.8,
				wrist_p + f_dir * 3.5 + f_perp * 3.0,
				wrist_p + f_perp * 2.2
			])
			canvas.draw_colored_polygon(palm, charcoal)
			canvas.draw_polyline(palm + PackedVector2Array([palm[0]]), outline, 1.0, true)

			# Pouce anatomique orienté vers le haut/intérieur
			var th_ang: float = fore_ang - 0.72
			var th_dir := Vector2(side * cos(th_ang), sin(th_ang))
			var th_p0: Vector2 = wrist_p + f_dir * 2.8 - f_perp * 2.8
			var th_p1: Vector2 = th_p0 + th_dir * 5.8
			canvas.draw_line(th_p0, th_p1, charcoal, 2.2, true)
			canvas.draw_line(th_p0, th_p1, purple_hi if rim_intensity < 0.1 else rim_hot, 0.8, true)

			# 4 doigts gracieux légèrement courbés et effilés
			var f_offsets: Array[float] = [-2.4, -0.7, 1.0, 2.5]
			var f_angles: Array[float] = [-0.24, -0.06, 0.10, 0.28]
			var f_lens: Array[float] = [8.2, 9.8, 9.0, 6.8]
			for fi: int in range(4):
				var fb: Vector2 = wrist_p + f_dir * 6.8 + f_perp * f_offsets[fi]
				var fa1: float = fore_ang + f_angles[fi]
				var fa2: float = fa1 + 0.14
				var d1 := Vector2(side * cos(fa1), sin(fa1))
				var d2 := Vector2(side * cos(fa2), sin(fa2))
				var fmid: Vector2 = fb + d1 * (f_lens[fi] * 0.54)
				var ftip: Vector2 = fmid + d2 * (f_lens[fi] * 0.46)
				canvas.draw_line(fb, fmid, charcoal, 1.9, true)
				canvas.draw_line(fmid, ftip, charcoal, 1.2, true)
				if rim_intensity > 0.05:
					canvas.draw_line(fb, ftip, rim_hot, 0.7, true)

			# Épaulière bombée pourpre recouvrant la jointure d'épaule!
			var pauldron := PackedVector2Array([
				sh_c + Vector2(-side * 6.5, -5.5),
				sh_c + Vector2(side * 2.5, -7.2),
				sh_c + Vector2(side * 8.2, -1.5),
				sh_c + Vector2(side * 6.8, 5.2),
				sh_c + Vector2(-side * 3.5, 4.0)
			])
			canvas.draw_colored_polygon(pauldron, purple if side < 0.0 else purple_dk)
			canvas.draw_polyline(pauldron + PackedVector2Array([pauldron[0]]), outline, 1.2, true)

		# ---------------------------------------------------------
		# 6. PYLÔNES NOIR/POURPRE/VERT NÉON & ÉPAULES VOÛTÉES (FIDÈLES À LA RÉFÉRENCE!)
		# ---------------------------------------------------------
		var steel_hi := Color(0.42, 0.40, 0.56, alpha)
		var steel_dk := Color(0.24, 0.22, 0.36, alpha)
		var pod_crimson := Color(0.38, 0.08, 0.12, alpha)

		# Trapèzes voûtés pourpres remontant des épaules derrière les joues (ZÉRO cou en bâton!)
		var trapezius := PackedVector2Array([
			Vector2(-24.0, -162.5),
			Vector2(-15.5, -173.5),
			Vector2(-8.0, -183.0),
			Vector2(8.0, -183.0),
			Vector2(15.5, -173.5),
			Vector2(24.0, -162.5),
			Vector2(14.0, -160.5),
			Vector2(-14.0, -160.5)
		])
		canvas.draw_colored_polygon(trapezius, purple)
		var trap_sh := PackedVector2Array([
			Vector2(0.0, -183.0),
			Vector2(8.0, -183.0),
			Vector2(15.5, -173.5),
			Vector2(24.0, -162.5),
			Vector2(14.0, -160.5),
			Vector2(0.0, -160.5)
		])
		canvas.draw_colored_polygon(trap_sh, purple_dk)
		canvas.draw_polyline(trapezius + PackedVector2Array([trapezius[0]]), outline, 1.3, true)

		# Deux grandes plaques claviculaires AMBRE-ORANGE inclinées juste sous la mâchoire!
		for side: float in [-1.0, 1.0]:
			var collar_orange := PackedVector2Array([
				Vector2(side * 3.8, -163.0),
				Vector2(side * 16.5, -168.5),
				Vector2(side * 19.5, -164.5),
				Vector2(side * 15.2, -160.5),
				Vector2(side * 4.8, -158.0)
			])
			canvas.draw_colored_polygon(collar_orange, orange)
			canvas.draw_line(Vector2(side * 5.2, -162.2), Vector2(side * 16.2, -166.8), orange_hi, 1.3, true)
			canvas.draw_polyline(collar_orange + PackedVector2Array([collar_orange[0]]), outline, 1.1, true)

		# Pylônes d'épaules élancés (noir + pourpre + lame supérieure VERT NÉON + pod bordeaux!)
		for side: float in [-1.0, 1.0]:
			var pylon := PackedVector2Array([
				Vector2(side * 20.5, -162.0),
				Vector2(side * 30.0, -163.5),
				Vector2(side * 36.8, -216.5),
				Vector2(side * 31.8, -221.0),
				Vector2(side * 27.2, -216.0),
				Vector2(side * 22.0, -174.0)
			])
			canvas.draw_colored_polygon(pylon, charcoal_dk)

			# Flanc interne pourpre sculpté du pylône
			var py_purple := PackedVector2Array([
				Vector2(side * 20.5, -162.0),
				Vector2(side * 25.6, -162.8),
				Vector2(side * 29.8, -210.0),
				Vector2(side * 27.2, -216.0),
				Vector2(side * 22.0, -174.0)
			])
			canvas.draw_colored_polygon(py_purple, purple if side < 0.0 else purple_dk)

			# Panneau de lame supérieur externe VERT NÉON vif (identique à la référence!)
			var py_green := PackedVector2Array([
				Vector2(side * 31.4, -220.4),
				Vector2(side * 36.4, -216.2),
				Vector2(side * 33.4, -187.5),
				Vector2(side * 29.5, -192.0)
			])
			canvas.draw_colored_polygon(py_green, green)
			canvas.draw_line(Vector2(side * 33.8, -218.0), Vector2(side * 31.6, -191.0), green_hi, 1.1, true)

			# Pod latéral bordeaux + bande courbée vert néon à la base externe du pylône
			var pod := PackedVector2Array([
				Vector2(side * 28.0, -176.0),
				Vector2(side * 32.8, -173.5),
				Vector2(side * 31.8, -161.5),
				Vector2(side * 27.2, -162.0)
			])
			canvas.draw_colored_polygon(pod, pod_crimson)
			canvas.draw_polyline(PackedVector2Array([
				Vector2(side * 26.8, -161.5),
				Vector2(side * 27.8, -173.0),
				Vector2(side * 31.2, -180.0)
			]), green, 2.2, true)

			canvas.draw_polyline(pylon + PackedVector2Array([pylon[0]]), outline, 1.3, true)
			if rim_intensity > 0.05:
				var rim_edge := PackedVector2Array([
					Vector2(side * 30.0, -163.5),
					Vector2(side * 36.8, -216.5),
					Vector2(side * 31.8, -221.0),
					Vector2(side * 27.2, -216.0)
				])
				canvas.draw_polyline(rim_edge, rim_col, 2.4, true)
				canvas.draw_polyline(rim_edge, rim_hot, 1.0, true)

		# ---------------------------------------------------------
		# 7. TÊTE EMBOÎTÉE PRÉDATRICE (FIDÈLE 1-À-1 À LA RÉFÉRENCE!)
		# ---------------------------------------------------------
		# Positionnée BASSE et voûtée dans les trapèzes, sans cou allongé!
		var hc := Vector2(0.0, -177.5)

		# A) Petites ailettes inférieures de joues VERT NÉON (pointant vers l'extérieur/bas, ZÉRO oreilles de chauve-souris!)
		for side: float in [-1.0, 1.0]:
			var cheek_fin := PackedVector2Array([
				hc + Vector2(side * 6.5, 2.8),
				hc + Vector2(side * 12.6, 2.2),
				hc + Vector2(side * 11.4, 5.4),
				hc + Vector2(side * 6.8, 5.2)
			])
			canvas.draw_colored_polygon(cheek_fin, green)
			canvas.draw_polyline(cheek_fin + PackedVector2Array([cheek_fin[0]]), outline, 1.1, true)

		# B) Mâchoire / museau effilé ACIER-VIOLET sous les yeux + fine bande verte sous le menton
		var jaw := PackedVector2Array([
			hc + Vector2(-5.4, 0.5),
			hc + Vector2(5.4, 0.5),
			hc + Vector2(4.4, 6.8),
			hc + Vector2(1.8, 12.0),
			hc + Vector2(0.0, 13.6),
			hc + Vector2(-1.8, 12.0),
			hc + Vector2(-4.4, 6.8)
		])
		canvas.draw_colored_polygon(jaw, steel_hi)
		var jaw_sh := PackedVector2Array([
			hc + Vector2(0.2, 0.5),
			hc + Vector2(5.4, 0.5),
			hc + Vector2(4.4, 6.8),
			hc + Vector2(1.8, 12.0),
			hc + Vector2(0.0, 13.6)
		])
		canvas.draw_colored_polygon(jaw_sh, steel_dk)
		# Couture sombre de mandibule + petit accent vertical vert néon au creux de la gorge
		canvas.draw_polyline(PackedVector2Array([
			hc + Vector2(-3.8, 5.4), hc + Vector2(0.0, 6.4), hc + Vector2(3.8, 5.4)
		]), outline, 1.0, true)
		canvas.draw_polyline(jaw + PackedVector2Array([jaw[0]]), outline, 1.2, true)
		var throat_gem := PackedVector2Array([
			hc + Vector2(-1.5, 13.4),
			hc + Vector2(1.5, 13.4),
			hc + Vector2(1.1, 18.8),
			hc + Vector2(0.0, 20.2),
			hc + Vector2(-1.1, 18.8)
		])
		canvas.draw_colored_polygon(throat_gem, green)
		canvas.draw_polyline(throat_gem + PackedVector2Array([throat_gem[0]]), outline, 1.0, true)

		# C) Cavité sombre profonde de la visière oculaire (sous le front)
		var visor := PackedVector2Array([
			hc + Vector2(-8.6, -2.5),
			hc + Vector2(0.0, 1.5),
			hc + Vector2(8.6, -2.5),
			hc + Vector2(6.8, 3.8),
			hc + Vector2(0.0, 5.4),
			hc + Vector2(-6.8, 3.8)
		])
		canvas.draw_colored_polygon(visor, Color(0.08, 0.04, 0.14, alpha))

		# D) Calotte de casque POURPRE bombée & facettée + joues blindées inclinées vers le bas!
		var crown := PackedVector2Array([
			hc + Vector2(0.0, -21.5),
			hc + Vector2(4.4, -17.6),
			hc + Vector2(7.0, -11.2),
			hc + Vector2(10.8, -5.2),
			hc + Vector2(12.2, 2.2),
			hc + Vector2(9.4, 3.6),
			hc + Vector2(6.2, -1.8),
			hc + Vector2(0.0, 2.2),
			hc + Vector2(-6.2, -1.8),
			hc + Vector2(-9.4, 3.6),
			hc + Vector2(-12.2, 2.2),
			hc + Vector2(-10.8, -5.2),
			hc + Vector2(-7.0, -11.2),
			hc + Vector2(-4.4, -17.6)
		])
		canvas.draw_colored_polygon(crown, purple)
		# Cel-shading ombré côté droit de la calotte
		var crown_sh := PackedVector2Array([
			hc + Vector2(0.0, -21.5),
			hc + Vector2(4.4, -17.6),
			hc + Vector2(7.0, -11.2),
			hc + Vector2(10.8, -5.2),
			hc + Vector2(12.2, 2.2),
			hc + Vector2(9.4, 3.6),
			hc + Vector2(6.2, -1.8),
			hc + Vector2(0.0, 2.2)
		])
		canvas.draw_colored_polygon(crown_sh, purple_dk)
		# Reflet violet clair sur le dôme gauche
		var crown_hi := PackedVector2Array([
			hc + Vector2(-1.2, -19.5),
			hc + Vector2(-4.0, -16.5),
			hc + Vector2(-6.2, -10.8),
			hc + Vector2(-9.2, -5.0),
			hc + Vector2(-5.4, -5.8),
			hc + Vector2(-3.2, -11.8)
		])
		canvas.draw_colored_polygon(crown_hi, purple_hi)
		canvas.draw_polyline(crown + PackedVector2Array([crown[0]]), outline, 1.3, true)
		if rim_intensity > 0.05:
			canvas.draw_polyline(crown + PackedVector2Array([crown[0]]), rim_hot, 1.1, true)

		# E) Arête frontale centrale acier-pourpre + COURTE corne fine sombre (ZÉRO cure-dent vert géant!)
		var crest := PackedVector2Array([
			hc + Vector2(0.0, -28.5),
			hc + Vector2(1.0, -21.0),
			hc + Vector2(1.8, -12.0),
			hc + Vector2(1.4, 1.8),
			hc + Vector2(0.0, 3.2),
			hc + Vector2(-1.4, 1.8),
			hc + Vector2(-1.8, -12.0),
			hc + Vector2(-1.0, -21.0)
		])
		canvas.draw_colored_polygon(crest, steel_hi)
		canvas.draw_line(hc + Vector2(0.4, -27.5), hc + Vector2(0.6, 1.8), purple_dk, 1.0, true)
		canvas.draw_polyline(crest + PackedVector2Array([crest[0]]), outline, 1.0, true)

		# F) YEUX TRIANGULAIRES JAUNE-BLANC INTENSES & FURIEUX DANS LA VISIÈRE SOMBRE!
		for side: float in [-1.0, 1.0]:
			var ec := hc + Vector2(side * 3.8, 1.4)
			canvas.draw_circle(ec, 1.9, Color(1.0, 0.94, 0.45, 0.28 * alpha))
			var slit := PackedVector2Array([
				hc + Vector2(side * 6.0, -0.4),
				hc + Vector2(side * 1.5, 2.3),
				hc + Vector2(side * 4.8, 3.0)
			])
			canvas.draw_colored_polygon(slit, eye_c)
			canvas.draw_line(hc + Vector2(side * 5.4, 0.2), hc + Vector2(side * 2.0, 2.3), white_c, 0.9, true)

		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# =============================================================================
# COUCHE 1 : OCTOGONES ORANGE LUMINEUX & ÉCLAIRS AU SOL
# =============================================================================

class _CrimsonGroundLayer extends Node2D:
	var crimson_progress: float = 0.0
	var use_fallback_tint: bool = false

	var _island_poly: PackedVector2Array = PackedVector2Array()
	var _oct_rings: Array[Dictionary] = []
	var _bolts: Array[Dictionary] = []

	func setup(island_poly: PackedVector2Array) -> void:
		_island_poly = island_poly

	func spawn_octagon_ring(pos: Vector2, max_r: float, dur: float) -> void:
		_oct_rings.append({"pos": pos, "max_r": max_r, "dur": maxf(dur, 0.1), "age": 0.0})

	func spawn_lightning_bolt(pos: Vector2, dur: float) -> void:
		var pts := PackedVector2Array()
		var cur := pos + Vector2(0.0, -320.0)
		pts.append(cur)
		for i: int in range(8):
			var frac: float = float(i + 1) / 8.0
			cur = Vector2(pos.x + randf_range(-28.0, 28.0) * (1.0 - frac), lerpf(pos.y - 320.0, pos.y, frac))
			pts.append(cur)
		_bolts.append({"pts": pts, "dur": maxf(dur, 0.1), "age": 0.0})

	func step(dt: float, _elapsed: float) -> void:
		for i: int in range(_oct_rings.size() - 1, -1, -1):
			var r: Dictionary = _oct_rings[i]
			r["age"] = float(r["age"]) + dt
			if float(r["age"]) >= float(r["dur"]):
				_oct_rings.remove_at(i)
		for i: int in range(_bolts.size() - 1, -1, -1):
			var b: Dictionary = _bolts[i]
			b["age"] = float(b["age"]) + dt
			if float(b["age"]) >= float(b["dur"]):
				_bolts.remove_at(i)
		queue_redraw()

	func _draw() -> void:
		if use_fallback_tint and crimson_progress > 0.01 and _island_poly.size() >= 3:
			draw_colored_polygon(_island_poly, Color(0.45, 0.12, 0.16, 0.45 * crimson_progress))

		# Anneaux octogonaux orange-or concentriques!
		for r: Dictionary in _oct_rings:
			var u: float = clampf(float(r["age"]) / float(r["dur"]), 0.0, 1.0)
			var rad: float = lerpf(24.0, float(r["max_r"]), 1.0 - pow(1.0 - u, 2.6))
			var alpha: float = (1.0 - u) * 0.92
			var center: Vector2 = r["pos"] as Vector2
			for k: int in range(2):
				var rr: float = rad * (1.0 if k == 0 else 0.78)
				var pts := PackedVector2Array()
				for s_i: int in range(9):
					var a: float = PI * 0.125 + TAU * float(s_i) / 8.0
					pts.append(center + Vector2(cos(a) * rr, sin(a) * rr * 0.62))
				draw_polyline(pts, Color(1.0, 0.42, 0.12, 0.34 * alpha), 14.0, true)
				draw_polyline(pts, Color(1.0, 0.64, 0.16, alpha), 4.2, true)
				draw_polyline(pts, Color(1.0, 0.95, 0.76, alpha), 1.6, true)

		# Éclairs cramoisis-violets
		for b: Dictionary in _bolts:
			var u: float = clampf(float(b["age"]) / float(b["dur"]), 0.0, 1.0)
			var alpha: float = 1.0 - u
			var pts: PackedVector2Array = b["pts"] as PackedVector2Array
			draw_polyline(pts, Color(0.95, 0.18, 0.42, 0.45 * alpha), 14.0, true)
			draw_polyline(pts, Color(1.0, 0.45, 0.62, 0.92 * alpha), 4.5, true)
			draw_polyline(pts, Color(1.0, 0.96, 0.98, alpha), 2.0, true)


# =============================================================================
# COUCHE 2 : CROIX ÉCARLATES DE LUMIÈRE JAILLISSANT SUR L'ÎLE (ACTE 3)
# =============================================================================

class _ScarletCrossesLayer extends Node2D:
	var _events: Array[Dictionary] = []
	var _time: float = 0.0

	func setup(events: Array[Dictionary]) -> void:
		_events = events

	func step(_dt: float, elapsed: float) -> void:
		_time = elapsed
		queue_redraw()

	func _draw() -> void:
		for ce: Dictionary in _events:
			var t0: float = float(ce["t"])
			if _time < t0 and not bool(ce["erupted"]):
				continue
			var age: float = maxf(_time - t0, 0.0)
			var grow: float = 1.0 - pow(1.0 - clampf(age / 0.36, 0.0, 1.0), 3.0)
			var pulse: float = 0.88 + 0.12 * sin(_time * 7.0 + float(ce["height"]))
			var pos: Vector2 = ce["pos"] as Vector2
			var h: float = float(ce["height"]) * grow
			var w: float = float(ce["width"]) * grow
			if h <= 4.0:
				continue

			var cross_y: float = pos.y - h * 0.68
			# Halo externe cramoisi
			draw_line(pos, Vector2(pos.x, pos.y - h), Color(1.0, 0.14, 0.22, 0.28 * pulse), 26.0, true)
			draw_line(Vector2(pos.x - w * 0.5, cross_y), Vector2(pos.x + w * 0.5, cross_y), Color(1.0, 0.14, 0.22, 0.28 * pulse), 22.0, true)
			# Faisceau écarlate vif
			draw_line(pos, Vector2(pos.x, pos.y - h), Color(1.0, 0.28, 0.32, 0.86 * pulse), 10.0, true)
			draw_line(Vector2(pos.x - w * 0.5, cross_y), Vector2(pos.x + w * 0.5, cross_y), Color(1.0, 0.28, 0.32, 0.86 * pulse), 8.5, true)
			# Cœur blanc incandescent
			draw_line(pos, Vector2(pos.x, pos.y - h), Color(1.0, 0.94, 0.92, 0.96), 4.0, true)
			draw_line(Vector2(pos.x - w * 0.48, cross_y), Vector2(pos.x + w * 0.48, cross_y), Color(1.0, 0.94, 0.92, 0.96), 3.4, true)
			# Éclat au point d'impact au sol
			draw_circle(pos, 16.0 * grow, Color(1.0, 0.25, 0.28, 0.36))
			draw_circle(pos, 7.0 * grow, Color(1.0, 0.92, 0.84, 0.88))


# =============================================================================
# COUCHE 3 : COLOSSE POURPRE & AILES DE LUMIÈRE DANS L'ESPACE MONDE
# =============================================================================

class _WorldColossusLayer extends Node2D:
	var colossus_visible: bool = false
	var world_hover_mode: bool = false
	var emerge_u: float = 0.0
	var spread_u: float = 0.0
	var ascend_offset_y: float = 0.0
	var wings_u: float = 0.0
	var pentacle_u: float = 0.0

	var _origin: Vector2 = Vector2.ZERO
	var _island_center: Vector2 = Vector2.ZERO
	var _time: float = 0.0

	func setup(origin: Vector2, center: Vector2) -> void:
		_origin = origin
		_island_center = center

	func step(_dt: float, elapsed: float) -> void:
		_time = elapsed
		queue_redraw()

	func _draw() -> void:
		if not colossus_visible:
			return

		if not world_hover_mode:
			# Acte 1 : Émergence héroïque centrée avec marge confortable sous les bandes cinéma!
			var pos: Vector2 = _origin + Vector2(0.0, 126.0 + ascend_offset_y)
			var sc: float = lerpf(0.28, 1.38, emerge_u)
			if ascend_offset_y < -20.0:
				draw_line(_origin, pos - Vector2(0.0, 60.0), Color(0.95, 0.18, 0.34, 0.35), 48.0, true)
				draw_line(_origin, pos - Vector2(0.0, 60.0), Color(1.0, 0.78, 0.54, 0.65), 16.0, true)
			_CrimsonArt.draw_colossus(self, pos, sc, spread_u, clampf(emerge_u * 1.4, 0.0, 1.0), 0.35 * spread_u)
		else:
			# Acte 3 & Après-coup : Colosse + Pentacle + Ailes de Lumière dominant toute l'île!
			var hover_c := _island_center + Vector2(0.0, -110.0 + sin(_time * 1.6) * 8.0)
			if pentacle_u > 0.01:
				_CrimsonArt.draw_ritual_pentacle(self, hover_c, 195.0 * pentacle_u, _time * 0.28, 0.85 * pentacle_u)
			if wings_u > 0.01:
				_CrimsonArt.draw_wings_of_light_cross(self, hover_c, 640.0, 210.0, 380.0, wings_u, _time, 0.96)
			_CrimsonArt.draw_colossus(self, hover_c + Vector2(0.0, 114.0), 0.76, 1.0, 1.0, 1.0)


# =============================================================================
# COUCHE 4 : GOUTTELETTES ORANGE-OR & ORBES D'ÂMES CRAMOISIES ASCENDANTES
# =============================================================================

class _SoulOrbsLayer extends Node2D:
	var _orbs: Array[Dictionary] = []

	func spawn_orb(pos: Vector2, vel: Vector2, r: float, life: float, col: Color) -> void:
		if _orbs.size() > 220:
			return
		_orbs.append({
			"pos": pos,
			"vel": vel,
			"r": r,
			"age": 0.0,
			"life": life,
			"phase": randf() * TAU,
			"col": col
		})

	func step(dt: float) -> void:
		for i: int in range(_orbs.size() - 1, -1, -1):
			var o: Dictionary = _orbs[i]
			o["age"] = float(o["age"]) + dt
			if float(o["age"]) >= float(o["life"]):
				_orbs.remove_at(i)
				continue
			var v: Vector2 = o["vel"] as Vector2
			var sway: float = sin(float(o["age"]) * 3.5 + float(o["phase"])) * 16.0
			o["pos"] = (o["pos"] as Vector2) + (v + Vector2(sway, 0.0)) * dt
		queue_redraw()

	func _draw() -> void:
		for o: Dictionary in _orbs:
			var u: float = clampf(float(o["age"]) / float(o["life"]), 0.0, 1.0)
			var alpha: float = sin(minf(u * 4.0, PI * 0.5)) * (1.0 - maxf((u - 0.72) / 0.28, 0.0))
			if alpha <= 0.01:
				continue
			var pos: Vector2 = o["pos"] as Vector2
			var r: float = float(o["r"]) * (0.88 + 0.12 * sin(float(o["age"]) * 9.0 + float(o["phase"])))
			var col: Color = o["col"] as Color
			draw_circle(pos, r * 2.1, Color(col.r, col.g, col.b, 0.22 * alpha))
			draw_circle(pos, r, Color(col.r, col.g, col.b, 0.88 * alpha))
			draw_circle(pos, r * 0.44, Color(1.0, 0.96, 0.86, 0.95 * alpha))


# =============================================================================
# COUCHE 5 : CIEL APOCALYPTIQUE PLEIN ÉCRAN (ACTE 2) + BRUME ROUGE & LÉGENDES
# =============================================================================

class _CrimsonOverlayControl extends Control:
	var letterbox_ratio: float = 0.0
	var sky_alpha: float = 0.0
	var pentacle_u: float = 0.0
	var wings_u: float = 0.0
	var banner_alpha: float = 0.0
	var crimson_haze: float = 0.0
	var ominous_caption: String = ""
	var caption_alpha: float = 0.0

	var _font: Font = null
	var _vignette_tex: GradientTexture2D = null
	var _sky_grad_tex: GradientTexture2D = null
	var _banner_text: String = ""
	var _banner_accent: Color = Color("#E82534")
	var _flash_color: Color = Color(1.0, 0.3, 0.3, 0.0)
	var _flash_age: float = 0.0
	var _flash_dur: float = 0.0
	var _time: float = 0.0

	func _init() -> void:
		var grad := Gradient.new()
		grad.offsets = PackedFloat32Array([0.0, 0.48, 0.84, 1.0])
		grad.colors = PackedColorArray([
			Color(0.28, 0.02, 0.06, 0.0),
			Color(0.28, 0.02, 0.06, 0.12),
			Color(0.22, 0.01, 0.04, 0.50),
			Color(0.10, 0.00, 0.02, 0.78)
		])
		_vignette_tex = GradientTexture2D.new()
		_vignette_tex.width = 128
		_vignette_tex.height = 128
		_vignette_tex.fill = GradientTexture2D.FILL_RADIAL
		_vignette_tex.fill_from = Vector2(0.5, 0.5)
		_vignette_tex.fill_to = Vector2(1.0, 0.5)
		_vignette_tex.gradient = grad

		var sgrad := Gradient.new()
		sgrad.offsets = PackedFloat32Array([0.0, 0.45, 0.74, 1.0])
		sgrad.colors = PackedColorArray([
			Color(0.03, 0.07, 0.30, 1.0),
			Color(0.09, 0.22, 0.58, 1.0),
			Color(0.36, 0.56, 0.82, 1.0),
			Color(0.68, 0.80, 0.92, 1.0)
		])
		_sky_grad_tex = GradientTexture2D.new()
		_sky_grad_tex.width = 16
		_sky_grad_tex.height = 256
		_sky_grad_tex.fill = GradientTexture2D.FILL_LINEAR
		_sky_grad_tex.fill_from = Vector2(0.5, 0.0)
		_sky_grad_tex.fill_to = Vector2(0.5, 1.0)
		_sky_grad_tex.gradient = sgrad

	func setup(font: Font) -> void:
		_font = font

	func set_banner(text: String, accent: Color) -> void:
		_banner_text = text
		_banner_accent = accent
		queue_redraw()

	func trigger_flash(col: Color, duration: float) -> void:
		_flash_color = col
		_flash_age = 0.0
		_flash_dur = maxf(duration, 0.05)
		queue_redraw()

	func step(dt: float, elapsed: float) -> void:
		_time = elapsed
		if _flash_dur > 0.0:
			_flash_age += dt
			if _flash_age >= _flash_dur:
				_flash_dur = 0.0
		queue_redraw()

	func _draw() -> void:
		var s: Vector2 = size
		if s.x <= 10.0 or s.y <= 10.0:
			return

		# 1. ACTE 2 : CIEL CRÉPUSCULAIRE + NUAGES + PENTACLE + AILES DE LUMIÈRE!
		if sky_alpha > 0.01:
			_draw_act2_sky_spectacle(s, sky_alpha)

		# 2. ACTE 3 : BRUME ROUGE APOCALYPTIQUE & VIGNETTE CRAMOISIE
		if crimson_haze > 0.01:
			draw_rect(Rect2(Vector2.ZERO, s), Color(0.45, 0.04, 0.08, 0.18 * crimson_haze), true)
			if _vignette_tex != null:
				draw_texture_rect(_vignette_tex, Rect2(Vector2.ZERO, s), false, Color(1.0, 1.0, 1.0, clampf(crimson_haze, 0.0, 1.0)))

		# 3. Flash d'impact
		if _flash_dur > 0.0:
			var u: float = clampf(_flash_age / _flash_dur, 0.0, 1.0)
			var fade: float = (1.0 - u) * (1.0 - u)
			draw_rect(Rect2(Vector2.ZERO, s), Color(_flash_color.r, _flash_color.g, _flash_color.b, _flash_color.a * fade), true)

		# 4. Bandes cinéma noires à filet écarlate
		var bar_h: float = 0.0
		if letterbox_ratio > 0.005:
			bar_h = clampf(s.y * 0.055, 22.0, 42.0) * letterbox_ratio
			draw_rect(Rect2(0.0, 0.0, s.x, bar_h), Color("#08030A"), true)
			draw_rect(Rect2(0.0, bar_h - 2.0, s.x, 2.0), Color(0.92, 0.16, 0.24, 0.85 * letterbox_ratio), true)
			draw_rect(Rect2(0.0, s.y - bar_h, s.x, bar_h), Color("#08030A"), true)
			draw_rect(Rect2(0.0, s.y - bar_h, s.x, 2.0), Color(0.92, 0.16, 0.24, 0.85 * letterbox_ratio), true)

		# 5. Bannière supérieure Acte 2
		if _banner_text != "" and _font != null and banner_alpha > 0.02:
			var fsize: int = 21
			var tsz: Vector2 = _font.get_string_size(_banner_text, HORIZONTAL_ALIGNMENT_CENTER, -1, fsize)
			var bw: float = clampf(tsz.x + 56.0, 300.0, s.x - 40.0)
			var bh: float = 42.0
			var bx: float = (s.x - bw) * 0.5
			var by: float = bar_h + 14.0

			var style := StyleBoxFlat.new()
			style.bg_color = Color(0.10, 0.04, 0.14, 0.92 * banner_alpha)
			style.border_width_left = 2
			style.border_width_top = 2
			style.border_width_right = 2
			style.border_width_bottom = 2
			style.border_color = Color(_banner_accent.r, _banner_accent.g, _banner_accent.b, banner_alpha)
			style.corner_radius_top_left = 21
			style.corner_radius_top_right = 21
			style.corner_radius_bottom_right = 21
			style.corner_radius_bottom_left = 21
			draw_style_box(style, Rect2(bx, by, bw, bh))

			draw_string(_font, Vector2((s.x - tsz.x) * 0.5, by + bh * 0.67), _banner_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(1.0, 0.94, 0.88, banner_alpha))

		# 6. Légende finale glaçante Acte 3
		if ominous_caption != "" and _font != null and caption_alpha > 0.02:
			var csize: int = 34
			var csz: Vector2 = _font.get_string_size(ominous_caption, HORIZONTAL_ALIGNMENT_CENTER, -1, csize)
			var cx: float = (s.x - csz.x) * 0.5
			var cy: float = s.y - bar_h - 22.0
			draw_string(_font, Vector2(cx + 3.0, cy + 3.0), ominous_caption, HORIZONTAL_ALIGNMENT_LEFT, -1, csize, Color(0.05, 0.01, 0.02, 0.94 * caption_alpha))
			draw_string(_font, Vector2(cx - 1.5, cy), ominous_caption, HORIZONTAL_ALIGNMENT_LEFT, -1, csize, Color(0.95, 0.16, 0.24, 0.55 * caption_alpha))
			draw_string(_font, Vector2(cx, cy), ominous_caption, HORIZONTAL_ALIGNMENT_LEFT, -1, csize, Color(1.0, 0.95, 0.92, caption_alpha))

	func _draw_act2_sky_spectacle(s: Vector2, alpha: float) -> void:
		# Ciel cobalt profond lisse (GradientTexture2D sans bandes!)
		if _sky_grad_tex != null:
			draw_texture_rect(_sky_grad_tex, Rect2(Vector2.ZERO, s), false, Color(1.0, 1.0, 1.0, alpha))
		else:
			draw_rect(Rect2(Vector2.ZERO, s), Color(0.08, 0.18, 0.52, alpha), true)

		# Mer de cumulus multi-couches doux sur le tiers inférieur
		var base_cy: float = s.y * 0.77
		# Couche lointaine lumineuse
		for i: int in range(26):
			var fx: float = (float(i) / 25.0) * s.x
			var drift: float = sin(_time * 0.25 + float(i) * 0.9) * 8.0
			var rad: float = s.y * (0.065 + 0.032 * sin(float(i) * 1.9) + 0.018 * cos(float(i) * 3.7))
			var cy: float = base_cy - rad * 0.45 + sin(float(i) * 1.3) * s.y * 0.025
			draw_circle(Vector2(fx + drift, cy), rad, Color(0.86, 0.91, 0.98, 0.68 * alpha))
		# Couche intermédiaire douce ombrée
		for i: int in range(22):
			var fx: float = (float(i) / 21.0) * s.x
			var drift: float = sin(_time * 0.32 + float(i) * 1.3) * 10.0
			var rad: float = s.y * (0.075 + 0.035 * cos(float(i) * 2.1))
			var cy: float = base_cy + s.y * 0.035 + cos(float(i) * 1.7) * s.y * 0.02
			draw_circle(Vector2(fx + drift, cy + rad * 0.22), rad * 1.06, Color(0.46, 0.59, 0.76, 0.75 * alpha))
			draw_circle(Vector2(fx + drift, cy), rad * 0.88, Color(0.80, 0.87, 0.96, 0.82 * alpha))
		# Couche avant-plan brumeuse
		for i: int in range(18):
			var fx: float = (float(i) / 17.0) * s.x
			var drift: float = sin(_time * 0.40 + float(i) * 1.7) * 12.0
			var rad: float = s.y * (0.088 + 0.032 * sin(float(i) * 2.7))
			draw_circle(Vector2(fx + drift, base_cy + s.y * 0.12), rad, Color(0.36, 0.50, 0.68, 0.86 * alpha))
		draw_rect(Rect2(0.0, base_cy + s.y * 0.14, s.x, s.y * 0.20), Color(0.34, 0.48, 0.66, 0.92 * alpha), true)

		# Point focal centré sous la bannière (sans recouvrement avec la pointe supérieure!)
		var focal := Vector2(s.x * 0.5, s.y * 0.415 + sin(_time * 1.8) * 3.5)

		# 1. Pentacle rituel cramoisi tournoyant autour du colosse
		if pentacle_u > 0.01:
			var pr: float = minf(s.x, s.y) * 0.30 * pentacle_u
			_CrimsonArt.draw_ritual_pentacle(self, focal, pr, _time * 0.32, 0.92 * alpha * pentacle_u)

		# 2. AILES DE LUMIÈRE EN CROIX D'UN BORD À L'AUTRE DE L'ÉCRAN!
		if wings_u > 0.01:
			var half_span: float = s.x * 0.475
			var up_len: float = s.y * 0.240
			var lo_len: float = s.y * 0.495
			_CrimsonArt.draw_wings_of_light_cross(self, focal, half_span, up_len, lo_len, wings_u, _time, alpha)

		# 3. Silhouette détaillée du Colosse suspendu au cœur exact de la Croix!
		var col_sc: float = clampf(s.y / 648.0, 0.72, 1.85) * 0.72
		_CrimsonArt.draw_colossus(self, focal + Vector2(0.0, 148.0 * col_sc), col_sc, 1.0, alpha, clampf(wings_u, 0.35, 1.0))
