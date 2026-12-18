class_name IslandBloomFx
extends Node

## Cinématique d'épanouissement utopique de l'île en style flat-vector cartoon UniverCity.
## 3 Actes (~9.5s) :
## 1. L'Éveil Doré (0.0s - 2.2s) : rayonnement solaire, shader émeraude & joie des bâtiments
## 2. L'Île Parfaite (2.2s - 4.8s) : éclosion d'éco-tours, dômes, éoliennes, monorail & fontaines
## 3. L'Avènement des Gundams (4.8s - 9.5s) : ouverture des hangars, héros central & escadrille gardienne

signal sequence_finished

const BLOOM_SHADER_PATH := "res://Shaders/island_bloom.gdshader"
const BALOO_FONT_PATH := "res://Fonts/Baloo2-VariableFont_wght.ttf"

const ACT1_END: float = 2.20
const ACT2_END: float = 4.80
const TOTAL_DURATION: float = 9.50

# Palette flat-vector lumineuse UniverCity + accents mecha héroïques
const COL_OUTLINE := Color("#162338")
const COL_CREAM := Color("#FFF9EB")
const COL_CREAM_SHADE := Color("#E8DFC8")
const COL_GOLD := Color("#FFD43B")
const COL_GOLD_DEEP := Color("#E69C12")
const COL_GOLD_PALE := Color("#FFF0A6")
const COL_EMERALD := Color("#23B86A")
const COL_EMERALD_DARK := Color("#137D47")
const COL_EMERALD_LIGHT := Color("#6EE69D")
const COL_CYAN := Color("#3BE3FF")
const COL_CYAN_DEEP := Color("#1B96C8")
const COL_WHITE := Color("#F7FAFF")
const COL_WHITE_SHADE := Color("#C9D6EA")
const COL_ROYAL_BLUE := Color("#1E56C4")
const COL_ROYAL_DARK := Color("#123682")
const COL_CRIMSON := Color("#E02E38")
const COL_CRIMSON_DARK := Color("#9E1924")
const COL_SLATE := Color("#4A5975")
const COL_SLATE_DARK := Color("#2B374D")
const COL_BLOSSOM := Color("#FF9EC4")
const COL_BLOSSOM_LIGHT := Color("#FFD1E4")
const COL_BEAM_PINK := Color("#FF4CA8")

const CONFETTI_COLORS: Array[Color] = [
	Color("#FFD43B"),
	Color("#3BE3FF"),
	Color("#FF5C93"),
	Color("#2EE085"),
	Color("#FFF9EB"),
	Color("#FFA93A")
]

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

# Sauvegarde matériaux / modulations pour cleanup propre
var _orig_map_material: Material = null
var _had_map_material_saved: bool = false
var _bloom_mat: ShaderMaterial = null
var _modulate_targets: Array[Dictionary] = []
var _building_anim_records: Array[Dictionary] = []

# Caméra & géométrie de l'île
var _cam_start_pos: Vector2 = Vector2.ZERO
var _cam_start_zoom: Vector2 = Vector2.ONE
var _cam_wide_pos: Vector2 = Vector2(656.0, 320.0)
var _cam_wide_zoom: Vector2 = Vector2(0.75, 0.75)
var _cam_hero_pos: Vector2 = Vector2(656.0, 300.0)
var _cam_hero_zoom: Vector2 = Vector2(1.02, 1.02)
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
var _ground_layer: _BloomGroundLayer = null
var _landmarks_layer: _UtopiaLandmarksLayer = null
var _mecha_layer: _GuardianMechaLayer = null
var _air_layer: _AirCelebrationLayer = null
var _overlay_layer: CanvasLayer = null
var _overlay_ctrl: _BloomOverlayControl = null
var _bold_font: Font = null

# État de séquence
var _is_playing: bool = false
var _is_finished: bool = false
var _idle_alive: bool = false
var _elapsed: float = 0.0
var _idle_time: float = 0.0
var _rng := RandomNumberGenerator.new()

# Déclencheurs ponctuels
var _act2_started: bool = false
var _act3_started: bool = false
var _hero_eye_flash_done: bool = false
var _hero_saber_done: bool = false
var _climax_burst_done: bool = false
var _next_chime_idx: int = 0
var _petal_accum: float = 0.0
var _steam_accum: float = 0.0
var _confetti_accum: float = 0.0
var _shake_strength: float = 0.0
var _shake_phase: float = 0.0

# Données planifiées
var _hangars: Array[Dictionary] = []
var _landmarks: Array[Dictionary] = []
var _monorails: Array[Dictionary] = []
var _gundams: Array[Dictionary] = []
var _active_sfx: Array[Dictionary] = []

const CHIME_SCHEDULE: Array[Dictionary] = [
	{"t": 0.08, "kind": "select", "pitch": 1.12, "db": -3.5},
	{"t": 0.42, "kind": "select", "pitch": 1.32, "db": -4.0},
	{"t": 0.88, "kind": "place", "pitch": 1.48, "db": -5.0},
	{"t": 1.45, "kind": "select", "pitch": 1.65, "db": -4.5},
	{"t": 2.25, "kind": "select", "pitch": 1.50, "db": -3.0},
	{"t": 4.82, "kind": "place", "pitch": 0.62, "db": -1.5},
	{"t": 5.30, "kind": "place", "pitch": 0.78, "db": -2.5},
	{"t": 5.78, "kind": "place", "pitch": 0.92, "db": -2.0},
	{"t": 6.72, "kind": "place", "pitch": 1.05, "db": -3.5},
	{"t": 7.08, "kind": "place", "pitch": 1.18, "db": -3.5},
	{"t": 7.42, "kind": "place", "pitch": 1.32, "db": -3.0},
	{"t": 8.05, "kind": "select", "pitch": 1.75, "db": -1.5}
]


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
	_rng.seed = 20260777

	_act2_started = false
	_act3_started = false
	_hero_eye_flash_done = false
	_hero_saber_done = false
	_climax_burst_done = false
	_next_chime_idx = 0
	_petal_accum = 0.0
	_steam_accum = 0.0
	_confetti_accum = 0.0
	_shake_strength = 0.0
	_shake_phase = 0.0

	_bold_font = _load_bold_font()
	_extract_context(context)
	_discover_island_geometry()
	_compute_camera_keyframes()
	_lock_camera()
	_hide_building_overheads()
	_plan_choreography()
	_build_fx_scene()
	_prepare_bloom_visuals()

	if is_instance_valid(_overlay_ctrl):
		_overlay_ctrl.set_banner("ÉVEIL DORÉ • HARMONIE SUR L'ÎLE", COL_GOLD)
		_overlay_ctrl.trigger_flash(Color(1.0, 0.96, 0.72, 0.42), 0.55)

	if is_instance_valid(_ground_layer):
		_ground_layer.spawn_light_ring(_island_center, maxf(_island_rect.size.x, _island_rect.size.y) * 0.72, 1.85, COL_GOLD, COL_EMERALD_LIGHT)

	set_process(true)


func cleanup() -> void:
	_is_playing = false
	_idle_alive = false
	set_process(false)
	_unlock_camera()
	_cleanup_active_sfx()
	_restore_scene_state()

	_detach_and_free(_overlay_layer)
	_overlay_layer = null
	_overlay_ctrl = null

	_detach_and_free(_world_fx_root)
	_world_fx_root = null
	_ground_layer = null
	_landmarks_layer = null
	_mecha_layer = null
	_air_layer = null


func _exit_tree() -> void:
	_cleanup_active_sfx()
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
	_bloom_mat = null

	for entry: Dictionary in _modulate_targets:
		var target_node: Variant = entry.get("node", null)
		if is_instance_valid(target_node) and target_node is CanvasItem:
			(target_node as CanvasItem).modulate = entry["orig"] as Color
	_modulate_targets.clear()

	for rec: Dictionary in _building_anim_records:
		var bld: Variant = rec.get("building", null)
		if is_instance_valid(bld) and bld is Node2D:
			var n: Node2D = bld as Node2D
			n.scale = rec["orig_scale"] as Vector2
			n.position = rec["orig_pos"] as Vector2
			n.modulate = rec["orig_mod"] as Color
	_building_anim_records.clear()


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
	_update_scheduled_chimes()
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

	var island_w: float = maxf(_island_rect.size.x * 1.12, 200.0)
	var island_h: float = maxf(_island_rect.size.y * 1.16, 200.0)
	var fit_island_x: float = vp_size.x / (parent_scale.x * island_w)
	var fit_island_y: float = vp_size.y / (parent_scale.y * island_h)
	var wide_z: float = clampf(minf(fit_island_x, fit_island_y), min_safe_zoom, minf(1.0, max_safe_zoom))
	_cam_wide_zoom = Vector2(wide_z, wide_z)
	_cam_wide_pos = _clamp_cam_pos(_island_center, _cam_wide_zoom, vp_size, parent_scale)

	var hero_z: float = clampf(maxf(wide_z * 1.38, 1.05), min_safe_zoom, minf(1.42, max_safe_zoom))
	_cam_hero_zoom = Vector2(hero_z, hero_z)
	_cam_hero_pos = _clamp_cam_pos(_island_center + Vector2(0.0, -34.0), _cam_hero_zoom, vp_size, parent_scale)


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
# PLANIFICATION DES 3 ACTES (MONUMENTS UTOPIQUES + HANGARS + GUNDAMS)
# =============================================================================

func _plan_choreography() -> void:
	_building_anim_records.clear()
	_hangars.clear()
	_landmarks.clear()
	_monorails.clear()
	_gundams.clear()

	# 1. Rebond joyeux des bâtiments déjà posés par le joueur en Acte 1
	var b_count: int = _buildings.size()
	for i: int in range(b_count):
		var bld: Node2D = _buildings[i]
		if not is_instance_valid(bld):
			continue
		var frac: float = float(i) / float(maxi(b_count - 1, 1))
		_building_anim_records.append({
			"building": bld,
			"pos": _get_local_pos(bld),
			"orig_pos": bld.position,
			"orig_scale": bld.scale,
			"orig_mod": bld.modulate,
			"start_t": lerpf(0.45, 1.55, frac),
			"sparkled": false
		})

	# 2. Hangars mécaniques de lancement (1 central + 4 catapultes latérales)
	var span_x: float = maxf(_island_rect.size.x, 760.0)
	var span_y: float = maxf(_island_rect.size.y, 440.0)

	var hero_pad: Vector2 = _clamp_to_island(_island_center + Vector2(0.0, span_y * 0.08))
	var bay_w1: Vector2 = _clamp_to_island(_island_center + Vector2(-span_x * 0.26, span_y * 0.14))
	var bay_w2: Vector2 = _clamp_to_island(_island_center + Vector2(span_x * 0.26, span_y * 0.14))
	var bay_w3: Vector2 = _clamp_to_island(_island_center + Vector2(-span_x * 0.22, -span_y * 0.12))
	var bay_w4: Vector2 = _clamp_to_island(_island_center + Vector2(span_x * 0.22, -span_y * 0.12))

	_hangars.append({
		"pos": hero_pad,
		"size": Vector2(142.0, 56.0),
		"open_t": 4.85,
		"open_u": 0.0,
		"beam_u": 0.0,
		"is_hero": true,
		"accent": COL_GOLD
	})
	var wing_bays: Array[Dictionary] = [
		{"pos": bay_w1, "open_t": 5.15, "accent": COL_CYAN},
		{"pos": bay_w2, "open_t": 5.25, "accent": COL_GOLD},
		{"pos": bay_w3, "open_t": 5.35, "accent": COL_EMERALD_LIGHT},
		{"pos": bay_w4, "open_t": 5.45, "accent": COL_CYAN}
	]
	for wb: Dictionary in wing_bays:
		_hangars.append({
			"pos": wb["pos"],
			"size": Vector2(88.0, 38.0),
			"open_t": float(wb["open_t"]),
			"open_u": 0.0,
			"beam_u": 0.0,
			"is_hero": false,
			"accent": wb["accent"]
		})

	# Points réservés autour des hangars pour un cadrage dégagé
	var reserved: Array[Vector2] = [hero_pad, bay_w1, bay_w2, bay_w3, bay_w4]

	# 3. Monorails solaires surélevés (2 arches élégantes reliant les rives de l'île)
	var mono_a0: Vector2 = _clamp_to_island(_island_center + Vector2(-span_x * 0.36, -span_y * 0.04))
	var mono_a1: Vector2 = _clamp_to_island(_island_center + Vector2(-span_x * 0.11, -span_y * 0.22))
	_monorails.append({
		"p0": mono_a0,
		"p1": mono_a1,
		"arch_h": 42.0,
		"pop_t": 2.95,
		"train_phase": 0.15,
		"train_speed": 0.34,
		"popped": false
	})
	var mono_b0: Vector2 = _clamp_to_island(_island_center + Vector2(span_x * 0.11, -span_y * 0.20))
	var mono_b1: Vector2 = _clamp_to_island(_island_center + Vector2(span_x * 0.36, -span_y * 0.02))
	_monorails.append({
		"p0": mono_b0,
		"p1": mono_b1,
		"arch_h": 40.0,
		"pop_t": 3.25,
		"train_phase": 0.65,
		"train_speed": 0.31,
		"popped": false
	})

	# 4. Monuments utopiques répartis harmonieusement sur toute l'île (Acte 2 : 2.25s -> 4.55s)
	var landmark_specs: Array[Dictionary] = [
		# Éco-gratte-ciel avec jardins sur le toit (6)
		{"kind": "tower", "off": Vector2(-0.35, -0.14), "scale": 1.06, "t": 2.30, "variant": 0},
		{"kind": "tower", "off": Vector2(0.35, -0.14), "scale": 1.08, "t": 2.48, "variant": 1},
		{"kind": "tower", "off": Vector2(-0.11, -0.25), "scale": 0.96, "t": 2.66, "variant": 2},
		{"kind": "tower", "off": Vector2(0.11, -0.25), "scale": 0.98, "t": 2.82, "variant": 0},
		{"kind": "tower", "off": Vector2(-0.39, 0.08), "scale": 0.94, "t": 3.05, "variant": 1},
		{"kind": "tower", "off": Vector2(0.39, 0.08), "scale": 0.96, "t": 3.20, "variant": 2},
		# Dômes géodésiques en verre solaire (4)
		{"kind": "dome", "off": Vector2(-0.15, 0.28), "scale": 1.04, "t": 2.58, "variant": 0},
		{"kind": "dome", "off": Vector2(0.15, 0.28), "scale": 1.04, "t": 2.90, "variant": 1},
		{"kind": "dome", "off": Vector2(-0.34, 0.25), "scale": 0.92, "t": 3.38, "variant": 0},
		{"kind": "dome", "off": Vector2(0.34, 0.25), "scale": 0.92, "t": 3.55, "variant": 1},
		# Éoliennes blanches élancées à pales rotatives (5 — hors zone bannière & hangar central)
		{"kind": "turbine", "off": Vector2(-0.44, -0.04), "scale": 1.05, "t": 2.72, "variant": 0},
		{"kind": "turbine", "off": Vector2(0.44, -0.04), "scale": 1.06, "t": 2.98, "variant": 1},
		{"kind": "turbine", "off": Vector2(-0.27, -0.29), "scale": 0.92, "t": 3.32, "variant": 0},
		{"kind": "turbine", "off": Vector2(0.28, -0.29), "scale": 0.92, "t": 3.48, "variant": 1},
		{"kind": "turbine", "off": Vector2(-0.41, 0.20), "scale": 0.94, "t": 3.72, "variant": 0},
		# Fontaines bleues étincelantes (3)
		{"kind": "fountain", "off": Vector2(-0.15, 0.03), "scale": 1.0, "t": 3.12, "variant": 0},
		{"kind": "fountain", "off": Vector2(0.15, 0.03), "scale": 1.0, "t": 3.42, "variant": 0},
		{"kind": "fountain", "off": Vector2(0.00, 0.30), "scale": 1.06, "t": 3.82, "variant": 0}
	]

	for spec: Dictionary in landmark_specs:
		var off: Vector2 = spec["off"] as Vector2
		var target_pt: Vector2 = _island_center + Vector2(off.x * span_x, off.y * span_y)
		var pt: Vector2 = _find_clean_island_spot(target_pt, reserved, 52.0)
		reserved.append(pt)
		_landmarks.append({
			"kind": String(spec["kind"]),
			"pos": pt,
			"scale": float(spec["scale"]),
			"pop_t": float(spec["t"]),
			"variant": int(spec["variant"]),
			"phase": _rng.randf_range(0.0, TAU),
			"popped": false
		})

	# Arbres fleuris & bosquets émeraude disséminés sur toute l'île (16)
	for i: int in range(16):
		var ang: float = (TAU * float(i) / 16.0) + _rng.randf_range(-0.14, 0.14)
		var rad_x: float = span_x * _rng.randf_range(0.18, 0.43)
		var rad_y: float = span_y * _rng.randf_range(0.16, 0.40)
		var raw_p: Vector2 = _island_center + Vector2(cos(ang) * rad_x, sin(ang) * rad_y)
		var pt: Vector2 = _find_clean_island_spot(raw_p, reserved, 30.0)
		reserved.append(pt)
		_landmarks.append({
			"kind": "tree",
			"pos": pt,
			"scale": _rng.randf_range(0.86, 1.18),
			"pop_t": lerpf(2.45, 4.35, float(i) / 15.0),
			"variant": i % 3,
			"phase": _rng.randf_range(0.0, TAU),
			"popped": false
		})

	_landmarks.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return (a["pos"] as Vector2).y < (b["pos"] as Vector2).y
	)

	# 5. ESCADRILLE DE 5 GUNDAMS (1 Héros Central + 4 Ailiers iconiques)
	var hero_stand: Vector2 = hero_pad + Vector2(0.0, -8.0)
	_gundams.append({
		"id": "hero",
		"role": "hero",
		"style": "hero",
		"launch_pos": hero_pad + Vector2(0.0, 26.0),
		"pos": hero_stand,
		"end_pos": hero_stand,
		"scale": 1.94,
		"start_t": 5.42,
		"arrive_t": 6.18,
		"saber_t": 6.24,
		"eye_t": 6.12,
		"wings_t": 99.0,
		"has_wings": false,
		"has_shield": true,
		"saber_color": COL_BEAM_PINK,
		"saber_ext": 0.0,
		"wings_ext": 0.0,
		"eye_flash": 0.0,
		"rise_progress": 0.0,
		"thrust_power": 0.0,
		"tilt": 0.0,
		"hover_amp": 0.0,
		"hover_phase": 0.0,
		"facing": 1.0,
		"trail": PackedVector2Array(),
		"launched": false,
		"arrived": false
	})

	# Ailier 1 (Flanc Ouest — Classique RX-78 bleu/rouge/blanc posé fièrement sur sa catapulte!)
	var w1_end: Vector2 = bay_w1 + Vector2(0.0, -4.0)
	_gundams.append({
		"id": "wing_classic",
		"role": "wingman",
		"style": "classic",
		"launch_pos": bay_w1,
		"apex_pos": _island_center + Vector2(-span_x * 0.38, -span_y * 0.34),
		"pos": bay_w1,
		"end_pos": w1_end,
		"scale": 1.28,
		"start_t": 6.62,
		"arrive_t": 7.62,
		"saber_t": 7.48,
		"eye_t": 7.68,
		"wings_t": 99.0,
		"has_wings": false,
		"has_shield": true,
		"saber_color": COL_BEAM_PINK,
		"saber_ext": 0.0,
		"wings_ext": 0.0,
		"eye_flash": 0.0,
		"rise_progress": 0.0,
		"thrust_power": 0.0,
		"tilt": 0.0,
		"hover_amp": 2.5,
		"hover_phase": 0.6,
		"facing": 1.0,
		"trail": PackedVector2Array(),
		"launched": false,
		"arrived": false
	})

	# Ailier 2 (Flanc Est — Commandant Doré posé fièrement sur sa catapulte!)
	var w2_end: Vector2 = bay_w2 + Vector2(0.0, -4.0)
	_gundams.append({
		"id": "wing_commander",
		"role": "wingman",
		"style": "commander",
		"launch_pos": bay_w2,
		"apex_pos": _island_center + Vector2(span_x * 0.38, -span_y * 0.34),
		"pos": bay_w2,
		"end_pos": w2_end,
		"scale": 1.28,
		"start_t": 6.82,
		"arrive_t": 7.82,
		"saber_t": 7.68,
		"eye_t": 7.88,
		"wings_t": 99.0,
		"has_wings": false,
		"has_shield": true,
		"saber_color": COL_CYAN,
		"saber_ext": 0.0,
		"wings_ext": 0.0,
		"eye_flash": 0.0,
		"rise_progress": 0.0,
		"thrust_power": 0.0,
		"tilt": 0.0,
		"hover_amp": 2.5,
		"hover_phase": 2.1,
		"facing": -1.0,
		"trail": PackedVector2Array(),
		"launched": false,
		"arrived": false
	})

	# Ailier 3 (Ciel Nord-Ouest — Éco-Gardien Émeraude en vol stationnaire dégagé)
	var w3_end: Vector2 = _island_center + Vector2(-span_x * 0.22, -span_y * 0.14)
	_gundams.append({
		"id": "wing_emerald",
		"role": "wingman",
		"style": "emerald",
		"launch_pos": bay_w3,
		"apex_pos": _island_center + Vector2(-span_x * 0.10, -span_y * 0.44),
		"pos": bay_w3,
		"end_pos": w3_end,
		"scale": 1.24,
		"start_t": 7.02,
		"arrive_t": 8.00,
		"saber_t": 7.82,
		"eye_t": 8.04,
		"wings_t": 99.0,
		"has_wings": false,
		"has_shield": true,
		"saber_color": COL_EMERALD_LIGHT,
		"saber_ext": 0.0,
		"wings_ext": 0.0,
		"eye_flash": 0.0,
		"rise_progress": 0.0,
		"thrust_power": 0.0,
		"tilt": 0.0,
		"hover_amp": 7.5,
		"hover_phase": 1.3,
		"facing": 1.0,
		"trail": PackedVector2Array(),
		"launched": false,
		"arrived": false
	})

	# Ailier 4 (Ciel Nord-Est — Gundam Ailé style Freedom déployant ses Ailes de Lumière!)
	var w4_end: Vector2 = _island_center + Vector2(span_x * 0.22, -span_y * 0.14)
	_gundams.append({
		"id": "wing_freedom",
		"role": "wingman",
		"style": "freedom",
		"launch_pos": bay_w4,
		"apex_pos": _island_center + Vector2(span_x * 0.10, -span_y * 0.46),
		"pos": bay_w4,
		"end_pos": w4_end,
		"scale": 1.34,
		"start_t": 7.18,
		"arrive_t": 8.15,
		"saber_t": 7.90,
		"eye_t": 8.18,
		"wings_t": 7.60,
		"has_wings": true,
		"has_shield": true,
		"saber_color": COL_CYAN,
		"saber_ext": 0.0,
		"wings_ext": 0.0,
		"eye_flash": 0.0,
		"rise_progress": 0.0,
		"thrust_power": 0.0,
		"tilt": 0.0,
		"hover_amp": 8.5,
		"hover_phase": 3.4,
		"facing": -1.0,
		"trail": PackedVector2Array(),
		"launched": false,
		"arrived": false
	})


func _find_clean_island_spot(desired: Vector2, existing: Array[Vector2], min_dist: float) -> Vector2:
	var best: Vector2 = _clamp_to_island(desired)
	if _is_far_enough(best, existing, min_dist):
		return best
	for attempt: int in range(18):
		var ang: float = TAU * float(attempt) / 18.0
		var r: float = min_dist * (0.85 + 0.35 * float(attempt % 3))
		var cand: Vector2 = _clamp_to_island(best + Vector2(cos(ang), sin(ang) * 0.72) * r)
		if _is_far_enough(cand, existing, min_dist * 0.82):
			return cand
	return best


func _is_far_enough(pt: Vector2, others: Array[Vector2], min_dist: float) -> bool:
	var min_sq: float = min_dist * min_dist
	for o: Vector2 in others:
		if pt.distance_squared_to(o) < min_sq:
			return false
	return true


# =============================================================================
# CONSTRUCTION DES COUCHES VISUELLES & SHADER
# =============================================================================

func _build_fx_scene() -> void:
	var parent_world: Node = _game_manager if is_instance_valid(_game_manager) else self

	_world_fx_root = Node2D.new()
	_world_fx_root.name = "IslandBloomWorldFX"
	_world_fx_root.process_mode = Node.PROCESS_MODE_ALWAYS
	parent_world.add_child(_world_fx_root)

	var blds_node: Node = parent_world.get_node_or_null("Buildings")
	if is_instance_valid(blds_node) and blds_node.get_parent() == parent_world:
		parent_world.move_child(_world_fx_root, blds_node.get_index())

	_ground_layer = _BloomGroundLayer.new()
	_ground_layer.name = "BloomGroundLayer"
	_ground_layer.z_index = 1
	_ground_layer.setup(_island_poly, _island_center, _hangars)
	_world_fx_root.add_child(_ground_layer)

	_landmarks_layer = _UtopiaLandmarksLayer.new()
	_landmarks_layer.name = "UtopiaLandmarksLayer"
	_landmarks_layer.z_index = 22
	_landmarks_layer.setup(_landmarks, _monorails)
	_world_fx_root.add_child(_landmarks_layer)

	_mecha_layer = _GuardianMechaLayer.new()
	_mecha_layer.name = "GuardianMechaLayer"
	_mecha_layer.z_index = 42
	_mecha_layer.setup(_gundams)
	_world_fx_root.add_child(_mecha_layer)

	_air_layer = _AirCelebrationLayer.new()
	_air_layer.name = "AirCelebrationLayer"
	_air_layer.z_index = 55
	_world_fx_root.add_child(_air_layer)

	_overlay_layer = CanvasLayer.new()
	_overlay_layer.name = "IslandBloomOverlay"
	_overlay_layer.layer = 88
	_overlay_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_overlay_layer)

	_overlay_ctrl = _BloomOverlayControl.new()
	_overlay_ctrl.name = "BloomOverlayControl"
	_overlay_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_ctrl.setup(_bold_font)
	_overlay_layer.add_child(_overlay_ctrl)


func _prepare_bloom_visuals() -> void:
	_bloom_mat = null
	_modulate_targets.clear()
	_had_map_material_saved = false

	if is_instance_valid(_map_sprite) and _map_sprite.texture != null:
		_orig_map_material = _map_sprite.material
		_had_map_material_saved = true
		var shader_res: Resource = ResourceLoader.load(BLOOM_SHADER_PATH)
		if shader_res is Shader:
			_bloom_mat = ShaderMaterial.new()
			_bloom_mat.shader = shader_res as Shader
			var ep_uv := Vector2(0.5, 0.5)
			var aspect: float = 1.64
			if _has_bg_rect and _bg_local_rect.size.x > 1.0 and _bg_local_rect.size.y > 1.0:
				ep_uv = Vector2(
					clampf((_island_center.x - _bg_local_rect.position.x) / _bg_local_rect.size.x, 0.08, 0.92),
					clampf((_island_center.y - _bg_local_rect.position.y) / _bg_local_rect.size.y, 0.08, 0.92)
				)
				aspect = clampf(_bg_local_rect.size.x / _bg_local_rect.size.y, 0.5, 3.0)

			_bloom_mat.set_shader_parameter("bloom_amount", 0.0)
			_bloom_mat.set_shader_parameter("wave_radius", 0.0)
			_bloom_mat.set_shader_parameter("shimmer_intensity", 0.0)
			_bloom_mat.set_shader_parameter("time_phase", 0.0)
			_bloom_mat.set_shader_parameter("epicenter_uv", ep_uv)
			_bloom_mat.set_shader_parameter("aspect_ratio", aspect)
			_map_sprite.material = _bloom_mat
		else:
			_modulate_targets.append({"node": _map_sprite, "orig": _map_sprite.modulate})

	if is_instance_valid(_map_visual) and _map_visual != _map_sprite and _map_visual is CanvasItem:
		_modulate_targets.append({"node": _map_visual, "orig": (_map_visual as CanvasItem).modulate})

	if is_instance_valid(_decoration_layer) and _decoration_layer != _map_visual and _decoration_layer != _map_sprite:
		_modulate_targets.append({"node": _decoration_layer, "orig": _decoration_layer.modulate})

	if is_instance_valid(_ground_layer):
		_ground_layer.use_fallback_tint = (_bloom_mat == null)


# =============================================================================
# CAMÉRA CINÉMATIQUE
# =============================================================================

func _update_camera_rig(dt: float) -> void:
	if not is_instance_valid(_camera):
		return

	_shake_strength = maxf(_shake_strength - dt * 14.0, 0.0)
	_shake_phase += dt * 42.0

	var target_pos: Vector2 = _cam_wide_pos
	var target_zoom: Vector2 = _cam_wide_zoom

	if _elapsed < 1.60:
		# Acte 1 : cadrage panoramique fluide sur toute l'île
		var u: float = _ease_in_out_cubic(clampf(_elapsed / 1.50, 0.0, 1.0))
		target_pos = _cam_start_pos.lerp(_cam_wide_pos, u)
		target_zoom = _cam_start_zoom.lerp(_cam_wide_zoom, u)
	elif _elapsed < ACT2_END:
		# Acte 2 : maintien majestueux avec léger souffle panoramique
		var u: float = (_elapsed - 1.60) / (ACT2_END - 1.60)
		var breath: float = sin(u * PI) * 0.03
		target_pos = _cam_wide_pos
		target_zoom = _cam_wide_zoom * (1.0 + breath)
	elif _elapsed < 5.70:
		# Début Acte 3 : léger zoom héroïque sur le hangar central
		var u: float = _ease_in_out_cubic(clampf((_elapsed - ACT2_END) / 0.90, 0.0, 1.0))
		target_pos = _cam_wide_pos.lerp(_cam_hero_pos, u)
		target_zoom = _cam_wide_zoom.lerp(_cam_hero_zoom, u)
	elif _elapsed < 6.60:
		# Arrivée du Gundam Héros Central
		target_pos = _cam_hero_pos
		target_zoom = _cam_hero_zoom
	elif _elapsed < 7.65:
		# Dézoom épique pour révéler les 4 Ailiers en formation autour de l'île
		var u: float = _ease_in_out_cubic(clampf((_elapsed - 6.60) / 1.05, 0.0, 1.0))
		target_pos = _cam_hero_pos.lerp(_cam_wide_pos, u)
		target_zoom = _cam_hero_zoom.lerp(_cam_wide_zoom, u)
	else:
		# Climax et pose finale panoramique
		target_pos = _cam_wide_pos
		target_zoom = _cam_wide_zoom

	_camera.position = target_pos
	_camera.zoom = target_zoom

	if _shake_strength > 0.05:
		var inv_z: float = 1.0 / maxf(_camera.zoom.x, 0.3)
		var sx: float = (sin(_shake_phase * 1.17) + cos(_shake_phase * 2.31) * 0.45) * 0.68
		var sy: float = (cos(_shake_phase * 1.43) + sin(_shake_phase * 2.07) * 0.45) * 0.68
		_camera.offset = Vector2(sx, sy) * _shake_strength * minf(inv_z, 1.6)
	else:
		_camera.offset = Vector2.ZERO


# =============================================================================
# CHORÉGRAPHIE DES 3 ACTES
# =============================================================================

func _update_acts(dt: float) -> void:
	# 1. Progression continue du shader lumineux de l'île
	var bloom_u: float = _ease_out_cubic(clampf(_elapsed / 1.95, 0.0, 1.0))
	var wave_u: float = _ease_out_cubic(clampf(_elapsed / 2.05, 0.0, 1.0))
	var shimmer_u: float = 0.55 + 0.45 * sin(_elapsed * 2.4)
	if _elapsed < 2.20:
		shimmer_u = lerpf(0.25, 1.0, sin(clampf(_elapsed / 2.20, 0.0, 1.0) * PI))
	else:
		shimmer_u = 0.65 + 0.25 * sin(_elapsed * 2.8)

	if _bloom_mat != null:
		_bloom_mat.set_shader_parameter("bloom_amount", bloom_u)
		_bloom_mat.set_shader_parameter("wave_radius", lerpf(0.02, 1.85, wave_u))
		_bloom_mat.set_shader_parameter("shimmer_intensity", clampf(shimmer_u, 0.0, 1.0))
		_bloom_mat.set_shader_parameter("time_phase", _elapsed)

	var warm_tint: Color = Color.WHITE.lerp(Color(1.06, 1.08, 0.96, 1.0), bloom_u)
	for entry: Dictionary in _modulate_targets:
		var target_node: Variant = entry.get("node", null)
		if is_instance_valid(target_node) and target_node is CanvasItem:
			var orig_col: Color = entry["orig"] as Color
			(target_node as CanvasItem).modulate = orig_col * warm_tint

	if is_instance_valid(_ground_layer):
		_ground_layer.bloom_progress = bloom_u

	# 2. Bandes cinématiques, faisceaux solaires & speedlines
	if is_instance_valid(_overlay_ctrl):
		var bar_in: float = _ease_out_cubic(clampf(_elapsed / 0.42, 0.0, 1.0))
		var bar_out: float = 1.0 - _ease_in_out_cubic(clampf((_elapsed - 8.85) / 0.58, 0.0, 1.0))
		_overlay_ctrl.letterbox_ratio = minf(bar_in, bar_out)
		_overlay_ctrl.banner_alpha = minf(bar_in, 1.0 - clampf((_elapsed - 8.75) / 0.55, 0.0, 1.0))
		_overlay_ctrl.sunbeam_sweep = clampf(_elapsed / 2.35, 0.0, 1.0)
		_overlay_ctrl.sunbeam_alpha = sin(clampf(_elapsed / 2.40, 0.0, 1.0) * PI) * 0.92
		var speed_u: float = 0.0
		if _elapsed >= 7.85 and _elapsed <= 9.15:
			speed_u = sin(clampf((_elapsed - 7.85) / 1.30, 0.0, 1.0) * PI)
		elif _elapsed >= 6.12 and _elapsed <= 6.85:
			speed_u = sin(clampf((_elapsed - 6.12) / 0.73, 0.0, 1.0) * PI) * 0.65
		_overlay_ctrl.speedlines_alpha = speed_u

	# 3. Rebond joyeux des bâtiments existants (Acte 1)
	_update_existing_buildings_joy()

	# 4. Pétales dorés & particules de soleil continues
	_petal_accum += dt * (18.0 if _elapsed < ACT2_END else 13.0)
	while _petal_accum >= 1.0:
		_petal_accum -= 1.0
		if is_instance_valid(_air_layer):
			var sp: Vector2 = _pick_random_island_point()
			_air_layer.spawn_petal(
				sp + Vector2(0.0, _rng.randf_range(-10.0, 20.0)),
				Vector2(_rng.randf_range(-16.0, 22.0), _rng.randf_range(-44.0, -20.0)),
				_rng.randf_range(3.2, 6.2),
				_rng.randf_range(1.6, 2.8),
				COL_GOLD if _rng.randf() < 0.55 else (COL_BLOSSOM if _rng.randf() < 0.5 else COL_EMERALD_LIGHT)
			)

	# 5. Transition Acte 2 : L'Île Parfaite
	if _elapsed >= ACT1_END:
		if not _act2_started:
			_act2_started = true
			if is_instance_valid(_overlay_ctrl):
				_overlay_ctrl.set_banner("UTOPIE PARFAITE ATTEINTE", COL_EMERALD_LIGHT)
				_overlay_ctrl.trigger_flash(Color(0.95, 1.0, 0.85, 0.28), 0.36)
		_update_act2_utopia(dt)

	# 6. Transition Acte 3 : L'Avènement des Gundams
	if _elapsed >= ACT2_END:
		if not _act3_started:
			_act3_started = true
			_shake_strength = maxf(_shake_strength, 5.5)
			if is_instance_valid(_overlay_ctrl):
				_overlay_ctrl.set_banner("DÉPLOIEMENT DES GUNDAMS GARDIENS !", COL_CYAN)
				_overlay_ctrl.trigger_flash(Color(0.68, 0.96, 1.0, 0.42), 0.42)
		_update_act3_gundams(dt)


func _update_existing_buildings_joy() -> void:
	for rec: Dictionary in _building_anim_records:
		var bld_var: Variant = rec["building"]
		if not is_instance_valid(bld_var) or not (bld_var is Node2D):
			continue
		var bld: Node2D = bld_var as Node2D
		var t0: float = float(rec["start_t"])
		var orig_scale: Vector2 = rec["orig_scale"] as Vector2
		var orig_pos: Vector2 = rec["orig_pos"] as Vector2
		var orig_mod: Color = rec["orig_mod"] as Color

		if _elapsed < t0:
			continue

		var u: float = clampf((_elapsed - t0) / 0.58, 0.0, 1.0)
		if not bool(rec["sparkled"]):
			rec["sparkled"] = true
			if is_instance_valid(_air_layer):
				var p: Vector2 = rec["pos"] as Vector2
				for k: int in range(5):
					var a: float = TAU * float(k) / 5.0 + _rng.randf_range(-0.2, 0.2)
					_air_layer.spawn_sparkle(
						p + Vector2(cos(a) * 16.0, sin(a) * 10.0 - 12.0),
						Vector2(cos(a) * 42.0, sin(a) * 28.0 - 38.0),
						_rng.randf_range(5.5, 9.5),
						_rng.randf_range(0.45, 0.72),
						COL_GOLD
					)

		if u < 1.0:
			var hop: float = sin(u * PI)
			var stretch: float = sin(u * PI * 2.0) * (1.0 - u) * 0.14
			bld.scale = orig_scale * Vector2(1.0 - stretch * 0.65, 1.0 + stretch)
			bld.position = orig_pos + Vector2(0.0, -hop * 14.0)
			bld.modulate = orig_mod.lerp(Color(1.22, 1.18, 0.96, orig_mod.a), hop * 0.65)
		else:
			bld.scale = orig_scale
			bld.position = orig_pos
			bld.modulate = orig_mod


func _update_act2_utopia(dt: float) -> void:
	# Pop festif des monuments utopiques
	for lm: Dictionary in _landmarks:
		var pop_t: float = float(lm["pop_t"])
		if not bool(lm["popped"]) and _elapsed >= pop_t:
			lm["popped"] = true
			var kind: String = String(lm["kind"])
			var pos: Vector2 = lm["pos"] as Vector2
			if kind != "tree":
				_play_sfx("place", _rng.randf_range(1.15, 1.65), -7.5)
			if is_instance_valid(_air_layer):
				var star_n: int = 5 if kind != "tree" else 2
				for _i: int in range(star_n):
					var a: float = _rng.randf_range(0.0, TAU)
					_air_layer.spawn_sparkle(
						pos + Vector2(0.0, -24.0),
						Vector2(cos(a) * _rng.randf_range(28.0, 74.0), _rng.randf_range(-78.0, -24.0)),
						_rng.randf_range(5.0, 9.5),
						_rng.randf_range(0.42, 0.78),
						COL_GOLD if _rng.randf() < 0.6 else COL_CYAN
					)
				if kind != "tree":
					for _j: int in range(4):
						_air_layer.spawn_confetti(
							pos + Vector2(_rng.randf_range(-20.0, 20.0), -34.0),
							Vector2(_rng.randf_range(-52.0, 52.0), _rng.randf_range(-95.0, -45.0)),
							CONFETTI_COLORS[_rng.randi_range(0, CONFETTI_COLORS.size() - 1)],
							_rng.randf_range(1.1, 1.8)
						)

	# Pop des monorails
	for mr: Dictionary in _monorails:
		if not bool(mr["popped"]) and _elapsed >= float(mr["pop_t"]):
			mr["popped"] = true
			_play_sfx("select", 1.55, -5.5)

	# Confettis festifs en pluie douce sur la fin de l'Acte 2
	if _elapsed >= 3.10 and _elapsed <= 4.75 and is_instance_valid(_air_layer):
		_confetti_accum += dt * 16.0
		while _confetti_accum >= 1.0:
			_confetti_accum -= 1.0
			var cp: Vector2 = _pick_random_island_point() + Vector2(0.0, -140.0)
			_air_layer.spawn_confetti(
				cp,
				Vector2(_rng.randf_range(-28.0, 28.0), _rng.randf_range(28.0, 62.0)),
				CONFETTI_COLORS[_rng.randi_range(0, CONFETTI_COLORS.size() - 1)],
				_rng.randf_range(1.6, 2.5)
			)


func _update_act3_gundams(dt: float) -> void:
	# 1. Ouverture des hangars & jets de vapeur blanche
	for h: Dictionary in _hangars:
		var ot: float = float(h["open_t"])
		if _elapsed >= ot:
			var ou: float = _ease_out_cubic(clampf((_elapsed - ot) / 0.62, 0.0, 1.0))
			h["open_u"] = ou
			var beam_in: float = clampf((_elapsed - (ot + 0.15)) / 0.45, 0.0, 1.0)
			var beam_fade: float = 1.0 - clampf((_elapsed - 8.35) / 0.85, 0.0, 1.0)
			h["beam_u"] = beam_in * lerpf(0.35, 1.0, beam_fade)

	# Jets de vapeur cartoon sortant des hangars
	if _elapsed >= 4.92 and _elapsed <= 7.55 and is_instance_valid(_air_layer):
		var steam_rate: float = 28.0 if _elapsed < 6.45 else 16.0
		_steam_accum += dt * steam_rate
		while _steam_accum >= 1.0:
			_steam_accum -= 1.0
			var h_idx: int = 0 if (_elapsed < 6.50 or _rng.randf() < 0.45) else _rng.randi_range(1, _hangars.size() - 1)
			var h: Dictionary = _hangars[h_idx]
			if float(h["open_u"]) < 0.15:
				continue
			var hpos: Vector2 = h["pos"] as Vector2
			var hsize: Vector2 = h["size"] as Vector2
			var side: float = -1.0 if _rng.randf() < 0.5 else 1.0
			var ox: float = side * _rng.randf_range(hsize.x * 0.20, hsize.x * 0.52)
			_air_layer.spawn_steam(
				hpos + Vector2(ox, _rng.randf_range(-14.0, 14.0)),
				Vector2(side * _rng.randf_range(58.0, 145.0), _rng.randf_range(-62.0, -8.0)),
				_rng.randf_range(9.0, 16.0),
				_rng.randf_range(24.0, 42.0),
				_rng.randf_range(0.48, 0.88)
			)

	# 2. Animation des 5 Gundams
	for g: Dictionary in _gundams:
		var st: float = float(g["start_t"])
		var at: float = float(g["arrive_t"])
		var role: String = String(g["role"])

		if _elapsed < st:
			continue

		if not bool(g["launched"]):
			g["launched"] = true
			_shake_strength = maxf(_shake_strength, 6.2 if role == "hero" else 3.4)
			if is_instance_valid(_ground_layer):
				var lpos: Vector2 = g["launch_pos"] as Vector2
				_ground_layer.spawn_light_ring(lpos, 155.0 if role == "hero" else 95.0, 0.65, COL_CYAN, COL_GOLD)

		var u: float = clampf((_elapsed - st) / maxf(at - st, 0.1), 0.0, 1.0)

		if role == "hero":
			# Le Gundam Héros Central s'élève majestueusement de la baie hydraulique!
			var rise_u: float = _ease_out_cubic(u)
			g["rise_progress"] = rise_u
			var lpos: Vector2 = g["launch_pos"] as Vector2
			var epos: Vector2 = g["end_pos"] as Vector2
			g["pos"] = lpos.lerp(epos, rise_u)
			g["thrust_power"] = sin(u * PI) * 0.85
			g["tilt"] = 0.0

			# Flash iconique des yeux émeraude (*SHING!*)
			var eye_t: float = float(g["eye_t"])
			if not _hero_eye_flash_done and _elapsed >= eye_t:
				_hero_eye_flash_done = true
				_play_sfx("select", 2.05, -1.0)
				if is_instance_valid(_overlay_ctrl):
					_overlay_ctrl.trigger_flash(Color(0.75, 1.0, 0.92, 0.26), 0.24)
			if _elapsed >= eye_t:
				var eu: float = clampf((_elapsed - eye_t) / 0.58, 0.0, 1.0)
				g["eye_flash"] = sin(eu * PI)

			# Allumage dramatique du sabre laser rose!
			var saber_t: float = float(g["saber_t"])
			if not _hero_saber_done and _elapsed >= saber_t:
				_hero_saber_done = true
				_play_sfx("select", 1.72, -1.5)
				_shake_strength = maxf(_shake_strength, 4.0)
			if _elapsed >= saber_t:
				g["saber_ext"] = _ease_out_back(clampf((_elapsed - saber_t) / 0.34, 0.0, 1.0))
		else:
			# Ailiers : décollage vertical en courbe anime, traînées lumineuses & mise en formation!
			g["rise_progress"] = 1.0
			var lpos: Vector2 = g["launch_pos"] as Vector2
			var apex: Vector2 = g["apex_pos"] as Vector2
			var epos: Vector2 = g["end_pos"] as Vector2

			if u < 1.0:
				var cu: float = _ease_in_out_cubic(u)
				# Courbe de Bézier quadratique : baie -> apogée céleste -> poste de garde
				var p01: Vector2 = lpos.lerp(apex, cu)
				var p12: Vector2 = apex.lerp(epos, cu)
				var cur_p: Vector2 = p01.lerp(p12, cu)
				var prev_p: Vector2 = g["pos"] as Vector2
				g["pos"] = cur_p

				var vel_dir: Vector2 = cur_p - prev_p
				if vel_dir.length_squared() > 0.25:
					g["tilt"] = clampf(vel_dir.x * 0.022, -0.34, 0.34)
				g["thrust_power"] = lerpf(1.35, 0.65, u)

				# Enregistrement de la traînée aérienne & poussière d'étoiles
				var trail: PackedVector2Array = g["trail"] as PackedVector2Array
				if trail.is_empty() or trail[trail.size() - 1].distance_to(cur_p) > 8.0:
					trail.append(cur_p + Vector2(0.0, 18.0))
					if trail.size() > 26:
						trail.remove_at(0)
					g["trail"] = trail

				if is_instance_valid(_air_layer) and _rng.randf() < 0.55:
					_air_layer.spawn_sparkle(
						cur_p + Vector2(_rng.randf_range(-10.0, 10.0), 20.0),
						Vector2(_rng.randf_range(-20.0, 20.0), _rng.randf_range(12.0, 42.0)),
						_rng.randf_range(4.0, 7.5),
						_rng.randf_range(0.35, 0.62),
						g["saber_color"] as Color
					)
			else:
				if not bool(g["arrived"]):
					g["arrived"] = true
					if is_instance_valid(_air_layer):
						for _k: int in range(6):
							var a: float = _rng.randf_range(0.0, TAU)
							_air_layer.spawn_sparkle(
								epos + Vector2(0.0, -30.0),
								Vector2(cos(a), sin(a)) * _rng.randf_range(35.0, 88.0),
								_rng.randf_range(5.5, 9.5),
								_rng.randf_range(0.45, 0.72),
								COL_GOLD
							)
				var hover_y: float = sin(_elapsed * 3.1 + float(g["hover_phase"])) * float(g["hover_amp"])
				g["pos"] = epos + Vector2(0.0, hover_y)
				g["tilt"] = lerpf(float(g["tilt"]), 0.0, clampf(dt * 8.0, 0.0, 1.0))
				g["thrust_power"] = 0.55 if float(g["hover_amp"]) > 5.0 else 0.12

				# Effacement doux de la traînée après l'arrivée
				var trail: PackedVector2Array = g["trail"] as PackedVector2Array
				if trail.size() > 0 and _rng.randf() < dt * 28.0:
					trail.remove_at(0)
					g["trail"] = trail

			var saber_t: float = float(g["saber_t"])
			if _elapsed >= saber_t:
				g["saber_ext"] = _ease_out_back(clampf((_elapsed - saber_t) / 0.30, 0.0, 1.0))

			var eye_t: float = float(g["eye_t"])
			if _elapsed >= eye_t:
				var eu: float = clampf((_elapsed - eye_t) / 0.45, 0.0, 1.0)
				g["eye_flash"] = sin(eu * PI)

			if bool(g["has_wings"]):
				var wt: float = float(g["wings_t"])
				if _elapsed >= wt:
					g["wings_ext"] = _ease_out_back(clampf((_elapsed - wt) / 0.52, 0.0, 1.0))

	# 3. Apogée héroïque (t = 8.05s) : éclat solaire, confettis dorés & éclats sur tous les Gundams
	if not _climax_burst_done and _elapsed >= 8.05:
		_climax_burst_done = true
		_shake_strength = maxf(_shake_strength, 5.0)
		if is_instance_valid(_overlay_ctrl):
			_overlay_ctrl.trigger_flash(Color(1.0, 0.96, 0.78, 0.48), 0.52)
		if is_instance_valid(_ground_layer):
			_ground_layer.spawn_light_ring(_island_center, maxf(_island_rect.size.x, _island_rect.size.y) * 0.76, 1.25, COL_GOLD, COL_CYAN)
		if is_instance_valid(_air_layer):
			for _i: int in range(28):
				var cp: Vector2 = _pick_random_island_point() + Vector2(0.0, -160.0)
				_air_layer.spawn_confetti(
					cp,
					Vector2(_rng.randf_range(-55.0, 55.0), _rng.randf_range(35.0, 95.0)),
					CONFETTI_COLORS[_rng.randi_range(0, CONFETTI_COLORS.size() - 1)],
					_rng.randf_range(1.6, 2.8)
				)


func _update_visual_layers(dt: float) -> void:
	if is_instance_valid(_ground_layer):
		_ground_layer.step(dt, _elapsed)
	if is_instance_valid(_landmarks_layer):
		_landmarks_layer.step(dt, _elapsed)
	if is_instance_valid(_mecha_layer):
		_mecha_layer.step(dt, _elapsed)
	if is_instance_valid(_air_layer):
		_air_layer.step(dt)
	if is_instance_valid(_overlay_ctrl):
		_overlay_ctrl.step(dt, _elapsed)


func _update_ambient_aftermath(dt: float) -> void:
	# Animation douce maintenue en arrière-plan de l'écran de fin (sans jamais toucher la caméra)
	var t_now: float = TOTAL_DURATION + _idle_time
	if _bloom_mat != null:
		_bloom_mat.set_shader_parameter("time_phase", t_now)
		_bloom_mat.set_shader_parameter("shimmer_intensity", 0.62 + 0.18 * sin(t_now * 2.2))

	for g: Dictionary in _gundams:
		if String(g["role"]) == "wingman":
			var epos: Vector2 = g["end_pos"] as Vector2
			var hover_y: float = sin(t_now * 2.6 + float(g["hover_phase"])) * float(g["hover_amp"])
			g["pos"] = epos + Vector2(0.0, hover_y)
			g["eye_flash"] = 0.0
			if (g["trail"] as PackedVector2Array).size() > 0:
				g["trail"] = PackedVector2Array()
		else:
			g["eye_flash"] = 0.0

	_petal_accum += dt * 7.5
	while _petal_accum >= 1.0:
		_petal_accum -= 1.0
		if is_instance_valid(_air_layer):
			var sp: Vector2 = _pick_random_island_point()
			_air_layer.spawn_petal(
				sp,
				Vector2(_rng.randf_range(-12.0, 18.0), _rng.randf_range(-34.0, -16.0)),
				_rng.randf_range(3.0, 5.5),
				_rng.randf_range(1.8, 2.8),
				COL_GOLD if _rng.randf() < 0.6 else COL_EMERALD_LIGHT
			)

	if is_instance_valid(_ground_layer):
		_ground_layer.step(dt, t_now)
	if is_instance_valid(_landmarks_layer):
		_landmarks_layer.step(dt, t_now)
	if is_instance_valid(_mecha_layer):
		_mecha_layer.step(dt, t_now)
	if is_instance_valid(_air_layer):
		_air_layer.step(dt)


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
# GESTION AUDIO (SÉCURISÉE EN MODE HEADLESS)
# =============================================================================

func _update_scheduled_chimes() -> void:
	while _next_chime_idx < CHIME_SCHEDULE.size():
		var item: Dictionary = CHIME_SCHEDULE[_next_chime_idx]
		if _elapsed >= float(item["t"]):
			_play_sfx(String(item["kind"]), float(item["pitch"]), float(item["db"]))
			_next_chime_idx += 1
		else:
			break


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
# FIN DE SÉQUENCE (L'ÎLE UTOPIQUE & LES GUNDAMS RESTENT VISIBLES!)
# =============================================================================

func _finish_sequence() -> void:
	if _is_finished:
		return
	_is_finished = true
	_is_playing = false
	_idle_alive = true

	# Figer l'état utopique complet (tous les monuments & les 5 Gundams en pose héroïque)
	if _bloom_mat != null:
		_bloom_mat.set_shader_parameter("bloom_amount", 1.0)
		_bloom_mat.set_shader_parameter("wave_radius", 2.0)
		_bloom_mat.set_shader_parameter("shimmer_intensity", 0.65)

	for g: Dictionary in _gundams:
		g["launched"] = true
		g["arrived"] = true
		g["rise_progress"] = 1.0
		g["pos"] = g["end_pos"]
		g["tilt"] = 0.0
		g["saber_ext"] = 1.0
		g["eye_flash"] = 0.0
		g["trail"] = PackedVector2Array()
		if bool(g["has_wings"]):
			g["wings_ext"] = 1.0

	for h: Dictionary in _hangars:
		h["open_u"] = 1.0
		h["beam_u"] = 0.35

	# Retirer la surcouche transitoire (bandes/bannière/flash) pour laisser l'écran final net
	_detach_and_free(_overlay_layer)
	_overlay_layer = null
	_overlay_ctrl = null

	_cleanup_active_sfx()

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


static func _ease_out_back(t: float) -> float:
	var c1: float = 1.70158
	var c3: float = c1 + 1.0
	var x: float = clampf(t, 0.0, 1.0) - 1.0
	return 1.0 + c3 * x * x * x + c1 * x * x


# =============================================================================
# COUCHE 1 : SOL DORÉ, ONDES LUMINEUSES & HANGARS MÉCANIQUES DE LANCEMENT
# =============================================================================

class _BloomGroundLayer extends Node2D:
	var bloom_progress: float = 0.0
	var use_fallback_tint: bool = false

	var _island_poly: PackedVector2Array = PackedVector2Array()
	var _island_center: Vector2 = Vector2.ZERO
	var _hangars: Array[Dictionary] = []
	var _rings: Array[Dictionary] = []
	var _time: float = 0.0

	func setup(island_poly: PackedVector2Array, center: Vector2, hangars: Array[Dictionary]) -> void:
		_island_poly = island_poly
		_island_center = center
		_hangars = hangars

	func spawn_light_ring(pos: Vector2, max_r: float, dur: float, outer_col: Color, inner_col: Color) -> void:
		_rings.append({
			"pos": pos,
			"max_r": max_r,
			"dur": maxf(dur, 0.1),
			"age": 0.0,
			"outer": outer_col,
			"inner": inner_col
		})

	func step(dt: float, elapsed: float) -> void:
		_time = elapsed
		for i: int in range(_rings.size() - 1, -1, -1):
			var r: Dictionary = _rings[i]
			r["age"] = float(r["age"]) + dt
			if float(r["age"]) >= float(r["dur"]):
				_rings.remove_at(i)
		queue_redraw()

	func _draw() -> void:
		if use_fallback_tint and bloom_progress > 0.01 and _island_poly.size() >= 3:
			draw_colored_polygon(_island_poly, Color(0.28, 0.88, 0.45, 0.22 * bloom_progress))

		# Ondes lumineuses dorées / émeraude qui parcourent l'île
		for r: Dictionary in _rings:
			var u: float = clampf(float(r["age"]) / float(r["dur"]), 0.0, 1.0)
			var ease_u: float = 1.0 - pow(1.0 - u, 3.0)
			var rad: float = lerpf(16.0, float(r["max_r"]), ease_u)
			var alpha: float = (1.0 - u) * 0.85
			var oc: Color = r["outer"] as Color
			var ic: Color = r["inner"] as Color
			oc.a = alpha
			ic.a = alpha * 0.72
			var thick: float = lerpf(18.0, 4.0, u)
			draw_arc(r["pos"] as Vector2, rad, 0.0, TAU, 72, oc, thick, true)
			draw_arc(r["pos"] as Vector2, maxf(rad - thick * 0.6, 2.0), 0.0, TAU, 72, ic, thick * 0.45, true)

		# Hangars & catapultes mécaniques (Acte 3)
		for h: Dictionary in _hangars:
			var open_u: float = float(h["open_u"])
			if open_u <= 0.005:
				continue
			_draw_hangar_bay(h)

	func _draw_hangar_bay(h: Dictionary) -> void:
		var pos: Vector2 = h["pos"] as Vector2
		var sz: Vector2 = h["size"] as Vector2
		var open_u: float = float(h["open_u"])
		var beam_u: float = float(h["beam_u"])
		var accent: Color = h["accent"] as Color
		var is_hero: bool = bool(h["is_hero"])

		var appear: float = clampf(open_u * 2.4, 0.0, 1.0)
		var hw: float = sz.x * 0.5 * appear
		var hh: float = sz.y * 0.5 * appear

		# Ombre de fondation
		var shadow_rect := Rect2(pos.x - hw - 6.0, pos.y - hh - 3.0, (hw + 6.0) * 2.0, (hh + 5.0) * 2.0)
		draw_rect(shadow_rect, Color(0.06, 0.10, 0.18, 0.38 * appear), true)

		# Cadre métallique extérieur biseauté
		var bevel: float = 11.0 if is_hero else 7.0
		var outer_poly := PackedVector2Array([
			pos + Vector2(-hw + bevel, -hh),
			pos + Vector2(hw - bevel, -hh),
			pos + Vector2(hw, -hh + bevel),
			pos + Vector2(hw, hh - bevel),
			pos + Vector2(hw - bevel, hh),
			pos + Vector2(-hw + bevel, hh),
			pos + Vector2(-hw, hh - bevel),
			pos + Vector2(-hw, -hh + bevel)
		])
		draw_colored_polygon(outer_poly, Color("#3B4A66"))
		draw_polyline(outer_poly + PackedVector2Array([outer_poly[0]]), Color("#162338"), 2.4, true)

		# Rayures de sécurité or & blanc sur la bordure supérieure et inférieure
		var stripe_n: int = 8 if is_hero else 5
		var inner_x0: float = pos.x - hw + bevel + 4.0
		var inner_x1: float = pos.x + hw - bevel - 4.0
		var step_w: float = (inner_x1 - inner_x0) / float(stripe_n)
		for i: int in range(stripe_n):
			var scol: Color = Color("#FFD43B") if (i % 2 == 0) else Color("#F7FAFF")
			draw_rect(Rect2(inner_x0 + float(i) * step_w, pos.y - hh + 2.5, step_w - 1.5, 4.5), scol, true)
			draw_rect(Rect2(inner_x0 + float(i) * step_w, pos.y + hh - 7.0, step_w - 1.5, 4.5), scol, true)

		# Fosse intérieure lumineuse (réacteur cyan/or)
		var pit_rect := Rect2(pos.x - hw + 10.0, pos.y - hh + 9.0, maxf((hw - 10.0) * 2.0, 4.0), maxf((hh - 9.0) * 2.0, 4.0))
		draw_rect(pit_rect, Color("#10243E"), true)
		var glow_pulse: float = 0.72 + 0.28 * sin(_time * 7.5 + pos.x * 0.05)
		var inner_glow := Color(accent.r, accent.g, accent.b, 0.55 * open_u * glow_pulse)
		draw_rect(pit_rect.grow(-3.0), inner_glow, true)
		draw_rect(pit_rect.grow(-8.0), Color(0.85, 0.99, 1.0, 0.62 * open_u * glow_pulse), true)

		# Portes blindées coulissantes qui s'écartent à gauche et à droite
		var door_w: float = pit_rect.size.x * 0.5 * (1.0 - open_u * 0.88)
		if door_w > 1.5:
			var left_door := Rect2(pit_rect.position.x, pit_rect.position.y, door_w, pit_rect.size.y)
			var right_door := Rect2(pit_rect.end.x - door_w, pit_rect.position.y, door_w, pit_rect.size.y)
			draw_rect(left_door, Color("#607394"), true)
			draw_rect(right_door, Color("#607394"), true)
			draw_rect(left_door, Color("#162338"), false, 1.8)
			draw_rect(right_door, Color("#162338"), false, 1.8)

		# Balises lumineuses d'angle
		var beacon_col := Color(accent.r, accent.g, accent.b, 0.95)
		for cx: float in [-hw + 6.0, hw - 6.0]:
			for cy: float in [-hh + 6.0, hh - 6.0]:
				draw_circle(pos + Vector2(cx, cy), 3.4, beacon_col)

		# Colonne d'énergie verticale jaillissant vers le ciel
		if beam_u > 0.02:
			var beam_h: float = (420.0 if is_hero else 290.0) * beam_u
			var bw: float = pit_rect.size.x * 0.44
			var outer_beam := PackedVector2Array([
				Vector2(pos.x - bw, pos.y),
				Vector2(pos.x - bw * 1.38, pos.y - beam_h),
				Vector2(pos.x + bw * 1.38, pos.y - beam_h),
				Vector2(pos.x + bw, pos.y)
			])
			draw_colored_polygon(outer_beam, Color(accent.r, accent.g, accent.b, 0.20 * beam_u))
			var core_beam := PackedVector2Array([
				Vector2(pos.x - bw * 0.48, pos.y),
				Vector2(pos.x - bw * 0.62, pos.y - beam_h * 0.92),
				Vector2(pos.x + bw * 0.62, pos.y - beam_h * 0.92),
				Vector2(pos.x + bw * 0.48, pos.y)
			])
			draw_colored_polygon(core_beam, Color(0.95, 0.99, 1.0, 0.34 * beam_u))


# =============================================================================
# COUCHE 2 : MONUMENTS UTOPIQUES FLAT-VECTOR (TOURS, DÔMES, ÉOLIENNES, MONORAIL)
# =============================================================================

class _UtopiaLandmarksLayer extends Node2D:
	var _landmarks: Array[Dictionary] = []
	var _monorails: Array[Dictionary] = []
	var _time: float = 0.0

	func setup(landmarks: Array[Dictionary], monorails: Array[Dictionary]) -> void:
		_landmarks = landmarks
		_monorails = monorails

	func step(_dt: float, elapsed: float) -> void:
		_time = elapsed
		queue_redraw()

	func _draw() -> void:
		# 1. Arches de monorail solaire
		for mr: Dictionary in _monorails:
			var pt: float = float(mr["pop_t"])
			if _time < pt:
				continue
			var u: float = clampf((_time - pt) / 0.55, 0.0, 1.0)
			_draw_monorail(mr, _ease_out_back_local(u))

		# 2. Monuments triés en Y
		for lm: Dictionary in _landmarks:
			var pt: float = float(lm["pop_t"])
			if _time < pt:
				continue
			var u: float = clampf((_time - pt) / 0.52, 0.0, 1.0)
			var pop: float = _ease_out_back_local(u)
			if pop <= 0.01:
				continue
			var pos: Vector2 = lm["pos"] as Vector2
			var sc: float = float(lm["scale"]) * pop
			var kind: String = String(lm["kind"])
			var variant: int = int(lm["variant"])
			var phase: float = float(lm["phase"])

			match kind:
				"tower":
					_draw_eco_tower(pos, sc, variant)
				"dome":
					_draw_geodesic_dome(pos, sc, variant)
				"turbine":
					_draw_wind_turbine(pos, sc, phase)
				"fountain":
					_draw_fountain(pos, sc, phase)
				_:
					_draw_blossom_tree(pos, sc, variant, phase)

	func _draw_eco_tower(pos: Vector2, sc: float, variant: int) -> void:
		var w: float = (46.0 if variant != 1 else 54.0) * sc
		var h: float = (108.0 if variant == 0 else (126.0 if variant == 1 else 96.0)) * sc
		var outline := Color("#162338")

		# Ombre elliptique au sol
		_draw_ellipse(pos + Vector2(4.0 * sc, 4.0 * sc), Vector2(w * 0.68, 10.0 * sc), Color(0.08, 0.22, 0.14, 0.26))

		# Socle crème + jardin bas
		var base_rect := Rect2(pos.x - w * 0.56, pos.y - 12.0 * sc, w * 1.12, 14.0 * sc)
		draw_rect(base_rect, Color("#FFF9EB"), true)
		draw_rect(base_rect, outline, false, 2.0)

		# Corps principal blanc nacré + face ombrée bleu glacier
		var body_rect := Rect2(pos.x - w * 0.48, pos.y - h, w * 0.96, h - 10.0 * sc)
		draw_rect(body_rect, Color("#F7FAFF"), true)
		draw_rect(Rect2(pos.x + w * 0.14, pos.y - h, w * 0.34, h - 10.0 * sc), Color("#CFDDF0"), true)

		# Baies vitrées cyan réfléchissantes (étages)
		var floors: int = 5 if variant != 2 else 4
		var floor_h: float = (h - 24.0 * sc) / float(floors)
		for f: int in range(floors):
			var fy: float = pos.y - 16.0 * sc - float(f + 1) * floor_h + 4.0 * sc
			var win_rect := Rect2(pos.x - w * 0.40, fy, w * 0.80, floor_h * 0.56)
			draw_rect(win_rect, Color("#3CCDF2"), true)
			# Reflet solaire oblique blanc sur le verre
			var sheen := PackedVector2Array([
				win_rect.position + Vector2(win_rect.size.x * 0.10, 0.0),
				win_rect.position + Vector2(win_rect.size.x * 0.32, 0.0),
				win_rect.position + Vector2(win_rect.size.x * 0.18, win_rect.size.y),
				win_rect.position + Vector2(0.0, win_rect.size.y)
			])
			draw_colored_polygon(sheen, Color(0.88, 0.99, 1.0, 0.65))
			draw_rect(win_rect, outline, false, 1.2)

			# Balcons végétalisés émeraude en cascade (un étage sur deux)
			if f % 2 == 1:
				var bal_y: float = fy + win_rect.size.y + 1.0
				draw_rect(Rect2(pos.x - w * 0.52, bal_y, w * 1.04, 4.5 * sc), Color("#FFD43B"), true)
				for b_i: int in range(4):
					var bx: float = lerpf(pos.x - w * 0.42, pos.x + w * 0.42, float(b_i) / 3.0)
					draw_circle(Vector2(bx, bal_y - 1.5 * sc), 4.6 * sc, Color("#23B86A"))
					draw_circle(Vector2(bx - 1.0 * sc, bal_y - 2.8 * sc), 2.8 * sc, Color("#6EE69D"))

		draw_rect(body_rect, outline, false, 2.2)

		# Couronne dorée & jardin suspendu sur le toit!
		var roof_y: float = pos.y - h
		draw_rect(Rect2(pos.x - w * 0.52, roof_y - 5.0 * sc, w * 1.04, 6.0 * sc), Color("#FFD43B"), true)
		draw_rect(Rect2(pos.x - w * 0.52, roof_y - 5.0 * sc, w * 1.04, 6.0 * sc), outline, false, 1.6)

		# Verrière + arbres sur le toit
		draw_circle(Vector2(pos.x - w * 0.24, roof_y - 10.0 * sc), 8.5 * sc, Color("#1D9B56"))
		draw_circle(Vector2(pos.x - w * 0.26, roof_y - 12.5 * sc), 5.5 * sc, Color("#6EE69D"))
		draw_circle(Vector2(pos.x + w * 0.24, roof_y - 9.0 * sc), 7.5 * sc, Color("#FF9EC4"))
		draw_circle(Vector2(pos.x + w * 0.22, roof_y - 11.5 * sc), 4.5 * sc, Color("#FFD1E4"))

		# Flèche solaire centrale
		var spire := PackedVector2Array([
			Vector2(pos.x - 10.0 * sc, roof_y - 5.0 * sc),
			Vector2(pos.x, roof_y - 26.0 * sc),
			Vector2(pos.x + 10.0 * sc, roof_y - 5.0 * sc)
		])
		draw_colored_polygon(spire, Color("#6CEEFF"))
		draw_polyline(spire + PackedVector2Array([spire[0]]), outline, 1.8, true)
		draw_circle(Vector2(pos.x, roof_y - 27.0 * sc), 3.4 * sc, Color("#FFD43B"))

	func _draw_geodesic_dome(pos: Vector2, sc: float, variant: int) -> void:
		var r: float = 42.0 * sc
		var outline := Color("#162338")

		_draw_ellipse(pos + Vector2(3.0 * sc, 5.0 * sc), Vector2(r * 1.12, r * 0.34), Color(0.08, 0.22, 0.14, 0.25))

		# Base circulaire en pierre crème + liseré doré
		_draw_ellipse(pos + Vector2(0.0, 2.0 * sc), Vector2(r * 1.04, r * 0.28), Color("#E8DFC8"))
		_draw_ellipse(pos, Vector2(r * 1.02, r * 0.25), Color("#FFF9EB"))

		# Parc intérieur miniature visible sous le verre!
		_draw_ellipse(pos - Vector2(0.0, 1.5 * sc), Vector2(r * 0.88, r * 0.19), Color("#26B86B"))
		draw_circle(pos + Vector2(-r * 0.36, -12.0 * sc), 9.0 * sc, Color("#1B9654"))
		draw_circle(pos + Vector2(-r * 0.38, -14.0 * sc), 5.5 * sc, Color("#6EE69D"))
		draw_circle(pos + Vector2(r * 0.30, -14.0 * sc), 10.5 * sc, Color("#23B86A") if variant == 0 else Color("#FF9EC4"))
		draw_circle(pos + Vector2(0.0, -18.0 * sc), 11.0 * sc, Color("#3AD17E"))

		# Coupole de verre turquoise translucide
		var dome_pts := PackedVector2Array()
		const STEPS: int = 20
		for i: int in range(STEPS + 1):
			var a: float = PI + (PI * float(i) / float(STEPS))
			dome_pts.append(pos + Vector2(cos(a) * r, sin(a) * r * 0.92))
		draw_colored_polygon(dome_pts, Color(0.32, 0.88, 0.98, 0.56))

		# Treillis géodésique triangulé
		var mid_ring: Array[Vector2] = []
		var top_pt: Vector2 = pos + Vector2(0.0, -r * 0.92)
		for i: int in range(5):
			var a: float = PI + (PI * (0.12 + 0.76 * float(i) / 4.0))
			mid_ring.append(pos + Vector2(cos(a) * r * 0.78, sin(a) * r * 0.56))
		for i: int in range(mid_ring.size()):
			var mp: Vector2 = mid_ring[i]
			draw_line(top_pt, mp, Color(0.95, 0.99, 1.0, 0.82), 1.6, true)
			var base_x: float = lerpf(-r * 0.88, r * 0.88, float(i) / 4.0)
			draw_line(mp, pos + Vector2(base_x, 0.0), Color(0.95, 0.99, 1.0, 0.75), 1.5, true)
			if i + 1 < mid_ring.size():
				draw_line(mp, mid_ring[i + 1], Color(0.95, 0.99, 1.0, 0.78), 1.5, true)

		# Reflet solaire brillant
		draw_arc(pos + Vector2(-r * 0.12, -r * 0.06), r * 0.72, PI * 1.16, PI * 1.46, 12, Color(1.0, 1.0, 1.0, 0.85), 4.2 * sc, true)
		draw_polyline(dome_pts, outline, 2.2, true)
		draw_line(pos + Vector2(-r, 0.0), pos + Vector2(r, 0.0), outline, 2.0, true)

	func _draw_wind_turbine(pos: Vector2, sc: float, phase: float) -> void:
		var mast_h: float = 96.0 * sc
		var outline := Color("#162338")
		var hub := Vector2(pos.x, pos.y - mast_h)

		_draw_ellipse(pos + Vector2(3.0 * sc, 2.5 * sc), Vector2(16.0 * sc, 5.5 * sc), Color(0.08, 0.22, 0.14, 0.24))

		# Socle + mât blanc fuselé
		var mast := PackedVector2Array([
			pos + Vector2(-6.5 * sc, 0.0),
			pos + Vector2(-2.6 * sc, -mast_h),
			pos + Vector2(2.6 * sc, -mast_h),
			pos + Vector2(6.5 * sc, 0.0)
		])
		draw_colored_polygon(mast, Color("#F7FAFF"))
		draw_line(pos + Vector2(1.0 * sc, -mast_h), pos + Vector2(4.5 * sc, 0.0), Color("#C9D6EA"), 2.4 * sc, true)
		draw_polyline(mast + PackedVector2Array([mast[0]]), outline, 1.8, true)

		# Bandes décoratives émeraude / or
		draw_rect(Rect2(pos.x - 4.8 * sc, pos.y - mast_h * 0.28, 9.6 * sc, 5.5 * sc), Color("#23B86A"), true)

		# 3 Pales en rotation continue!
		var spin: float = _time * 3.8 + phase
		var blade_len: float = 40.0 * sc
		for i: int in range(3):
			var a: float = spin + TAU * float(i) / 3.0
			var dir := Vector2(cos(a), sin(a))
			var perp := Vector2(-dir.y, dir.x)
			var b_poly := PackedVector2Array([
				hub + perp * (2.6 * sc),
				hub + dir * (blade_len * 0.28) + perp * (5.0 * sc),
				hub + dir * blade_len,
				hub + dir * (blade_len * 0.28) - perp * (2.2 * sc),
				hub - perp * (2.0 * sc)
			])
			draw_colored_polygon(b_poly, Color("#F7FAFF"))
			# Pointe rouge-corail ou dorée sur chaque pale
			var tip_poly := PackedVector2Array([
				hub + dir * (blade_len * 0.78) + perp * (2.0 * sc),
				hub + dir * blade_len,
				hub + dir * (blade_len * 0.78) - perp * (1.2 * sc)
			])
			draw_colored_polygon(tip_poly, Color("#FFD43B"))
			draw_polyline(b_poly + PackedVector2Array([b_poly[0]]), outline, 1.4, true)

		# Moyeu aérodynamique
		draw_circle(hub, 5.6 * sc, Color("#3BE3FF"))
		draw_arc(hub, 5.6 * sc, 0.0, TAU, 16, outline, 1.8, true)
		draw_circle(hub + Vector2(-1.4 * sc, -1.4 * sc), 2.0 * sc, Color.WHITE)

	func _draw_fountain(pos: Vector2, sc: float, phase: float) -> void:
		var r: float = 30.0 * sc
		var outline := Color("#162338")

		_draw_ellipse(pos + Vector2(2.0 * sc, 5.0 * sc), Vector2(r * 1.14, r * 0.48), Color(0.08, 0.22, 0.14, 0.22))
		_draw_ellipse(pos + Vector2(0.0, 2.0 * sc), Vector2(r * 1.06, r * 0.44), Color("#E8DFC8"))
		_draw_ellipse(pos, Vector2(r, r * 0.40), Color("#FFF9EB"))
		_draw_ellipse(pos, Vector2(r * 0.82, r * 0.31), Color("#2DC8F2"))

		# Ondes d'eau animées
		var ripple_u: float = fmod(_time * 1.4 + phase, 1.0)
		_draw_ellipse_outline(pos, Vector2(r * 0.75 * ripple_u, r * 0.28 * ripple_u), Color(1.0, 1.0, 1.0, (1.0 - ripple_u) * 0.8), 1.6)

		# Vasque centrale + jets d'eau en arche!
		draw_rect(Rect2(pos.x - 4.0 * sc, pos.y - 16.0 * sc, 8.0 * sc, 16.0 * sc), Color("#FFF9EB"), true)
		_draw_ellipse(pos + Vector2(0.0, -16.0 * sc), Vector2(12.0 * sc, 5.0 * sc), Color("#FFF9EB"))
		_draw_ellipse(pos + Vector2(0.0, -16.0 * sc), Vector2(9.0 * sc, 3.4 * sc), Color("#5EEAFF"))

		var jet_top := pos + Vector2(0.0, -34.0 * sc - sin(_time * 8.0 + phase) * 2.5 * sc)
		for side: float in [-1.0, 1.0]:
			var arc_pts := PackedVector2Array()
			for k: int in range(9):
				var t: float = float(k) / 8.0
				var x: float = pos.x + side * t * r * 0.68
				var y: float = lerpf(jet_top.y, pos.y, t * t) - sin(t * PI) * 8.0 * sc
				arc_pts.append(Vector2(x, y))
			draw_polyline(arc_pts, Color(0.84, 0.99, 1.0, 0.90), 2.6 * sc, true)
		draw_circle(jet_top, 4.5 * sc, Color(0.95, 1.0, 1.0, 0.95))
		_draw_ellipse_outline(pos, Vector2(r, r * 0.40), outline, 1.8)

	func _draw_blossom_tree(pos: Vector2, sc: float, variant: int, phase: float) -> void:
		var sway: float = sin(_time * 2.4 + phase) * 2.2 * sc
		var outline := Color("#162338")
		_draw_ellipse(pos + Vector2(2.0 * sc, 2.0 * sc), Vector2(14.0 * sc, 5.0 * sc), Color(0.08, 0.22, 0.14, 0.22))

		# Tronc
		draw_rect(Rect2(pos.x - 3.2 * sc, pos.y - 18.0 * sc, 6.4 * sc, 18.0 * sc), Color("#8C5A32"), true)
		draw_rect(Rect2(pos.x - 3.2 * sc, pos.y - 18.0 * sc, 6.4 * sc, 18.0 * sc), outline, false, 1.4)

		# Feuillage émeraude, cerisier rose ou doré
		var c_dark := Color("#168C4E")
		var c_main := Color("#28C772")
		var c_hi := Color("#7CF0A8")
		if variant == 1:
			c_dark = Color("#E56B9B")
			c_main = Color("#FF9EC4")
			c_hi = Color("#FFD9EA")
		elif variant == 2:
			c_dark = Color("#D98E14")
			c_main = Color("#FFD43B")
			c_hi = Color("#FFF4B8")

		var top := pos + Vector2(sway, -24.0 * sc)
		draw_circle(top + Vector2(-9.0 * sc, 3.0 * sc), 11.0 * sc, c_dark)
		draw_circle(top + Vector2(9.0 * sc, 3.0 * sc), 10.5 * sc, c_dark)
		draw_circle(top, 13.5 * sc, c_main)
		draw_circle(top + Vector2(-4.0 * sc, -4.5 * sc), 7.5 * sc, c_hi)
		draw_arc(top, 13.5 * sc, PI * 0.95, TAU * 1.05, 16, outline, 1.5, true)

	func _draw_monorail(mr: Dictionary, pop: float) -> void:
		if pop <= 0.02:
			return
		var p0: Vector2 = mr["p0"] as Vector2
		var p1: Vector2 = mr["p1"] as Vector2
		var arch_h: float = float(mr["arch_h"]) * pop
		var outline := Color("#162338")

		var pts := PackedVector2Array()
		const SEG: int = 18
		for i: int in range(SEG + 1):
			var t: float = float(i) / float(SEG)
			var pt: Vector2 = p0.lerp(p1, t)
			pt.y -= sin(t * PI) * arch_h + 18.0 * pop
			pts.append(pt)

		# Piliers élancés en arche
		for k: int in [0, 6, 12, 18]:
			var top_p: Vector2 = pts[k]
			var base_p: Vector2 = p0.lerp(p1, float(k) / float(SEG))
			draw_line(base_p, top_p, Color("#E8DFC8"), 6.5 * pop, true)
			draw_line(base_p, top_p, outline, 1.6, true)

		# Viaduc blanc + rail lumineux cyan
		draw_polyline(pts, outline, 10.5 * pop, true)
		draw_polyline(pts, Color("#F7FAFF"), 7.0 * pop, true)
		draw_polyline(pts, Color("#3BE3FF"), 2.4 * pop, true)

		# Train monorail futuriste glissant sur le rail!
		var train_t: float = 0.5 + 0.44 * sin(_time * float(mr["train_speed"]) * TAU + float(mr["train_phase"]) * TAU)
		var idx_f: float = train_t * float(SEG)
		var i0: int = clampi(int(floor(idx_f)), 0, SEG - 1)
		var i1: int = mini(i0 + 1, SEG)
		var frac: float = idx_f - float(i0)
		var t_pos: Vector2 = pts[i0].lerp(pts[i1], frac) + Vector2(0.0, -5.0)
		var t_dir: Vector2 = (pts[i1] - pts[i0]).normalized()
		var t_ang: float = t_dir.angle()

		draw_set_transform(t_pos, t_ang, Vector2(pop, pop))
		var train_poly := PackedVector2Array([
			Vector2(-24.0, -5.5),
			Vector2(18.0, -5.5),
			Vector2(27.0, 0.5),
			Vector2(22.0, 4.5),
			Vector2(-26.0, 4.5)
		])
		draw_colored_polygon(train_poly, Color("#F7FAFF"))
		draw_rect(Rect2(-18.0, -3.5, 32.0, 3.8), Color("#1E56C4"), true)
		draw_rect(Rect2(-18.0, 1.0, 38.0, 2.0), Color("#3BE3FF"), true)
		draw_polyline(train_poly + PackedVector2Array([train_poly[0]]), outline, 1.8, true)
		draw_circle(Vector2(25.0, 0.5), 3.2, Color("#FFD43B"))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _draw_ellipse(center: Vector2, radii: Vector2, col: Color) -> void:
		if radii.x <= 0.5 or radii.y <= 0.5:
			return
		var pts := PackedVector2Array()
		for i: int in range(20):
			var a: float = TAU * float(i) / 20.0
			pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
		draw_colored_polygon(pts, col)

	func _draw_ellipse_outline(center: Vector2, radii: Vector2, col: Color, width: float) -> void:
		if radii.x <= 0.5 or radii.y <= 0.5:
			return
		var pts := PackedVector2Array()
		for i: int in range(21):
			var a: float = TAU * float(i) / 20.0
			pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
		draw_polyline(pts, col, width, true)

	func _ease_out_back_local(t: float) -> float:
		var c1: float = 1.70158
		var c3: float = c1 + 1.0
		var x: float = clampf(t, 0.0, 1.0) - 1.0
		return 1.0 + c3 * x * x * x + c1 * x * x


# =============================================================================
# COUCHE 3 : L'ESCADRILLE DES GUNDAMS GARDIENS (FLAT-VECTOR HAUTE PRÉCISION)
# =============================================================================

class _GuardianMechaLayer extends Node2D:
	var _gundams: Array[Dictionary] = []
	var _time: float = 0.0

	func setup(gundams: Array[Dictionary]) -> void:
		_gundams = gundams

	func step(_dt: float, elapsed: float) -> void:
		_time = elapsed
		queue_redraw()

	func _draw() -> void:
		# 1. Traînées aériennes lumineuses derrière les Ailiers en vol
		for g: Dictionary in _gundams:
			if not bool(g["launched"]):
				continue
			var trail: PackedVector2Array = g["trail"] as PackedVector2Array
			if trail.size() >= 2:
				var sc: Color = g["saber_color"] as Color
				for i: int in range(trail.size() - 1):
					var frac: float = float(i + 1) / float(trail.size())
					var w_outer: float = lerpf(2.0, 12.0, frac)
					var w_inner: float = lerpf(1.0, 5.0, frac)
					draw_line(trail[i], trail[i + 1], Color(sc.r, sc.g, sc.b, 0.52 * frac), w_outer, true)
					draw_line(trail[i], trail[i + 1], Color(1.0, 0.99, 0.95, 0.85 * frac), w_inner, true)

		# 2. Dessiner d'abord les Ailiers, puis le Gundam Héros Central au premier plan!
		for g: Dictionary in _gundams:
			if bool(g["launched"]) and String(g["role"]) != "hero":
				_draw_gundam(g)

		for g: Dictionary in _gundams:
			if bool(g["launched"]) and String(g["role"]) == "hero":
				_draw_gundam(g)

	func _get_palette(style: String) -> Dictionary:
		match style:
			"commander":
				return {
					"armor": Color("#FFE066"),
					"armor_shade": Color("#E0A51A"),
					"torso": Color("#1A346B"),
					"torso_shade": Color("#0F2045"),
					"torso_hi": Color("#3D6AC4"),
					"accent": Color("#E02E38"),
					"accent_dark": Color("#991822"),
					"gold": Color("#FFF0A6"),
					"gold_shade": Color("#D99400"),
					"frame": Color("#323F57"),
					"eyes": Color("#3BE3FF"),
					"shield_bg": Color("#1A346B"),
					"shield_rim": Color("#FFE066")
				}
			"emerald":
				return {
					"armor": Color("#F7FAFF"),
					"armor_shade": Color("#C5DFD0"),
					"torso": Color("#1BAE66"),
					"torso_shade": Color("#117A47"),
					"torso_hi": Color("#5EE8A0"),
					"accent": Color("#189C5B"),
					"accent_dark": Color("#0F663B"),
					"gold": Color("#FFD43B"),
					"gold_shade": Color("#E09500"),
					"frame": Color("#2E4250"),
					"eyes": Color("#40FFBE"),
					"shield_bg": Color("#F7FAFF"),
					"shield_rim": Color("#1BAE66")
				}
			"freedom":
				return {
					"armor": Color("#F7FAFF"),
					"armor_shade": Color("#C6D4EC"),
					"torso": Color("#193878"),
					"torso_shade": Color("#0F234F"),
					"torso_hi": Color("#3E6FD1"),
					"accent": Color("#E02E38"),
					"accent_dark": Color("#991822"),
					"gold": Color("#FFD43B"),
					"gold_shade": Color("#E09500"),
					"frame": Color("#2C3952"),
					"eyes": Color("#48F7FF"),
					"shield_bg": Color("#F7FAFF"),
					"shield_rim": Color("#193878")
				}
			_:
				# Classic Hero RX-78 / Nu-Gundam palette
				return {
					"armor": Color("#F7FAFF"),
					"armor_shade": Color("#C8D6EA"),
					"torso": Color("#1E56C4"),
					"torso_shade": Color("#123682"),
					"torso_hi": Color("#4E8AF2"),
					"accent": Color("#E02E38"),
					"accent_dark": Color("#9E1924"),
					"gold": Color("#FFD43B"),
					"gold_shade": Color("#E09500"),
					"frame": Color("#36455E"),
					"eyes": Color("#3BF7B8"),
					"shield_bg": Color("#F7FAFF"),
					"shield_rim": Color("#E02E38")
				}

	func _draw_gundam(g: Dictionary) -> void:
		var pos: Vector2 = g["pos"] as Vector2
		var sc: float = float(g["scale"])
		var tilt: float = float(g["tilt"])
		var facing: float = float(g["facing"])
		var rise_p: float = clampf(float(g["rise_progress"]), 0.0, 1.0)
		var saber_ext: float = float(g["saber_ext"])
		var wings_ext: float = float(g["wings_ext"])
		var thrust: float = float(g["thrust_power"])
		var eye_flash: float = float(g["eye_flash"])
		var has_wings: bool = bool(g["has_wings"])
		var has_shield: bool = bool(g["has_shield"])
		var saber_col: Color = g["saber_color"] as Color
		var pal: Dictionary = _get_palette(String(g["style"]))

		var outline := Color("#152238")
		var armor: Color = pal["armor"] as Color
		var armor_sh: Color = pal["armor_shade"] as Color
		var torso_c: Color = pal["torso"] as Color
		var torso_sh: Color = pal["torso_shade"] as Color
		var torso_hi: Color = pal["torso_hi"] as Color
		var accent: Color = pal["accent"] as Color
		var accent_dk: Color = pal["accent_dark"] as Color
		var gold: Color = pal["gold"] as Color
		var gold_sh: Color = pal["gold_shade"] as Color
		var frame_c: Color = pal["frame"] as Color
		var eyes_c: Color = pal["eyes"] as Color

		# Légère respiration héroïque en pose finale
		var breathe: float = sin(_time * 3.4 + pos.x * 0.03) * 1.1
		var eff_scale := Vector2(sc * facing, sc * lerpf(0.18, 1.0, rise_p))

		# Ombre héroïque au sol pour les unités posées
		if float(g["hover_amp"]) <= 4.0 and rise_p > 0.35:
			var sh_pts := PackedVector2Array()
			for i: int in range(20):
				var a: float = TAU * float(i) / 20.0
				sh_pts.append(pos + Vector2(cos(a) * 32.0 * sc, 5.0 * sc + sin(a) * 9.0 * sc))
			draw_colored_polygon(sh_pts, Color(0.06, 0.12, 0.22, 0.32 * rise_p))

		draw_set_transform(pos, tilt, eff_scale)

		# =========================================================
		# 1. AILES DE LUMIÈRE STYLE FREEDOM (pour l'Ailier Ailé!)
		# =========================================================
		if has_wings and wings_ext > 0.02:
			_draw_freedom_wings(wings_ext, outline, armor, torso_c, gold, eyes_c)

		# =========================================================
		# 2. BACKPACK, TUYÈRES & POIGNÉES DE SABRES DORSALES
		# =========================================================
		# Tuyères vernier enflammées sous le backpack et les pieds
		if thrust > 0.04:
			var fl: float = (18.0 + 24.0 * thrust) * (0.88 + 0.22 * sin(_time * 52.0 + pos.x))
			for fx: float in [-13.0, 13.0]:
				_draw_thruster_plume(Vector2(fx, -4.0), fl * 0.92, 5.5, eyes_c)
				_draw_thruster_plume(Vector2(fx * 1.25, -56.0), fl * 0.72, 4.4, eyes_c)

		# Poignées de beam sabers dépassant en diagonale du backpack
		for side: float in [-1.0, 1.0]:
			var hilt := PackedVector2Array([
				Vector2(side * 12.0, -82.0 + breathe),
				Vector2(side * 22.0, -104.0 + breathe),
				Vector2(side * 26.0, -102.0 + breathe),
				Vector2(side * 16.0, -80.0 + breathe)
			])
			draw_colored_polygon(hilt, armor)
			draw_polyline(hilt + PackedVector2Array([hilt[0]]), outline, 1.3, true)

		# Corps du backpack
		var pack_rect := Rect2(-18.0, -86.0 + breathe, 36.0, 26.0)
		draw_rect(pack_rect, frame_c, true)
		draw_rect(pack_rect, outline, false, 1.6)

		# =========================================================
		# 3. JAMBES ÉVASÉES & PIEDS CRAMOISIS ICONIQUES
		# =========================================================
		for side: float in [-1.0, 1.0]:
			var hip_x: float = side * 9.5
			var foot_x: float = side * 14.5

			# Cuisse blindée blanche
			var thigh := PackedVector2Array([
				Vector2(hip_x - 5.5, -50.0),
				Vector2(hip_x + 5.5, -50.0),
				Vector2(foot_x + 4.8 * side * 0.2 + 5.2, -29.0),
				Vector2(foot_x + 4.8 * side * 0.2 - 5.2, -29.0)
			])
			draw_colored_polygon(thigh, armor if side < 0.0 else armor_sh)
			draw_polyline(thigh + PackedVector2Array([thigh[0]]), outline, 1.5, true)

			# Mollet évasé typique Gundam (silhouette trapézoïdale puissante!)
			var calf := PackedVector2Array([
				Vector2(foot_x - 5.5, -31.0),
				Vector2(foot_x + 5.5, -31.0),
				Vector2(foot_x + 9.2, -7.5),
				Vector2(foot_x - 7.8, -7.5)
			])
			draw_colored_polygon(calf, armor)
			var calf_shade := PackedVector2Array([
				Vector2(foot_x + 1.0, -31.0),
				Vector2(foot_x + 5.5, -31.0),
				Vector2(foot_x + 9.2, -7.5),
				Vector2(foot_x + 2.5, -7.5)
			])
			draw_colored_polygon(calf_shade, armor_sh)
			draw_polyline(calf + PackedVector2Array([calf[0]]), outline, 1.6, true)

			# Genouillère angulaire + détail doré
			var knee := PackedVector2Array([
				Vector2(foot_x - 4.4, -35.5),
				Vector2(foot_x + 4.4, -35.5),
				Vector2(foot_x + 5.2, -26.5),
				Vector2(foot_x, -24.5),
				Vector2(foot_x - 5.2, -26.5)
			])
			draw_colored_polygon(knee, armor)
			draw_rect(Rect2(foot_x - 2.3, -33.0, 4.6, 4.0), gold, true)
			draw_polyline(knee + PackedVector2Array([knee[0]]), outline, 1.4, true)

			# Protège-cheville blanc
			var ankle := PackedVector2Array([
				Vector2(foot_x - 7.2, -10.0),
				Vector2(foot_x + 7.6, -10.0),
				Vector2(foot_x + 9.0, -5.0),
				Vector2(foot_x - 8.5, -5.0)
			])
			draw_colored_polygon(ankle, armor)
			draw_polyline(ankle + PackedVector2Array([ankle[0]]), outline, 1.3, true)

			# Pied blindé cramoisi + semelle sombre
			var foot := PackedVector2Array([
				Vector2(foot_x - 8.5, -6.0),
				Vector2(foot_x + 8.5, -6.0),
				Vector2(foot_x + 11.5 * side + 5.0 * (1.0 - absf(side) * 0.5), 1.5),
				Vector2(foot_x - 9.0, 1.5)
			])
			if side < 0.0:
				foot = PackedVector2Array([
					Vector2(foot_x - 8.5, -6.0),
					Vector2(foot_x + 8.5, -6.0),
					Vector2(foot_x + 9.2, 1.5),
					Vector2(foot_x - 12.2, 1.5)
				])
			else:
				foot = PackedVector2Array([
					Vector2(foot_x - 8.5, -6.0),
					Vector2(foot_x + 8.5, -6.0),
					Vector2(foot_x + 12.2, 1.5),
					Vector2(foot_x - 9.2, 1.5)
				])
			draw_colored_polygon(foot, accent)
			draw_rect(Rect2(foot_x - 9.5, 0.2, 19.0, 2.4), frame_c, true)
			draw_polyline(foot + PackedVector2Array([foot[0]]), outline, 1.6, true)

		# =========================================================
		# 4. TAILLE & JUPES BLINDÉES AVEC EMBLÈME "V" DORÉ
		# =========================================================
		# Abdomen mécanique sombre
		draw_rect(Rect2(-9.5, -63.0 + breathe, 19.0, 10.0), frame_c, true)
		draw_rect(Rect2(-9.5, -63.0 + breathe, 19.0, 10.0), outline, false, 1.4)

		# Jupes latérales & frontales blanches avec carrés jaunes
		for side: float in [-1.0, 1.0]:
			var skirt := PackedVector2Array([
				Vector2(side * 4.5, -55.0 + breathe),
				Vector2(side * 19.0, -54.0 + breathe),
				Vector2(side * 21.5, -42.0 + breathe),
				Vector2(side * 5.0, -43.5 + breathe)
			])
			draw_colored_polygon(skirt, armor if side < 0.0 else armor_sh)
			draw_rect(Rect2(side * 12.0 - 2.6, -51.5 + breathe, 5.2, 4.2), gold, true)
			draw_polyline(skirt + PackedVector2Array([skirt[0]]), outline, 1.5, true)

		# Bloc central cramoisi de taille + emblème V doré
		var waist_c := PackedVector2Array([
			Vector2(-6.5, -56.0 + breathe),
			Vector2(6.5, -56.0 + breathe),
			Vector2(5.2, -41.0 + breathe),
			Vector2(0.0, -38.5 + breathe),
			Vector2(-5.2, -41.0 + breathe)
		])
		draw_colored_polygon(waist_c, accent)
		draw_polyline(waist_c + PackedVector2Array([waist_c[0]]), outline, 1.6, true)
		var v_emblem := PackedVector2Array([
			Vector2(-3.6, -51.5 + breathe),
			Vector2(0.0, -47.2 + breathe),
			Vector2(3.6, -51.5 + breathe)
		])
		draw_polyline(v_emblem, gold, 2.2, true)

		# =========================================================
		# 5. TORSE BLEU ROYAL, ÉCOUPES JAUNES & COCKPIT CRAMOISI
		# =========================================================
		var chest := PackedVector2Array([
			Vector2(-19.5, -83.5 + breathe),
			Vector2(19.5, -83.5 + breathe),
			Vector2(15.5, -60.5 + breathe),
			Vector2(-15.5, -60.5 + breathe)
		])
		draw_colored_polygon(chest, torso_c)
		# Plan ombré droit & éclat supérieur
		var chest_sh := PackedVector2Array([
			Vector2(4.0, -83.5 + breathe),
			Vector2(19.5, -83.5 + breathe),
			Vector2(15.5, -60.5 + breathe),
			Vector2(3.0, -60.5 + breathe)
		])
		draw_colored_polygon(chest_sh, torso_sh)
		var chest_hi := PackedVector2Array([
			Vector2(-17.5, -82.0 + breathe),
			Vector2(-4.0, -82.0 + breathe),
			Vector2(-6.5, -75.0 + breathe),
			Vector2(-16.0, -75.0 + breathe)
		])
		draw_colored_polygon(chest_hi, torso_hi)
		draw_polyline(chest + PackedVector2Array([chest[0]]), outline, 1.8, true)

		# Col blindé blanc
		var collar := PackedVector2Array([
			Vector2(-11.5, -83.5 + breathe),
			Vector2(-7.5, -89.0 + breathe),
			Vector2(7.5, -89.0 + breathe),
			Vector2(11.5, -83.5 + breathe)
		])
		draw_colored_polygon(collar, armor)
		draw_polyline(collar + PackedVector2Array([collar[0]]), outline, 1.5, true)

		# Trappe de cockpit centrale cramoisie
		var cockpit := PackedVector2Array([
			Vector2(-4.8, -81.5 + breathe),
			Vector2(4.8, -81.5 + breathe),
			Vector2(5.6, -63.0 + breathe),
			Vector2(-5.6, -63.0 + breathe)
		])
		draw_colored_polygon(cockpit, accent)
		draw_rect(Rect2(-3.2, -79.5 + breathe, 6.4, 5.2), accent_dk, true)
		draw_polyline(cockpit + PackedVector2Array([cockpit[0]]), outline, 1.5, true)

		# DOUBLES ÉCOUPES D'AÉRATION JAUNES SUR LE TORSE (détail iconique Gundam!)
		for side: float in [-1.0, 1.0]:
			var vx: float = side * 11.2
			var vr := Rect2(vx - 4.4, -77.5 + breathe, 8.8, 7.6)
			draw_rect(vr, gold, true)
			draw_line(Vector2(vr.position.x + 1.0, vr.position.y + 2.5), Vector2(vr.end.x - 1.0, vr.position.y + 2.5), outline, 1.1)
			draw_line(Vector2(vr.position.x + 1.0, vr.position.y + 5.2), Vector2(vr.end.x - 1.0, vr.position.y + 5.2), outline, 1.1)
			draw_rect(vr, outline, false, 1.3)

		# =========================================================
		# 6. ÉPAULIÈRES ANGULAIRES, BRAS, BOUCLIER & SABRE LASER!
		# =========================================================
		# Bras gauche (porteur du Bouclier Gundam iconique)
		_draw_shoulder_pauldron(Vector2(-24.5, -81.0 + breathe), -1.0, armor, armor_sh, torso_c, gold, outline)
		var l_arm := PackedVector2Array([
			Vector2(-28.0, -72.0 + breathe),
			Vector2(-20.0, -72.0 + breathe),
			Vector2(-22.5, -50.0 + breathe),
			Vector2(-31.5, -50.0 + breathe)
		])
		draw_colored_polygon(l_arm, armor)
		draw_polyline(l_arm + PackedVector2Array([l_arm[0]]), outline, 1.5, true)

		if has_shield:
			_draw_gundam_shield(
				Vector2(-32.5, -54.0 + breathe),
				pal["shield_rim"] as Color,
				pal["shield_bg"] as Color,
				gold,
				outline
			)

		# Bras droit (levé héroïquement, brandissant le Sabre Laser!)
		_draw_shoulder_pauldron(Vector2(24.5, -81.0 + breathe), 1.0, armor, armor_sh, torso_c, gold, outline)
		var r_upper := PackedVector2Array([
			Vector2(20.0, -73.0 + breathe),
			Vector2(29.0, -73.0 + breathe),
			Vector2(34.0, -61.0 + breathe),
			Vector2(25.5, -59.0 + breathe)
		])
		draw_colored_polygon(r_upper, armor_sh)
		draw_polyline(r_upper + PackedVector2Array([r_upper[0]]), outline, 1.5, true)

		var r_fore := PackedVector2Array([
			Vector2(26.0, -62.0 + breathe),
			Vector2(34.5, -60.0 + breathe),
			Vector2(42.5, -75.0 + breathe),
			Vector2(35.0, -78.5 + breathe)
		])
		draw_colored_polygon(r_fore, armor)
		draw_polyline(r_fore + PackedVector2Array([r_fore[0]]), outline, 1.5, true)

		# Poing droit & poignée de sabre laser
		var hand_p := Vector2(39.5, -77.5 + breathe)
		draw_circle(hand_p, 4.4, frame_c)
		draw_arc(hand_p, 4.4, 0.0, TAU, 12, outline, 1.4, true)

		var saber_dir := Vector2(0.56, -0.83).normalized()
		var saber_perp := Vector2(-saber_dir.y, saber_dir.x)
		var hilt_base: Vector2 = hand_p - saber_dir * 6.0
		var hilt_tip: Vector2 = hand_p + saber_dir * 10.5
		var hilt_poly := PackedVector2Array([
			hilt_base - saber_perp * 2.2,
			hilt_tip - saber_perp * 2.2,
			hilt_tip + saber_perp * 2.2,
			hilt_base + saber_perp * 2.2
		])
		draw_colored_polygon(hilt_poly, armor)
		draw_polyline(hilt_poly + PackedVector2Array([hilt_poly[0]]), outline, 1.2, true)

		# LAME PLASMA LUMINEUSE DU BEAM SABER!
		if saber_ext > 0.02:
			var blade_len: float = 64.0 * saber_ext * (0.96 + 0.04 * sin(_time * 42.0))
			var blade_tip: Vector2 = hilt_tip + saber_dir * blade_len
			# Halo externe doux
			var outer_b := PackedVector2Array([
				hilt_tip - saber_perp * 5.8,
				hilt_tip + saber_dir * (blade_len * 0.84) - saber_perp * 4.8,
				blade_tip + saber_dir * 4.0,
				hilt_tip + saber_dir * (blade_len * 0.84) + saber_perp * 4.8,
				hilt_tip + saber_perp * 5.8
			])
			draw_colored_polygon(outer_b, Color(saber_col.r, saber_col.g, saber_col.b, 0.34))
			# Lame plasma vive
			var mid_b := PackedVector2Array([
				hilt_tip - saber_perp * 3.4,
				hilt_tip + saber_dir * (blade_len * 0.88) - saber_perp * 2.6,
				blade_tip,
				hilt_tip + saber_dir * (blade_len * 0.88) + saber_perp * 2.6,
				hilt_tip + saber_perp * 3.4
			])
			draw_colored_polygon(mid_b, saber_col)
			# Cœur blanc incandescent
			var core_b := PackedVector2Array([
				hilt_tip - saber_perp * 1.5,
				hilt_tip + saber_dir * (blade_len * 0.90) - saber_perp * 1.1,
				blade_tip - saber_dir * 2.0,
				hilt_tip + saber_dir * (blade_len * 0.90) + saber_perp * 1.1,
				hilt_tip + saber_perp * 1.5
			])
			draw_colored_polygon(core_b, Color(1.0, 0.99, 1.0, 0.98))
			draw_circle(hilt_tip, 4.8, Color(1.0, 1.0, 1.0, 0.90))

		# =========================================================
		# 7. TÊTE ICONIQUE DU GUNDAM : CASQUE, YEUX ÉMERAUDE & V-FIN DORÉ!
		# =========================================================
		var head_c := Vector2(0.0, -96.5 + breathe)

		# Cou mécanique
		draw_rect(Rect2(-4.0, -90.5 + breathe, 8.0, 5.5), frame_c, true)

		# Casque blanc angulaire
		var helmet := PackedVector2Array([
			head_c + Vector2(-9.5, -2.5),
			head_c + Vector2(-7.5, -10.5),
			head_c + Vector2(7.5, -10.5),
			head_c + Vector2(9.5, -2.5),
			head_c + Vector2(8.0, 6.2),
			head_c + Vector2(4.2, 8.5),
			head_c + Vector2(-4.2, 8.5),
			head_c + Vector2(-8.0, 6.2)
		])
		draw_colored_polygon(helmet, armor)
		# Ombre casque côté droit
		var helm_sh := PackedVector2Array([
			head_c + Vector2(2.5, -10.5),
			head_c + Vector2(7.5, -10.5),
			head_c + Vector2(9.5, -2.5),
			head_c + Vector2(8.0, 6.2),
			head_c + Vector2(3.5, 8.0)
		])
		draw_colored_polygon(helm_sh, armor_sh)
		draw_polyline(helmet + PackedVector2Array([helmet[0]]), outline, 1.6, true)

		# Crête supérieure cramoisie + capteur frontal cyan
		var crest := PackedVector2Array([
			head_c + Vector2(-3.2, -13.5),
			head_c + Vector2(3.2, -13.5),
			head_c + Vector2(3.8, -6.0),
			head_c + Vector2(-3.8, -6.0)
		])
		draw_colored_polygon(crest, accent)
		draw_rect(Rect2(head_c.x - 2.0, head_c.y - 12.0, 4.0, 3.0), eyes_c, true)
		draw_polyline(crest + PackedVector2Array([crest[0]]), outline, 1.3, true)

		# Cavité sombre de visière + DEUX YEUX LUMINEUX ÉMERAUDE/CYAN!
		var visor_box := Rect2(head_c.x - 6.6, head_c.y - 2.8, 13.2, 4.4)
		draw_rect(visor_box, outline, true)
		var l_eye := PackedVector2Array([
			head_c + Vector2(-5.5, -1.8),
			head_c + Vector2(-1.4, -0.8),
			head_c + Vector2(-2.2, 0.9),
			head_c + Vector2(-5.2, 0.4)
		])
		var r_eye := PackedVector2Array([
			head_c + Vector2(5.5, -1.8),
			head_c + Vector2(1.4, -0.8),
			head_c + Vector2(2.2, 0.9),
			head_c + Vector2(5.2, 0.4)
		])
		draw_colored_polygon(l_eye, eyes_c)
		draw_colored_polygon(r_eye, eyes_c)
		draw_circle(head_c + Vector2(-3.4, -0.5), 1.0, Color.WHITE)
		draw_circle(head_c + Vector2(3.4, -0.5), 1.0, Color.WHITE)

		# Masque facial blanc avec 2 fentes + MENTON CRAMOISI ICONIQUE!
		draw_line(head_c + Vector2(-2.6, 3.0), head_c + Vector2(2.6, 3.0), outline, 1.0)
		draw_line(head_c + Vector2(-2.0, 4.8), head_c + Vector2(2.0, 4.8), outline, 1.0)
		var chin := PackedVector2Array([
			head_c + Vector2(-2.6, 5.8),
			head_c + Vector2(2.6, 5.8),
			head_c + Vector2(1.8, 8.8),
			head_c + Vector2(-1.8, 8.8)
		])
		draw_colored_polygon(chin, accent)
		draw_polyline(chin + PackedVector2Array([chin[0]]), outline, 1.1, true)

		# GRAND V-FIN DORÉ ICONIQUE À DOUBLE ANTENNE!
		var vfin_l := PackedVector2Array([
			head_c + Vector2(0.0, -4.5),
			head_c + Vector2(-19.5, -18.5),
			head_c + Vector2(-15.5, -12.0),
			head_c + Vector2(-1.0, -1.2)
		])
		var vfin_r := PackedVector2Array([
			head_c + Vector2(0.0, -4.5),
			head_c + Vector2(19.5, -18.5),
			head_c + Vector2(15.5, -12.0),
			head_c + Vector2(1.0, -1.2)
		])
		draw_colored_polygon(vfin_l, gold)
		draw_colored_polygon(vfin_r, gold_sh)
		draw_polyline(vfin_l + PackedVector2Array([vfin_l[0]]), outline, 1.4, true)
		draw_polyline(vfin_r + PackedVector2Array([vfin_r[0]]), outline, 1.4, true)

		# Seconde paire de petites antennes V-fin pour le Héros et le Freedom
		var style_str: String = String(g["style"])
		if style_str == "hero" or style_str == "freedom":
			var sub_l := PackedVector2Array([
				head_c + Vector2(-1.5, -4.5),
				head_c + Vector2(-12.5, -21.5),
				head_c + Vector2(-9.5, -16.5),
				head_c + Vector2(-1.0, -2.5)
			])
			var sub_r := PackedVector2Array([
				head_c + Vector2(1.5, -4.5),
				head_c + Vector2(12.5, -21.5),
				head_c + Vector2(9.5, -16.5),
				head_c + Vector2(1.0, -2.5)
			])
			draw_colored_polygon(sub_l, gold)
			draw_colored_polygon(sub_r, gold)
			draw_polyline(sub_l + PackedVector2Array([sub_l[0]]), outline, 1.2, true)
			draw_polyline(sub_r + PackedVector2Array([sub_r[0]]), outline, 1.2, true)

		# Gemme centrale cramoisie au cœur du V-Fin
		var gem := PackedVector2Array([
			head_c + Vector2(0.0, -7.2),
			head_c + Vector2(3.2, -3.8),
			head_c + Vector2(0.0, -0.4),
			head_c + Vector2(-3.2, -3.8)
		])
		draw_colored_polygon(gem, accent)
		draw_polyline(gem + PackedVector2Array([gem[0]]), outline, 1.3, true)

		# =========================================================
		# 8. LENS FLARE ANIME SUR LES YEUX (*SHING!*)
		# =========================================================
		if eye_flash > 0.02:
			var glint_c: Vector2 = head_c + Vector2(3.2, -0.8)
			var rx: float = 42.0 * eye_flash
			var ry: float = 16.0 * eye_flash
			draw_circle(glint_c, 12.0 * eye_flash, Color(eyes_c.r, eyes_c.g, eyes_c.b, 0.45 * eye_flash))
			var star_h := PackedVector2Array([
				glint_c + Vector2(-rx, 0.0),
				glint_c + Vector2(0.0, -3.2 * eye_flash),
				glint_c + Vector2(rx, 0.0),
				glint_c + Vector2(0.0, 3.2 * eye_flash)
			])
			var star_v := PackedVector2Array([
				glint_c + Vector2(0.0, -ry),
				glint_c + Vector2(3.0 * eye_flash, 0.0),
				glint_c + Vector2(0.0, ry),
				glint_c + Vector2(-3.0 * eye_flash, 0.0)
			])
			draw_colored_polygon(star_h, Color(eyes_c.r, eyes_c.g, eyes_c.b, 0.92 * eye_flash))
			draw_colored_polygon(star_v, Color(eyes_c.r, eyes_c.g, eyes_c.b, 0.92 * eye_flash))
			var core_h := PackedVector2Array([
				glint_c + Vector2(-rx * 0.72, 0.0),
				glint_c + Vector2(0.0, -1.6 * eye_flash),
				glint_c + Vector2(rx * 0.72, 0.0),
				glint_c + Vector2(0.0, 1.6 * eye_flash)
			])
			draw_colored_polygon(core_h, Color(1.0, 1.0, 1.0, eye_flash))
			draw_circle(glint_c, 3.8 * eye_flash, Color(1.0, 1.0, 1.0, eye_flash))

		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _draw_shoulder_pauldron(
		center: Vector2,
		side: float,
		armor: Color,
		armor_sh: Color,
		trim: Color,
		gold: Color,
		outline: Color
	) -> void:
		var poly := PackedVector2Array([
			center + Vector2(-side * 6.5, -8.0),
			center + Vector2(side * 9.0, -9.5),
			center + Vector2(side * 14.5, -1.5),
			center + Vector2(side * 12.0, 8.5),
			center + Vector2(-side * 5.5, 7.0)
		])
		draw_colored_polygon(poly, armor if side < 0.0 else armor_sh)
		var band := PackedVector2Array([
			center + Vector2(-side * 3.0, -8.2),
			center + Vector2(side * 8.5, -9.2),
			center + Vector2(side * 12.0, -3.5),
			center + Vector2(-side * 2.0, -3.5)
		])
		draw_colored_polygon(band, trim)
		draw_rect(Rect2(center.x + side * 4.0 - 2.2, center.y + 1.0, 4.4, 3.2), gold, true)
		draw_polyline(poly + PackedVector2Array([poly[0]]), outline, 1.6, true)

	func _draw_gundam_shield(center: Vector2, rim_c: Color, inner_c: Color, gold: Color, outline: Color) -> void:
		var outer := PackedVector2Array([
			center + Vector2(-10.5, -19.0),
			center + Vector2(10.5, -19.0),
			center + Vector2(12.5, 8.0),
			center + Vector2(0.0, 23.0),
			center + Vector2(-12.5, 8.0)
		])
		draw_colored_polygon(outer, rim_c)
		var inner := PackedVector2Array([
			center + Vector2(-7.2, -15.5),
			center + Vector2(7.2, -15.5),
			center + Vector2(8.8, 6.2),
			center + Vector2(0.0, 17.8),
			center + Vector2(-8.8, 6.2)
		])
		draw_colored_polygon(inner, inner_c)
		# Fente d'observation supérieure
		draw_rect(Rect2(center.x - 5.0, center.y - 12.5, 10.0, 3.0), outline, true)
		# Croix dorée iconique au centre du bouclier!
		draw_rect(Rect2(center.x - 2.0, center.y - 5.5, 4.0, 15.0), gold, true)
		draw_rect(Rect2(center.x - 5.8, center.y - 1.5, 11.6, 3.8), gold, true)
		draw_polyline(outer + PackedVector2Array([outer[0]]), outline, 1.7, true)

	func _draw_freedom_wings(
		ext: float,
		outline: Color,
		armor: Color,
		navy: Color,
		gold: Color,
		glow_c: Color
	) -> void:
		var pulse: float = 0.85 + 0.15 * sin(_time * 8.5)
		var origin := Vector2(0.0, -76.0)
		var wing_angles: Array[float] = [-0.62, -0.18, 0.24]
		var wing_lens: Array[float] = [84.0, 96.0, 74.0]

		for side: float in [-1.0, 1.0]:
			for idx: int in range(3):
				var ang: float = wing_angles[idx] * ext
				var length: float = wing_lens[idx] * ext
				var dir := Vector2(side * cos(ang), sin(ang) - 0.18 * ext).normalized()
				var perp := Vector2(-dir.y, dir.x) * side

				# Aile d'énergie lumineuse cyan-blanc derrière chaque plume mécanique!
				var light_wing := PackedVector2Array([
					origin + Vector2(side * 10.0, 0.0),
					origin + dir * (length * 0.65) + perp * (16.0 * ext),
					origin + dir * (length * 1.28) + perp * (4.0 * ext),
					origin + dir * (length * 0.72) - perp * (11.0 * ext)
				])
				draw_colored_polygon(light_wing, Color(glow_c.r, glow_c.g, glow_c.b, 0.34 * ext * pulse))
				var light_core := PackedVector2Array([
					origin + Vector2(side * 12.0, 0.0),
					origin + dir * (length * 0.65) + perp * (8.0 * ext),
					origin + dir * (length * 1.15),
					origin + dir * (length * 0.65) - perp * (5.0 * ext)
				])
				draw_colored_polygon(light_core, Color(0.92, 0.99, 1.0, 0.62 * ext * pulse))

				# Plume mécanique bleu marine & blanche
				var feather := PackedVector2Array([
					origin + Vector2(side * 10.0, -2.0) - perp * 3.0,
					origin + dir * (length * 0.42) + perp * 7.5,
					origin + dir * length,
					origin + dir * (length * 0.45) - perp * 4.5
				])
				draw_colored_polygon(feather, navy if idx != 1 else armor)
				var stripe := PackedVector2Array([
					origin + dir * (length * 0.20) + perp * 2.0,
					origin + dir * (length * 0.72) + perp * 3.2,
					origin + dir * (length * 0.72) - perp * 1.0,
					origin + dir * (length * 0.20) - perp * 1.0
				])
				draw_colored_polygon(stripe, gold if idx == 0 else glow_c)
				draw_polyline(feather + PackedVector2Array([feather[0]]), outline, 1.4, true)

	func _draw_thruster_plume(base: Vector2, length: float, width: float, col: Color) -> void:
		var outer := PackedVector2Array([
			base + Vector2(-width, 0.0),
			base + Vector2(0.0, length),
			base + Vector2(width, 0.0)
		])
		draw_colored_polygon(outer, Color(col.r, col.g, col.b, 0.78))
		var inner := PackedVector2Array([
			base + Vector2(-width * 0.48, 0.0),
			base + Vector2(0.0, length * 0.68),
			base + Vector2(width * 0.48, 0.0)
		])
		draw_colored_polygon(inner, Color(1.0, 0.99, 0.92, 0.96))


# =============================================================================
# COUCHE 4 : PÉTALES DORÉS, VAPEUR DE HANGAR, ÉTOILES & CONFETTIS
# =============================================================================

class _AirCelebrationLayer extends Node2D:
	var _petals: Array[Dictionary] = []
	var _sparkles: Array[Dictionary] = []
	var _steam: Array[Dictionary] = []
	var _confetti: Array[Dictionary] = []

	func spawn_petal(pos: Vector2, vel: Vector2, sz: float, life: float, col: Color) -> void:
		if _petals.size() > 90:
			return
		_petals.append({
			"pos": pos,
			"vel": vel,
			"size": sz,
			"age": 0.0,
			"life": life,
			"phase": randf() * TAU,
			"col": col
		})

	func spawn_sparkle(pos: Vector2, vel: Vector2, sz: float, life: float, col: Color) -> void:
		if _sparkles.size() > 110:
			return
		_sparkles.append({
			"pos": pos,
			"vel": vel,
			"size": sz,
			"age": 0.0,
			"life": life,
			"rot": randf() * TAU,
			"spin": randf_range(-5.0, 5.0),
			"col": col
		})

	func spawn_steam(pos: Vector2, vel: Vector2, r0: float, r1: float, life: float) -> void:
		if _steam.size() > 95:
			return
		_steam.append({
			"pos": pos,
			"vel": vel,
			"r0": r0,
			"r1": r1,
			"age": 0.0,
			"life": life
		})

	func spawn_confetti(pos: Vector2, vel: Vector2, col: Color, life: float) -> void:
		if _confetti.size() > 120:
			return
		_confetti.append({
			"pos": pos,
			"vel": vel,
			"col": col,
			"age": 0.0,
			"life": life,
			"rot": randf() * TAU,
			"spin": randf_range(-8.0, 8.0),
			"size": randf_range(5.5, 9.5)
		})

	func step(dt: float) -> void:
		for i: int in range(_petals.size() - 1, -1, -1):
			var p: Dictionary = _petals[i]
			p["age"] = float(p["age"]) + dt
			if float(p["age"]) >= float(p["life"]):
				_petals.remove_at(i)
				continue
			var v: Vector2 = p["vel"] as Vector2
			var sway: float = sin(float(p["age"]) * 3.8 + float(p["phase"])) * 18.0
			p["pos"] = (p["pos"] as Vector2) + (v + Vector2(sway, 0.0)) * dt

		for i: int in range(_sparkles.size() - 1, -1, -1):
			var s: Dictionary = _sparkles[i]
			s["age"] = float(s["age"]) + dt
			if float(s["age"]) >= float(s["life"]):
				_sparkles.remove_at(i)
				continue
			var v: Vector2 = s["vel"] as Vector2
			s["pos"] = (s["pos"] as Vector2) + v * dt
			s["vel"] = v * maxf(1.0 - 2.6 * dt, 0.0)
			s["rot"] = float(s["rot"]) + float(s["spin"]) * dt

		for i: int in range(_steam.size() - 1, -1, -1):
			var st: Dictionary = _steam[i]
			st["age"] = float(st["age"]) + dt
			if float(st["age"]) >= float(st["life"]):
				_steam.remove_at(i)
				continue
			var v: Vector2 = st["vel"] as Vector2
			st["pos"] = (st["pos"] as Vector2) + v * dt
			st["vel"] = v * maxf(1.0 - 2.1 * dt, 0.0)

		for i: int in range(_confetti.size() - 1, -1, -1):
			var c: Dictionary = _confetti[i]
			c["age"] = float(c["age"]) + dt
			if float(c["age"]) >= float(c["life"]):
				_confetti.remove_at(i)
				continue
			var v: Vector2 = c["vel"] as Vector2
			v.y += 145.0 * dt
			v.x *= maxf(1.0 - 1.2 * dt, 0.0)
			c["vel"] = v
			c["pos"] = (c["pos"] as Vector2) + v * dt
			c["rot"] = float(c["rot"]) + float(c["spin"]) * dt

		queue_redraw()

	func _draw() -> void:
		# 1. Vapeur blanche de hangar
		for st: Dictionary in _steam:
			var u: float = clampf(float(st["age"]) / float(st["life"]), 0.0, 1.0)
			var alpha: float = sin(minf(u * 3.5, PI * 0.5)) * (1.0 - u)
			if alpha <= 0.01:
				continue
			var r: float = lerpf(float(st["r0"]), float(st["r1"]), 1.0 - pow(1.0 - u, 2.0))
			var pos: Vector2 = st["pos"] as Vector2
			draw_circle(pos + Vector2(0.0, r * 0.14), r * 0.96, Color(0.84, 0.90, 0.96, 0.72 * alpha))
			draw_circle(pos, r * 0.90, Color(0.98, 0.99, 1.0, 0.88 * alpha))
			draw_circle(pos + Vector2(-r * 0.36, 0.0), r * 0.62, Color(0.98, 0.99, 1.0, 0.82 * alpha))
			draw_circle(pos + Vector2(r * 0.36, r * 0.06), r * 0.58, Color(0.98, 0.99, 1.0, 0.82 * alpha))

		# 2. Pétales & particules dorées ascendantes
		for p: Dictionary in _petals:
			var u: float = clampf(float(p["age"]) / float(p["life"]), 0.0, 1.0)
			var alpha: float = sin(u * PI)
			if alpha <= 0.01:
				continue
			var pos: Vector2 = p["pos"] as Vector2
			var sz: float = float(p["size"])
			var col: Color = p["col"] as Color
			col.a = alpha * 0.90
			var ang: float = float(p["age"]) * 2.5 + float(p["phase"])
			draw_set_transform(pos, ang, Vector2(1.0, 0.58))
			draw_circle(Vector2.ZERO, sz, col)
			draw_circle(Vector2(-sz * 0.25, -sz * 0.2), sz * 0.38, Color(1.0, 1.0, 1.0, alpha * 0.65))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# 3. Confettis festifs
		for c: Dictionary in _confetti:
			var u: float = clampf(float(c["age"]) / float(c["life"]), 0.0, 1.0)
			var alpha: float = 1.0 - clampf((u - 0.72) / 0.28, 0.0, 1.0)
			if alpha <= 0.01:
				continue
			var pos: Vector2 = c["pos"] as Vector2
			var rot: float = float(c["rot"])
			var sz: float = float(c["size"])
			var col: Color = c["col"] as Color
			col.a = alpha
			draw_set_transform(pos, rot, Vector2(1.0, 0.45 + 0.55 * absf(sin(rot * 1.4))))
			draw_rect(Rect2(-sz * 0.5, -sz * 0.32, sz, sz * 0.64), col, true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# 4. Étoiles scintillantes
		for s: Dictionary in _sparkles:
			var u: float = clampf(float(s["age"]) / float(s["life"]), 0.0, 1.0)
			var alpha: float = sin(u * PI)
			if alpha <= 0.01:
				continue
			var pos: Vector2 = s["pos"] as Vector2
			var sz: float = float(s["size"]) * lerpf(1.15, 0.45, u)
			var rot: float = float(s["rot"])
			var col: Color = s["col"] as Color
			col.a = alpha
			_draw_star4(pos, sz, rot, col)

	func _draw_star4(center: Vector2, r: float, rot: float, col: Color) -> void:
		var pts := PackedVector2Array()
		var inner: float = r * 0.28
		for i: int in range(8):
			var a: float = rot + float(i) * (PI * 0.25)
			var rad: float = r if (i % 2 == 0) else inner
			pts.append(center + Vector2(cos(a) * rad, sin(a) * rad))
		draw_colored_polygon(pts, col)
		draw_circle(center, r * 0.22, Color(1.0, 1.0, 1.0, col.a))


# =============================================================================
# COUCHE 5 : SURCOUCHE ÉCRAN (RAYONS SOLAIRES, SPEEDLINES ANIME & BANNIÈRE)
# =============================================================================

class _BloomOverlayControl extends Control:
	var letterbox_ratio: float = 0.0
	var banner_alpha: float = 0.0
	var sunbeam_sweep: float = 0.0
	var sunbeam_alpha: float = 0.0
	var speedlines_alpha: float = 0.0

	var _font: Font = null
	var _banner_text: String = ""
	var _banner_accent: Color = Color("#FFD43B")
	var _banner_pop: float = 1.0
	var _flash_color: Color = Color(1.0, 0.98, 0.85, 0.0)
	var _flash_age: float = 0.0
	var _flash_dur: float = 0.0
	var _time: float = 0.0

	func setup(font: Font) -> void:
		_font = font

	func set_banner(text: String, accent: Color) -> void:
		_banner_text = text
		_banner_accent = accent
		_banner_pop = 0.0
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
		if _banner_pop < 1.0:
			_banner_pop = minf(_banner_pop + dt * 4.5, 1.0)
		queue_redraw()

	func _draw() -> void:
		var s: Vector2 = size
		if s.x <= 10.0 or s.y <= 10.0:
			return

		# 1. Balayage de rayons dorés solaires (Acte 1)
		if sunbeam_alpha > 0.01:
			var cx: float = lerpf(-s.x * 0.25, s.x * 1.25, sunbeam_sweep)
			for i: int in range(3):
				var ox: float = cx + (float(i) - 1.0) * 145.0
				var bw: float = 85.0 if i == 1 else 46.0
				var beam := PackedVector2Array([
					Vector2(ox - bw, 0.0),
					Vector2(ox + bw, 0.0),
					Vector2(ox + bw - s.y * 0.34, s.y),
					Vector2(ox - bw - s.y * 0.34, s.y)
				])
				var a: float = (0.20 if i == 1 else 0.11) * sunbeam_alpha
				draw_colored_polygon(beam, Color(1.0, 0.94, 0.62, a))

		# 2. Speedlines / Sunburst anime radiaux aux bords lors du climax Gundam!
		if speedlines_alpha > 0.01:
			var center := s * 0.5
			var outer_r: float = s.length() * 0.62
			const RAYS: int = 36
			for i: int in range(RAYS):
				var base_a: float = (TAU * float(i) / float(RAYS)) + _time * 0.14
				var inner_r: float = outer_r * (0.58 + 0.08 * sin(float(i) * 3.7 + _time * 8.0))
				var spread: float = 0.018 if (i % 2 == 0) else 0.011
				var ray_col: Color = Color(1.0, 0.92, 0.45, 0.24 * speedlines_alpha) if (i % 2 == 0) else Color(0.32, 0.92, 1.0, 0.22 * speedlines_alpha)
				var tri := PackedVector2Array([
					center + Vector2(cos(base_a) * inner_r, sin(base_a) * inner_r),
					center + Vector2(cos(base_a - spread) * outer_r, sin(base_a - spread) * outer_r),
					center + Vector2(cos(base_a + spread) * outer_r, sin(base_a + spread) * outer_r)
				])
				draw_colored_polygon(tri, ray_col)

		# 3. Flash dramatique
		if _flash_dur > 0.0:
			var u: float = clampf(_flash_age / _flash_dur, 0.0, 1.0)
			var fade: float = (1.0 - u) * (1.0 - u)
			draw_rect(Rect2(Vector2.ZERO, s), Color(_flash_color.r, _flash_color.g, _flash_color.b, _flash_color.a * fade), true)

		# 4. Bandes cinématiques émeraude profond + filet doré
		var bar_h: float = 0.0
		if letterbox_ratio > 0.005:
			bar_h = clampf(s.y * 0.036, 16.0, 26.0) * letterbox_ratio
			var bar_col := Color("#10281D")
			var trim_col := Color(1.0, 0.83, 0.23, 0.90 * letterbox_ratio)
			draw_rect(Rect2(0.0, 0.0, s.x, bar_h), bar_col, true)
			draw_rect(Rect2(0.0, bar_h - 2.0, s.x, 2.0), trim_col, true)
			draw_rect(Rect2(0.0, s.y - bar_h, s.x, bar_h), bar_col, true)
			draw_rect(Rect2(0.0, s.y - bar_h, s.x, 2.0), trim_col, true)

		# 5. Bannière célébrative en pilule (Baloo2 Bold)
		if _banner_text != "" and _font != null and banner_alpha > 0.02:
			var fsize: int = 21
			var tsz: Vector2 = _font.get_string_size(_banner_text, HORIZONTAL_ALIGNMENT_CENTER, -1, fsize)
			var pop_s: float = lerpf(0.88, 1.0, 1.0 - pow(1.0 - _banner_pop, 3.0))
			var bw: float = clampf((tsz.x + 56.0) * pop_s, 300.0, s.x - 40.0)
			var bh: float = 42.0
			var bx: float = (s.x - bw) * 0.5
			var by: float = bar_h + 14.0

			var style := StyleBoxFlat.new()
			style.bg_color = Color(0.07, 0.19, 0.16, 0.93 * banner_alpha)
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

			draw_string(
				_font,
				Vector2((s.x - tsz.x) * 0.5, by + bh * 0.67),
				_banner_text,
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				fsize,
				Color(1.0, 0.98, 0.91, banner_alpha)
			)
