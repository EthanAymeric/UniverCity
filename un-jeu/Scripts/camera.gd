extends Camera2D

@export var speed: float = 250.0

## Marge sur les bords de l'écran (en pixels)
@export var edge_margin: float = 8.0

## Paramètres de zoom / dézoom
@export_range(0.1, 5.0, 0.05) var min_zoom: float = 0.45
@export_range(0.2, 10.0, 0.05) var max_zoom: float = 2.5
@export_range(1.01, 2.0, 0.01) var zoom_step: float = 1.15
@export_range(0.0, 30.0, 0.5) var zoom_smoothness: float = 12.0
@export var zoom_to_mouse: bool = true
@export var clamp_zoom_to_map: bool = true

@onready var sol: TileMapLayer = $"../Sol"

var min_cam_pos: Vector2 = Vector2.ZERO
var max_cam_pos: Vector2 = Vector2.ZERO

var _map_min: Vector2 = Vector2.ZERO
var _map_max: Vector2 = Vector2.ZERO
var _has_map_bounds: bool = false

var _target_zoom: Vector2 = Vector2.ONE
var _zoom_anchor_screen_pos: Vector2 = Vector2.ZERO
var _anchor_zoom_to_mouse: bool = false
var cinematic_locked: bool = false


func set_cinematic_locked(locked: bool) -> void:
	cinematic_locked = locked
	if not locked:
		var safe_max: float = maxf(max_zoom, 0.05)
		var effective_min: float = _get_effective_min_zoom()
		var clamped_zoom: float = clampf(zoom.x, effective_min, safe_max)
		zoom = Vector2(clamped_zoom, clamped_zoom)
		_target_zoom = zoom
		_update_camera_limits()
		_clamp_camera_position()


func _ready() -> void:
	_compute_map_bounds()

	var safe_max: float = maxf(max_zoom, 0.05)
	var effective_min: float = _get_effective_min_zoom()
	var initial_zoom: float = clampf(zoom.x, effective_min, safe_max)
	zoom = Vector2(initial_zoom, initial_zoom)
	_target_zoom = zoom

	_update_camera_limits()
	if _has_map_bounds:
		# On place la caméra au centre de la carte au démarrage
		position = (_map_min + _map_max) / 2.0
		_clamp_camera_position()

	var vp: Viewport = get_viewport()
	if vp and not vp.size_changed.is_connected(_on_viewport_size_changed):
		vp.size_changed.connect(_on_viewport_size_changed)


func _unhandled_input(event: InputEvent) -> void:
	if cinematic_locked:
		return
	if event is InputEventMouseButton and event.pressed:
		var mouse_event: InputEventMouseButton = event
		var wheel_factor: float = mouse_event.factor if mouse_event.factor > 0.0 else 1.0
		if mouse_event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_apply_zoom_factor(pow(zoom_step, wheel_factor), true)
			get_viewport().set_input_as_handled()
		elif mouse_event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_apply_zoom_factor(pow(1.0 / zoom_step, wheel_factor), true)
			get_viewport().set_input_as_handled()
	elif event is InputEventMagnifyGesture:
		var magnify_event: InputEventMagnifyGesture = event
		if magnify_event.factor > 0.0:
			_apply_zoom_factor(magnify_event.factor, true)
			get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed:
		var key_event: InputEventKey = event
		if key_event.keycode == KEY_PLUS or key_event.keycode == KEY_KP_ADD or key_event.keycode == KEY_EQUAL:
			zoom_in(false)
			get_viewport().set_input_as_handled()
		elif key_event.keycode == KEY_MINUS or key_event.keycode == KEY_KP_SUBTRACT:
			zoom_out(false)
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if cinematic_locked:
		return
	_process_zoom(delta)
	_process_edge_pan(delta)


func zoom_in(use_mouse_anchor: bool = false) -> void:
	if cinematic_locked:
		return
	_apply_zoom_factor(zoom_step, use_mouse_anchor)


func zoom_out(use_mouse_anchor: bool = false) -> void:
	if cinematic_locked:
		return
	_apply_zoom_factor(1.0 / zoom_step, use_mouse_anchor)


func _process_zoom(delta: float) -> void:
	if zoom.is_equal_approx(_target_zoom):
		return

	var old_zoom: Vector2 = zoom
	if zoom_smoothness <= 0.0:
		zoom = _target_zoom
	else:
		var weight: float = 1.0 - exp(-zoom_smoothness * delta)
		zoom = zoom.lerp(_target_zoom, weight)
		if zoom.distance_to(_target_zoom) < 0.001:
			zoom = _target_zoom

	if _anchor_zoom_to_mouse and zoom_to_mouse:
		var viewport_size: Vector2 = get_viewport_rect().size
		var parent_scale: Vector2 = _get_parent_scale()
		var mouse_offset: Vector2 = _zoom_anchor_screen_pos - viewport_size * 0.5
		position += (mouse_offset / parent_scale) * (Vector2.ONE / old_zoom - Vector2.ONE / zoom)

	_update_camera_limits()
	_clamp_camera_position()


func _process_edge_pan(delta: float) -> void:
	var mouse_pos: Vector2 = get_viewport().get_mouse_position()
	var viewport_size: Vector2 = get_viewport_rect().size
	var move_dir: Vector2 = Vector2.ZERO

	if mouse_pos.x >= 0.0 and mouse_pos.x <= viewport_size.x and mouse_pos.y >= 0.0 and mouse_pos.y <= viewport_size.y:
		# Gauche / Droite
		if mouse_pos.x <= edge_margin:
			move_dir.x -= 1.0
		elif mouse_pos.x >= viewport_size.x - edge_margin:
			move_dir.x += 1.0

		# Haut / Bas
		if mouse_pos.y <= edge_margin:
			move_dir.y -= 1.0
		elif mouse_pos.y >= viewport_size.y - edge_margin:
			move_dir.y += 1.0

	if move_dir != Vector2.ZERO:
		var zoom_scale: float = maxf(zoom.x, 0.01)
		position += move_dir.normalized() * (speed / zoom_scale) * delta
		_clamp_camera_position()


func _apply_zoom_factor(factor: float, use_mouse_anchor: bool) -> void:
	var safe_max: float = maxf(max_zoom, 0.05)
	var effective_min: float = _get_effective_min_zoom()
	var new_zoom_value: float = clampf(_target_zoom.x * factor, effective_min, safe_max)
	_target_zoom = Vector2(new_zoom_value, new_zoom_value)
	_anchor_zoom_to_mouse = use_mouse_anchor
	if use_mouse_anchor:
		_zoom_anchor_screen_pos = get_viewport().get_mouse_position()


func _compute_map_bounds() -> void:
	if sol and sol.tile_set:
		var rect: Rect2i = sol.get_used_rect()
		if rect.size.x > 0 and rect.size.y > 0:
			var tile_size: Vector2i = sol.tile_set.tile_size
			_map_min = Vector2(rect.position * tile_size)
			_map_max = Vector2(rect.end * tile_size)
			_has_map_bounds = true
			return
	_has_map_bounds = false


func _get_parent_scale() -> Vector2:
	var parent_node: Node2D = get_parent() as Node2D
	if parent_node:
		var scale_x: float = absf(parent_node.global_scale.x)
		var scale_y: float = absf(parent_node.global_scale.y)
		return Vector2(
			scale_x if not is_zero_approx(scale_x) else 1.0,
			scale_y if not is_zero_approx(scale_y) else 1.0
		)
	return Vector2.ONE


func _get_effective_min_zoom() -> float:
	var safe_max: float = maxf(max_zoom, 0.05)
	var eff_min: float = maxf(min_zoom, 0.05)
	if clamp_zoom_to_map and _has_map_bounds:
		var map_size: Vector2 = _map_max - _map_min
		var parent_scale: Vector2 = _get_parent_scale()
		var viewport_size: Vector2 = get_viewport_rect().size
		if map_size.x > 0.0 and map_size.y > 0.0:
			var fit_zoom_x: float = viewport_size.x / (parent_scale.x * map_size.x)
			var fit_zoom_y: float = viewport_size.y / (parent_scale.y * map_size.y)
			eff_min = maxf(eff_min, maxf(fit_zoom_x, fit_zoom_y))
	return minf(eff_min, safe_max)


func _update_camera_limits() -> void:
	if not _has_map_bounds:
		return

	# Taille de la demi-vue en coordonnées locales (en tenant compte du scale parent et du zoom)
	var parent_scale: Vector2 = _get_parent_scale()
	var effective_scale: Vector2 = Vector2(
		maxf(parent_scale.x * zoom.x, 0.001),
		maxf(parent_scale.y * zoom.y, 0.001)
	)
	var vp_half: Vector2 = get_viewport_rect().size / (2.0 * effective_scale)

	min_cam_pos = _map_min + vp_half
	max_cam_pos = _map_max - vp_half

	# Sécurité si la carte est plus petite que l'écran
	if min_cam_pos.x > max_cam_pos.x:
		var mid_x: float = (_map_min.x + _map_max.x) / 2.0
		min_cam_pos.x = mid_x
		max_cam_pos.x = mid_x
	if min_cam_pos.y > max_cam_pos.y:
		var mid_y: float = (_map_min.y + _map_max.y) / 2.0
		min_cam_pos.y = mid_y
		max_cam_pos.y = mid_y


func _clamp_camera_position() -> void:
	if not _has_map_bounds:
		return
	# Bloque la caméra aux limites réelles de la carte
	position.x = clampf(position.x, min_cam_pos.x, max_cam_pos.x)
	position.y = clampf(position.y, min_cam_pos.y, max_cam_pos.y)


func _on_viewport_size_changed() -> void:
	if cinematic_locked:
		return
	var safe_max: float = maxf(max_zoom, 0.05)
	var effective_min: float = _get_effective_min_zoom()
	var clamped_zoom: float = clampf(zoom.x, effective_min, safe_max)
	zoom = Vector2(clamped_zoom, clamped_zoom)
	var clamped_target: float = clampf(_target_zoom.x, effective_min, safe_max)
	_target_zoom = Vector2(clamped_target, clamped_target)
	_update_camera_limits()
	_clamp_camera_position()
