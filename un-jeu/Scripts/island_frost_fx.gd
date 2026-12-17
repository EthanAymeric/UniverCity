class_name IslandFrostFx
extends Node

## Cinématique hivernale de banquise en style flat-vector cartoon UniverCity.
## 3 Actes (~11.5s) :
## 1. Âge Glaciaire (0.0s - 2.0s) : flash glacial, neige, gel de l'île & chapeaux de givre
## 2. L'Invasion des Pingouins (2.0s - 4.5s) : igloos, icebergs, banquise & pingouins joyeux
## 3. Le Regard (4.5s - 11.5s) : zoom, double klaxon joyeux, bascule sombre & gros plan procédural

signal sequence_finished

const FROST_SHADER_PATH := "res://Shaders/island_frost.gdshader"
const WINTER_CALL_PATH := "res://Assets/SFX/winter_call.wav"
const WINTER_THEME_PATH := "res://Assets/SFX/winter_theme.ogg"
const BALOO_FONT_PATH := "res://Fonts/Baloo2-VariableFont_wght.ttf"

const ACT1_END: float = 2.00
const ACT2_END: float = 4.50
const CLOSEUP_START: float = 4.82
const CALL_START: float = 4.95
const SHIFT_START: float = 5.68
const SHIFT_END: float = 6.18
const THEME_START: float = 5.95
const TOTAL_DURATION: float = 15.00

# Palette arctique flat-vector UniverCity
const COL_OUTLINE := Color("#162338")
const COL_SNOW := Color("#F7FCFF")
const COL_SNOW_SHADE := Color("#CFE8FA")
const COL_ICE_LIGHT := Color("#8CE3FF")
const COL_ICE_MID := Color("#3BAEE0")
const COL_ICE_DEEP := Color("#1B5A94")
const COL_ARCTIC_NAVY := Color("#122645")
const COL_PENGUIN_BLACK := Color("#141926")
const COL_BEAK_ORANGE := Color("#FF8A2B")
const COL_RED_GLINT := Color("#D61F2E")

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
var _frost_mat: ShaderMaterial = null
var _modulate_targets: Array[Dictionary] = []
var _building_records: Array[Dictionary] = []

# Caméra & géométrie de l'île
var _cam_start_pos: Vector2 = Vector2.ZERO
var _cam_start_zoom: Vector2 = Vector2.ONE
var _cam_wide_pos: Vector2 = Vector2(656.0, 320.0)
var _cam_wide_zoom: Vector2 = Vector2(0.75, 0.75)
var _cam_stare_pos: Vector2 = Vector2(656.0, 300.0)
var _cam_stare_zoom: Vector2 = Vector2(2.35, 2.35)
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
var _ground_layer: _FrostGroundLayer = null
var _props_layer: _ArcticPropsLayer = null
var _penguins_layer: _PenguinColonyLayer = null
var _snow_layer: _SnowParticlesLayer = null
var _overlay_layer: CanvasLayer = null
var _overlay_ctrl: _FrostOverlayControl = null
var _bold_font: Font = null

# Lecteurs audio dédiés (klaxon + thème choral)
var _call_player: AudioStreamPlayer = null
var _theme_player: AudioStreamPlayer = null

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
var _call_sfx_played: bool = false
var _shift_flash_done: bool = false
var _theme_sfx_played: bool = false
var _snow_accum: float = 0.0
var _bubble_accum: float = 0.0
var _shake_strength: float = 0.0
var _shake_phase: float = 0.0
var _next_sfx_idx: int = 0

# Données planifiées
var _floes: Array[Dictionary] = []
var _props: Array[Dictionary] = []
var _penguins: Array[Dictionary] = []
var _bubbles: Array[Dictionary] = []
var _snow_caps: Array[Dictionary] = []
var _active_sfx: Array[Dictionary] = []
var _star_penguin_pos: Vector2 = Vector2(656.0, 320.0)

const FROST_SFX_SCHEDULE: Array[Dictionary] = [
	{"t": 0.08, "kind": "select", "pitch": 1.68, "db": -3.5},
	{"t": 0.52, "kind": "select", "pitch": 1.92, "db": -5.0},
	{"t": 1.10, "kind": "place", "pitch": 1.45, "db": -6.0},
	{"t": 2.05, "kind": "select", "pitch": 1.55, "db": -4.0},
	{"t": 2.75, "kind": "select", "pitch": 1.85, "db": -5.5},
	{"t": 3.45, "kind": "select", "pitch": 1.72, "db": -5.5},
	{"t": 4.05, "kind": "select", "pitch": 1.95, "db": -5.5}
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
	_rng.seed = 20260042

	_act2_started = false
	_act3_started = false
	_call_sfx_played = false
	_shift_flash_done = false
	_theme_sfx_played = false
	_snow_accum = 0.0
	_bubble_accum = 0.0
	_shake_strength = 0.0
	_shake_phase = 0.0
	_next_sfx_idx = 0

	_bold_font = _load_bold_font()
	_extract_context(context)
	_discover_island_geometry()
	_plan_choreography()
	_compute_camera_keyframes()
	_lock_camera()
	_hide_building_overheads()
	_build_fx_scene()
	_prepare_frost_visuals()

	if is_instance_valid(_overlay_ctrl):
		_overlay_ctrl.set_banner("ALERTE POLAIRE • ÂGE GLACIAIRE !", COL_ICE_LIGHT)
		_overlay_ctrl.trigger_flash(Color(0.82, 0.96, 1.0, 0.50), 0.45)

	if is_instance_valid(_ground_layer):
		_ground_layer.spawn_frost_ring(_island_center, maxf(_island_rect.size.x, _island_rect.size.y) * 0.74, 1.80)

	set_process(true)


func cleanup() -> void:
	_is_playing = false
	_idle_alive = false
	set_process(false)
	_unlock_camera()
	_cleanup_active_sfx()
	_cleanup_music_players()
	_restore_scene_state()

	_detach_and_free(_overlay_layer)
	_overlay_layer = null
	_overlay_ctrl = null

	_detach_and_free(_world_fx_root)
	_world_fx_root = null
	_ground_layer = null
	_props_layer = null
	_penguins_layer = null
	_snow_layer = null


func _exit_tree() -> void:
	_cleanup_active_sfx()
	_cleanup_music_players()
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
	_frost_mat = null

	for entry: Dictionary in _modulate_targets:
		var target_node: Variant = entry.get("node", null)
		if is_instance_valid(target_node) and target_node is CanvasItem:
			(target_node as CanvasItem).modulate = entry["orig"] as Color
	_modulate_targets.clear()

	for rec: Dictionary in _building_records:
		var bld: Variant = rec.get("building", null)
		if is_instance_valid(bld) and bld is Node2D:
			var n: Node2D = bld as Node2D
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
	_update_scheduled_sfx()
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

	var max_safe_zoom: float = 3.2
	if is_instance_valid(_camera):
		if _camera.has_method("_get_effective_min_zoom"):
			min_safe_zoom = maxf(min_safe_zoom, float(_camera.call("_get_effective_min_zoom")))
		elif "min_zoom" in _camera:
			min_safe_zoom = maxf(min_safe_zoom, float(_camera.get("min_zoom")))
		if "max_zoom" in _camera:
			max_safe_zoom = maxf(float(_camera.get("max_zoom")), 2.6)

	var island_w: float = maxf(_island_rect.size.x * 1.12, 200.0)
	var island_h: float = maxf(_island_rect.size.y * 1.16, 200.0)
	var fit_island_x: float = vp_size.x / (parent_scale.x * island_w)
	var fit_island_y: float = vp_size.y / (parent_scale.y * island_h)
	var wide_z: float = clampf(minf(fit_island_x, fit_island_y), min_safe_zoom, minf(1.0, max_safe_zoom))
	_cam_wide_zoom = Vector2(wide_z, wide_z)
	_cam_wide_pos = _clamp_cam_pos(_island_center, _cam_wide_zoom, vp_size, parent_scale)

	var stare_z: float = clampf(maxf(wide_z * 3.1, 2.35), min_safe_zoom, max_safe_zoom)
	_cam_stare_zoom = Vector2(stare_z, stare_z)
	_cam_stare_pos = _clamp_cam_pos(_star_penguin_pos + Vector2(0.0, -34.0), _cam_stare_zoom, vp_size, parent_scale)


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
# PLANIFICATION DES 3 ACTES (BANQUISE, IGLOOS, ICEBERGS & COLONIE DE PINGOUINS)
# =============================================================================

func _plan_choreography() -> void:
	_building_records.clear()
	_snow_caps.clear()
	_floes.clear()
	_props.clear()
	_penguins.clear()
	_bubbles.clear()

	var span_x: float = maxf(_island_rect.size.x, 760.0)
	var span_y: float = maxf(_island_rect.size.y, 440.0)

	# 1. Chapeaux de neige & stalactites sur les bâtiments existants
	var b_count: int = _buildings.size()
	for i: int in range(b_count):
		var bld: Node2D = _buildings[i]
		if not is_instance_valid(bld):
			continue
		var frac: float = float(i) / float(maxi(b_count - 1, 1))
		var bpos: Vector2 = _get_local_pos(bld)
		var pop_t: float = lerpf(0.55, 1.60, frac)
		_building_records.append({
			"building": bld,
			"orig_pos": bld.position,
			"orig_mod": bld.modulate,
			"pop_t": pop_t
		})
		_snow_caps.append({
			"pos": bpos + Vector2(0.0, -28.0),
			"width": 52.0,
			"pop_t": pop_t
		})

	_star_penguin_pos = _clamp_to_island(_island_center + Vector2(0.0, span_y * 0.05))
	var reserved: Array[Vector2] = [_star_penguin_pos]

	# 2. Plaques de banquise dérivantes autour des côtes (6)
	var floe_offsets: Array[Vector2] = [
		Vector2(-0.54, -0.26),
		Vector2(0.54, -0.24),
		Vector2(-0.55, 0.24),
		Vector2(0.55, 0.22),
		Vector2(-0.20, 0.50),
		Vector2(0.24, 0.48)
	]
	for i: int in range(floe_offsets.size()):
		var off: Vector2 = floe_offsets[i]
		_floes.append({
			"pos": _island_center + Vector2(off.x * span_x, off.y * span_y),
			"rx": _rng.randf_range(44.0, 68.0),
			"ry": _rng.randf_range(20.0, 32.0),
			"pop_t": 2.05 + float(i) * 0.12,
			"phase": _rng.randf_range(0.0, TAU)
		})

	# 3. Décors polaires : 4 Igloos, 6 Icebergs, 6 Sapins givrés
	var prop_specs: Array[Dictionary] = [
		{"kind": "igloo", "off": Vector2(-0.24, -0.14), "scale": 1.12, "t": 2.08},
		{"kind": "igloo", "off": Vector2(0.24, -0.14), "scale": 1.10, "t": 2.22},
		{"kind": "igloo", "off": Vector2(-0.22, 0.24), "scale": 1.05, "t": 2.38},
		{"kind": "igloo", "off": Vector2(0.23, 0.24), "scale": 1.08, "t": 2.52},
		{"kind": "iceberg", "off": Vector2(-0.38, -0.22), "scale": 1.18, "t": 2.15},
		{"kind": "iceberg", "off": Vector2(0.38, -0.20), "scale": 1.22, "t": 2.30},
		{"kind": "iceberg", "off": Vector2(-0.42, 0.08), "scale": 1.05, "t": 2.46},
		{"kind": "iceberg", "off": Vector2(0.42, 0.10), "scale": 1.08, "t": 2.60},
		{"kind": "iceberg", "off": Vector2(-0.08, -0.32), "scale": 0.96, "t": 2.74},
		{"kind": "iceberg", "off": Vector2(0.10, -0.31), "scale": 1.00, "t": 2.86},
		{"kind": "pine", "off": Vector2(-0.33, 0.22), "scale": 1.04, "t": 2.34},
		{"kind": "pine", "off": Vector2(0.34, 0.22), "scale": 1.02, "t": 2.50},
		{"kind": "pine", "off": Vector2(-0.14, 0.30), "scale": 0.96, "t": 2.68},
		{"kind": "pine", "off": Vector2(0.14, 0.31), "scale": 0.98, "t": 2.80},
		{"kind": "pine", "off": Vector2(-0.32, -0.04), "scale": 0.95, "t": 2.94},
		{"kind": "pine", "off": Vector2(0.32, -0.02), "scale": 0.95, "t": 3.04}
	]
	for spec: Dictionary in prop_specs:
		var off: Vector2 = spec["off"] as Vector2
		var cand: Vector2 = _island_center + Vector2(off.x * span_x, off.y * span_y)
		var pt: Vector2 = _find_clean_spot(cand, reserved, 58.0)
		reserved.append(pt)
		_props.append({
			"kind": String(spec["kind"]),
			"pos": pt,
			"scale": float(spec["scale"]),
			"pop_t": float(spec["t"]),
			"variant": _rng.randi_range(0, 2),
			"popped": false
		})

	_props.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return (a["pos"] as Vector2).y < (b["pos"] as Vector2).y
	)

	# 4. Colonie de 11 Pingouins (1 Star Centrale + 10 Compagnons joyeux)
	_penguins.append({
		"id": "star",
		"is_star": true,
		"home": _star_penguin_pos,
		"pos": _star_penguin_pos,
		"scale": 1.62,
		"pop_t": 2.18,
		"facing": 1.0,
		"sliding": false,
		"slide_dir": 1.0,
		"phase": 0.0,
		"stare_u": 0.0,
		"popped": false
	})

	var colony_specs: Array[Dictionary] = [
		{"off": Vector2(-0.16, 0.02), "sc": 1.12, "t": 2.26, "slide": false},
		{"off": Vector2(0.16, 0.04), "sc": 1.10, "t": 2.36, "slide": false},
		{"off": Vector2(-0.12, -0.18), "sc": 1.05, "t": 2.46, "slide": true},
		{"off": Vector2(0.13, -0.17), "sc": 1.08, "t": 2.56, "slide": false},
		{"off": Vector2(-0.28, 0.09), "sc": 1.04, "t": 2.66, "slide": true},
		{"off": Vector2(0.28, 0.08), "sc": 1.06, "t": 2.76, "slide": false},
		{"off": Vector2(-0.08, 0.22), "sc": 1.08, "t": 2.86, "slide": false},
		{"off": Vector2(0.09, 0.23), "sc": 1.02, "t": 2.96, "slide": true},
		{"off": Vector2(-0.34, -0.10), "sc": 0.98, "t": 3.06, "slide": false},
		{"off": Vector2(0.34, -0.09), "sc": 1.00, "t": 3.16, "slide": false}
	]
	for i: int in range(colony_specs.size()):
		var cs: Dictionary = colony_specs[i]
		var off: Vector2 = cs["off"] as Vector2
		var home: Vector2 = _clamp_to_island(_island_center + Vector2(off.x * span_x, off.y * span_y))
		_penguins.append({
			"id": "p_%d" % i,
			"is_star": false,
			"home": home,
			"pos": home,
			"scale": float(cs["sc"]),
			"pop_t": float(cs["t"]),
			"facing": 1.0 if (i % 2 == 0) else -1.0,
			"sliding": bool(cs["slide"]),
			"slide_dir": 1.0 if (i % 2 == 0) else -1.0,
			"phase": _rng.randf_range(0.0, TAU),
			"stare_u": 0.0,
			"popped": false
		})


func _find_clean_spot(desired: Vector2, existing: Array[Vector2], min_dist: float) -> Vector2:
	var best: Vector2 = _clamp_to_island(desired)
	if _is_far_enough(best, existing, min_dist):
		return best
	for attempt: int in range(16):
		var a: float = TAU * float(attempt) / 16.0
		var cand: Vector2 = _clamp_to_island(best + Vector2(cos(a), sin(a) * 0.72) * (min_dist * 1.1))
		if _is_far_enough(cand, existing, min_dist * 0.85):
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
	_world_fx_root.name = "IslandFrostWorldFX"
	_world_fx_root.process_mode = Node.PROCESS_MODE_ALWAYS
	parent_world.add_child(_world_fx_root)

	var blds_node: Node = parent_world.get_node_or_null("Buildings")
	if is_instance_valid(blds_node) and blds_node.get_parent() == parent_world:
		parent_world.move_child(_world_fx_root, blds_node.get_index())

	_ground_layer = _FrostGroundLayer.new()
	_ground_layer.name = "FrostGroundLayer"
	_ground_layer.z_index = 1
	_ground_layer.setup(_island_poly, _floes)
	_world_fx_root.add_child(_ground_layer)

	_props_layer = _ArcticPropsLayer.new()
	_props_layer.name = "ArcticPropsLayer"
	_props_layer.z_index = 22
	_props_layer.setup(_props, _snow_caps)
	_world_fx_root.add_child(_props_layer)

	_penguins_layer = _PenguinColonyLayer.new()
	_penguins_layer.name = "PenguinColonyLayer"
	_penguins_layer.z_index = 36
	_penguins_layer.setup(_penguins, _bubbles, _bold_font)
	_world_fx_root.add_child(_penguins_layer)

	_snow_layer = _SnowParticlesLayer.new()
	_snow_layer.name = "SnowParticlesLayer"
	_snow_layer.z_index = 52
	_world_fx_root.add_child(_snow_layer)

	_overlay_layer = CanvasLayer.new()
	_overlay_layer.name = "IslandFrostOverlay"
	_overlay_layer.layer = 88
	_overlay_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_overlay_layer)

	_overlay_ctrl = _FrostOverlayControl.new()
	_overlay_ctrl.name = "FrostOverlayControl"
	_overlay_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_ctrl.setup(_bold_font)
	_overlay_layer.add_child(_overlay_ctrl)


func _prepare_frost_visuals() -> void:
	_frost_mat = null
	_modulate_targets.clear()
	_had_map_material_saved = false

	if is_instance_valid(_map_sprite) and _map_sprite.texture != null:
		_orig_map_material = _map_sprite.material
		_had_map_material_saved = true
		var shader_res: Resource = ResourceLoader.load(FROST_SHADER_PATH)
		if shader_res is Shader:
			_frost_mat = ShaderMaterial.new()
			_frost_mat.shader = shader_res as Shader
			var ep_uv := Vector2(0.5, 0.5)
			var aspect: float = 1.64
			if _has_bg_rect and _bg_local_rect.size.x > 1.0 and _bg_local_rect.size.y > 1.0:
				ep_uv = Vector2(
					clampf((_island_center.x - _bg_local_rect.position.x) / _bg_local_rect.size.x, 0.08, 0.92),
					clampf((_island_center.y - _bg_local_rect.position.y) / _bg_local_rect.size.y, 0.08, 0.92)
				)
				aspect = clampf(_bg_local_rect.size.x / _bg_local_rect.size.y, 0.5, 3.0)

			_frost_mat.set_shader_parameter("frost_amount", 0.0)
			_frost_mat.set_shader_parameter("wave_radius", 0.0)
			_frost_mat.set_shader_parameter("sparkle_intensity", 0.0)
			_frost_mat.set_shader_parameter("time_phase", 0.0)
			_frost_mat.set_shader_parameter("epicenter_uv", ep_uv)
			_frost_mat.set_shader_parameter("aspect_ratio", aspect)
			_map_sprite.material = _frost_mat
		else:
			_modulate_targets.append({"node": _map_sprite, "orig": _map_sprite.modulate})

	if is_instance_valid(_map_visual) and _map_visual != _map_sprite and _map_visual is CanvasItem:
		_modulate_targets.append({"node": _map_visual, "orig": (_map_visual as CanvasItem).modulate})

	if is_instance_valid(_decoration_layer) and _decoration_layer != _map_visual and _decoration_layer != _map_sprite:
		_modulate_targets.append({"node": _decoration_layer, "orig": _decoration_layer.modulate})

	if is_instance_valid(_ground_layer):
		_ground_layer.use_fallback_tint = (_frost_mat == null)


# =============================================================================
# CAMÉRA CINÉMATIQUE (PLAN LARGE -> ZOOM VERS LE PINGOUIN CENTRAL)
# =============================================================================

func _update_camera_rig(dt: float) -> void:
	if not is_instance_valid(_camera):
		return

	_shake_strength = maxf(_shake_strength - dt * 12.0, 0.0)
	_shake_phase += dt * 46.0

	var target_pos: Vector2 = _cam_wide_pos
	var target_zoom: Vector2 = _cam_wide_zoom

	if _elapsed < 1.35:
		var u: float = _ease_in_out_cubic(clampf(_elapsed / 1.30, 0.0, 1.0))
		target_pos = _cam_start_pos.lerp(_cam_wide_pos, u)
		target_zoom = _cam_start_zoom.lerp(_cam_wide_zoom, u)
	elif _elapsed < ACT2_END:
		target_pos = _cam_wide_pos
		target_zoom = _cam_wide_zoom
	elif _elapsed < 5.15:
		var u: float = _ease_in_out_cubic(clampf((_elapsed - ACT2_END) / 0.52, 0.0, 1.0))
		target_pos = _cam_wide_pos.lerp(_cam_stare_pos, u)
		target_zoom = _cam_wide_zoom.lerp(_cam_stare_zoom, u)
	else:
		target_pos = _cam_stare_pos
		target_zoom = _cam_stare_zoom

	_camera.position = target_pos
	_camera.zoom = target_zoom

	if _shake_strength > 0.05:
		var inv_z: float = 1.0 / maxf(_camera.zoom.x, 0.35)
		var sx: float = sin(_shake_phase * 1.2) * 0.72
		var sy: float = cos(_shake_phase * 1.5) * 0.72
		_camera.offset = Vector2(sx, sy) * _shake_strength * minf(inv_z, 1.5)
	else:
		_camera.offset = Vector2.ZERO


# =============================================================================
# CHORÉGRAPHIE DES 3 ACTES
# =============================================================================

func _update_acts(dt: float) -> void:
	# 1. Progression du shader glaciaire
	var frost_u: float = _ease_out_cubic(clampf(_elapsed / 1.85, 0.0, 1.0))
	var wave_u: float = _ease_out_cubic(clampf(_elapsed / 1.95, 0.0, 1.0))
	var sparkle_u: float = 0.65 + 0.30 * sin(_elapsed * 2.8)
	if _elapsed >= SHIFT_START:
		sparkle_u *= 0.25

	if _frost_mat != null:
		_frost_mat.set_shader_parameter("frost_amount", frost_u)
		_frost_mat.set_shader_parameter("wave_radius", lerpf(0.02, 1.85, wave_u))
		_frost_mat.set_shader_parameter("sparkle_intensity", clampf(sparkle_u, 0.0, 1.0))
		_frost_mat.set_shader_parameter("time_phase", _elapsed)

	var ice_tint: Color = Color.WHITE.lerp(Color(0.84, 0.94, 1.06, 1.0), frost_u)
	for entry: Dictionary in _modulate_targets:
		var target_node: Variant = entry.get("node", null)
		if is_instance_valid(target_node) and target_node is CanvasItem:
			var orig_col: Color = entry["orig"] as Color
			(target_node as CanvasItem).modulate = orig_col * ice_tint

	if is_instance_valid(_ground_layer):
		_ground_layer.frost_progress = frost_u

	# 2. Frisson glacial des bâtiments existants en Acte 1
	for rec: Dictionary in _building_records:
		var bld_var: Variant = rec["building"]
		if not is_instance_valid(bld_var) or not (bld_var is Node2D):
			continue
		var bld: Node2D = bld_var as Node2D
		var pt: float = float(rec["pop_t"])
		var orig_p: Vector2 = rec["orig_pos"] as Vector2
		var orig_m: Color = rec["orig_mod"] as Color
		if _elapsed >= pt:
			var u: float = clampf((_elapsed - pt) / 0.42, 0.0, 1.0)
			if u < 1.0:
				var shiv: float = sin(_elapsed * 65.0) * (1.0 - u) * 3.0
				bld.position = orig_p + Vector2(shiv, 0.0)
			else:
				bld.position = orig_p
			bld.modulate = orig_m.lerp(Color(0.88, 0.96, 1.08, orig_m.a), u)

	# 3. Flocons de neige tourbillonnants (Actes 1 & 2, figés dès le basculement sombre)
	if _elapsed < ACT2_END and is_instance_valid(_snow_layer):
		_snow_accum += dt * (44.0 if _elapsed < ACT1_END else 28.0)
		while _snow_accum >= 1.0:
			_snow_accum -= 1.0
			var sp: Vector2 = _pick_random_island_point() + Vector2(_rng.randf_range(-160.0, 160.0), -260.0)
			_snow_layer.spawn_flake(
				sp,
				Vector2(_rng.randf_range(-42.0, 26.0), _rng.randf_range(70.0, 138.0)),
				_rng.randf_range(2.6, 6.2),
				_rng.randf_range(2.2, 3.6)
			)

	# 4. Bandes cinéma & bannière supérieure (Actes 1 & 2)
	if is_instance_valid(_overlay_ctrl):
		var bar_in: float = _ease_out_cubic(clampf(_elapsed / 0.38, 0.0, 1.0))
		var bar_out: float = 1.0 - _ease_in_out_cubic(clampf((_elapsed - (TOTAL_DURATION - 0.35)) / 0.35, 0.0, 1.0))
		_overlay_ctrl.letterbox_ratio = minf(bar_in, bar_out)
		if _elapsed < ACT2_END:
			_overlay_ctrl.banner_alpha = bar_in
		else:
			_overlay_ctrl.banner_alpha = 1.0 - clampf((_elapsed - ACT2_END) / 0.22, 0.0, 1.0)

	# 5. Acte 2 : L'Invasion des Pingouins (2.0s -> 4.5s)
	if _elapsed >= ACT1_END and _elapsed < ACT2_END:
		if not _act2_started:
			_act2_started = true
			if is_instance_valid(_overlay_ctrl):
				_overlay_ctrl.set_banner("L'ÎLE SE TRANSFORME EN BANQUISE...", COL_ICE_LIGHT)
				_overlay_ctrl.trigger_flash(Color(0.86, 0.97, 1.0, 0.28), 0.32)
		_update_act2_penguins(dt)

	# 6. Acte 3 : Zoom + Double Klaxon Joyeux -> Bascule Sombre -> Push-In Choral (4.5s -> 11.5s)
	if _elapsed >= ACT2_END:
		if not _act3_started:
			_act3_started = true
			_bubbles.clear()
		_update_act3_closeup(dt)


func _update_act2_penguins(dt: float) -> void:
	for pr: Dictionary in _props:
		if not bool(pr["popped"]) and _elapsed >= float(pr["pop_t"]):
			pr["popped"] = true
			if String(pr["kind"]) != "pine":
				_play_sfx("place", _rng.randf_range(1.25, 1.65), -8.0)

	for pg: Dictionary in _penguins:
		var pt: float = float(pg["pop_t"])
		if _elapsed < pt:
			continue
		if not bool(pg["popped"]):
			pg["popped"] = true
			if bool(pg["is_star"]) or _rng.randf() < 0.45:
				_spawn_noot_bubble((pg["pos"] as Vector2) + Vector2(0.0, -68.0 * float(pg["scale"])))

		var home: Vector2 = pg["home"] as Vector2
		var age: float = _elapsed - pt
		var phase: float = float(pg["phase"])
		if bool(pg["is_star"]):
			pg["pos"] = home + Vector2(sin(age * 4.2) * 14.0, 0.0)
			pg["facing"] = 1.0 if cos(age * 4.2) >= 0.0 else -1.0
		elif bool(pg["sliding"]):
			var sx: float = sin(age * 2.2 + phase) * 46.0
			var sy: float = cos(age * 1.4 + phase) * 12.0
			pg["pos"] = _clamp_to_island(home + Vector2(sx, sy))
			pg["facing"] = 1.0 if cos(age * 2.2 + phase) >= 0.0 else -1.0
		else:
			var wx: float = sin(age * 2.6 + phase) * 18.0
			pg["pos"] = _clamp_to_island(home + Vector2(wx, 0.0))
			pg["facing"] = 1.0 if cos(age * 2.6 + phase) >= 0.0 else -1.0

	_bubble_accum += dt * 2.8
	while _bubble_accum >= 1.0:
		_bubble_accum -= 1.0
		var active_pgs: Array[Dictionary] = []
		for pg: Dictionary in _penguins:
			if bool(pg["popped"]):
				active_pgs.append(pg)
		if not active_pgs.is_empty():
			var pick: Dictionary = active_pgs[_rng.randi_range(0, active_pgs.size() - 1)]
			_spawn_noot_bubble((pick["pos"] as Vector2) + Vector2(_rng.randf_range(-8.0, 8.0), -68.0 * float(pick["scale"])))

	for i: int in range(_bubbles.size() - 1, -1, -1):
		var b: Dictionary = _bubbles[i]
		b["age"] = float(b["age"]) + dt
		b["pos"] = (b["pos"] as Vector2) + Vector2(0.0, -18.0 * dt)
		if float(b["age"]) >= float(b["life"]):
			_bubbles.remove_at(i)


func _update_act3_closeup(_dt: float) -> void:
	# Recentrage du pingouin central pendant le zoom initial (4.5s -> 4.95s)
	for pg: Dictionary in _penguins:
		if bool(pg["is_star"]):
			pg["pos"] = (pg["pos"] as Vector2).lerp(_star_penguin_pos, 0.35)
			pg["facing"] = 1.0
			pg["stare_u"] = clampf((_elapsed - SHIFT_START) / 0.40, 0.0, 1.0)
		else:
			pg["stare_u"] = clampf((_elapsed - SHIFT_START) / 0.65, 0.0, 1.0)

	# Audio 1 : Double klaxon joyeux "NOOT! NOOT!" à 4.95s
	if not _call_sfx_played and _elapsed >= CALL_START:
		_call_sfx_played = true
		_call_player = _play_wav_asset(WINTER_CALL_PATH, -1.0)

	# Audio 2 : Thème choral dramatique à 5.95s (9.05s jusqu'à 15.00s)
	if not _theme_sfx_played and _elapsed >= THEME_START:
		_theme_sfx_played = true
		_theme_player = _play_wav_asset(WINTER_THEME_PATH, 0.0)

	# Fondu doux du thème choral sur la toute fin
	if is_instance_valid(_theme_player) and _elapsed >= TOTAL_DURATION - 0.70:
		var fade_u: float = clampf((_elapsed - (TOTAL_DURATION - 0.70)) / 0.70, 0.0, 1.0)
		_theme_player.volume_db = lerpf(0.0, -24.0, fade_u)

	if not is_instance_valid(_overlay_ctrl):
		return

	# Fondu d'entrée dans le gros plan procédural plein écran (4.82s -> 5.02s) et sortie douce à la fin
	var cu_in: float = _ease_out_cubic(clampf((_elapsed - CLOSEUP_START) / 0.22, 0.0, 1.0))
	var cu_out: float = 1.0 - _ease_in_out_cubic(clampf((_elapsed - (TOTAL_DURATION - 0.38)) / 0.38, 0.0, 1.0))
	_overlay_ctrl.closeup_alpha = cu_in * cu_out

	# Acte 3A (4.95s -> 5.68s) : 2 honks joyeux synchronisés avec winter_call.wav (0.02-0.28s & 0.34-0.64s)
	var honk_amp: float = 0.0
	var honk_bob: float = 0.0
	var happy_text: String = ""
	if _elapsed >= CALL_START and _elapsed < SHIFT_START:
		var t_call: float = _elapsed - CALL_START
		if t_call >= 0.01 and t_call <= 0.30:
			var hu: float = clampf((t_call - 0.01) / 0.29, 0.0, 1.0)
			honk_amp = sin(hu * PI)
			honk_bob = sin(hu * PI) * 1.0
			happy_text = "NOOT!"
		elif t_call >= 0.33 and t_call <= 0.68:
			var hu2: float = clampf((t_call - 0.33) / 0.35, 0.0, 1.0)
			honk_amp = sin(hu2 * PI) * 1.12
			honk_bob = sin(hu2 * PI) * 1.18
			happy_text = "NOOT! NOOT!"
	_overlay_ctrl.honk_amp = honk_amp
	_overlay_ctrl.honk_bob = honk_bob
	_overlay_ctrl.happy_callout = happy_text

	# Acte 3B (5.68s -> 6.20s) : Bascule abrupte du joyeux au regard glaçant!
	var mood_u: float = 0.0
	if _elapsed >= SHIFT_START:
		if not _shift_flash_done:
			_shift_flash_done = true
			if is_instance_valid(_snow_layer):
				_snow_layer.frozen = true
			_overlay_ctrl.trigger_flash(Color(0.08, 0.07, 0.20, 0.42), 0.24)
		mood_u = _ease_in_out_cubic(clampf((_elapsed - SHIFT_START) / (SHIFT_END - SHIFT_START), 0.0, 1.0))
	_overlay_ctrl.mood = mood_u

	# Acte 3C (6.18s -> 15.00s) : Push-in hypnotique lent (1.0x -> 1.44x) sur le regard!
	var push_zoom: float = 1.0
	var stare_tremor: float = 0.0
	if _elapsed >= SHIFT_END:
		var pu: float = clampf((_elapsed - SHIFT_END) / (TOTAL_DURATION - SHIFT_END), 0.0, 1.0)
		push_zoom = lerpf(1.00, 1.44, _ease_in_out_cubic(pu) * 0.45 + pu * 0.55)
		stare_tremor = lerpf(0.25, 1.40, pu)
	_overlay_ctrl.closeup_zoom = push_zoom
	_overlay_ctrl.stare_tremor = stare_tremor

	# Légende glaçante "NOOT... NOOT..." synchronisée sur l'entrée et le climax du chœur!
	if _elapsed >= 11.40:
		_overlay_ctrl.ominous_caption = "NOOT...  NOOT..."
		_overlay_ctrl.caption_alpha = cu_out
	elif _elapsed >= 8.10:
		_overlay_ctrl.ominous_caption = "NOOT..."
		_overlay_ctrl.caption_alpha = clampf((_elapsed - 8.10) / 0.65, 0.0, 1.0) * cu_out
	else:
		_overlay_ctrl.ominous_caption = ""
		_overlay_ctrl.caption_alpha = 0.0


func _spawn_noot_bubble(pos: Vector2) -> void:
	if _bubbles.size() > 6:
		return
	for existing: Dictionary in _bubbles:
		if (existing["pos"] as Vector2).distance_to(pos) < 88.0:
			return
	_bubbles.append({
		"pos": pos,
		"text": "NOOT NOOT!",
		"age": 0.0,
		"life": 1.15
	})


func _update_visual_layers(dt: float) -> void:
	if is_instance_valid(_ground_layer):
		_ground_layer.step(dt, _elapsed)
	if is_instance_valid(_props_layer):
		_props_layer.step(dt, _elapsed)
	if is_instance_valid(_penguins_layer):
		_penguins_layer.step(dt, _elapsed, _elapsed >= SHIFT_START)
	if is_instance_valid(_snow_layer):
		_snow_layer.step(dt)
	if is_instance_valid(_overlay_ctrl):
		_overlay_ctrl.step(dt, _elapsed)


func _update_ambient_aftermath(dt: float) -> void:
	var t_now: float = TOTAL_DURATION + _idle_time
	if _frost_mat != null:
		_frost_mat.set_shader_parameter("time_phase", t_now)
		_frost_mat.set_shader_parameter("sparkle_intensity", 0.52 + 0.18 * sin(t_now * 2.2))

	if is_instance_valid(_snow_layer):
		_snow_layer.frozen = false
		_snow_accum += dt * 16.0
		while _snow_accum >= 1.0:
			_snow_accum -= 1.0
			var sp: Vector2 = _pick_random_island_point() + Vector2(_rng.randf_range(-120.0, 120.0), -220.0)
			_snow_layer.spawn_flake(
				sp,
				Vector2(_rng.randf_range(-24.0, 18.0), _rng.randf_range(46.0, 88.0)),
				_rng.randf_range(2.4, 5.2),
				_rng.randf_range(2.4, 3.8)
			)
		_snow_layer.step(dt)

	if is_instance_valid(_ground_layer):
		_ground_layer.step(dt, t_now)
	if is_instance_valid(_props_layer):
		_props_layer.step(dt, t_now)
	if is_instance_valid(_penguins_layer):
		_penguins_layer.step(dt, t_now, true)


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
# AUDIO SÉCURISÉ EN MODE HEADLESS (SFX + KLAXON + THÈME CHORAL)
# =============================================================================

func _play_wav_asset(res_path: String, volume_db: float) -> AudioStreamPlayer:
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


func _cleanup_music_players() -> void:
	if is_instance_valid(_call_player):
		_call_player.stop()
		_detach_and_free(_call_player)
	_call_player = null
	if is_instance_valid(_theme_player):
		_theme_player.stop()
		_detach_and_free(_theme_player)
	_theme_player = null


func _update_scheduled_sfx() -> void:
	while _next_sfx_idx < FROST_SFX_SCHEDULE.size():
		var item: Dictionary = FROST_SFX_SCHEDULE[_next_sfx_idx]
		if _elapsed >= float(item["t"]):
			_play_sfx(String(item["kind"]), float(item["pitch"]), float(item["db"]))
			_next_sfx_idx += 1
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
# FIN DE SÉQUENCE (BANQUISE & PINGOUINS VISIBLES DERRIÈRE L'ÉCRAN FINAL)
# =============================================================================

func _finish_sequence() -> void:
	if _is_finished:
		return
	_is_finished = true
	_is_playing = false
	_idle_alive = true

	if _frost_mat != null:
		_frost_mat.set_shader_parameter("frost_amount", 1.0)
		_frost_mat.set_shader_parameter("wave_radius", 2.0)
		_frost_mat.set_shader_parameter("sparkle_intensity", 0.55)

	for pg: Dictionary in _penguins:
		pg["popped"] = true
		pg["stare_u"] = 1.0
	_bubbles.clear()

	# Retirer la surcouche plein écran pour laisser l'overlay polaire net sur la banquise
	_detach_and_free(_overlay_layer)
	_overlay_layer = null
	_overlay_ctrl = null

	_cleanup_active_sfx()
	_cleanup_music_players()

	if is_instance_valid(_camera):
		_camera.position = _cam_wide_pos
		_camera.zoom = _cam_wide_zoom
		_camera.offset = Vector2.ZERO
	_unlock_camera()

	sequence_finished.emit()


# =============================================================================
# EASING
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
# COUCHE 1 : ONDE DE GEL & PLAQUES DE BANQUISE DÉRIVANTES
# =============================================================================

class _FrostGroundLayer extends Node2D:
	var frost_progress: float = 0.0
	var use_fallback_tint: bool = false

	var _island_poly: PackedVector2Array = PackedVector2Array()
	var _floes: Array[Dictionary] = []
	var _rings: Array[Dictionary] = []
	var _time: float = 0.0

	func setup(island_poly: PackedVector2Array, floes: Array[Dictionary]) -> void:
		_island_poly = island_poly
		_floes = floes

	func spawn_frost_ring(pos: Vector2, max_r: float, dur: float) -> void:
		_rings.append({"pos": pos, "max_r": max_r, "dur": maxf(dur, 0.1), "age": 0.0})

	func step(dt: float, elapsed: float) -> void:
		_time = elapsed
		for i: int in range(_rings.size() - 1, -1, -1):
			var r: Dictionary = _rings[i]
			r["age"] = float(r["age"]) + dt
			if float(r["age"]) >= float(r["dur"]):
				_rings.remove_at(i)
		queue_redraw()

	func _draw() -> void:
		if use_fallback_tint and frost_progress > 0.01 and _island_poly.size() >= 3:
			draw_colored_polygon(_island_poly, Color(0.84, 0.96, 1.0, 0.55 * frost_progress))

		for fl: Dictionary in _floes:
			var pt: float = float(fl["pop_t"])
			if _time < pt:
				continue
			var u: float = clampf((_time - pt) / 0.55, 0.0, 1.0)
			var pop: float = 1.0 - pow(1.0 - u, 3.0)
			var pos: Vector2 = (fl["pos"] as Vector2) + Vector2(sin(_time * 1.1 + float(fl["phase"])) * 6.0, cos(_time * 0.9 + float(fl["phase"])) * 3.0)
			var rx: float = float(fl["rx"]) * pop
			var ry: float = float(fl["ry"]) * pop
			_draw_ice_floe(pos, rx, ry)

		for r: Dictionary in _rings:
			var u: float = clampf(float(r["age"]) / float(r["dur"]), 0.0, 1.0)
			var rad: float = lerpf(16.0, float(r["max_r"]), 1.0 - pow(1.0 - u, 3.0))
			var alpha: float = (1.0 - u) * 0.85
			draw_arc(r["pos"] as Vector2, rad, 0.0, TAU, 72, Color(0.45, 0.90, 1.0, alpha), lerpf(20.0, 4.0, u), true)
			draw_arc(r["pos"] as Vector2, maxf(rad - 8.0, 2.0), 0.0, TAU, 72, Color(0.96, 0.99, 1.0, alpha * 0.8), lerpf(8.0, 2.0, u), true)

	func _draw_ice_floe(pos: Vector2, rx: float, ry: float) -> void:
		var poly := PackedVector2Array([
			pos + Vector2(-rx, -ry * 0.15),
			pos + Vector2(-rx * 0.55, -ry * 0.92),
			pos + Vector2(rx * 0.25, -ry),
			pos + Vector2(rx * 0.95, -ry * 0.35),
			pos + Vector2(rx * 0.78, ry * 0.75),
			pos + Vector2(-rx * 0.20, ry * 0.96),
			pos + Vector2(-rx * 0.88, ry * 0.55)
		])
		var thick_poly := PackedVector2Array()
		for p: Vector2 in poly:
			thick_poly.append(p + Vector2(0.0, 7.0))
		draw_colored_polygon(thick_poly, Color("#56B8E6"))
		draw_colored_polygon(poly, Color("#EFFAFF"))
		draw_polyline(poly + PackedVector2Array([poly[0]]), Color("#162338"), 2.0, true)


# =============================================================================
# COUCHE 2 : IGLOOS, ICEBERGS, SAPINS GIVRÉS & CHAPEAUX DE NEIGE
# =============================================================================

class _ArcticPropsLayer extends Node2D:
	var _props: Array[Dictionary] = []
	var _snow_caps: Array[Dictionary] = []
	var _time: float = 0.0

	func setup(props: Array[Dictionary], snow_caps: Array[Dictionary]) -> void:
		_props = props
		_snow_caps = snow_caps

	func step(_dt: float, elapsed: float) -> void:
		_time = elapsed
		queue_redraw()

	func _draw() -> void:
		for cap: Dictionary in _snow_caps:
			var pt: float = float(cap["pop_t"])
			if _time < pt:
				continue
			var u: float = clampf((_time - pt) / 0.40, 0.0, 1.0)
			var pop: float = _ease_out_back_local(u)
			_draw_snow_cap(cap["pos"] as Vector2, float(cap["width"]) * pop)

		for pr: Dictionary in _props:
			var pt: float = float(pr["pop_t"])
			if _time < pt:
				continue
			var u: float = clampf((_time - pt) / 0.48, 0.0, 1.0)
			var pop: float = _ease_out_back_local(u)
			if pop <= 0.01:
				continue
			var pos: Vector2 = pr["pos"] as Vector2
			var sc: float = float(pr["scale"]) * pop
			match String(pr["kind"]):
				"igloo":
					_draw_igloo(pos, sc)
				"iceberg":
					_draw_iceberg(pos, sc, int(pr["variant"]))
				_:
					_draw_frosted_pine(pos, sc)

	func _draw_snow_cap(pos: Vector2, w: float) -> void:
		if w <= 4.0:
			return
		var hw: float = w * 0.5
		var cap_poly := PackedVector2Array([
			pos + Vector2(-hw, 2.0),
			pos + Vector2(-hw * 0.72, -10.0),
			pos + Vector2(0.0, -13.0),
			pos + Vector2(hw * 0.72, -10.0),
			pos + Vector2(hw, 2.0),
			pos + Vector2(hw * 0.65, 6.0),
			pos + Vector2(hw * 0.25, 2.0),
			pos + Vector2(-hw * 0.20, 7.0),
			pos + Vector2(-hw * 0.65, 3.0)
		])
		draw_colored_polygon(cap_poly, Color("#F7FCFF"))
		draw_polyline(cap_poly + PackedVector2Array([cap_poly[0]]), Color("#162338"), 1.6, true)
		for ix: float in [-hw * 0.55, 0.0, hw * 0.50]:
			var ic := PackedVector2Array([
				pos + Vector2(ix - 3.0, 3.5),
				pos + Vector2(ix + 3.0, 3.5),
				pos + Vector2(ix, 12.5)
			])
			draw_colored_polygon(ic, Color("#8CE3FF"))

	func _draw_igloo(pos: Vector2, sc: float) -> void:
		var r: float = 36.0 * sc
		var outline := Color("#162338")
		_draw_ellipse(pos + Vector2(3.0 * sc, 5.0 * sc), Vector2(r * 1.18, r * 0.34), Color(0.16, 0.34, 0.54, 0.25))

		var dome := PackedVector2Array()
		for i: int in range(19):
			var a: float = PI + (PI * float(i) / 18.0)
			dome.append(pos + Vector2(cos(a) * r, sin(a) * r * 0.88))
		draw_colored_polygon(dome, Color("#F7FCFF"))

		var shade := PackedVector2Array()
		for i: int in range(10):
			var a: float = PI * 1.48 + (PI * 0.52 * float(i) / 9.0)
			shade.append(pos + Vector2(cos(a) * r, sin(a) * r * 0.88))
		shade.append(pos + Vector2(r * 0.25, 0.0))
		draw_colored_polygon(shade, Color("#CFE8FA"))

		for row: int in range(1, 3):
			var yf: float = -r * 0.29 * float(row)
			var half_x: float = sqrt(maxf(1.0 - pow(yf / (r * 0.88), 2.0), 0.05)) * r
			draw_line(pos + Vector2(-half_x, yf), pos + Vector2(half_x, yf), Color("#8CC2E6"), 1.5, true)
		draw_line(pos + Vector2(-r * 0.42, -r * 0.29), pos + Vector2(-r * 0.46, 0.0), Color("#8CC2E6"), 1.4, true)
		draw_line(pos + Vector2(r * 0.35, -r * 0.29), pos + Vector2(r * 0.38, 0.0), Color("#8CC2E6"), 1.4, true)
		draw_line(pos + Vector2(0.0, -r * 0.58), pos + Vector2(0.0, -r * 0.29), Color("#8CC2E6"), 1.4, true)

		draw_polyline(dome, outline, 2.2, true)
		draw_line(pos + Vector2(-r, 0.0), pos + Vector2(r, 0.0), outline, 2.0, true)

		var tun_c := pos + Vector2(-r * 0.12, 2.0 * sc)
		var tun_r: float = 16.0 * sc
		var tun_outer := PackedVector2Array()
		for i: int in range(13):
			var a: float = PI + (PI * float(i) / 12.0)
			tun_outer.append(tun_c + Vector2(cos(a) * tun_r, sin(a) * tun_r))
		draw_colored_polygon(tun_outer, Color("#E3F4FF"))
		draw_polyline(tun_outer, outline, 2.0, true)

		var tun_inner := PackedVector2Array()
		for i: int in range(13):
			var a: float = PI + (PI * float(i) / 12.0)
			tun_inner.append(tun_c + Vector2(cos(a) * tun_r * 0.68, sin(a) * tun_r * 0.72))
		draw_colored_polygon(tun_inner, Color("#122645"))

	func _draw_iceberg(pos: Vector2, sc: float, variant: int) -> void:
		var w: float = (44.0 + float(variant) * 6.0) * sc
		var h: float = (62.0 + float(variant) * 10.0) * sc
		var outline := Color("#162338")
		_draw_ellipse(pos + Vector2(3.0 * sc, 4.0 * sc), Vector2(w * 0.85, 11.0 * sc), Color(0.14, 0.34, 0.56, 0.24))

		var left_f := PackedVector2Array([
			pos + Vector2(-w * 0.72, 0.0),
			pos + Vector2(-w * 0.48, -h * 0.58),
			pos + Vector2(-w * 0.05, -h),
			pos + Vector2(w * 0.08, 0.0)
		])
		draw_colored_polygon(left_f, Color("#8CE3FF"))

		var right_f := PackedVector2Array([
			pos + Vector2(-w * 0.05, -h),
			pos + Vector2(w * 0.42, -h * 0.62),
			pos + Vector2(w * 0.72, 0.0),
			pos + Vector2(w * 0.08, 0.0)
		])
		draw_colored_polygon(right_f, Color("#3BAEE0"))

		var crest := PackedVector2Array([
			pos + Vector2(-w * 0.42, -h * 0.52),
			pos + Vector2(-w * 0.05, -h),
			pos + Vector2(w * 0.14, -h * 0.56),
			pos + Vector2(-w * 0.08, -h * 0.38)
		])
		draw_colored_polygon(crest, Color("#F7FCFF"))

		var spur := PackedVector2Array([
			pos + Vector2(w * 0.25, 0.0),
			pos + Vector2(w * 0.58, -h * 0.46),
			pos + Vector2(w * 0.85, 0.0)
		])
		draw_colored_polygon(spur, Color("#5CCBF2"))
		draw_polyline(spur + PackedVector2Array([spur[0]]), outline, 1.8, true)

		var outer := PackedVector2Array([
			pos + Vector2(-w * 0.72, 0.0),
			pos + Vector2(-w * 0.48, -h * 0.58),
			pos + Vector2(-w * 0.05, -h),
			pos + Vector2(w * 0.42, -h * 0.62),
			pos + Vector2(w * 0.72, 0.0)
		])
		draw_polyline(outer + PackedVector2Array([outer[0]]), outline, 2.2, true)
		draw_line(pos + Vector2(-w * 0.05, -h), pos + Vector2(w * 0.08, 0.0), outline, 1.5, true)

	func _draw_frosted_pine(pos: Vector2, sc: float) -> void:
		var outline := Color("#162338")
		_draw_ellipse(pos + Vector2(2.0 * sc, 2.0 * sc), Vector2(16.0 * sc, 5.5 * sc), Color(0.14, 0.32, 0.50, 0.22))
		draw_rect(Rect2(pos.x - 3.5 * sc, pos.y - 12.0 * sc, 7.0 * sc, 12.0 * sc), Color("#6B4C35"), true)
		for tier: int in range(3):
			var ty: float = pos.y - (12.0 + float(tier) * 11.5) * sc
			var tw: float = (20.0 - float(tier) * 3.8) * sc
			var th: float = (18.0 - float(tier) * 2.0) * sc
			var tri := PackedVector2Array([
				Vector2(pos.x - tw, ty),
				Vector2(pos.x, ty - th),
				Vector2(pos.x + tw, ty)
			])
			draw_colored_polygon(tri, Color("#246B7A"))
			var snow_cap := PackedVector2Array([
				Vector2(pos.x - tw * 0.62, ty - th * 0.42),
				Vector2(pos.x, ty - th),
				Vector2(pos.x + tw * 0.62, ty - th * 0.42),
				Vector2(pos.x + tw * 0.22, ty - th * 0.26),
				Vector2(pos.x - tw * 0.18, ty - th * 0.34)
			])
			draw_colored_polygon(snow_cap, Color("#F7FCFF"))
			draw_polyline(tri + PackedVector2Array([tri[0]]), outline, 1.5, true)

	func _draw_ellipse(center: Vector2, radii: Vector2, col: Color) -> void:
		if radii.x <= 0.5 or radii.y <= 0.5:
			return
		var pts := PackedVector2Array()
		for i: int in range(18):
			var a: float = TAU * float(i) / 18.0
			pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
		draw_colored_polygon(pts, col)

	func _ease_out_back_local(t: float) -> float:
		var c1: float = 1.70158
		var c3: float = c1 + 1.0
		var x: float = clampf(t, 0.0, 1.0) - 1.0
		return 1.0 + c3 * x * x * x + c1 * x * x


# =============================================================================
# COUCHE 3 : COLONIE DE PINGOUINS CARTOON + BULLES "NOOT NOOT!"
# =============================================================================

class _PenguinColonyLayer extends Node2D:
	var _penguins: Array[Dictionary] = []
	var _bubbles: Array[Dictionary] = []
	var _font: Font = null
	var _time: float = 0.0
	var _is_stare_act: bool = false

	func setup(penguins: Array[Dictionary], bubbles: Array[Dictionary], font: Font) -> void:
		_penguins = penguins
		_bubbles = bubbles
		_font = font

	func step(_dt: float, elapsed: float, is_stare_act: bool) -> void:
		_time = elapsed
		_is_stare_act = is_stare_act
		queue_redraw()

	func _draw() -> void:
		for pg: Dictionary in _penguins:
			if not bool(pg["is_star"]):
				_draw_penguin(pg)
		for pg: Dictionary in _penguins:
			if bool(pg["is_star"]):
				_draw_penguin(pg)

		if not _is_stare_act and _font != null:
			for b: Dictionary in _bubbles:
				_draw_speech_bubble(b)

	func _draw_penguin(pg: Dictionary) -> void:
		var pt: float = float(pg["pop_t"])
		if _time < pt:
			return
		var u: float = clampf((_time - pt) / 0.36, 0.0, 1.0)
		var pop: float = _ease_out_back_local(u)
		if pop <= 0.01:
			return

		var pos: Vector2 = pg["pos"] as Vector2
		var sc: float = float(pg["scale"]) * pop
		var facing: float = float(pg["facing"])
		var phase: float = float(pg["phase"])
		var is_star: bool = bool(pg["is_star"])
		var stare_u: float = float(pg["stare_u"])
		var sliding: bool = bool(pg["sliding"]) and not _is_stare_act

		var waddle_rot: float = 0.0
		var hop_y: float = 0.0
		var flap_ang: float = 0.0
		if not _is_stare_act:
			if sliding:
				waddle_rot = 0.72 * facing
				hop_y = -2.0
				flap_ang = sin(_time * 12.0 + phase) * 0.35
			else:
				waddle_rot = sin(_time * 9.5 + phase) * 0.14
				hop_y = -absf(sin(_time * 9.5 + phase)) * 4.5 * sc
				flap_ang = sin(_time * 11.0 + phase) * 0.32

		_draw_ellipse(pos + Vector2(0.0, 3.0 * sc), Vector2(16.0 * sc, 5.5 * sc), Color(0.12, 0.24, 0.42, 0.28))

		if sliding:
			for k: int in range(3):
				var tx: float = -facing * (16.0 + float(k) * 9.0) * sc
				draw_circle(pos + Vector2(tx, -2.0 * sc), (5.5 - float(k) * 1.2) * sc, Color(0.96, 0.99, 1.0, 0.72 - float(k) * 0.2))

		draw_set_transform(pos + Vector2(0.0, hop_y), waddle_rot, Vector2(sc * facing, sc))

		for fx: float in [-6.5, 6.5]:
			_draw_ellipse(Vector2(fx, -1.5), Vector2(6.2, 3.0), Color("#FF8A2B"))
			_draw_ellipse_outline(Vector2(fx, -1.5), Vector2(6.2, 3.0), Color("#162338"), 1.5)

		for side: float in [-1.0, 1.0]:
			var fa: float = side * (0.35 + flap_ang)
			var wing_base := Vector2(side * 12.5, -21.0)
			var wdir := Vector2(side * cos(fa), sin(absf(fa)) + 0.55).normalized()
			var wperp := Vector2(-wdir.y, wdir.x)
			var wing_poly := PackedVector2Array([
				wing_base - wperp * 3.5,
				wing_base + wdir * 13.5 - wperp * 2.2,
				wing_base + wdir * 16.0,
				wing_base + wdir * 12.0 + wperp * 3.2,
				wing_base + wperp * 3.5
			])
			draw_colored_polygon(wing_poly, Color("#141926"))
			draw_polyline(wing_poly + PackedVector2Array([wing_poly[0]]), Color("#0C101A"), 1.3, true)

		_draw_ellipse(Vector2(0.0, -18.5), Vector2(14.5, 17.5), Color("#141926"))
		_draw_ellipse(Vector2(0.0, -15.5), Vector2(9.8, 12.8), Color("#F7FCFF"))
		draw_circle(Vector2(0.0, -34.0), 12.8, Color("#141926"))
		draw_arc(Vector2(-3.0, -37.0), 8.2, PI * 1.15, PI * 1.52, 10, Color(0.28, 0.34, 0.48, 0.72), 2.2, true)

		var eye_r: float = lerpf(3.8, 4.9, stare_u) if is_star else 3.8
		for ex: float in [-5.2, 5.2]:
			draw_circle(Vector2(ex, -35.2), eye_r, Color("#F7FCFF"))
			if is_star and stare_u > 0.15:
				draw_circle(Vector2(ex, -35.2), eye_r * 0.68, Color("#0E1018"))
				draw_circle(Vector2(ex, -35.2), 1.35 * stare_u, Color("#D61F2E"))
				draw_circle(Vector2(ex, -33.6), 1.1, Color("#F7FCFF"))
			else:
				draw_circle(Vector2(ex + 0.9, -35.2), 2.1, Color("#141926"))
				draw_circle(Vector2(ex + 1.5, -36.0), 0.85, Color.WHITE)

		if is_star and stare_u > 0.25:
			_draw_ellipse(Vector2(0.0, -29.8), Vector2(6.6, 4.2), Color("#C96557"))
			_draw_ellipse(Vector2(0.0, -30.4), Vector2(5.4, 2.8), Color("#8C4E45"))
			_draw_ellipse_outline(Vector2(0.0, -29.8), Vector2(6.6, 4.2), Color("#141926"), 1.3)
		else:
			var beak := PackedVector2Array([
				Vector2(-4.8, -30.5),
				Vector2(4.8, -30.5),
				Vector2(0.0, -25.2)
			])
			draw_colored_polygon(beak, Color("#FF8A2B"))
			draw_polyline(beak + PackedVector2Array([beak[0]]), Color("#162338"), 1.3, true)

		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _draw_speech_bubble(b: Dictionary) -> void:
		var age: float = float(b["age"])
		var life: float = maxf(float(b["life"]), 0.01)
		var u: float = clampf(age / life, 0.0, 1.0)
		var alpha: float = minf(u * 6.0, 1.0) * (1.0 - maxf((u - 0.68) / 0.32, 0.0))
		if alpha <= 0.01:
			return

		var pos: Vector2 = b["pos"] as Vector2
		var text: String = String(b["text"])
		var fsize: int = 16
		var sz: Vector2 = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, fsize)
		var bw: float = sz.x + 22.0
		var bh: float = sz.y + 10.0
		var rect := Rect2(pos.x - bw * 0.5, pos.y - bh * 0.5, bw, bh)

		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.97, 0.99, 1.0, 0.95 * alpha)
		style.border_width_left = 2
		style.border_width_top = 2
		style.border_width_right = 2
		style.border_width_bottom = 2
		style.border_color = Color(0.09, 0.14, 0.22, alpha)
		style.corner_radius_top_left = 12
		style.corner_radius_top_right = 12
		style.corner_radius_bottom_right = 12
		style.corner_radius_bottom_left = 12
		draw_style_box(style, rect)

		var tail := PackedVector2Array([
			Vector2(pos.x - 5.0, rect.end.y - 1.0),
			Vector2(pos.x + 5.0, rect.end.y - 1.0),
			Vector2(pos.x, rect.end.y + 8.0)
		])
		draw_colored_polygon(tail, Color(0.97, 0.99, 1.0, 0.95 * alpha))

		draw_string(
			_font,
			Vector2(pos.x - sz.x * 0.5, pos.y + sz.y * 0.28),
			text,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			fsize,
			Color(0.09, 0.14, 0.22, alpha)
		)

	func _draw_ellipse(center: Vector2, radii: Vector2, col: Color) -> void:
		var pts := PackedVector2Array()
		for i: int in range(18):
			var a: float = TAU * float(i) / 18.0
			pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
		draw_colored_polygon(pts, col)

	func _draw_ellipse_outline(center: Vector2, radii: Vector2, col: Color, width: float) -> void:
		var pts := PackedVector2Array()
		for i: int in range(19):
			var a: float = TAU * float(i) / 18.0
			pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
		draw_polyline(pts, col, width, true)

	func _ease_out_back_local(t: float) -> float:
		var c1: float = 1.70158
		var c3: float = c1 + 1.0
		var x: float = clampf(t, 0.0, 1.0) - 1.0
		return 1.0 + c3 * x * x * x + c1 * x * x


# =============================================================================
# COUCHE 4 : FLOCONS DE NEIGE
# =============================================================================

class _SnowParticlesLayer extends Node2D:
	var frozen: bool = false
	var _flakes: Array[Dictionary] = []

	func spawn_flake(pos: Vector2, vel: Vector2, r: float, life: float) -> void:
		if _flakes.size() > 140:
			return
		_flakes.append({
			"pos": pos,
			"vel": vel,
			"r": r,
			"age": 0.0,
			"life": life,
			"phase": randf() * TAU
		})

	func step(dt: float) -> void:
		if not frozen:
			for i: int in range(_flakes.size() - 1, -1, -1):
				var f: Dictionary = _flakes[i]
				f["age"] = float(f["age"]) + dt
				if float(f["age"]) >= float(f["life"]):
					_flakes.remove_at(i)
					continue
				var v: Vector2 = f["vel"] as Vector2
				var sway: float = sin(float(f["age"]) * 3.4 + float(f["phase"])) * 24.0
				f["pos"] = (f["pos"] as Vector2) + (v + Vector2(sway, 0.0)) * dt
		queue_redraw()

	func _draw() -> void:
		for f: Dictionary in _flakes:
			var u: float = clampf(float(f["age"]) / float(f["life"]), 0.0, 1.0)
			var alpha: float = sin(minf(u * 4.0, PI * 0.5)) * (1.0 - maxf((u - 0.78) / 0.22, 0.0))
			if alpha <= 0.01:
				continue
			var pos: Vector2 = f["pos"] as Vector2
			var r: float = float(f["r"])
			draw_circle(pos, r, Color(0.95, 0.99, 1.0, 0.88 * alpha))
			draw_circle(pos, r * 0.45, Color(0.68, 0.92, 1.0, 0.95 * alpha))


# =============================================================================
# COUCHE 5 : GROS PLAN PROCÉDURAL ANIMÉ ("NOOT! NOOT!" -> REGARD SOMBRE!)
# =============================================================================

class _FrostOverlayControl extends Control:
	var letterbox_ratio: float = 0.0
	var banner_alpha: float = 0.0
	var closeup_alpha: float = 0.0
	var closeup_zoom: float = 1.0
	var mood: float = 0.0 # 0.0 = klaxon joyeux ciel clair, 1.0 = regard glaçant clair-obscur
	var honk_amp: float = 0.0
	var honk_bob: float = 0.0
	var happy_callout: String = ""
	var stare_tremor: float = 0.0
	var ominous_caption: String = ""
	var caption_alpha: float = 0.0

	var _font: Font = null
	var _vignette_tex: GradientTexture2D = null
	var _cheek_glow_tex: GradientTexture2D = null
	var _brow_shadow_tex: GradientTexture2D = null
	var _beak_sheen_tex: GradientTexture2D = null
	var _banner_text: String = ""
	var _banner_accent: Color = Color("#8CE3FF")
	var _banner_pop: float = 1.0
	var _flash_color: Color = Color(0.85, 0.96, 1.0, 0.0)
	var _flash_age: float = 0.0
	var _flash_dur: float = 0.0
	var _time: float = 0.0

	func _init() -> void:
		var grad := Gradient.new()
		grad.offsets = PackedFloat32Array([0.0, 0.45, 0.82, 1.0])
		grad.colors = PackedColorArray([
			Color(0.05, 0.04, 0.14, 0.0),
			Color(0.05, 0.04, 0.14, 0.08),
			Color(0.05, 0.04, 0.14, 0.62),
			Color(0.03, 0.02, 0.09, 0.92)
		])
		_vignette_tex = GradientTexture2D.new()
		_vignette_tex.width = 128
		_vignette_tex.height = 128
		_vignette_tex.fill = GradientTexture2D.FILL_RADIAL
		_vignette_tex.fill_from = Vector2(0.5, 0.5)
		_vignette_tex.fill_to = Vector2(1.0, 0.5)
		_vignette_tex.gradient = grad

		var cg := Gradient.new()
		cg.offsets = PackedFloat32Array([0.0, 0.48, 0.82, 1.0])
		cg.colors = PackedColorArray([
			Color(0.32, 0.43, 0.54, 0.62),
			Color(0.24, 0.34, 0.44, 0.36),
			Color(0.14, 0.21, 0.30, 0.10),
			Color(0.08, 0.12, 0.18, 0.0)
		])
		_cheek_glow_tex = GradientTexture2D.new()
		_cheek_glow_tex.width = 128
		_cheek_glow_tex.height = 128
		_cheek_glow_tex.fill = GradientTexture2D.FILL_RADIAL
		_cheek_glow_tex.fill_from = Vector2(0.5, 0.5)
		_cheek_glow_tex.fill_to = Vector2(1.0, 0.5)
		_cheek_glow_tex.gradient = cg

		var bg := Gradient.new()
		bg.offsets = PackedFloat32Array([0.0, 0.65, 1.0])
		bg.colors = PackedColorArray([
			Color(0.015, 0.018, 0.028, 0.95),
			Color(0.015, 0.018, 0.028, 0.60),
			Color(0.015, 0.018, 0.028, 0.0)
		])
		_brow_shadow_tex = GradientTexture2D.new()
		_brow_shadow_tex.width = 128
		_brow_shadow_tex.height = 128
		_brow_shadow_tex.fill = GradientTexture2D.FILL_RADIAL
		_brow_shadow_tex.fill_from = Vector2(0.5, 0.5)
		_brow_shadow_tex.fill_to = Vector2(1.0, 0.5)
		_brow_shadow_tex.gradient = bg

		var sg := Gradient.new()
		sg.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
		sg.colors = PackedColorArray([
			Color(0.76, 0.55, 0.50, 0.52),
			Color(0.64, 0.43, 0.38, 0.24),
			Color(0.50, 0.28, 0.24, 0.0)
		])
		_beak_sheen_tex = GradientTexture2D.new()
		_beak_sheen_tex.width = 96
		_beak_sheen_tex.height = 96
		_beak_sheen_tex.fill = GradientTexture2D.FILL_RADIAL
		_beak_sheen_tex.fill_from = Vector2(0.5, 0.5)
		_beak_sheen_tex.fill_to = Vector2(1.0, 0.5)
		_beak_sheen_tex.gradient = sg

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

		# 1. GROS PLAN PROCÉDURAL PLEIN ÉCRAN (Acte 3A joyeux -> 3B bascule -> 3C regard!)
		if closeup_alpha > 0.01:
			_draw_arctic_closeup(s, closeup_alpha)

		# 2. Flash ponctuel
		if _flash_dur > 0.0:
			var u: float = clampf(_flash_age / _flash_dur, 0.0, 1.0)
			var fade: float = (1.0 - u) * (1.0 - u)
			draw_rect(Rect2(Vector2.ZERO, s), Color(_flash_color.r, _flash_color.g, _flash_color.b, _flash_color.a * fade), true)

		# 3. Bandes cinéma (arctiques en Actes 1-2, noires bordure cramoisie en Acte 3C)
		var bar_h: float = 0.0
		if letterbox_ratio > 0.005:
			var cinema_tall: float = lerpf(0.038, 0.078, clampf(mood, 0.0, 1.0))
			bar_h = clampf(s.y * cinema_tall, 18.0, 56.0) * letterbox_ratio
			var bar_col: Color = Color("#0D1B30").lerp(Color("#05050B"), mood)
			var trim_col: Color = Color(0.55, 0.89, 1.0, 0.85).lerp(Color(0.84, 0.16, 0.24, 0.65), mood)
			trim_col.a *= letterbox_ratio
			draw_rect(Rect2(0.0, 0.0, s.x, bar_h), bar_col, true)
			draw_rect(Rect2(0.0, bar_h - 2.0, s.x, 2.0), trim_col, true)
			draw_rect(Rect2(0.0, s.y - bar_h, s.x, bar_h), bar_col, true)
			draw_rect(Rect2(0.0, s.y - bar_h, s.x, 2.0), trim_col, true)

		# 4. Bannière polaire supérieure (Actes 1 & 2)
		if _banner_text != "" and _font != null and banner_alpha > 0.02:
			var fsize: int = 21
			var tsz: Vector2 = _font.get_string_size(_banner_text, HORIZONTAL_ALIGNMENT_CENTER, -1, fsize)
			var pop_s: float = lerpf(0.88, 1.0, 1.0 - pow(1.0 - _banner_pop, 3.0))
			var bw: float = clampf((tsz.x + 56.0) * pop_s, 300.0, s.x - 40.0)
			var bh: float = 42.0
			var bx: float = (s.x - bw) * 0.5
			var by: float = bar_h + 14.0

			var style := StyleBoxFlat.new()
			style.bg_color = Color(0.07, 0.16, 0.28, 0.94 * banner_alpha)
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
				Color(0.95, 0.99, 1.0, banner_alpha)
			)

		# 5. Légende dramatique "NOOT... NOOT..." au climax choral (Acte 3C)
		if ominous_caption != "" and _font != null and caption_alpha > 0.02:
			var csize: int = 40
			var csz: Vector2 = _font.get_string_size(ominous_caption, HORIZONTAL_ALIGNMENT_CENTER, -1, csize)
			var cx: float = (s.x - csz.x) * 0.5
			var cy: float = s.y - bar_h - 24.0
			draw_string(_font, Vector2(cx + 3.0, cy + 3.0), ominous_caption, HORIZONTAL_ALIGNMENT_LEFT, -1, csize, Color(0.02, 0.02, 0.05, 0.94 * caption_alpha))
			draw_string(_font, Vector2(cx - 1.5, cy), ominous_caption, HORIZONTAL_ALIGNMENT_LEFT, -1, csize, Color(0.88, 0.16, 0.24, 0.48 * caption_alpha))
			draw_string(_font, Vector2(cx, cy), ominous_caption, HORIZONTAL_ALIGNMENT_LEFT, -1, csize, Color(0.96, 0.98, 1.0, caption_alpha))

	func _draw_arctic_closeup(s: Vector2, alpha: float) -> void:
		var m: float = clampf(mood, 0.0, 1.0)

		# ---------------------------------------------------------
		# 1. FOND DÉGRADÉ : Ciel arctique gai -> Indigo-violet profond!
		# ---------------------------------------------------------
		var happy_top := Color("#6CD8FF")
		var happy_mid := Color("#BDEEFF")
		var happy_bot := Color("#EBF9FF")

		var dark_top := Color("#191736")
		var dark_mid := Color("#302C60")
		var dark_bot := Color("#23224A")

		var c_top: Color = happy_top.lerp(dark_top, m)
		var c_mid: Color = happy_mid.lerp(dark_mid, m)
		var c_bot: Color = happy_bot.lerp(dark_bot, m)
		c_top.a = alpha
		c_mid.a = alpha
		c_bot.a = alpha

		const BG_BANDS: int = 18
		var band_h: float = s.y / float(BG_BANDS)
		for i: int in range(BG_BANDS):
			var u: float = float(i) / float(BG_BANDS - 1)
			var bc: Color = c_top.lerp(c_mid, u * 2.0) if u < 0.5 else c_mid.lerp(c_bot, (u - 0.5) * 2.0)
			draw_rect(Rect2(0.0, float(i) * band_h, s.x, band_h + 1.5), bc, true)

		# Rayons joyeux & nuages arctiques pendant Acte 3A (disparaissent à la bascule!)
		if m < 0.95:
			var happy_a: float = (1.0 - m) * alpha
			var center_bg := s * 0.5
			var ray_r: float = s.length() * 0.65
			for i: int in range(16):
				var a: float = (TAU * float(i) / 16.0) + _time * 0.45
				var ray := PackedVector2Array([
					center_bg,
					center_bg + Vector2(cos(a - 0.07) * ray_r, sin(a - 0.07) * ray_r),
					center_bg + Vector2(cos(a + 0.07) * ray_r, sin(a + 0.07) * ray_r)
				])
				draw_colored_polygon(ray, Color(1.0, 1.0, 1.0, 0.22 * happy_a))

		# ---------------------------------------------------------
		# 2. REPÈRE DU PORTRAIT (Push-in lent + rebond joyeux en 3A)
		# ---------------------------------------------------------
		var base_r: float = minf(s.x * 0.34, s.y * 0.425) * closeup_zoom
		var bob_y: float = -honk_bob * base_r * 0.07 * (1.0 - m)
		var squash_x: float = 1.0 - honk_bob * 0.045 * (1.0 - m)
		var squash_y: float = 1.0 + honk_bob * 0.055 * (1.0 - m)
		var micro_sh := Vector2.ZERO
		if stare_tremor > 0.05 and m > 0.5:
			micro_sh = Vector2(sin(_time * 43.0), cos(_time * 57.0)) * stare_tremor * m

		var head_c := Vector2(s.x * 0.5, s.y * 0.505) + Vector2(0.0, bob_y) + micro_sh
		draw_set_transform(head_c, 0.0, Vector2(squash_x, squash_y))

		# ---------------------------------------------------------
		# 3. COU & ÉPAULES NOIRES + REFLET BLEU ARDOISE SOUS LE MENTON
		# ---------------------------------------------------------
		var shoulder_pts := _make_organic_oval(Vector2(-0.02 * base_r, 1.18 * base_r), Vector2(0.84 * base_r, 0.42 * base_r), 36)
		draw_colored_polygon(shoulder_pts, Color(0.022, 0.026, 0.042, alpha))
		if m > 0.05 and _cheek_glow_tex != null:
			draw_texture_rect(
				_cheek_glow_tex,
				Rect2(-0.48 * base_r, 0.90 * base_r, 0.96 * base_r, 0.34 * base_r),
				false,
				Color(1.0, 1.0, 1.0, 0.62 * m * alpha)
			)

		# ---------------------------------------------------------
		# 4. SILHOUETTE DE LA TÊTE (Ronde & pleine fidèle à la référence!)
		# ---------------------------------------------------------
		var head_poly: PackedVector2Array = _make_head_silhouette(base_r)
		var base_head_col: Color = Color(0.06, 0.08, 0.13, alpha).lerp(Color(0.020, 0.024, 0.036, alpha), m)
		draw_colored_polygon(head_poly, base_head_col)

		# ÉCLAIRAGE CLAIR-OBSCUR PEINT (dégradés radiaux doux sans aucune bande!)
		if _cheek_glow_tex != null:
			var cheek_a: float = lerpf(0.24, 1.0, m) * alpha
			# Joue inférieure gauche (reflet froid bleu-gris doux)
			draw_texture_rect(
				_cheek_glow_tex,
				Rect2(-1.12 * base_r, -0.05 * base_r, 0.98 * base_r, 0.98 * base_r),
				false,
				Color(1.0, 1.0, 1.0, 0.85 * cheek_a)
			)
			# Joue inférieure droite (halo lunaire le long de la mâchoire)
			draw_texture_rect(
				_cheek_glow_tex,
				Rect2(0.12 * base_r, 0.02 * base_r, 0.98 * base_r, 0.92 * base_r),
				false,
				Color(1.0, 1.0, 1.0, 0.80 * cheek_a)
			)
			# Menton large sous le bec
			draw_texture_rect(
				_cheek_glow_tex,
				Rect2(-0.84 * base_r, 0.24 * base_r, 1.64 * base_r, 0.72 * base_r),
				false,
				Color(1.0, 1.0, 1.0, 0.92 * cheek_a)
			)

		# Ombre noire profonde fondue sur le front et le pourtour supérieur des yeux
		if m > 0.15 and _brow_shadow_tex != null:
			draw_texture_rect(
				_brow_shadow_tex,
				Rect2(-1.02 * base_r, -0.96 * base_r, 2.04 * base_r, 1.10 * base_r),
				false,
				Color(1.0, 1.0, 1.0, 0.96 * m * alpha)
			)

		# Contour discret propre en mode joyeux
		if m < 0.85:
			draw_polyline(head_poly + PackedVector2Array([head_poly[0]]), Color(0.03, 0.04, 0.08, (1.0 - m) * 0.9 * alpha), 4.0, true)

		# ---------------------------------------------------------
		# 5. GRANDS YEUX ÉCARTÉS (Joyeux -> Regard fixe pupille rouge & larme blanche!)
		# ---------------------------------------------------------
		var left_eye_c := Vector2(-0.64 * base_r, -0.16 * base_r)
		var right_eye_c := Vector2(0.60 * base_r, -0.15 * base_r)
		var eye_rx: float = lerpf(0.20, 0.225, m) * base_r
		var eye_ry: float = lerpf(0.215, 0.242, m) * base_r
		var ring_col: Color = Color(0.98, 0.99, 1.0, alpha).lerp(Color(0.80, 0.83, 0.88, alpha), m)
		var pupil_tremor := Vector2.ZERO
		if m > 0.55:
			pupil_tremor = Vector2(sin(_time * 31.0), cos(_time * 39.0)) * (0.007 * base_r * stare_tremor)

		for side_idx: int in range(2):
			var side: float = -1.0 if side_idx == 0 else 1.0
			var ec: Vector2 = left_eye_c if side_idx == 0 else right_eye_c
			var tilt_a: float = -0.09 * side

			var outer_ring: PackedVector2Array = _make_tilted_oval(ec, Vector2(eye_rx, eye_ry), tilt_a, 32)
			draw_colored_polygon(outer_ring, ring_col)

			var p_rx: float = lerpf(0.135, 0.148, m) * base_r
			var p_ry: float = lerpf(0.145, 0.162, m) * base_r
			var p_center: Vector2 = ec + Vector2(-0.005 * side * base_r, -0.012 * base_r) + pupil_tremor
			var pupil_poly: PackedVector2Array = _make_tilted_oval(p_center, Vector2(p_rx, p_ry), tilt_a, 28)
			draw_colored_polygon(pupil_poly, Color(0.018, 0.022, 0.034, alpha))

			if m < 0.50:
				var ha: float = (1.0 - m * 2.0) * alpha
				draw_circle(p_center + Vector2(-0.045 * base_r, -0.055 * base_r), 0.046 * base_r, Color(1.0, 1.0, 1.0, ha))
				draw_circle(p_center + Vector2(0.042 * base_r, 0.045 * base_r), 0.022 * base_r, Color(1.0, 1.0, 1.0, 0.85 * ha))
			if m > 0.10:
				var sa: float = clampf((m - 0.10) / 0.90, 0.0, 1.0) * alpha
				# 1) Reflet supérieur gris-fumé doux dans la pupille
				var top_spec: PackedVector2Array = _make_tilted_oval(p_center + Vector2(0.0, -0.070 * base_r), Vector2(0.072 * base_r, 0.048 * base_r), 0.0, 22)
				draw_colored_polygon(top_spec, Color(0.30, 0.33, 0.40, 0.72 * sa))

				# 2) Point rouge cramoisi inquiétant pile au centre de chaque pupille!
				var red_pos: Vector2 = p_center + Vector2(0.0, -0.008 * base_r)
				var red_pulse: float = 0.88 + 0.12 * sin(_time * 7.5)
				draw_circle(red_pos, 0.034 * base_r, Color(0.84, 0.10, 0.16, 0.22 * sa * red_pulse))
				draw_circle(red_pos, 0.017 * base_r, Color(0.76, 0.11, 0.18, 0.96 * sa))
				draw_circle(red_pos, 0.007 * base_r, Color(1.0, 0.45, 0.48, 0.82 * sa))

				# 3) Épais reflet blanc vertical / trait de larme brillante en bas de chaque œil!
				var tear_c: Vector2 = ec + Vector2(-0.014 * side * base_r, 0.138 * base_r)
				var tear_ang: float = -0.18 if side < 0.0 else 0.16
				var tear_shim: float = 0.94 + 0.06 * sin(_time * 6.0 + side)
				var tear_poly: PackedVector2Array = _make_tilted_oval(tear_c, Vector2(0.036 * base_r, 0.092 * base_r * tear_shim), tear_ang, 22)
				draw_colored_polygon(tear_poly, Color(0.98, 0.99, 1.0, sa))

		# ---------------------------------------------------------
		# 6. LE BEC (Trompette O joyeuse en 3A -> Bec plat brun-rouge & lèvre corail en 3C!)
		# ---------------------------------------------------------
		if m < 0.65:
			var happy_beak_a: float = clampf(1.0 - maxf((m - 0.15) / 0.50, 0.0), 0.0, 1.0) * alpha
			_draw_happy_trumpet_beak(base_r, honk_amp, happy_beak_a)

		if m > 0.12:
			var somber_a: float = clampf((m - 0.12) / 0.65, 0.0, 1.0) * alpha
			_draw_somber_flat_beak(base_r, somber_a)

		# Petits arcs sonores cartoon & bulle BD "NOOT!" à côté de la tête (Acte 3A)
		if honk_amp > 0.08 and m < 0.45:
			var wave_a: float = honk_amp * (1.0 - m * 2.2) * alpha
			for side: float in [-1.0, 1.0]:
				for ring_i: int in range(2):
					var rr: float = (0.28 + float(ring_i) * 0.14 + honk_amp * 0.10) * base_r
					var a0: float = -0.52 if side > 0.0 else (PI - 0.52)
					var a1: float = 0.52 if side > 0.0 else (PI + 0.52)
					draw_arc(Vector2(side * 0.96 * base_r, 0.08 * base_r), rr, a0, a1, 16, Color(1.0, 0.95, 0.35, wave_a), 6.0, true)

			if happy_callout != "" and _font != null:
				var hsize: int = int(clampf(base_r * 0.17, 24.0, 42.0))
				var hsz: Vector2 = _font.get_string_size(happy_callout, HORIZONTAL_ALIGNMENT_CENTER, -1, hsize)
				var b_rect := Rect2(1.06 * base_r, -0.54 * base_r, hsz.x + 34.0, hsz.y + 16.0)
				var b_style := StyleBoxFlat.new()
				b_style.bg_color = Color(1.0, 0.99, 0.94, 0.96 * wave_a)
				b_style.border_width_left = 3
				b_style.border_width_top = 3
				b_style.border_width_right = 3
				b_style.border_width_bottom = 3
				b_style.border_color = Color(0.08, 0.14, 0.24, wave_a)
				b_style.corner_radius_top_left = 18
				b_style.corner_radius_top_right = 18
				b_style.corner_radius_bottom_right = 18
				b_style.corner_radius_bottom_left = 18
				draw_style_box(b_style, b_rect)
				draw_string(_font, Vector2(b_rect.position.x + 17.0, b_rect.position.y + b_rect.size.y * 0.72), happy_callout, HORIZONTAL_ALIGNMENT_LEFT, -1, hsize, Color(0.88, 0.24, 0.20, wave_a))

		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# Vignette indigo sombre qui se referme sur les bords en mode regard (Acte 3B-3C)
		if m > 0.05 and _vignette_tex != null:
			draw_texture_rect(_vignette_tex, Rect2(Vector2.ZERO, s), false, Color(1.0, 1.0, 1.0, clampf(m * 0.92 * alpha, 0.0, 1.0)))

	func _draw_happy_trumpet_beak(r: float, amp: float, alpha: float) -> void:
		var bc := Vector2(-0.02 * r, (0.24 - 0.03 * amp) * r)
		var out_rx: float = lerpf(0.32, 0.38, amp) * r
		var out_ry: float = lerpf(0.18, 0.34, amp) * r

		# Ombre sous le bec
		draw_colored_polygon(_make_organic_oval(bc + Vector2(0.0, 0.05 * r), Vector2(out_rx * 1.02, out_ry * 0.96), 24), Color(0.68, 0.18, 0.14, alpha))
		# Pavillon trompette rouge-corail vif
		var outer_o := _make_organic_oval(bc, Vector2(out_rx, out_ry), 28)
		draw_colored_polygon(outer_o, Color(0.92, 0.31, 0.24, alpha))
		draw_polyline(outer_o + PackedVector2Array([outer_o[0]]), Color(0.12, 0.08, 0.12, alpha), 3.0, true)

		# Reflet brillant supérieur sur le bec trompette
		draw_colored_polygon(_make_organic_oval(bc + Vector2(-0.04 * r, -out_ry * 0.56), Vector2(out_rx * 0.52, out_ry * 0.22), 18), Color(1.0, 0.62, 0.52, 0.72 * alpha))

		# Ouverture en "O" de la trompette qui s'ouvre à chaque NOOT!
		if amp > 0.06:
			var in_rx: float = out_rx * (0.24 + 0.42 * amp)
			var in_ry: float = out_ry * (0.20 + 0.46 * amp)
			draw_colored_polygon(_make_organic_oval(bc + Vector2(0.0, 0.02 * r), Vector2(in_rx, in_ry), 24), Color(0.36, 0.07, 0.09, alpha))
			draw_colored_polygon(_make_organic_oval(bc + Vector2(0.0, 0.05 * r), Vector2(in_rx * 0.62, in_ry * 0.58), 20), Color(0.16, 0.02, 0.04, alpha))

	func _draw_somber_flat_beak(r: float, alpha: float) -> void:
		# Bec fermé ultra-lisse (courbes paramétriques 36 points, zéro facettes!)
		# 1. Silhouette complète lisse du bec (lèvre corail incluse comme bord inférieur doux)
		var base_pts := PackedVector2Array()
		const B_STEPS: int = 36
		for i: int in range(B_STEPS):
			var a: float = TAU * float(i) / float(B_STEPS)
			var ca: float = cos(a)
			var sa: float = sin(a)
			var x: float = -0.02 * r + ca * 0.49 * r
			var y: float
			if sa < 0.0:
				# Dôme supérieur bombé & organique
				y = 0.35 * r + sa * 0.36 * r
			else:
				# Base large, plate & doucement arrondie aux coins
				y = 0.35 * r + pow(sa, 0.65) * 0.145 * r
			base_pts.append(Vector2(x, y))
		draw_colored_polygon(base_pts, Color(0.89, 0.49, 0.46, alpha))

		# 2. Dôme supérieur brun-rougeâtre doux recouvrant le bec jusqu'à la lèvre inférieure
		var upper_pts := PackedVector2Array()
		for i: int in range(25):
			var t: float = float(i) / 24.0
			var ang: float = PI + PI * t
			var x: float = -0.02 * r + cos(ang) * 0.496 * r
			var y: float = 0.36 * r + sin(ang) * 0.372 * r
			upper_pts.append(Vector2(x, y))
		# Courbe souple de la commissure (légèrement arquée vers le haut au centre!)
		for i: int in range(13):
			var t: float = float(i) / 12.0
			var x: float = lerpf(0.46 * r, -0.50 * r, t)
			var arch: float = sin(t * PI)
			var y: float = 0.39 * r - arch * 0.045 * r + (1.0 - arch) * 0.02 * r
			upper_pts.append(Vector2(x, y))
		draw_colored_polygon(upper_pts, Color(0.46, 0.25, 0.22, alpha))

		# 3. Reflet vertical doux peint au centre du bec (GradientTexture2D sans facettes!)
		if _beak_sheen_tex != null:
			draw_texture_rect(
				_beak_sheen_tex,
				Rect2(-0.22 * r, -0.02 * r, 0.34 * r, 0.42 * r),
				false,
				Color(1.0, 1.0, 1.0, 0.92 * alpha)
			)

		# 4. Doux reflet corail clair le long du bord inférieur de la lèvre
		var lip_hi := PackedVector2Array()
		for i: int in range(15):
			var t: float = float(i) / 14.0
			var x: float = lerpf(-0.36 * r, 0.32 * r, t)
			var arch: float = sin(t * PI)
			lip_hi.append(Vector2(x, 0.465 * r + arch * 0.02 * r))
		for i: int in range(15):
			var t: float = float(i) / 14.0
			var x: float = lerpf(0.32 * r, -0.36 * r, t)
			var arch: float = sin(t * PI)
			lip_hi.append(Vector2(x, 0.425 * r - arch * 0.025 * r))
		draw_colored_polygon(lip_hi, Color(0.96, 0.60, 0.56, 0.68 * alpha))

		# 5. Trait doux de séparation entre bec supérieur et lèvre inférieure
		var seam := PackedVector2Array()
		for i: int in range(17):
			var t: float = float(i) / 16.0
			var x: float = lerpf(-0.46 * r, 0.43 * r, t)
			var arch: float = sin(t * PI)
			seam.append(Vector2(x, 0.40 * r - arch * 0.045 * r))
		draw_polyline(seam, Color(0.34, 0.16, 0.15, 0.55 * alpha), 2.0, true)

	func _make_head_silhouette(r: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		const STEPS: int = 56
		for i: int in range(STEPS):
			var a: float = TAU * float(i) / float(STEPS)
			var ca: float = cos(a)
			var sa: float = sin(a)
			# Silhouette ronde & joufflue fidèle à la référence (légèrement plus large aux joues)
			var rx: float = r * (1.06 + 0.06 * clampf(sa, 0.0, 1.0) - 0.06 * clampf(-sa, 0.0, 1.0))
			var ry: float = r * (0.97 if sa < 0.0 else 0.96)
			pts.append(Vector2(ca * rx, sa * ry))
		return pts

	func _make_organic_oval(center: Vector2, radii: Vector2, steps: int) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for i: int in range(steps):
			var a: float = TAU * float(i) / float(steps)
			pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
		return pts

	func _make_tilted_oval(center: Vector2, radii: Vector2, angle: float, steps: int) -> PackedVector2Array:
		var pts := PackedVector2Array()
		var ca: float = cos(angle)
		var sa: float = sin(angle)
		for i: int in range(steps):
			var t: float = TAU * float(i) / float(steps)
			var lx: float = cos(t) * radii.x
			var ly: float = sin(t) * radii.y
			pts.append(center + Vector2(lx * ca - ly * sa, lx * sa + ly * ca))
		return pts
