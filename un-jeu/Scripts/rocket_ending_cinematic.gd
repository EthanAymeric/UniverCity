class_name RocketEndingCinematic
extends Node

## Cinématique de fin : décollage de la Fusée et dévastation cartoon de l'île.
## Style graphique plat-vectoriel fidèle à la palette UniverCity.

signal sequence_finished

const WASTELAND_SHADER_PATH := "res://Shaders/ending_wasteland.gdshader"

# Chronologie (~6.85s au total : 1.65s allumage + 2.25s décollage + 2.95s dévastation)
const ACT1_END: float = 1.65
const ACT2_END: float = 3.90
const TOTAL_DURATION: float = 6.85

# Palette UniverCity (aplats cartoon chaleureux + cendres / smog toxique)
const COL_CREAM := Color("#FFF7E6")
const COL_CREAM_SHADE := Color("#E9DAC2")
const COL_GOLD := Color("#FFEAA2")
const COL_AMBER := Color("#FCA31A")
const COL_ORANGE := Color("#F45B2A")
const COL_ROCKET_RED := Color("#D93829")
const COL_ROCKET_RED_DARK := Color("#A81E17")
const COL_NAVY_PAD := Color("#344D74")
const COL_NAVY_DARK := Color("#1F2E47")
const COL_GANTRY_SLATE := Color("#5D6378")
const COL_GANTRY_ORANGE := Color("#DC6035")
const COL_ASH_DARK := Color("#2B2623")
const COL_ASH_MID := Color("#4D4640")
const COL_ASH_LIGHT := Color("#736A61")
const COL_SMOG_DARK := Color("#434C3A")
const COL_SMOG_MID := Color("#6D7856")
const COL_SMOG_LIGHT := Color("#98A674")
const COL_SMOG_HILITE := Color("#C2CF99")

const DEBRIS_PALETTE: Array[Color] = [
	Color("#D93829"),
	Color("#FCA31A"),
	Color("#FFF7E6"),
	Color("#59A9E8"),
	Color("#5D6378"),
	Color("#7D6B5D"),
	Color("#3C6E42")
]

# Références issues du dictionnaire context
var _game_manager: Node2D = null
var _rocket: Node2D = null
var _camera: Camera2D = null
var _buildings: Array[Node2D] = []
var _map_visual: Node2D = null
var _map_sprite: Sprite2D = null
var _decoration_layer: CanvasItem = null
var _sfx_place: AudioStreamPlayer = null
var _sfx_destroy: AudioStreamPlayer = null

# État caméra sauvegardé pour verrouillage et restauration propre
var _cam_start_pos: Vector2 = Vector2.ZERO
var _cam_start_zoom: Vector2 = Vector2.ONE
var _cam_focus_pos: Vector2 = Vector2.ZERO
var _cam_focus_zoom: Vector2 = Vector2(1.45, 1.45)
var _cam_track_pos: Vector2 = Vector2.ZERO
var _cam_track_zoom: Vector2 = Vector2(1.12, 1.12)
var _cam_wide_pos: Vector2 = Vector2(656.0, 320.0)
var _cam_wide_zoom: Vector2 = Vector2(0.50, 0.50)
var _cam_prev_process: bool = true
var _cam_prev_unhandled: bool = true
var _cam_locked_by_us: bool = false
var _bg_local_rect: Rect2 = Rect2(-222.0, -166.0, 1756.0, 1073.0)
var _has_bg_rect: bool = false
var _cam_bounds_rect: Rect2 = Rect2(-222.0, -128.0, 1630.0, 960.0)
var _has_cam_bounds: bool = false

# Géométrie de l'île et du pas de tir (coordonnées locales de game_manager)
var _island_poly: PackedVector2Array = PackedVector2Array()
var _island_center: Vector2 = Vector2(656.0, 320.0)
var _island_rect: Rect2 = Rect2(0.0, 0.0, 1320.0, 680.0)
var _rocket_pos: Vector2 = Vector2(656.0, 320.0)
var _rocket_scale: Vector2 = Vector2.ONE
var _rocket_sprite_orig_pos: Vector2 = Vector2.ZERO
var _rocket_flight_start: Vector2 = Vector2.ZERO
var _rocket_flight_apex: Vector2 = Vector2.ZERO

# Nœuds FX gérés par la cinématique
var _world_fx_root: Node2D = null
var _ground_layer: _GroundDevastationLayer = null
var _gantry_visual: _LaunchpadGantryVisual = null
var _flying_rocket: _FlyingRocketVisual = null
var _air_fx_layer: _AirEffectsLayer = null
var _overlay_layer: CanvasLayer = null
var _overlay_ctrl: _CinematicOverlayControl = null
var _wasteland_mat: ShaderMaterial = null
var _modulate_targets: Array[Dictionary] = []

# État d'avancement de la séquence
var _is_playing: bool = false
var _is_finished: bool = false
var _elapsed: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

# Déclencheurs ponctuels (évite les doubles déclenchements)
var _liftoff_triggered: bool = false
var _glint_triggered: bool = false
var _ground_zero_triggered: bool = false
var _climax_flash_triggered: bool = false
var _next_ignition_sfx_idx: int = 0
var _next_climb_sfx_idx: int = 0
var _last_destroy_sfx_time: float = -1.0
var _smoke_spawn_accum: float = 0.0
var _smog_spawn_accum: float = 0.0

# Secousse caméra
var _shake_strength: float = 0.0
var _shake_phase: float = 0.0

# Planification de la destruction en chaîne
var _building_events: Array[Dictionary] = []
var _island_blast_events: Array[Dictionary] = []
var _active_sfx: Array[Dictionary] = []

const IGNITION_SFX_SCHEDULE: Array[Dictionary] = [
	{"t": 0.28, "kind": "place", "pitch": 0.56, "db": -3.0},
	{"t": 0.58, "kind": "destroy", "pitch": 0.36, "db": -10.0},
	{"t": 0.92, "kind": "destroy", "pitch": 0.42, "db": -7.5},
	{"t": 1.22, "kind": "destroy", "pitch": 0.48, "db": -5.0},
	{"t": 1.46, "kind": "destroy", "pitch": 0.55, "db": -3.0}
]

const CLIMB_SFX_SCHEDULE: Array[Dictionary] = [
	{"t": 1.88, "kind": "destroy", "pitch": 0.58, "db": -5.5},
	{"t": 2.22, "kind": "destroy", "pitch": 0.72, "db": -8.0},
	{"t": 2.62, "kind": "destroy", "pitch": 0.90, "db": -11.0}
]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)


func play(context: Dictionary) -> void:
	if _is_playing:
		return

	_is_playing = true
	_is_finished = false
	_elapsed = 0.0
	_rng.seed = 4206977

	_liftoff_triggered = false
	_glint_triggered = false
	_ground_zero_triggered = false
	_climax_flash_triggered = false
	_next_ignition_sfx_idx = 0
	_next_climb_sfx_idx = 0
	_last_destroy_sfx_time = -1.0
	_smoke_spawn_accum = 0.0
	_smog_spawn_accum = 0.0
	_shake_strength = 0.0
	_shake_phase = 0.0

	_extract_context(context)
	_discover_island_geometry()
	_compute_camera_keyframes()
	_lock_camera()
	_hide_building_overheads()
	_build_fx_scene()
	_prepare_wasteland_visuals()
	_plan_destruction_chain()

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
	_gantry_visual = null
	_flying_rocket = null
	_air_fx_layer = null


func _detach_and_free(node: Node) -> void:
	if not is_instance_valid(node):
		return
	var parent: Node = node.get_parent()
	if is_instance_valid(parent):
		parent.remove_child(node)
	if not node.is_queued_for_deletion():
		node.queue_free()


func _exit_tree() -> void:
	_cleanup_active_sfx()
	if not _is_finished:
		_unlock_camera()
	if is_instance_valid(_overlay_layer) and not _overlay_layer.is_queued_for_deletion():
		_overlay_layer.queue_free()
	if is_instance_valid(_world_fx_root) and not _world_fx_root.is_queued_for_deletion():
		_world_fx_root.queue_free()


func _process(delta: float) -> void:
	if not _is_playing:
		return

	var dt: float = clampf(delta, 0.0, 0.1)
	_elapsed += dt

	_update_active_sfx(dt)
	_update_camera_rig(dt)
	_update_act_logic(dt)
	_update_particles_and_layers(dt)

	if _elapsed >= TOTAL_DURATION:
		_finish_sequence()


# =============================================================================
# INITIALISATION & ANALYSE DU CONTEXTE
# =============================================================================

func _extract_context(context: Dictionary) -> void:
	_game_manager = null
	_rocket = null
	_camera = null
	_buildings.clear()
	_map_visual = null
	_map_sprite = null
	_decoration_layer = null
	_sfx_place = null
	_sfx_destroy = null

	if context == null:
		context = {}

	var raw_gm: Variant = context.get("game_manager", null)
	if is_instance_valid(raw_gm) and raw_gm is Node2D:
		_game_manager = raw_gm as Node2D
	elif is_instance_valid(get_parent()) and get_parent() is Node2D:
		_game_manager = get_parent() as Node2D

	var raw_rocket: Variant = context.get("rocket", null)
	if is_instance_valid(raw_rocket) and raw_rocket is Node2D:
		_rocket = raw_rocket as Node2D

	var raw_cam: Variant = context.get("camera", null)
	if is_instance_valid(raw_cam) and raw_cam is Camera2D:
		_camera = raw_cam as Camera2D
	elif is_instance_valid(_game_manager):
		var fallback_cam: Node = _game_manager.get_node_or_null("Camera2D")
		if is_instance_valid(fallback_cam) and fallback_cam is Camera2D:
			_camera = fallback_cam as Camera2D

	var raw_buildings: Variant = context.get("buildings", null)
	if raw_buildings is Array:
		var seen: Dictionary = {}
		for item: Variant in raw_buildings:
			if not is_instance_valid(item) or not (item is Node2D):
				continue
			var bld: Node2D = item as Node2D
			if bld == _rocket:
				continue
			var id: int = bld.get_instance_id()
			if not seen.has(id):
				seen[id] = true
				_buildings.append(bld)

	var raw_map: Variant = context.get("map_visual", null)
	if is_instance_valid(raw_map) and raw_map is Node2D:
		_map_visual = raw_map as Node2D

	if is_instance_valid(_map_visual) and _map_visual is Sprite2D and (_map_visual as Sprite2D).texture != null:
		_map_sprite = _map_visual as Sprite2D
	elif is_instance_valid(_game_manager):
		var bg_node: Node = _game_manager.get_node_or_null("MapBackground")
		if is_instance_valid(bg_node) and bg_node is Sprite2D and (bg_node as Sprite2D).texture != null:
			_map_sprite = bg_node as Sprite2D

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


func _discover_island_geometry() -> void:
	_island_poly = PackedVector2Array()
	_has_bg_rect = false

	# Emprise locale du MapBackground (pour empêcher la caméra d'afficher le vide gris)
	if is_instance_valid(_map_sprite) and _map_sprite.texture != null:
		var tex_size: Vector2 = _map_sprite.texture.get_size()
		var scaled_size: Vector2 = Vector2(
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

	# Polygone exact de la terre ferme (IslandZone) converti dans le repère local de game_manager
	if is_instance_valid(_game_manager):
		var iz_node: Node = _game_manager.get_node_or_null("IslandZone")
		if is_instance_valid(iz_node) and iz_node is Polygon2D:
			var poly_node: Polygon2D = iz_node as Polygon2D
			if poly_node.polygon.size() >= 3:
				var min_pt := Vector2(INF, INF)
				var max_pt := Vector2(-INF, -INF)
				var transformed := PackedVector2Array()
				for p: Vector2 in poly_node.polygon:
					var world_p: Vector2 = poly_node.to_global(p)
					var local_p: Vector2 = _game_manager.to_local(world_p)
					transformed.append(local_p)
					min_pt.x = minf(min_pt.x, local_p.x)
					min_pt.y = minf(min_pt.y, local_p.y)
					max_pt.x = maxf(max_pt.x, local_p.x)
					max_pt.y = maxf(max_pt.y, local_p.y)
				_island_poly = transformed
				_island_rect = Rect2(min_pt, max_pt - min_pt)
				_island_center = _island_rect.get_center()

	# Repli si IslandZone est absent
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

	# Position exacte de la fusée dans le repère de game_manager
	if is_instance_valid(_rocket):
		if is_instance_valid(_game_manager):
			_rocket_pos = _game_manager.to_local(_rocket.global_position)
		else:
			_rocket_pos = _rocket.position
		_rocket_scale = _rocket.scale
		var rocket_spr: Sprite2D = _get_building_sprite(_rocket)
		if is_instance_valid(rocket_spr):
			_rocket_sprite_orig_pos = rocket_spr.position
	else:
		_rocket_pos = _island_center
		_rocket_scale = Vector2.ONE


func _compute_camera_keyframes() -> void:
	var vp_size: Vector2 = Vector2(1152.0, 648.0)
	var vp: Viewport = get_viewport()
	if vp != null:
		var rect_size: Vector2 = vp.get_visible_rect().size
		if rect_size.x > 64.0 and rect_size.y > 64.0:
			vp_size = rect_size

	var parent_scale: Vector2 = Vector2.ONE
	if is_instance_valid(_camera):
		var cam_parent: Node2D = _camera.get_parent() as Node2D
		if is_instance_valid(cam_parent):
			var sx: float = absf(cam_parent.global_scale.x)
			var sy: float = absf(cam_parent.global_scale.y)
			parent_scale = Vector2(
				sx if sx > 0.001 else 1.0,
				sy if sy > 0.001 else 1.0
			)
		_cam_start_pos = _camera.position
		_cam_start_zoom = _camera.zoom
	else:
		_cam_start_pos = _island_center
		_cam_start_zoom = Vector2(0.5, 0.5)

	_resolve_camera_bounds()

	# Calcul du zoom plan large qui cadre toute l'île sans dépasser les bornes caméra/Sol/MapBackground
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

	# Zoom gros plan sur la fusée
	var focus_z: float = clampf(maxf(wide_z * 2.8, 1.38), min_safe_zoom, minf(1.85, max_safe_zoom))
	_cam_focus_zoom = Vector2(focus_z, focus_z)
	_cam_focus_pos = _clamp_cam_pos(_rocket_pos + Vector2(0.0, -14.0), _cam_focus_zoom, vp_size, parent_scale)

	# Suivi ascendant bref juste après le décollage
	var track_z: float = lerpf(focus_z, wide_z, 0.35)
	_cam_track_zoom = Vector2(track_z, track_z)
	_cam_track_pos = _clamp_cam_pos(_rocket_pos + Vector2(0.0, -92.0), _cam_track_zoom, vp_size, parent_scale)

	# Trajectoire verticale de la fusée : pointe toujours vers le haut du cadre large (scintillement visible!)
	var wide_half_h: float = vp_size.y / (2.0 * maxf(parent_scale.y * _cam_wide_zoom.y, 0.001))
	_rocket_flight_start = _rocket_pos + Vector2(-5.1, -9.4) * _rocket_scale
	var apex_y: float = _cam_wide_pos.y - wide_half_h * 0.84
	apex_y = minf(apex_y, _rocket_flight_start.y - 120.0)
	apex_y = maxf(apex_y, _cam_wide_pos.y - wide_half_h * 0.88)
	var apex_x: float = lerpf(_rocket_flight_start.x, _cam_wide_pos.x, 0.22)
	_rocket_flight_apex = Vector2(apex_x, apex_y)


func _resolve_camera_bounds() -> void:
	_has_cam_bounds = _has_bg_rect
	if _has_bg_rect:
		_cam_bounds_rect = _bg_local_rect

	var map_rect: Rect2 = Rect2()
	var has_map_rect: bool = false

	# Bornes exactes calculées par camera.gd (issues de Sol) si exposées
	if is_instance_valid(_camera) and "_has_map_bounds" in _camera and bool(_camera.get("_has_map_bounds")):
		if "_map_min" in _camera and "_map_max" in _camera:
			var m_min: Vector2 = _camera.get("_map_min") as Vector2
			var m_max: Vector2 = _camera.get("_map_max") as Vector2
			if m_max.x > m_min.x + 16.0 and m_max.y > m_min.y + 16.0:
				map_rect = Rect2(m_min, m_max - m_min)
				has_map_rect = true

	# Repli direct sur le TileMapLayer Sol si la caméra ne les expose pas encore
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
	elif _camera.has_method("set_cinematic_lock"):
		_camera.call("set_cinematic_lock", true)
	elif _camera.has_method("lock_for_cinematic"):
		_camera.call("lock_for_cinematic")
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
	elif _camera.has_method("set_cinematic_lock"):
		_camera.call("set_cinematic_lock", false)
	elif _camera.has_method("unlock_from_cinematic"):
		_camera.call("unlock_from_cinematic")
	elif "cinematic_locked" in _camera:
		_camera.set("cinematic_locked", false)

	_camera.set_process(_cam_prev_process)
	_camera.set_process_unhandled_input(_cam_prev_unhandled)


func _hide_building_overheads() -> void:
	var all_blds: Array[Node2D] = []
	all_blds.append_array(_buildings)
	if is_instance_valid(_rocket):
		all_blds.append(_rocket)
	for bld: Node2D in all_blds:
		if not is_instance_valid(bld):
			continue
		var overhead: Node = bld.get_node_or_null("SchoolOverheadUI")
		if is_instance_valid(overhead) and overhead is CanvasItem:
			(overhead as CanvasItem).visible = false


func _get_building_sprite(node: Node2D) -> Sprite2D:
	if not is_instance_valid(node):
		return null
	if "sprite" in node:
		var s: Variant = node.get("sprite")
		if is_instance_valid(s) and s is Sprite2D:
			return s as Sprite2D
	var child_spr: Node = node.get_node_or_null("Sprite2D")
	if is_instance_valid(child_spr) and child_spr is Sprite2D:
		return child_spr as Sprite2D
	return null


func _get_building_footprint(node: Node2D) -> Vector2i:
	if is_instance_valid(node) and "footprint" in node:
		var fp: Variant = node.get("footprint")
		if fp is Vector2i:
			return fp as Vector2i
	return Vector2i(2, 2)


# =============================================================================
# CONSTRUCTION DES COUCHES VISUELLES & SHADER
# =============================================================================

func _build_fx_scene() -> void:
	var parent_world: Node = _game_manager if is_instance_valid(_game_manager) else self

	_world_fx_root = Node2D.new()
	_world_fx_root.name = "RocketEndingWorldFX"
	_world_fx_root.process_mode = Node.PROCESS_MODE_ALWAYS
	parent_world.add_child(_world_fx_root)
	# Placer la racine FX juste avant Buildings afin que _ground_layer (z=0) reste strictement sous les bâtiments
	var blds_node: Node = parent_world.get_node_or_null("Buildings")
	if is_instance_valid(blds_node) and blds_node.get_parent() == parent_world:
		parent_world.move_child(_world_fx_root, blds_node.get_index())

	_ground_layer = _GroundDevastationLayer.new()
	_ground_layer.name = "GroundDevastationLayer"
	_ground_layer.z_index = 0
	_ground_layer.setup(_rocket_pos, _island_poly)
	_world_fx_root.add_child(_ground_layer)

	_gantry_visual = _LaunchpadGantryVisual.new()
	_gantry_visual.name = "EmptyLaunchpadGantry"
	_gantry_visual.z_index = 4
	_gantry_visual.position = _rocket_pos
	_gantry_visual.scale = _rocket_scale
	_gantry_visual.visible = false
	_world_fx_root.add_child(_gantry_visual)

	_air_fx_layer = _AirEffectsLayer.new()
	_air_fx_layer.name = "AirCartoonEffects"
	_air_fx_layer.z_index = 35
	_air_fx_layer.set_nozzle_anchor(_rocket_pos + Vector2(-5.1, 8.2) * _rocket_scale, _rocket_scale)
	_world_fx_root.add_child(_air_fx_layer)

	_flying_rocket = _FlyingRocketVisual.new()
	_flying_rocket.name = "FlyingRocketVisual"
	_flying_rocket.z_index = 45
	_flying_rocket.position = _rocket_flight_start
	_flying_rocket.scale = _rocket_scale
	_flying_rocket.visible = false
	_world_fx_root.add_child(_flying_rocket)

	_overlay_layer = CanvasLayer.new()
	_overlay_layer.name = "RocketEndingOverlay"
	_overlay_layer.layer = 90
	_overlay_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_overlay_layer)

	_overlay_ctrl = _CinematicOverlayControl.new()
	_overlay_ctrl.name = "CinematicOverlayControl"
	_overlay_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_layer.add_child(_overlay_ctrl)


func _prepare_wasteland_visuals() -> void:
	_wasteland_mat = null
	_modulate_targets.clear()

	# Appliquer le shader gl_compatibility sur MapBackground si disponible
	if is_instance_valid(_map_sprite) and _map_sprite.texture != null:
		var shader_res: Resource = ResourceLoader.load(WASTELAND_SHADER_PATH)
		if shader_res is Shader:
			_wasteland_mat = ShaderMaterial.new()
			_wasteland_mat.shader = shader_res as Shader

			var ep_uv := Vector2(0.5, 0.5)
			var aspect: float = 1.64
			if _has_bg_rect and _bg_local_rect.size.x > 1.0 and _bg_local_rect.size.y > 1.0:
				ep_uv = Vector2(
					clampf((_rocket_pos.x - _bg_local_rect.position.x) / _bg_local_rect.size.x, 0.05, 0.95),
					clampf((_rocket_pos.y - _bg_local_rect.position.y) / _bg_local_rect.size.y, 0.05, 0.95)
				)
				aspect = clampf(_bg_local_rect.size.x / _bg_local_rect.size.y, 0.5, 3.0)

			_wasteland_mat.set_shader_parameter("devastation", 0.0)
			_wasteland_mat.set_shader_parameter("wave_radius", 0.0)
			_wasteland_mat.set_shader_parameter("heat_intensity", 0.0)
			_wasteland_mat.set_shader_parameter("epicenter_uv", ep_uv)
			_wasteland_mat.set_shader_parameter("scorch_radius", 0.085)
			_wasteland_mat.set_shader_parameter("aspect_ratio", aspect)
			_map_sprite.material = _wasteland_mat
		else:
			_modulate_targets.append({"node": _map_sprite, "orig": _map_sprite.modulate})

	# Si map_visual est un autre nœud visible (ex: TileMapLayer ou conteneur), l'assombrir également
	if is_instance_valid(_map_visual) and _map_visual != _map_sprite and _map_visual is CanvasItem:
		_modulate_targets.append({"node": _map_visual, "orig": (_map_visual as CanvasItem).modulate})

	if is_instance_valid(_decoration_layer) and _decoration_layer != _map_visual and _decoration_layer != _map_sprite:
		_modulate_targets.append({"node": _decoration_layer, "orig": _decoration_layer.modulate})

	# Filet de sécurité visuel au sol si aucun shader n'a pu être attaché
	if is_instance_valid(_ground_layer):
		_ground_layer.use_fallback_ash_tint = (_wasteland_mat == null)


func _plan_destruction_chain() -> void:
	_building_events.clear()
	_island_blast_events.clear()

	# 1. Fissures volcaniques cartoon rayonnant depuis le pas de tir sur l'île
	var crack_count: int = 8
	for i: int in range(crack_count):
		var base_angle: float = (TAU * float(i) / float(crack_count)) + _rng.randf_range(-0.22, 0.22)
		var pts: PackedVector2Array = _trace_island_crack(_rocket_pos, base_angle, _rng.randf_range(210.0, 560.0))
		if pts.size() >= 2 and is_instance_valid(_ground_layer):
			var width: float = _rng.randf_range(3.2, 5.6)
			var start_t: float = 4.02 + _rng.randf_range(0.0, 0.26)
			var dur: float = _rng.randf_range(0.85, 1.35)
			_ground_layer.add_crack(pts, width, start_t, dur)

			# Petite ramification latérale cartoon sur certaines fissures
			if pts.size() >= 4 and _rng.randf() < 0.65:
				var branch_idx: int = mini(pts.size() - 2, _rng.randi_range(1, pts.size() - 2))
				var branch_angle: float = base_angle + (_rng.randf_range(0.45, 0.95) * (1.0 if _rng.randf() > 0.5 else -1.0))
				var branch_pts: PackedVector2Array = _trace_island_crack(pts[branch_idx], branch_angle, _rng.randf_range(95.0, 210.0))
				if branch_pts.size() >= 2:
					_ground_layer.add_crack(branch_pts, width * 0.62, start_t + 0.35, dur * 0.72)

	# 2. Tri radial des bâtiments placés (du plus proche au plus éloigné de la fusée)
	var valid_blds: Array[Node2D] = []
	for bld: Node2D in _buildings:
		if is_instance_valid(bld) and bld != _rocket:
			valid_blds.append(bld)

	valid_blds.sort_custom(func(a: Node2D, b: Node2D) -> bool:
		var pa: Vector2 = _get_local_pos(a)
		var pb: Vector2 = _get_local_pos(b)
		return pa.distance_squared_to(_rocket_pos) < pb.distance_squared_to(_rocket_pos)
	)

	var total_blds: int = valid_blds.size()
	for i: int in range(total_blds):
		var bld: Node2D = valid_blds[i]
		var fp: Vector2i = _get_building_footprint(bld)
		var frac: float = float(i) / float(maxi(total_blds - 1, 1)) if total_blds > 1 else 0.15
		var trigger_t: float = lerpf(4.12, 5.52, frac) + _rng.randf_range(-0.04, 0.04)
		trigger_t = clampf(trigger_t, 4.10, 5.62)
		_building_events.append({
			"building": bld,
			"pos": _get_local_pos(bld),
			"radius": maxf(float(maxi(fp.x, fp.y)) * 16.0, 24.0),
			"start_t": trigger_t,
			"pop_t": trigger_t + 0.13,
			"wobble_started": false,
			"destroyed": false,
			"orig_scale": bld.scale,
			"orig_rot": bld.rotation,
			"tilt_dir": 1.0 if (i % 2 == 0) else -1.0
		})

	# 3. Impacts de terrain supplémentaires sur l'île (garantit un spectacle complet même avec peu de bâtiments)
	var extra_blasts: int = 8 if total_blds < 4 else 5
	var attempts: int = 0
	var chosen_pts: Array[Vector2] = []
	while chosen_pts.size() < extra_blasts and attempts < 80:
		attempts += 1
		var cand := Vector2(
			_rng.randf_range(_island_rect.position.x + 60.0, _island_rect.end.x - 60.0),
			_rng.randf_range(_island_rect.position.y + 50.0, _island_rect.end.y - 50.0)
		)
		if not Geometry2D.is_point_in_polygon(cand, _island_poly):
			continue
		if cand.distance_to(_rocket_pos) < 85.0:
			continue
		var too_close: bool = false
		for prev: Vector2 in chosen_pts:
			if cand.distance_to(prev) < 135.0:
				too_close = true
				break
		if not too_close:
			chosen_pts.append(cand)

	chosen_pts.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		return a.distance_squared_to(_rocket_pos) < b.distance_squared_to(_rocket_pos)
	)

	for i: int in range(chosen_pts.size()):
		var pt: Vector2 = chosen_pts[i]
		var frac: float = float(i) / float(maxi(chosen_pts.size() - 1, 1)) if chosen_pts.size() > 1 else 0.5
		_island_blast_events.append({
			"pos": pt,
			"t": lerpf(4.22, 5.65, frac),
			"radius": _rng.randf_range(22.0, 38.0),
			"done": false
		})


func _trace_island_crack(origin: Vector2, angle: float, max_len: float) -> PackedVector2Array:
	var pts := PackedVector2Array([origin])
	var cur: Vector2 = origin
	var cur_angle: float = angle
	var traveled: float = 0.0
	var seg_len: float = 34.0

	while traveled < max_len:
		cur_angle += _rng.randf_range(-0.42, 0.42)
		var next_pt: Vector2 = cur + Vector2(cos(cur_angle), sin(cur_angle)) * seg_len
		if not Geometry2D.is_point_in_polygon(next_pt, _island_poly):
			# S'arrêter proprement juste avant le rivage
			var mid_pt: Vector2 = cur.lerp(next_pt, 0.45)
			if Geometry2D.is_point_in_polygon(mid_pt, _island_poly):
				pts.append(mid_pt)
			break
		pts.append(next_pt)
		cur = next_pt
		traveled += seg_len
		seg_len = _rng.randf_range(26.0, 44.0)

	return pts


func _get_local_pos(node: Node2D) -> Vector2:
	if not is_instance_valid(node):
		return _island_center
	if is_instance_valid(_game_manager):
		return _game_manager.to_local(node.global_position)
	return node.position


# =============================================================================
# MISE À JOUR CAMÉRA & SECOUSSES
# =============================================================================

func _update_camera_rig(dt: float) -> void:
	if not is_instance_valid(_camera):
		return

	# Décroissance naturelle des secousses
	_shake_strength = maxf(_shake_strength - dt * 16.0, 0.0)
	_shake_phase += dt * 44.0

	var target_pos: Vector2 = _cam_wide_pos
	var target_zoom: Vector2 = _cam_wide_zoom

	if _elapsed < ACT1_END:
		# Acte 1 : zoom fluide et cadrage serré sur la fusée
		var t_cam: float = _ease_in_out_cubic(clampf(_elapsed / 1.18, 0.0, 1.0))
		target_pos = _cam_start_pos.lerp(_cam_focus_pos, t_cam)
		target_zoom = _cam_start_zoom.lerp(_cam_focus_zoom, t_cam)
		# Montée en puissance de la secousse d'allumage
		if _elapsed > 0.25:
			var ign_u: float = clampf((_elapsed - 0.25) / (ACT1_END - 0.25), 0.0, 1.0)
			_shake_strength = maxf(_shake_strength, lerpf(0.8, 7.2, ign_u * ign_u))
	elif _elapsed < 2.38:
		# Début Acte 2 : suivi ascendant court de la poussée
		var u: float = _ease_out_cubic(clampf((_elapsed - ACT1_END) / (2.38 - ACT1_END), 0.0, 1.0))
		target_pos = _cam_focus_pos.lerp(_cam_track_pos, u)
		target_zoom = _cam_focus_zoom.lerp(_cam_track_zoom, u)
		_shake_strength = maxf(_shake_strength, lerpf(6.8, 2.2, u))
	elif _elapsed < 3.85:
		# Fin Acte 2 : grand dézoom panoramique sur toute l'île
		var u: float = _ease_in_out_cubic(clampf((_elapsed - 2.38) / (3.85 - 2.38), 0.0, 1.0))
		target_pos = _cam_track_pos.lerp(_cam_wide_pos, u)
		target_zoom = _cam_track_zoom.lerp(_cam_wide_zoom, u)
	else:
		# Acte 3 : plan large fixe sur toute l'île pendant la destruction
		target_pos = _cam_wide_pos
		target_zoom = _cam_wide_zoom

	_camera.position = target_pos
	_camera.zoom = target_zoom

	# Application de la secousse caméra (en pixels écran compensés par le zoom)
	if _shake_strength > 0.05:
		var inv_z: float = 1.0 / maxf(_camera.zoom.x, 0.25)
		var sx: float = (sin(_shake_phase * 1.13) + cos(_shake_phase * 2.41) * 0.5) * 0.67
		var sy: float = (cos(_shake_phase * 1.37) + sin(_shake_phase * 2.11) * 0.5) * 0.67
		_camera.offset = Vector2(sx, sy) * _shake_strength * minf(inv_z, 1.8)
	else:
		_camera.offset = Vector2.ZERO


# =============================================================================
# CHORÉGRAPHIE DES 3 ACTES
# =============================================================================

func _update_act_logic(dt: float) -> void:
	# Bandes cinématiques : entrée douce au début, sortie douce juste avant la fin
	if is_instance_valid(_overlay_ctrl):
		var bar_in: float = _ease_out_cubic(clampf(_elapsed / 0.38, 0.0, 1.0))
		var bar_out: float = 1.0 - _ease_in_out_cubic(clampf((_elapsed - 6.15) / 0.45, 0.0, 1.0))
		_overlay_ctrl.letterbox_ratio = minf(bar_in, bar_out)
		var ash_vignette: float = _ease_in_out_cubic(clampf((_elapsed - 3.95) / 1.9, 0.0, 1.0))
		_overlay_ctrl.vignette_intensity = lerpf(0.18 * bar_in, 0.46, ash_vignette) * (1.0 - 0.35 * (1.0 - bar_out))

	if _elapsed < ACT1_END:
		_update_act1_ignition(dt)
	elif _elapsed < ACT2_END:
		_update_act2_liftoff(dt)
	else:
		_update_act3_destruction(dt)


func _update_act1_ignition(dt: float) -> void:
	var ign_t: float = clampf((_elapsed - 0.20) / (ACT1_END - 0.20), 0.0, 1.0)

	# Bruitages d'allumage progressifs
	while _next_ignition_sfx_idx < IGNITION_SFX_SCHEDULE.size():
		var item: Dictionary = IGNITION_SFX_SCHEDULE[_next_ignition_sfx_idx]
		if _elapsed >= float(item["t"]):
			_play_sfx(String(item["kind"]), float(item["pitch"]), float(item["db"]))
			_next_ignition_sfx_idx += 1
		else:
			break

	# Tremblement comique de la fusée sur son pas de tir
	var rocket_spr: Sprite2D = _get_building_sprite(_rocket)
	if is_instance_valid(rocket_spr):
		var jitter_amp: float = lerpf(0.0, 2.3, ign_t * ign_t)
		rocket_spr.position = _rocket_sprite_orig_pos + Vector2(
			sin(_elapsed * 68.0) * jitter_amp,
			cos(_elapsed * 54.0) * jitter_amp * 0.35
		)

	# Flamme réacteur et halo thermique au sol
	if is_instance_valid(_air_fx_layer):
		_air_fx_layer.ignition_flame_power = ign_t
	if is_instance_valid(_ground_layer):
		_ground_layer.launchpad_heat = ign_t * 0.9

	# Volutes de fumée crème qui s'échappent latéralement du pas de tir
	if ign_t > 0.05 and is_instance_valid(_air_fx_layer):
		_smoke_spawn_accum += dt * lerpf(10.0, 34.0, ign_t)
		var nozzle_pos: Vector2 = _rocket_pos + Vector2(-5.1, 21.0) * _rocket_scale
		while _smoke_spawn_accum >= 1.0:
			_smoke_spawn_accum -= 1.0
			var side: float = -1.0 if _rng.randf() < 0.5 else 1.0
			var vel := Vector2(
				side * _rng.randf_range(38.0, 105.0) * (0.6 + 0.7 * ign_t),
				_rng.randf_range(-24.0, 12.0)
			)
			var col: Color = COL_CREAM if _rng.randf() < 0.65 else COL_CREAM_SHADE
			_air_fx_layer.spawn_smoke_puff(
				nozzle_pos + Vector2(_rng.randf_range(-8.0, 8.0), _rng.randf_range(-4.0, 4.0)),
				vel,
				_rng.randf_range(8.0, 15.0) * (0.7 + 0.6 * ign_t),
				_rng.randf_range(22.0, 38.0),
				_rng.randf_range(0.55, 0.95),
				col,
				COL_CREAM_SHADE.darkened(0.10)
			)
			if _rng.randf() < 0.45:
				_air_fx_layer.spawn_spark(
					nozzle_pos + Vector2(_rng.randf_range(-7.0, 7.0), 0.0),
					Vector2(side * _rng.randf_range(55.0, 140.0), _rng.randf_range(-45.0, 18.0)),
					_rng.randf_range(0.22, 0.45),
					COL_GOLD if _rng.randf() < 0.5 else COL_ORANGE
				)


func _update_act2_liftoff(dt: float) -> void:
	# Transition instantanée au décollage (t = 1.65s)
	if not _liftoff_triggered:
		_liftoff_triggered = true
		_trigger_liftoff_burst()

	# Bruitages d'ascension qui s'éloignent
	while _next_climb_sfx_idx < CLIMB_SFX_SCHEDULE.size():
		var item: Dictionary = CLIMB_SFX_SCHEDULE[_next_climb_sfx_idx]
		if _elapsed >= float(item["t"]):
			_play_sfx(String(item["kind"]), float(item["pitch"]), float(item["db"]))
			_next_climb_sfx_idx += 1
		else:
			break

	# Refroidissement progressif du halo thermique au sol après le départ
	if is_instance_valid(_ground_layer):
		var cool_u: float = clampf((_elapsed - ACT1_END) / 1.4, 0.0, 1.0)
		_ground_layer.launchpad_heat = lerpf(1.0, 0.25, cool_u)
		_ground_layer.launchpad_scorch = clampf(_ground_layer.launchpad_scorch + dt * 2.5, 0.0, 1.0)

	# Courbe de vol de la fusée (1.65s -> 3.58s), puis scintillement étoilé (3.55s -> 3.90s)
	var flight_dur: float = 1.92
	var u: float = clampf((_elapsed - ACT1_END) / flight_dur, 0.0, 1.0)

	if is_instance_valid(_flying_rocket):
		if u < 1.0:
			# Mélange quad + expo pour un arrachement lourd suivi d'une accélération fulgurante
			var accel: float = lerpf(u * u, _ease_in_expo(u), 0.62)
			var pos: Vector2 = _rocket_flight_start.lerp(_rocket_flight_apex, accel)
			# Léger balancement héroïque au début de l'ascension
			var sway: float = sin(u * PI * 3.0) * (1.0 - u) * 7.0
			pos.x += sway
			_flying_rocket.position = pos
			_flying_rocket.rotation = clampf(cos(u * PI * 3.0) * (1.0 - u) * 0.06, -0.09, 0.09)

			# Squash & stretch cartoon puis éloignement dans le ciel
			var sx: float = 1.0
			var sy: float = 1.0
			if u < 0.14:
				var k: float = u / 0.14
				sx = lerpf(1.14, 0.90, k)
				sy = lerpf(0.86, 1.16, k)
			elif u < 0.68:
				var k: float = (u - 0.14) / 0.54
				var zoom_pop: float = 1.0 + sin(k * PI) * 0.24
				sx = 0.92 * zoom_pop
				sy = 1.12 * zoom_pop
			else:
				var k: float = (u - 0.68) / 0.32
				var shrink: float = lerpf(1.0, 0.14, _ease_in_quad(k))
				sx = shrink * 0.92
				sy = shrink * 1.18

			_flying_rocket.scale = _rocket_scale * Vector2(sx, sy)
			_flying_rocket.thrust_power = lerpf(1.25, 0.55, u)
			_flying_rocket.modulate.a = 1.0 - clampf((u - 0.88) / 0.12, 0.0, 1.0)
			_flying_rocket.visible = true

			# Traînée continue de nuages crème cartoon & d'étincelles derrière la tuyère
			if is_instance_valid(_air_fx_layer) and u < 0.90:
				var trail_rate: float = lerpf(42.0, 18.0, u)
				_smoke_spawn_accum += dt * trail_rate
				var nozzle_world: Vector2 = pos + Vector2(0.0, 18.0 * _flying_rocket.scale.y)
				while _smoke_spawn_accum >= 1.0:
					_smoke_spawn_accum -= 1.0
					var p_scale: float = lerpf(1.0, 0.42, u)
					var col: Color = COL_CREAM if _rng.randf() < 0.7 else COL_GOLD
					_air_fx_layer.spawn_smoke_puff(
						nozzle_world + Vector2(_rng.randf_range(-5.0, 5.0), _rng.randf_range(-2.0, 6.0)),
						Vector2(_rng.randf_range(-24.0, 24.0), _rng.randf_range(35.0, 88.0)),
						_rng.randf_range(7.0, 13.0) * p_scale,
						_rng.randf_range(24.0, 42.0) * p_scale,
						_rng.randf_range(0.55, 1.05),
						col,
						COL_CREAM_SHADE
					)
					if _rng.randf() < 0.5:
						_air_fx_layer.spawn_spark(
							nozzle_world,
							Vector2(_rng.randf_range(-42.0, 42.0), _rng.randf_range(65.0, 150.0)),
							_rng.randf_range(0.18, 0.36),
							COL_AMBER if _rng.randf() < 0.5 else COL_ORANGE
						)
		else:
			_flying_rocket.visible = false

	# Scintillement étoilé cartoon au moment où la fusée disparaît dans l'espace
	if not _glint_triggered and _elapsed >= 3.55:
		_glint_triggered = true
		_play_sfx("place", 1.85, -4.5)
		if is_instance_valid(_air_fx_layer):
			_air_fx_layer.trigger_star_glint(_rocket_flight_apex, 0.42)


func _trigger_liftoff_burst() -> void:
	_shake_strength = 11.5
	_play_sfx("destroy", 0.46, -1.5)
	_play_sfx("place", 0.62, -2.5)

	if is_instance_valid(_air_fx_layer):
		_air_fx_layer.ignition_flame_power = 0.0
	if is_instance_valid(_overlay_ctrl):
		_overlay_ctrl.trigger_flash(Color(1.0, 0.94, 0.78, 0.45), 0.28)

	# Masquer le sprite statique de la fusée et révéler le pas de tir vide + la fusée volante
	var rocket_spr: Sprite2D = _get_building_sprite(_rocket)
	if is_instance_valid(rocket_spr):
		rocket_spr.position = _rocket_sprite_orig_pos
		rocket_spr.visible = false
	if is_instance_valid(_gantry_visual):
		_gantry_visual.visible = true
	if is_instance_valid(_flying_rocket):
		_flying_rocket.position = _rocket_flight_start
		_flying_rocket.visible = true
	if is_instance_valid(_ground_layer):
		_ground_layer.launchpad_scorch = 0.65

	# Gros anneau de nuages de fumée crème qui s'étale autour du pas de tir
	if is_instance_valid(_air_fx_layer):
		var base_pos: Vector2 = _rocket_pos + Vector2(-4.0, 18.0) * _rocket_scale
		for i: int in range(18):
			var ang: float = TAU * float(i) / 18.0 + _rng.randf_range(-0.15, 0.15)
			var spd: float = _rng.randf_range(55.0, 145.0)
			var vel := Vector2(cos(ang) * spd, sin(ang) * spd * 0.55 - 12.0)
			_air_fx_layer.spawn_smoke_puff(
				base_pos + Vector2(cos(ang), sin(ang) * 0.5) * 10.0,
				vel,
				_rng.randf_range(12.0, 19.0),
				_rng.randf_range(34.0, 52.0),
				_rng.randf_range(0.75, 1.25),
				COL_CREAM if (i % 2 == 0) else COL_CREAM_SHADE,
				COL_CREAM_SHADE.darkened(0.12)
			)
		for _j: int in range(16):
			var ang2: float = _rng.randf_range(0.0, TAU)
			_air_fx_layer.spawn_spark(
				base_pos,
				Vector2(cos(ang2), sin(ang2) * 0.65) * _rng.randf_range(80.0, 195.0),
				_rng.randf_range(0.25, 0.55),
				COL_GOLD if _rng.randf() < 0.5 else COL_ORANGE
			)


func _update_act3_destruction(dt: float) -> void:
	# Point zéro : souffle catastrophique partant du pas de tir (t = 3.95s)
	if not _ground_zero_triggered and _elapsed >= 3.95:
		_ground_zero_triggered = true
		_trigger_ground_zero_blast()

	# Propagation du shader de dévastation et des teintes cendrées
	var dev_u: float = clampf((_elapsed - 3.95) / 1.95, 0.0, 1.0)
	var wave_u: float = _ease_out_cubic(clampf((_elapsed - 3.95) / 1.75, 0.0, 1.0))
	var heat_u: float = sin(clampf((_elapsed - 3.95) / 1.85, 0.0, 1.0) * PI)

	if _wasteland_mat != null:
		_wasteland_mat.set_shader_parameter("devastation", _ease_out_cubic(dev_u))
		_wasteland_mat.set_shader_parameter("wave_radius", lerpf(0.02, 1.55, wave_u))
		_wasteland_mat.set_shader_parameter("heat_intensity", heat_u)

	var ash_tint: Color = Color.WHITE.lerp(Color(0.42, 0.39, 0.35, 1.0), _ease_out_cubic(dev_u))
	for entry: Dictionary in _modulate_targets:
		var target_node: Variant = entry.get("node", null)
		if is_instance_valid(target_node) and target_node is CanvasItem:
			var orig_col: Color = entry["orig"] as Color
			(target_node as CanvasItem).modulate = orig_col * ash_tint

	if is_instance_valid(_ground_layer):
		_ground_layer.devastation_progress = _ease_out_cubic(dev_u)
		_ground_layer.update_cracks(_elapsed)

	# Effondrement du portique de lancement vide (t = 3.98s -> 4.24s)
	if is_instance_valid(_gantry_visual) and _gantry_visual.visible:
		var g_u: float = clampf((_elapsed - 3.98) / 0.24, 0.0, 1.0)
		if g_u > 0.0:
			_gantry_visual.rotation = _ease_in_quad(g_u) * 0.58
			_gantry_visual.scale = _rocket_scale * Vector2(lerpf(1.0, 1.28, g_u), lerpf(1.0, 0.14, g_u))
			_gantry_visual.modulate = Color.WHITE.lerp(Color(1.0, 0.45, 0.2, 0.0), g_u)
			if g_u >= 1.0:
				_gantry_visual.visible = false

	# Réaction en chaîne sur chaque bâtiment placé
	for ev: Dictionary in _building_events:
		var bld_var: Variant = ev["building"]
		if not is_instance_valid(bld_var):
			ev["destroyed"] = true
			continue
		var bld: Node2D = bld_var as Node2D
		var start_t: float = float(ev["start_t"])
		var pop_t: float = float(ev["pop_t"])

		if not bool(ev["destroyed"]) and _elapsed >= start_t:
			if not bool(ev["wobble_started"]):
				ev["wobble_started"] = true
				ev["pos"] = _get_local_pos(bld)
			var wob_u: float = clampf((_elapsed - start_t) / maxf(pop_t - start_t, 0.05), 0.0, 1.0)
			var orig_scale: Vector2 = ev["orig_scale"] as Vector2
			var orig_rot: float = float(ev["orig_rot"])
			var tilt_dir: float = float(ev["tilt_dir"])
			bld.scale = orig_scale * Vector2(lerpf(1.0, 1.24, wob_u), lerpf(1.0, 0.62, wob_u))
			bld.rotation = orig_rot + tilt_dir * wob_u * 0.24
			bld.modulate = Color.WHITE.lerp(Color(1.0, 0.45, 0.22, 1.0), wob_u)

			if _elapsed >= pop_t:
				ev["destroyed"] = true
				bld.visible = false
				_spawn_cartoon_destruction_burst(ev["pos"] as Vector2, float(ev["radius"]), true)

	# Impacts de terrain additionnels pour embraser toute l'île
	for blast: Dictionary in _island_blast_events:
		if not bool(blast["done"]) and _elapsed >= float(blast["t"]):
			blast["done"] = true
			_spawn_cartoon_destruction_burst(blast["pos"] as Vector2, float(blast["radius"]), false)

	# Nuages de smog toxique cartoon qui s'élèvent et recouvrent l'île
	if _elapsed >= 4.45 and _elapsed <= 6.35 and is_instance_valid(_air_fx_layer):
		_smog_spawn_accum += dt * 11.5
		while _smog_spawn_accum >= 1.0:
			_smog_spawn_accum -= 1.0
			var smog_pos: Vector2 = _pick_random_island_point()
			var smog_col: Color = COL_SMOG_MID if _rng.randf() < 0.55 else (COL_SMOG_LIGHT if _rng.randf() < 0.5 else COL_SMOG_DARK)
			_air_fx_layer.spawn_smog_cloud(
				smog_pos,
				Vector2(_rng.randf_range(-16.0, 22.0), _rng.randf_range(-10.0, 6.0)),
				_rng.randf_range(34.0, 66.0),
				smog_col
			)

	# Flash dramatique final puis révélation calme de l'île en cendres (t = 5.85s)
	if not _climax_flash_triggered and _elapsed >= 5.85:
		_climax_flash_triggered = true
		_shake_strength = maxf(_shake_strength, 12.0)
		_play_sfx("destroy", 0.36, -1.0)
		if is_instance_valid(_overlay_ctrl):
			_overlay_ctrl.trigger_flash(Color(1.0, 0.90, 0.72, 0.62), 0.72)


func _trigger_ground_zero_blast() -> void:
	_shake_strength = 18.5
	_play_sfx("destroy", 0.40, 0.0)
	_play_sfx("place", 0.45, -2.0)

	if is_instance_valid(_overlay_ctrl):
		_overlay_ctrl.trigger_flash(Color(1.0, 0.88, 0.56, 0.52), 0.34)

	if is_instance_valid(_ground_layer):
		_ground_layer.launchpad_scorch = 1.0
		_ground_layer.add_crater(_rocket_pos, 52.0, _rng)

	if is_instance_valid(_air_fx_layer):
		var max_r: float = maxf(_island_rect.size.x, _island_rect.size.y) * 0.95
		_air_fx_layer.spawn_shockwave(_rocket_pos, max_r, 1.42, COL_ORANGE, COL_GOLD, 22.0)
		_air_fx_layer.spawn_shockwave(_rocket_pos, max_r * 0.82, 1.15, COL_GOLD, COL_CREAM, 14.0)
		_air_fx_layer.spawn_star_flash(_rocket_pos, 68.0, 0.28)

		for _i: int in range(14):
			var ang: float = _rng.randf_range(0.0, TAU)
			var spd: float = _rng.randf_range(45.0, 130.0)
			_air_fx_layer.spawn_smoke_puff(
				_rocket_pos + Vector2(cos(ang), sin(ang)) * _rng.randf_range(4.0, 18.0),
				Vector2(cos(ang) * spd, sin(ang) * spd * 0.7 - 18.0),
				_rng.randf_range(16.0, 26.0),
				_rng.randf_range(46.0, 74.0),
				_rng.randf_range(1.1, 1.8),
				COL_ASH_MID if _rng.randf() < 0.6 else COL_ASH_LIGHT,
				COL_ASH_DARK
			)
		for _j: int in range(16):
			var ang2: float = _rng.randf_range(0.0, TAU)
			_air_fx_layer.spawn_debris(
				_rocket_pos,
				Vector2(cos(ang2) * _rng.randf_range(75.0, 210.0), _rng.randf_range(-210.0, -70.0)),
				_rng.randf_range(5.0, 11.0),
				COL_GANTRY_ORANGE if _rng.randf() < 0.45 else COL_NAVY_PAD,
				_rng.randf_range(0.75, 1.3)
			)


func _spawn_cartoon_destruction_burst(pos: Vector2, radius: float, is_building: bool) -> void:
	_shake_strength = maxf(_shake_strength, 7.5 if is_building else 5.0)

	# Limiteur anti-saturation audio si la ville compte beaucoup de bâtiments
	if _elapsed - _last_destroy_sfx_time >= 0.085:
		_last_destroy_sfx_time = _elapsed
		var pitch: float = _rng.randf_range(0.72, 1.24) if is_building else _rng.randf_range(0.55, 0.92)
		var vol_db: float = -3.5 if is_building else -7.0
		_play_sfx("destroy", pitch, vol_db)

	if is_instance_valid(_ground_layer):
		_ground_layer.add_crater(pos, radius * _rng.randf_range(0.82, 1.12), _rng)

	if not is_instance_valid(_air_fx_layer):
		return

	_air_fx_layer.spawn_star_flash(pos, radius * 1.45, 0.22)

	var puff_count: int = 7 if is_building else 5
	for _i: int in range(puff_count):
		var ang: float = _rng.randf_range(0.0, TAU)
		var spd: float = _rng.randf_range(26.0, 82.0)
		var col: Color = COL_ASH_LIGHT if _rng.randf() < 0.45 else (COL_ASH_MID if _rng.randf() < 0.65 else COL_CREAM_SHADE)
		_air_fx_layer.spawn_smoke_puff(
			pos + Vector2(_rng.randf_range(-radius * 0.4, radius * 0.4), _rng.randf_range(-radius * 0.3, radius * 0.3)),
			Vector2(cos(ang) * spd, sin(ang) * spd * 0.6 - 24.0),
			_rng.randf_range(11.0, 18.0),
			_rng.randf_range(30.0, 52.0),
			_rng.randf_range(0.85, 1.5),
			col,
			COL_ASH_DARK
		)

	var debris_count: int = 8 if is_building else 5
	for _j: int in range(debris_count):
		var col_idx: int = _rng.randi_range(0, DEBRIS_PALETTE.size() - 1)
		_air_fx_layer.spawn_debris(
			pos + Vector2(_rng.randf_range(-10.0, 10.0), _rng.randf_range(-8.0, 4.0)),
			Vector2(_rng.randf_range(-145.0, 145.0), _rng.randf_range(-185.0, -65.0)),
			_rng.randf_range(4.5, 9.5),
			DEBRIS_PALETTE[col_idx],
			_rng.randf_range(0.65, 1.15)
		)

	for _k: int in range(6):
		var a: float = _rng.randf_range(0.0, TAU)
		_air_fx_layer.spawn_spark(
			pos,
			Vector2(cos(a), sin(a)) * _rng.randf_range(65.0, 150.0),
			_rng.randf_range(0.20, 0.42),
			COL_GOLD if _rng.randf() < 0.5 else COL_ORANGE
		)


func _pick_random_island_point() -> Vector2:
	for _attempt: int in range(12):
		var cand := Vector2(
			_rng.randf_range(_island_rect.position.x + 25.0, _island_rect.end.x - 25.0),
			_rng.randf_range(_island_rect.position.y + 25.0, _island_rect.end.y - 25.0)
		)
		if Geometry2D.is_point_in_polygon(cand, _island_poly):
			return cand
	return _island_center + Vector2(_rng.randf_range(-240.0, 240.0), _rng.randf_range(-130.0, 130.0))


func _update_particles_and_layers(dt: float) -> void:
	if is_instance_valid(_flying_rocket) and _flying_rocket.visible:
		_flying_rocket.step(dt)
	if is_instance_valid(_air_fx_layer):
		_air_fx_layer.step(dt)
	if is_instance_valid(_ground_layer):
		_ground_layer.queue_redraw()
	if is_instance_valid(_overlay_ctrl):
		_overlay_ctrl.step(dt)


# =============================================================================
# GESTION AUDIO (DUPLICATION SÛRE DES SFX EXISTANTS)
# =============================================================================

func _play_sfx(kind: String, pitch_scale: float, volume_db: float) -> void:
	var src: AudioStreamPlayer = _sfx_place if kind == "place" else _sfx_destroy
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
	var ttl: float = clampf((est_len / maxf(player.pitch_scale, 0.25)) + 0.35, 0.6, 4.5)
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
# FIN DE SÉQUENCE & NETTOYAGE
# =============================================================================

func _finish_sequence() -> void:
	if _is_finished:
		return
	_is_finished = true
	_is_playing = false
	set_process(false)

	# S'assurer que tous les bâtiments restants sont bien masqués et la dévastation à 100%
	for ev: Dictionary in _building_events:
		if not bool(ev["destroyed"]):
			ev["destroyed"] = true
			var bld_var: Variant = ev["building"]
			if is_instance_valid(bld_var) and bld_var is Node2D:
				(bld_var as Node2D).visible = false

	if _wasteland_mat != null:
		_wasteland_mat.set_shader_parameter("devastation", 1.0)
		_wasteland_mat.set_shader_parameter("wave_radius", 2.0)
		_wasteland_mat.set_shader_parameter("heat_intensity", 0.0)

	_detach_and_free(_flying_rocket)
	_flying_rocket = null
	_detach_and_free(_gantry_visual)
	_gantry_visual = null

	# Nettoyer la couche d'effets plein écran (bandes/flash) pour laisser la popup DLC nette
	_detach_and_free(_overlay_layer)
	_overlay_layer = null
	_overlay_ctrl = null

	# Nettoyer les effets transitoires tout en conservant le smog calme & le sol dévasté
	if is_instance_valid(_air_fx_layer):
		_air_fx_layer.freeze_for_aftermath()

	_cleanup_active_sfx()

	if is_instance_valid(_camera):
		_camera.position = _cam_wide_pos
		_camera.zoom = _cam_wide_zoom
		_camera.offset = Vector2.ZERO
	_unlock_camera()

	sequence_finished.emit()


# =============================================================================
# FONCTIONS D'EASING DÉTERMINISTES
# =============================================================================

static func _ease_in_quad(t: float) -> float:
	var c: float = clampf(t, 0.0, 1.0)
	return c * c


static func _ease_out_cubic(t: float) -> float:
	var c: float = 1.0 - clampf(t, 0.0, 1.0)
	return 1.0 - c * c * c


static func _ease_in_out_cubic(t: float) -> float:
	var c: float = clampf(t, 0.0, 1.0)
	if c < 0.5:
		return 4.0 * c * c * c
	var f: float = -2.0 * c + 2.0
	return 1.0 - (f * f * f) * 0.5


static func _ease_in_expo(t: float) -> float:
	var c: float = clampf(t, 0.0, 1.0)
	if c <= 0.0001:
		return 0.0
	return pow(2.0, 10.0 * c - 10.0)


# =============================================================================
# CLASSES VISUELLES INTERNES (STYLE VECTORIEL CARTOON UNIVERCITY)
# =============================================================================

class _GroundDevastationLayer extends Node2D:
	var launchpad_pos: Vector2 = Vector2.ZERO
	var island_poly: PackedVector2Array = PackedVector2Array()
	var launchpad_heat: float = 0.0
	var launchpad_scorch: float = 0.0
	var devastation_progress: float = 0.0
	var use_fallback_ash_tint: bool = false

	var _cracks: Array[Dictionary] = []
	var _craters: Array[Dictionary] = []

	func setup(origin: Vector2, poly: PackedVector2Array) -> void:
		launchpad_pos = origin
		island_poly = poly

	func add_crack(pts: PackedVector2Array, width: float, start_t: float, duration: float) -> void:
		_cracks.append({
			"pts": pts,
			"width": width,
			"start_t": start_t,
			"duration": maxf(duration, 0.1),
			"progress": 0.0,
			"glow": 0.0
		})

	func update_cracks(elapsed: float) -> void:
		for c: Dictionary in _cracks:
			var st: float = float(c["start_t"])
			var dur: float = float(c["duration"])
			var p: float = clampf((elapsed - st) / dur, 0.0, 1.0)
			c["progress"] = p
			var heat_u: float = clampf(1.0 - (elapsed - st) / (dur + 0.95), 0.0, 1.0)
			c["glow"] = heat_u * (1.0 if p > 0.01 else 0.0)

	func add_crater(pos: Vector2, radius: float, rng: RandomNumberGenerator) -> void:
		var rim_pts := PackedVector2Array()
		var inner_pts := PackedVector2Array()
		var segs: int = 12
		for i: int in range(segs):
			var a: float = TAU * float(i) / float(segs)
			var jitter: float = rng.randf_range(0.78, 1.18)
			var r_out: float = radius * jitter
			rim_pts.append(pos + Vector2(cos(a) * r_out, sin(a) * r_out * 0.68))
			inner_pts.append(pos + Vector2(cos(a) * r_out * 0.58, sin(a) * r_out * 0.40))

		var rim_outline := PackedVector2Array(rim_pts)
		if rim_pts.size() > 0:
			rim_outline.append(rim_pts[0])

		var pebbles: Array[Dictionary] = []
		for _p: int in range(5):
			var pa: float = rng.randf_range(0.0, TAU)
			var dist: float = radius * rng.randf_range(0.75, 1.25)
			pebbles.append({
				"pos": pos + Vector2(cos(pa) * dist, sin(pa) * dist * 0.68),
				"r": rng.randf_range(2.2, 4.6)
			})

		_craters.append({
			"pos": pos,
			"radius": radius,
			"rim": rim_pts,
			"rim_outline": rim_outline,
			"inner": inner_pts,
			"pebbles": pebbles
		})

	func _draw() -> void:
		# Repli assombrissant sur le polygone de l'île si aucun shader n'est monté
		if use_fallback_ash_tint and devastation_progress > 0.01 and island_poly.size() >= 3:
			draw_colored_polygon(island_poly, Color(0.18, 0.16, 0.14, 0.62 * devastation_progress))

		# Trace carbonisée sous le pas de tir
		if launchpad_scorch > 0.01:
			var sc_r: float = 44.0 * launchpad_scorch
			_draw_ellipse(launchpad_pos + Vector2(0.0, 14.0), Vector2(sc_r * 1.25, sc_r * 0.72), Color(0.18, 0.15, 0.13, 0.55 * launchpad_scorch))
			_draw_ellipse(launchpad_pos + Vector2(0.0, 14.0), Vector2(sc_r * 0.75, sc_r * 0.44), Color(0.11, 0.09, 0.08, 0.78 * launchpad_scorch))

		# Halo chaleureux d'allumage au sol
		if launchpad_heat > 0.01:
			var hr: float = 28.0 + 30.0 * launchpad_heat
			_draw_ellipse(launchpad_pos + Vector2(-4.0, 16.0), Vector2(hr * 1.35, hr * 0.78), Color(0.96, 0.36, 0.16, 0.28 * launchpad_heat))
			_draw_ellipse(launchpad_pos + Vector2(-4.0, 16.0), Vector2(hr * 0.78, hr * 0.45), Color(1.0, 0.85, 0.42, 0.42 * launchpad_heat))

		# Fissures cartoon rayonnantes
		for c: Dictionary in _cracks:
			var prog: float = float(c["progress"])
			if prog <= 0.005:
				continue
			var pts: PackedVector2Array = c["pts"] as PackedVector2Array
			if pts.size() < 2:
				continue
			var w: float = float(c["width"])
			var glow: float = float(c["glow"])
			var draw_pts: PackedVector2Array = _slice_polyline(pts, prog)
			if draw_pts.size() < 2:
				continue
			draw_polyline(draw_pts, Color(0.28, 0.24, 0.21, 0.72), w + 3.0, true)
			draw_polyline(draw_pts, Color(0.11, 0.09, 0.08, 0.94), w, true)
			if glow > 0.05:
				var lava_col := Color(0.98, 0.46, 0.14, 0.85 * glow)
				draw_polyline(draw_pts, lava_col, maxf(w * 0.44, 1.4), true)

		# Cratères carbonisés et gravats cartoon
		for cr: Dictionary in _craters:
			var rim: PackedVector2Array = cr["rim"] as PackedVector2Array
			var rim_outline: PackedVector2Array = cr["rim_outline"] as PackedVector2Array
			var inner: PackedVector2Array = cr["inner"] as PackedVector2Array
			if rim.size() >= 3:
				draw_colored_polygon(rim, Color(0.24, 0.21, 0.19, 0.88))
				draw_polyline(rim_outline, Color(0.12, 0.10, 0.09, 0.85), 2.0, true)
			if inner.size() >= 3:
				draw_colored_polygon(inner, Color(0.13, 0.11, 0.10, 0.92))
			var pebbles: Array = cr["pebbles"] as Array
			for pb: Variant in pebbles:
				var pd: Dictionary = pb as Dictionary
				draw_circle(pd["pos"] as Vector2, float(pd["r"]), Color(0.36, 0.32, 0.28, 0.92))

	func _draw_ellipse(center: Vector2, radii: Vector2, col: Color) -> void:
		var pts := PackedVector2Array()
		for i: int in range(18):
			var a: float = TAU * float(i) / 18.0
			pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
		draw_colored_polygon(pts, col)

	func _slice_polyline(pts: PackedVector2Array, ratio: float) -> PackedVector2Array:
		var clamped: float = clampf(ratio, 0.0, 1.0)
		var seg_count: int = pts.size() - 1
		var target_f: float = clamped * float(seg_count)
		var full_segs: int = int(floor(target_f))
		var rem: float = target_f - float(full_segs)
		var out := PackedVector2Array()
		for i: int in range(mini(full_segs + 1, pts.size())):
			out.append(pts[i])
		if full_segs < seg_count and rem > 0.001:
			out.append(pts[full_segs].lerp(pts[full_segs + 1], rem))
		return out


class _LaunchpadGantryVisual extends Node2D:
	## Pas de tir vide + tour de lancement restant au sol après le décollage.

	func _draw() -> void:
		# Base marine du pas de tir (alignée sur fusee.tscn)
		var pad_rect := Rect2(-14.5, 20.5, 33.5, 6.0)
		draw_rect(pad_rect, COL_NAVY_PAD, true)
		draw_rect(Rect2(-14.5, 20.5, 33.5, 1.8), Color("#4A6A9B"), true)
		draw_rect(Rect2(-11.0, 21.8, 12.5, 3.4), COL_NAVY_DARK, true)

		# Deux mâchoires de maintien carbonisées (où reposait la fusée)
		draw_rect(Rect2(-12.5, 15.5, 3.0, 5.2), COL_NAVY_DARK, true)
		draw_rect(Rect2(-0.5, 15.5, 3.0, 5.2), COL_NAVY_DARK, true)

		# Tour / portique métallique sur la droite
		var tx: float = 8.4
		var tw: float = 7.8
		var top_y: float = -30.5
		var bot_y: float = 20.5

		# Fond treillis sombre
		draw_rect(Rect2(tx, top_y, tw, bot_y - top_y), Color("#44495C"), true)
		# Montants verticaux
		draw_line(Vector2(tx + 0.6, top_y), Vector2(tx + 0.6, bot_y), COL_GANTRY_SLATE, 1.5, true)
		draw_line(Vector2(tx + tw - 0.6, top_y), Vector2(tx + tw - 0.6, bot_y), COL_GANTRY_ORANGE, 1.6, true)

		# Croisillons horizontaux & diagonaux
		var steps: int = 8
		var dy: float = (bot_y - top_y) / float(steps)
		for i: int in range(steps):
			var y0: float = top_y + float(i) * dy
			var y1: float = y0 + dy
			draw_line(Vector2(tx + 0.6, y0), Vector2(tx + tw - 0.6, y0), COL_GANTRY_ORANGE, 1.1, true)
			if i % 2 == 0:
				draw_line(Vector2(tx + 0.6, y0), Vector2(tx + tw - 0.6, y1), COL_GANTRY_ORANGE, 1.0, true)
			else:
				draw_line(Vector2(tx + tw - 0.6, y0), Vector2(tx + 0.6, y1), COL_GANTRY_ORANGE, 1.0, true)

		# Coiffe orange & paratonnerre au sommet de la tour
		var cap := PackedVector2Array([
			Vector2(tx + 0.8, top_y),
			Vector2(tx + tw * 0.5, top_y - 4.2),
			Vector2(tx + tw - 0.8, top_y)
		])
		draw_colored_polygon(cap, Color("#F47B20"))
		draw_line(Vector2(tx + tw * 0.5, top_y - 4.0), Vector2(tx + tw * 0.5, top_y - 7.8), Color("#3B3330"), 1.3, true)

		# Bras ombilical détaché qui pendouille
		draw_line(Vector2(tx + 0.5, 3.0), Vector2(tx - 4.6, 6.2), COL_GANTRY_ORANGE, 1.3, true)


class _FlyingRocketVisual extends Node2D:
	## Fusée illustrée vectorielle fidèle à la Fusée qui décoiffe d'UniverCity.
	var thrust_power: float = 1.0
	var _anim_t: float = 0.0

	func step(dt: float) -> void:
		_anim_t += dt
		queue_redraw()

	func _draw() -> void:
		# 1. Panache de flamme cartoon multicouche sous la tuyère
		if thrust_power > 0.02:
			var pulse: float = 1.0 + sin(_anim_t * 52.0) * 0.14 + cos(_anim_t * 31.0) * 0.08
			var flame_len: float = (28.0 + 18.0 * thrust_power) * pulse
			var flame_w: float = (7.2 + 2.4 * thrust_power) * (0.94 + 0.10 * sin(_anim_t * 39.0))
			var base_y: float = 16.5

			# Couche extérieure orange vif
			var outer_flame := PackedVector2Array([
				Vector2(-flame_w * 0.68, base_y),
				Vector2(-flame_w, base_y + flame_len * 0.42),
				Vector2(0.0, base_y + flame_len),
				Vector2(flame_w, base_y + flame_len * 0.42),
				Vector2(flame_w * 0.68, base_y)
			])
			draw_colored_polygon(outer_flame, COL_ORANGE)

			# Couche intermédiaire ambre-or
			var mid_flame := PackedVector2Array([
				Vector2(-flame_w * 0.48, base_y),
				Vector2(-flame_w * 0.66, base_y + flame_len * 0.36),
				Vector2(0.0, base_y + flame_len * 0.76),
				Vector2(flame_w * 0.66, base_y + flame_len * 0.36),
				Vector2(flame_w * 0.48, base_y)
			])
			draw_colored_polygon(mid_flame, COL_AMBER)

			# Cœur jaune lumineux + crème
			var inner_flame := PackedVector2Array([
				Vector2(-flame_w * 0.30, base_y),
				Vector2(-flame_w * 0.36, base_y + flame_len * 0.28),
				Vector2(0.0, base_y + flame_len * 0.50),
				Vector2(flame_w * 0.36, base_y + flame_len * 0.28),
				Vector2(flame_w * 0.30, base_y)
			])
			draw_colored_polygon(inner_flame, COL_GOLD)
			draw_circle(Vector2(0.0, base_y + 3.2), flame_w * 0.28, COL_CREAM)

		# 2. Tuyère moteur sombre
		var nozzle := PackedVector2Array([
			Vector2(-3.4, 14.0),
			Vector2(3.4, 14.0),
			Vector2(4.4, 17.4),
			Vector2(-4.4, 17.4)
		])
		draw_colored_polygon(nozzle, COL_NAVY_DARK)

		# 3. Ailerons latéraux rouges
		var left_fin := PackedVector2Array([
			Vector2(-4.8, 3.2),
			Vector2(-9.6, 10.2),
			Vector2(-8.8, 17.0),
			Vector2(-4.6, 13.6)
		])
		var right_fin := PackedVector2Array([
			Vector2(4.8, 3.2),
			Vector2(9.6, 10.2),
			Vector2(8.8, 17.0),
			Vector2(4.6, 13.6)
		])
		draw_colored_polygon(left_fin, COL_ROCKET_RED)
		draw_colored_polygon(right_fin, COL_ROCKET_RED_DARK)

		# 4. Fuselage crème + ombre cartoon côté droit
		var body_pts := PackedVector2Array([
			Vector2(-4.2, -7.2),
			Vector2(4.2, -7.2),
			Vector2(5.4, 2.0),
			Vector2(4.6, 14.4),
			Vector2(-4.6, 14.4),
			Vector2(-5.4, 2.0)
		])
		draw_colored_polygon(body_pts, COL_CREAM)

		var shade_pts := PackedVector2Array([
			Vector2(1.0, -7.2),
			Vector2(4.2, -7.2),
			Vector2(5.4, 2.0),
			Vector2(4.6, 14.4),
			Vector2(1.4, 14.4)
		])
		draw_colored_polygon(shade_pts, COL_CREAM_SHADE)

		# 5. Coiffe rouge pointue + double bande crème
		var nose_pts := PackedVector2Array([
			Vector2(0.0, -17.8),
			Vector2(3.6, -11.4),
			Vector2(4.4, -6.2),
			Vector2(-4.4, -6.2),
			Vector2(-3.6, -11.4)
		])
		draw_colored_polygon(nose_pts, COL_ROCKET_RED)
		draw_line(Vector2(-3.8, -8.5), Vector2(3.8, -8.5), COL_CREAM, 1.3, true)
		draw_line(Vector2(-4.2, -6.6), Vector2(4.2, -6.6), COL_CREAM, 1.0, true)

		# 6. Hublot rond rouge + reflet clair
		draw_circle(Vector2(0.0, -2.0), 3.0, COL_ROCKET_RED)
		draw_circle(Vector2(0.0, -2.0), 1.8, Color("#EBF7FF"))
		draw_circle(Vector2(-0.6, -2.6), 0.65, Color.WHITE)

		# 7. Aileron central frontal rouge
		var mid_fin := PackedVector2Array([
			Vector2(0.0, 2.2),
			Vector2(2.2, 8.8),
			Vector2(1.6, 15.6),
			Vector2(-1.6, 15.6),
			Vector2(-2.2, 8.8)
		])
		draw_colored_polygon(mid_fin, COL_ROCKET_RED)


class _AirEffectsLayer extends Node2D:
	## Particules vectorielles cartoon : flamme d'allumage, ondes de choc, nuages, débris, smog, étoile.
	var ignition_flame_power: float = 0.0
	var _nozzle_pos: Vector2 = Vector2.ZERO
	var _nozzle_scale: Vector2 = Vector2.ONE
	var _time: float = 0.0
	var _frozen_aftermath: bool = false
	var _local_rng: RandomNumberGenerator = RandomNumberGenerator.new()

	func _init() -> void:
		_local_rng.seed = 133742

	var _smoke_puffs: Array[Dictionary] = []
	var _smog_clouds: Array[Dictionary] = []
	var _debris: Array[Dictionary] = []
	var _sparks: Array[Dictionary] = []
	var _shockwaves: Array[Dictionary] = []
	var _star_flashes: Array[Dictionary] = []
	var _glint: Dictionary = {}

	func set_nozzle_anchor(pos: Vector2, scl: Vector2) -> void:
		_nozzle_pos = pos
		_nozzle_scale = scl

	func spawn_smoke_puff(
		pos: Vector2,
		vel: Vector2,
		r_start: float,
		r_end: float,
		life: float,
		col: Color,
		shade_col: Color
	) -> void:
		_smoke_puffs.append({
			"pos": pos,
			"vel": vel,
			"r0": r_start,
			"r1": r_end,
			"age": 0.0,
			"life": maxf(life, 0.15),
			"col": col,
			"shade": shade_col
		})

	func spawn_smog_cloud(pos: Vector2, vel: Vector2, radius: float, col: Color) -> void:
		if _smog_clouds.size() >= 34:
			return
		_smog_clouds.append({
			"pos": pos,
			"vel": vel,
			"radius": radius,
			"age": 0.0,
			"col": col
		})

	func spawn_debris(pos: Vector2, vel: Vector2, size_px: float, col: Color, life: float) -> void:
		_debris.append({
			"pos": pos,
			"start_y": pos.y + 8.0,
			"vel": vel,
			"size": size_px,
			"rot": _local_rng.randf_range(0.0, TAU),
			"rot_spd": _local_rng.randf_range(-11.0, 11.0),
			"col": col,
			"age": 0.0,
			"life": maxf(life, 0.25)
		})

	func spawn_spark(pos: Vector2, vel: Vector2, life: float, col: Color) -> void:
		_sparks.append({
			"pos": pos,
			"vel": vel,
			"age": 0.0,
			"life": maxf(life, 0.1),
			"col": col
		})

	func spawn_shockwave(
		origin: Vector2,
		max_radius: float,
		duration: float,
		outer_col: Color,
		inner_col: Color,
		thickness: float
	) -> void:
		_shockwaves.append({
			"pos": origin,
			"max_r": max_radius,
			"age": 0.0,
			"dur": maxf(duration, 0.2),
			"outer_col": outer_col,
			"inner_col": inner_col,
			"thick": thickness
		})

	func spawn_star_flash(pos: Vector2, radius: float, duration: float) -> void:
		_star_flashes.append({
			"pos": pos,
			"radius": radius,
			"age": 0.0,
			"dur": maxf(duration, 0.08),
			"rot": _local_rng.randf_range(0.0, PI * 0.25)
		})

	func trigger_star_glint(pos: Vector2, duration: float) -> void:
		_glint = {
			"pos": pos,
			"age": 0.0,
			"dur": maxf(duration, 0.15)
		}

	func freeze_for_aftermath() -> void:
		_frozen_aftermath = true
		ignition_flame_power = 0.0
		_shockwaves.clear()
		_star_flashes.clear()
		_sparks.clear()
		_debris.clear()
		_smoke_puffs.clear()
		_glint.clear()
		queue_redraw()

	func step(dt: float) -> void:
		if _frozen_aftermath:
			return
		_time += dt

		# Nuages de fumée transitoires
		var i: int = _smoke_puffs.size() - 1
		while i >= 0:
			var p: Dictionary = _smoke_puffs[i]
			p["age"] = float(p["age"]) + dt
			if float(p["age"]) >= float(p["life"]):
				_smoke_puffs.remove_at(i)
			else:
				var vel: Vector2 = p["vel"] as Vector2
				p["pos"] = (p["pos"] as Vector2) + vel * dt
				p["vel"] = vel * maxf(1.0 - dt * 2.2, 0.0)
			i -= 1

		# Nuages de smog toxique persistants qui dérivent lentement
		for sm: Dictionary in _smog_clouds:
			sm["age"] = float(sm["age"]) + dt
			var sv: Vector2 = sm["vel"] as Vector2
			sm["pos"] = (sm["pos"] as Vector2) + sv * dt
			sm["vel"] = sv * maxf(1.0 - dt * 0.45, 0.25)

		# Débris cartoon avec gravité et rebond
		i = _debris.size() - 1
		while i >= 0:
			var d: Dictionary = _debris[i]
			d["age"] = float(d["age"]) + dt
			if float(d["age"]) >= float(d["life"]):
				_debris.remove_at(i)
			else:
				var dv: Vector2 = d["vel"] as Vector2
				dv.y += 420.0 * dt
				var dp: Vector2 = (d["pos"] as Vector2) + dv * dt
				var floor_y: float = float(d["start_y"])
				if dp.y > floor_y and dv.y > 0.0:
					dp.y = floor_y
					dv.y *= -0.35
					dv.x *= 0.65
				d["pos"] = dp
				d["vel"] = dv
				d["rot"] = float(d["rot"]) + float(d["rot_spd"]) * dt
			i -= 1

		# Étincelles
		i = _sparks.size() - 1
		while i >= 0:
			var sp: Dictionary = _sparks[i]
			sp["age"] = float(sp["age"]) + dt
			if float(sp["age"]) >= float(sp["life"]):
				_sparks.remove_at(i)
			else:
				var sv2: Vector2 = sp["vel"] as Vector2
				sp["pos"] = (sp["pos"] as Vector2) + sv2 * dt
				sp["vel"] = sv2 * maxf(1.0 - dt * 3.0, 0.0)
			i -= 1

		# Ondes de choc
		i = _shockwaves.size() - 1
		while i >= 0:
			var sw: Dictionary = _shockwaves[i]
			sw["age"] = float(sw["age"]) + dt
			if float(sw["age"]) >= float(sw["dur"]):
				_shockwaves.remove_at(i)
			i -= 1

		# Éclats d'explosion cartoon
		i = _star_flashes.size() - 1
		while i >= 0:
			var sf: Dictionary = _star_flashes[i]
			sf["age"] = float(sf["age"]) + dt
			if float(sf["age"]) >= float(sf["dur"]):
				_star_flashes.remove_at(i)
			i -= 1

		# Scintillement étoilé de la fusée dans le ciel
		if not _glint.is_empty():
			_glint["age"] = float(_glint["age"]) + dt
			if float(_glint["age"]) >= float(_glint["dur"]):
				_glint.clear()

		queue_redraw()

	func _draw() -> void:
		# 1. Flamme d'allumage dynamique sous le pas de tir (Acte 1)
		if ignition_flame_power > 0.02:
			_draw_ignition_flame()

		# 2. Ondes de choc circulaires cartoon
		for sw: Dictionary in _shockwaves:
			var u: float = clampf(float(sw["age"]) / float(sw["dur"]), 0.0, 1.0)
			var ease_u: float = 1.0 - pow(1.0 - u, 3.0)
			var r: float = lerpf(16.0, float(sw["max_r"]), ease_u)
			var alpha: float = (1.0 - u) * (1.0 - u * 0.35)
			var thick: float = float(sw["thick"]) * (1.0 - 0.55 * u)
			var out_c: Color = sw["outer_col"] as Color
			var in_c: Color = sw["inner_col"] as Color
			out_c.a = alpha * 0.85
			in_c.a = alpha
			draw_arc(sw["pos"] as Vector2, r, 0.0, TAU, 64, out_c, thick, true)
			draw_arc(sw["pos"] as Vector2, maxf(r - thick * 0.45, 2.0), 0.0, TAU, 64, in_c, maxf(thick * 0.42, 2.0), true)

		# 3. Nuages de smog toxique (doux et semi-transparents pour laisser voir l'île en cendres)
		for sm: Dictionary in _smog_clouds:
			var grow: float = clampf(float(sm["age"]) / 0.65, 0.0, 1.0)
			var smooth_grow: float = 1.0 - pow(1.0 - grow, 3.0)
			var r: float = float(sm["radius"]) * lerpf(0.25, 1.0, smooth_grow)
			var pos: Vector2 = sm["pos"] as Vector2
			var col: Color = sm["col"] as Color
			var base_a: float = 0.36 * smooth_grow
			_draw_cartoon_cloud_cluster(pos, r, Color(col.r, col.g, col.b, base_a), Color(COL_SMOG_HILITE.r, COL_SMOG_HILITE.g, COL_SMOG_HILITE.b, base_a * 0.65))

		# 4. Bouffées de fumée cartoon
		for p: Dictionary in _smoke_puffs:
			var u: float = clampf(float(p["age"]) / float(p["life"]), 0.0, 1.0)
			var r: float = lerpf(float(p["r0"]), float(p["r1"]), 1.0 - pow(1.0 - u, 2.0))
			var alpha: float = 1.0 - clampf((u - 0.55) / 0.45, 0.0, 1.0)
			var pos: Vector2 = p["pos"] as Vector2
			var col: Color = p["col"] as Color
			var shade: Color = p["shade"] as Color
			col.a = alpha * 0.92
			shade.a = alpha * 0.88
			draw_circle(pos + Vector2(0.0, r * 0.14), r * 0.96, shade)
			draw_circle(pos, r * 0.92, col)
			draw_circle(pos + Vector2(-r * 0.38, r * 0.06), r * 0.62, col)
			draw_circle(pos + Vector2(r * 0.40, r * 0.10), r * 0.58, col)

		# 5. Débris cartoon en rotation
		for d: Dictionary in _debris:
			var u: float = clampf(float(d["age"]) / float(d["life"]), 0.0, 1.0)
			var alpha: float = 1.0 - clampf((u - 0.65) / 0.35, 0.0, 1.0)
			var col: Color = d["col"] as Color
			col.a = alpha
			var s: float = float(d["size"])
			var rot: float = float(d["rot"])
			var pos: Vector2 = d["pos"] as Vector2
			var hw: float = s * 0.55
			var hh: float = s * 0.36
			var c_r: float = cos(rot)
			var s_r: float = sin(rot)
			var poly := PackedVector2Array([
				pos + Vector2(-hw * c_r - -hh * s_r, -hw * s_r + -hh * c_r),
				pos + Vector2(hw * c_r - -hh * s_r, hw * s_r + -hh * c_r),
				pos + Vector2(hw * c_r - hh * s_r, hw * s_r + hh * c_r),
				pos + Vector2(-hw * c_r - hh * s_r, -hw * s_r + hh * c_r)
			])
			draw_colored_polygon(poly, col)

		# 6. Éclats étoilés d'explosion cartoon
		for sf: Dictionary in _star_flashes:
			var u: float = clampf(float(sf["age"]) / float(sf["dur"]), 0.0, 1.0)
			var scale_k: float = sin(u * PI)
			var r_out: float = float(sf["radius"]) * lerpf(0.4, 1.15, scale_k)
			var pos: Vector2 = sf["pos"] as Vector2
			var rot: float = float(sf["rot"])
			_draw_spiky_star(pos, r_out, r_out * 0.46, 8, rot, Color(COL_ORANGE.r, COL_ORANGE.g, COL_ORANGE.b, 0.92 * scale_k))
			_draw_spiky_star(pos, r_out * 0.68, r_out * 0.30, 8, rot + 0.18, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.96 * scale_k))
			draw_circle(pos, r_out * 0.24, Color(COL_CREAM.r, COL_CREAM.g, COL_CREAM.b, scale_k))

		# 7. Étincelles lumineuses
		for sp: Dictionary in _sparks:
			var u: float = clampf(float(sp["age"]) / float(sp["life"]), 0.0, 1.0)
			var col: Color = sp["col"] as Color
			col.a = 1.0 - u
			var pos: Vector2 = sp["pos"] as Vector2
			draw_circle(pos, lerpf(3.2, 1.2, u), col)

		# 8. Étoile scintillante dans le ciel (disparition de la fusée)
		if not _glint.is_empty():
			var u: float = clampf(float(_glint["age"]) / float(_glint["dur"]), 0.0, 1.0)
			var k: float = sin(u * PI)
			var pos: Vector2 = _glint["pos"] as Vector2
			var r_main: float = 34.0 * k
			var rot: float = u * 0.55
			draw_circle(pos, r_main * 0.55, Color(COL_AMBER.r, COL_AMBER.g, COL_AMBER.b, 0.45 * k))
			_draw_spiky_star(pos, r_main, r_main * 0.20, 4, rot, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.95 * k))
			_draw_spiky_star(pos, r_main * 0.72, r_main * 0.14, 4, rot + PI * 0.25, Color(COL_CREAM.r, COL_CREAM.g, COL_CREAM.b, k))
			draw_circle(pos, r_main * 0.22, Color(1.0, 1.0, 1.0, k))

	func _draw_ignition_flame() -> void:
		var p: float = ignition_flame_power
		var flicker: float = 1.0 + sin(_time * 48.0) * 0.16 + cos(_time * 29.0) * 0.08
		var flen: float = (10.0 + 18.0 * p) * flicker * _nozzle_scale.y
		var fw: float = (5.0 + 6.5 * p) * _nozzle_scale.x
		var base: Vector2 = _nozzle_pos

		var outer := PackedVector2Array([
			base + Vector2(-fw * 0.65, 0.0),
			base + Vector2(-fw * 1.15, flen * 0.62),
			base + Vector2(0.0, flen),
			base + Vector2(fw * 1.15, flen * 0.62),
			base + Vector2(fw * 0.65, 0.0)
		])
		draw_colored_polygon(outer, COL_ORANGE)

		var inner := PackedVector2Array([
			base + Vector2(-fw * 0.42, 0.0),
			base + Vector2(-fw * 0.68, flen * 0.50),
			base + Vector2(0.0, flen * 0.78),
			base + Vector2(fw * 0.68, flen * 0.50),
			base + Vector2(fw * 0.42, 0.0)
		])
		draw_colored_polygon(inner, COL_GOLD)
		draw_circle(base + Vector2(0.0, flen * 0.28), fw * 0.36, COL_CREAM)

	func _draw_cartoon_cloud_cluster(pos: Vector2, r: float, col: Color, hilite: Color) -> void:
		draw_circle(pos, r * 0.68, col)
		draw_circle(pos + Vector2(-r * 0.52, r * 0.12), r * 0.52, col)
		draw_circle(pos + Vector2(r * 0.54, r * 0.10), r * 0.50, col)
		draw_circle(pos + Vector2(-r * 0.14, -r * 0.26), r * 0.44, hilite)

	func _draw_spiky_star(
		center: Vector2,
		outer_r: float,
		inner_r: float,
		points_count: int,
		rot: float,
		col: Color
	) -> void:
		if outer_r <= 0.5:
			return
		var pts := PackedVector2Array()
		var total: int = points_count * 2
		for i: int in range(total):
			var a: float = rot + TAU * float(i) / float(total)
			var rad: float = outer_r if (i % 2 == 0) else inner_r
			pts.append(center + Vector2(cos(a) * rad, sin(a) * rad))
		draw_colored_polygon(pts, col)


class _CinematicOverlayControl extends Control:
	## Bandes cinématiques fines, vignette radiale douce et flash dramatique écran.
	var letterbox_ratio: float = 0.0
	var vignette_intensity: float = 0.0
	var _flash_color: Color = Color(1.0, 0.95, 0.85, 0.0)
	var _flash_age: float = 0.0
	var _flash_dur: float = 0.0
	var _vignette_tex: GradientTexture2D = null

	func _init() -> void:
		var grad := Gradient.new()
		grad.offsets = PackedFloat32Array([0.0, 0.56, 1.0])
		grad.colors = PackedColorArray([
			Color(0.07, 0.09, 0.08, 0.0),
			Color(0.07, 0.09, 0.08, 0.04),
			Color(0.07, 0.09, 0.08, 0.82)
		])
		_vignette_tex = GradientTexture2D.new()
		_vignette_tex.width = 128
		_vignette_tex.height = 128
		_vignette_tex.fill = GradientTexture2D.FILL_RADIAL
		_vignette_tex.fill_from = Vector2(0.5, 0.5)
		_vignette_tex.fill_to = Vector2(1.0, 0.5)
		_vignette_tex.gradient = grad

	func trigger_flash(col: Color, duration: float) -> void:
		_flash_color = col
		_flash_age = 0.0
		_flash_dur = maxf(duration, 0.05)
		queue_redraw()

	func step(dt: float) -> void:
		if _flash_dur > 0.0:
			_flash_age += dt
			if _flash_age >= _flash_dur:
				_flash_dur = 0.0
		queue_redraw()

	func _draw() -> void:
		var s: Vector2 = size
		if s.x <= 1.0 or s.y <= 1.0:
			return

		# Vignette radiale douce (sans shader écran, 100% compatible gl_compatibility)
		if vignette_intensity > 0.01 and _vignette_tex != null:
			draw_texture_rect(
				_vignette_tex,
				Rect2(Vector2.ZERO, s),
				false,
				Color(1.0, 1.0, 1.0, clampf(vignette_intensity, 0.0, 1.0))
			)

		# Flash dramatique (décollage / apogée de la destruction)
		if _flash_dur > 0.0:
			var u: float = clampf(_flash_age / _flash_dur, 0.0, 1.0)
			var fade: float = (1.0 - u) * (1.0 - u)
			var fc := Color(_flash_color.r, _flash_color.g, _flash_color.b, _flash_color.a * fade)
			draw_rect(Rect2(Vector2.ZERO, s), fc, true)

		# Bandes cinématiques UniverCity (vert forêt profond + filet doré)
		if letterbox_ratio > 0.005:
			var bar_h: float = clampf(s.y * 0.038, 18.0, 30.0) * letterbox_ratio
			var bar_col := Color("#142218")
			var trim_col := Color(COL_AMBER.r, COL_AMBER.g, COL_AMBER.b, 0.85 * letterbox_ratio)
			draw_rect(Rect2(0.0, 0.0, s.x, bar_h), bar_col, true)
			draw_rect(Rect2(0.0, bar_h - 2.0, s.x, 2.0), trim_col, true)
			draw_rect(Rect2(0.0, s.y - bar_h, s.x, bar_h), bar_col, true)
			draw_rect(Rect2(0.0, s.y - bar_h, s.x, 2.0), trim_col, true)
